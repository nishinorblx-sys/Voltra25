--!strict

local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local AnalyticsService = game:GetService("AnalyticsService")
local ClubDynastyConfig = require(ReplicatedStorage.VTR.Shared.ClubDynastyConfig)
local CompetitionConfig = require(ReplicatedStorage.VTR.Shared.CompetitionConfig)
local Generator = require(script.Parent.CompetitionGenerator)
local MatchResultPipeline = require(script.Parent.MatchResultPipeline)
local TeamDatabase = require(script.Parent.Parent.Data.TeamDatabase)
local PlayerDatabase = require(script.Parent.Parent.Data.PlayerDatabase)

local Service = {}
Service.__index = Service

local function analytics(player: Player, eventName: string, properties: any?)
	pcall(function() AnalyticsService:LogCustomEvent(player, eventName, 1, properties or {}) end)
end

local function copy(value: any): any
	if type(value) ~= "table" then return value end
	local result = {}
	for key, child in value do result[key] = copy(child) end
	return result
end

local function state(profile: any): any
	profile.ClubDynasty = type(profile.ClubDynasty) == "table" and profile.ClubDynasty or ClubDynastyConfig.CreateState()
	local value = profile.ClubDynasty
	value.Competitions = type(value.Competitions) == "table" and value.Competitions or {}
	value.CompetitionHistory = type(value.CompetitionHistory) == "table" and value.CompetitionHistory or {}
	value.TrophyRoom = type(value.TrophyRoom) == "table" and value.TrophyRoom or {}
	value.ResultLedger = type(value.ResultLedger) == "table" and value.ResultLedger or {}
	value.RewardReceipts = type(value.RewardReceipts) == "table" and value.RewardReceipts or {}
	value.Qualifications = type(value.Qualifications) == "table" and value.Qualifications or {}
	value.Tokens = type(value.Tokens) == "table" and value.Tokens or { Continental = 0 }
	return value
end

local function compactRun(run: any): any
	if type(run) ~= "table" then return nil end
	return copy(run)
end

local function resultFrom(home: number, away: number, winner: any): string
	if home > away then return "Win" end
	if away > home then return "Loss" end
	if winner == "Home" then return "Win" end
	if winner == "Away" then return "Loss" end
	return "Draw"
end

local function competeUnlocked(profile: any): boolean
	local progress = type(profile.PlayabilityProgress) == "table" and profile.PlayabilityProgress or {}
	return progress.LegacyAccessGranted == true or progress.FirstWorldCupRunCompleted == true or progress.CompeteUnlocked == true or math.max(0, math.floor(tonumber(progress.CompletedClubLeagueMatches) or 0)) >= 3
end

local function findGrant(profile: any, key: string, value: string): boolean
	for _, metadata in type(profile.PlayerCardMeta) == "table" and profile.PlayerCardMeta or {} do if type(metadata) == "table" and metadata[key] == value then return true end end
	return false
end

local function nationalRun(profile: any): any?
	local run = type(profile.WorldCup) == "table" and profile.WorldCup or nil
	if not run then return nil end
	local selected = tostring(run.SelectedCountry or "")
	local record = { Wins = 0, Draws = 0, Losses = 0 }
	local function visit(match: any)
		if type(match) ~= "table" or match.Played ~= true or match.Home ~= selected and match.Away ~= selected then return end
		local forGoals = match.Home == selected and (tonumber(match.HomeGoals) or 0) or (tonumber(match.AwayGoals) or 0)
		local against = match.Home == selected and (tonumber(match.AwayGoals) or 0) or (tonumber(match.HomeGoals) or 0)
		local winner = tostring(match.Winner or "")
		if winner == selected or winner == "" and forGoals > against then record.Wins += 1 elseif winner == "" and forGoals == against then record.Draws += 1 else record.Losses += 1 end
	end
	for _, matches in type(run.Fixtures) == "table" and run.Fixtures or {} do for _, match in type(matches) == "table" and matches or {} do visit(match) end end
	for _, round in run.Knockout and run.Knockout.History or {} do for _, match in round.Fixtures or {} do visit(match) end end
	for _, match in run.Knockout and run.Knockout.Fixtures or {} do visit(match) end
	local nextMatch = run.NextFixture
	local opponent = nextMatch and (nextMatch.Home == selected and nextMatch.Away or nextMatch.Home) or nil
	local fixture = opponent and { FixtureId = "nations:" .. tostring(run.CreatedAt or 0) .. ":next", OpponentTeamName = opponent, OpponentOverall = run.TeamOverall and run.TeamOverall[opponent], Played = false } or nil
	local status = run.Stage == "Champion" and "Champion" or run.Stage == "Eliminated" and "Eliminated" or "Active"
	return { Status = status, Stage = run.Stage, Position = run.GroupRank, Record = record, Fixtures = fixture and { fixture } or {}, CurrentFixtureIndex = 1, Champion = status == "Champion", FinalPlacement = run.GroupRank, CallUps = copy(run.CallUps) }
end

local function rankedRun(profile: any): any
	local ranked = type(profile.Ranked) == "table" and profile.Ranked or {}
	return { Status = "Available", Stage = ranked.Rank or ranked.Division or "Placement", Record = { Wins = tonumber(ranked.Wins) or 0, Draws = tonumber(ranked.Draws) or 0, Losses = tonumber(ranked.Losses) or 0 }, Fixtures = {}, CurrentFixtureIndex = 1, Position = ranked.DivisionNumber }
end

function Service.new(profiles: any, publish: (Player, string, any) -> (), progression: any, inventory: any, rankedSquads: any)
	return setmetatable({ Profiles = profiles, Publish = publish, Progression = progression, Inventory = inventory, RankedSquads = rankedSquads, MatchSetup = nil, TutorialProgress = nil, Committing = {} }, Service)
end

function Service:SetMatchSetup(matchSetup: any) self.MatchSetup = matchSetup end
function Service:SetTutorialProgress(tutorialProgress: any) self.TutorialProgress = tutorialProgress end

function Service:_entry(profile: any, id: string): (boolean, string)
	local definition = CompetitionConfig.Get(id)
	if not definition then return false, "Unknown competition." end
	if id == "global_ranked" then return competeUnlocked(profile), competeUnlocked(profile) and "Global Ranked is available." or "Complete three Club League fixtures to unlock Global Ranked." end
	if id == "global_nations_cup" then
		local activeRun = type(profile.WorldCup) == "table" and profile.WorldCup.Stage ~= "Champion" and profile.WorldCup.Stage ~= "Eliminated"
		if activeRun then return true, "Active Global Nations Cup run." end
		if not competeUnlocked(profile) then return false, "Complete three Club League fixtures to unlock Compete." end
		local rule = definition.AvailabilityRule
		local now = os.time()
		if rule.Enabled ~= true or tonumber(rule.StartsAt) and rule.StartsAt > 0 and now < rule.StartsAt or tonumber(rule.EndsAt) and rule.EndsAt > 0 and now > rule.EndsAt then return false, "This live event is not active." end
		return true, "Live event active."
	end
	local onboarding = profile.Onboarding or {}
	if onboarding.Complete ~= true then return false, "Complete club foundation first." end
	local requirements = definition.EntryRequirements or {}
	if requirements.MinimumDivisionIndex and (tonumber(profile.CampaignProgress and profile.CampaignProgress.HighestUnlockedDivision) or 1) < requirements.MinimumDivisionIndex then
		return false, "Reach Division " .. tostring(11 - requirements.MinimumDivisionIndex) .. " to qualify."
	end
	if requirements.Qualification then
		local qualification = state(profile).Qualifications[requirements.Qualification]
		if type(qualification) ~= "table" or qualification.Consumed == true then return false, "Qualification required." end
	end
	return true, "Qualified."
end

function Service:GetClientData(player: Player): any?
	local profile = self.Profiles:GetProfile(player)
	if not profile then return nil end
	local dynasty = state(profile)
	local availability = {}
	for id, definition in CompetitionConfig.Definitions do
		local allowed, reason = self:_entry(profile, id)
		local active = compactRun(dynasty.Competitions[id])
		if id == "global_nations_cup" then active = nationalRun(profile) end
		if id == "global_ranked" and allowed then active = rankedRun(profile) end
		if type(active) == "table" and active.Status == "Active" then allowed = true;reason = "Active competition run." end
		availability[id] = { Available = allowed, Reason = reason, Definition = copy(definition), Active = active }
	end
	return {
		Version = dynasty.Version, Reputation = dynasty.Reputation, ClubLevel = dynasty.ClubLevel, Qualifications = copy(dynasty.Qualifications),
		Competitions = availability, History = copy(dynasty.CompetitionHistory), TrophyRoom = copy(dynasty.TrophyRoom), ClubRecords = copy(dynasty.ClubRecords),
		Rivalry = copy(dynasty.Rivalry), Academy = copy(dynasty.Academy), StarterTransfer = copy(dynasty.StarterTransfer), Tokens = copy(dynasty.Tokens),
		DailyFootballBoard = copy(dynasty.DailyFootballBoard), PendingMatch = copy(dynasty.PendingMatch), PendingPresentation = copy(dynasty.PendingPresentation),
		Onboarding = copy(profile.Onboarding), Campaign = profile.CampaignProgress and copy(profile.CampaignProgress) or nil,
	}
end

function Service:AcknowledgePresentation(player: Player, presentationId: string): (boolean, string, any?)
	if presentationId == "" or #presentationId > 128 then return false, "Invalid presentation.", nil end
	local profile = self.Profiles:GetProfile(player)
	local dynasty = profile and state(profile)
	if not dynasty then return false, "Profile unavailable.", nil end
	for index, presentation in dynasty.PendingPresentation do
		if tostring(presentation.Id or "") == presentationId then
			table.remove(dynasty.PendingPresentation, index)
			if not self.Profiles:Save(player, true) then table.insert(dynasty.PendingPresentation, index, presentation);return false, "Presentation acknowledgement could not be saved.", nil end
			return true, "Presentation acknowledged.", self:GetClientData(player)
		end
	end
	return true, "Presentation already acknowledged.", self:GetClientData(player)
end

function Service:StartCompetition(player: Player, id: string): (boolean, string, any?)
	local profile = self.Profiles:GetProfile(player)
	if not profile then return false, "Profile unavailable.", nil end
	local dynasty = state(profile)
	local active = dynasty.Competitions[id]
	if type(active) == "table" and active.Status == "Active" then return true, "Competition resumed.", self:GetClientData(player) end
	local allowed, reason = self:_entry(profile, id)
	if not allowed then return false, reason, self:GetClientData(player) end
	if id == "global_ranked" then analytics(player, "ranked_entered_from_compete", { Unlocked = true });return true, "Open Global Ranked.", { Navigate = "Ranked" } end
	if id == "global_nations_cup" then return true, "Open the Global Nations Cup event.", { Navigate = "WorldCup" } end
	local ready, rosterMessage, roster = self.RankedSquads:GetRoster(player)
	if not ready or not roster then return false, rosterMessage, { Navigate = "UltimateTeam" } end
	local sequence = 1
	for _, history in dynasty.CompetitionHistory do if history.CompetitionId == id then sequence += 1 end end
	local requirement = CompetitionConfig.Get(id).EntryRequirements.Qualification
	local qualificationSnapshot = requirement and copy(dynasty.Qualifications[requirement]) or nil
	local run = Generator.Create(id, player.UserId, sequence, roster.Team.teamId, roster.Team.teamName, roster.Team.overall, qualificationSnapshot and qualificationSnapshot.SeedingBoost)
	if not run then return false, "Competition draw could not be generated.", nil end
	run.QualificationSource = qualificationSnapshot and copy(qualificationSnapshot) or { Source = "Open entry", EarnedAt = os.time() }
	if requirement then dynasty.Qualifications[requirement].Consumed = true dynasty.Qualifications[requirement].ConsumedAt = os.time() end
	dynasty.Competitions[id] = run
	if not self.Profiles:Save(player, true) then dynasty.Competitions[id] = active;if requirement then dynasty.Qualifications[requirement] = qualificationSnapshot end;return false, "Competition could not be saved.", nil end
	analytics(player, id .. "_run_started", { Competition = id, Source = tostring(run.QualificationSource.Source or "Open entry") })
	if id == "club_cup" then analytics(player, "club_cup_entered", { Source = tostring(run.QualificationSource.Source or "Open entry") }) end
	if id == "continental_crown" then analytics(player, "continental_run_started", { Source = tostring(run.QualificationSource.Source or "Open entry") }) end
	return true, "Competition draw complete.", self:GetClientData(player)
end

function Service:StartFixture(player: Player, id: string, mode: string): (boolean, string, any?)
	local profile = self.Profiles:GetProfile(player)
	local dynasty = profile and state(profile)
	local run = dynasty and dynasty.Competitions[id]
	local current = Generator.CurrentFixture(run)
	if not profile or type(run) ~= "table" or run.Status ~= "Active" or not current then return false, "No competition fixture is ready.", self:GetClientData(player) end
	mode = mode == "Manage" and "Manage" or "Manual"
	if mode == "Manage" then return self:SimulateFixture(player, id) end
	if type(dynasty.PendingMatch) == "table" then
		if (tonumber(dynasty.PendingMatch.ExpiresAt) or 0) < os.time() then dynasty.PendingMatch = nil;run.PendingMatch = nil;self.Profiles:Save(player, true)
		elseif dynasty.PendingMatch.RunId == run.RunId and dynasty.PendingMatch.FixtureId == current.FixtureId then
			if not self.MatchSetup then return false, "Match coordinator unavailable.", nil end
			return self.MatchSetup:StartCompetitionMatch(player, dynasty.PendingMatch.PendingId)
		else return false, "Finish or recover the pending competition match first.", self:GetClientData(player) end
	end
	local pendingId = "competition_" .. HttpService:GenerateGUID(false)
	dynasty.PendingMatch = { PendingId = pendingId, CompetitionId = id, RunId = run.RunId, FixtureId = current.FixtureId, CreatedAt = os.time(), ExpiresAt = os.time() + CompetitionConfig.PendingLifetime, ResultState = "Pending" }
	run.PendingMatch = copy(dynasty.PendingMatch)
	if not self.Profiles:Save(player, true) then dynasty.PendingMatch = nil;run.PendingMatch = nil;return false, "Pending fixture could not be saved.", nil end
	if not self.MatchSetup then return false, "Match coordinator unavailable.", nil end
	return self.MatchSetup:StartCompetitionMatch(player, pendingId)
end

function Service:SimulateFixture(player: Player, id: string): (boolean, string, any?)
	local profile = self.Profiles:GetProfile(player)
	local dynasty = profile and state(profile)
	local run = dynasty and dynasty.Competitions[id]
	local current = Generator.CurrentFixture(run)
	if not profile or type(run) ~= "table" or run.Status ~= "Active" or not current then return false, "No competition fixture is ready.", self:GetClientData(player) end
	if type(dynasty.PendingMatch) == "table" then return false, "Finish or recover the pending competition match first.", self:GetClientData(player) end
	local definition = CompetitionConfig.Get(id)
	if not definition.SimulationAllowedByStage[run.Stage] then return false, "This stage must be played.", self:GetClientData(player) end
	local ready, message, roster = self.RankedSquads:GetRoster(player)
	if not ready or not roster then return false, message, nil end
	local random = Random.new(player.UserId + current.Index * 1777 + #run.RunId * 41)
	local strength = roster.Team.overall - current.OpponentOverall
	local home = math.clamp(random:NextInteger(0, 3) + (strength >= 5 and 1 or 0), 0, 5)
	local away = math.clamp(random:NextInteger(0, 3) + (strength <= -5 and 1 or 0), 0, 5)
	if definition.RequireWinnerByStage[run.Stage] and home == away then if random:NextNumber() >= .5 then home += 1 else away += 1 end end
	local payload = self:_commit(player, profile, run, current, home, away, nil, "sim:" .. run.RunId .. ":" .. current.FixtureId)
	return payload ~= nil, payload and "Fixture simulated." or "Simulation could not be committed.", self:GetClientData(player)
end

function Service:BuildPendingRuntime(player: Player, pendingId: string): (boolean, string, any?)
	local profile = self.Profiles:GetProfile(player)
	local dynasty = profile and state(profile)
	local pending = dynasty and dynasty.PendingMatch
	if not profile or type(pending) ~= "table" or pending.PendingId ~= pendingId or pending.ResultState == "Committed" then return false, "Pending competition match is invalid.", nil end
	if (tonumber(pending.ExpiresAt) or 0) < os.time() then local expiredRun = dynasty.Competitions[pending.CompetitionId];if expiredRun then expiredRun.PendingMatch = nil end;dynasty.PendingMatch = nil;self.Profiles:Save(player, true);return false, "Pending competition match expired and was recovered.", nil end
	local run = dynasty.Competitions[pending.CompetitionId]
	local current = Generator.CurrentFixture(run)
	if not current or current.FixtureId ~= pending.FixtureId then return false, "Competition fixture changed.", nil end
	local ready, message, userRoster = self.RankedSquads:GetRoster(player)
	if not ready or not userRoster then return false, message, nil end
	local opponentRoster = TeamDatabase.GetRoster(current.OpponentTeamId)
	if not opponentRoster then return false, "Opponent roster unavailable.", nil end
	local userIsHome = current.UserIsHome ~= false
	local homeRoster = userIsHome and userRoster or opponentRoster
	local awayRoster = userIsHome and opponentRoster or userRoster
	local definition = CompetitionConfig.Get(pending.CompetitionId)
	local baseSetup = profile.MatchSetup or {}
	local setup = {
		MatchLength = definition.MatchLengthByStage[run.Stage] or 6, Difficulty = definition.DifficultyByStage[run.Stage] or "Professional", MatchType = "Competition Match",
		HomeTeamId = homeRoster.Team.teamId, AwayTeamId = awayRoster.Team.teamId, HomeKit = "Home", AwayKit = "Away", StadiumId = baseSetup.StadiumId or "voltra_arena",
		Weather = baseSetup.Weather or "Clear", Time = baseSetup.Time or "Evening", Completed = true, Competition = true, CompetitionPendingId = pendingId,
		CompetitionId = pending.CompetitionId, CompetitionRunId = run.RunId, CompetitionStage = run.Stage, CompetitionFixtureId = current.FixtureId,
		TeamType = definition.TeamType, HomeClubId = homeRoster.Team.teamId, AwayClubId = awayRoster.Team.teamId, PresentationTheme = definition.PresentationTheme, MatchFormat = definition.Format, ResultDestination = "ClubDynasty", RequireWinner = definition.RequireWinnerByStage[run.Stage] == true,
		ExtraTime = definition.ExtraTimeByStage[run.Stage] == true, Penalties = definition.PenaltiesByStage[run.Stage] == true, ManualPenaltyDecider = definition.PenaltiesByStage[run.Stage] == true, HomeFormation = homeRoster.Formation, AwayFormation = awayRoster.Formation,
		StartingHalf = 1, StartingGameSeconds = 0, StartingHomeScore = 0, StartingAwayScore = 0, KeyMomentsScenario = nil, WatchMode = false, SimulationSource = "Manual", RewardContext = { CompetitionId = pending.CompetitionId, RunId = run.RunId, Stage = run.Stage },
	}
	return true, "Competition fixture validated.", { Setup = setup, HomeRoster = homeRoster, AwayRoster = awayRoster, Pending = copy(pending), Fixture = copy(current) }
end

function Service:AttachRuntime(player: Player, session: any, pendingId: string): (boolean, string)
	local profile = self.Profiles:GetProfile(player)
	local dynasty = profile and state(profile)
	local pending = dynasty and dynasty.PendingMatch
	if not profile or type(pending) ~= "table" or pending.PendingId ~= pendingId then return false, "Pending competition match changed." end
	session.CompetitionRun = copy(pending)
	MatchResultPipeline.AddBefore(session, "competition", function(ended: any)
		local reward = self:CommitResult(player, ended)
		return reward and { [player.UserId] = reward } or {}
	end)
	MatchResultPipeline.AddCompleted(session, "competition", function(ended: any) self:CommitResult(player, ended) end)
	return true, "Competition runtime attached."
end

function Service:_commit(player: Player, profile: any, run: any, current: any, home: number, away: number, winner: any, ledgerKey: string, stats: any?, userSide: string?): any?
	local dynasty = state(profile)
	ledgerKey = "competition_result:" .. tostring(run.RunId) .. ":" .. tostring(current.FixtureId)
	if dynasty.ResultLedger[ledgerKey] then return copy(dynasty.ResultLedger[ledgerKey].Payload) end
	local result = resultFrom(home, away, winner)
	local definition = CompetitionConfig.Get(run.CompetitionId)
	local matchReward = definition.RewardTable.Match or {}
	local reward = self.Progression:GrantMatchRewards(player, { Title = definition.DisplayName, Coins = matchReward.Coins or 0, XP = matchReward.XP or 0, TransactionId = "competition:" .. ledgerKey }) or { Coins = 0, XP = 0 }
	dynasty.RewardReceipts[ledgerKey] = dynasty.RewardReceipts[ledgerKey] or { GrantedAt = os.time(), Reward = copy(reward) }
	run.RewardReceipts = type(run.RewardReceipts) == "table" and run.RewardReceipts or {}
	run.RewardReceipts[ledgerKey] = run.RewardReceipts[ledgerKey] or copy(dynasty.RewardReceipts[ledgerKey])
	local previousStage = run.Stage
	Generator.Commit(run, home, away, winner)
	if definition.TokenCurrency and matchReward[definition.TokenCurrency] then dynasty.Tokens[definition.TokenCurrency] = (tonumber(dynasty.Tokens[definition.TokenCurrency]) or 0) + matchReward[definition.TokenCurrency] end
	if run.Status == "Champion" then
		local champion = definition.RewardTable.Champion or {}
		dynasty.Reputation += tonumber(champion.Reputation) or 0
		dynasty.ClubLevel = math.clamp(1 + math.floor(dynasty.Reputation / 250), 1, 50)
		if definition.TokenCurrency and champion[definition.TokenCurrency] then dynasty.Tokens[definition.TokenCurrency] = (tonumber(dynasty.Tokens[definition.TokenCurrency]) or 0) + champion[definition.TokenCurrency] end
		local trophy = dynasty.TrophyRoom[definition.TrophyId]
		if not trophy then
			dynasty.TrophyRoom[definition.TrophyId] = { TrophyInstanceId = definition.TrophyId .. ":" .. run.RunId, TrophyId = definition.TrophyId, TrophyType = "Competition", CompetitionId = run.CompetitionId, WonAt = os.time(), LastWonAt = os.time(), RunId = run.RunId, LastRunId = run.RunId, Stage = current.Stage, FinalOpponent = current.OpponentTeamName, FinalScore = tostring(home) .. "-" .. tostring(away), Count = 1 }
		elseif trophy.LastRunId ~= run.RunId then
			trophy.Count = math.max(1, tonumber(trophy.Count) or 1) + 1;trophy.LastWonAt = os.time();trophy.LastRunId = run.RunId
		end
		if type(dynasty.ClubRecords) == "table" then
			if run.CompetitionId == "club_cup" then dynasty.ClubRecords.CupTitles = (tonumber(dynasty.ClubRecords.CupTitles) or 0) + 1 end
			if run.CompetitionId == "continental_crown" then dynasty.ClubRecords.ContinentalTitles = (tonumber(dynasty.ClubRecords.ContinentalTitles) or 0) + 1 end
			if run.CompetitionId == "global_club_finals" then dynasty.ClubRecords.GlobalTitles = (tonumber(dynasty.ClubRecords.GlobalTitles) or 0) + 1 end
		end
		if run.CompetitionId == "club_cup" then
			local existingQualification = dynasty.Qualifications.continental_crown
			if type(existingQualification) == "table" and existingQualification.Consumed ~= true then existingQualification.SeedingBoost = math.max(1, tonumber(existingQualification.SeedingBoost) or 0);existingQualification.LastClubCupRunId = run.RunId;existingQualification.Source = tostring(existingQualification.Source or "Qualified") .. " + Club Cup seeding"
			else dynasty.Qualifications.continental_crown = { Source = "Club Cup champion", EarnedAt = os.time(), RunId = run.RunId, Consumed = false, SeedingBoost = 0 } end
		end
		if run.CompetitionId == "continental_crown" then dynasty.Qualifications.global_club_finals = { Source = "Continental Crown champion", EarnedAt = os.time(), RunId = run.RunId, Consumed = false };dynasty.Qualifications.continental_crown = { Source = "Defending Continental Crown champion", EarnedAt = os.time(), RunId = run.RunId, Consumed = false, SeedingBoost = 1 } end
		if run.CompetitionId == "global_club_finals" then dynasty.Qualifications.global_club_finals = { Source = "Defending Global Club Finals champion", EarnedAt = os.time(), RunId = run.RunId, Consumed = false } end
		profile.StoreOwnership = type(profile.StoreOwnership) == "table" and profile.StoreOwnership or {}
		profile.StoreOwnership.Cosmetics = type(profile.StoreOwnership.Cosmetics) == "table" and profile.StoreOwnership.Cosmetics or {}
		profile.StoreOwnership.Stadiums = type(profile.StoreOwnership.Stadiums) == "table" and profile.StoreOwnership.Stadiums or {}
		if champion.CosmeticId and not table.find(profile.StoreOwnership.Cosmetics, champion.CosmeticId) then table.insert(profile.StoreOwnership.Cosmetics, champion.CosmeticId) end
		if champion.StadiumId and not table.find(profile.StoreOwnership.Stadiums, champion.StadiumId) then table.insert(profile.StoreOwnership.Stadiums, champion.StadiumId) end
	end
	local records = dynasty.ClubRecords
	if type(records) == "table" then
		records.Matches += 1 records.Wins += result == "Win" and 1 or 0 records.Draws += result == "Draw" and 1 or 0 records.Losses += result == "Loss" and 1 or 0 records.GoalsFor += home records.GoalsAgainst += away
		records.CleanSheets = (tonumber(records.CleanSheets) or 0) + (away == 0 and 1 or 0)
		records.CurrentWinningRun = result == "Win" and (tonumber(records.CurrentWinningRun) or 0) + 1 or 0 records.LongestWinningRun = math.max(tonumber(records.LongestWinningRun) or 0, records.CurrentWinningRun)
		records.CurrentUnbeatenRun = result ~= "Loss" and (tonumber(records.CurrentUnbeatenRun) or 0) + 1 or 0 records.LongestUnbeatenRun = math.max(tonumber(records.LongestUnbeatenRun) or 0, records.CurrentUnbeatenRun)
		local margin = home - away
		if margin > 0 and (type(records.BiggestWin) ~= "table" or margin > (tonumber(records.BiggestWin.Margin) or 0)) then records.BiggestWin = { Opponent = current.OpponentTeamName, Score = tostring(home) .. "-" .. tostring(away), Margin = margin, At = os.time() } end
		if margin < 0 and (type(records.BiggestLoss) ~= "table" or -margin > (tonumber(records.BiggestLoss.Margin) or 0)) then records.BiggestLoss = { Opponent = current.OpponentTeamName, Score = tostring(home) .. "-" .. tostring(away), Margin = -margin, At = os.time() } end
		MatchResultPipeline.UpdateClubPlayerRecords(records, stats, userSide or "Home", away == 0)
	end
	local payload = { Title = definition.DisplayName, CompetitionId = run.CompetitionId, RunId = run.RunId, FixtureId = current.FixtureId, Result = result, Home = home, Away = away, Opponent = current.OpponentTeamName, Coins = reward.Coins, XP = reward.XP, Status = run.Status, Stage = run.Stage, Champion = run.Status == "Champion" }
	dynasty.ResultLedger[ledgerKey] = { CommittedAt = os.time(), Payload = copy(payload) }
	run.ResultLedger = type(run.ResultLedger) == "table" and run.ResultLedger or {};run.ResultLedger[ledgerKey] = { CommittedAt = os.time(), Payload = copy(payload) }
	if run.Status ~= "Active" then
		table.insert(dynasty.CompetitionHistory, 1, { CompetitionId = run.CompetitionId, RunId = run.RunId, Status = run.Status, CompletedAt = os.time(), Champion = run.Status == "Champion", FinalStage = run.Stage })
		while #dynasty.CompetitionHistory > CompetitionConfig.HistoryLimit do table.remove(dynasty.CompetitionHistory) end
	end
	dynasty.PendingMatch = nil;run.PendingMatch = nil
	if run.Status == "Champion" then
		local champion = definition.RewardTable.Champion or {}
		reward.Champion = self.Progression:GrantMatchRewards(player, { Title = definition.DisplayName .. " CHAMPION", Coins = champion.Coins or 0, XP = champion.XP or 0, TransactionId = "competition:champion:" .. run.RunId }) or { Coins = 0, XP = 0 }
		if champion.PackId then
			local granted, packs = self.Inventory:AddPack(player, champion.PackId, string.upper(tostring(champion.PackId):gsub("_", " ")), "CompetitionChampion", 1, "competition:champion:pack:" .. run.RunId)
			if granted then reward.Champion.PackId = champion.PackId reward.Champion.Packs = packs end
		end
		reward.Champion.CosmeticId = champion.CosmeticId reward.Champion.StadiumId = champion.StadiumId
		local championReceipt = "competition_champion:" .. run.RunId
		dynasty.RewardReceipts[championReceipt] = dynasty.RewardReceipts[championReceipt] or { GrantedAt = os.time(), Reward = copy(reward.Champion) }
		run.RewardReceipts[championReceipt] = run.RewardReceipts[championReceipt] or copy(dynasty.RewardReceipts[championReceipt])
		run.RewardsClaimed = true
	end
	self.Profiles:RecordMatchResult(player, "Campaign", ledgerKey, result, { CompetitionId = run.CompetitionId, Stage = run.Stage })
	if not self.Profiles:Save(player, true) then return nil end
	if run.CompetitionId == "continental_crown" and previousStage ~= run.Stage then analytics(player, "continental_stage_reached", { Stage = run.Stage, Position = run.Position }) end
	if run.Status == "Champion" and (run.CompetitionId == "club_cup" or run.CompetitionId == "continental_crown") then analytics(player, "qualification_earned", { Competition = run.CompetitionId, Qualification = run.CompetitionId == "club_cup" and "continental_crown" or "global_club_finals" }) end
	analytics(player, run.Status == "Champion" and run.CompetitionId .. "_won" or "competition_fixture_completed", { Competition = run.CompetitionId, Stage = run.Stage, Result = result })
	return payload
end

function Service:ClaimReward(player: Player, id: string): (boolean, string, any?)
	local profile = self.Profiles:GetProfile(player)
	local dynasty = profile and state(profile)
	local run = dynasty and dynasty.Competitions[id]
	if not profile or type(run) ~= "table" then return false, "No competition run exists.", nil end
	if run.Status == "Active" then return false, "Competition rewards are granted after each completed fixture.", self:GetClientData(player) end
	if run.Status == "Champion" then
		local receipt = dynasty.RewardReceipts["competition_champion:" .. run.RunId]
		if receipt then return true, "Champion reward already granted.", copy(receipt) end
		return false, "Champion reward receipt is unavailable; no duplicate grant was attempted.", self:GetClientData(player)
	end
	return true, "All earned fixture rewards were granted when their results committed.", self:GetClientData(player)
end

function Service:CommitResult(player: Player, session: any): any?
	local tag = session and session.CompetitionRun
	local profile = self.Profiles:GetProfile(player)
	local dynasty = profile and state(profile)
	local pending = dynasty and dynasty.PendingMatch
	if not profile or type(tag) ~= "table" or type(pending) ~= "table" or tag.PendingId ~= pending.PendingId then return nil end
	if self.Committing[pending.PendingId] then return nil end
	local run = dynasty.Competitions[pending.CompetitionId]
	local current = Generator.CurrentFixture(run)
	if not current or pending.RunId ~= run.RunId or pending.FixtureId ~= current.FixtureId then return nil end
	local key = run.RunId .. ":" .. current.FixtureId .. ":" .. tostring(session.MatchId or pending.PendingId)
	local pitchHome = tonumber(session.World.HomeScore.Value) or 0
	local pitchAway = tonumber(session.World.AwayScore.Value) or 0
	local userIsHome = current.UserIsHome ~= false
	local userScore = userIsHome and pitchHome or pitchAway
	local opponentScore = userIsHome and pitchAway or pitchHome
	local winner = session.PenaltyShootoutWinner
	if not userIsHome then winner = winner == "Away" and "Home" or winner == "Home" and "Away" or winner end
	local stats = session.Stats and session.Stats:Serialize(pitchHome, pitchAway, session.Clock and session.Clock:Payload().GameSeconds or 0) or nil
	self.Committing[pending.PendingId] = true
	local payload = self:_commit(player, profile, run, current, userScore, opponentScore, winner, key, stats, userIsHome and "Home" or "Away")
	self.Committing[pending.PendingId] = nil
	return payload
end

local function academyPositionOrder(profile: any, random: Random): { string }
	local counts = {}
	for _, position in ClubDynastyConfig.AcademyPositions do counts[position] = 0 end
	local selected = {}
	for _, cardId in type(profile.Squad) == "table" and profile.Squad or {} do selected[tostring(cardId)] = true end
	for _, card in profile.PlayerCardInventory or {} do
		if selected[tostring(card.cardInstanceId or card.Id or "")] then
			local position = tostring(card.bestPosition or card.Position or "")
			if counts[position] ~= nil then counts[position] += 1 end
		end
	end
	local ordered = table.clone(ClubDynastyConfig.AcademyPositions)
	table.sort(ordered, function(a, b) if counts[a] ~= counts[b] then return counts[a] < counts[b] end return a < b end)
	local focus = tostring(profile.CampaignProgress and profile.CampaignProgress.ActiveSeason and profile.CampaignProgress.ActiveSeason.ScoutingFocus or "")
	local focusPositions = focus == "Goalkeeper" and { "GK" } or focus == "Defender" and { "CB", "LB", "RB" } or focus == "Midfielder" and { "CDM", "CM", "CAM" } or focus == "Winger" and { "LW", "RW" } or focus == "Striker" and { "ST" } or {}
	if focusPositions[1] then ordered[2] = focusPositions[random:NextInteger(1, #focusPositions)] end
	return ordered
end

local function academyOptions(profile: any, userId: number, cycle: number, facilityLevel: number): { any }
	local seed = bit32.band(userId + cycle * 7919, 0x7fffffff)
	local random = Random.new(seed)
	local positions = academyPositionOrder(profile, random)
	local options = {}
	local clubNation = tostring(profile.ClubMembership and (profile.ClubMembership.Country or profile.ClubMembership.Region) or "")
	for index = 1, 3 do
		local overall = math.clamp(random:NextInteger(52 + facilityLevel, 61 + facilityLevel * 2), 50, 70)
		local potentialFloor = overall + 6 + facilityLevel * 2
		local potential = math.clamp(random:NextInteger(potentialFloor, potentialFloor + 8), overall + 1, 88)
		local position = positions[index]
		local country = index == 1 and clubNation ~= "" and clubNation or ClubDynastyConfig.AcademyNations[random:NextInteger(1, #ClubDynastyConfig.AcademyNations)]
		local nameIndex = ((seed + index * 17) % #ClubDynastyConfig.AcademyNames) + 1
		local height = (position == "GK" or position == "CB") and random:NextInteger(184, 198) or random:NextInteger(168, 190)
		local pace = math.clamp(overall + random:NextInteger(-6, 8), 35, 90)
		local shooting = math.clamp(overall + ((position == "ST" or position == "LW" or position == "RW") and 5 or -4) + random:NextInteger(-5, 5), 30, 90)
		local passing = math.clamp(overall + ((position == "CM" or position == "CAM" or position == "CDM") and 4 or 0) + random:NextInteger(-5, 5), 30, 90)
		local defending = math.clamp(overall + ((position == "CB" or position == "LB" or position == "RB" or position == "CDM") and 6 or -8) + random:NextInteger(-5, 5), 25, 90)
		local physical = math.clamp(overall + random:NextInteger(-5, 6), 35, 90)
		table.insert(options, {
			OptionId = tostring(seed) .. ":" .. tostring(index), PlayerId = "academy:" .. tostring(userId) .. ":" .. tostring(cycle) .. ":" .. tostring(index),
			Name = ClubDynastyConfig.AcademyNames[nameIndex], Position = position, Positions = { position }, Overall = overall, Potential = potential, Country = country,
			Age = random:NextInteger(16, 19), PreferredFoot = random:NextNumber() < .72 and "Right" or "Left", Height = height, BodyProfile = height >= 188 and "Tall" or height <= 174 and "Compact" or "Balanced",
			Archetype = ClubDynastyConfig.DevelopmentArchetypes[random:NextInteger(1, #ClubDynastyConfig.DevelopmentArchetypes)],
			MainStats = { PAC = pace, SHO = shooting, PAS = passing, DRI = math.clamp(overall + random:NextInteger(-5, 7), 30, 90), DEF = defending, PHY = physical },
		})
	end
	return options
end

local function academyDefinition(option: any): any
	return {
		playerId = option.PlayerId, basePlayerId = option.PlayerId, displayName = option.Name, shortName = option.Name, overall = option.Overall, potential = option.Potential,
		bestPosition = option.Position, positions = table.clone(option.Positions or { option.Position }), country = option.Country, nationality = option.Country,
		club = "Voltra Academy", fictionalClub = "Voltra Academy", league = "Club Academy", rarity = "Bronze", cardType = "Base", portraitSeed = option.PlayerId,
		appearance = {}, mainStats = copy(option.MainStats), academyGenerated = true, age = option.Age, preferredFoot = option.PreferredFoot, height = option.Height, bodyProfile = option.BodyProfile, archetype = option.Archetype,
	}
end

local function starterTransferOptions(profile: any, seed: number): { any }
	local random = Random.new(seed)
	local weakness = academyPositionOrder(profile, random)[1]
	local pool = {}
	for _, player in PlayerDatabase.Players do if player.cardType == "Base" and player.overall >= 64 and player.overall <= 74 then table.insert(pool, player) end end
	local function ordered(filter: (any) -> boolean, score: (any) -> number): { any }
		local result = {}
		for _, player in pool do if filter(player) then table.insert(result, player) end end
		table.sort(result, function(a, b) local left, right = score(a), score(b);if left ~= right then return left > right end;return a.playerId < b.playerId end)
		return result
	end
	local chosen = {}
	local options = {}
	local function add(player: any?, role: string)
		if not player or chosen[player.playerId] then return end
		chosen[player.playerId] = true
		table.insert(options, { OptionId = tostring(seed) .. ":" .. tostring(#options + 1), PlayerId = player.playerId, Name = player.displayName, Position = player.bestPosition, Overall = player.overall, Potential = player.potential, Country = player.country, TransferRole = role, Age = player.age, PlayStyles = table.clone(player.playStyles or {}) })
	end
	local safe = ordered(function(player) return player.bestPosition == weakness or table.find(player.positions or {}, weakness) ~= nil end, function(player) return player.overall * 100 + (tonumber(player.potential) or player.overall) end)
	add(safe[1], "SAFE UPGRADE")
	local youth = ordered(function(player) return not chosen[player.playerId] and (tonumber(player.age) or 99) <= 23 end, function(player) return ((tonumber(player.potential) or player.overall) - player.overall) * 100 - (tonumber(player.age) or 30) end)
	add(youth[1], "HIGH POTENTIAL")
	local specialist = ordered(function(player) return not chosen[player.playerId] and #(player.playStyles or {}) > 0 end, function(player) return #(player.playStyles or {}) * 100 + player.overall end)
	add(specialist[1], "SPECIALIST")
	if #options < 3 then
		local fallback = ordered(function(player) return not chosen[player.playerId] end, function(player) return player.overall * 100 + (tonumber(player.potential) or player.overall) end)
		for _, player in fallback do if #options >= 3 then break end;add(player, "SQUAD FIT") end
	end
	return options
end

function Service:GetAcademy(player: Player): (boolean, string, any?)
	local profile = self.Profiles:GetProfile(player)
	if not profile then return false, "Profile unavailable.", nil end
	local academy = state(profile).Academy
	local facilityLevel = math.clamp(math.floor(tonumber(profile.CampaignProgress and profile.CampaignProgress.Facilities and profile.CampaignProgress.Facilities.academy) or 0), 0, 3)
	local cycle = math.floor(os.time() / ClubDynastyConfig.AcademyCycleSeconds)
	if academy.CycleKey ~= tostring(cycle) then
		local previous = copy(academy)
		academy.CycleKey = tostring(cycle) academy.IntakeId = "academy:" .. tostring(player.UserId) .. ":" .. tostring(cycle) academy.GeneratedAt = os.time() academy.ExpiresAt = (cycle + 1) * ClubDynastyConfig.AcademyCycleSeconds academy.Options = academyOptions(profile, player.UserId, cycle, facilityLevel) academy.SignedOptionId = "" academy.SignReceipt = "" academy.FacilityLevel = facilityLevel
		if not self.Profiles:Save(player, true) then state(profile).Academy = previous;return false, "Academy intake could not be saved.", copy(previous) end
		analytics(player, "academy_intake_generated", { FacilityLevel = facilityLevel, Options = #academy.Options })
	end
	return true, "Academy intake loaded.", copy(academy)
end

function Service:SignAcademy(player: Player, optionId: string): (boolean, string, any?)
	local ok, message, academy = self:GetAcademy(player)
	if not ok then return false, message, nil end
	if academy.SignedOptionId ~= "" then return academy.SignedOptionId == optionId, academy.SignedOptionId == optionId and "Academy signing already secured." or "One academy player may be signed per intake.", academy end
	local option = nil
	for _, value in academy.Options do if value.OptionId == optionId then option = value break end end
	if not option then return false, "Choose a valid academy player.", academy end
	local profile = self.Profiles:GetProfile(player)
	local stored = state(profile).Academy
	local receipt = stored.IntakeId .. ":" .. option.OptionId
	if stored.SignReceipt == receipt or findGrant(profile, "AcademyGrantReceipt", receipt) then stored.SignedOptionId = option.OptionId;stored.SignReceipt = receipt;self.Profiles:Save(player, true);return true, option.Name .. " already joined the academy pathway.", copy(stored) end
	local added, card = self.Inventory:AddCard(player, academyDefinition(option), { Academy = true, AcademyIntakeId = stored.IntakeId, Potential = option.Potential, Age = option.Age, PreferredFoot = option.PreferredFoot, Height = option.Height, BodyProfile = option.BodyProfile, DevelopmentArchetype = option.Archetype, AcademyGrantReceipt = receipt })
	if not added then return false, "Academy signing failed.", academy end
	if card then card.location = "reserves" card.Location = "reserves" end
	stored.SignedOptionId = option.OptionId stored.SignReceipt = receipt table.insert(stored.History, 1, { IntakeId = stored.IntakeId, Option = copy(option), SignedAt = os.time() })
	self.Profiles:Save(player, true)
	analytics(player, "academy_player_signed", { Position = tostring(option.Position), OverallBand = math.floor((tonumber(option.Overall) or 0) / 5) * 5 })
	return true, option.Name .. " joined the academy pathway.", copy(stored)
end

function Service:GetStarterTransfer(player: Player): (boolean, string, any?)
	local profile = self.Profiles:GetProfile(player)
	if not profile then return false, "Profile unavailable.", nil end
	local transfer = state(profile).StarterTransfer
	if #transfer.Options == 0 then
		local previous = copy(transfer)
		transfer.ChoiceId = "starter:" .. tostring(player.UserId) transfer.GeneratedAt = os.time() transfer.Options = starterTransferOptions(profile, player.UserId * 37 + 11)
		if #transfer.Options ~= 3 or not self.Profiles:Save(player, true) then state(profile).StarterTransfer = previous;return false, "Starter transfer choices could not be saved.", copy(previous) end
		analytics(player, "starter_transfer_shown", { Options = #transfer.Options })
	end
	return true, "Starter transfer options loaded.", copy(transfer)
end

function Service:SelectStarterTransfer(player: Player, optionId: string): (boolean, string, any?)
	local ok, message, transfer = self:GetStarterTransfer(player)
	if not ok then return false, message, nil end
	local profile = self.Profiles:GetProfile(player)
	if not profile then return false, "Profile unavailable.", nil end
	local function persistTransfer(): (boolean, string, any?)
		profile.Onboarding.StarterTransferCompleted = true
		profile.Onboarding.StarterTransferSelected = true
		profile.Onboarding.Step = math.max(tonumber(profile.Onboarding.Step) or 1, 13)
		if self.TutorialProgress then
			local advanced, transitionMessage, tutorial = self.TutorialProgress:AdvancePostMatch(player, "TransferChoice", "DivisionIntroduction")
			if not advanced then return false, transitionMessage, tutorial end
		elseif not self.Profiles:Save(player, true) then
			return false, "Starter transfer checkpoint could not be saved.", nil
		end
		return true, "Starter transfer checkpoint saved.", nil
	end
	if transfer.SelectedOptionId ~= "" then
		if transfer.SelectedOptionId ~= optionId then return false, "Starter transfer already selected.", transfer end
		local persisted, persistMessage = persistTransfer()
		return persisted, persisted and "Starter transfer already secured." or persistMessage, transfer
	end
	local option = nil
	for _, value in transfer.Options do if value.OptionId == optionId then option = value break end end
	if not option then return false, "Choose a valid transfer.", transfer end
	local stored = state(profile).StarterTransfer
	local receipt = stored.ChoiceId .. ":" .. option.OptionId
	if stored.GrantReceipt == receipt or findGrant(profile, "StarterTransferGrantReceipt", receipt) then
		stored.SelectedOptionId = option.OptionId
		stored.GrantReceipt = receipt
		local persisted, persistMessage = persistTransfer()
		return persisted, persisted and option.Name .. " already signed for your club." or persistMessage, copy(stored)
	end
	local added = self.Inventory:AddCard(player, PlayerDatabase.Get(option.PlayerId), { StarterTransfer = true, GrantReceipt = receipt, StarterTransferGrantReceipt = receipt })
	if not added then return false, "Starter transfer grant failed.", transfer end
	stored.SelectedOptionId = option.OptionId stored.GrantReceipt = receipt
	local persisted, persistMessage = persistTransfer()
	if not persisted then return false, persistMessage, copy(stored) end
	analytics(player, "starter_transfer_selected", { Position = tostring(option.Position), OverallBand = math.floor((tonumber(option.Overall) or 0) / 5) * 5 })
	return true, option.Name .. " signed for your club.", copy(stored)
end

function Service:Handle(player: Player, action: string, payload: any): (boolean, string, any?)
	payload = type(payload) == "table" and payload or {}
	if action == "GetClubDynastyState" then local data = self:GetClientData(player) return data ~= nil, data and "Club Dynasty loaded." or "Profile unavailable.", data end
	local competitionId = tostring(payload.CompetitionId or "")
	if #competitionId > 64 then return false, "Invalid competition identifier.", nil end
	if action == "GetCompetitionState" then local data = self:GetClientData(player);return data ~= nil, data and "Competition state loaded." or "Profile unavailable.", data and data.Competitions[competitionId] or nil end
	if action == "StartCompetition" or action == "StartCompetitionRun" then return self:StartCompetition(player, competitionId) end
	if action == "StartCompetitionFixture" or action == "ResumeCompetitionMatch" then return self:StartFixture(player, competitionId, tostring(payload.Mode or "Manual")) end
	if action == "SimulateCompetitionFixture" then return self:SimulateFixture(player, competitionId) end
	if action == "AcknowledgeCompetitionPresentation" then return self:AcknowledgePresentation(player, tostring(payload.PresentationId or "")) end
	if action == "ClaimCompetitionReward" then return self:ClaimReward(player, competitionId) end
	if action == "GetTrophyRoom" then local data = self:GetClientData(player);if data then analytics(player, "trophy_room_viewed", { TrophyCount = (function() local count = 0;for _ in data.TrophyRoom do count += 1 end;return count end)() }) end;return data ~= nil, data and "Trophy room loaded." or "Profile unavailable.", data and data.TrophyRoom or nil end
	if action == "GetAcademyIntake" or action == "GetAcademyState" or action == "GenerateAcademyIntake" then return self:GetAcademy(player) end
	if action == "SignAcademyPlayer" then return self:SignAcademy(player, tostring(payload.OptionId or "")) end
	if action == "GetStarterTransfer" or action == "GetStarterTransferChoice" then return self:GetStarterTransfer(player) end
	if action == "SelectStarterTransfer" then return self:SelectStarterTransfer(player, tostring(payload.OptionId or "")) end
	return false, "Unsupported club dynasty action.", nil
end

return Service

--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.VTR.Shared.CampaignAscensionConfig)
local ClubLeagueTable = require(ReplicatedStorage.VTR.Shared.ClubLeagueTable)
local Calendar = require(ReplicatedStorage.VTR.Shared.ClubSeasonCalendar)
local LegacyConfig = require(ReplicatedStorage.VTR.Shared.VTRLiteConfig)
local TeamDatabase = require(script.Parent.Parent.Data.TeamDatabase)

local CampaignMigration = {}

local function copy(value: any): any
	if type(value) ~= "table" then return value end
	local result = {}
	for key, child in value do result[copy(key)] = copy(child) end
	return result
end

local function merge(target: any, template: any): (any, boolean)
	local changed = type(target) ~= "table"
	if type(target) ~= "table" then target = {} end
	for key, value in template do
		if target[key] == nil then
			target[key] = copy(value)
			changed = true
		elseif type(value) == "table" then
			if type(target[key]) == "table" then
				local _, childChanged = merge(target[key], value)
				changed = changed or childChanged
			else
				target[key] = copy(value)
				changed = true
			end
		end
	end
	return target, changed
end

local function countTierTeams(completedTeams: any, tierId: string): number
	if type(completedTeams) ~= "table" then return 0 end
	local count = 0
	for teamId, completed in completedTeams do
		if completed == true and string.find(tostring(teamId), tierId, 1, true) then count += 1 end
	end
	return count
end

local function highestLegacyClear(completedTeams: any, rewardsClaimed: any, unlocked: number): number
	local highest = math.clamp(unlocked - 1, 0, #LegacyConfig.CampaignDifficulties)
	for index, tier in LegacyConfig.CampaignDifficulties do
		local rewardKey = "campaign_tier_clear_" .. tostring(tier.Id)
		if type(rewardsClaimed) == "table" and rewardsClaimed[rewardKey] == true then highest = math.max(highest, index) end
		if countTierTeams(completedTeams, tostring(tier.Id)) >= 5 then highest = math.max(highest, index) end
	end
	return highest
end

local function legacyIsMeaningful(unlocked: number, completedTeams: any, rewardsClaimed: any): boolean
	return unlocked > 1 or type(completedTeams) == "table" and next(completedTeams) ~= nil or type(rewardsClaimed) == "table" and next(rewardsClaimed) ~= nil
end

local function normalizeLeagueTable(profile: any, progress: any): boolean
	local season = type(progress.ActiveSeason) == "table" and progress.ActiveSeason or nil
	if not season or type(season.LeagueFixtures) ~= "table" or #season.LeagueFixtures ~= Config.LeagueFixtureCount or type(season.LeagueTable) == "table" then return false end
	local userClubId = "user_club:" .. tostring(profile.Profile and profile.Profile.Avatar and profile.Profile.Avatar.UserId or 0)
	local participants = { { ClubId = userClubId, ClubName = tostring(profile.ClubMembership and profile.ClubMembership.Name or "YOUR CLUB"), Abbreviation = tostring(profile.ClubMembership and profile.ClubMembership.Abbreviation or "YOU"), Overall = Config.GetDivision(season.DivisionId).MinOverall, IsUser = true } }
	for _, fixture in season.LeagueFixtures do
		table.insert(participants, { ClubId = fixture.OpponentTeamId, ClubName = fixture.OpponentTeamName, Abbreviation = "AI", Overall = fixture.OpponentOverall, IsUser = false })
	end
	local leagueTable = ClubLeagueTable.Create(participants, tonumber(season.Seed) or 1)
	for day, matchday in leagueTable.Matchdays do
		if day > Config.LeagueFixtureCount then break end
		local scheduled = nil
		for _, candidate in matchday.Fixtures do if candidate.HomeClubId == userClubId or candidate.AwayClubId == userClubId then scheduled = candidate break end end
		local opponentId = scheduled.HomeClubId == userClubId and scheduled.AwayClubId or scheduled.HomeClubId
		for _, fixture in season.LeagueFixtures do
			if fixture.OpponentTeamId == opponentId then fixture.Index = day fixture.LeagueFixtureId = scheduled.FixtureId fixture.IsHome = scheduled.HomeClubId == userClubId break end
		end
	end
	table.sort(season.LeagueFixtures, function(first, second) return first.Index < second.Index end)
	season.UserClubId = userClubId
	season.LeagueTable = leagueTable
	for _, fixture in season.LeagueFixtures do
		if fixture.Played == true then ClubLeagueTable.CommitMatchday(leagueTable, fixture.Index, userClubId, tonumber(fixture.HomeScore) or 0, tonumber(fixture.AwayScore) or 0) end
	end
	season.LeaguePosition = ClubLeagueTable.Position(leagueTable, userClubId)
	return true
end

local function normalizeSeasonCalendar(profile: any, progress: any): boolean
	local season = type(progress.ActiveSeason) == "table" and progress.ActiveSeason or nil
	if not season then return false end
	local changed = false
	for index, fixture in season.LeagueFixtures or {} do
		if tonumber(fixture.CalendarDay) ~= Calendar.LeagueDay(index) then fixture.CalendarDay = Calendar.LeagueDay(index) changed = true end
	end
	if type(season.PreseasonFixtures) ~= "table" or #season.PreseasonFixtures ~= #Calendar.PreseasonDays then
		local selected = string.lower(tostring(season.WorldLeagueId or profile.ClubMode and profile.ClubMode.LeagueSelection and profile.ClubMode.LeagueSelection.LeagueId or ""))
		local candidates = {}
		for _, team in TeamDatabase.Teams do
			local country = string.lower(tostring(team.country or ""))
			local roster = TeamDatabase.GetRoster(team.teamId)
			if team.teamId ~= season.UserClubId and (selected == "" or not string.find(country, selected, 1, true)) and roster and #(roster.StartingXI or {}) >= 11 then table.insert(candidates, team) end
		end
		table.sort(candidates, function(a, b) return tostring(a.teamId) < tostring(b.teamId) end)
		if #candidates >= #Calendar.PreseasonDays and #(season.LeagueFixtures or {}) > 0 then
			season.PreseasonFixtures = {}
			local preseasonAlreadyPassed = season.Status ~= "Preseason" or (tonumber(season.LeagueFixturesCompleted) or 0) > 0
			local offset = (tonumber(season.Seed) or 1) % #candidates
			for index = 1, #Calendar.PreseasonDays do
				local source = season.LeagueFixtures[((index - 1) % #season.LeagueFixtures) + 1]
				local fixture = copy(source)
				local team = candidates[((offset + index - 1) % #candidates) + 1]
				local star = team.starPlayers and team.starPlayers[1]
				fixture.FixtureId = string.format("%s:preseason:%02d", tostring(season.SeasonId), index)
				fixture.Index = index fixture.OpponentTeamId = team.teamId fixture.OpponentTeamName = team.teamName fixture.OpponentOverall = team.overall
				fixture.OpponentCountry = team.country fixture.OpponentLeague = team.league fixture.Formation = team.formation or fixture.Formation
				fixture.StarPlayerId = star and star.playerId or "" fixture.StarPlayerName = star and star.displayName or "UNKNOWN"
				fixture.CalendarDay = Calendar.PreseasonDay(index) fixture.IsPreseason = true fixture.IsRecovery = false fixture.IsPromotionFinal = false
				fixture.LeagueFixtureId = nil fixture.Played = preseasonAlreadyPassed fixture.Result = preseasonAlreadyPassed and "Migrated" or nil fixture.HomeScore = 0 fixture.AwayScore = 0 fixture.MatchId = nil fixture.PlayedAt = 0 fixture.RewardGranted = preseasonAlreadyPassed fixture.StarsEarned = {}
				table.insert(season.PreseasonFixtures, fixture)
			end
			season.PreseasonFixturesCompleted = preseasonAlreadyPassed and #Calendar.PreseasonDays or 0
			if season.Status == "Preseason" then season.CurrentFixtureId = season.PreseasonFixtures[1].FixtureId end
			changed = true
		end
	end
	local preseason = profile.ClubMode and profile.ClubMode.Preseason
	if type(preseason) == "table" and type(preseason.Fixtures) == "table" then
		for index, scheduled in preseason.Fixtures do
			local fixture = season.PreseasonFixtures and season.PreseasonFixtures[index]
			if fixture then
				scheduled.Day = fixture.CalendarDay scheduled.Opponent = fixture.OpponentTeamName scheduled.OpponentTeamId = fixture.OpponentTeamId scheduled.CampaignFixtureId = fixture.FixtureId
				if fixture.Played == true then scheduled.Played = true scheduled.Result = scheduled.Result ~= "" and scheduled.Result or "Migrated" end
			end
		end
	end
	return changed
end

function CampaignMigration.Normalize(profile: any, timestamp: number?): (any, boolean)
	local changed = false
	local original = type(profile.CampaignProgress) == "table" and profile.CampaignProgress or {}
	local originalDataVersion = math.max(0, math.floor(tonumber(original.Version) or 0))
	local oldUnlocked = math.clamp(math.floor(tonumber(original.UnlockedDifficulty) or 1), 1, #LegacyConfig.CampaignDifficulties)
	local oldCompleted = type(original.CompletedTeams) == "table" and original.CompletedTeams or {}
	local oldRewards = type(original.RewardsClaimed) == "table" and original.RewardsClaimed or {}
	local progress, merged = merge(original, Config.CreateProgress())
	changed = changed or merged or type(profile.CampaignProgress) ~= "table"
	profile.CampaignProgress = progress
	if originalDataVersion == 1 then
		local oldHighest = math.clamp(math.floor(tonumber(progress.HighestUnlockedDivision) or 1), 1, 6)
		local mappedHighest = Config.LegacyDivisionIndexMapping[oldHighest] or 1
		if progress.HighestUnlockedDivision ~= mappedHighest then progress.HighestUnlockedDivision = mappedHighest changed = true end
		if type(progress.ActiveSeason) == "table" then
			local activeDefinition = Config.GetDivision(progress.ActiveSeason.DivisionId)
			if activeDefinition and progress.ActiveSeason.DivisionIndex ~= activeDefinition.Index then progress.ActiveSeason.DivisionIndex = activeDefinition.Index changed = true end
		end
	end
	local version = Config.DataVersion
	if progress.Version ~= version then progress.Version = version changed = true end
	local highest = math.clamp(math.floor(tonumber(progress.HighestUnlockedDivision) or 1), 1, #Config.Divisions)
	if progress.HighestUnlockedDivision ~= highest then progress.HighestUnlockedDivision = highest changed = true end
	local facilityPoints = math.max(0, math.floor(tonumber(progress.FacilityPoints) or 0))
	if progress.FacilityPoints ~= facilityPoints then progress.FacilityPoints = facilityPoints changed = true end
	local facilitySpent = math.max(0, math.floor(tonumber(progress.FacilityPointsSpent) or 0))
	if progress.FacilityPointsSpent ~= facilitySpent then progress.FacilityPointsSpent = facilitySpent changed = true end
	local trainingTokens = math.max(0, math.floor(tonumber(progress.CampaignTrainingTokens) or 0))
	if progress.CampaignTrainingTokens ~= trainingTokens then progress.CampaignTrainingTokens = trainingTokens changed = true end
	local trainingSequence = math.max(0, math.floor(tonumber(progress.CampaignTrainingTokenSequence) or 0))
	if progress.CampaignTrainingTokenSequence ~= trainingSequence then progress.CampaignTrainingTokenSequence = trainingSequence changed = true end
	for _, facilityId in Config.FacilityOrder do
		local level = math.clamp(math.floor(tonumber(progress.Facilities[facilityId]) or 0), 0, 3)
		if progress.Facilities[facilityId] ~= level then progress.Facilities[facilityId] = level changed = true end
	end
	if type(progress.ActiveProject) == "table" then
		if type(progress.ActiveProject.XPGrantLedger) ~= "table" then progress.ActiveProject.XPGrantLedger = {} changed = true end
		if type(progress.ActiveProject.AppliedNodeIds) ~= "table" then progress.ActiveProject.AppliedNodeIds = {} changed = true end
		local promotedSeasons = math.max(0, math.floor(tonumber(progress.ActiveProject.PromotedSeasons) or 0))
		if progress.ActiveProject.PromotedSeasons ~= promotedSeasons then progress.ActiveProject.PromotedSeasons = promotedSeasons changed = true end
	end
	if progress.ActiveProject == nil and type(progress.ActiveSeason) == "table" and progress.ActiveSeason.PendingProjectUpgrade ~= nil then
		progress.ActiveSeason.PendingProjectUpgrade = nil
		changed = true
	end
	for _, lifetime in progress.ProjectLifetimeByCard do
		if type(lifetime) == "table" then
			if type(lifetime.AppliedNodes) ~= "table" then lifetime.AppliedNodes = {} changed = true end
			local promotedSeasons = math.max(0, math.floor(tonumber(lifetime.PromotedSeasons) or 0))
			if lifetime.PromotedSeasons ~= promotedSeasons then lifetime.PromotedSeasons = promotedSeasons changed = true end
		end
	end
	changed = normalizeLeagueTable(profile, progress) or changed
	changed = normalizeSeasonCalendar(profile, progress) or changed
	local activeMastery = progress.Mastery and progress.Mastery.Active
	if type(activeMastery) == "table" then
		if type(activeMastery.Formations) ~= "table" then activeMastery.Formations = {} changed = true end
		if type(activeMastery.FormationByFixture) ~= "table" then activeMastery.FormationByFixture = {} changed = true end
	end
	while #progress.History > Config.HistoryLimit do table.remove(progress.History) changed = true end
	local migrationVersion = tonumber(progress.MigrationVersion) or 0
	if migrationVersion >= Config.ProfileMigrationVersion then return progress, changed end

	progress.Legacy.UnlockedDifficulty = oldUnlocked
	progress.Legacy.CompletedTeams = copy(oldCompleted)
	progress.Legacy.RewardsClaimed = copy(oldRewards)
	local highestCleared = highestLegacyClear(oldCompleted, oldRewards, oldUnlocked)
	progress.Legacy.HighestClearedLegacyTier = highestCleared
	progress.Legacy.MigratedAt = timestamp or os.time()
	local meaningful = legacyIsMeaningful(oldUnlocked, oldCompleted, oldRewards)
	if meaningful then
		local mappedTier = math.max(oldUnlocked, highestCleared)
		local divisionIndex = Config.LegacyTierMapping[math.clamp(mappedTier, 1, 12)] or 1
		progress.HighestUnlockedDivision = math.max(progress.HighestUnlockedDivision, divisionIndex)
		progress.Placement.Completed = true
		progress.Placement.AssignedDivision = Config.Divisions[progress.HighestUnlockedDivision].Id
		progress.Placement.Result = "Legacy"
		progress.Placement.Reason = "Legacy Campaign progress preserved"
		progress.Placement.CompletedAt = progress.Legacy.MigratedAt
		for tierIndex = 1, highestCleared do
			local recordIndex = Config.LegacyTierMapping[tierIndex]
			local division = recordIndex and Config.Divisions[recordIndex]
			if division then progress.DivisionRecords[division.Id].LegacyCleared = true end
		end
		local legacyPoints = math.min(6, math.floor(highestCleared / 2))
		if progress.FacilityLedger.legacy_migration ~= true then
			progress.FacilityPoints += legacyPoints
			progress.FacilityLedger.legacy_migration = true
		end
		if progress.LegacyHistoryGranted ~= true then
			table.insert(progress.History, 1, {
				Type = "LegacyMigration", Badge = "CLUB LEAGUE LEGACY", LegacyTier = highestCleared,
				DivisionId = Config.Divisions[divisionIndex].Id, FacilityPoints = legacyPoints, CompletedAt = progress.Legacy.MigratedAt,
			})
			progress.LegacyHistoryGranted = true
		end
	end
	progress.MigrationVersion = Config.ProfileMigrationVersion
	changed = true
	return progress, changed
end

function CampaignMigration.Copy(value: any): any
	return copy(value)
end

function CampaignMigration.ClientSummary(progress: any): any
	progress = type(progress) == "table" and progress or {}
	local placement = type(progress.Placement) == "table" and progress.Placement or {}
	local season = type(progress.ActiveSeason) == "table" and progress.ActiveSeason or nil
	local project = type(progress.ActiveProject) == "table" and progress.ActiveProject or nil
	return {
		Version = progress.Version,
		HighestUnlockedDivision = progress.HighestUnlockedDivision,
		Placement = { Completed = placement.Completed == true, AssignedDivision = placement.AssignedDivision, Result = placement.Result },
		ActiveSeason = season and {
			SeasonId = season.SeasonId, DivisionId = season.DivisionId, SeasonNumber = season.SeasonNumber,
			Status = season.Status, Points = season.Points, Stars = season.Stars,
			ScoutingFocus = season.ScoutingFocus, ProjectDecision = season.ProjectDecision,
			PendingProjectUpgrade = season.PendingProjectUpgrade and true or nil,
			PendingPromotionChoice = type(season.PendingPromotionChoice) == "table" and season.PendingPromotionChoice.Claimed ~= true and true or nil,
		} or nil,
		ActiveProject = project and {
			CardInstanceId = project.CardInstanceId, PlayerName = project.PlayerName,
			XP = project.XP, CurrentMilestone = project.CurrentMilestone,
		} or nil,
		HasPendingMatch = type(progress.PendingMatch) == "table" and progress.PendingMatch.ResultState ~= "Committed",
	}
end

return CampaignMigration

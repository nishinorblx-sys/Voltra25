--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ClubDynastyConfig = require(ReplicatedStorage.VTR.Shared.ClubDynastyConfig)
local TutorialProgressService = require(script.Parent.TutorialProgressService)

local Migration = {}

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
			local normalized, childChanged = merge(target[key], value)
			target[key] = normalized
			changed = changed or childChanged
		end
	end
	return target, changed
end

local function normalizeOnboarding(profile: any): boolean
	local changed = false
	profile.Onboarding = type(profile.Onboarding) == "table" and profile.Onboarding or {}
	local onboarding = profile.Onboarding
	if profile.OnboardingCompleted == true and onboarding.Complete ~= true then onboarding.Complete = true changed = true end
	local defaults = {
		TacticalIdentity = "balanced_rival",
		TacticalIdentityConfigured = false,
		GuidedDrillsCompleted = false,
		ClubFoundationMatchCompleted = false,
		StarterTransferSelected = false,
		DivisionIntroductionAcknowledged = false,
		TutorialContext = "ClubFoundation",
		TutorialStage = 0,
		TutorialCompleted = false,
		TutorialMatchScenario = "second_half_level",
		ResultLedger = {},
		RewardLedger = {},
	}
	for key, value in defaults do
		if onboarding[key] == nil then onboarding[key] = copy(value) changed = true end
	end
	local _, tutorialChanged = TutorialProgressService.Normalize(profile)
	changed = tutorialChanged or changed
	if onboarding.Complete == true then
		for _, key in { "TacticalIdentityConfigured", "GuidedDrillsCompleted", "ClubFoundationMatchCompleted", "StarterTransferSelected", "StarterTransferCompleted", "DivisionIntroductionAcknowledged", "DivisionIntroduced", "TutorialCompleted" } do
			if onboarding[key] ~= true then onboarding[key] = true changed = true end
		end
	end
	return changed
end

local function normalizePlayability(profile: any): boolean
	local changed = false
	profile.PlayabilityProgress = type(profile.PlayabilityProgress) == "table" and profile.PlayabilityProgress or {}
	local progress = profile.PlayabilityProgress
	local completed = math.max(0, math.floor(tonumber(progress.CompletedClubLeagueMatches) or tonumber(progress.CompletedMatches) or 0))
	local foundation = progress.ClubFoundationCompleted == true or profile.Onboarding and profile.Onboarding.Complete == true
	local fields = {
		Version = 3,
		ClubFoundationCompleted = foundation,
		FirstClubLeagueMatchCompleted = progress.FirstClubLeagueMatchCompleted == true or completed >= 1,
		CompletedClubLeagueMatches = completed,
		FirstPromotionCompleted = progress.FirstPromotionCompleted == true,
		CompeteUnlocked = progress.CompeteUnlocked == true or progress.LegacyAccessGranted == true or progress.FirstWorldCupRunCompleted == true or completed >= 3,
	}
	for key, value in fields do if progress[key] ~= value then progress[key] = value changed = true end end
	return changed
end

local function linkLegacy(profile: any, dynasty: any, timestamp: number): boolean
	local changed = false
	local migration = dynasty.Migration
	if migration.LegacyWorldCupHistoryLinked ~= true then
		for _, history in type(profile.WorldCupHistory) == "table" and profile.WorldCupHistory or {} do
			local completedAt = tonumber(history.CompletedAt or history.FinishedAt or history.CreatedAt) or timestamp
			local id = "nations:" .. tostring(history.Id or history.CreatedAt or history.CompletedAt or history.FinishedAt or #dynasty.CompetitionHistory + 1)
			local exists = false
			for _, entry in dynasty.CompetitionHistory do if entry.Id == id then exists = true break end end
			if not exists then
				table.insert(dynasty.CompetitionHistory, {
					Id = id, CompetitionId = "global_nations_cup", Legacy = true, CompletedAt = completedAt,
					Status = history.Winner == history.Country and "Champion" or "Complete", Summary = copy(history),
				})
			end
			if history.Winner == history.Country then
				local trophy = dynasty.TrophyRoom.global_nations_cup
				if not trophy then dynasty.TrophyRoom.global_nations_cup = { TrophyInstanceId = "global_nations_cup:" .. id, TrophyId = "global_nations_cup", TrophyType = "NationsCup", CompetitionId = "global_nations_cup", WonAt = completedAt, LastWonAt = completedAt, LastRunId = id, Country = history.Country, Count = 1 }
				elseif trophy.LastRunId ~= id then trophy.Count = math.max(1, tonumber(trophy.Count) or 1) + 1;trophy.LastWonAt = math.max(tonumber(trophy.LastWonAt) or 0, completedAt);trophy.LastRunId = id end
			end
		end
		local nations = dynasty.TrophyRoom.global_nations_cup
		if nations then dynasty.ClubRecords.NationsTitles = math.max(tonumber(dynasty.ClubRecords.NationsTitles) or 0, tonumber(nations.Count) or 1) end
		migration.LegacyWorldCupHistoryLinked = true
		changed = true
	end
	if migration.LegacyAscensionLinked ~= true then
		local campaign = type(profile.CampaignProgress) == "table" and profile.CampaignProgress or {}
		if campaign.AscensionChampion == true then
			dynasty.Reputation = math.max(tonumber(dynasty.Reputation) or 0, 1000)
			dynasty.ClubLevel = math.max(tonumber(dynasty.ClubLevel) or 1, 10)
			dynasty.Qualifications.continental_crown = dynasty.Qualifications.continental_crown or { Source = "Legacy Division 1 champion", EarnedAt = timestamp, Consumed = false }
			dynasty.TrophyRoom.club_league_title = dynasty.TrophyRoom.club_league_title or { TrophyInstanceId = "club_league_title:legacy", TrophyId = "club_league_title", TrophyType = "LeagueTitle", CompetitionId = "club_league", WonAt = timestamp, LastWonAt = timestamp, LastSeasonId = "legacy", DivisionId = "voltra_masters", Legacy = true, Count = math.max(1, tonumber(campaign.DivisionRecords and campaign.DivisionRecords.voltra_masters and campaign.DivisionRecords.voltra_masters.Titles) or 1) }
		end
		migration.LegacyAscensionLinked = true
		changed = true
	end
	return changed
end

local function refreshDailyBoard(profile: any, dynasty: any, timestamp: number): boolean
	local dayKey = tostring(math.floor(timestamp / 86400))
	if dynasty.DailyFootballBoard.DayKey == dayKey then return false end
	local items = {}
	local season = profile.CampaignProgress and profile.CampaignProgress.ActiveSeason
	if type(season) == "table" then
		for _, fixture in season.LeagueFixtures or {} do
			if fixture.Played ~= true then table.insert(items, { Id = "next_fixture:" .. tostring(fixture.FixtureId), Type = "NextFixture", Priority = 10, Title = "NEXT CLUB LEAGUE FIXTURE", Detail = tostring(fixture.OpponentTeamName or "Opponent") .. "  /  OVR " .. tostring(fixture.OpponentOverall or "--"), Route = "Club" });break end
		end
	end
	for _, objective in profile.Objectives or {} do
		if tostring(objective.cadence or "") == "Daily" and objective.status ~= "claimed" then table.insert(items, { Id = "objective:" .. tostring(objective.objectiveId), Type = "Objective", Priority = 30, Title = tostring(objective.title or "DAILY OBJECTIVE"), Detail = tostring(objective.description or "") .. "  /  " .. tostring(objective.progress or 0) .. "/" .. tostring(objective.target or 1), Route = "Play" });break end
	end
	local academy = dynasty.Academy
	if type(academy) == "table" and #academy.Options > 0 and (tonumber(academy.ExpiresAt) or 0) > timestamp then table.insert(items, { Id = "academy:" .. tostring(academy.IntakeId), Type = "Academy", Priority = 20, Title = "ACADEMY REPORT READY", Detail = tostring(#academy.Options) .. " prospects available", Route = "Club", Tab = "Academy" }) end
	local rivalry = dynasty.Rivalry
	if type(rivalry) == "table" and rivalry.ClubId ~= "" then table.insert(items, { Id = "rivalry:" .. rivalry.ClubId, Type = "Rivalry", Priority = 40, Title = "RIVALRY UPDATE", Detail = tostring(rivalry.ClubName) .. "  /  " .. tostring(rivalry.Wins or 0) .. "W " .. tostring(rivalry.Draws or 0) .. "D " .. tostring(rivalry.Losses or 0) .. "L", Route = "Club" }) end
	for id, run in dynasty.Competitions do if type(run) == "table" and run.Status == "Active" then table.insert(items, { Id = "competition:" .. id, Type = "Competition", Priority = 15, Title = string.upper(id:gsub("_", " ")), Detail = string.upper(tostring(run.Stage or "ACTIVE")), Route = "Compete" }) end end
	if dynasty.PendingPresentation[1] then table.insert(items, { Id = "presentation:" .. tostring(dynasty.PendingPresentation[1].Id or 1), Type = "Presentation", Priority = 5, Title = "CLUB PRESENTATION READY", Detail = tostring(dynasty.PendingPresentation[1].Type or "Club update"), Route = "Club" }) end
	table.sort(items, function(a, b) if a.Priority ~= b.Priority then return a.Priority < b.Priority end return a.Id < b.Id end)
	dynasty.DailyFootballBoard = { DayKey = dayKey, GeneratedAt = timestamp, Items = items, Acknowledged = {} }
	return true
end

function Migration.Normalize(profile: any, timestamp: number?): (any, boolean)
	local now = timestamp or os.time()
	local dynasty, changed = merge(profile.ClubDynasty, ClubDynastyConfig.CreateState())
	profile.ClubDynasty = dynasty
	if dynasty.Version ~= ClubDynastyConfig.DataVersion then dynasty.Version = ClubDynastyConfig.DataVersion changed = true end
	if (tonumber(dynasty.Migration.Version) or 0) < ClubDynastyConfig.DataVersion then
		dynasty.Migration.Version = ClubDynastyConfig.DataVersion
		dynasty.Migration.MigratedAt = now
		changed = true
	end
	changed = normalizeOnboarding(profile) or changed
	changed = normalizePlayability(profile) or changed
	profile.UIState = type(profile.UIState) == "table" and profile.UIState or {}
	local normalizedRoute = ClubDynastyConfig.NormalizeRoute(profile.UIState.LastPage)
	if profile.UIState.LastPage ~= normalizedRoute then profile.UIState.LastPage = normalizedRoute changed = true end
	changed = linkLegacy(profile, dynasty, now) or changed
	changed = refreshDailyBoard(profile, dynasty, now) or changed
	while #dynasty.CompetitionHistory > 40 do table.remove(dynasty.CompetitionHistory) changed = true end
	while #dynasty.PendingPresentation > 20 do table.remove(dynasty.PendingPresentation) changed = true end
	return dynasty, changed
end

function Migration.Copy(value: any): any
	return copy(value)
end

function Migration.ClientSummary(profile: any): any
	local dynasty = type(profile.ClubDynasty) == "table" and profile.ClubDynasty or ClubDynastyConfig.CreateState()
	return {
		Version = dynasty.Version,
		Reputation = dynasty.Reputation,
		ClubLevel = dynasty.ClubLevel,
		CurrentSeasonKey = dynasty.CurrentSeasonKey,
		Qualifications = copy(dynasty.Qualifications),
		Competitions = copy(dynasty.Competitions),
		CompetitionHistory = copy(dynasty.CompetitionHistory),
		TrophyRoom = copy(dynasty.TrophyRoom),
		ClubRecords = copy(dynasty.ClubRecords),
		Rivalry = copy(dynasty.Rivalry),
		Academy = copy(dynasty.Academy),
		StarterTransfer = copy(dynasty.StarterTransfer),
		DailyFootballBoard = copy(dynasty.DailyFootballBoard),
		Tokens = copy(dynasty.Tokens),
		PendingPresentation = copy(dynasty.PendingPresentation),
	}
end

return Migration

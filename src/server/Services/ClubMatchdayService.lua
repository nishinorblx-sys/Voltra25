--!strict

local TeamDatabase = require(script.Parent.Parent.Data.TeamDatabase)

local Service = {}

local function copy(value: any): any
	if type(value) ~= "table" then return value end
	local result = {}
	for key, child in value do result[copy(key)] = copy(child) end
	return result
end

local function publicPlayer(player: any, index: number): any
	return {
		Number = index,
		PlayerId = tostring(player.playerId or player.PlayerId or player.cardInstanceId or player.Id or ""),
		Name = tostring(player.displayName or player.Name or player.shortName or player.ShortName or "UNKNOWN PLAYER"),
		ShortName = tostring(player.shortName or player.ShortName or player.displayName or player.Name or "UNKNOWN"),
		Position = tostring(player.bestPosition or player.ExpectedPosition or player.Position or player.PositionSlot or "--"),
		Overall = math.clamp(math.floor(tonumber(player.overall or player.Rating or player.Overall) or 0), 0, 99),
	}
end

local function publicXI(players: any): any
	local result = {}
	for index, player in type(players) == "table" and players or {} do
		if index > 11 then break end
		table.insert(result, publicPlayer(player, index))
	end
	return result
end

local function badgeIdentity(team: any): any
	local colors = type(team.colors) == "table" and team.colors or {}
	local identity = type(team.BadgeIdentity) == "table" and team.BadgeIdentity or type(team.badgeIdentity) == "table" and team.badgeIdentity or {}
	return {
		PrimaryColor = identity.PrimaryColor or colors.Primary or "B7FF1A",
		SecondaryColor = identity.SecondaryColor or colors.Secondary or "050505",
		AccentColor = identity.AccentColor or colors.Accent or "D9D9D9",
		BadgePreset = identity.BadgePreset or team.badgePreset or "Modern",
		BadgeShape = identity.BadgeShape or (team.badgePreset == "GeneratedHex" and "Hex" or "Shield"),
		BadgeSymbol = identity.BadgeSymbol or "Volt V",
		BadgeColorBehavior = identity.BadgeColorBehavior or "Tri Color",
	}
end

local function publicTeam(team: any, formation: any, players: any): any
	return {
		TeamId = tostring(team.teamId or ""),
		Name = tostring(team.teamName or "YOUR CLUB"),
		Abbreviation = tostring(team.logo or "VTR"),
		Overall = math.clamp(math.floor(tonumber(team.overall) or 0), 0, 99),
		Formation = tostring(formation or team.formation or "4-3-3"),
		Colors = copy(team.colors or {}),
		BadgeIdentity = badgeIdentity(team),
		StartingXI = publicXI(players),
	}
end

local function currentSchedule(profile: any): any?
	local clubMode = type(profile.ClubMode) == "table" and profile.ClubMode or {}
	local calendar = type(clubMode.ClubCalendar) == "table" and clubMode.ClubCalendar or {}
	local preseason = type(clubMode.Preseason) == "table" and clubMode.Preseason or {}
	local day = math.max(1, math.floor(tonumber(calendar.CurrentDay) or 1))
	for _, scheduled in type(preseason.Fixtures) == "table" and preseason.Fixtures or {} do
		if tonumber(scheduled.Day) == day and scheduled.Played ~= true then return scheduled end
	end
	local progress = type(profile.CampaignProgress) == "table" and profile.CampaignProgress or {}
	local season = type(progress.ActiveSeason) == "table" and progress.ActiveSeason or {}
	for _, collection in { season.PreseasonFixtures, season.LeagueFixtures } do
		for _, scheduled in type(collection) == "table" and collection or {} do
			if tonumber(scheduled.CalendarDay) == day and scheduled.Played ~= true then return scheduled end
		end
	end
	if day == 7 and #(type(preseason.Fixtures) == "table" and preseason.Fixtures or {}) == 0 then
		return { FixtureId = "preseason:pending:1", Day = day, Played = false }
	end
	return nil
end

function Service.Public(profile: any, roster: any?, fixture: any?): any?
	if type(profile) ~= "table" or type(roster) ~= "table" or type(roster.Team) ~= "table" or type(fixture) ~= "table" then return nil end
	local scheduled = currentSchedule(profile)
	if not scheduled then return nil end
	local opponent = TeamDatabase.GetRoster(tostring(fixture.OpponentTeamId or ""))
	if not opponent or type(opponent.Team) ~= "table" or #(opponent.StartingXI or {}) < 11 or #(roster.StartingXI or {}) < 11 then return nil end
	local day = math.max(1, math.floor(tonumber(profile.ClubMode.ClubCalendar.CurrentDay) or 1))
	return {
		Active = true,
		Day = day,
		RevealKey = tostring(day) .. ":" .. tostring(fixture.FixtureId or scheduled.FixtureId or "fixture"),
		FixtureId = tostring(fixture.FixtureId or ""),
		CalendarFixtureId = tostring(scheduled.FixtureId or ""),
		Competition = fixture.IsPreseason and "PRESEASON FRIENDLY" or fixture.IsPromotionFinal and "PROMOTION FINAL" or fixture.IsRecovery and "RECOVERY MATCH" or "CLUB LEAGUE",
		IsHome = fixture.IsHome ~= false,
		Home = publicTeam(roster.Team, roster.Formation, roster.StartingXI),
		Away = publicTeam(opponent.Team, opponent.Formation, opponent.StartingXI),
	}
end

function Service.SyncCalendarSchedule(profile: any, season: any): number
	if type(profile) ~= "table" or type(season) ~= "table" then return 0 end
	local preseason = profile.ClubMode and profile.ClubMode.Preseason
	if type(preseason) ~= "table" or type(preseason.Fixtures) ~= "table" then return 0 end
	local synced = 0
	for index, scheduled in preseason.Fixtures do
		local fixture = season.PreseasonFixtures and season.PreseasonFixtures[index]
		if not fixture then break end
		scheduled.Day = fixture.CalendarDay or scheduled.Day
		scheduled.Opponent = fixture.OpponentTeamName
		scheduled.OpponentTeamId = fixture.OpponentTeamId
		scheduled.OpponentOverall = fixture.OpponentOverall
		scheduled.OpponentBadgeIdentity = copy(fixture.OpponentBadgeIdentity)
		scheduled.OpponentColors = copy(fixture.OpponentColors)
		scheduled.Formation = fixture.Formation
		scheduled.TacticLabel = fixture.TacticLabel
		scheduled.StarPlayerName = fixture.StarPlayerName
		scheduled.KeyPlayer = copy(fixture.KeyPlayer)
		scheduled.Strengths = copy(fixture.Strengths)
		scheduled.Weaknesses = copy(fixture.Weaknesses)
		scheduled.ScoutSummary = fixture.Strength and ("Primary strength: " .. tostring(fixture.Strength) .. ". Vulnerability: " .. tostring(fixture.Weakness or "balanced defensive spacing") .. ".") or scheduled.ScoutSummary
		scheduled.CampaignFixtureId = fixture.FixtureId
		synced += 1
	end
	return synced
end

function Service.CompleteCurrentSchedule(profile: any, fixture: any, result: string, homeScore: number, awayScore: number): boolean
	if type(profile) ~= "table" or type(fixture) ~= "table" then return false end
	local clubMode = type(profile.ClubMode) == "table" and profile.ClubMode or {}
	local calendar = type(clubMode.ClubCalendar) == "table" and clubMode.ClubCalendar or {}
	local day = math.max(1, math.floor(tonumber(calendar.CurrentDay) or 1))
	local scheduled = nil
	for _, candidate in clubMode.Preseason and clubMode.Preseason.Fixtures or {} do
		if tonumber(candidate.Day) == day and (candidate.CampaignFixtureId == nil or candidate.CampaignFixtureId == fixture.FixtureId) then scheduled = candidate break end
	end
	if not scheduled and tonumber(fixture.CalendarDay) == day then scheduled = fixture end
	if not scheduled then return false end
	scheduled.Played = true
	scheduled.Result = result
	scheduled.HomeScore = homeScore
	scheduled.AwayScore = awayScore
	scheduled.CampaignFixtureId = fixture.FixtureId
	return true
end

return Service

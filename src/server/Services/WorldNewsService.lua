--!strict

local TeamDatabase = require(script.Parent.Parent.Data.TeamDatabase)
local TeamLogoGenerator = require(script.Parent.Parent.Data.TeamLogoGenerator)
local Catalog = require(script.Parent.Parent.Data.WorldNewsCatalog)

local Service = {}

local REPORTERS = {
	Club = { "CLUB MEDIA", "TRAINING GROUND", "FIRST-TEAM DESK", "THE MANAGER'S OFFICE" },
	Nation = { "NATION DESK", "LEAGUE CENTRAL", "FOOTBALL AUTHORITY", "MATCHDAY RADIO" },
	Global = { "VOLTRA WORLD", "GLOBAL TRANSFER DESK", "CONTINENTAL FOOTBALL", "THE WORLD GAME" },
}

local function copy(value: any): any
	if type(value) ~= "table" then return value end
	local result = {}
	for key, child in value do result[copy(key)] = copy(child) end
	return result
end

local function hash(value: string): number
	local result = 2166136261
	for index = 1, #value do
		result = bit32.bxor(result, string.byte(value, index))
		result = bit32.band(result * 16777619, 0x7fffffff)
	end
	return math.max(1, result)
end

local function cardId(card: any): string return tostring(card and (card.cardInstanceId or card.Id or card.playerId) or "") end
local function cardName(card: any): string return tostring(card and (card.displayName or card.Name or card.shortName) or "PLAYER") end
local function cardOverall(card: any): number return math.clamp(math.floor(tonumber(card and (card.overall or card.Rating or card.Overall)) or 0), 0, 99) end

local function publicPlayer(card: any, team: any?): any?
	if type(card) ~= "table" then return nil end
	local appearance = card.appearance or card.Appearance
	local portraitSeed = card.portraitSeed or card.PortraitSeed
	if type(appearance) ~= "table" or type(portraitSeed) ~= "number" then return nil end
	local colors = team and team.colors or {}
	return {
		playerId = tostring(card.playerId or card.PlayerId or cardId(card)), displayName = cardName(card), shortName = tostring(card.shortName or cardName(card)),
		bestPosition = tostring(card.bestPosition or card.Position or "--"), overall = cardOverall(card), portraitSeed = portraitSeed,
		appearance = copy(appearance), club = tostring(team and team.teamName or card.club or ""),
		PortraitKit = colors and { Primary = colors.Primary, Secondary = colors.Secondary, Accent = colors.Accent } or nil,
	}
end

local function clubName(profile: any): string
	local identity = type(profile.ClubMembership) == "table" and profile.ClubMembership or {}
	local value = tostring(identity.Name or identity.ClubName or "YOUR CLUB")
	return value ~= "" and value or "YOUR CLUB"
end

local function selectedCountry(profile: any): string
	local selected = string.lower(tostring(profile.ClubMode.LeagueSelection.LeagueId or "england"))
	for _, country in TeamDatabase.GetCountries() do if string.lower(country.Country) == selected or string.find(string.lower(country.Country), selected, 1, true) then return country.Country end end
	return "England"
end

local function world(profile: any): any
	local simulation = profile.ClubMode.WorldSimulation
	simulation.Seed = math.floor(tonumber(simulation.Seed) or 77125)
	simulation.Day = math.max(1, math.floor(tonumber(simulation.Day) or 1))
	simulation.LastProcessedDay = math.max(0, math.floor(tonumber(simulation.LastProcessedDay) or 0))
	simulation.Leagues = type(simulation.Leagues) == "table" and simulation.Leagues or {}
	simulation.Results = type(simulation.Results) == "table" and simulation.Results or {}
	simulation.Transfers = type(simulation.Transfers) == "table" and simulation.Transfers or {}
	simulation.Trophies = type(simulation.Trophies) == "table" and simulation.Trophies or {}
	simulation.TopScorers = type(simulation.TopScorers) == "table" and simulation.TopScorers or {}
	return simulation
end

local function ensureLeagues(profile: any): any
	local simulation = world(profile)
	for _, country in TeamDatabase.GetCountries() do
		if type(simulation.Leagues[country.Country]) ~= "table" then
			local teams = {}
			for index, team in TeamDatabase.GetSummaries(country.Country) do
				if index > 12 then break end
				table.insert(teams, {
					TeamId = team.teamId, Name = team.teamName, Abbreviation = team.logo, Overall = team.overall,
					Colors = copy(team.colors), BadgeIdentity = copy(team.BadgeIdentity or team.badgeIdentity),
					BadgePreset = team.badgePreset, Generated = team.generated,
					BadgeImage = team.BadgeImage or team.badgeImage or team.LogoImage or team.logoImage,
					FlagImage = team.FlagImage or team.flagImage,
					Played = 0, Won = 0, Drawn = 0, Lost = 0, GF = 0, GA = 0, Points = 0,
				})
			end
			simulation.Leagues[country.Country] = { Country = country.Country, Season = 1, Matchday = 0, Teams = teams }
		end
		for _, team in simulation.Leagues[country.Country].Teams or {} do
			local identity = type(team.BadgeIdentity) == "table" and team.BadgeIdentity or {}
			if tonumber(identity.LogoVersion) ~= TeamLogoGenerator.Version then
				local generated = TeamLogoGenerator.Generate(team.Name, country.Country, simulation.Leagues[country.Country].League, team.Generated == true)
				team.Abbreviation = generated.Abbreviation
				team.Colors = copy(generated.Colors)
				team.BadgeIdentity = copy(generated.BadgeIdentity)
				team.BadgePreset = generated.BadgeIdentity.BadgePreset
			end
		end
	end
	return simulation
end

local function resultFor(team: any, goalsFor: number, goalsAgainst: number)
	team.Played += 1 team.GF += goalsFor team.GA += goalsAgainst
	if goalsFor > goalsAgainst then team.Won += 1 team.Points += 3 elseif goalsFor == goalsAgainst then team.Drawn += 1 team.Points += 1 else team.Lost += 1 end
end

local function leagueOrder(league: any): any
	local ordered = table.clone(league.Teams or {})
	table.sort(ordered, function(a, b)
		if a.Points ~= b.Points then return a.Points > b.Points end
		local differenceA, differenceB = a.GF - a.GA, b.GF - b.GA
		if differenceA ~= differenceB then return differenceA > differenceB end
		if a.GF ~= b.GF then return a.GF > b.GF end
		return tostring(a.Name) < tostring(b.Name)
	end)
	return ordered
end

local function graphicTeam(team: any): any
	team = type(team) == "table" and team or {}
	local colors = type(team.Colors) == "table" and team.Colors or type(team.colors) == "table" and team.colors or {}
	local identity = type(team.BadgeIdentity) == "table" and team.BadgeIdentity or type(team.badgeIdentity) == "table" and team.badgeIdentity or {}
	local name = tostring(team.Name or team.teamName or "CLUB")
	local generated = TeamLogoGenerator.Generate(name, team.Country or team.country, team.League or team.league, team.Generated == true or team.generated == true)
	if tonumber(identity.LogoVersion) ~= TeamLogoGenerator.Version then
		identity = generated.BadgeIdentity
		colors = generated.Colors
	end
	return {
		TeamId = tostring(team.TeamId or team.teamId or ""), Name = name, Abbreviation = tostring(identity.BadgeText or team.Abbreviation or team.logo or generated.Abbreviation),
		BadgeImage = team.BadgeImage or team.badgeImage or team.LogoImage or team.logoImage,
		FlagImage = team.FlagImage or team.flagImage,
		BadgeIdentity = {
			PrimaryColor = identity.PrimaryColor or colors.Primary or "B7FF1A", SecondaryColor = identity.SecondaryColor or colors.Secondary or "050505", AccentColor = identity.AccentColor or colors.Accent or "D9D9D9",
			BadgePreset = identity.BadgePreset or "Modern", BadgeShape = identity.BadgeShape or "Shield", BadgeSymbol = identity.BadgeSymbol or "Star", BadgeColorBehavior = identity.BadgeColorBehavior or "Tri Color",
			BadgeText = identity.BadgeText or generated.Abbreviation, BadgePattern = identity.BadgePattern or "Halves",
			LogoVersion = TeamLogoGenerator.Version, IdentitySource = identity.IdentitySource or "GeneratedClub",
		},
	}
end

local function tableRows(ordered: any, limit: number?): any
	local rows = {}
	for index = 1, math.min(limit or 4, #ordered) do
		local team = ordered[index]
		table.insert(rows, { Name = team.Name, Points = team.Points, Played = team.Played, GoalDifference = team.GF - team.GA })
	end
	return rows
end

local function userClubGraphic(profile: any): any
	local identity = type(profile.ClubMembership) == "table" and profile.ClubMembership or {}
	return {
		Name = clubName(profile), Abbreviation = tostring(identity.Abbreviation or "VTR"), BadgeIdentity = copy(identity),
		BadgeImage = identity.BadgeImage or identity.badgeImage or identity.LogoImage or identity.logoImage,
		FlagImage = identity.FlagImage or identity.flagImage,
	}
end

local function opponentGraphic(teamId: any, name: any): any
	local team = TeamDatabase.Get(tostring(teamId or ""))
	if team then return graphicTeam(team) end
	return { Name = tostring(name or "OPPOSITION"), Abbreviation = string.upper(string.sub(tostring(name or "OPP"), 1, 3)), BadgeIdentity = { PrimaryColor = "D9D9D9", SecondaryColor = "111111", AccentColor = "B7FF1A", BadgePreset = "Modern", BadgeShape = "Shield", BadgeSymbol = "Football", BadgeColorBehavior = "Tri Color" } }
end

local FIXTURE_DESIGNS = { "CrestClash", "SquadSplit", "StarDuel" }

local function fixtureDesign(seed: string): string
	return FIXTURE_DESIGNS[((hash(seed) - 1) % #FIXTURE_DESIGNS) + 1]
end

local function featuredPlayers(teamId: any, limit: number?): any
	local result = {}
	local roster = TeamDatabase.GetRoster(tostring(teamId or ""))
	for index, player in roster and roster.StartingXI or {} do
		if index > (limit or 4) then break end
		table.insert(result, cardName(player))
	end
	return result
end

local function matchGraphic(result: any, status: string?): any
	local homePlayers = copy(result.HomePlayers or featuredPlayers(result.HomeTeamId, 4))
	local awayPlayers = copy(result.AwayPlayers or featuredPlayers(result.AwayTeamId, 4))
	local homeSource = copy(result.HomeGraphic or {}) homeSource.TeamId = result.HomeTeamId or homeSource.TeamId homeSource.Name = result.Home or homeSource.Name homeSource.Country = result.Country or homeSource.Country
	local awaySource = copy(result.AwayGraphic or {}) awaySource.TeamId = result.AwayTeamId or awaySource.TeamId awaySource.Name = result.Away or awaySource.Name awaySource.Country = result.Country or awaySource.Country
	return {
		Competition = tostring(result.Country or "WORLD FOOTBALL") .. " LEAGUE", Matchday = result.Matchday, DateLabel = "DAY " .. tostring(result.Day or "–"), Status = status or "FULL TIME",
		Home = graphicTeam(homeSource), Away = graphicTeam(awaySource), HomeScore = result.HomeScore, AwayScore = result.AwayScore,
		HomePlayers = homePlayers, AwayPlayers = awayPlayers,
		HomeStar = result.HomeStar and cardName(result.HomeStar) or homePlayers[1], AwayStar = result.AwayStar and cardName(result.AwayStar) or awayPlayers[1],
		DesignVariant = fixtureDesign(tostring(result.Country) .. ":" .. tostring(result.HomeTeamId) .. ":" .. tostring(result.AwayTeamId) .. ":" .. tostring(result.Day)),
	}
end

local function feeLabel(value: any): string
	local amount = math.max(0, tonumber(value) or 0)
	if amount >= 1000000 then return string.format("%.1fM COINS", amount / 1000000) end
	if amount >= 1000 then return string.format("%.0fK COINS", amount / 1000) end
	return tostring(math.floor(amount)) .. " COINS"
end

local function showcaseCandidate(simulation: any): (any?, string?)
	local candidates = {}
	for _, stats in simulation.TopScorers do
		if type(stats) == "table" and type(stats.Player) == "table" then
			local appearances = tonumber(stats.Appearances) or 0
			local goals, assists = tonumber(stats.Goals) or 0, tonumber(stats.Assists) or 0
			local average, streak = tonumber(stats.AverageRating) or 0, tonumber(stats.CurrentStreak) or 0
			local qualified = appearances >= 1 and (goals >= 2 or assists >= 2 or average >= 8.2 or streak >= 2)
			if qualified then
				local reason = goals >= 2 and (tostring(goals) .. " SEASON GOALS") or assists >= 2 and (tostring(assists) .. " SEASON ASSISTS") or streak >= 2 and (tostring(streak) .. "-MATCH FORM STREAK") or (string.format("%.1f", average) .. " AVERAGE RATING")
				table.insert(candidates, { Stats = stats, Reason = reason, Score = goals * 10 + assists * 7 + streak * 5 + average + appearances * .1 })
			end
		end
	end
	table.sort(candidates, function(a, b) if a.Score ~= b.Score then return a.Score > b.Score end return tostring(a.Stats.PlayerId) < tostring(b.Stats.PlayerId) end)
	return candidates[1] and candidates[1].Stats or nil, candidates[1] and candidates[1].Reason or nil
end

local function teamStar(teamId: string, random: Random): any?
	local roster = TeamDatabase.GetRoster(teamId)
	if not roster or #(roster.StartingXI or {}) == 0 then return nil end
	return roster.StartingXI[random:NextInteger(1, math.min(4, #roster.StartingXI))]
end

local function recordPerformance(simulation: any, player: any?, team: any, country: string, day: number, goalsFor: number, goalsAgainst: number, won: boolean, random: Random): any?
	local public = publicPlayer(player, TeamDatabase.Get(team.TeamId))
	if not public then return nil end
	local id = tostring(public.playerId)
	local season = tonumber(simulation.Leagues[country].Season) or 1
	local stats = simulation.TopScorers[id]
	if type(stats) ~= "table" or tonumber(stats.Season) ~= season then
		stats = { PlayerId = id, Player = public, TeamId = team.TeamId, Team = team.Name, Country = country, Season = season, Appearances = 0, Goals = 0, Assists = 0, CleanSheets = 0, AverageRating = 0, CurrentStreak = 0, BestStreak = 0, LastDay = 0 }
		simulation.TopScorers[id] = stats
	end
	stats.Player = public stats.Team = team.Name stats.TeamId = team.TeamId stats.Country = country
	stats.Appearances += 1
	local goals = 0
	if goalsFor > 0 then
		goals = random:NextInteger(0, math.min(2, goalsFor))
		if won and goalsFor >= 2 then goals = math.max(1, goals) end
	end
	local remainingGoals = math.max(0, goalsFor - goals)
	local assists = remainingGoals > 0 and random:NextInteger(0, math.min(2, remainingGoals)) or 0
	stats.Goals += goals stats.Assists += assists
	if string.upper(tostring(public.bestPosition or "")) == "GK" and goalsAgainst == 0 then stats.CleanSheets += 1 end
	local rating = math.clamp(6 + goals * .85 + assists * .5 + (won and .35 or 0) + (goalsAgainst == 0 and .15 or 0) + random:NextNumber(-.25, .35), 5.5, 10)
	stats.AverageRating = math.floor((((tonumber(stats.AverageRating) or 0) * (stats.Appearances - 1) + rating) / stats.Appearances) * 10 + .5) / 10
	local inForm = goals + assists > 0 or rating >= 7.5
	stats.CurrentStreak = inForm and ((tonumber(stats.CurrentStreak) or 0) + 1) or 0
	stats.BestStreak = math.max(tonumber(stats.BestStreak) or 0, stats.CurrentStreak)
	stats.LastDay = day
	stats.LastMatch = { Goals = goals, Assists = assists, Rating = math.floor(rating * 10 + .5) / 10, OpponentGoals = goalsAgainst }
	return stats
end

local function simulateLeagueDay(simulation: any, country: string, day: number): any
	local league = simulation.Leagues[country]
	local teams, daily = league.Teams, {}
	if #teams < 4 then return daily end
	local random = Random.new(hash(tostring(simulation.Seed) .. ":result:" .. country .. ":" .. tostring(day)))
	local offset = ((day - 1) * 4) % #teams
	for match = 1, 2 do
		local home = teams[((offset + (match - 1) * 2) % #teams) + 1]
		local away = teams[((offset + (match - 1) * 2 + 1) % #teams) + 1]
		local strength = math.clamp((home.Overall - away.Overall) / 12, -1.4, 1.4)
		local homeGoals = math.clamp(random:NextInteger(0, 3) + (strength > .7 and 1 or 0), 0, 5)
		local awayGoals = math.clamp(random:NextInteger(0, 3) + (strength < -.7 and 1 or 0), 0, 5)
		resultFor(home, homeGoals, awayGoals) resultFor(away, awayGoals, homeGoals)
		local homeStats = recordPerformance(simulation, teamStar(home.TeamId, random), home, country, day, homeGoals, awayGoals, homeGoals > awayGoals, random)
		local awayStats = recordPerformance(simulation, teamStar(away.TeamId, random), away, country, day, awayGoals, homeGoals, awayGoals > homeGoals, random)
		local homeRating = homeStats and homeStats.LastMatch.Rating or 0
		local awayRating = awayStats and awayStats.LastMatch.Rating or 0
		local starStats = homeRating >= awayRating and homeStats or awayStats
		table.insert(daily, {
			Day = day, Matchday = league.Matchday + 1, Country = country,
			HomeTeamId = home.TeamId, Home = home.Name, HomeGraphic = graphicTeam(home), HomeScore = homeGoals,
			AwayTeamId = away.TeamId, Away = away.Name, AwayGraphic = graphicTeam(away), AwayScore = awayGoals,
			HomeStar = homeStats and copy(homeStats.Player) or nil, AwayStar = awayStats and copy(awayStats.Player) or nil,
			HomePlayers = featuredPlayers(home.TeamId, 4), AwayPlayers = featuredPlayers(away.TeamId, 4),
			Star = starStats and copy(starStats.Player) or nil, StarStats = starStats and copy(starStats) or nil,
			Importance = math.floor((home.Overall + away.Overall) / 2),
		})
	end
	league.Matchday += 1
	return daily
end

local function progressTransfers(simulation: any, day: number)
	for _, transfer in simulation.Transfers do
		local age = day - transfer.OpenedDay
		if transfer.Status ~= "Completed" then transfer.Status = age >= 2 and "Completed" or age == 1 and "Agreement" or "Talks" transfer.UpdatedDay = day end
	end
	if day % 3 ~= 0 then return end
	local countries = TeamDatabase.GetCountries()
	if #countries < 2 then return end
	local random = Random.new(hash(tostring(simulation.Seed) .. ":transfer:" .. tostring(day)))
	local fromIndex = random:NextInteger(1, #countries)
	local toIndex = (fromIndex + random:NextInteger(1, #countries - 1) - 1) % #countries + 1
	local fromCountry, toCountry = countries[fromIndex].Country, countries[toIndex].Country
	local fromTeams, toTeams = simulation.Leagues[fromCountry].Teams, simulation.Leagues[toCountry].Teams
	local from, to = fromTeams[random:NextInteger(1, #fromTeams)], toTeams[random:NextInteger(1, #toTeams)]
	local roster = TeamDatabase.GetRoster(from.TeamId)
	local player = roster and roster.StartingXI[random:NextInteger(1, math.min(5, #roster.StartingXI))] or nil
	if not player then return end
	local overall = cardOverall(player)
	table.insert(simulation.Transfers, 1, { TransferId = "world-transfer:" .. tostring(day), OpenedDay = day, UpdatedDay = day, Status = "Talks", FromCountry = fromCountry, ToCountry = toCountry, FromTeamId = from.TeamId, From = from.Name, FromGraphic = graphicTeam(from), ToTeamId = to.TeamId, To = to.Name, ToGraphic = graphicTeam(to), Player = publicPlayer(player, TeamDatabase.Get(from.TeamId)), Fee = math.max(500000, overall * overall * 18500), Overall = overall })
	while #simulation.Transfers > 40 do table.remove(simulation.Transfers) end
end

local function awardTrophies(simulation: any, day: number)
	if day % 30 ~= 0 then return end
	for country, league in simulation.Leagues do
		local winner = leagueOrder(league)[1]
		if winner then
			table.insert(simulation.Trophies, 1, { TrophyId = country .. ":" .. tostring(league.Season), Day = day, Country = country, Winner = winner.Name, WinnerTeamId = winner.TeamId, Season = league.Season })
			league.Season += 1 league.Matchday = 0
			for _, team in league.Teams do team.Played = 0 team.Won = 0 team.Drawn = 0 team.Lost = 0 team.GF = 0 team.GA = 0 team.Points = 0 end
		end
	end
	while #simulation.Trophies > 30 do table.remove(simulation.Trophies) end
	simulation.TopScorers = {}
end

local function simulate(profile: any, day: number): any
	local simulation = ensureLeagues(profile)
	for cursor = simulation.LastProcessedDay + 1, day do
		local daily = {}
		for country in simulation.Leagues do for _, result in simulateLeagueDay(simulation, country, cursor) do table.insert(daily, result) end end
		for _, result in daily do table.insert(simulation.Results, 1, result) end
		while #simulation.Results > 240 do table.remove(simulation.Results) end
		progressTransfers(simulation, cursor) awardTrophies(simulation, cursor)
		simulation.LastProcessedDay = cursor simulation.Day = cursor
	end
	while #simulation.Results > 240 do table.remove(simulation.Results) end
	return simulation
end

local function reporter(scope: string, day: number, salt: number): string local values = REPORTERS[scope] return values[((day + salt - 2) % #values) + 1] end

local function articleSections(scope: string, topic: string, data: any): any
	local headline = tostring(data.Headline or "FOOTBALL UPDATE")
	local summary = tostring(data.Summary or "")
	local detail = tostring(data.Detail or summary)
	local scopeContext = scope == "Club" and "This report is limited to verified information from the current club save: registered players, scheduled work, completed actions, budgets and recorded results." or scope == "Nation" and "The national desk connects this event to the selected league, its simulated clubs and the results already recorded in the save." or "The global desk compares this event with the other leagues, transfers, interviews, fixtures and honours currently progressing in the world simulation."
	local matchTopic = topic == "fixture" or topic == "result" or topic == "league_result"
	local consequence = topic == "finance" and "The next meaningful movement will come from recorded match income, supporter and ticket revenue, staffing costs, contracts, facilities or competition rewards; projections are kept separate from completed transactions." or topic == "training" and "Coaching capacity, group size, session duration and player fitness determine how strongly this development work can affect the next selection decision." or matchTopic and "The result changes the competitive picture only when the simulated fixture is completed, keeping the table and future coverage aligned with the saved calendar." or topic == "transfer" and "The move is tracked through its recorded negotiation stage, participating clubs and valuation; no completion is reported before the simulation records one." or "The story will continue only when a related action, result or calendar event is recorded."
	return {
		{Heading = "THE REPORT", Body = summary .. (summary ~= detail and " " .. detail or "")},
		{Heading = "VERIFIED CONTEXT", Body = scopeContext},
		{Heading = "WHY IT MATTERS", Body = "“" .. headline .. "” matters because it can influence selection, planning, resources or the competitive picture shown elsewhere in Club Mode. The newsroom does not create an injury, transfer or result that is absent from the save."},
		{Heading = "WHAT THE DATA SAYS", Body = detail .. " Reliability for this filed report is " .. tostring(data.Reliability or 100) .. " percent, and the underlying event remains linked to calendar day data."},
		{Heading = "WHAT HAPPENS NEXT", Body = consequence},
	}
end

local function makeStory(profile: any, scope: string, topic: string, key: string, day: number, salt: number, data: any): any
	local typeId = Catalog.TypeId(scope, topic, day, salt)
	local definition = Catalog.ById[typeId]
	local stableId = string.lower(scope) .. ":" .. tostring(day) .. ":" .. key
	local votes = profile.ClubMode.WorldNewsVotes or {}
	return {
		StableId = stableId, TypeId = typeId, Scope = scope,
		Format = definition and definition.FormatName or "Bulletin",
		Category = data.Category or string.upper(topic:gsub("_", " ")), Reporter = data.Reporter or reporter(scope, day, salt),
		Headline = string.upper(tostring(data.Headline or "FOOTBALL UPDATE")), CardTitle = string.upper(tostring(data.CardTitle or data.Headline or "FOOTBALL UPDATE")),
		Summary = tostring(data.Summary or ""), Detail = tostring(data.Detail or data.Summary or ""), Quote = data.Quote, Day = day,
		Timestamp = profile.ClubMode.ClubCalendar.StartTimestamp + (day - 1) * 86400,
		PreviewKind = data.PreviewKind or (definition and definition.PreviewKind) or "Data",
		Player = copy(data.Player), SecondaryPlayer = copy(data.SecondaryPlayer), PlayerStats = copy(data.PlayerStats), Team = copy(data.Team), Opponent = copy(data.Opponent), Score = copy(data.Score), GraphicData = copy(data.GraphicData),
		Accent = data.Accent, Priority = tonumber(data.Priority) or (scope == "Global" and 3 or scope == "Nation" and 2 or 1), Reliability = tonumber(data.Reliability) or 100,
		ArticleSections = articleSections(scope, topic, data), Upvotes = tonumber(data.Upvotes) or 0, HasUpvoted = votes[stableId] == true,
	}
end

local function ownedCards(profile: any): any
	local byId, result = {}, {}
	for _, card in profile.PlayerCardInventory or {} do byId[cardId(card)] = card end
	for _, id in profile.ClubMode.OfficialSquad.Registered or {} do if byId[tostring(id)] then table.insert(result, byId[tostring(id)]) end end
	if #result == 0 then for _, card in profile.PlayerCardInventory or {} do table.insert(result, card) end end
	table.sort(result, function(a, b) if cardOverall(a) ~= cardOverall(b) then return cardOverall(a) > cardOverall(b) end return cardName(a) < cardName(b) end)
	return result
end

local function featuredOwnedPlayers(cards: any, limit: number?): any
	local result = {}
	for index, card in cards do
		if index > (limit or 4) then break end
		table.insert(result, cardName(card))
	end
	return result
end

local function clubStories(profile: any, day: number): any
	local stories, mode = {}, profile.ClubMode
	local management = profile.CampaignProgress and profile.CampaignProgress.Management or {}
	local club, cards, squad = clubName(profile), ownedCards(profile), mode.OfficialSquad
	local completedTasks = 0 for _ in mode.ManagerSetup and mode.ManagerSetup.CompletedTasks or {} do completedTasks += 1 end
	local function add(topic: string, key: string, data: any) table.insert(stories, makeStory(profile, "Club", topic, key, day, #stories + 1, data)) end
	add("operations", "operations", { Category = "CLUB DESK", Headline = club .. " open day " .. tostring(day) .. " operations", CardTitle = "DAY " .. tostring(day) .. " AT " .. club, Summary = "The first-team, recruitment and development departments have opened today's programme.", Detail = "This is the verified club operations briefing for calendar day " .. tostring(day) .. ". " .. tostring(completedTasks) .. " preparation decisions are recorded, and every item shown elsewhere on the board is drawn from the current save state.", PreviewKind = "Club" })
	add("squad", "squad", { Category = "SQUAD", Headline = tostring(#(squad.Registered or {})) .. " players registered for " .. club, CardTitle = "FIRST-TEAM REGISTER", Summary = squad.RegistrationComplete and "The official 22-player registration is complete." or "The registration desk is still building the official 22.", Detail = "The club currently has " .. tostring(#(squad.Registered or {})) .. " registered players. Registration status: " .. (squad.RegistrationComplete and "complete" or "incomplete") .. ". No availability issue is reported unless it exists in the saved player data.", PreviewKind = "Squad" })
	add("finance", "finance", { Category = "CLUB FINANCE", Headline = club .. " publish the daily resource snapshot", CardTitle = "CLUB RESOURCE DESK", Summary = "Budgets, wages and training resources have been reconciled for the day.", Detail = "The club balance is " .. tostring(profile.Currency and profile.Currency.Coins or 0) .. " coins, with " .. tostring(mode.TrainingCredits or 0) .. " training credits available. The report is a direct snapshot and does not invent transfer activity.", PreviewKind = "Finance" })
	add("tactics", "tactics", { Category = "TACTICS", Headline = club .. " continue work in " .. tostring(profile.Formation or "4-3-3"), CardTitle = "TACTICAL IDENTITY", Summary = "The current first-team formation remains the reference shape.", Detail = "The coaching group is preparing the squad in the saved " .. tostring(profile.Formation or "4-3-3") .. " formation. Any changes made in the tactics workspace will be reflected in future briefings.", PreviewKind = "Tactics" })
	local nextFixture = nil for _, fixture in mode.Preseason.Fixtures or {} do if fixture.Played ~= true then nextFixture = fixture break end end
	if nextFixture then
		local homePlayers, awayPlayers = featuredOwnedPlayers(cards, 4), featuredPlayers(nextFixture.OpponentTeamId, 4)
		add("fixture", "fixture", { Category = "MATCHDAY", Headline = club .. " prepare for " .. tostring(nextFixture.Opponent), CardTitle = club .. " VS " .. tostring(nextFixture.Opponent), Summary = "The next recorded fixture is scheduled for day " .. tostring(nextFixture.Day) .. ".", Detail = "The calendar lists " .. tostring(nextFixture.Opponent) .. " as the next opponent. The current scouting label is " .. tostring(nextFixture.TacticLabel or "under review") .. ". This preview is linked to the saved fixture rather than a fabricated matchup.", PreviewKind = "Match", GraphicData = { Competition = "CLUB LEAGUE", DateLabel = "DAY " .. tostring(nextFixture.Day), Status = "UPCOMING", Home = userClubGraphic(profile), Away = opponentGraphic(nextFixture.OpponentTeamId, nextFixture.Opponent), HomePlayers = homePlayers, AwayPlayers = awayPlayers, HomeStar = homePlayers[1], AwayStar = tostring(nextFixture.StarPlayerName or awayPlayers[1] or ""), DesignVariant = fixtureDesign("club:fixture:" .. tostring(nextFixture.OpponentTeamId) .. ":" .. tostring(nextFixture.Day)) }, Priority = 4 })
	else
		add("operations", "calendar", { Category = "CALENDAR", Headline = club .. " continue the scheduled club programme", CardTitle = "TODAY'S CLUB PROGRAMME", Summary = "No unplayed fixture is recorded for the current calendar day.", Detail = "The calendar is clear of an unplayed fixture today. Training, recruitment and squad-management work can continue according to the actual scheduled tasks.", PreviewKind = "Club" })
	end
	local post = management.PostMatch
	if type(post) == "table" then
		local homePlayers, awayPlayers = featuredOwnedPlayers(cards, 4), featuredPlayers(post.OpponentTeamId, 4)
		add("result", "last-result:" .. tostring(post.Matchweek or 0), { Category = "CLUB RESULT", Headline = club .. " " .. tostring(post.Result or "complete the match") .. " against " .. tostring(post.Opponent or "the opposition"), CardTitle = "LAST MATCH  •  " .. tostring(post.Result or "RESULT"), Summary = "The most recent first-team result is now in the club record.", Detail = club .. " recorded a " .. tostring(post.Result or "result") .. " against " .. tostring(post.Opponent or "the opposition") .. " in matchweek " .. tostring(post.Matchweek or "-") .. ". Match income was " .. tostring(post.Income or 0) .. " coins.", PreviewKind = "Match", GraphicData = { Competition = "CLUB LEAGUE", DateLabel = "MATCHWEEK " .. tostring(post.Matchweek or "–"), Status = tostring(post.Result or "FULL TIME"), Home = userClubGraphic(profile), Away = opponentGraphic(post.OpponentTeamId, post.Opponent), HomePlayers = homePlayers, AwayPlayers = awayPlayers, HomeStar = homePlayers[1], AwayStar = awayPlayers[1], DesignVariant = fixtureDesign("club:result:" .. tostring(post.OpponentTeamId) .. ":" .. tostring(post.Matchweek)) }, Priority = 5 })
	end
	local training = mode.TrainingSchedule[tostring(day)]
	if training then add("training", "training", { Category = "TRAINING", Headline = tostring(training.Focus or "First-team") .. " work leads today's session", CardTitle = string.upper(tostring(training.Focus or "TRAINING")) .. " SESSION", Summary = tostring(#(training.PlayerIds or {})) .. " players are assigned at " .. tostring(training.Intensity or "Normal") .. " intensity.", Detail = "The scheduled session is led under coach ID " .. tostring(training.CoachId or "staff") .. ", with " .. tostring(#(training.PlayerIds or {})) .. " selected players. Processing status: " .. (training.Processed and "complete" or "scheduled") .. ".", PreviewKind = "Training" }) end
	for index, assignment in mode.ScoutAssignments or {} do if index > 2 then break end add("scouting", "scout:" .. tostring(assignment.AssignmentId or index), { Category = "SCOUTING", Headline = tostring(assignment.ScoutName or "Club scout") .. " track " .. tostring(assignment.Region or "the market"), CardTitle = "SCOUT NETWORK  •  " .. tostring(assignment.Region or "GLOBAL"), Summary = "The active assignment returns on day " .. tostring(assignment.ReturnDay or "-") .. ".", Detail = "This is an active saved scouting assignment focused on " .. tostring(assignment.Position or "any position") .. " in " .. tostring(assignment.Region or "the global market") .. ". No signing is reported before a real club action occurs.", PreviewKind = "Scouting" }) end
	local academyReports = mode.AcademyMonthlyReports or {} local academy = academyReports[#academyReports]
	if academy and academy.Pages and academy.Pages[1] then local prospect = academy.Pages[1] add("academy", "academy:" .. tostring(academy.Month or 1), { Category = "ACADEMY", Headline = tostring(prospect.Name) .. " feature in the latest academy report", CardTitle = "ACADEMY  •  " .. tostring(prospect.Name), Summary = tostring(prospect.Position) .. "  •  " .. tostring(prospect.Overall) .. " OVR  •  " .. tostring(prospect.PotentialEstimate), Detail = "The latest recorded academy report lists " .. tostring(prospect.Name) .. " at " .. tostring(prospect.Overall) .. " overall, with a " .. tostring(prospect.PotentialEstimate) .. " potential estimate. The recommendation is: " .. tostring(prospect.PromotionRecommendation) .. ".", PreviewKind = "Academy" }) end
	if day % 2 == 0 and #cards > 0 then
		local interviewCount = math.min(5, 2 + day % 4)
		for index = 1, math.min(interviewCount, #cards) do
			local card = cards[((day + index * 3 - 2) % #cards) + 1] local id = cardId(card)
			local mood = mode.PlayerMood[id] local role = mode.RolePromises[id] and mode.RolePromises[id].Role or "first-team player"
			local quote = mood and (tonumber(mood.Score) or 0) >= 20 and "The group feels positive, but the work has to continue." or "My focus is on the next session and helping the team."
			add("player_voice", "interview:" .. id, { Category = "CLUB INTERVIEW", Headline = cardName(card) .. " discuss their work at " .. club, CardTitle = cardName(card) .. "  •  INTERVIEW", Summary = tostring(role) .. " reflects on the current club programme.", Detail = cardName(card) .. " spoke through the club channel after the latest scheduled work. Their registered role is " .. tostring(role) .. ", overall rating is " .. tostring(cardOverall(card)) .. ", and the interview avoids claims about injuries, disputes or transfers that are not in the save.", Quote = quote, Player = publicPlayer(card), PreviewKind = "Interview", Priority = 3 })
		end
	end
	while #stories > 15 do table.remove(stories) end
	return stories
end

local function dayResults(simulation: any, day: number, country: string?): any
	local result = {} for _, item in simulation.Results do if item.Day == day and (not country or item.Country == country) then table.insert(result, item) end end
	table.sort(result, function(a, b) if a.Importance ~= b.Importance then return a.Importance > b.Importance end return (a.HomeScore + a.AwayScore) > (b.HomeScore + b.AwayScore) end)
	return result
end

local function nationStories(profile: any, simulation: any, day: number): any
	local stories, country = {}, selectedCountry(profile) local league = simulation.Leagues[country] local results = dayResults(simulation, day, country)
	local function add(topic: string, key: string, data: any) table.insert(stories, makeStory(profile, "Nation", topic, key, day, #stories + 1, data)) end
	for index, result in results do if index > 3 then break end local winner = result.HomeScore > result.AwayScore and result.Home or result.AwayScore > result.HomeScore and result.Away or "Honours shared" add("league_result", "result:" .. result.HomeTeamId .. ":" .. result.AwayTeamId, { Category = string.upper(country) .. " RESULTS", Headline = result.Home .. " " .. result.HomeScore .. "–" .. result.AwayScore .. " " .. result.Away, CardTitle = result.Home .. " " .. result.HomeScore .. "–" .. result.AwayScore .. " " .. result.Away, Summary = winner .. " emerge from the simulated national-league fixture.", Detail = "The " .. country .. " league simulation recorded " .. result.Home .. " " .. result.HomeScore .. "–" .. result.AwayScore .. " " .. result.Away .. " on day " .. tostring(day) .. ". The result is stored in the world table and will affect both clubs' standings.", PreviewKind = "Match", GraphicData = matchGraphic(result), Score = { Home = result.HomeScore, Away = result.AwayScore }, Priority = 4 }) end
	local ordered = league and leagueOrder(league) or {}
	if ordered[1] then add("league_table", "table", { Category = string.upper(country) .. " TABLE", Headline = ordered[1].Name .. " lead the national standings", CardTitle = "TABLE LEADERS  •  " .. ordered[1].Name, Summary = tostring(ordered[1].Points) .. " points from " .. tostring(ordered[1].Played) .. " simulated fixtures.", Detail = ordered[1].Name .. " currently lead the " .. country .. " table with " .. tostring(ordered[1].Points) .. " points and a goal difference of " .. tostring(ordered[1].GF - ordered[1].GA) .. ". Other leagues advance whenever the club calendar advances.", PreviewKind = "Table", GraphicData = { Competition = country .. " LEAGUE TABLE", Leader = ordered[1].Name, Rows = tableRows(ordered, 4) }, Priority = 5 }) end
	local windowOpen = day <= 28 or (day >= 150 and day <= 178)
	add("registration", "governance", { Category = "FOOTBALL GOVERNANCE", Headline = country .. " football authority confirm registration status", CardTitle = "REGISTRATION  •  " .. (windowOpen and "OPEN" or "CLOSED"), Summary = "The national registration window is currently " .. (windowOpen and "open" or "closed") .. ".", Detail = "The football authority's daily competition bulletin confirms that the national registration window is " .. (windowOpen and "open through the active calendar period" or "closed until the next scheduled period") .. ". This is competition governance inside the simulated football world, not real-world political reporting.", PreviewKind = "Governance" })
	add("fixture_policy", "schedule", { Category = "LEAGUE OPERATIONS", Headline = country .. " competition schedule advances to matchday " .. tostring(league and league.Matchday or day), CardTitle = "MATCHDAY " .. tostring(league and league.Matchday or day) .. " SCHEDULE", Summary = "National results and tables have been updated alongside the club calendar.", Detail = "The " .. country .. " competition has processed matchday " .. tostring(league and league.Matchday or day) .. ". Fixtures, points, goals and table positions persist in the save and continue to evolve on every Advance Day action.", PreviewKind = "Governance" })
	for _, transfer in simulation.Transfers do if transfer.UpdatedDay == day and (transfer.FromCountry == country or transfer.ToCountry == country) then add("transaction", "transfer:" .. transfer.TransferId .. ":" .. transfer.Status, { Category = "NATIONAL TRANSACTIONS", Headline = cardName(transfer.Player) .. " move reaches " .. transfer.Status, CardTitle = cardName(transfer.Player) .. "  •  " .. string.upper(transfer.Status), Summary = transfer.From .. " and " .. transfer.To .. " are involved in a " .. tostring(transfer.Fee) .. " coin valuation.", Detail = "The simulated transaction between " .. transfer.From .. " and " .. transfer.To .. " has reached the " .. transfer.Status .. " stage. The recorded valuation is " .. tostring(transfer.Fee) .. " coins and the player is rated " .. tostring(transfer.Overall) .. ".", Player = transfer.Player, PreviewKind = "Transfer", GraphicData = { Status = transfer.Status, From = graphicTeam(transfer.FromGraphic or { TeamId = transfer.FromTeamId, Name = transfer.From, Country = transfer.FromCountry }), To = graphicTeam(transfer.ToGraphic or { TeamId = transfer.ToTeamId, Name = transfer.To, Country = transfer.ToCountry }), PlayerName = cardName(transfer.Player), Fee = transfer.Fee, FeeLabel = feeLabel(transfer.Fee) }, Priority = 4 }) break end end
	if results[1] and results[1].Star then add("player_interview", "interview:" .. tostring(results[1].Star.playerId), { Category = "NATIONAL INTERVIEW", Headline = cardName(results[1].Star) .. " react to the latest league result", CardTitle = cardName(results[1].Star) .. "  •  POST-MATCH", Summary = "The standout player reflects on a major national-league performance.", Detail = cardName(results[1].Star) .. " spoke after the recorded " .. results[1].Home .. " versus " .. results[1].Away .. " fixture. Their performance was selected by the simulation's match report, and the interview is tied to that result.", Quote = "The score matters, but so does how we carry this performance into the next match.", Player = results[1].Star, PreviewKind = "Interview", Priority = 4 }) end
	return stories
end

local function globalStories(profile: any, simulation: any, day: number): any
	local stories, country = {}, selectedCountry(profile) local results = dayResults(simulation, day)
	local function add(topic: string, key: string, data: any) table.insert(stories, makeStory(profile, "Global", topic, key, day, #stories + 1, data)) end
	local globalResults = {} for _, result in results do if result.Country ~= country then table.insert(globalResults, result) end end
	for index, result in globalResults do if index > 4 then break end add(index == 1 and "major_result" or "high_stakes_fixture", "result:" .. result.Country .. ":" .. result.HomeTeamId .. ":" .. result.AwayTeamId, { Category = "GLOBAL RESULTS", Headline = result.Home .. " " .. result.HomeScore .. "–" .. result.AwayScore .. " " .. result.Away, CardTitle = result.Home .. " " .. result.HomeScore .. "–" .. result.AwayScore .. " " .. result.Away, Summary = "A major " .. result.Country .. " fixture changes the wider football picture.", Detail = "The continuously simulated " .. result.Country .. " competition recorded this result on calendar day " .. tostring(day) .. ". It has already been applied to the league table and will inform future title, interview and trophy stories.", PreviewKind = "Match", GraphicData = matchGraphic(result), Score = { Home = result.HomeScore, Away = result.AwayScore }, Priority = index == 1 and 8 or 5 }) end
	local leaders = {} for leagueCountry, league in simulation.Leagues do local first = leagueOrder(league)[1] if first then table.insert(leaders, { Country = leagueCountry, Team = first }) end end
	table.sort(leaders, function(a, b) if a.Team.Points ~= b.Team.Points then return a.Team.Points > b.Team.Points end return a.Team.Name < b.Team.Name end)
	if leaders[1] then local rows = {} for index = 1, math.min(4, #leaders) do table.insert(rows, { Name = leaders[index].Team.Name .. "  /  " .. leaders[index].Country, Points = leaders[index].Team.Points, Played = leaders[index].Team.Played }) end add("continental_table", "leaders", { Category = "GLOBAL TABLE WATCH", Headline = leaders[1].Team.Name .. " set the pace across the simulated leagues", CardTitle = "WORLD FORM  •  " .. leaders[1].Team.Name, Summary = leaders[1].Country .. " leaders hold " .. tostring(leaders[1].Team.Points) .. " points.", Detail = "Across every active national simulation, " .. leaders[1].Team.Name .. " currently have the strongest points total. Tables continue to update with the club calendar, and this comparison is recalculated from persisted standings.", PreviewKind = "Table", GraphicData = { Competition = "GLOBAL LEAGUE LEADERS", Leader = leaders[1].Team.Name, Rows = rows }, Priority = 6 }) end
	for _, transfer in simulation.Transfers do if transfer.UpdatedDay == day then local big = transfer.Overall >= 84 or transfer.Fee >= 140000000 add(big and "big_transfer" or "transfer_talks", "transfer:" .. transfer.TransferId .. ":" .. transfer.Status, { Category = big and "GLOBAL TRANSFER" or "TRANSFER DESK", Headline = cardName(transfer.Player) .. " transaction reaches " .. transfer.Status, CardTitle = cardName(transfer.Player) .. "  •  " .. string.upper(transfer.Status), Summary = transfer.From .. " to " .. transfer.To .. "  •  " .. tostring(transfer.Fee) .. " coins.", Detail = "The cross-border simulation has advanced the transaction from " .. transfer.From .. " to " .. transfer.To .. " to the " .. transfer.Status .. " stage. The player's recorded overall is " .. tostring(transfer.Overall) .. " and the current valuation is " .. tostring(transfer.Fee) .. " coins.", Player = transfer.Player, PreviewKind = "Transfer", GraphicData = { Status = transfer.Status, From = graphicTeam(transfer.FromGraphic or { TeamId = transfer.FromTeamId, Name = transfer.From, Country = transfer.FromCountry }), To = graphicTeam(transfer.ToGraphic or { TeamId = transfer.ToTeamId, Name = transfer.To, Country = transfer.ToCountry }), PlayerName = cardName(transfer.Player), Fee = transfer.Fee, FeeLabel = feeLabel(transfer.Fee) }, Priority = big and 10 or 7 }) break end end
	for _, trophy in simulation.Trophies do if trophy.Day == day then add("trophy_winner", "trophy:" .. trophy.TrophyId, { Category = "TROPHY WINNERS", Headline = trophy.Winner .. " crowned champions of " .. trophy.Country, CardTitle = trophy.Winner .. "  •  CHAMPIONS", Summary = "The season simulation confirms a new national champion.", Detail = trophy.Winner .. " finished first in the persisted " .. trophy.Country .. " standings and have been awarded the season " .. tostring(trophy.Season) .. " trophy. The league table now moves into its next simulated season.", PreviewKind = "Trophy", GraphicData = { Winner = trophy.Winner, Competition = trophy.Country .. " CHAMPIONS  •  SEASON " .. tostring(trophy.Season) }, Priority = 12 }) if #stories >= 10 then break end end end
	local showcase, showcaseReason = showcaseCandidate(simulation)
	if showcase then
		local stats = { Season = showcase.Season, Appearances = showcase.Appearances, Goals = showcase.Goals, Assists = showcase.Assists, CleanSheets = showcase.CleanSheets, AverageRating = showcase.AverageRating, CurrentStreak = showcase.CurrentStreak, BestStreak = showcase.BestStreak, Team = showcase.Team, Country = showcase.Country, QualificationReason = showcaseReason }
		add("player_showcase", "showcase:" .. tostring(showcase.PlayerId), { Category = "PLAYER SHOWCASE", Headline = cardName(showcase.Player) .. " earn a place on the world form board", CardTitle = cardName(showcase.Player) .. "  •  IN FORM", Summary = tostring(showcaseReason) .. "  •  " .. tostring(showcase.Team), Detail = cardName(showcase.Player) .. " qualifies for this showcase through recorded current-season performance: " .. tostring(showcase.Appearances) .. " appearances, " .. tostring(showcase.Goals) .. " goals, " .. tostring(showcase.Assists) .. " assists, a " .. string.format("%.1f", tonumber(showcase.AverageRating) or 0) .. " average rating and a " .. tostring(showcase.CurrentStreak) .. "-match form streak. Players without a genuine statistical threshold do not receive showcase cards.", Player = showcase.Player, PlayerStats = stats, PreviewKind = "PlayerShowcase", Priority = 9 })
	end
	if globalResults[1] and globalResults[1].Star then add("player_interview", "interview:" .. tostring(globalResults[1].Star.playerId), { Category = "WORLD INTERVIEW", Headline = cardName(globalResults[1].Star) .. " address the global football audience", CardTitle = cardName(globalResults[1].Star) .. "  •  WORLD INTERVIEW", Summary = "The standout performer discusses the latest high-profile result.", Detail = cardName(globalResults[1].Star) .. " was selected from the top-rated global result on day " .. tostring(day) .. ". The model, club identity and appearance in this story are sourced from the real player database.", Quote = "Big matches demand calm decisions. We earned the moment together.", Player = globalResults[1].Star, PreviewKind = "Interview", Priority = 9 }) end
	return stories
end

local function storyTeamKey(day: any, home: any, away: any): string
	return tostring(day or 0) .. ":" .. string.lower(tostring(home or "")) .. ":" .. string.lower(tostring(away or ""))
end

local function refreshStoredGraphics(profile: any, simulation: any)
	local resultsByTeams, transfersByRoute = {}, {}
	for _, result in simulation.Results or {} do resultsByTeams[storyTeamKey(result.Day, result.Home, result.Away)] = result end
	for _, transfer in simulation.Transfers or {} do transfersByRoute[string.lower(tostring(transfer.From) .. ":" .. tostring(transfer.To) .. ":" .. cardName(transfer.Player))] = transfer end
	for _, story in profile.ClubMode.WorldNews or {} do
		local data = type(story.GraphicData) == "table" and story.GraphicData or nil
		if data and story.PreviewKind == "Match" then
			local homeName = type(data.Home) == "table" and (data.Home.Name or data.Home.TeamName) or ""
			local awayName = type(data.Away) == "table" and (data.Away.Name or data.Away.TeamName) or ""
			local result = resultsByTeams[storyTeamKey(story.Day, homeName, awayName)]
			if result then
				story.GraphicData = matchGraphic(result, data.Status)
			else
				data.Home = story.Scope == "Club" and userClubGraphic(profile) or graphicTeam(data.Home or { Name = homeName })
				data.Away = graphicTeam(data.Away or { Name = awayName })
			end
		elseif data and story.PreviewKind == "Transfer" then
			local fromName = type(data.From) == "table" and (data.From.Name or data.From.TeamName) or ""
			local toName = type(data.To) == "table" and (data.To.Name or data.To.TeamName) or ""
			local transfer = transfersByRoute[string.lower(tostring(fromName) .. ":" .. tostring(toName) .. ":" .. tostring(data.PlayerName or ""))]
			if transfer then
				data.From = graphicTeam(transfer.FromGraphic or { TeamId = transfer.FromTeamId, Name = transfer.From, Country = transfer.FromCountry })
				data.To = graphicTeam(transfer.ToGraphic or { TeamId = transfer.ToTeamId, Name = transfer.To, Country = transfer.ToCountry })
			else
				data.From = graphicTeam(data.From or { Name = fromName })
				data.To = graphicTeam(data.To or { Name = toName })
			end
		end
	end
end

function Service.Generate(profile: any, day: number)
	day = math.max(1, math.floor(tonumber(day) or 1)) profile.ClubMode.WorldNews = type(profile.ClubMode.WorldNews) == "table" and profile.ClubMode.WorldNews or {}
	local simulation = simulate(profile, day) local existing = {} for _, story in profile.ClubMode.WorldNews do local definition=Catalog.ById[tostring(story.TypeId or"")];if definition then story.PreviewKind=definition.PreviewKind end;existing[tostring(story.StableId)] = true end
	refreshStoredGraphics(profile, simulation)
	for _, collection in { clubStories(profile, day), nationStories(profile, simulation, day), globalStories(profile, simulation, day) } do for _, story in collection do if not existing[story.StableId] then table.insert(profile.ClubMode.WorldNews, story) existing[story.StableId] = true end end end
	table.sort(profile.ClubMode.WorldNews, function(a, b) if (a.Day or 0) ~= (b.Day or 0) then return (a.Day or 0) > (b.Day or 0) end if (a.Priority or 0) ~= (b.Priority or 0) then return (a.Priority or 0) > (b.Priority or 0) end return tostring(a.StableId) < tostring(b.StableId) end)
	while #profile.ClubMode.WorldNews > 260 do table.remove(profile.ClubMode.WorldNews) end
end

function Service.Public(profile: any): any
	Service.Generate(profile, profile.ClubMode.ClubCalendar.CurrentDay)
	local votes = profile.ClubMode.WorldNewsVotes or {}
	local result = {}
	for index = 1, math.min(120, #profile.ClubMode.WorldNews) do
		local story = profile.ClubMode.WorldNews[index]
		if type(story.ArticleSections) ~= "table" or #story.ArticleSections == 0 then story.ArticleSections = articleSections(tostring(story.Scope or "Global"), string.lower(tostring(story.Category or "news")), story) end
		story.Upvotes = math.max(0, math.floor(tonumber(story.Upvotes) or 0))
		story.HasUpvoted = votes[tostring(story.StableId)] == true
		table.insert(result, copy(story))
	end
	return result
end

function Service.Upvote(profile: any, stableId: string): (boolean, string)
	if stableId == "" or #stableId > 180 then return false, "Choose a valid article." end
	profile.ClubMode.WorldNewsVotes = type(profile.ClubMode.WorldNewsVotes) == "table" and profile.ClubMode.WorldNewsVotes or {}
	if profile.ClubMode.WorldNewsVotes[stableId] then return true, "You already upvoted this report." end
	for _, story in profile.ClubMode.WorldNews or {} do
		if tostring(story.StableId) == stableId then
			profile.ClubMode.WorldNewsVotes[stableId] = true
			story.HasUpvoted = true
			story.Upvotes = math.max(0, math.floor(tonumber(story.Upvotes) or 0)) + 1
			return true, "Report upvoted."
		end
	end
	return false, "That report is no longer available."
end

function Service.CatalogSummary(): any return { Count = Catalog.Count, ScopeCounts = copy(Catalog.ScopeCounts) } end

return Service

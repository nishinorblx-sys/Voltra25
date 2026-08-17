--!strict

local TeamDatabase = require(script.Parent.Parent.Data.TeamDatabase)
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
				table.insert(teams, { TeamId = team.teamId, Name = team.teamName, Abbreviation = team.logo, Overall = team.overall, Colors = copy(team.colors), Played = 0, Won = 0, Drawn = 0, Lost = 0, GF = 0, GA = 0, Points = 0 })
			end
			simulation.Leagues[country.Country] = { Country = country.Country, Season = 1, Matchday = 0, Teams = teams }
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

local function teamStar(teamId: string, random: Random): any?
	local roster = TeamDatabase.GetRoster(teamId)
	if not roster or #(roster.StartingXI or {}) == 0 then return nil end
	return roster.StartingXI[random:NextInteger(1, math.min(4, #roster.StartingXI))]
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
		local starTeam = homeGoals >= awayGoals and home or away
		local star = teamStar(starTeam.TeamId, random)
		table.insert(daily, { Day = day, Country = country, HomeTeamId = home.TeamId, Home = home.Name, HomeScore = homeGoals, AwayTeamId = away.TeamId, Away = away.Name, AwayScore = awayGoals, Star = publicPlayer(star, TeamDatabase.Get(starTeam.TeamId)), Importance = math.floor((home.Overall + away.Overall) / 2) })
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
	table.insert(simulation.Transfers, 1, { TransferId = "world-transfer:" .. tostring(day), OpenedDay = day, UpdatedDay = day, Status = "Talks", FromCountry = fromCountry, ToCountry = toCountry, FromTeamId = from.TeamId, From = from.Name, ToTeamId = to.TeamId, To = to.Name, Player = publicPlayer(player, TeamDatabase.Get(from.TeamId)), Fee = math.max(500000, overall * overall * 18500), Overall = overall })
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

local function makeStory(profile: any, scope: string, topic: string, key: string, day: number, salt: number, data: any): any
	local typeId = Catalog.TypeId(scope, topic, day, salt)
	local definition = Catalog.ById[typeId]
	return {
		StableId = string.lower(scope) .. ":" .. tostring(day) .. ":" .. key, TypeId = typeId, Scope = scope,
		Format = definition and definition.FormatName or "Bulletin",
		Category = data.Category or string.upper(topic:gsub("_", " ")), Reporter = data.Reporter or reporter(scope, day, salt),
		Headline = string.upper(tostring(data.Headline or "FOOTBALL UPDATE")), CardTitle = string.upper(tostring(data.CardTitle or data.Headline or "FOOTBALL UPDATE")),
		Summary = tostring(data.Summary or ""), Detail = tostring(data.Detail or data.Summary or ""), Quote = data.Quote, Day = day,
		Timestamp = profile.ClubMode.ClubCalendar.StartTimestamp + (day - 1) * 86400,
		PreviewKind = data.PreviewKind or (definition and definition.PreviewKind) or "Data",
		Player = copy(data.Player), SecondaryPlayer = copy(data.SecondaryPlayer), Team = copy(data.Team), Opponent = copy(data.Opponent), Score = copy(data.Score),
		Accent = data.Accent, Priority = tonumber(data.Priority) or (scope == "Global" and 3 or scope == "Nation" and 2 or 1), Reliability = tonumber(data.Reliability) or 100,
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
		add("fixture", "fixture", { Category = "MATCHDAY", Headline = club .. " prepare for " .. tostring(nextFixture.Opponent), CardTitle = club .. " VS " .. tostring(nextFixture.Opponent), Summary = "The next recorded fixture is scheduled for day " .. tostring(nextFixture.Day) .. ".", Detail = "The calendar lists " .. tostring(nextFixture.Opponent) .. " as the next opponent. The current scouting label is " .. tostring(nextFixture.TacticLabel or "under review") .. ". This preview is linked to the saved fixture rather than a fabricated matchup.", PreviewKind = "Match", Priority = 4 })
	else
		add("operations", "calendar", { Category = "CALENDAR", Headline = club .. " continue the scheduled club programme", CardTitle = "TODAY'S CLUB PROGRAMME", Summary = "No unplayed fixture is recorded for the current calendar day.", Detail = "The calendar is clear of an unplayed fixture today. Training, recruitment and squad-management work can continue according to the actual scheduled tasks.", PreviewKind = "Club" })
	end
	local post = management.PostMatch
	if type(post) == "table" then add("result", "last-result:" .. tostring(post.Matchweek or 0), { Category = "CLUB RESULT", Headline = club .. " " .. tostring(post.Result or "complete the match") .. " against " .. tostring(post.Opponent or "the opposition"), CardTitle = "LAST MATCH  •  " .. tostring(post.Result or "RESULT"), Summary = "The most recent first-team result is now in the club record.", Detail = club .. " recorded a " .. tostring(post.Result or "result") .. " against " .. tostring(post.Opponent or "the opposition") .. " in matchweek " .. tostring(post.Matchweek or "-") .. ". Match income was " .. tostring(post.Income or 0) .. " coins.", PreviewKind = "Match", Priority = 5 }) end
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
	for index, result in results do if index > 3 then break end local winner = result.HomeScore > result.AwayScore and result.Home or result.AwayScore > result.HomeScore and result.Away or "Honours shared" add("league_result", "result:" .. result.HomeTeamId .. ":" .. result.AwayTeamId, { Category = string.upper(country) .. " RESULTS", Headline = result.Home .. " " .. result.HomeScore .. "–" .. result.AwayScore .. " " .. result.Away, CardTitle = result.Home .. " " .. result.HomeScore .. "–" .. result.AwayScore .. " " .. result.Away, Summary = winner .. " emerge from the simulated national-league fixture.", Detail = "The " .. country .. " league simulation recorded " .. result.Home .. " " .. result.HomeScore .. "–" .. result.AwayScore .. " " .. result.Away .. " on day " .. tostring(day) .. ". The result is stored in the world table and will affect both clubs' standings.", Player = result.Star, PreviewKind = result.Star and "Interview" or "Match", Score = { Home = result.HomeScore, Away = result.AwayScore }, Priority = 4 }) end
	local ordered = league and leagueOrder(league) or {}
	if ordered[1] then add("league_table", "table", { Category = string.upper(country) .. " TABLE", Headline = ordered[1].Name .. " lead the national standings", CardTitle = "TABLE LEADERS  •  " .. ordered[1].Name, Summary = tostring(ordered[1].Points) .. " points from " .. tostring(ordered[1].Played) .. " simulated fixtures.", Detail = ordered[1].Name .. " currently lead the " .. country .. " table with " .. tostring(ordered[1].Points) .. " points and a goal difference of " .. tostring(ordered[1].GF - ordered[1].GA) .. ". Other leagues advance whenever the club calendar advances.", PreviewKind = "Table", Priority = 5 }) end
	local windowOpen = day <= 28 or (day >= 150 and day <= 178)
	add("registration", "governance", { Category = "FOOTBALL GOVERNANCE", Headline = country .. " football authority confirm registration status", CardTitle = "REGISTRATION  •  " .. (windowOpen and "OPEN" or "CLOSED"), Summary = "The national registration window is currently " .. (windowOpen and "open" or "closed") .. ".", Detail = "The football authority's daily competition bulletin confirms that the national registration window is " .. (windowOpen and "open through the active calendar period" or "closed until the next scheduled period") .. ". This is competition governance inside the simulated football world, not real-world political reporting.", PreviewKind = "Governance" })
	add("fixture_policy", "schedule", { Category = "LEAGUE OPERATIONS", Headline = country .. " competition schedule advances to matchday " .. tostring(league and league.Matchday or day), CardTitle = "MATCHDAY " .. tostring(league and league.Matchday or day) .. " SCHEDULE", Summary = "National results and tables have been updated alongside the club calendar.", Detail = "The " .. country .. " competition has processed matchday " .. tostring(league and league.Matchday or day) .. ". Fixtures, points, goals and table positions persist in the save and continue to evolve on every Advance Day action.", PreviewKind = "Governance" })
	for _, transfer in simulation.Transfers do if transfer.UpdatedDay == day and (transfer.FromCountry == country or transfer.ToCountry == country) then add("transaction", "transfer:" .. transfer.TransferId .. ":" .. transfer.Status, { Category = "NATIONAL TRANSACTIONS", Headline = cardName(transfer.Player) .. " move reaches " .. transfer.Status, CardTitle = cardName(transfer.Player) .. "  •  " .. string.upper(transfer.Status), Summary = transfer.From .. " and " .. transfer.To .. " are involved in a " .. tostring(transfer.Fee) .. " coin valuation.", Detail = "The simulated transaction between " .. transfer.From .. " and " .. transfer.To .. " has reached the " .. transfer.Status .. " stage. The recorded valuation is " .. tostring(transfer.Fee) .. " coins and the player is rated " .. tostring(transfer.Overall) .. ".", Player = transfer.Player, PreviewKind = "Transfer", Priority = 4 }) break end end
	if results[1] and results[1].Star then add("player_interview", "interview:" .. tostring(results[1].Star.playerId), { Category = "NATIONAL INTERVIEW", Headline = cardName(results[1].Star) .. " react to the latest league result", CardTitle = cardName(results[1].Star) .. "  •  POST-MATCH", Summary = "The standout player reflects on a major national-league performance.", Detail = cardName(results[1].Star) .. " spoke after the recorded " .. results[1].Home .. " versus " .. results[1].Away .. " fixture. Their performance was selected by the simulation's match report, and the interview is tied to that result.", Quote = "The score matters, but so does how we carry this performance into the next match.", Player = results[1].Star, PreviewKind = "Interview", Priority = 4 }) end
	return stories
end

local function globalStories(profile: any, simulation: any, day: number): any
	local stories, country = {}, selectedCountry(profile) local results = dayResults(simulation, day)
	local function add(topic: string, key: string, data: any) table.insert(stories, makeStory(profile, "Global", topic, key, day, #stories + 1, data)) end
	local globalResults = {} for _, result in results do if result.Country ~= country then table.insert(globalResults, result) end end
	for index, result in globalResults do if index > 4 then break end add(index == 1 and "major_result" or "high_stakes_fixture", "result:" .. result.Country .. ":" .. result.HomeTeamId .. ":" .. result.AwayTeamId, { Category = "GLOBAL RESULTS", Headline = result.Home .. " " .. result.HomeScore .. "–" .. result.AwayScore .. " " .. result.Away, CardTitle = result.Home .. " " .. result.HomeScore .. "–" .. result.AwayScore .. " " .. result.Away, Summary = "A major " .. result.Country .. " fixture changes the wider football picture.", Detail = "The continuously simulated " .. result.Country .. " competition recorded this result on calendar day " .. tostring(day) .. ". It has already been applied to the league table and will inform future title, interview and trophy stories.", Player = result.Star, PreviewKind = result.Star and "Interview" or "Match", Score = { Home = result.HomeScore, Away = result.AwayScore }, Priority = index == 1 and 8 or 5 }) end
	local leaders = {} for leagueCountry, league in simulation.Leagues do local first = leagueOrder(league)[1] if first then table.insert(leaders, { Country = leagueCountry, Team = first }) end end
	table.sort(leaders, function(a, b) if a.Team.Points ~= b.Team.Points then return a.Team.Points > b.Team.Points end return a.Team.Name < b.Team.Name end)
	if leaders[1] then add("continental_table", "leaders", { Category = "GLOBAL TABLE WATCH", Headline = leaders[1].Team.Name .. " set the pace across the simulated leagues", CardTitle = "WORLD FORM  •  " .. leaders[1].Team.Name, Summary = leaders[1].Country .. " leaders hold " .. tostring(leaders[1].Team.Points) .. " points.", Detail = "Across every active national simulation, " .. leaders[1].Team.Name .. " currently have the strongest points total. Tables continue to update with the club calendar, and this comparison is recalculated from persisted standings.", PreviewKind = "Table", Priority = 6 }) end
	for _, transfer in simulation.Transfers do if transfer.UpdatedDay == day then local big = transfer.Overall >= 84 or transfer.Fee >= 140000000 add(big and "big_transfer" or "transfer_talks", "transfer:" .. transfer.TransferId .. ":" .. transfer.Status, { Category = big and "GLOBAL TRANSFER" or "TRANSFER DESK", Headline = cardName(transfer.Player) .. " transaction reaches " .. transfer.Status, CardTitle = cardName(transfer.Player) .. "  •  " .. string.upper(transfer.Status), Summary = transfer.From .. " to " .. transfer.To .. "  •  " .. tostring(transfer.Fee) .. " coins.", Detail = "The cross-border simulation has advanced the transaction from " .. transfer.From .. " to " .. transfer.To .. " to the " .. transfer.Status .. " stage. The player's recorded overall is " .. tostring(transfer.Overall) .. " and the current valuation is " .. tostring(transfer.Fee) .. " coins.", Player = transfer.Player, PreviewKind = "Transfer", Priority = big and 10 or 7 }) break end end
	for _, trophy in simulation.Trophies do if trophy.Day == day then add("trophy_winner", "trophy:" .. trophy.TrophyId, { Category = "TROPHY WINNERS", Headline = trophy.Winner .. " crowned champions of " .. trophy.Country, CardTitle = trophy.Winner .. "  •  CHAMPIONS", Summary = "The season simulation confirms a new national champion.", Detail = trophy.Winner .. " finished first in the persisted " .. trophy.Country .. " standings and have been awarded the season " .. tostring(trophy.Season) .. " trophy. The league table now moves into its next simulated season.", PreviewKind = "Trophy", Priority = 12 }) if #stories >= 10 then break end end end
	if globalResults[1] and globalResults[1].Star then add("player_interview", "interview:" .. tostring(globalResults[1].Star.playerId), { Category = "WORLD INTERVIEW", Headline = cardName(globalResults[1].Star) .. " address the global football audience", CardTitle = cardName(globalResults[1].Star) .. "  •  WORLD INTERVIEW", Summary = "The standout performer discusses the latest high-profile result.", Detail = cardName(globalResults[1].Star) .. " was selected from the top-rated global result on day " .. tostring(day) .. ". The model, club identity and appearance in this story are sourced from the real player database.", Quote = "Big matches demand calm decisions. We earned the moment together.", Player = globalResults[1].Star, PreviewKind = "Interview", Priority = 9 }) end
	return stories
end

function Service.Generate(profile: any, day: number)
	day = math.max(1, math.floor(tonumber(day) or 1)) profile.ClubMode.WorldNews = type(profile.ClubMode.WorldNews) == "table" and profile.ClubMode.WorldNews or {}
	local simulation = simulate(profile, day) local existing = {} for _, story in profile.ClubMode.WorldNews do existing[tostring(story.StableId)] = true end
	for _, collection in { clubStories(profile, day), nationStories(profile, simulation, day), globalStories(profile, simulation, day) } do for _, story in collection do if not existing[story.StableId] then table.insert(profile.ClubMode.WorldNews, story) existing[story.StableId] = true end end end
	table.sort(profile.ClubMode.WorldNews, function(a, b) if (a.Day or 0) ~= (b.Day or 0) then return (a.Day or 0) > (b.Day or 0) end if (a.Priority or 0) ~= (b.Priority or 0) then return (a.Priority or 0) > (b.Priority or 0) end return tostring(a.StableId) < tostring(b.StableId) end)
	while #profile.ClubMode.WorldNews > 260 do table.remove(profile.ClubMode.WorldNews) end
end

function Service.Public(profile: any): any
	Service.Generate(profile, profile.ClubMode.ClubCalendar.CurrentDay)
	local result = {} for index = 1, math.min(120, #profile.ClubMode.WorldNews) do table.insert(result, copy(profile.ClubMode.WorldNews[index])) end return result
end

function Service.CatalogSummary(): any return { Count = Catalog.Count, ScopeCounts = copy(Catalog.ScopeCounts) } end

return Service

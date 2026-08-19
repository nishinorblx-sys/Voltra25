--!strict

local HttpService = game:GetService("HttpService")
local ClubModeMigration = require(script.Parent.ClubModeMigration)
local OfficialSquadService = require(script.Parent.OfficialSquadService)
local PlayerRelationshipService = require(script.Parent.PlayerRelationshipService)
local ContractNegotiationService = require(script.Parent.ContractNegotiationService)
local CoachingStaffService = require(script.Parent.CoachingStaffService)
local ScoutAssignmentService = require(script.Parent.ScoutAssignmentService)
local AcademyService = require(script.Parent.AcademyService)
local WorldNewsService = require(script.Parent.WorldNewsService)
local ClubCalendarService = require(script.Parent.ClubCalendarService)
local PreseasonService = require(script.Parent.PreseasonService)
local IndividualBoosterService = require(script.Parent.IndividualBoosterService)
local ClubFinanceService = require(script.Parent.ClubFinanceService)
local TransferWindowService = require(script.Parent.TransferWindowService)

local Service = {}
Service.OpeningClubCapital = ClubFinanceService.OpeningBalance

local LEAGUES = {
	{ Id = "england", Name = "VOLTRA ENGLAND PREMIER", Country = "ENGLAND", Accent = "B7FF1A", FixtureCount = 18, Difficulty = "High", AverageOverall = 82, PrizeStructure = "Top-heavy", ContinentalPlaces = 4, DomesticCups = 2, TransferWindows = "Days 1-28 and 150-178", RegistrationRules = "Official 22", ExampleRivals = { "Northstar City", "London Voltage" } },
	{ Id = "spain", Name = "VOLTRA IBERIA LEAGUE", Country = "SPAIN", Accent = "FFCB45", FixtureCount = 18, Difficulty = "High", AverageOverall = 81, PrizeStructure = "Performance", ContinentalPlaces = 4, DomesticCups = 1, TransferWindows = "Days 1-28 and 150-178", RegistrationRules = "Official 22", ExampleRivals = { "Madrid Nova", "Catalunya Aurora" } },
	{ Id = "italy", Name = "VOLTRA ITALIA CHAMPIONSHIP", Country = "ITALY", Accent = "54D8FF", FixtureCount = 18, Difficulty = "High", AverageOverall = 80, PrizeStructure = "Balanced", ContinentalPlaces = 4, DomesticCups = 1, TransferWindows = "Days 1-28 and 150-178", RegistrationRules = "Official 22", ExampleRivals = { "Milano Vector", "Torino Union" } },
	{ Id = "germany", Name = "VOLTRA GERMANY ELITE", Country = "GERMANY", Accent = "FF5B62", FixtureCount = 18, Difficulty = "High", AverageOverall = 81, PrizeStructure = "Merit", ContinentalPlaces = 4, DomesticCups = 1, TransferWindows = "Days 1-28 and 150-178", RegistrationRules = "Official 22", ExampleRivals = { "Berlin Current", "Rhein Dynamo" } },
	{ Id = "france", Name = "VOLTRA FRANCE DIVISION", Country = "FRANCE", Accent = "9B8CFF", FixtureCount = 18, Difficulty = "Medium", AverageOverall = 78, PrizeStructure = "Balanced", ContinentalPlaces = 3, DomesticCups = 2, TransferWindows = "Days 1-28 and 150-178", RegistrationRules = "Official 22", ExampleRivals = { "Paris Pulse", "Lyon Eclipse" } },
	{ Id = "portugal", Name = "VOLTRA PORTUGAL LEAGUE", Country = "PORTUGAL", Accent = "51E39B", FixtureCount = 18, Difficulty = "Medium", AverageOverall = 76, PrizeStructure = "Development", ContinentalPlaces = 3, DomesticCups = 2, TransferWindows = "Days 1-28 and 150-178", RegistrationRules = "Official 22", ExampleRivals = { "Lisboa Wave", "Porto Comet" } },
	{ Id = "netherlands", Name = "VOLTRA NETHERLANDS LEAGUE", Country = "NETHERLANDS", Accent = "FF8B45", FixtureCount = 18, Difficulty = "Medium", AverageOverall = 75, PrizeStructure = "Development", ContinentalPlaces = 3, DomesticCups = 1, TransferWindows = "Days 1-28 and 150-178", RegistrationRules = "Official 22", ExampleRivals = { "Amsterdam Orbit", "Rotterdam Spark" } },
}

local TRAINING = {
	Finishing = { Name = "FINISHING SESSION", Description = "+12 sharpness, -8 fitness", Fitness = -8, Sharpness = 12 },
	Recovery = { Name = "RECOVERY SESSION", Description = "+16 fitness, no development gain", Fitness = 16, Sharpness = 0 },
	Tactical = { Name = "TACTICAL SESSION", Description = "+10 tactical familiarity, +2 chemistry readiness", Fitness = -3, Sharpness = 3 },
	Intensity = { Name = "INTENSITY TRAINING", Description = "+18 sharpness, -14 fitness", Fitness = -14, Sharpness = 18 },
}

local UTILITIES = {
	contract_card = { Name = "CONTRACT CARD", Target = "Player", Description = "+5 contract matches" },
	fitness_recovery = { Name = "FITNESS RECOVERY", Target = "Player", Description = "+22 fitness" },
	morale_boost = { Name = "MORALE BOOST", Target = "Player", Description = "+18 morale" },
	training_point = { Name = "TRAINING POINT", Target = "Club", Description = "+1 training action" },
	tactical_token = { Name = "TACTICAL TOKEN", Target = "Club", Description = "+12 tactical familiarity" },
	chemistry_link = { Name = "CHEMISTRY LINK", Target = "Club", Description = "+3 readiness chemistry for 3 fixtures" },
}

local BOOSTERS = {
	finisher = { Name = "FINISHER BOOST", Description = "+ finishing and shot power for 3 matches", Stats = { finishing = 4, shotPower = 4 } },
	engine = { Name = "ENGINE BOOST", Description = "+ acceleration and stamina for 3 matches", Stats = { acceleration = 3, stamina = 5 } },
	playmaker = { Name = "PLAYMAKER BOOST", Description = "+ passing and vision for 3 matches", Stats = { shortPassing = 4, vision = 4 } },
	anchor = { Name = "ANCHOR BOOST", Description = "+ defending and strength for 3 matches", Stats = { defending = 4, strength = 4 } },
	pace = { Name = "PACE BOOST", Description = "+ pace for 3 matches", Stats = { acceleration = 3, sprintSpeed = 3 } },
}

local ROLE_MULTIPLIER = { Prospect = .7, Rotation = .85, Important = 1, Star = 1.2 }

local function copy(value: any): any
	if type(value) ~= "table" then return value end
	local result = {}
	for key, child in value do result[copy(key)] = copy(child) end
	return result
end

local function clampInteger(value: any, minimum: number, maximum: number): number
	return math.clamp(math.floor(tonumber(value) or minimum), minimum, maximum)
end

local function cardId(card: any): string
	return tostring(card and (card.cardInstanceId or card.Id) or "")
end

local function cardRating(card: any): number
	return clampInteger(card and (card.overall or card.Rating or card.Overall), 40, 99)
end

local function cardName(card: any): string
	return tostring(card and (card.displayName or card.Name or card.shortName) or "PLAYER")
end

local function baseWage(card: any): number
	local rating = cardRating(card)
	local rarity = string.lower(tostring(card and card.Rarity or "common"))
	local rarityMultiplier = rarity == "mythic" and 1.8 or rarity == "icon" and 1.65 or rarity == "legendary" and 1.45 or rarity == "elite" and 1.25 or rarity == "rare" and 1.12 or 1
	return math.max(180, math.floor(((rating - 35) ^ 2) * .42 * rarityMultiplier / 10 + .5) * 10)
end

local function leagueById(id: any): any
	for _, league in LEAGUES do if league.Id == id then return league end end
	return LEAGUES[1]
end

local function defaultManagement(): any
	return {
		Version = 3, LeagueId = "england", Matchweek = 1, TrainingActions = 2, MaximumTrainingActions = 2,
		TacticalFamiliarity = 72, ChemistryBoostFixtures = 0, Utilities = { contract_card = 2, fitness_recovery = 2, morale_boost = 1, training_point = 1, tactical_token = 1, chemistry_link = 1 },
		Boosters = { finisher = 1, engine = 1, playmaker = 1, anchor = 1, pace = 1 },
		Finance = { ClubBalance = ClubFinanceService.OpeningBalance, StartingBalance = ClubFinanceService.OpeningBalance, OpeningCapitalApplied = true, OpeningCapitalGrant = ClubFinanceService.OpeningBalance, Sponsors = 0, StadiumTickets = 0, FanRevenue = 0, MatchIncome = 0, WinBonuses = 0, CompetitionRewards = 0, TrophyRewards = 0, PrizeMoney = 0, ContractSpend = 0, TrainingSpend = 0, CoachSpend = 0, WageSpend = 0, TransferSpend = 0, TransferProfit = 0, FacilityExpenses = 0, History = {} },
		News = {}, Events = {}, ResultLedger = {}, PostMatch = nil, SelectedTraining = "Tactical", ClubItemSyncLedger = {},
	}
end

function Service.Normalize(profile: any): any
	ClubModeMigration.Normalize(profile)
	profile.CampaignProgress = type(profile.CampaignProgress) == "table" and profile.CampaignProgress or {}
	local management = type(profile.CampaignProgress.Management) == "table" and profile.CampaignProgress.Management or defaultManagement()
	profile.CampaignProgress.Management = management
	local template = defaultManagement()
	for key, value in template do if management[key] == nil then management[key] = copy(value) end end
	management.Version = 3
	management.Matchweek = clampInteger(management.Matchweek, 1, 9999)
	management.MaximumTrainingActions = clampInteger(management.MaximumTrainingActions, 2, 5)
	management.TrainingActions = clampInteger(management.TrainingActions, 0, management.MaximumTrainingActions + 3)
	management.TacticalFamiliarity = clampInteger(management.TacticalFamiliarity, 0, 100)
	management.ChemistryBoostFixtures = clampInteger(management.ChemistryBoostFixtures, 0, 20)
	management.LeagueId = leagueById(management.LeagueId).Id
	management.Utilities = type(management.Utilities) == "table" and management.Utilities or {}
	management.Boosters = type(management.Boosters) == "table" and management.Boosters or {}
	management.ClubItemSyncLedger = type(management.ClubItemSyncLedger) == "table" and management.ClubItemSyncLedger or {}
	local utilityMap = {stamina_boost="fitness_recovery",training_point="training_point",contract_card="contract_card",morale_boost="morale_boost",chemistry_charge="chemistry_link"}
	local boosterMap = {finisher_boost="finisher",playmaker_boost="playmaker"}
	for _, item in profile.Inventory and profile.Inventory.Items or {} do
		if item.Kind == "Consumable" then
			local quantity = math.max(0, math.floor(tonumber(item.Quantity) or 0))
			local synced = math.max(0, math.floor(tonumber(management.ClubItemSyncLedger[item.Id]) or 0))
			local delta = math.max(0, quantity - synced)
			if delta > 0 and utilityMap[item.Id] then management.Utilities[utilityMap[item.Id]] = (tonumber(management.Utilities[utilityMap[item.Id]]) or 0) + delta end
			if delta > 0 and boosterMap[item.Id] then management.Boosters[boosterMap[item.Id]] = (tonumber(management.Boosters[boosterMap[item.Id]]) or 0) + delta end
			management.ClubItemSyncLedger[item.Id] = quantity
		end
	end
	management.Finance = type(management.Finance) == "table" and management.Finance or copy(template.Finance)
	ClubFinanceService.Ensure(profile)
	for key, value in template.Finance do if management.Finance[key] == nil then management.Finance[key] = copy(value) end end
	management.News = type(management.News) == "table" and management.News or {}
	management.Events = type(management.Events) == "table" and management.Events or {}
	management.ResultLedger = type(management.ResultLedger) == "table" and management.ResultLedger or {}
	profile.PlayerCardMeta = type(profile.PlayerCardMeta) == "table" and profile.PlayerCardMeta or {}
	for _, card in profile.PlayerCardInventory or {} do
		local id = cardId(card)
		if id ~= "" then
			profile.PlayerCardMeta[id] = type(profile.PlayerCardMeta[id]) == "table" and profile.PlayerCardMeta[id] or {}
			local meta = profile.PlayerCardMeta[id]
			local club = type(meta.ClubManagement) == "table" and meta.ClubManagement or {}
			meta.ClubManagement = club
			local rating = cardRating(card)
			club.ContractMatches = clampInteger(club.ContractMatches == nil and (18 + rating % 8) or club.ContractMatches, 0, 99)
			club.Wage = clampInteger(club.Wage == nil and baseWage(card) or club.Wage, 0, 999999)
			club.Role = ROLE_MULTIPLIER[club.Role] and club.Role or (rating >= 88 and "Star" or rating >= 80 and "Important" or rating >= 70 and "Rotation" or "Prospect")
			club.Fitness = clampInteger(club.Fitness == nil and 100 or club.Fitness, 0, 100)
			club.Sharpness = clampInteger(club.Sharpness == nil and 72 or club.Sharpness, 0, 100)
			club.Morale = clampInteger(club.Morale == nil and 78 or club.Morale, 0, 100)
			club.Form = table.find({ "Excellent", "Good", "Average", "Poor" }, club.Form) and club.Form or "Average"
			club.InjuryMatches = clampInteger(club.InjuryMatches, 0, 30)
			club.SuspensionMatches = clampInteger(club.SuspensionMatches, 0, 10)
			if type(club.Booster) == "table" and (tonumber(club.Booster.ExpiresAfterMatchweek) or 0) < management.Matchweek then club.Booster = nil end
		end
	end
	while #management.News > 20 do table.remove(management.News) end
	while #management.Events > 8 do table.remove(management.Events) end
	return management
end

local function findOwnedCard(profile: any, id: string): (any?, any?)
	for _, card in profile.PlayerCardInventory or {} do
		if cardId(card) == id then return card, profile.PlayerCardMeta[id] end
	end
	return nil, nil
end

local function starterIds(profile: any): any
	local result = {}
	for _, id in profile.Squad or {} do result[tostring(id)] = true end
	if next(result) == nil and profile.SquadState and profile.SquadState.startingXI then for _, id in profile.SquadState.startingXI do result[tostring(id)] = true end end
	return result
end

local function publicPlayer(profile: any, card: any, location: string): any
	local id = cardId(card)
	local club = profile.PlayerCardMeta[id] and profile.PlayerCardMeta[id].ClubManagement or {}
	local renewal = math.max(250, math.floor((tonumber(club.Wage) or baseWage(card)) * 3.5 * (ROLE_MULTIPLIER[club.Role] or 1) / 10 + .5) * 10)
	return {
		CardInstanceId = id, PlayerId = card.playerId or card.PlayerId, Name = cardName(card), Position = card.bestPosition or card.Position or "--",
		Overall = cardRating(card), Rarity = card.Rarity or "Common", Location = location,
		ContractMatches = club.ContractMatches, Wage = club.Wage, Role = club.Role, RenewalCost = renewal,
		EmergencyRenewalCost = math.max(100, math.floor(renewal * .3 / 10 + .5) * 10), Fitness = club.Fitness,
		Sharpness = club.Sharpness, Morale = club.Morale, Form = club.Form, InjuryMatches = club.InjuryMatches,
		SuspensionMatches = club.SuspensionMatches, Booster = copy(club.Booster),
	}
end

local function calendar(matchweek: number): any
	return {
		{ Day = "MON", Activity = "Recovery", Kind = "Recovery" }, { Day = "TUE", Activity = "Training", Kind = "Training" },
		{ Day = "WED", Activity = matchweek % 3 == 0 and "Scout Report" or "Analysis", Kind = "Scouting" },
		{ Day = "THU", Activity = "Rest", Kind = "Rest" }, { Day = "FRI", Activity = "Tactical Prep", Kind = "Tactics" },
		{ Day = "SAT", Activity = "MATCHDAY " .. tostring(matchweek), Kind = "Match" }, { Day = "SUN", Activity = "Recovery", Kind = "Recovery" },
	}
end

local function transferWindow(day: number): any
	local status = TransferWindowService.Status(day)
	status.Name = status.OpenDay % 365 == 150 and "MID-SEASON WINDOW" or "OPENING WINDOW"
	status.MatchweeksRemaining = math.max(0, math.ceil(status.DaysRemaining / 7))
	return status
end

local function buildReadiness(profile: any, squad: any?, chemistry: number, management: any): any
	local ids = starterIds(profile)
	local count, fitness, sharpness, expired, injured, suspended, warnings = 0, 0, 0, 0, 0, 0, 0
	for _, card in profile.PlayerCardInventory or {} do
		local id = cardId(card)
		if ids[id] then
			count += 1
			local club = profile.PlayerCardMeta[id].ClubManagement
			fitness += club.Fitness
			sharpness += club.Sharpness
			if club.ContractMatches <= 0 then expired += 1 elseif club.ContractMatches <= 3 then warnings += 1 end
			if club.InjuryMatches > 0 then injured += 1 end
			if club.SuspensionMatches > 0 then suspended += 1 end
		end
	end
	local averageFitness = count > 0 and math.floor(fitness / count + .5) or 0
	local averageSharpness = count > 0 and math.floor(sharpness / count + .5) or 0
	local effectiveChemistry = math.min(33, chemistry + (management.ChemistryBoostFixtures > 0 and 3 or 0))
	local score = math.floor(math.clamp((count / 11) * 30 + averageFitness * .22 + averageSharpness * .12 + (effectiveChemistry / 33) * 20 + management.TacticalFamiliarity * .16 - expired * 8 - injured * 7 - suspended * 7, 0, 100) + .5)
	local important, recommended, opportunities = {}, {}, {}
	if count < 11 then table.insert(important, { Id = "starting_xi", Title = "STARTING XI INCOMPLETE", Detail = tostring(count) .. "/11 positions filled", Navigate = "Squad" }) end
	if expired > 0 then table.insert(important, { Id = "contracts", Title = "CONTRACTS UNUSABLE", Detail = tostring(expired) .. " starter contract(s) expired", Navigate = "Squad" }) end
	if injured > 0 then table.insert(important, { Id = "injuries", Title = "INJURED STARTER", Detail = tostring(injured) .. " unavailable player(s)", Navigate = "Squad" }) end
	if suspended > 0 then table.insert(important, { Id = "suspensions", Title = "SUSPENDED STARTER", Detail = tostring(suspended) .. " unavailable player(s)", Navigate = "Squad" }) end
	if averageFitness < 72 then table.insert(recommended, { Id = "fitness", Title = "LOW TEAM FITNESS", Detail = tostring(averageFitness) .. " average fitness", Action = "Recovery" }) end
	if warnings > 0 then table.insert(recommended, { Id = "contract_warning", Title = "CONTRACT WARNING", Detail = tostring(warnings) .. " starter(s) have 3 matches or fewer", Navigate = "Squad" }) end
	if management.TrainingActions > 0 then table.insert(opportunities, { Id = "training", Title = "TRAINING AVAILABLE", Detail = tostring(management.TrainingActions) .. " session(s) remaining", Navigate = "Squad" }) end
	local clubDay = profile.ClubMode and profile.ClubMode.ClubCalendar and profile.ClubMode.ClubCalendar.CurrentDay or 1
	table.insert(opportunities, { Id = "market", Title = "TRANSFER MARKET", Detail = transferWindow(clubDay).Open and "Window is open" or "Scout and build your watchlist", Navigate = "Market" })
	return {
		Score = score, StartingXI = count, Fitness = averageFitness, Sharpness = averageSharpness, Chemistry = effectiveChemistry,
		ContractsWarning = warnings, ContractsExpired = expired, Injuries = injured, Suspensions = suspended,
		TacticalFamiliarity = management.TacticalFamiliarity, Ready = count == 11 and expired == 0 and injured == 0 and suspended == 0,
		Important = important, Recommended = recommended, Opportunities = opportunities,
	}
end

local function squadAverage(profile: any): (number, number)
	local registered = profile.ClubMode and profile.ClubMode.OfficialSquad and profile.ClubMode.OfficialSquad.Registered or {}
	local allowed = {} for _, value in registered do allowed[tostring(value)] = true end
	local total, count = 0, 0
	for _, card in profile.PlayerCardInventory or {} do
		if (next(allowed) == nil or allowed[cardId(card)]) and count < 22 then total += cardRating(card) count += 1 end
	end
	return count > 0 and math.floor(total / count + .5) or 0, count
end

local function expectations(profile: any, league: any, readiness: any): any
	local squadOverall, playerCount = squadAverage(profile)
	local leagueOverall = clampInteger(league.AverageOverall, 40, 99)
	local gap = squadOverall - leagueOverall
	local tier = gap >= 4 and "TITLE CHALLENGE" or gap >= 1 and "CONTINENTAL QUALIFICATION" or gap >= -3 and "TOP-HALF FINISH" or gap >= -7 and "STABILITY AND DEVELOPMENT" or "SQUAD REBUILD"
	local targetPosition = gap >= 4 and 1 or gap >= 1 and 4 or gap >= -3 and math.ceil((tonumber(league.FixtureCount) or 18) * .45) or gap >= -7 and 12 or 15
	local winRate = math.clamp(48 + gap * 3, 25, 72)
	return {Tier = tier, SquadOverall = squadOverall, LeagueOverall = leagueOverall, OverallGap = gap, RegisteredPlayers = playerCount, TargetPosition = targetPosition, TargetWinRate = winRate, BoardConfidence = math.clamp(60 + gap * 4 + math.floor((readiness.Score - 50) * .25), 20, 95), ReadinessTarget = 75, Objectives = {{Title = "REGISTER THE FIRST TEAM", Current = math.min(22, playerCount), Required = 22, Complete = playerCount >= 22},{Title = "REACH MATCH READINESS", Current = readiness.Score, Required = 75, Complete = readiness.Score >= 75},{Title = "LEAGUE FINISH", Detail = "Finish position " .. tostring(targetPosition) .. " or higher", Current = 0, Required = targetPosition, Complete = false},{Title = "WIN RATE", Detail = tostring(winRate) .. "% season target", Current = 0, Required = winRate, Complete = false}}, Explanation = "The board compares the official squad's average overall with the selected league average, then adjusts the competitive target and confidence for current match readiness."}
end

local function financeSnapshot(profile: any, management: any, wageCost: number): any
	local ledger = management.Finance
	local balance = clampInteger(ledger.ClubBalance, 0, 2000000000)
	local income = (tonumber(ledger.Sponsors) or 0) + (tonumber(ledger.StadiumTickets) or 0) + (tonumber(ledger.FanRevenue) or 0) + (tonumber(ledger.MatchIncome) or 0) + (tonumber(ledger.WinBonuses) or 0) + (tonumber(ledger.CompetitionRewards) or 0) + (tonumber(ledger.TrophyRewards) or 0) + (tonumber(ledger.TransferProfit) or 0)
	local expenses = (tonumber(ledger.ContractSpend) or 0) + (tonumber(ledger.TrainingSpend) or 0) + (tonumber(ledger.CoachSpend) or 0) + (tonumber(ledger.WageSpend) or 0) + (tonumber(ledger.TransferSpend) or 0) + (tonumber(ledger.FacilityExpenses) or 0)
	local day = profile.ClubMode and profile.ClubMode.ClubCalendar and profile.ClubMode.ClubCalendar.CurrentDay or 1
	local history = ledger.History
	local point = history[#history]
	if not point or tonumber(point.Day) ~= day then table.insert(history, {Day = day, Balance = balance, Expected = math.floor((tonumber(ledger.StartingBalance) or balance) + day * 650), Net = income - expenses}) else point.Balance = balance point.Net = income - expenses end
	while #history > 24 do table.remove(history, 1) end
	return {ClubBalance = balance, TransferBudget = math.floor(balance * .65), WageCost = wageCost, TotalIncome = income, TotalExpenses = expenses, NetBalance = income - expenses, ExpectedBalance = math.floor((tonumber(ledger.StartingBalance) or balance) + day * 650), Income = {Sponsors = ledger.Sponsors or 0, StadiumTickets = ledger.StadiumTickets or 0, FansAndMerchandise = ledger.FanRevenue or 0, MatchIncome = ledger.MatchIncome or 0, WinBonuses = ledger.WinBonuses or 0, Competitions = ledger.CompetitionRewards or 0, Trophies = ledger.TrophyRewards or 0, Transfers = ledger.TransferProfit or 0}, Expenses = {Wages = ledger.WageSpend or 0, Contracts = ledger.ContractSpend or 0, Training = ledger.TrainingSpend or 0, Coaches = ledger.CoachSpend or 0, Facilities = ledger.FacilityExpenses or 0, Transfers = ledger.TransferSpend or 0}, History = copy(history), MatchIncome = ledger.MatchIncome or 0, PrizeMoney = ledger.PrizeMoney or 0, ContractSpend = ledger.ContractSpend or 0, TrainingSpend = ledger.TrainingSpend or 0, CoachSpend = ledger.CoachSpend or 0, TransferProfit = ledger.TransferProfit or 0, FacilityExpenses = ledger.FacilityExpenses or 0}
end

function Service.Public(profile: any, roster: any?, chemistry: number, fixture: any?): any
	local management = Service.Normalize(profile)
	local clubMode = profile.ClubMode
	local ids = starterIds(profile)
	local players = {}
	local totalWages = 0
	for _, card in profile.PlayerCardInventory or {} do
		local id = cardId(card)
		local location = ids[id] and "Starting XI" or card.location == "transfer_list" and "Transfer List" or "Club"
		local player = publicPlayer(profile, card, location)
		totalWages += tonumber(player.Wage) or 0
		table.insert(players, player)
	end
	table.sort(players, function(a, b) if a.Location ~= b.Location then return a.Location == "Starting XI" end return a.Overall > b.Overall end)
	local reputation = clampInteger(profile.ClubDynasty and profile.ClubDynasty.Reputation, 0, 10000000)
	local readiness = buildReadiness(profile, roster and roster.Squad, chemistry, management)
	local league = leagueById(management.LeagueId)
	local financeData = financeSnapshot(profile, management, totalWages)
	return {
		Version = management.Version, League = copy(league), Leagues = copy(LEAGUES), Matchweek = management.Matchweek,
		Calendar = calendar(management.Matchweek), TransferWindow = transferWindow(clubMode.ClubCalendar.CurrentDay), Readiness = readiness,
		TrainingActions = management.TrainingActions, MaximumTrainingActions = management.MaximumTrainingActions,
		Training = copy(TRAINING), Utilities = copy(UTILITIES), UtilityInventory = copy(management.Utilities),
		Boosters = copy(BOOSTERS), BoosterInventory = copy(management.Boosters), Players = players,
		Finance = financeData, Expectations = expectations(profile, league, readiness),
		News = copy(management.News), Events = copy(management.Events), PostMatch = copy(management.PostMatch),
		GlobalRanking = { Global = math.max(1, 100000 - reputation * 7), Season = math.max(1, 25000 - reputation * 2), Country = math.max(1, 12000 - reputation), League = math.max(1, 2500 - math.floor(reputation * .25)) },
		CurrentFixtureId = fixture and fixture.FixtureId or nil,
		CalendarMonth = ClubCalendarService.Month(profile), OfficialSquad = OfficialSquadService.Public(profile),
		Coaching = CoachingStaffService.Public(profile), ScoutingNetwork = ScoutAssignmentService.Public(profile), Academy = AcademyService.Public(profile),
		WorldNews = WorldNewsService.Public(profile), Preseason = PreseasonService.Public(profile), TrainingCredits = clubMode.TrainingCredits,
		LeagueSelection = copy(clubMode.LeagueSelection), ClubAlumni = copy(clubMode.ClubAlumni), RecruitmentArchive = copy(clubMode.RecruitmentArchive), TrophyHistory = copy(clubMode.TrophyHistory),
	}
end

function Service.PlayerWorkspace(profile: any, cardIdValue: string): any?
	Service.Normalize(profile)
	local card, _ = findOwnedCard(profile, cardIdValue)
	if not card then return nil end
	local public = publicPlayer(profile, card, table.find(profile.ClubMode.OfficialSquad.Registered, cardIdValue) and "Official Squad" or "Club Collection")
	public.Relationship = PlayerRelationshipService.Public(profile, cardIdValue)
	public.ContractNegotiation = ContractNegotiationService.Public(profile, cardIdValue)
	public.Boosters = IndividualBoosterService.Public(profile, cardIdValue)
	public.RolePromise = profile.ClubMode.RolePromises[cardIdValue]
	public.IsCaptain = profile.ClubMode.OfficialSquad.CaptainId == cardIdValue
	public.Appearance = card.appearance
	public.PortraitSeed = card.portraitSeed
	return public
end

function Service.ValidateMatchday(profile: any): (boolean, string, any?)
	local management = Service.Normalize(profile)
	local readiness = buildReadiness(profile, nil, 0, management)
	if not readiness.Ready then
		local task = readiness.Important[1]
		return false, task and task.Detail or "Resolve the important matchday tasks first.", { Navigate = "Squad", Readiness = readiness }
	end
	return true, "Matchday squad ready.", readiness
end

function Service.FreezeMatchSnapshot(profile: any): any
	Service.Normalize(profile)
	local snapshot = {}
	for _, id in profile.Squad or {} do
		id = tostring(id)
		local meta = profile.PlayerCardMeta[id]
		if meta then
			local mood = PlayerRelationshipService.Public(profile, id).Mood
			meta.ClubMatchSnapshot = { Day = profile.ClubMode.ClubCalendar.CurrentDay, MoodState = mood.State, MoodEmoji = mood.Emoji, MoodModifier = mood.Modifier }
			snapshot[id] = copy(meta.ClubMatchSnapshot)
		end
	end
	return snapshot
end

function Service.SelectLeague(profile: any, leagueId: string, season: any?): (boolean, string)
	local management = Service.Normalize(profile)
	local league = leagueById(leagueId)
	if league.Id ~= leagueId then return false, "Choose a valid world league." end
	if profile.ClubMode.Preseason.Selected == true or profile.ClubMode.LeagueSelection.Locked == true then return false, "League selection is locked after preseason begins." end
	if season and (tonumber(season.LeagueFixturesCompleted) or 0) > 0 then return false, "World league can only be changed before the season starts." end
	management.LeagueId = league.Id
	profile.ClubMode.LeagueSelection.LeagueId = league.Id
	profile.ClubMode.LeagueSelection.SelectedAt = profile.ClubMode.ClubCalendar.CurrentDay
	return true, league.Name .. " selected."
end

function Service.RenewContract(profile: any, id: string, emergency: boolean): (boolean, string)
	Service.Normalize(profile)
	local card, meta = findOwnedCard(profile, id)
	if not card or not meta then return false, "Player card is not owned." end
	local club = meta.ClubManagement
	local normalCost = math.max(250, math.floor(club.Wage * 3.5 * (ROLE_MULTIPLIER[club.Role] or 1) / 10 + .5) * 10)
	local cost = emergency and math.max(100, math.floor(normalCost * .3 / 10 + .5) * 10) or normalCost
	local matches = emergency and 3 or 12
	local paid = ClubFinanceService.Spend(profile, cost, "ContractSpend")
	if not paid then return false, "The club cannot afford this renewal." end
	club.ContractMatches = math.min(99, club.ContractMatches + matches)
	club.Morale = math.min(100, club.Morale + (emergency and 2 or 8))
	return true, cardName(card) .. " renewed for " .. tostring(matches) .. " matches."
end

function Service.SetRole(profile: any, id: string, role: string): (boolean, string)
	Service.Normalize(profile)
	local card, meta = findOwnedCard(profile, id)
	if not card or not meta or not ROLE_MULTIPLIER[role] then return false, "Choose a valid owned player and squad role." end
	meta.ClubManagement.Role = role
	return true, cardName(card) .. " is now a " .. string.lower(role) .. " player."
end

function Service.RunTraining(profile: any, trainingId: string, targetId: string?): (boolean, string)
	local management = Service.Normalize(profile)
	local definition = TRAINING[trainingId]
	if not definition then return false, "Choose a valid training session." end
	if management.TrainingActions <= 0 then return false, "No training actions remain this matchweek." end
	local ids = starterIds(profile)
	local changed = 0
	for _, card in profile.PlayerCardInventory or {} do
		local id = cardId(card)
		if (targetId and targetId ~= "" and id == targetId) or (not targetId or targetId == "") and ids[id] then
			local club = profile.PlayerCardMeta[id].ClubManagement
			club.Fitness = clampInteger(club.Fitness + definition.Fitness, 0, 100)
			club.Sharpness = clampInteger(club.Sharpness + definition.Sharpness, 0, 100)
			changed += 1
		end
	end
	if changed == 0 then return false, "No eligible player was selected for training." end
	management.TrainingActions -= 1
	management.SelectedTraining = trainingId
	if trainingId == "Tactical" then management.TacticalFamiliarity = math.min(100, management.TacticalFamiliarity + 10) end
	return true, definition.Name .. " completed."
end

function Service.UseUtility(profile: any, utilityId: string, targetId: string?): (boolean, string)
	local management = Service.Normalize(profile)
	local definition = UTILITIES[utilityId]
	if not definition or (tonumber(management.Utilities[utilityId]) or 0) <= 0 then return false, "That utility is not available." end
	local club = nil
	if definition.Target == "Player" then
		local _, meta = findOwnedCard(profile, tostring(targetId or ""))
		if not meta then return false, "Choose an owned player." end
		club = meta.ClubManagement
	end
	if utilityId == "contract_card" then club.ContractMatches = math.min(99, club.ContractMatches + 5)
	elseif utilityId == "fitness_recovery" then club.Fitness = math.min(100, club.Fitness + 22)
	elseif utilityId == "morale_boost" then club.Morale = math.min(100, club.Morale + 18)
	elseif utilityId == "training_point" then management.TrainingActions = math.min(management.MaximumTrainingActions + 3, management.TrainingActions + 1)
	elseif utilityId == "tactical_token" then management.TacticalFamiliarity = math.min(100, management.TacticalFamiliarity + 12)
	elseif utilityId == "chemistry_link" then management.ChemistryBoostFixtures = math.max(management.ChemistryBoostFixtures, 3) end
	management.Utilities[utilityId] -= 1
	local itemId=({fitness_recovery="stamina_boost",training_point="training_point",contract_card="contract_card",morale_boost="morale_boost",chemistry_link="chemistry_charge"})[utilityId]
	if itemId then for _,item in profile.Inventory and profile.Inventory.Items or{}do if item.Kind=="Consumable"and item.Id==itemId and(tonumber(item.Quantity)or 0)>0 then item.Quantity-=1;management.ClubItemSyncLedger[itemId]=item.Quantity;break end end end
	return true, definition.Name .. " applied."
end

function Service.ApplyBooster(profile: any, boosterId: string, targetId: string): (boolean, string)
	local management = Service.Normalize(profile)
	local definition = BOOSTERS[boosterId]
	local card, meta = findOwnedCard(profile, targetId)
	if not definition or (tonumber(management.Boosters[boosterId]) or 0) <= 0 or not card or not meta then return false, "Choose an available booster and owned player." end
	if type(meta.ClubManagement.Booster) == "table" then return false, "This player already has an active booster." end
	meta.ClubManagement.Booster = { Id = boosterId, Name = definition.Name, Stats = copy(definition.Stats), AppliedAtMatchweek = management.Matchweek, ExpiresAfterMatchweek = management.Matchweek + 3, Temporary = true }
	management.Boosters[boosterId] -= 1
	local itemId=boosterId=="finisher"and"finisher_boost"or boosterId=="playmaker"and"playmaker_boost"or nil
	if itemId then for _,item in profile.Inventory and profile.Inventory.Items or{}do if item.Kind=="Consumable"and item.Id==itemId and(tonumber(item.Quantity)or 0)>0 then item.Quantity-=1;management.ClubItemSyncLedger[itemId]=item.Quantity;break end end end
	return true, definition.Name .. " applied to " .. cardName(card) .. " for three matches."
end

function Service.ApplyPostMatch(profile: any, result: string, fixture: any, reward: any, ledgerKey: string): any
	local management = Service.Normalize(profile)
	if management.ResultLedger[ledgerKey] then return copy(management.ResultLedger[ledgerKey]) end
	local ids = starterIds(profile)
	local updates = {}
	for _, card in profile.PlayerCardInventory or {} do
		local id = cardId(card)
		local club = profile.PlayerCardMeta[id].ClubManagement
		if ids[id] then
			local beforeFitness, beforeContract = club.Fitness, club.ContractMatches
			club.ContractMatches = math.max(0, club.ContractMatches - 1)
			club.Fitness = math.max(25, club.Fitness - (result == "Win" and 11 or 13))
			club.Sharpness = math.min(100, club.Sharpness + 4)
			club.Morale = clampInteger(club.Morale + (result == "Win" and 7 or result == "Draw" and 1 or -6), 0, 100)
			club.Form = result == "Win" and (club.Morale >= 88 and "Excellent" or "Good") or result == "Loss" and (club.Morale < 55 and "Poor" or "Average") or "Average"
			if club.InjuryMatches > 0 then club.InjuryMatches -= 1 end
			if club.SuspensionMatches > 0 then club.SuspensionMatches -= 1 end
			if #updates < 5 then table.insert(updates, { CardInstanceId = id, Name = cardName(card), FitnessBefore = beforeFitness, FitnessAfter = club.Fitness, ContractBefore = beforeContract, ContractAfter = club.ContractMatches, Form = club.Form }) end
		else
			club.Fitness = math.min(100, club.Fitness + 6)
			club.Sharpness = math.max(35, club.Sharpness - 2)
			if club.Role == "Star" then club.Morale = math.max(0, club.Morale - 2) end
		end
		profile.PlayerCardMeta[id].ClubMatchSnapshot = nil
		local individual = profile.PlayerCardMeta[id].IndividualBoosters
		if individual and type(individual.Active) == "table" then
			for index = #individual.Active, 1, -1 do local booster = individual.Active[index] booster.MatchesRemaining = math.max(0, (tonumber(booster.MatchesRemaining) or 1) - 1) if booster.MatchesRemaining <= 0 then table.remove(individual.Active, index) end end
		end
	end
	local isPreseason = fixture and fixture.IsPreseason == true
	if not isPreseason then management.Matchweek += 1 end
	management.TrainingActions = management.MaximumTrainingActions
	management.TacticalFamiliarity = math.max(45, management.TacticalFamiliarity - 2)
	management.ChemistryBoostFixtures = math.max(0, management.ChemistryBoostFixtures - 1)
	local income = clampInteger(reward and (reward.GrantedCoins or reward.Coins), 0, 100000000)
	-- Attribute the granted match reward once across the finance desk categories. This keeps
	-- the analytics cumulative without making the revenue total larger than the actual payout.
	local isTrophyWin = fixture and fixture.IsPromotionFinal and result == "Win"
	local tickets = math.floor(income * (isTrophyWin and .30 or .35))
	local supporters = math.floor(income * (isTrophyWin and .10 or .12))
	local winBonus = result == "Win" and math.floor(income * (isTrophyWin and .10 or .15)) or 0
	local competition = isTrophyWin and math.floor(income * .30) or 0
	local trophy = isTrophyWin and math.floor(income * .10) or 0
	local matchRevenue = math.max(0, income - tickets - supporters - winBonus - competition - trophy)
	ClubFinanceService.Credit(profile, income)
	management.Finance.MatchIncome = (tonumber(management.Finance.MatchIncome) or 0) + matchRevenue
	management.Finance.StadiumTickets = (tonumber(management.Finance.StadiumTickets) or 0) + tickets
	management.Finance.FanRevenue = (tonumber(management.Finance.FanRevenue) or 0) + supporters
	management.Finance.WinBonuses = (tonumber(management.Finance.WinBonuses) or 0) + winBonus
	management.Finance.CompetitionRewards = (tonumber(management.Finance.CompetitionRewards) or 0) + competition
	management.Finance.TrophyRewards = (tonumber(management.Finance.TrophyRewards) or 0) + trophy
	management.Finance.PrizeMoney = (tonumber(management.Finance.PrizeMoney) or 0) + competition + trophy
	if not isPreseason and management.Matchweek % 3 == 0 then management.Utilities.fitness_recovery = (tonumber(management.Utilities.fitness_recovery) or 0) + 1 end
	local matchNumber = isPreseason and tonumber(fixture.Index) or management.Matchweek - 1
	local story = { Id = HttpService:GenerateGUID(false), Category = isPreseason and "PRESEASON NEWS" or "CLUB NEWS", Headline = isPreseason and (result == "Win" and "CLUB BUILD MOMENTUM IN PRESEASON" or result == "Draw" and "PRESEASON FRIENDLY ENDS LEVEL" or "CLUB CONTINUE PRESEASON WORK") or result == "Win" and "YOUR CLUB CONTINUE THEIR RISE" or result == "Draw" and "POINTS SHARED ON MATCHDAY" or "CLUB REGROUP AFTER DEFEAT", Body = tostring(fixture and fixture.OpponentTeamName or "The opposition") .. "  /  " .. (isPreseason and "Friendly " or "Matchweek ") .. tostring(matchNumber), CreatedAt = os.time() }
	table.insert(management.News, 1, story)
	local postMatch = { Result = result, Opponent = fixture and fixture.OpponentTeamName, OpponentTeamId = fixture and fixture.OpponentTeamId, Matchweek = matchNumber, Competition = isPreseason and "PRESEASON FRIENDLY" or "CLUB LEAGUE", Income = income, PlayerUpdates = updates, TableMovement = nil }
	management.PostMatch = postMatch
	management.ResultLedger[ledgerKey] = copy(postMatch)
	return postMatch
end

function Service.Handle(profile: any, action: string, payload: any, season: any?): (boolean, string)
	payload = type(payload) == "table" and payload or {}
	if action == "SelectClubWorldLeague" then return Service.SelectLeague(profile, tostring(payload.LeagueId or ""), season)
	elseif action == "AutoRegisterOfficialSquad" then return OfficialSquadService.AutoRegister(profile)
	elseif action == "CallUpAcademyPlayer" then return OfficialSquadService.CallUpAcademyPlayer(profile, tostring(payload.YouthId or ""))
	elseif action == "ReleaseAcademyPlayer" then return AcademyService.Release(profile, tostring(payload.YouthId or ""))
	elseif action == "RegisterOfficialSquad" then return OfficialSquadService.Register(profile, payload.CardInstanceIds)
	elseif action == "SetClubSquadRole" then return OfficialSquadService.SetRole(profile, tostring(payload.CardInstanceId or ""), tostring(payload.Role or ""))
	elseif action == "SetClubCaptain" then return OfficialSquadService.SetCaptain(profile, tostring(payload.CardInstanceId or ""))
	elseif action == "StartPlayerConversation" then local ok, message = PlayerRelationshipService.Converse(profile, tostring(payload.CardInstanceId or ""), tostring(payload.TopicId or ""), payload.InitiatedByPlayer == true) return ok, message
	elseif action == "StartContractNegotiation" then local ok, message = ContractNegotiationService.Start(profile, tostring(payload.CardInstanceId or ""), tostring(payload.RequestId or "")) return ok, message
	elseif action == "ContinueContractConversation" then local ok, message = ContractNegotiationService.PlayerConversation(profile, tostring(payload.CardInstanceId or ""), tostring(payload.Response or "")) return ok, message
	elseif action == "SubmitContractOffer" then local ok, message = ContractNegotiationService.Offer(profile, tostring(payload.CardInstanceId or ""), payload.Offer) return ok, message
	elseif action == "CancelContractNegotiation" then local ok, message = ContractNegotiationService.Cancel(profile, tostring(payload.CardInstanceId or "")) return ok, message
	elseif action == "SignClubContract" then local ok, message = ContractNegotiationService.Sign(profile, tostring(payload.CardInstanceId or ""), tostring(payload.RequestId or "")) return ok, message
	elseif action == "HireClubCoach" then return CoachingStaffService.Hire(profile, tostring(payload.CoachId or ""), tostring(payload.RequestId or ""), tostring(payload.PaymentMethod or "TrainingCredits"))
	elseif action == "ScheduleClubTraining" then return CoachingStaffService.Schedule(profile, payload)
	elseif action == "AssignClubScout" then local ok, message = ScoutAssignmentService.Assign(profile, payload) return ok, message
	elseif action == "MeetScoutedCandidate" then local ok, message = ScoutAssignmentService.Meet(profile, tostring(payload.CandidateId or "")) return ok, message
	elseif action == "SubmitScoutedCandidateOffer" then local ok, message = ScoutAssignmentService.Offer(profile, tostring(payload.CandidateId or ""), payload.Offer) return ok, message
	elseif action == "SignScoutedCandidate" then local ok, message = ScoutAssignmentService.Sign(profile, tostring(payload.CandidateId or ""), tostring(payload.RequestId or "")) return ok, message
	elseif action == "SelectPreseasonTournament" then return PreseasonService.Select(profile, tostring(payload.TournamentId or ""))
	elseif action == "ApplyIndividualBooster" then local ok, message = IndividualBoosterService.Apply(profile, tostring(payload.CardInstanceId or ""), tostring(payload.BoosterId or ""), tostring(payload.RequestId or "")) return ok, message
	elseif action == "AdvanceClubDay" then local ok, message = ClubCalendarService.Advance(profile, tostring(payload.RequestId or "")) return ok, message
	elseif action == "SelectClubCalendarDay" then return ClubCalendarService.SelectDay(profile, tonumber(payload.Day) or 0)
	elseif action == "AcknowledgeClubCalendarTask" then return ClubCalendarService.AcknowledgeTask(profile, tostring(payload.TaskId or ""), tonumber(payload.Day))
	elseif action == "RunClubTraining" then return Service.RunTraining(profile, tostring(payload.TrainingId or ""), payload.CardInstanceId and tostring(payload.CardInstanceId) or nil)
	elseif action == "UseClubUtility" then return Service.UseUtility(profile, tostring(payload.UtilityId or ""), payload.CardInstanceId and tostring(payload.CardInstanceId) or nil)
	elseif action == "UpvoteClubNews" then return WorldNewsService.Upvote(profile, tostring(payload.StableId or ""))
	end
	return false, "Unsupported club-management action."
end

return Service

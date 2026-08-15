--!strict

local PlayabilityUnlockConfig = {}

local ALWAYS_AVAILABLE = {
	Home = true,
	Play = true,
	UltimateTeam = true,
	AILab = true,
	WorldCup = true,
	Dynasty = true,
	Club = true,
	Store = true,
	Settings = true,
}

local TWO_MATCH_ROUTES = {
	Inventory = true,
}

local THREE_MATCH_ROUTES = {
	Campaign = true,
}

local WORLD_CUP_ROUTES = {
	Ranked = true,
	MyPlayer = true,
	FiveVFive = true,
	Clubs = true,
	Career = true,
}

local function state(progression: any): (boolean, number, boolean, boolean)
	if type(progression) ~= "table" then return true, 3, true, true end
	local progress = if type(progression.PlayabilityProgress) == "table" then progression.PlayabilityProgress else progression
	if type(progress) ~= "table" then return true, 3, true, true end
	local legacy = progress.LegacyAccessGranted == true
	local completed = math.max(0, math.floor(tonumber(progress.CompletedMatches) or 0))
	local completedClubLeague = math.max(0, math.floor(tonumber(progress.CompletedClubLeagueMatches) or 0))
	local worldCupComplete = legacy or progress.ClubFoundationCompleted == true or progress.FirstWorldCupRunCompleted == true
	local competeUnlocked = legacy or progress.FirstWorldCupRunCompleted == true or progress.CompeteUnlocked == true or completedClubLeague >= 3
	return legacy, completed, worldCupComplete, competeUnlocked
end

function PlayabilityUnlockConfig.RouteUnlocked(progression: any, route: string): boolean
	if ALWAYS_AVAILABLE[route] then return true end
	local legacy, completed, worldCupComplete, competeUnlocked = state(progression)
	if legacy then return true end
	if route == "Compete" then return competeUnlocked end
	if TWO_MATCH_ROUTES[route] then return completed >= 2 end
	if THREE_MATCH_ROUTES[route] then return completed >= 3 end
	if WORLD_CUP_ROUTES[route] then return competeUnlocked end
	return worldCupComplete
end

function PlayabilityUnlockConfig.FeatureUnlocked(progression: any, feature: string): boolean
	local legacy, completed, worldCupComplete, competeUnlocked = state(progression)
	if legacy then return true end
	if feature == "PlayerDetails" or feature == "FirstReward" then return completed >= 1 end
	if feature == "Squad" or feature == "Inventory" then return completed >= 2 end
	if feature == "Packs" or feature == "Chemistry" or feature == "Ascension" then return completed >= 3 end
	if feature == "Ranked" or feature == "AdvancedCompetitiveSettings" then return competeUnlocked end
	return worldCupComplete
end

function PlayabilityUnlockConfig.ClientSummary(progression: any): any
	local legacy, completed, worldCupComplete, competeUnlocked = state(progression)
	return {
		CompletedMatches = completed,
		LegacyAccess = legacy,
		FirstReward = legacy or completed >= 1,
		Squad = legacy or completed >= 2,
		Inventory = legacy or completed >= 2,
		Packs = legacy or completed >= 3,
		Chemistry = legacy or completed >= 3,
		Ascension = legacy or completed >= 3,
		Ranked = competeUnlocked,
		Compete = competeUnlocked,
		AdvancedCompetitiveSettings = competeUnlocked,
	}
end

function PlayabilityUnlockConfig.RouteRequirement(route: string): string
	if TWO_MATCH_ROUTES[route] then return "Complete two club matches to unlock this section." end
	if THREE_MATCH_ROUTES[route] then return "Complete three club matches to unlock this section." end
	if route == "Compete" or WORLD_CUP_ROUTES[route] then return "Complete three Club League fixtures to unlock this section." end
	return "Continue building your club to unlock this section."
end

return table.freeze(PlayabilityUnlockConfig)

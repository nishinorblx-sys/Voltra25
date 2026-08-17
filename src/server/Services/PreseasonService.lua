--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Calendar = require(ReplicatedStorage.VTR.Shared.ClubSeasonCalendar)

local Service = {}

local TOURNAMENTS = {
	regional = { TournamentId = "regional", Name = "REGIONAL INVITATIONAL", Difficulty = "Easy", TrainingCredits = 18, Coins = 900, Booster = "confidence" },
	continental = { TournamentId = "continental", Name = "CONTINENTAL SERIES", Difficulty = "Medium", TrainingCredits = 24, Coins = 1400, Booster = "passing" },
	elite = { TournamentId = "elite", Name = "ELITE CHAMPIONS TOUR", Difficulty = "Hard", TrainingCredits = 30, Coins = 2000, Booster = "shooting" },
}

local OPPONENTS = {
	{ Name = "NOVA ATHLETIC", TacticLabel = "Aggressive high press", StarPlayerName = "L. MORENO", ScoutSummary = "Expect pressure on the first pass. Play beyond their front line and attack the space behind both fullbacks." },
	{ Name = "RACING VOLT", TacticLabel = "Direct counter-attack", StarPlayerName = "A. KONE", ScoutSummary = "Protect central turnovers and keep recovery pace behind the ball when the attack commits numbers." },
	{ Name = "UNION AURORA", TacticLabel = "Patient possession", StarPlayerName = "T. NOVAK", ScoutSummary = "Deny the central creator, stay compact, and use the wide channel when possession is recovered." },
}

function Service.Select(profile: any, tournamentId: string): (boolean, string)
	local definition = TOURNAMENTS[tournamentId]
	local preseason = profile.ClubMode.Preseason
	if not definition then return false, "Choose a valid preseason tournament." end
	if preseason.Selected then return false, "The preseason tournament is already locked." end
	preseason.TournamentId = tournamentId
	preseason.Selected = true
	profile.ClubMode.LeagueSelection.Locked = true
	preseason.Fixtures = {}
	for index = 1, 3 do
		local opponent = OPPONENTS[index]
		table.insert(preseason.Fixtures, { FixtureId = "preseason:" .. tournamentId .. ":" .. tostring(index), Day = Calendar.PreseasonDay(index), Opponent = opponent.Name, TacticLabel = opponent.TacticLabel, StarPlayerName = opponent.StarPlayerName, ScoutSummary = opponent.ScoutSummary, Played = false, Result = "" })
	end
	return true, definition.Name .. " selected."
end

function Service.Claim(profile: any, resultId: string): (boolean, string, any?)
	local preseason = profile.ClubMode.Preseason
	local definition = TOURNAMENTS[preseason.TournamentId]
	if not definition or #preseason.Fixtures ~= 3 then return false, "Preseason is not ready.", nil end
	for _, fixture in preseason.Fixtures do if fixture.Played ~= true then return false, "Complete all three preseason matches first.", nil end end
	if preseason.RewardLedger[resultId] then return true, "Preseason reward already claimed.", preseason.RewardLedger[resultId] end
	profile.ClubMode.TrainingCredits += definition.TrainingCredits
	profile.Currency.Coins += definition.Coins
	profile.ClubMode.IndividualBoosters.Inventory[definition.Booster] = (profile.ClubMode.IndividualBoosters.Inventory[definition.Booster] or 0) + 1
	local reward = { TrainingCredits = definition.TrainingCredits, Coins = definition.Coins, Booster = definition.Booster }
	preseason.RewardLedger[resultId] = reward
	preseason.Completed = true
	return true, "Preseason rewards granted.", reward
end

function Service.Public(profile: any): any return { Options = TOURNAMENTS, State = profile.ClubMode.Preseason } end

return Service

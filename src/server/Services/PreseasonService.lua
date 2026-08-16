--!strict

local Service = {}

local TOURNAMENTS = {
	regional = { TournamentId = "regional", Name = "REGIONAL INVITATIONAL", Difficulty = "Easy", TrainingCredits = 18, Coins = 900, Booster = "confidence" },
	continental = { TournamentId = "continental", Name = "CONTINENTAL SERIES", Difficulty = "Medium", TrainingCredits = 24, Coins = 1400, Booster = "passing" },
	elite = { TournamentId = "elite", Name = "ELITE CHAMPIONS TOUR", Difficulty = "Hard", TrainingCredits = 30, Coins = 2000, Booster = "shooting" },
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
	for index = 1, 3 do table.insert(preseason.Fixtures, { FixtureId = "preseason:" .. tournamentId .. ":" .. tostring(index), Day = 7 + (index - 1) * 3, Opponent = ({ "NOVA ATHLETIC", "RACING VOLT", "UNION AURORA" })[index], Played = false, Result = "" }) end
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

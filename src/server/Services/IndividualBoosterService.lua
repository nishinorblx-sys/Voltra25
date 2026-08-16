--!strict

local Service = {}

local DEFINITIONS = {
	pace = { Name = "PACE", Stats = { acceleration = 3, sprintSpeed = 3 }, Duration = 3, Permanent = false, Policy = "Match-only; does not affect transfer value" },
	shooting = { Name = "SHOOTING", Stats = { finishing = 4, shotPower = 4 }, Duration = 3, Permanent = false, Policy = "Match-only; does not affect transfer value" },
	passing = { Name = "PASSING", Stats = { shortPassing = 4, vision = 4 }, Duration = 3, Permanent = false, Policy = "Match-only; does not affect transfer value" },
	dribbling = { Name = "DRIBBLING", Stats = { dribbling = 4, ballControl = 4 }, Duration = 3, Permanent = false, Policy = "Match-only; does not affect transfer value" },
	defending = { Name = "DEFENDING", Stats = { defending = 4, interceptions = 4 }, Duration = 3, Permanent = false, Policy = "Match-only; does not affect transfer value" },
	physical = { Name = "PHYSICAL", Stats = { strength = 4, stamina = 4 }, Duration = 3, Permanent = false, Policy = "Match-only; does not affect transfer value" },
	confidence = { Name = "CONFIDENCE", Stats = {}, Mood = 18, Duration = 3, Permanent = false, Policy = "Temporary mood support; does not transfer" },
	fitness_protection = { Name = "FITNESS PROTECTION", Stats = {}, FitnessProtection = 25, Duration = 3, Permanent = false, Policy = "Temporary fatigue reduction; does not transfer" },
}

function Service.Apply(profile: any, cardId: string, boosterId: string, requestId: string): (boolean, string, any?)
	local definition = DEFINITIONS[boosterId]
	local inventory = profile.ClubMode.IndividualBoosters
	if inventory.ApplicationLedger[requestId] then return true, "Booster application already processed.", inventory.ApplicationLedger[requestId] end
	if not definition or (tonumber(inventory.Inventory[boosterId]) or 0) <= 0 then return false, "That individual booster is unavailable.", nil end
	local meta = profile.PlayerCardMeta[cardId]
	if not meta then return false, "Choose an owned player.", nil end
	meta.IndividualBoosters = type(meta.IndividualBoosters) == "table" and meta.IndividualBoosters or { Active = {}, PermanentCapacityUsed = 0 }
	if #meta.IndividualBoosters.Active >= 2 then return false, "This player already has the maximum two active temporary boosters.", nil end
	local before = {}
	local after = {}
	for stat, amount in definition.Stats do before[stat] = tonumber(meta.BaseDetailedStats and meta.BaseDetailedStats[stat]) or 0 after[stat] = math.clamp(before[stat] + amount, 0, 99) end
	local application = { ApplicationId = requestId, BoosterId = boosterId, Name = definition.Name, Stats = table.clone(definition.Stats), Before = before, After = after, AppliedDay = profile.ClubMode.ClubCalendar.CurrentDay, ExpiresAfterMatch = definition.Duration, MatchesRemaining = definition.Duration, Permanent = definition.Permanent, DevelopmentCapacityUsed = 0, TransferPolicy = definition.Policy, BindingPolicy = "Bound to this exact card instance while active", FitnessProtection = definition.FitnessProtection }
	table.insert(meta.IndividualBoosters.Active, application)
	inventory.Inventory[boosterId] -= 1
	if definition.Mood then local mood = profile.ClubMode.PlayerMood[cardId] if mood then mood.Score = math.clamp(mood.Score + definition.Mood, -100, 100) mood.LastReason = "Confidence booster" end end
	inventory.ApplicationLedger[requestId] = application
	return true, definition.Name .. " applied.", application
end

function Service.Public(profile: any, cardId: string): any return { Definitions = DEFINITIONS, Inventory = profile.ClubMode.IndividualBoosters.Inventory, PlayerState = profile.PlayerCardMeta[cardId] and profile.PlayerCardMeta[cardId].IndividualBoosters } end

return Service

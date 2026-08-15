--!strict

local HttpService = game:GetService("HttpService")
local PlayerDatabase = require(script.Parent.PlayerDatabase)

local CardInstanceFactory = {}

local function roleFor(position: string): string
	if position == "GK" then return "KEEPER" end
	if position == "CB" or position == "LB" or position == "RB" then return "DEFENDER" end
	if position == "CM" or position == "CDM" or position == "CAM" then return "CREATOR" end
	return "ATTACKER"
end

local function basePlayerId(playerId:any):string
	local value=tostring(playerId or "")
	for _,suffix in{"_team_of_the_week","_rising_star","_voltra_hero","_champion","_event","_limited","_spark","_electrum","_hero","_storm","_mythic"}do
		if string.sub(value,-#suffix)==suffix then return string.sub(value,1,#value-#suffix)end
	end
	return value
end

function CardInstanceFactory.Create(playerDefinition: any): any
	local instanceId = "card_" .. HttpService:GenerateGUID(false)
	local cardType = playerDefinition.cardType
	local instance = {
		cardInstanceId = instanceId,
		playerId = playerDefinition.playerId,
		basePlayerId = playerDefinition.basePlayerId or basePlayerId(playerDefinition.playerId),
		displayName = playerDefinition.displayName,
		rarity = playerDefinition.rarity,
		overall = playerDefinition.overall,
		bestPosition = playerDefinition.bestPosition,
		positions = table.clone(playerDefinition.positions),
		appearance = table.clone(playerDefinition.appearance),
		portraitSeed = playerDefinition.portraitSeed,
		mainStats = table.clone(playerDefinition.mainStats),
		cardType = cardType,
		location = "club",
		-- Compatibility aliases for the current squad and mode UI.
		Id = instanceId,
		PlayerId = playerDefinition.playerId,
		BasePlayerId = playerDefinition.basePlayerId or basePlayerId(playerDefinition.playerId),
		Name = playerDefinition.displayName,
		Rating = playerDefinition.overall,
		Position = playerDefinition.bestPosition,
		Rarity = playerDefinition.rarity,
		CardType = cardType,
		MainStats = table.clone(playerDefinition.mainStats),
		ShortName = playerDefinition.shortName,
		Country = playerDefinition.country,
		League = playerDefinition.league,
		Club = playerDefinition.fictionalClub,
		Nation = playerDefinition.nationality,
		RoleTag = roleFor(playerDefinition.bestPosition),
	}
	if playerDefinition.academyGenerated == true then
		instance.AcademyGenerated = true
		instance.Potential = playerDefinition.potential
		instance.Age = playerDefinition.age
		instance.PreferredFoot = playerDefinition.preferredFoot
		instance.Height = playerDefinition.height
		instance.BodyProfile = playerDefinition.bodyProfile
		instance.DevelopmentArchetype = playerDefinition.archetype
	end
	return instance
end

function CardInstanceFactory.Hydrate(instance: any): boolean
	local definition = PlayerDatabase.Get(instance.playerId or instance.PlayerId or "")
	if not definition and instance.AcademyGenerated == true then
		instance.cardInstanceId = instance.cardInstanceId or instance.Id or ("card_" .. HttpService:GenerateGUID(false))
		instance.playerId = tostring(instance.playerId or instance.PlayerId or "")
		instance.basePlayerId = instance.basePlayerId or instance.BasePlayerId or instance.playerId
		instance.positions = type(instance.positions) == "table" and instance.positions or { tostring(instance.bestPosition or instance.Position or "CM") }
		instance.appearance = type(instance.appearance) == "table" and instance.appearance or {}
		instance.mainStats = type(instance.mainStats) == "table" and instance.mainStats or type(instance.MainStats) == "table" and table.clone(instance.MainStats) or {}
		instance.location = instance.location or instance.Location or "reserves"
		instance.Id = instance.cardInstanceId instance.PlayerId = instance.playerId instance.BasePlayerId = instance.basePlayerId instance.Location = instance.location
		instance.displayName = instance.displayName or instance.Name instance.Name = instance.displayName
		instance.overall = tonumber(instance.overall or instance.Rating) or 50 instance.Rating = instance.overall
		instance.bestPosition = tostring(instance.bestPosition or instance.Position or "CM") instance.Position = instance.bestPosition
		instance.rarity = tostring(instance.rarity or instance.Rarity or "Bronze") instance.Rarity = instance.rarity
		instance.cardType = tostring(instance.cardType or instance.CardType or "Base") instance.CardType = instance.cardType instance.MainStats = table.clone(instance.mainStats)
		instance.RoleTag = roleFor(instance.bestPosition)
		return true
	end
	if not definition then return false end
	instance.cardInstanceId = instance.cardInstanceId or instance.Id or ("card_" .. HttpService:GenerateGUID(false))
	instance.playerId = definition.playerId
	instance.basePlayerId = instance.basePlayerId or instance.BasePlayerId or basePlayerId(definition.playerId)
	instance.displayName = definition.displayName
	instance.rarity = definition.rarity
	instance.overall = definition.overall
	instance.bestPosition = definition.bestPosition
	instance.positions = table.clone(definition.positions)
	instance.appearance = table.clone(definition.appearance)
	instance.mainStats = table.clone(definition.mainStats)
	instance.cardType = definition.cardType
	instance.portraitSeed = definition.portraitSeed
	instance.location = instance.location or instance.Location or "club"
	instance.Location = instance.location
	instance.Id = instance.cardInstanceId
	instance.PlayerId = definition.playerId
	instance.BasePlayerId = instance.basePlayerId
	instance.Name = definition.displayName
	instance.Rating = definition.overall
	instance.Position = definition.bestPosition
	instance.Rarity = instance.rarity
	instance.CardType = instance.cardType
	instance.MainStats = table.clone(definition.mainStats)
	instance.ShortName = definition.shortName
	instance.Country = definition.country
	instance.League = definition.league
	instance.Club = definition.fictionalClub
	instance.Nation = definition.nationality
	instance.RoleTag = roleFor(definition.bestPosition)
	return true
end

function CardInstanceFactory.FromLegacy(legacy: any, ordinal: number): any
	local rarity = legacy.Rarity or legacy.rarity or "Starter"
	local pool = PlayerDatabase.Pools[rarity] or PlayerDatabase.Pools.Starter
	local wantedPosition = legacy.Position or legacy.bestPosition
	local candidates = {}
	for _, definition in pool do if not wantedPosition or definition.bestPosition == wantedPosition then table.insert(candidates, definition) end end
	if #candidates == 0 then candidates = pool end
	return CardInstanceFactory.Create(candidates[((ordinal - 1) % #candidates) + 1])
end

function CardInstanceFactory.GetDetails(instance: any): any?
	local definition = PlayerDatabase.Get(instance.playerId or instance.PlayerId or "")
	if not definition and instance.AcademyGenerated == true then
		return {
			cardInstanceId = instance.cardInstanceId or instance.Id, Id = instance.cardInstanceId or instance.Id, playerId = instance.playerId or instance.PlayerId, PlayerId = instance.playerId or instance.PlayerId,
			basePlayerId = instance.basePlayerId or instance.BasePlayerId, BasePlayerId = instance.basePlayerId or instance.BasePlayerId, displayName = instance.displayName or instance.Name, Name = instance.displayName or instance.Name,
			overall = instance.overall or instance.Rating, Rating = instance.overall or instance.Rating, bestPosition = instance.bestPosition or instance.Position, Position = instance.bestPosition or instance.Position,
			positions = table.clone(instance.positions or { instance.bestPosition or instance.Position }), appearance = table.clone(instance.appearance or {}), mainStats = table.clone(instance.mainStats or instance.MainStats or {}), MainStats = table.clone(instance.mainStats or instance.MainStats or {}),
			rarity = instance.rarity or instance.Rarity, Rarity = instance.rarity or instance.Rarity, cardType = instance.cardType or instance.CardType, CardType = instance.cardType or instance.CardType,
			country = instance.Country, nationality = instance.Nation, fictionalClub = instance.Club, Club = instance.Club, Nation = instance.Nation, league = instance.League,
			potential = instance.Potential, age = instance.Age, preferredFoot = instance.PreferredFoot, height = instance.Height, bodyProfile = instance.BodyProfile, academyGenerated = true,
		}
	end
	if not definition then return nil end
	local details = table.clone(definition)
	details.cardInstanceId = instance.cardInstanceId or instance.Id
	details.rarity = definition.rarity
	details.cardType = instance.cardType or instance.CardType or definition.cardType
	details.Rarity = details.rarity
	details.CardType = details.cardType
	details.Id = details.cardInstanceId
	details.PlayerId = details.playerId
	details.basePlayerId = instance.basePlayerId or instance.BasePlayerId or basePlayerId(details.playerId)
	details.BasePlayerId = details.basePlayerId
	details.Name = details.displayName
	details.Rating = details.overall
	details.Position = details.bestPosition
	details.Club = details.fictionalClub
	details.Nation = details.nationality
	details.MainStats = table.clone(details.mainStats)
	return details
end

return CardInstanceFactory

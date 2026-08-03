--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Source = require(script.Parent.Parent.RawData.VTRPlayers)
local RarityConfig = require(ReplicatedStorage.VTR.Shared.RarityConfig)
local AppearanceTypes = require(ReplicatedStorage.VTR.Shared.AppearanceTypes)
local CardTypes = require(ReplicatedStorage.VTR.Shared.CardTypes)

local loaded = false
local loading = false
local players: { any } = {}
local byId: { [string]: any } = {}
local pools: { [string]: { any } } = {}
local typePools: { [string]: { any } } = {}
local typedPools: { [string]: { [string]: { any } } } = {}
local indexes: any = { country = {}, club = {}, position = {}, rarity = {}, cardType = {} }

local function add(index: any, key: string, player: any)
	index[key] = index[key] or {}
	table.insert(index[key], player)
end

local function build()
	if loaded then return end
	if loading then
		error("PlayerDatabase build re-entered before the initial load completed")
	end
	loading = true
	local allPlayers = Source.LoadAll()
	local nextById = {}
	local nextPools = {}
	local nextTypePools = {}
	local nextTypedPools = {}
	local nextIndexes = { country = {}, club = {}, position = {}, rarity = {}, cardType = {} }
	for index, player in allPlayers do
		nextById[player.playerId] = player
		nextPools[player.rarity] = nextPools[player.rarity] or {}
		table.insert(nextPools[player.rarity], player)
		nextTypePools[player.cardType] = nextTypePools[player.cardType] or {}
		table.insert(nextTypePools[player.cardType], player)
		nextTypedPools[player.cardType] = nextTypedPools[player.cardType] or {}
		nextTypedPools[player.cardType][player.rarity] = nextTypedPools[player.cardType][player.rarity] or {}
		table.insert(nextTypedPools[player.cardType][player.rarity], player)
		add(nextIndexes.country, string.lower(player.country), player)
		add(nextIndexes.club, string.lower(player.club), player)
		add(nextIndexes.rarity, string.lower(player.rarity), player)
		add(nextIndexes.cardType, string.lower(player.cardType), player)
		for _, position in player.positions do
			add(nextIndexes.position, string.lower(position), player)
		end
	end
	nextPools.Starter = nextPools.Bronze
	nextPools.Common = nextPools.Bronze
	nextPools.Mythic = nextPools.Mythic or nextPools.Icon or nextPools.Legendary
	players = allPlayers
	byId = nextById
	pools = nextPools
	typePools = nextTypePools
	typedPools = nextTypedPools
	indexes = nextIndexes
	loaded = true
	loading = false
end

local function lazyArray(get: () -> { any })
	return setmetatable({}, {
		__index = function(_, key) build(); return get()[key] end,
		__len = function(_) build(); return #get() end,
		__iter = function(_) build(); return next, get(), nil end,
	})
end

local function lazyMap(get: () -> any)
	return setmetatable({}, {
		__index = function(_, key) build(); return get()[key] end,
		__iter = function(_) build(); return next, get(), nil end,
	})
end

local Database: any = {
	Count = Source.Count,
	Players = lazyArray(function() return players end),
	ById = setmetatable({}, {
		__index = function(_, key)
			if type(key) ~= "string" then return nil end
			if byId[key] then return byId[key] end
			local found = Source.Get(key)
			if found then byId[key] = found end
			return found
		end,
		__iter = function(_) build(); return next, byId, nil end,
	}),
	Pools = lazyMap(function() return pools end),
	TypePools = lazyMap(function() return typePools end),
	TypedPools = lazyMap(function() return typedPools end),
	Indexes = lazyMap(function() return indexes end),
	Source = Source.Source,
}

function Database.Get(playerId: string): any?
	local found = byId[playerId]
	if found then return found end
	found = Source.Get(playerId)
	if found then byId[playerId] = found end
	return found
end

function Database.Search(filters: any, offset: number?, limit: number?): any
	build()
	filters = type(filters) == "table" and filters or {}
	offset = math.max(0, offset or 0)
	limit = math.clamp(limit or 50, 1, 100)
	local candidates = players
	local position = type(filters.position) == "string" and string.lower(filters.position) or nil
	local rarity = type(filters.rarity) == "string" and string.lower(filters.rarity) or nil
	local country = type(filters.country) == "string" and string.lower(filters.country) or nil
	local club = type(filters.club) == "string" and string.lower(filters.club) or nil
	if position and position ~= "" and indexes.position[position] then
		candidates = indexes.position[position]
	elseif rarity and rarity ~= "" and indexes.rarity[rarity] then
		candidates = indexes.rarity[rarity]
	elseif country and country ~= "" and indexes.country[country] then
		candidates = indexes.country[country]
	elseif club and club ~= "" and indexes.club[club] then
		candidates = indexes.club[club]
	end
	local name = type(filters.name) == "string" and string.lower(filters.name) or ""
	local minimum = tonumber(filters.minimumOverall) or 0
	local maximum = tonumber(filters.maximumOverall) or 99
	local matches = {}
	for _, player in candidates do
		if player.overall >= minimum and player.overall <= maximum
			and (name == "" or string.find(string.lower(player.displayName), name, 1, true))
			and (not country or country == "" or string.lower(player.country) == country)
			and (not club or club == "" or string.lower(player.club) == club)
			and (not rarity or rarity == "" or string.lower(player.rarity) == rarity)
			and (not position or position == "" or table.find(player.positions, string.upper(position))) then
			table.insert(matches, player)
		end
	end
	local sort = filters.sort or "overall"
	table.sort(matches, function(a, b)
		if sort == "name" then return a.displayName < b.displayName end
		if sort == "potential" then return a.potential > b.potential end
		if sort == "value" then return a.value > b.value end
		return a.overall > b.overall
	end)
	local page = {}
	for index = offset + 1, math.min(#matches, offset + limit) do table.insert(page, matches[index]) end
	return { Total = #matches, Offset = offset, Limit = limit, Players = page }
end

function Database.Validate(): any
	build()
	local errors = {}
	local seen = {}
	local valid = 0
	for _, player in players do
		local ok = true
		if seen[player.playerId] then
			ok = false
			table.insert(errors, "duplicate playerId " .. player.playerId)
		else
			seen[player.playerId] = true
		end
		if type(player.portraitSeed) ~= "number" then ok = false; table.insert(errors, "missing portraitSeed " .. player.playerId) end
		if not RarityConfig.Valid[player.rarity] then ok = false; table.insert(errors, "invalid rarity " .. player.playerId) end
		if not table.find(CardTypes.CardTypes, player.cardType) then ok = false; table.insert(errors, "invalid cardType " .. player.playerId) end
		if type(player.appearance.specialPortrait) ~= "boolean" then ok = false; table.insert(errors, "invalid specialPortrait " .. player.playerId) end
		for _, field in AppearanceTypes.Required do
			local allowed = AppearanceTypes.Allowed[field]
			if not allowed or not allowed[player.appearance[field]] then
				ok = false
				table.insert(errors, "invalid " .. field .. " " .. player.playerId)
				break
			end
		end
		if ok then valid += 1 end
		if #errors >= 100 then break end
	end
	return { Source = Source.Source, Total = #players, Valid = valid, Errors = errors, ErrorCount = #errors, ShardCount = Source.ShardCount }
end

return Database

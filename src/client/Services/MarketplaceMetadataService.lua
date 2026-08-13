--!strict

local MarketplaceService = game:GetService("MarketplaceService")

local Service = {}
local cache: {[string]: any} = {}
local pending: {[string]: {((any) -> ())}} = {}

local function keyFor(kind: string, id: number): string
	return kind .. ":" .. tostring(id)
end

local function infoType(kind: string): Enum.InfoType
	return kind == "GamePass" and Enum.InfoType.GamePass or Enum.InfoType.Product
end

local function fallback(kind: string, id: number): any
	return {Kind = kind, Id = id, PriceLoaded = false, LocalizedPriceText = "ROBUX CHECKOUT", Name = nil, RobuxPrice = nil}
end

function Service.Get(kind: string, id: number?): any
	local numeric = tonumber(id)
	if not numeric or numeric <= 0 then return fallback(kind, 0) end
	return cache[keyFor(kind, numeric)] or fallback(kind, numeric)
end

function Service.Request(kind: string, id: number?, callback: ((any) -> ())?): any
	local numeric = tonumber(id)
	if not numeric or numeric <= 0 then
		local result = fallback(kind, 0)
		if callback then task.defer(callback, result) end
		return result
	end
	local key = keyFor(kind, numeric)
	if cache[key] then
		if callback then task.defer(callback, cache[key]) end
		return cache[key]
	end
	if pending[key] then
		if callback then table.insert(pending[key], callback) end
		return fallback(kind, numeric)
	end
	pending[key] = {}
	if callback then table.insert(pending[key], callback) end
	task.spawn(function()
		local result = fallback(kind, numeric)
		local ok, info = pcall(function()
			return MarketplaceService:GetProductInfo(numeric, infoType(kind))
		end)
		if ok and type(info) == "table" then
			local price = tonumber(info.PriceInRobux)
			result = {
				Kind = kind,
				Id = numeric,
				PriceLoaded = price ~= nil,
				LocalizedPriceText = price and ("R$ " .. tostring(price)) or "ROBUX CHECKOUT",
				Name = info.Name,
				RobuxPrice = price,
			}
		end
		cache[key] = result
		local callbacks = pending[key] or {}
		pending[key] = nil
		for _, item in callbacks do task.defer(item, result) end
	end)
	return fallback(kind, numeric)
end

function Service.ApplyToOffer(offer: any, metadata: any)
	if type(offer) ~= "table" or type(metadata) ~= "table" then return end
	offer.PriceLoaded = metadata.PriceLoaded == true
	offer.LocalizedPriceText = tostring(metadata.LocalizedPriceText or "ROBUX CHECKOUT")
	offer.LiveRobuxPrice = metadata.RobuxPrice
	if metadata.Name and tostring(metadata.Name) ~= "" then
		offer.MarketplaceName = tostring(metadata.Name)
	end
	if offer.CurrencyAmount and metadata.RobuxPrice and metadata.RobuxPrice > 0 then
		offer.ValuePerRobux = offer.CurrencyAmount / metadata.RobuxPrice
	end
end

function Service.Reset()
	table.clear(cache)
	table.clear(pending)
end

return Service

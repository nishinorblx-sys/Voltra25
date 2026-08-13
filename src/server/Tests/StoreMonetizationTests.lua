--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.VTR.Shared
local Catalog = require(Shared.Catalog)
local MonetizationConfig = require(Shared.MonetizationConfig)
local Merch = require(Shared.StoreMerchandisingConfig)

local Tests = {}

local ExpectedGamePasses = {
	vip_pass = 1898672212,
	walkout_celebration_locker = 1899206226,
	custom_goal_music = 1900070256,
	premium_stadium = 1898216305,
	premium_club = 1900154242,
	world_cup_2x_speed = 1906308331,
}

local ExpectedProducts = {
	coin_small = 3608263594,
	coin_medium = 3608263688,
	coin_large = 3608263787,
	coin_elite = 3608263851,
	vp_mini = 3608264133,
	vp_standard = 3608264367,
	vp_pro = 3608264418,
	vp_elite = 3608264478,
	launch_bundle = 3608266186,
	coins_2x_30m = 3608265973,
	coins_2x_1h = 3608266029,
	daily_bundle_deal = 3608264766,
	star_card = 3608264587,
	star_reroll = 3608264682,
	founder_kit = 3608265699,
	limited_kit = 3608265669,
	animated_kit = 3608265610,
	premium_kit = 3608265565,
	limited_boots = 3608265863,
	animated_boots = 3608265788,
	premium_boots = 3608265741,
	goal_stadium_shake = 3608265501,
	goal_golden = 3608265453,
	goal_lightning = 3608265402,
	goal_fire = 3608265340,
	goal_smoke = 3608265250,
	celebrations_basic = 3608265016,
	celebrations_pro = 3608265057,
	celebrations_elite = 3608265113,
	celebrations_limited = 3608265158,
}

local SoldPacks = {
	"common_pack",
	"bronze_pack",
	"silver_pack",
	"gold_pack",
	"rare_pack",
	"elite_pack",
	"legendary_pack",
	"icon_pack",
	"mythic_pack",
	"voltra_pack",
	"totw_pack",
	"rising_star_pack",
	"hero_pack",
	"champion_pack",
	"event_pack",
	"limited_pack",
	"mythic_storm_pack",
	"elite_electrum",
}

local function assertTrue(condition: boolean, message: string)
	if not condition then error(message, 2) end
end

local function hasCosmetic(id: string): boolean
	for _, item in Catalog.Cosmetics do
		if item.Id == id then return true end
	end
	return false
end

local function hasKit(id: string): boolean
	for _, item in Catalog.Kits do
		if item.Id == id then return true end
	end
	return false
end

local function bestValue(bundleMap: any, ids: {string}, amountKey: string): string
	local bestId = ids[1]
	local best = -math.huge
	for _, id in ids do
		local bundle = bundleMap[id]
		local value = (tonumber(bundle[amountKey]) or 0) / math.max(1, tonumber(bundle.Robux) or 0)
		if value > best then
			best = value
			bestId = id
		end
	end
	return bestId
end

function Tests.Run(): any
	for id, gamePassId in ExpectedGamePasses do
		local pass = MonetizationConfig.GamePasses[id]
		assertTrue(pass ~= nil, "Missing gamepass " .. id)
		assertTrue(pass.GamePassId == gamePassId, "Changed GamePassId for " .. id)
		assertTrue(table.find(MonetizationConfig.GamePassOrder, id) ~= nil, "GamePassOrder missing " .. id)
		assertTrue(Merch.GamePasses[id] ~= nil, "Merchandising missing gamepass " .. id)
	end
	for id, productId in ExpectedProducts do
		local product = MonetizationConfig.Products[id] or MonetizationConfig.CoinBundles[id] or MonetizationConfig.VoltraPointBundles[id]
		assertTrue(product ~= nil, "Missing product " .. id)
		assertTrue(product.ProductId == productId, "Changed ProductId for " .. id)
		assertTrue(MonetizationConfig.GetProductById(productId) ~= nil, "ProductById missing " .. id)
	end
	local productIds = {}
	for id, productId in ExpectedProducts do
		assertTrue(productIds[productId] == nil, "Duplicate ProductId " .. tostring(productId) .. " on " .. id)
		productIds[productId] = id
	end
	for _, id in SoldPacks do
		assertTrue(Catalog.Packs[id] ~= nil, "Missing catalog pack " .. id)
		assertTrue(Merch.Packs[id] and Merch.Packs[id].StoreEligible == true, "Sold pack not store eligible " .. id)
		assertTrue(type(Catalog.Packs[id].Odds) == "table", "Pack odds missing " .. id)
	end
	for _, id in {"starter_launch", "starter_pack", "voltage_standard"} do
		assertTrue(Merch.Packs[id] and Merch.Packs[id].StoreEligible == false, "Hidden pack lacks explicit config " .. id)
	end
	for _, product in MonetizationConfig.Products do
		if product.GrantItemId then
			assertTrue(hasCosmetic(product.GrantItemId) or hasKit(product.GrantItemId), "GrantItemId does not resolve " .. tostring(product.GrantItemId))
		end
		if product.Kind == "CelebrationPack" then
			assertTrue(type(product.Pool) == "table" and #product.Pool > 0, "Celebration pool missing " .. product.Id)
			for _, id in product.Pool do assertTrue(hasCosmetic(id), "Celebration pool item missing " .. tostring(id)) end
		end
	end
	assertTrue(bestValue(MonetizationConfig.CoinBundles, {"coin_small", "coin_medium", "coin_large", "coin_elite"}, "Coins") == "coin_elite", "Coin best value mismatch")
	assertTrue(bestValue(MonetizationConfig.VoltraPointBundles, {"vp_mini", "vp_standard", "vp_pro", "vp_elite"}, "VoltraPoints") == "vp_standard", "VP best value mismatch")
	local dailyTotal = 0
	for _, reward in MonetizationConfig.DailyDealRewards do dailyTotal += tonumber(reward.Weight) or 0 end
	assertTrue(dailyTotal == 100, "Daily Deal weights must total 100")
	assertTrue(Merch.ResolveLegacy("Coins") == "Currency", "Old Coins tab did not migrate to Currency")
	local section, subcategory = Merch.ResolveLegacy("GoalEffects")
	assertTrue(section == "Cosmetics" and subcategory == "Goal Effects", "Old GoalEffects tab migration failed")
	return {Success = true, Message = "Store monetization config tests passed."}
end

return Tests

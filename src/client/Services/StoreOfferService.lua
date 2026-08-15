--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Catalog = require(ReplicatedStorage.VTR.Shared.Catalog)
local MonetizationConfig = require(ReplicatedStorage.VTR.Shared.MonetizationConfig)
local Merch = require(ReplicatedStorage.VTR.Shared.StoreMerchandisingConfig)

local Service = {}

local PackImages = {
	common_pack = "rbxassetid://88541515078602",
	bronze_pack = "rbxassetid://95199863848754",
	silver_pack = "rbxassetid://117369854088910",
	gold_pack = "rbxassetid://76563872695537",
	rare_pack = "rbxassetid://123833572779913",
	elite_pack = "rbxassetid://89868641605557",
	legendary_pack = "rbxassetid://118880577729741",
	mythic_pack = "rbxassetid://128585969811582",
	icon_pack = "rbxassetid://106350007803471",
	totw_pack = "rbxassetid://79767431709979",
	rising_star_pack = "rbxassetid://112619196185259",
	hero_pack = "rbxassetid://130458447129744",
	elite_electrum = "rbxassetid://126420935450850",
	mythic_storm_pack = "rbxassetid://139748842307385",
	limited_pack = "rbxassetid://105758570389082",
	event_pack = "rbxassetid://74401125599429",
	champion_pack = "rbxassetid://126420935450850",
	voltra_pack = "rbxassetid://88541515078602",
}

local RarityOrder = {"Mythic", "Icon", "Legendary", "Elite", "Rare", "Gold", "Silver", "Bronze", "Common"}

local EquipSlots = {
	Kit = "ActiveKit",
	Boot = "BootStyle",
	GoalEffect = "GoalEffect",
	Celebration = "Celebration",
	Walkout = "Walkout",
	GoalMusic = "GoalMusic",
	ProfileFrame = "ProfileFrame",
	Banner = "ClubBanner",
	Nameplate = "Nameplate",
	Crest = "Crest",
	Stadium = "StadiumTheme",
}

local function clone(value: any): any
	if type(value) ~= "table" then return value end
	local result = {}
	for key, child in value do result[key] = clone(child) end
	return result
end

local function listHas(list: any, id: string): boolean
	return type(list) == "table" and table.find(list, id) ~= nil
end

local function findById(list: any, id: string): any?
	if type(list) ~= "table" then return nil end
	for _, item in list do
		if item.Id == id then return item end
	end
	return nil
end

local function catalogFrom(progression: any): any
	return progression and progression.StoreCatalog or {}
end

local function currencyFrom(progression: any): any
	return progression and progression.Currency or {Coins = 0, VoltraPoints = 0, Bolts = 0}
end

local function ownershipFrom(progression: any): any
	return progression and progression.StoreOwnership or {Kits = {}, Stadiums = {}, Cosmetics = {}, GamePasses = {}}
end

local function equippedFrom(ui: any): any
	return ui and ui.EquippedCosmetics or {}
end

local function formatNumber(value: any): string
	local text = tostring(math.floor(tonumber(value) or 0))
	repeat
		local nextText, changed = text:gsub("^(-?%d+)(%d%d%d)", "%1,%2")
		text = nextText
	until changed == 0
	return text
end

local function highestRarity(odds: any): string
	for _, rarity in RarityOrder do
		if odds and tonumber(odds[rarity]) and tonumber(odds[rarity]) > 0 then return rarity end
	end
	return "Common"
end

local function valueStats(amount: number, price: number, baseline: number): (number, number)
	local value = price > 0 and amount / price or 0
	local improvement = baseline > 0 and ((value - baseline) / baseline) * 100 or 0
	return value, improvement
end

local function bestValueId(definitions: any, order: {string}, amountKey: string): string?
	local bestId = nil
	local bestValue = -math.huge
	for _, id in order do
		local item = definitions[id]
		local price = tonumber(item and item.Robux) or 0
		local amount = tonumber(item and item[amountKey]) or 0
		local ratio = price > 0 and amount / price or 0
		if ratio > bestValue then
			bestValue = ratio
			bestId = id
		end
	end
	return bestId
end

local function baseOffer(id: string, kind: string, source: any, meta: any): any
	return {
		Id = id,
		Kind = kind,
		Category = meta.Section,
		Section = meta.Section,
		Subcategory = meta.Subcategory,
		Name = tostring(source.Name or id),
		Description = tostring(source.Description or ""),
		Icon = source.Icon,
		ProductId = source.ProductId,
		GamePassId = source.GamePassId,
		Owned = false,
		Equipped = false,
		Repeatable = meta.Repeatable == true,
		Available = true,
		StoreEligible = meta.StoreEligible ~= false,
		LimitedUntil = meta.LimitedUntil,
		SecondsRemaining = meta.LimitedUntil and math.max(0, tonumber(meta.LimitedUntil) - os.time()) or nil,
		MerchandisingPriority = tonumber(meta.Priority) or 1000,
		CommercialPriority = tonumber(meta.CommercialPriority) or 0,
		FeaturedPriority = tonumber(meta.FeaturedPriority) or nil,
		VisualTier = tostring(meta.VisualTier or "Standard"),
		RecommendationTags = clone(meta.RecommendationTags or {}),
		Badges = meta.Badge and {meta.Badge} or {},
		CrossSellProducts = clone(meta.CrossSell or {}),
		HideWhenOwned = meta.HideWhenOwned == true,
		ProductCardLayoutType = kind,
		LocalizedPriceText = "PRICE LOADING",
		PriceLoaded = false,
	}
end

local function gamePassOffer(id: string, pass: any, progression: any): any
	local meta = Merch.GamePasses[id] or {}
	local offer = baseOffer(id, "GamePass", pass, meta)
	local ownership = ownershipFrom(progression)
	offer.Owned = listHas(ownership.GamePasses, id)
	offer.UnlockList = clone(pass.Unlocks or {})
	offer.Permanent = true
	offer.PurchaseAction = offer.Owned and {Label = "OWNED", Operation = "ComingSoon", Message = "This permanent pass is already active."} or {Label = "BUY PASS", Operation = "GamePass", GamePassId = pass.GamePassId, OfferId = id, Description = pass.Description}
	if offer.Owned then offer.Badges = {"OWNED"} end
	return offer
end

local function currencyOffer(id: string, bundle: any, family: string, baseline: number, bestId: string?): any
	local meta = family == "Coins" and Merch.CoinBundles[id] or Merch.VoltraPointBundles[id] or {}
	local offer = baseOffer(id, family == "Coins" and "CoinBundle" or "VoltraPointsBundle", bundle, meta)
	local amountKey = family == "Coins" and "Coins" or "VoltraPoints"
	local amount = tonumber(bundle[amountKey]) or 0
	local price = tonumber(bundle.Robux) or 0
	local ratio, improvement = valueStats(amount, price, baseline)
	offer.CurrencyFamily = family
	offer.CurrencyAmount = amount
	offer.ConfiguredRobux = price
	offer.ValuePerRobux = ratio
	offer.ValueImprovement = improvement
	offer.SuggestedUse = meta.SuggestedUse
	offer.Repeatable = true
	offer.Badges = {}
	if id == bestId then
		table.insert(offer.Badges, family == "Coins" and "BEST VALUE" or "BEST VALUE")
	elseif meta.Badge then
		table.insert(offer.Badges, meta.Badge)
	end
	if family == "Coins" and id == "coin_elite" then table.insert(offer.Badges, "MOST COINS") end
	if family == "Voltra Points" and id == "vp_elite" then table.insert(offer.Badges, "MOST VP") end
	while #offer.Badges > 2 do table.remove(offer.Badges) end
	offer.PurchaseAction = {Label = family == "Coins" and "BUY COINS" or "BUY VP", Operation = "DeveloperProduct", ProductId = bundle.ProductId, OfferId = id, Description = bundle.Description}
	return offer
end

local function productOffer(id: string, product: any, progression: any, ui: any): any
	local meta = Merch.Products[id] or {}
	local offer = baseOffer(id, product.Kind or "Product", product, meta)
	local ownership = ownershipFrom(progression)
	local equipped = equippedFrom(ui)
	offer.ProductKind = product.Kind
	offer.GrantItemId = product.GrantItemId
	offer.DurationSeconds = product.DurationSeconds
	offer.Multiplier = product.Multiplier
	offer.IncludedRewards = {}
	if product.Coins then table.insert(offer.IncludedRewards, formatNumber(product.Coins) .. " Coins") end
	if product.VoltraPoints then table.insert(offer.IncludedRewards, formatNumber(product.VoltraPoints) .. " Voltra Points") end
	for _, packId in product.Packs or {} do
		local pack = Catalog.Packs[packId]
		table.insert(offer.IncludedRewards, pack and pack.Name or packId)
	end
	for _, itemId in product.Cosmetics or {} do
		local cosmetic = findById(Catalog.Cosmetics, itemId)
		table.insert(offer.IncludedRewards, cosmetic and cosmetic.Name or itemId)
	end
	if product.Kind == "Kit" then
		offer.Owned = listHas(ownership.Kits, tostring(product.GrantItemId or ""))
		offer.Equipped = equipped.ActiveKit == product.GrantItemId
		offer.PurchaseAction = offer.Owned and {Label = offer.Equipped and "EQUIPPED" or "EQUIP", Operation = "Select", Key = "ActiveKit", Item = product.GrantItemId, OfferId = id} or {Label = "BUY KIT", Operation = "DeveloperProduct", ProductId = product.ProductId, ProductKind = "Kit", GrantItemId = product.GrantItemId, OfferId = id, Description = product.Description}
	elseif product.Kind == "Cosmetic" then
		local item = findById(Catalog.Cosmetics, tostring(product.GrantItemId or ""))
		local slot = item and EquipSlots[item.Type] or nil
		offer.Owned = listHas(ownership.Cosmetics, tostring(product.GrantItemId or ""))
		offer.Equipped = slot and equipped[slot] == product.GrantItemId or false
		offer.CosmeticType = item and item.Type or product.CosmeticType
		offer.PurchaseAction = offer.Owned and {Label = offer.Equipped and "EQUIPPED" or "EQUIP", Operation = "Select", Key = slot, Item = product.GrantItemId, OfferId = id} or {Label = "BUY", Operation = "DeveloperProduct", ProductId = product.ProductId, ProductKind = "Cosmetic", GrantItemId = product.GrantItemId, OfferId = id, Description = product.Description}
	elseif product.Kind == "CelebrationPack" then
		local ownedCount = 0
		for _, itemId in product.Pool or {} do
			if listHas(ownership.Cosmetics, tostring(itemId)) then ownedCount += 1 end
		end
		offer.CelebrationPool = clone(product.Pool or {})
		offer.CelebrationOwnedCount = ownedCount
		offer.CelebrationUnownedCount = math.max(0, #(product.Pool or {}) - ownedCount)
		offer.Available = offer.CelebrationUnownedCount > 0
		offer.Badges = offer.Available and offer.Badges or {"COMPLETE"}
		offer.PurchaseAction = offer.Available and {Label = "BUY PACK", Operation = "DeveloperProduct", ProductId = product.ProductId, ProductKind = "CelebrationPack", OfferId = id, Description = product.Description} or {Label = "COMPLETE", Operation = "ComingSoon", Message = "You own every celebration in this pool."}
	elseif product.Kind == "DailyDeal" then
		offer.DailyDealRewards = clone(MonetizationConfig.DailyDealRewards or {})
		offer.PurchaseAction = {Label = "BUY DEAL", Operation = "DeveloperProduct", ProductId = product.ProductId, ProductKind = product.Kind, OfferId = id, Description = product.Description}
	elseif product.Kind == "StarCard" then
		local star = progression and progression.StarCard or {}
		offer.StarCard = clone(star)
		offer.PlayerData = star and star.Player
		offer.Badges = {"DIRECT PLAYER"}
		offer.PurchaseAction = {Label = "VIEW PLAYER", Operation = "ShowStarCard", ProductId = product.ProductId, PlayerData = offer.PlayerData, OfferId = id, Description = product.Description}
	elseif product.Kind == "StarReroll" then
		offer.PurchaseAction = {Label = "REROLL", Operation = "DeveloperProduct", ProductId = product.ProductId, ProductKind = product.Kind, OfferId = id, Description = product.Description}
	elseif product.Kind == "CoinBoost" then
		local untilStamp = tonumber(progression and progression.ActiveBoosts and progression.ActiveBoosts.Coins2xUntil) or 0
		offer.ActiveBoostSeconds = math.max(0, untilStamp - os.time())
		offer.ResultingBoostSeconds = offer.ActiveBoostSeconds + math.max(0, tonumber(product.DurationSeconds) or 0)
		offer.PurchaseAction = {Label = "BUY BOOST", Operation = "DeveloperProduct", ProductId = product.ProductId, ProductKind = product.Kind, OfferId = id, Description = product.Description}
	else
		offer.PurchaseAction = {Label = "BUY", Operation = "DeveloperProduct", ProductId = product.ProductId, ProductKind = product.Kind, OfferId = id, Description = product.Description}
	end
	if offer.Owned then offer.Badges = {offer.Equipped and "EQUIPPED" or "OWNED"} end
	return offer
end

local function packOffer(id: string, pack: any, progression: any): any?
	local meta = Merch.Packs[id]
	if not meta or meta.StoreEligible ~= true then return nil end
	local offer = baseOffer(id, "Pack", pack, meta)
	local currency = currencyFrom(progression)
	local coins = tonumber(currency.Coins) or 0
	local price = tonumber(pack.PriceCoins) or 0
	offer.CoinPrice = price
	offer.PackCardCount = tonumber(pack.CardCount) or 0
	offer.PackGuarantee = pack.GuaranteedMinRarity
	offer.PackOdds = clone(pack.Odds or {})
	offer.GuaranteedCardType = pack.GuaranteedCardType
	offer.HighestPossibleRarity = highestRarity(pack.Odds)
	offer.Affordable = coins >= price
	offer.CoinShortfall = math.max(0, price - coins)
	offer.Icon = PackImages[id]
	offer.PurchaseAction = {Label = offer.Affordable and "BUY PACK" or "NEED COINS", Operation = "Purchase", Item = id, ServerId = id, ItemType = "Pack", OfferId = id, Confirm = true}
	return offer
end

local function sortOffers(a: any, b: any): boolean
	if (a.MerchandisingPriority or 1000) ~= (b.MerchandisingPriority or 1000) then
		return (a.MerchandisingPriority or 1000) < (b.MerchandisingPriority or 1000)
	end
	return tostring(a.Id) < tostring(b.Id)
end

function Service.Build(progression: any, ui: any): any
	local storeCatalog = catalogFrom(progression)
	local offers = {}
	for _, id in MonetizationConfig.GamePassOrder do
		local pass = (storeCatalog.GamePasses or MonetizationConfig.GamePasses)[id]
		if pass then table.insert(offers, gamePassOffer(id, pass, progression)) end
	end
	local coinOrder = {"coin_small", "coin_medium", "coin_large", "coin_elite"}
	local vpOrder = {"vp_mini", "vp_standard", "vp_pro", "vp_elite"}
	local coinBundles = storeCatalog.CoinBundles or MonetizationConfig.CoinBundles
	local vpBundles = storeCatalog.VoltraPointBundles or MonetizationConfig.VoltraPointBundles
	local coinSmall = coinBundles.coin_small
	local vpMini = vpBundles.vp_mini
	local coinBaseline = coinSmall and (coinSmall.Coins / coinSmall.Robux) or 0
	local vpBaseline = vpMini and (vpMini.VoltraPoints / vpMini.Robux) or 0
	local bestCoin = bestValueId(coinBundles, coinOrder, "Coins")
	local bestVp = bestValueId(vpBundles, vpOrder, "VoltraPoints")
	for _, id in coinOrder do
		if coinBundles[id] then table.insert(offers, currencyOffer(id, coinBundles[id], "Coins", coinBaseline, bestCoin)) end
	end
	for _, id in vpOrder do
		if vpBundles[id] then table.insert(offers, currencyOffer(id, vpBundles[id], "Voltra Points", vpBaseline, bestVp)) end
	end
	local products = storeCatalog.DeveloperProducts or MonetizationConfig.Products
	local productIds = {}
	for _, id in MonetizationConfig.ProductOrder do table.insert(productIds, id) end
	for _, id in MonetizationConfig.KitProductOrder do table.insert(productIds, id) end
	for _, id in MonetizationConfig.BootProductOrder do table.insert(productIds, id) end
	for _, id in MonetizationConfig.GoalEffectProductOrder do table.insert(productIds, id) end
	for _, id in MonetizationConfig.CelebrationProductOrder do table.insert(productIds, id) end
	for _, id in productIds do
		if products[id] then table.insert(offers, productOffer(id, products[id], progression, ui)) end
	end
	for id, pack in storeCatalog.Packs or Catalog.Packs do
		local offer = packOffer(id, pack, progression)
		if offer then table.insert(offers, offer) end
	end
	table.sort(offers, sortOffers)
	local byId = {}
	for _, offer in offers do byId[offer.Id] = offer end
	return {Offers = offers, ById = byId, Sections = Merch.Sections, Subcategories = Merch.Subcategories}
end

function Service.Featured(model: any): any?
	for _, id in Merch.FeaturedPriority do
		local offer = model.ById[id]
		if offer and offer.Available ~= false and not (offer.HideWhenOwned and offer.Owned) then return offer end
	end
	return model.Offers[1]
end

function Service.Recommendations(model: any, progression: any): {any}
	local currency = currencyFrom(progression)
	local ownership = ownershipFrom(progression)
	local result = {}
	local function add(id: string, reason: string)
		local offer = model.ById[id]
		if offer and offer.Available ~= false and not offer.Owned then
			local copyOffer = table.clone(offer)
			copyOffer.RecommendationReason = reason
			table.insert(result, copyOffer)
		end
	end
	if (tonumber(currency.Coins) or 0) < 10000 then add("coin_small", "RECOMMENDED FOR YOUR CURRENT BALANCE") end
	if not listHas(ownership.GamePasses, "vip_pass") then add("vip_pass", "NEW PLAYER PERMANENT UPGRADE") end
	if listHas(ownership.GamePasses, "vip_pass") and not listHas(ownership.GamePasses, "premium_club") then add("premium_club", "COMPLETES YOUR CLUB CUSTOMIZATION") end
	if not listHas(ownership.GamePasses, "world_cup_2x_speed") then add("world_cup_2x_speed", "PERMANENT GLOBAL NATIONS CUP CONVENIENCE") end
	local activeBoost = tonumber(progression and progression.ActiveBoosts and progression.ActiveBoosts.Coins2xUntil) or 0
	if activeBoost <= os.time() then add("coins_2x_30m", "NO ACTIVE COIN BOOST") end
	if model.ById.star_card then add("star_card", "DIRECT PLAYER - NO RANDOM PACK") end
	table.sort(result, function(a: any, b: any) return (a.CommercialPriority or 0) > (b.CommercialPriority or 0) end)
	while #result > 6 do table.remove(result) end
	return result
end

function Service.Filter(model: any, section: string, subcategory: string): {any}
	local result = {}
	for _, offer in model.Offers do
		local include = offer.Section == section
		if section == "Featured" then include = offer.FeaturedPriority ~= nil or offer.CommercialPriority >= 70 end
		if include and subcategory ~= "All" and subcategory ~= "All Passes" and subcategory ~= "Recommended" then
			include = offer.Subcategory == subcategory
		end
		if include and offer.StoreEligible ~= false and not (offer.HideWhenOwned and offer.Owned) then table.insert(result, offer) end
	end
	table.sort(result, function(a: any, b: any)
		if section == "Featured" then
			return (a.FeaturedPriority or a.CommercialPriority or 1000) < (b.FeaturedPriority or b.CommercialPriority or 1000)
		end
		return sortOffers(a, b)
	end)
	return result
end

function Service.ShortfallOptions(model: any, shortfall: number): (any?, any?)
	local smallest = nil
	local better = nil
	for _, id in {"coin_small", "coin_medium", "coin_large", "coin_elite"} do
		local offer = model.ById[id]
		if offer and offer.CurrencyAmount >= shortfall then
			if not smallest then
				smallest = offer
			elseif not better then
				better = offer
				break
			end
		end
	end
	return smallest, better
end

return Service

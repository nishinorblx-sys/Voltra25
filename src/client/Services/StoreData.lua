--!strict

local Factory = require(script.Parent.MockModeService)

return Factory.new({
	Id = "Store",
	Kicker = "VOLTRA MARKET",
	Title = "STORE",
	Subtitle = "Permanent upgrades, currency, transparent packs, boosts, and premium cosmetics.",
	Tabs = {
		{Id = "Featured", Label = "FEATURED", Description = "Curated Voltra marketplace offers.", Cards = {}},
		{Id = "Passes", Label = "PASSES", Description = "Permanent gamepass upgrades.", Cards = {}},
		{Id = "Currency", Label = "CURRENCY", Description = "Coins and Voltra Points.", Cards = {}},
		{Id = "Packs", Label = "PACKS", Description = "Coin-purchased player packs with visible rates.", Cards = {}},
		{Id = "Cosmetics", Label = "COSMETICS", Description = "Kits, boots, goal effects, celebrations, and club customization.", Cards = {}},
		{Id = "Boosts", Label = "BOOSTS", Description = "Coin boosts, Daily Deal, Star Card, and rerolls.", Cards = {}},
	},
})

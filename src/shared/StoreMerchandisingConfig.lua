--!strict

local Config = {}

Config.Sections = {
	{Id = "Featured", Label = "FEATURED"},
	{Id = "Passes", Label = "PASSES"},
	{Id = "Currency", Label = "CURRENCY"},
	{Id = "Packs", Label = "PACKS"},
	{Id = "Cosmetics", Label = "COSMETICS"},
	{Id = "Boosts", Label = "BOOSTS"},
}

Config.Subcategories = {
	Featured = {"All"},
	Passes = {"All Passes", "Gameplay Convenience", "Presentation", "Club Customization"},
	Currency = {"Coins", "Voltra Points"},
	Packs = {"Recommended", "Standard", "Special", "Prestige", "Legacy"},
	Cosmetics = {"Kits", "Boots", "Goal Effects", "Celebrations", "Club"},
	Boosts = {"Boosts", "Daily Deal", "Star Card"},
}

Config.LegacyTabs = {
	Coins = {Section = "Currency", Subcategory = "Coins"},
	VoltraPoints = {Section = "Currency", Subcategory = "Voltra Points"},
	Kits = {Section = "Cosmetics", Subcategory = "Kits"},
	Boots = {Section = "Cosmetics", Subcategory = "Boots"},
	GoalEffects = {Section = "Cosmetics", Subcategory = "Goal Effects"},
	Celebrations = {Section = "Cosmetics", Subcategory = "Celebrations"},
	Club = {Section = "Cosmetics", Subcategory = "Club"},
	Passes = {Section = "Passes", Subcategory = "All Passes"},
	Packs = {Section = "Packs", Subcategory = "Recommended"},
	Boosts = {Section = "Boosts", Subcategory = "Boosts"},
}

Config.FeaturedPriority = {"launch_bundle", "vip_pass", "coin_elite", "premium_club", "premium_stadium", "star_card"}

Config.GamePasses = {
	vip_pass = {Section = "Passes", Subcategory = "Presentation", Priority = 10, FeaturedPriority = 20, CommercialPriority = 100, VisualTier = "Hero", RecommendationTags = {"new_player", "permanent"}, Badge = "PERMANENT", HideWhenOwned = false, CrossSell = {"premium_club", "premium_stadium"}},
	walkout_celebration_locker = {Section = "Passes", Subcategory = "Presentation", Priority = 30, CommercialPriority = 70, VisualTier = "Premium", RecommendationTags = {"presentation"}, Badge = "PERMANENT"},
	custom_goal_music = {Section = "Passes", Subcategory = "Presentation", Priority = 40, CommercialPriority = 62, VisualTier = "Standard", RecommendationTags = {"presentation"}, Badge = "PERMANENT"},
	premium_stadium = {Section = "Passes", Subcategory = "Club Customization", Priority = 50, CommercialPriority = 68, VisualTier = "Premium", RecommendationTags = {"club_customization"}, Badge = "PERMANENT", CrossSell = {"premium_club"}},
	premium_club = {Section = "Passes", Subcategory = "Club Customization", Priority = 45, CommercialPriority = 74, VisualTier = "Premium", RecommendationTags = {"club_customization"}, Badge = "PERMANENT", CrossSell = {"premium_stadium"}},
	world_cup_2x_speed = {Section = "Passes", Subcategory = "Gameplay Convenience", Priority = 20, CommercialPriority = 76, VisualTier = "Premium", RecommendationTags = {"world_cup", "permanent"}, Badge = "PERMANENT"},
}

Config.CoinBundles = {
	coin_small = {Section = "Currency", Subcategory = "Coins", Priority = 10, CommercialPriority = 45, VisualTier = "Entry", Badge = "QUICK TOP-UP", SuggestedUse = "Small balance gaps and early packs"},
	coin_medium = {Section = "Currency", Subcategory = "Coins", Priority = 20, CommercialPriority = 62, VisualTier = "Standard", Badge = "SMART START", SuggestedUse = "Several standard packs"},
	coin_large = {Section = "Currency", Subcategory = "Coins", Priority = 30, CommercialPriority = 80, VisualTier = "Premium", Badge = "SQUAD BUILDER", SuggestedUse = "Rare and special pack runs"},
	coin_elite = {Section = "Currency", Subcategory = "Coins", Priority = 40, FeaturedPriority = 35, CommercialPriority = 95, VisualTier = "Prestige", Badge = "MOST COINS", SuggestedUse = "Prestige packs and long sessions"},
}

Config.VoltraPointBundles = {
	vp_mini = {Section = "Currency", Subcategory = "Voltra Points", Priority = 10, CommercialPriority = 45, VisualTier = "Entry", Badge = "QUICK VP", SuggestedUse = "Small premium actions"},
	vp_standard = {Section = "Currency", Subcategory = "Voltra Points", Priority = 20, CommercialPriority = 78, VisualTier = "Premium", Badge = "STANDARD PICK", SuggestedUse = "Best current VP value"},
	vp_pro = {Section = "Currency", Subcategory = "Voltra Points", Priority = 30, CommercialPriority = 58, VisualTier = "Standard", Badge = "PREMIUM BALANCE", SuggestedUse = "Larger premium balance"},
	vp_elite = {Section = "Currency", Subcategory = "Voltra Points", Priority = 40, CommercialPriority = 70, VisualTier = "Prestige", Badge = "MOST VP", SuggestedUse = "Maximum VP amount"},
}

Config.Products = {
	launch_bundle = {Section = "Featured", Subcategory = "All", Priority = 5, FeaturedPriority = 1, CommercialPriority = 100, VisualTier = "Hero", RecommendationTags = {"new_player", "starter"}, Badge = "STARTER VALUE", HideWhenOwned = false, Repeatable = true, CrossSell = {"vip_pass", "coin_large"}},
	coins_2x_30m = {Section = "Boosts", Subcategory = "Boosts", Priority = 20, CommercialPriority = 58, VisualTier = "Standard", RecommendationTags = {"boost"}, Badge = "2X COINS", Repeatable = true},
	coins_2x_1h = {Section = "Boosts", Subcategory = "Boosts", Priority = 10, CommercialPriority = 72, VisualTier = "Premium", RecommendationTags = {"boost"}, Badge = "LONGER BOOST", Repeatable = true},
	daily_bundle_deal = {Section = "Boosts", Subcategory = "Daily Deal", Priority = 30, FeaturedPriority = 50, CommercialPriority = 62, VisualTier = "Premium", RecommendationTags = {"deal"}, Badge = "ODDS SHOWN", Repeatable = true},
	star_card = {Section = "Boosts", Subcategory = "Star Card", Priority = 5, FeaturedPriority = 45, CommercialPriority = 86, VisualTier = "Hero", RecommendationTags = {"direct_player"}, Badge = "DIRECT PLAYER", Repeatable = true},
	star_reroll = {Section = "Boosts", Subcategory = "Star Card", Priority = 15, CommercialPriority = 48, VisualTier = "Standard", RecommendationTags = {"direct_player"}, Badge = "REROLL OFFER", Repeatable = true},
	founder_kit = {Section = "Cosmetics", Subcategory = "Kits", Priority = 10, CommercialPriority = 62, VisualTier = "Premium", RecommendationTags = {"kit"}, Badge = "KIT"},
	limited_kit = {Section = "Cosmetics", Subcategory = "Kits", Priority = 20, CommercialPriority = 58, VisualTier = "Premium", RecommendationTags = {"kit"}, Badge = "KIT"},
	animated_kit = {Section = "Cosmetics", Subcategory = "Kits", Priority = 30, CommercialPriority = 74, VisualTier = "Premium", RecommendationTags = {"kit"}, Badge = "ANIMATED"},
	premium_kit = {Section = "Cosmetics", Subcategory = "Kits", Priority = 40, CommercialPriority = 68, VisualTier = "Premium", RecommendationTags = {"kit"}, Badge = "KIT"},
	limited_boots = {Section = "Cosmetics", Subcategory = "Boots", Priority = 10, CommercialPriority = 48, VisualTier = "Standard", RecommendationTags = {"boots"}, Badge = "BOOTS"},
	animated_boots = {Section = "Cosmetics", Subcategory = "Boots", Priority = 20, CommercialPriority = 66, VisualTier = "Premium", RecommendationTags = {"boots"}, Badge = "ANIMATED"},
	premium_boots = {Section = "Cosmetics", Subcategory = "Boots", Priority = 30, CommercialPriority = 60, VisualTier = "Premium", RecommendationTags = {"boots"}, Badge = "BOOTS"},
	goal_stadium_shake = {Section = "Cosmetics", Subcategory = "Goal Effects", Priority = 10, CommercialPriority = 48, VisualTier = "Standard", RecommendationTags = {"goal_effect"}, Badge = "GOAL EFFECT"},
	goal_golden = {Section = "Cosmetics", Subcategory = "Goal Effects", Priority = 20, CommercialPriority = 70, VisualTier = "Prestige", RecommendationTags = {"goal_effect"}, Badge = "GOAL EFFECT"},
	goal_lightning = {Section = "Cosmetics", Subcategory = "Goal Effects", Priority = 30, CommercialPriority = 62, VisualTier = "Premium", RecommendationTags = {"goal_effect"}, Badge = "GOAL EFFECT"},
	goal_fire = {Section = "Cosmetics", Subcategory = "Goal Effects", Priority = 40, CommercialPriority = 54, VisualTier = "Standard", RecommendationTags = {"goal_effect"}, Badge = "GOAL EFFECT"},
	goal_smoke = {Section = "Cosmetics", Subcategory = "Goal Effects", Priority = 50, CommercialPriority = 44, VisualTier = "Standard", RecommendationTags = {"goal_effect"}, Badge = "GOAL EFFECT"},
	celebrations_basic = {Section = "Cosmetics", Subcategory = "Celebrations", Priority = 10, CommercialPriority = 45, VisualTier = "Standard", RecommendationTags = {"celebration"}, Badge = "POOL SHOWN", Repeatable = true},
	celebrations_pro = {Section = "Cosmetics", Subcategory = "Celebrations", Priority = 20, CommercialPriority = 55, VisualTier = "Standard", RecommendationTags = {"celebration"}, Badge = "POOL SHOWN", Repeatable = true},
	celebrations_elite = {Section = "Cosmetics", Subcategory = "Celebrations", Priority = 30, CommercialPriority = 68, VisualTier = "Premium", RecommendationTags = {"celebration"}, Badge = "POOL SHOWN", Repeatable = true},
	celebrations_limited = {Section = "Cosmetics", Subcategory = "Celebrations", Priority = 40, CommercialPriority = 64, VisualTier = "Premium", RecommendationTags = {"celebration"}, Badge = "POOL SHOWN", Repeatable = true},
}

Config.Packs = {
	common_pack = {Section = "Packs", Subcategory = "Standard", Priority = 10, StoreEligible = true, VisualTier = "Entry", Badge = "GUARANTEED COMMON+"},
	bronze_pack = {Section = "Packs", Subcategory = "Standard", Priority = 20, StoreEligible = true, VisualTier = "Entry", Badge = "BRONZE WEIGHTED"},
	silver_pack = {Section = "Packs", Subcategory = "Standard", Priority = 30, StoreEligible = true, VisualTier = "Standard", Badge = "GUARANTEED SILVER+"},
	gold_pack = {Section = "Packs", Subcategory = "Standard", Priority = 40, StoreEligible = true, VisualTier = "Standard", Badge = "GUARANTEED GOLD+"},
	rare_pack = {Section = "Packs", Subcategory = "Standard", Priority = 50, StoreEligible = true, VisualTier = "Premium", Badge = "GUARANTEED RARE+"},
	elite_pack = {Section = "Packs", Subcategory = "Standard", Priority = 60, StoreEligible = true, VisualTier = "Premium", Badge = "GUARANTEED RARE+"},
	legendary_pack = {Section = "Packs", Subcategory = "Prestige", Priority = 70, StoreEligible = true, VisualTier = "Prestige", Badge = "GUARANTEED ELITE+"},
	icon_pack = {Section = "Packs", Subcategory = "Prestige", Priority = 80, StoreEligible = true, VisualTier = "Prestige", Badge = "ICON CHANCE"},
	mythic_pack = {Section = "Packs", Subcategory = "Prestige", Priority = 90, StoreEligible = true, VisualTier = "Prestige", Badge = "MYTHIC CHANCE"},
	voltra_pack = {Section = "Packs", Subcategory = "Special", Priority = 35, StoreEligible = true, VisualTier = "Premium", Badge = "GUARANTEED RARE+"},
	totw_pack = {Section = "Packs", Subcategory = "Special", Priority = 40, StoreEligible = true, VisualTier = "Premium", Badge = "TOTW CHANCE"},
	rising_star_pack = {Section = "Packs", Subcategory = "Special", Priority = 45, StoreEligible = true, VisualTier = "Premium", Badge = "RISING STAR"},
	hero_pack = {Section = "Packs", Subcategory = "Special", Priority = 50, StoreEligible = true, VisualTier = "Prestige", Badge = "HERO CHANCE"},
	champion_pack = {Section = "Packs", Subcategory = "Special", Priority = 55, StoreEligible = true, VisualTier = "Prestige", Badge = "CHAMPION"},
	event_pack = {Section = "Packs", Subcategory = "Special", Priority = 60, StoreEligible = true, VisualTier = "Premium", Badge = "EVENT"},
	limited_pack = {Section = "Packs", Subcategory = "Special", Priority = 65, StoreEligible = true, VisualTier = "Prestige", Badge = "LIMITED POOL"},
	mythic_storm_pack = {Section = "Packs", Subcategory = "Prestige", Priority = 85, StoreEligible = true, VisualTier = "Prestige", Badge = "STORM CHANCE"},
	elite_electrum = {Section = "Packs", Subcategory = "Legacy", Priority = 10, StoreEligible = true, VisualTier = "Premium", Badge = "LEGACY"},
	starter_pack = {Section = "Packs", Subcategory = "Legacy", Priority = 200, StoreEligible = false, HiddenReason = "Starter-only onboarding pack"},
	starter_launch = {Section = "Packs", Subcategory = "Legacy", Priority = 210, StoreEligible = false, HiddenReason = "Starter-only launch reward"},
	voltage_standard = {Section = "Packs", Subcategory = "Legacy", Priority = 220, StoreEligible = false, HiddenReason = "Legacy reward pack"},
}

function Config.ResolveLegacy(tabId: string?): (string, string)
	local mapped = tabId and Config.LegacyTabs[tabId]
	if mapped then return mapped.Section, mapped.Subcategory end
	for _, section in Config.Sections do
		if section.Id == tabId then
			local subcategories = Config.Subcategories[section.Id]
			return section.Id, subcategories and subcategories[1] or "All"
		end
	end
	return "Featured", "All"
end

return table.freeze(Config)

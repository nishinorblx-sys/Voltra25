--!strict

local Config = {}

Config.Tiers = table.freeze({
	{Name = "Bronze", MinRP = 0, MaxRP = 499},
	{Name = "Silver", MinRP = 500, MaxRP = 999},
	{Name = "Gold", MinRP = 1000, MaxRP = 1499},
	{Name = "Platinum", MinRP = 1500, MaxRP = 1999},
	{Name = "Diamond", MinRP = 2000, MaxRP = 2499},
	{Name = "Elite", MinRP = 2500, MaxRP = 2999},
	{Name = "Champion", MinRP = 3000, MaxRP = math.huge},
})

Config.Icons = table.freeze({
	Bronze = table.freeze({"rbxassetid://107469870201651", "rbxassetid://81599408410739", "rbxassetid://104546474595678"}),
	Silver = table.freeze({"rbxassetid://103842731540071", "rbxassetid://108954705268683", "rbxassetid://139725590410504"}),
	Gold = table.freeze({"rbxassetid://124958283234946", "rbxassetid://104574648109230", "rbxassetid://125179063427010"}),
	Platinum = table.freeze({"rbxassetid://111818686974501", "rbxassetid://123140413874969", "rbxassetid://132773912553652"}),
	Diamond = table.freeze({"rbxassetid://131950818625697", "rbxassetid://118942235307957", "rbxassetid://114903990947212"}),
	Elite = table.freeze({"rbxassetid://107601093074429", "rbxassetid://82391592807285", "rbxassetid://130218017962436"}),
	Champion = table.freeze({"rbxassetid://91109253583148", "rbxassetid://93673354307472", "rbxassetid://100952780332286"}),
})

Config.PromotionRewards = table.freeze({
	Bronze = "Coins + Common Pack",
	Silver = "Coins + Silver Pack",
	Gold = "Gold Pack + Voltra Points",
	Platinum = "Rare Pack + Ranked Kit",
	Diamond = "Elite Pack + Animated Badge",
	Elite = "Legendary Pack + Goal Effect",
	Champion = "Icon Pack + Exclusive Player Card",
})

Config.SeasonRewards = Config.PromotionRewards

function Config.Resolve(rp: number): any
	local value = math.max(0, math.floor(tonumber(rp) or 0))
	for index, tier in Config.Tiers do
		local min = tonumber(tier.MinRP) or 0
		local max = tonumber(tier.MaxRP) or min
		if value >= min and value <= max then
			local span = math.max(1, max - min + 1)
			local divisionIndex = math.clamp(math.floor(((value - min) / span) * 3) + 1, 1, 3)
			local roman = divisionIndex == 1 and "III" or divisionIndex == 2 and "II" or "I"
			local iconSet = Config.Icons[tier.Name] or Config.Icons.Bronze
			return {
				Tier = tier.Name,
				TierIndex = index,
				Division = roman,
				DivisionIndex = divisionIndex,
				Rank = string.upper(tier.Name .. " " .. roman),
				MinRP = min,
				MaxRP = max,
				Progress = max == math.huge and 1 or math.clamp((value - min) / math.max(1, max - min), 0, 1),
				Icon = iconSet[divisionIndex],
			}
		end
	end
	return Config.Resolve(3000)
end

function Config.CalculateDelta(result: string, playerRP: number, opponentRP: number?, streak: number?, placement: boolean?, abandoned: boolean?): number
	local own = math.max(0, math.floor(tonumber(playerRP) or 0))
	local opp = math.max(0, math.floor(tonumber(opponentRP) or own))
	local diff = opp - own
	local favoredModifier = math.clamp(diff / 25, -10, 10)
	local streakBonus = result == "Win" and math.clamp(math.floor((tonumber(streak) or 0) / 2), 0, 6) or 0
	local placementBonus = placement == true and 6 or 0
	if abandoned == true and result == "Win" then
		return 25
	end
	if result == "Win" then
		return math.clamp(math.floor(25 + favoredModifier + streakBonus + placementBonus + .5), 15, 40)
	elseif result == "Draw" then
		return math.clamp(math.floor(2 + favoredModifier * .35 + .5), -4, 6)
	elseif result == "Loss" then
		return -math.clamp(math.floor(20 - favoredModifier + .5), 12, 35)
	end
	return 0
end

return table.freeze(Config)

--!strict
local PackRouletteAlignmentService = require(script.Parent.Parent.Services:WaitForChild("PackRouletteAlignmentService"))
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local Theme = require(game:GetService("ReplicatedStorage").VTR.Shared.Theme)
local Catalog = require(game:GetService("ReplicatedStorage").VTR.Shared.Catalog)
local RewardEconomyConfig = require(game:GetService("ReplicatedStorage").VTR.Shared.RewardEconomyConfig)

local Presentation = {}

local PACK_COLORS = {
	Common = Color3.fromHex("B7FF1A"),
	Bronze = Color3.fromHex("C7834A"),
	Silver = Color3.fromHex("D9D9D9"),
	Gold = Color3.fromHex("FFCB45"),
	Rare = Color3.fromHex("1FA2FF"),
	Elite = Color3.fromHex("8E00D6"),
	Legendary = Color3.fromHex("FF477E"),
	Icon = Color3.fromHex("F5F7F2"),
	Mythic = Color3.fromHex("24C6B8"),
}

local PACK_WEIGHTS = RewardEconomyConfig.RankedWinPackWeights

local PACK_IMAGES = {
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
	voltra_pack = "rbxassetid://130458447129744",
	elite_electrum = "rbxassetid://126420935450850",
	mythic_storm_pack = "rbxassetid://139748842307385",
	limited_pack = "rbxassetid://105758570389082",
	event_pack = "rbxassetid://74401125599429",
}

local function packRarity(definition: any): string
	local odds = definition and definition.Odds or {}
	if (tonumber(odds.Mythic) or 0) > 0 then return "Mythic" end
	if (tonumber(odds.Icon) or 0) > 0 then return "Icon" end
	if (tonumber(odds.Legendary) or 0) > 0 then return "Legendary" end
	if (tonumber(odds.Elite) or 0) > 0 then return "Elite" end
	if (tonumber(odds.Rare) or 0) > 0 then return "Rare" end
	if (tonumber(odds.Gold) or 0) > 0 then return "Gold" end
	if (tonumber(odds.Silver) or 0) > 0 then return "Silver" end
	return "Common"
end

local function decoratePack(pack: any): any
	local rarity = tostring(pack.Rarity or "Common")
	pack.Color = pack.Color or PACK_COLORS[rarity] or Theme.Colors.Electric
	pack.Accent = pack.Accent or (rarity == "Icon" and Color3.fromHex("050505") or Color3.fromHex("050505"))
	pack.Image = pack.Image or PACK_IMAGES[tostring(pack.PackId or "")]
	return pack
end

local function catalogPack(id: string): any?
	local definition = Catalog.Packs[id]
	if not definition then return nil end
	return decoratePack({
		PackId = id,
		Name = definition.Name,
		Rarity = packRarity(definition),
		Weight = PACK_WEIGHTS[id] or math.max(1, math.floor(100000 / math.max(tonumber(definition.PriceCoins) or 10000, 1))),
	})
end

local function storePacks(payload: any?): {any}
	local result = {}
	local seen = {}
	local choices = payload and payload.Reward and payload.Reward.PackChoices or payload and payload.RankedWinPack and payload.RankedWinPack.PackChoices or nil
	if type(choices) == "table" then
		for _, choice in choices do
			local id = tostring(choice.PackId or choice.Id or "")
			local pack = id ~= "" and catalogPack(id) or nil
			if not pack and choice.Name then
				pack = decoratePack({PackId = id, Name = tostring(choice.Name), Rarity = tostring(choice.Rarity or "Common"), Weight = PACK_WEIGHTS[id] or 1})
			end
			if pack and not seen[pack.PackId ~= "" and pack.PackId or pack.Name] then
				seen[pack.PackId ~= "" and pack.PackId or pack.Name] = true
				table.insert(result, pack)
			end
		end
	end
	for id, definition in Catalog.Packs do
		if definition.PriceCoins and definition.PriceCoins > 0 and not string.find(id, "starter", 1, true) and id ~= "voltage_standard" and id ~= "elite_electrum" and not seen[id] then
			seen[id] = true
			table.insert(result, catalogPack(id))
		end
	end
	table.sort(result, function(a, b) return tostring(a.PackId or a.Name) < tostring(b.PackId or b.Name) end)
	return result
end

local function weightedPack(packs: {any}): any
	local total = 0
	for _, pack in packs do
		total += pack.Weight or 1
	end
	local roll = math.random() * total
	local cursor = 0
	for _, pack in packs do
		cursor += pack.Weight or 1
		if roll <= cursor then return pack end
	end
	return packs[1]
end

local function label(parent: Instance, value: string, pos: UDim2, size: UDim2, textSize: number, color: Color3, z: number): TextLabel
	local item = Instance.new("TextLabel")
	item.BackgroundTransparency = 1
	item.Position = pos
	item.Size = size
	item.Text = value
	item.TextColor3 = color
	item.TextSize = textSize
	item.Font = Theme.Fonts.Display
	item.TextXAlignment = Enum.TextXAlignment.Center
	item.TextYAlignment = Enum.TextYAlignment.Center
	item.ZIndex = z
	item.Parent = parent
	return item
end

local function corner(parent: Instance, radius: number)
	local value = Instance.new("UICorner")
	value.CornerRadius = UDim.new(0, radius)
	value.Parent = parent
end

local function stroke(parent: Instance, color: Color3, thickness: number, transparency: number)
	local value = Instance.new("UIStroke")
	value.Color = color
	value.Thickness = thickness
	value.Transparency = transparency
	value.Parent = parent
end

local function rewardPack(payload: any): any
	local reward = payload and payload.Reward or {}
	local ranked = payload and payload.RankedWinPack or {}
	local packs = storePacks(payload)
	local wantedId = tostring(reward.PackId or ranked.PackId or "")
	if wantedId ~= "" then
		for _, pack in packs do
			if tostring(pack.PackId or "") == wantedId then return pack end
		end
		local fromCatalog = catalogPack(wantedId)
		if fromCatalog then return fromCatalog end
	end
	local wanted = reward.PackName or reward.Pack or reward.packName or ranked.PackName
	if wanted then
		for _, pack in packs do
			if string.upper(pack.Name) == string.upper(tostring(wanted)) then return pack end
		end
		return decoratePack({Name = tostring(wanted), Rarity = tostring(reward.Rarity or ranked.Rarity or "Common"), Weight = 1})
	end
	return weightedPack(packs)
end

local function rewardData(payload: any): any
	if not payload then return {} end
	local reward = payload.Reward
	local ranked = payload.RankedWinPack
	if type(reward) == "table" and (reward.RouletteReel or reward.RouletteStopIndex) then return reward end
	if type(ranked) == "table" and (ranked.RouletteReel or ranked.RouletteStopIndex) then return ranked end
	return type(reward) == "table" and reward or type(ranked) == "table" and ranked or {}
end

local function rouletteReel(payload: any, packs: {any}, total: number): {any}
	local reward = rewardData(payload)
	local supplied = reward and reward.RouletteReel
	local reel = {}
	if type(supplied) == "table" then
		for index = 1, total do
			local entry = supplied[index]
			local pack = entry and catalogPack(tostring(entry.PackId or entry.Id or "")) or nil
			if not pack and type(entry) == "table" and entry.Name then
				pack = decoratePack({
					PackId = tostring(entry.PackId or entry.Id or ""),
					Name = tostring(entry.Name),
					Rarity = tostring(entry.Rarity or "Common"),
					Weight = 1,
				})
			end
			reel[index] = pack or packs[math.random(1, #packs)]
		end
		return reel
	end
	for index = 1, total do
		reel[index] = weightedPack(packs)
	end
	return reel
end

local function makePackCard(parent: Instance, pack: any, size: UDim2, z: number): Frame
	local card = Instance.new("Frame")
	card.Size = size
	card.BackgroundColor3 = Color3.fromHex("080808")
	card.BorderSizePixel = 0
	card.ZIndex = z
	card.Parent = parent
	corner(card, 10)
	stroke(card, pack.Color, 2, .18)
	local art = Instance.new("ImageLabel")
	art.Name = "PackIcon"
	art.BackgroundTransparency = 1
	art.Position = UDim2.fromScale(.05, .04)
	art.Size = UDim2.fromScale(.9, .68)
	art.Image = tostring(pack.Image or "")
	art.ScaleType = Enum.ScaleType.Fit
	art.ZIndex = z + 2
	art.Parent = card
	if art.Image == "" then
		local glow = Instance.new("Frame")
		glow.Position = UDim2.fromScale(.08, .08)
		glow.Size = UDim2.fromScale(.84, .46)
		glow.BackgroundColor3 = pack.Color
		glow.BackgroundTransparency = .16
		glow.BorderSizePixel = 0
		glow.ZIndex = z + 1
		glow.Parent = card
		corner(glow, 12)
		local icon = label(glow, "V", UDim2.fromScale(0, .02), UDim2.fromScale(1, .76), 44, pack.Accent, z + 2)
		icon.TextTransparency = .06
	end
	local name = label(card, string.upper(pack.Name), UDim2.fromScale(.08, .62), UDim2.fromScale(.84, .13), 12, Theme.Colors.White, z + 3)
	name.TextWrapped = true
	local rarity = label(card, string.upper(pack.Rarity), UDim2.fromScale(.08, .79), UDim2.fromScale(.84, .08), 8, pack.Color, z + 3)
	local strip = Instance.new("Frame")
	strip.Position = UDim2.fromScale(0, .92)
	strip.Size = UDim2.fromScale(1, .08)
	strip.BackgroundColor3 = pack.Color
	strip.BorderSizePixel = 0
	strip.ZIndex = z + 1
	strip.Parent = card
	return card
end

local function centeredStripOffset(strip: GuiObject, rail: GuiObject, holder: GuiObject): number
	local railCenter = rail.AbsolutePosition.X + rail.AbsoluteSize.X * .5
	local holderCenter = holder.AbsolutePosition.X + holder.AbsoluteSize.X * .5
	return strip.Position.X.Offset + (railCenter - holderCenter)
end

function Presentation.Play(gui: ScreenGui, payload: any, onComplete: () -> ())
	if not gui or not gui.Parent then
		onComplete()
		return
	end
	local chosen = rewardPack(payload)
	local packs = storePacks(payload)
	local old = gui:FindFirstChild("VoltraPackRoulette")
	if old then old:Destroy() end
	local overlay = Instance.new("CanvasGroup")
	overlay.Name = "VoltraPackRoulette"
	overlay.Size = UDim2.fromScale(1, 1)
	overlay.BackgroundColor3 = Theme.Colors.Black
	overlay.BackgroundTransparency = .02
	overlay.BorderSizePixel = 0
	overlay.GroupTransparency = 1
	overlay.ZIndex = 520
	overlay.Active = true
	overlay.Parent = gui
	local blocker = Instance.new("TextButton")
	blocker.Name = "RouletteInputBlocker"
	blocker.BackgroundTransparency = 1
	blocker.Text = ""
	blocker.Size = UDim2.fromScale(1, 1)
	blocker.ZIndex = 521
	blocker.Active = true
	blocker.AutoButtonColor = false
	pcall(function() blocker.Modal = true end)
	blocker.Parent = overlay
	TweenService:Create(overlay, TweenInfo.new(.28), {GroupTransparency = 0}):Play()
	label(overlay, "YOU WON THE GAME", UDim2.fromScale(.12, .18), UDim2.fromScale(.76, .08), 42, Theme.Colors.Electric, 522)
	label(overlay, "RANKED VICTORY REWARD LOCKED", UDim2.fromScale(.18, .27), UDim2.fromScale(.64, .05), 13, Theme.Colors.White, 522)
	task.wait(1.35)
	if not overlay.Parent then return end
	label(overlay, "RANKED WIN REWARD", UDim2.fromScale(.18, .07), UDim2.fromScale(.64, .05), 13, Theme.Colors.Electric, 522)
	label(overlay, "VOLTRA PACK ROULETTE", UDim2.fromScale(.14, .12), UDim2.fromScale(.72, .08), 38, Theme.Colors.White, 522)
	local rail = Instance.new("Frame")
	rail.AnchorPoint = Vector2.new(.5, .5)
	rail.Position = UDim2.fromScale(.5, .43)
	rail.Size = UDim2.fromScale(.86, .26)
	rail.BackgroundColor3 = Color3.fromHex("080D07")
	rail.BackgroundTransparency = .04
	rail.BorderSizePixel = 0
	rail.ClipsDescendants = true
	rail.ZIndex = 522
	rail.Parent = overlay
	corner(rail, 14)
	stroke(rail, Theme.Colors.Electric, 2, .28)
	local topArrow = label(overlay, "▼", UDim2.fromScale(.475, .245), UDim2.fromScale(.05, .05), 34, Theme.Colors.White, 530)
	local bottomArrow = label(overlay, "▲", UDim2.fromScale(.475, .575), UDim2.fromScale(.05, .05), 34, Theme.Colors.White, 530)
	local strip = Instance.new("Frame")
	strip.BackgroundTransparency = 1
	strip.Position = UDim2.fromOffset(0, 0)
	strip.ZIndex = 523
	strip.Parent = rail
	local layout = Instance.new("UIListLayout")
	layout.FillDirection = Enum.FillDirection.Horizontal
	layout.Padding = UDim.new(0, 12)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = strip
	local cardWidth = 138
	local reward = rewardData(payload)
	local suppliedReel = type(reward.RouletteReel) == "table" and reward.RouletteReel or {}
	local suppliedCount = math.max(38, #suppliedReel)
	local suppliedStopIndex = math.clamp(math.floor(tonumber(reward.RouletteStopIndex) or 28), 1, suppliedCount)
	local reel = rouletteReel(payload, packs, suppliedCount)
	local leadingPadding = 12
	for _ = 1, leadingPadding do
		table.insert(reel, 1, weightedPack(packs))
	end
	local stopIndex = suppliedStopIndex + leadingPadding
	while #reel < 64 do
		table.insert(reel, weightedPack(packs))
	end
	local total = #reel
	strip.Size = UDim2.fromOffset(total * (cardWidth + 12), 160)
	local authoritativePackId = tostring(reward.PackId or reward.AwardedPackId or chosen.PackId or "")
	local authoritativePack = catalogPack(authoritativePackId) or chosen
	if reel[stopIndex] and authoritativePackId ~= "" and tostring(reel[stopIndex].PackId or "") ~= authoritativePackId then
		reel[stopIndex] = authoritativePack
	end
	local holders = {}
	local holderPacks = {}
	for i = 1, total do
		local pack = reel[i]
		local holder = Instance.new("Frame")
		holder.Name = "RoulettePack_" .. tostring(i)
		holder.BackgroundTransparency = 1
		holder.Size = UDim2.fromOffset(cardWidth, 154)
		holder.LayoutOrder = i
		holder.ZIndex = 523
		holder:SetAttribute("PackId", tostring(pack.PackId or ""))
		holder:SetAttribute("PackName", tostring(pack.Name or ""))
		holder.Parent = strip
		holders[i] = holder
		holderPacks[holder] = pack
		makePackCard(holder, pack, UDim2.fromScale(1, 1), 524)
	end
	local sparkLine = Instance.new("Frame")
	sparkLine.AnchorPoint = Vector2.new(.5, .5)
	sparkLine.Position = UDim2.fromScale(.5, .43)
	sparkLine.Size = UDim2.fromScale(.02, .28)
	sparkLine.BackgroundColor3 = Theme.Colors.Electric
	sparkLine.BackgroundTransparency = .3
	sparkLine.BorderSizePixel = 0
	sparkLine.ZIndex = 531
	sparkLine.Parent = overlay
	TweenService:Create(sparkLine, TweenInfo.new(.18, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), {BackgroundTransparency = .02, Size = UDim2.fromScale(.027, .30)}):Play()
	task.wait()
	local railWidth = rail.AbsoluteSize.X
	local winningHolder = holders[stopIndex]
	strip.Position = UDim2.fromOffset(railWidth * .5 - cardWidth * .5, 8)
	task.wait()
	RunService.RenderStepped:Wait()
	local targetX = centeredStripOffset(strip, rail, winningHolder)
	local spinTween = TweenService:Create(strip, TweenInfo.new(4.4, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), {Position = UDim2.fromOffset(targetX, 8)})
	spinTween:Play()
	spinTween.Completed:Wait()
	if not overlay.Parent then return end
	targetX = centeredStripOffset(strip, rail, winningHolder)
	strip.Position = UDim2.fromOffset(targetX, 8)
	RunService.RenderStepped:Wait()
	-- The visual reel follows the server award; screen geometry never chooses it.
	chosen=authoritativePack or holderPacks[winningHolder]or chosen
	topArrow.TextColor3 = Theme.Colors.Electric
	bottomArrow.TextColor3 = Theme.Colors.Electric
	do
		if not overlay.Parent then return end
		local reveal = Instance.new("CanvasGroup")
		reveal.AnchorPoint = Vector2.new(.5, .5)
		reveal.Position = UDim2.fromScale(.5, .48)
		reveal.Size = UDim2.fromOffset(310, 400)
		reveal.BackgroundTransparency = 1
		reveal.GroupTransparency = 1
		reveal.ZIndex = 540
		reveal.Parent = overlay
		makePackCard(reveal, chosen, UDim2.fromScale(1, 1), 541)
		local scale = Instance.new("UIScale")
		scale.Scale = .22
		scale.Parent = reveal
		TweenService:Create(reveal, TweenInfo.new(.16), {GroupTransparency = 0}):Play()
		TweenService:Create(scale, TweenInfo.new(.55, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {Scale = 1}):Play()
		for i = 1, 24 do
			local spark = Instance.new("Frame")
			spark.AnchorPoint = Vector2.new(.5, .5)
			spark.Position = UDim2.fromScale(.5, .48)
			spark.Size = UDim2.fromOffset(math.random(5, 13), math.random(20, 52))
			spark.BackgroundColor3 = i % 3 == 0 and Theme.Colors.White or chosen.Color
			spark.BackgroundTransparency = .04
			spark.BorderSizePixel = 0
			spark.Rotation = math.random(-30, 30)
			spark.ZIndex = 539
			spark.Parent = overlay
			corner(spark, 3)
			local angle = (i / 24) * math.pi * 2
			local radius = math.random(150, 360)
			TweenService:Create(spark, TweenInfo.new(.9, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), {Position = UDim2.new(.5, math.cos(angle) * radius, .48, math.sin(angle) * radius * .55), BackgroundTransparency = 1, Rotation = spark.Rotation + math.random(-180, 180)}):Play()
			task.delay(1, function() if spark.Parent then spark:Destroy() end end)
		end
		label(overlay, "PACK SECURED", UDim2.fromScale(.2, .80), UDim2.fromScale(.6, .05), 22, chosen.Color, 545)
	end
	task.delay(2.6, function()
		if not overlay.Parent then
			onComplete()
			return
		end
		TweenService:Create(overlay, TweenInfo.new(.35), {GroupTransparency = 1}):Play()
		task.delay(.38, function()
			if overlay.Parent then overlay:Destroy() end
			onComplete()
		end)
	end)
end

local function vtrFindRouletteGuiObjects(root)
	local scroller
	local container

	if typeof(root) ~= "Instance" then
		return nil, nil
	end

	for _, obj in ipairs(root:GetDescendants()) do
		if obj:IsA("ScrollingFrame") then
			local n = string.lower(obj.Name)
			if string.find(n, "roulette") or string.find(n, "spin") or string.find(n, "reward") or string.find(n, "pack") then
				scroller = obj
				break
			end
			scroller = scroller or obj
		end
	end

	if scroller then
		for _, obj in ipairs(scroller:GetDescendants()) do
			if obj:IsA("GuiObject") then
				local hasPack = obj:GetAttribute("PackId") or obj:GetAttribute("PackName")
				local n = string.lower(obj.Name)
				if hasPack or string.find(n, "pack") or string.find(n, "card") or string.find(n, "item") then
					container = obj.Parent
					break
				end
			end
		end
	end

	return scroller, container
end

local function vtrForceRouletteWinningCenter(root, winningPack, winningIndex)
	if not winningPack then
		return
	end

	task.defer(function()
		local scroller, container = vtrFindRouletteGuiObjects(root)
		if scroller and container then
			PackRouletteAlignmentService.ForceWinningCenter(scroller, container, winningPack, winningIndex)
			task.wait(0.05)
			PackRouletteAlignmentService.ForceWinningCenter(scroller, container, winningPack, winningIndex)
		end
	end)
end

return Presentation

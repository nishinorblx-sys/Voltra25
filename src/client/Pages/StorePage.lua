--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Theme = require(ReplicatedStorage.VTR.Shared.Theme)
local Catalog = require(ReplicatedStorage.VTR.Shared.Catalog)
local Merch = require(ReplicatedStorage.VTR.Shared.StoreMerchandisingConfig)
local Button = require(script.Parent.Parent.Components.Button)
local Panel = require(script.Parent.Parent.Components.Panel)
local Modal = require(script.Parent.Parent.Components.Modal)
local PageBase = require(script.Parent.PageBase)
local StoreOfferService = require(script.Parent.Parent.Services.StoreOfferService)
local MarketplaceMetadataService = require(script.Parent.Parent.Services.MarketplaceMetadataService)
local StoreAnalyticsService = require(script.Parent.Parent.Services.StoreAnalyticsService)
local StoreDiagnosticService = require(script.Parent.Parent.Services.StoreDiagnosticService)
local ResponsiveLayoutService = require(script.Parent.Parent.Services.ResponsiveLayoutService)
local StoreOfferCard = require(script.Parent.Parent.Components.StoreOfferCard)
local FeaturedOfferCard = require(script.Parent.Parent.Components.FeaturedOfferCard)
local CompactRecommendationCard = require(script.Parent.Parent.Components.CompactRecommendationCard)

local Page = {}
local C = Theme.Colors
local SectionIcons = {Boosts = "B", Cosmetics = "C", Currency = "$", Featured = "*", Packs = "P", Passes = "T"}
local SubIcons = {["All Passes"] = "A", ["Club Customization"] = "C", ["Gameplay Convenience"] = "G", Presentation = "P", Recommended = "R", Standard = "S", Special = "SP", Prestige = "PR", Legacy = "L", Coins = "$", ["Voltra Points"] = "V", Boosts = "B", ["Daily Deal"] = "D", ["Star Card"] = "*", Kits = "K", Boots = "BT", ["Goal Effects"] = "G", Celebrations = "CE", Club = "CL", All = "A"}
local WalletIcons = {COINS = "$", ["VOLTRA POINTS"] = "V", BOLTS = "Z"}

local function formatNumber(value: any): string
	local text = tostring(math.floor(tonumber(value) or 0))
	repeat
		local nextText, changed = text:gsub("^(-?%d+)(%d%d%d)", "%1,%2")
		text = nextText
	until changed == 0
	return text
end

local function formatDuration(seconds: any): string
	local total = math.max(0, math.floor(tonumber(seconds) or 0))
	local hours = math.floor(total / 3600)
	local minutes = math.floor((total % 3600) / 60)
	if hours > 0 then return tostring(hours) .. "h " .. tostring(minutes) .. "m" end
	return tostring(minutes) .. "m"
end

local function text(parent: Instance, value: string, pos: UDim2, size: UDim2, textSize: number, color: Color3, font: Enum.Font): TextLabel
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Position = pos
	label.Size = size
	label.Text = value
	label.TextColor3 = color
	label.TextSize = textSize
	label.Font = font
	label.TextWrapped = true
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.TextYAlignment = Enum.TextYAlignment.Top
	label.Parent = parent
	local constraint = Instance.new("UITextSizeConstraint")
	constraint.MinTextSize = math.max(7, textSize - 6)
	constraint.MaxTextSize = textSize
	constraint.Parent = label
	return label
end

local function clearGui(parent: Instance)
	for _, child in parent:GetChildren() do
		if child:IsA("GuiObject") then child:Destroy() end
	end
end

local function currencyFrom(context: any): any
	local progression = context.Data and context.Data.Progression
	return progression and progression.Currency or context.Data and context.Data.Currency or {}
end

local function cardComponentFor(offer: any): any
	if offer.Section == "Featured" or offer.VisualTier == "Hero" then return FeaturedOfferCard end
	if offer.RecommendationReason then return CompactRecommendationCard end
	return StoreOfferCard
end

local function priceRequestKind(offer: any): string?
	if offer.GamePassId then return "GamePass" end
	if offer.ProductId then return "Product" end
	return nil
end

local function describeOffer(offer: any): string
	local lines = {}
	if offer.Kind == "GamePass" then
		table.insert(lines, "Permanent unlock.")
		for _, unlock in offer.UnlockList or {} do table.insert(lines, tostring(unlock):gsub("_", " ")) end
	elseif offer.Kind == "Pack" then
		table.insert(lines, tostring(offer.PackCardCount or 0) .. " cards")
		table.insert(lines, "Cost: " .. formatNumber(offer.CoinPrice) .. " Coins")
		if offer.PackGuarantee then table.insert(lines, "Guaranteed minimum: " .. tostring(offer.PackGuarantee)) end
		if offer.GuaranteedCardType then table.insert(lines, "Special card type: " .. tostring(offer.GuaranteedCardType)) end
		table.insert(lines, "Highest possible rarity: " .. tostring(offer.HighestPossibleRarity))
		local odds = offer.PackOdds or {}
		for _, rarity in {"Mythic", "Icon", "Legendary", "Elite", "Rare", "Gold", "Silver", "Bronze", "Common"} do
			if odds[rarity] ~= nil then table.insert(lines, rarity .. ": " .. tostring(odds[rarity]) .. "%") end
		end
	elseif offer.ProductKind == "CelebrationPack" then
		table.insert(lines, tostring(offer.CelebrationOwnedCount or 0) .. " owned")
		table.insert(lines, tostring(offer.CelebrationUnownedCount or 0) .. " still unowned")
		for _, id in offer.CelebrationPool or {} do table.insert(lines, tostring(id):gsub("_", " ")) end
	elseif offer.ProductKind == "DailyDeal" then
		for _, reward in offer.DailyDealRewards or {} do
			table.insert(lines, tostring(reward.Label or reward.Id) .. ": " .. tostring(reward.Weight) .. "%")
		end
	elseif offer.ProductKind == "CoinBoost" then
		table.insert(lines, "Current active boost: " .. formatDuration(offer.ActiveBoostSeconds))
		table.insert(lines, "After purchase: " .. formatDuration(offer.ResultingBoostSeconds))
		table.insert(lines, "Purchases extend the current boost end time.")
	elseif offer.IncludedRewards and #offer.IncludedRewards > 0 then
		for _, reward in offer.IncludedRewards do table.insert(lines, tostring(reward)) end
	elseif offer.PlayerData then
		local player = offer.PlayerData
		table.insert(lines, tostring(player.Name or player.displayName or "Featured player"))
		table.insert(lines, tostring(player.Rating or player.overall or "--") .. " OVR")
		table.insert(lines, tostring(player.Position or player.bestPosition or "STAR"))
	end
	return table.concat(lines, "\n")
end

local function productCardShim(offer: any): any
	return {
		Id = offer.Id,
		Title = offer.Name,
		Subtitle = offer.Kind,
		Meta = offer.LocalizedPriceText or "",
		Detail = describeOffer(offer),
		PlayerData = offer.PlayerData,
		Action = offer.PurchaseAction,
	}
end

local function applyMetadata(offer: any, card: Frame?)
	local kind = priceRequestKind(offer)
	local id = kind == "GamePass" and offer.GamePassId or offer.ProductId
	if not kind or not id then return end
	MarketplaceMetadataService.ApplyToOffer(offer, MarketplaceMetadataService.Get(kind, id))
	StoreOfferCard.updatePrice(card, offer)
	MarketplaceMetadataService.Request(kind, id, function(metadata)
		MarketplaceMetadataService.ApplyToOffer(offer, metadata)
		StoreOfferCard.updatePrice(card, offer)
	end)
end

local function setSelected(buttons: {[string]: TextButton}, selected: string)
	for id, button in buttons do
		local active = id == selected
		Button.setPrimary(button, active)
		Button.setSelected(button, active)
		button.BackgroundColor3 = active and C.Electric or Color3.fromHex("0B100B")
		button.BackgroundTransparency = active and 0 or 0.02
		button.TextColor3 = active and C.Black or C.White
		button.TextTransparency = 0
		local stroke = button:FindFirstChild("ButtonStroke")
		if stroke and stroke:IsA("UIStroke") then
			stroke.Color = active and C.Electric or Color3.fromHex("2B3628")
			stroke.Thickness = active and 2 or 1
			stroke.Transparency = active and 0.04 or 0.2
		end
		local icon = button:FindFirstChild("StoreTabIcon")
		if icon and icon:IsA("Frame") then
			icon.BackgroundColor3 = active and C.Black or Color3.fromHex("151C13")
			icon.BackgroundTransparency = active and 0.02 or 0.04
			local iconText = icon:FindFirstChild("StoreTabIconText")
			if iconText and iconText:IsA("TextLabel") then
				iconText.TextColor3 = active and C.Electric or C.White
				iconText.TextTransparency = active and 0 or 0.12
			end
		end
		local line = button:FindFirstChild("StoreActiveRail")
		if line and line:IsA("Frame") then line.Visible = active end
	end
end

local function decorateStoreButton(button: TextButton, iconText: string, compact: boolean?)
	button.TextXAlignment = Enum.TextXAlignment.Center
	button.TextSize = compact and 10 or 12
	button.TextColor3 = C.White
	button.TextTransparency = 0
	button.BackgroundColor3 = Color3.fromHex("0B100B")
	button.BackgroundTransparency = 0.02
	local corner = button:FindFirstChildOfClass("UICorner")
	if corner then corner.CornerRadius = UDim.new(0, 6) end
	local stroke = button:FindFirstChild("ButtonStroke")
	if stroke and stroke:IsA("UIStroke") then
		stroke.Color = Color3.fromHex("2B3628")
		stroke.Transparency = 0.2
	end
	local icon = Instance.new("Frame")
	icon.Name = "StoreTabIcon"
	icon.BackgroundColor3 = Color3.fromHex("151C13")
	icon.BackgroundTransparency = 0.04
	icon.BorderSizePixel = 0
	icon.Position = UDim2.fromOffset(compact and 10 or 14, compact and 8 or 9)
	icon.Size = UDim2.fromOffset(compact and 24 or 28, compact and 22 or 24)
	icon.ZIndex = button.ZIndex + 1
	icon.Parent = button
	local iconCorner = Instance.new("UICorner")
	iconCorner.CornerRadius = UDim.new(0, 4)
	iconCorner.Parent = icon
	local iconStroke = Instance.new("UIStroke")
	iconStroke.Color = C.Electric
	iconStroke.Transparency = 0.48
	iconStroke.Parent = icon
	local glyph = Instance.new("TextLabel")
	glyph.Name = "StoreTabIconText"
	glyph.BackgroundTransparency = 1
	glyph.Size = UDim2.fromScale(1, 1)
	glyph.Text = iconText
	glyph.TextColor3 = C.White
	glyph.TextTransparency = 0.12
	glyph.TextSize = compact and 9 or 13
	glyph.Font = Theme.Fonts.Display
	glyph.TextXAlignment = Enum.TextXAlignment.Center
	glyph.TextYAlignment = Enum.TextYAlignment.Center
	glyph.ZIndex = icon.ZIndex + 1
	glyph.Parent = icon
	local rail = Instance.new("Frame")
	rail.Name = "StoreActiveRail"
	rail.BackgroundColor3 = C.Electric
	rail.BorderSizePixel = 0
	rail.Position = UDim2.new(0, 12, 1, -3)
	rail.Size = UDim2.new(1, -24, 0, 3)
	rail.Visible = false
	rail.ZIndex = button.ZIndex + 2
	rail.Parent = button
end

local function buildWallet(parent: Instance, context: any, setSection: (string, string) -> ())
	local currency = currencyFrom(context)
	local wallet = Panel.new({Name = "StoreWallet", Size = UDim2.new(1, 0, 0, 74), Color = Color3.fromHex("050A05"), ClipsDescendants = true})
	wallet.Parent = parent
	local walletGrad = Instance.new("UIGradient")
	walletGrad.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromHex("071108")),
		ColorSequenceKeypoint.new(0.68, Color3.fromHex("050708")),
		ColorSequenceKeypoint.new(1, Color3.fromHex("0D1609")),
	})
	walletGrad.Rotation = 5
	walletGrad.Parent = wallet
	local layout = Instance.new("UIListLayout")
	layout.FillDirection = Enum.FillDirection.Horizontal
	layout.Padding = UDim.new(0, 10)
	layout.VerticalAlignment = Enum.VerticalAlignment.Center
	layout.Parent = wallet
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft = UDim.new(0, 12)
	pad.PaddingRight = UDim.new(0, 12)
	pad.Parent = wallet
	for _, item in {
		{Label = "COINS", Value = currency.Coins, Section = "Currency", Subcategory = "Coins"},
		{Label = "VOLTRA POINTS", Value = currency.VoltraPoints, Section = "Currency", Subcategory = "Voltra Points"},
		{Label = "BOLTS", Value = currency.Bolts, Section = "Currency", Subcategory = "Voltra Points"},
	} do
		local button = Button.new({Text = item.Label .. "  " .. formatNumber(item.Value), Variant = "Secondary", Size = UDim2.fromOffset(256, 50), OnActivated = function()
			setSection(item.Section, item.Subcategory)
		end})
		button:SetAttribute("VTRWalletLabel", item.Label)
		decorateStoreButton(button, WalletIcons[item.Label] or "$")
		button.Parent = wallet
	end
	return wallet
end

local function buildBackground(parent: Instance)
	local bg = Instance.new("Frame")
	bg.Name = "StoreBackground"
	bg.BackgroundColor3 = Color3.fromHex("030503")
	bg.BorderSizePixel = 0
	bg.Size = UDim2.fromScale(1, 1)
	bg.ZIndex = -10
	bg.Active = false
	bg.Parent = parent
	local grad = Instance.new("UIGradient")
	grad.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromHex("050705")),
		ColorSequenceKeypoint.new(0.55, Color3.fromHex("0B1808")),
		ColorSequenceKeypoint.new(1, Color3.fromHex("020302")),
	})
	grad.Rotation = 18
	grad.Parent = bg
	for index = 1, 18 do
		local line = Instance.new("Frame")
		line.Name = "EnergyLine"
		line.BackgroundColor3 = index % 4 == 0 and Color3.fromHex("5CFF9B") or C.Electric
		line.BackgroundTransparency = 0.88
		line.BorderSizePixel = 0
		line.Position = UDim2.fromScale((index * 0.071) % 1, -0.15 + (index % 5) * 0.08)
		line.Rotation = -28
		line.Size = UDim2.fromScale(0.002, 0.52)
		line.Parent = bg
	end
end

function Page.new(context: any): Frame
	local model = StoreOfferService.Build(context.Data and context.Data.Progression, context.Data and context.Data.UIState)
	local analytics = StoreAnalyticsService.new()
	local group, scroll = PageBase.new("Store", 1500)
	group:SetAttribute("VTRStoreRevamp", true)
	scroll.BackgroundColor3 = C.Black
	scroll.BackgroundTransparency = 0
	buildBackground(scroll)

	local state = {SelectedSection = "Featured", SelectedSubcategory = "All"}
	local saved = context.Data and context.Data.UIState and context.Data.UIState.SelectedTabs and context.Data.UIState.SelectedTabs.Store
	state.SelectedSection, state.SelectedSubcategory = Merch.ResolveLegacy(saved)
	local cardsById: {[string]: Frame} = {}
	local holdersByName: {[string]: Frame} = {}
	local impressed: {[string]: boolean} = {}
	local sectionButtons: {[string]: TextButton} = {}
	local subButtons: {[string]: TextButton} = {}
	local body = Instance.new("Frame")
	body.Name = "StoreBody"
	body.BackgroundColor3 = Color3.fromHex("030703")
	body.BackgroundTransparency = 0.12
	body.Size = UDim2.new(1, 0, 0, 900)
	body.Parent = scroll
	body:SetAttribute("VTRNoAutoReflow", true)
	local bodyCorner = Instance.new("UICorner")
	bodyCorner.CornerRadius = UDim.new(0, 10)
	bodyCorner.Parent = body
	local bodyStroke = Instance.new("UIStroke")
	bodyStroke.Color = C.Electric
	bodyStroke.Transparency = 0.72
	bodyStroke.Thickness = 1
	bodyStroke.Parent = body
	local bodyPadding = Instance.new("UIPadding")
	bodyPadding.PaddingTop = UDim.new(0, 18)
	bodyPadding.PaddingBottom = UDim.new(0, 24)
	bodyPadding.PaddingLeft = UDim.new(0, 18)
	bodyPadding.PaddingRight = UDim.new(0, 18)
	bodyPadding.Parent = body
	local bodyLayout = Instance.new("UIListLayout")
	bodyLayout.Padding = UDim.new(0, 18)
	bodyLayout.SortOrder = Enum.SortOrder.LayoutOrder
	bodyLayout.Parent = body

	local activeProfile = ResponsiveLayoutService.GetProfile(group)
	local render: () -> ()

	local function persistSection()
		if context.Data and context.Data.UIState and context.Data.UIState.SelectedTabs then
			context.Data.UIState.SelectedTabs.Store = state.SelectedSection
		end
		if context.StateService then context.StateService:SetTab("Store", state.SelectedSection) end
	end

	local function runOfferAction(offer: any)
		local action = table.clone(offer.PurchaseAction or {})
		if action.Operation == "ComingSoon" then
			context.Flow:Handle(productCardShim(offer), action, function() return action.Message or "Offer unavailable." end, render, function(section) state.SelectedSection = section;render() end)
			return
		end
		context.Flow:Handle(productCardShim(offer), action, function()
			local persisted = context.Persist("Store", action, {})
			if type(persisted) == "table" then return persisted end
			return persisted
		end, render, function(section)
			state.SelectedSection, state.SelectedSubcategory = Merch.ResolveLegacy(section)
			persistSection()
			render()
		end)
	end

	local function showShortfall(offer: any)
		local small, better = StoreOfferService.ShortfallOptions(model, offer.CoinShortfall or 0)
		analytics:Track("CurrencyShortfallShown", {OfferId = offer.Id, OfferKind = offer.Kind, Section = offer.Section, Subcategory = offer.Subcategory, ResponsiveProfile = activeProfile.Name})
		local lines = {
			"You need " .. formatNumber(offer.CoinShortfall) .. " more Coins.",
			"Current balance: " .. formatNumber(currencyFrom(context).Coins),
			"Required balance: " .. formatNumber(offer.CoinPrice),
		}
		if small then table.insert(lines, "Smart top-up: " .. small.Name) end
		if better then table.insert(lines, "Higher-value alternative: " .. better.Name) end
		Modal.open(context.Root or group, {
			Kicker = "SMART TOP-UP",
			Title = offer.Name,
			Meta = "COIN SHORTFALL",
			Description = table.concat(lines, "\n"),
			ConfirmLabel = small and ("VIEW " .. small.Name) or "VIEW COINS",
			OnConfirm = function()
				state.SelectedSection = "Currency"
				state.SelectedSubcategory = "Coins"
				persistSection()
				analytics:Track("SmartTopUpSelected", {OfferId = small and small.Id or "", SourceOfferId = offer.Id, ResponsiveProfile = activeProfile.Name})
				render()
			end,
		})
	end

	local function openDetail(offer: any)
		analytics:Track("OfferDetailOpened", {OfferId = offer.Id, OfferKind = offer.Kind, Section = offer.Section, Subcategory = offer.Subcategory, ResponsiveProfile = activeProfile.Name, PriceLoaded = offer.PriceLoaded == true, Owned = offer.Owned == true, Equipped = offer.Equipped == true})
		Modal.open(context.Root or group, {
			Kicker = string.upper(tostring(offer.Kind)),
			Title = offer.Name,
			Meta = tostring(offer.LocalizedPriceText or "PRICE LOADING"),
			Description = (offer.Description or "") .. "\n\n" .. describeOffer(offer),
			ConfirmLabel = offer.PurchaseAction and offer.PurchaseAction.Label or "CLOSE",
			OnConfirm = function()
				if offer.Kind == "Pack" and offer.Affordable == false then
					showShortfall(offer)
					return
				end
				runOfferAction(offer)
			end,
		})
	end

	local function activateOffer(offer: any, placement: string?)
		analytics:Track("OfferSelected", {OfferId = offer.Id, OfferKind = offer.Kind, Section = offer.Section, Subcategory = offer.Subcategory, Placement = placement or "Grid", ResponsiveProfile = activeProfile.Name, PriceLoaded = offer.PriceLoaded == true, Owned = offer.Owned == true, Equipped = offer.Equipped == true})
		if offer.Kind == "Pack" and offer.Affordable == false then
			showShortfall(offer)
		elseif offer.Kind == "CoinBundle" or offer.Kind == "VoltraPointsBundle" then
			runOfferAction(offer)
		elseif offer.Kind == "Pack" then
			openDetail(offer)
		else
			openDetail(offer)
		end
	end

	local header = Instance.new("Frame")
	header.Name = "StoreHeader"
	header.BackgroundTransparency = 1
	header.Size = UDim2.new(1, 0, 0, 198)
	header.LayoutOrder = 1
	header.Parent = body
	text(header, "VOLTRA MARKET", UDim2.fromOffset(0, 0), UDim2.new(1, 0, 0, 18), 11, C.Electric, Theme.Fonts.Strong)
	text(header, "STORE", UDim2.fromOffset(0, 24), UDim2.new(1, 0, 0, 44), 36, C.White, Theme.Fonts.Display)
	text(header, "Permanent upgrades, currency, transparent packs, boosts, and premium cosmetics.", UDim2.fromOffset(0, 72), UDim2.new(1, 0, 0, 38), 13, C.Silver, Theme.Fonts.Body)
	local wallet = buildWallet(header, context, function(section, subcategory)
		state.SelectedSection = section
		state.SelectedSubcategory = subcategory
		persistSection()
		render()
	end)
	wallet.Position = UDim2.fromOffset(0, 112)
	local function updateWallet()
		local currency = currencyFrom(context)
		for _, child in wallet:GetChildren() do
			if child:IsA("TextButton") then
				local itemLabel = tostring(child:GetAttribute("VTRWalletLabel") or "")
				if itemLabel == "COINS" then
					Button.setText(child, "COINS  " .. formatNumber(currency.Coins))
				elseif itemLabel == "VOLTRA POINTS" then
					Button.setText(child, "VOLTRA POINTS  " .. formatNumber(currency.VoltraPoints))
				elseif itemLabel == "BOLTS" then
					Button.setText(child, "BOLTS  " .. formatNumber(currency.Bolts))
				end
			end
		end
	end

	local sectionRail = Instance.new("ScrollingFrame")
	sectionRail.Name = "StoreSectionRail"
	sectionRail.BackgroundTransparency = 1
	sectionRail.BorderSizePixel = 0
	sectionRail.Size = UDim2.new(1, 0, 0, 52)
	sectionRail.AutomaticCanvasSize = Enum.AutomaticSize.X
	sectionRail.CanvasSize = UDim2.new()
	sectionRail.ScrollBarThickness = 0
	sectionRail.ScrollingDirection = Enum.ScrollingDirection.X
	sectionRail.LayoutOrder = 2
	sectionRail.Parent = body
	local sectionLayout = Instance.new("UIListLayout")
	sectionLayout.FillDirection = Enum.FillDirection.Horizontal
	sectionLayout.Padding = UDim.new(0, 10)
	sectionLayout.Parent = sectionRail
	for _, section in Merch.Sections do
		local button = Button.new({Text = section.Label, Variant = state.SelectedSection == section.Id and "Primary" or "Secondary", Size = UDim2.fromOffset(188, 48), OnActivated = function()
			state.SelectedSection = section.Id
			local subs = Merch.Subcategories[section.Id]
			state.SelectedSubcategory = subs and subs[1] or "All"
			persistSection()
			analytics:Track("StoreSectionViewed", {Section = section.Id, ResponsiveProfile = activeProfile.Name})
			render()
		end})
		decorateStoreButton(button, SectionIcons[section.Id] or string.sub(section.Label, 1, 1))
		button.Parent = sectionRail
		sectionButtons[section.Id] = button
	end

	local subRail = Instance.new("ScrollingFrame")
	subRail.Name = "StoreSubcategoryRail"
	subRail.BackgroundTransparency = 1
	subRail.BorderSizePixel = 0
	subRail.Size = UDim2.new(1, 0, 0, 48)
	subRail.AutomaticCanvasSize = Enum.AutomaticSize.X
	subRail.CanvasSize = UDim2.new()
	subRail.ScrollBarThickness = 0
	subRail.ScrollingDirection = Enum.ScrollingDirection.X
	subRail.LayoutOrder = 3
	subRail.Parent = body
	local subLayout = Instance.new("UIListLayout")
	subLayout.FillDirection = Enum.FillDirection.Horizontal
	subLayout.Padding = UDim.new(0, 8)
	subLayout.Parent = subRail

	local content = Instance.new("Frame")
	content.Name = "StoreContent"
	content.BackgroundTransparency = 1
	content.Size = UDim2.new(1, 0, 0, 900)
	content.AutomaticSize = Enum.AutomaticSize.Y
	content.LayoutOrder = 4
	content.Parent = body
	local contentLayout = Instance.new("UIListLayout")
	contentLayout.Padding = UDim.new(0, 18)
	contentLayout.SortOrder = Enum.SortOrder.LayoutOrder
	contentLayout.Parent = content

	local function createGrid(name: string, offers: {any}, minimumWidth: number, cardHeight: number, placement: string)
		local holder = holdersByName[name]
		local grid: Frame
		local layout: UIGridLayout
		if holder then
			holder.Visible = true
			holder.Size = UDim2.new(1, 0, 0, cardHeight)
			grid = holder:FindFirstChild(name .. "Items") :: Frame
			layout = grid:FindFirstChildWhichIsA("UIGridLayout") :: UIGridLayout
		else
			holder = Instance.new("Frame")
			holder.Name = name
			holder.BackgroundTransparency = 1
			holder.Size = UDim2.new(1, 0, 0, cardHeight)
			holder.AutomaticSize = Enum.AutomaticSize.Y
			holder.Parent = content
			local title = text(holder, string.upper(name:gsub("Grid", "")), UDim2.fromOffset(0, 0), UDim2.new(1, 0, 0, 30), 22, C.White, Theme.Fonts.Display)
			title.TextWrapped = true
			grid = Instance.new("Frame")
			grid.Name = name .. "Items"
			grid.BackgroundTransparency = 1
			grid.Position = UDim2.fromOffset(0, 42)
			grid.Size = UDim2.new(1, 0, 0, cardHeight)
			grid.AutomaticSize = Enum.AutomaticSize.Y
			grid.Parent = holder
			layout = Instance.new("UIGridLayout")
			layout.SortOrder = Enum.SortOrder.LayoutOrder
			layout.CellPadding = UDim2.fromOffset(14, 14)
			layout.CellSize = UDim2.fromOffset(280, cardHeight)
			layout.Parent = grid
			holdersByName[name] = holder
			ResponsiveLayoutService.BindToRootAttributes(grid, function(profile)
				local width = math.max(1, grid.AbsoluteSize.X)
				local columns = ResponsiveLayoutService.Columns(width, minimumWidth, profile.Name == "WideDesktop" and 4 or 3)
				layout.CellSize = UDim2.new(1 / columns, -14, 0, cardHeight)
			end)
		end
		local width = math.max(1, grid.AbsoluteSize.X)
		local columns = ResponsiveLayoutService.Columns(width, minimumWidth, activeProfile.Name == "WideDesktop" and 4 or 3)
		layout.CellSize = UDim2.new(1 / columns, -14, 0, cardHeight)
		for index, offer in offers do
			local cardKey = placement .. ":" .. tostring(offer.Id)
			local card = cardsById[cardKey]
			if not card then
				local component = cardComponentFor(offer)
				card = component.new({Offer = offer, OnActivated = function(selectedOffer: any) activateOffer(selectedOffer, placement) end})
				cardsById[cardKey] = card
				applyMetadata(offer, card)
			else
				StoreOfferCard.updatePrice(card, offer)
			end
			card.LayoutOrder = index
			card.Parent = grid
			card.Visible = true
			if not impressed[cardKey] then
				impressed[cardKey] = true
				analytics:Impression(offer, placement, activeProfile.Name)
			end
		end
		return holder
	end

	render = function()
		clearGui(subRail)
		table.clear(subButtons)
		for _, holder in holdersByName do holder.Visible = false end
		for _, card in cardsById do card.Visible = false end
		setSelected(sectionButtons, state.SelectedSection)
		local subcategories = Merch.Subcategories[state.SelectedSection] or {"All"}
		local hasSub = false
		for _, sub in subcategories do
			if sub == state.SelectedSubcategory then hasSub = true end
		end
		if not hasSub then state.SelectedSubcategory = subcategories[1] or "All" end
		for _, sub in subcategories do
			local button = Button.new({Text = sub, Variant = sub == state.SelectedSubcategory and "Primary" or "Secondary", Size = UDim2.fromOffset(math.max(154, #sub * 8 + 56), 40), OnActivated = function()
				state.SelectedSubcategory = sub
				analytics:Track("StoreSubcategoryViewed", {Section = state.SelectedSection, Subcategory = sub, ResponsiveProfile = activeProfile.Name})
				render()
			end})
			decorateStoreButton(button, SubIcons[sub] or string.sub(sub, 1, 1), true)
			button.Parent = subRail
			subButtons[sub] = button
		end
		setSelected(subButtons, state.SelectedSubcategory)
		if state.SelectedSection == "Featured" then
			local hero = StoreOfferService.Featured(model)
			if hero then createGrid("Featured Hero", {hero}, 440, activeProfile.IsNarrow and 280 or 320, "FeaturedHero") end
			createGrid("Recommended For You", StoreOfferService.Recommendations(model, context.Data and context.Data.Progression), 250, 232, "Recommended")
			createGrid("Permanent Upgrades", StoreOfferService.Filter(model, "Passes", "All Passes"), 260, 252, "FeaturedPasses")
			createGrid("Best Value Currency", StoreOfferService.Filter(model, "Currency", "Coins"), 250, 252, "FeaturedCurrency")
			createGrid("Packs For Your Club", StoreOfferService.Filter(model, "Packs", "Recommended"), 250, 270, "FeaturedPacks")
			createGrid("Customization Highlights", StoreOfferService.Filter(model, "Cosmetics", "Kits"), 250, 252, "FeaturedCosmetics")
		else
			local offers = StoreOfferService.Filter(model, state.SelectedSection, state.SelectedSubcategory)
			if #offers == 0 then
				local empty = Panel.new({Name = "EmptyStoreState", Size = UDim2.new(1, 0, 0, 160), Color = Color3.fromHex("071008")})
				empty.Parent = content
				text(empty, "NO OFFERS AVAILABLE", UDim2.fromOffset(20, 24), UDim2.new(1, -40, 0, 34), 24, C.White, Theme.Fonts.Display)
				text(empty, "This category is intentionally empty for your current state.", UDim2.fromOffset(20, 66), UDim2.new(1, -40, 0, 42), 12, C.Silver, Theme.Fonts.Body)
			else
				createGrid(state.SelectedSection .. " " .. state.SelectedSubcategory, offers, 250, state.SelectedSection == "Packs" and 282 or 252, "Grid")
			end
		end
	end

	ResponsiveLayoutService.BindToRootAttributes(group, function(profile)
		activeProfile = profile
		header.Size = UDim2.new(1, 0, 0, profile.IsNarrow and 226 or 198)
		wallet.Position = UDim2.fromOffset(0, profile.IsNarrow and 148 or 112)
		wallet.Size = UDim2.new(1, 0, 0, profile.IsNarrow and 62 or 74)
		for _, child in wallet:GetChildren() do
			if child:IsA("TextButton") then child.Size = UDim2.fromOffset(profile.IsNarrow and 190 or 256, profile.IsNarrow and 42 or 50) end
		end
	end)

	PageBase.on(group, "Shown", function()
		analytics:Track("StoreOpened", {Section = state.SelectedSection, Subcategory = state.SelectedSubcategory, ResponsiveProfile = activeProfile.Name})
	end)
	PageBase.on(group, "Updated", function(payload:any)
		if type(payload) == "table" and payload.ServiceName == "Progression" then
			model = StoreOfferService.Build(context.Data and context.Data.Progression, context.Data and context.Data.UIState)
			render()
		elseif type(payload) == "table" and (payload.ServiceName == "Currency" or payload.ServiceName == "UIState") then
			updateWallet()
		end
	end)
	PageBase.on(group, "Cleanup", function()
		table.clear(cardsById)
		table.clear(holdersByName)
	end)
	render()
	if RunService:IsStudio() then StoreDiagnosticService.Attach(group, #model.Offers) end
	return group
end

return Page

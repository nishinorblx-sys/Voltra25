--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Theme = require(ReplicatedStorage.VTR.Shared.Theme)
local Button = require(script.Parent.Button)
local Panel = require(script.Parent.Panel)
local StoreBadge = require(script.Parent.StoreBadge)
local StorePriceLabel = require(script.Parent.StorePriceLabel)

local Card = {}

local TierAccent = {
	Entry = Color3.fromHex("8DA180"),
	Standard = Theme.Colors.Electric,
	Premium = Color3.fromHex("5CFF9B"),
	Prestige = Color3.fromHex("FFD96A"),
	Hero = Theme.Colors.Electric,
}

local function addText(parent: Instance, name: string, value: string, pos: UDim2, size: UDim2, textSize: number, color: Color3, font: Enum.Font): TextLabel
	local label = Instance.new("TextLabel")
	label.Name = name
	label.BackgroundTransparency = 1
	label.Position = pos
	label.Size = size
	label.Text = value
	label.TextColor3 = color
	label.TextSize = textSize
	label.Font = font
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.TextYAlignment = Enum.TextYAlignment.Top
	label.TextWrapped = true
	label.Parent = parent
	local constraint = Instance.new("UITextSizeConstraint")
	constraint.MinTextSize = math.max(7, textSize - 5)
	constraint.MaxTextSize = textSize
	constraint.Parent = label
	return label
end

local function detailLine(offer: any): string
	if offer.Kind == "Pack" then
		local guarantee = offer.PackGuarantee and ("Guaranteed " .. tostring(offer.PackGuarantee) .. "+") or "Weighted rarity odds"
		return tostring(offer.PackCardCount or 0) .. " cards  /  " .. guarantee
	elseif offer.Kind == "CoinBundle" or offer.Kind == "VoltraPointsBundle" then
		local value = tonumber(offer.ValuePerRobux) or 0
		local improvement = tonumber(offer.ValueImprovement) or 0
		local valueText = value > 0 and string.format("%.1f per Robux", value) or "Live value pending"
		if improvement > 0.5 then valueText ..= "  /  +" .. tostring(math.floor(improvement + 0.5)) .. "% vs entry" end
		return valueText
	elseif offer.Kind == "GamePass" then
		return "Permanent unlock  /  " .. tostring(#(offer.UnlockList or {})) .. " included benefits"
	elseif offer.ProductKind == "CoinBoost" then
		local mins = math.floor((tonumber(offer.DurationSeconds) or 0) / 60)
		return tostring(offer.Multiplier or 2) .. "x coins  /  " .. tostring(mins) .. " minutes"
	elseif offer.ProductKind == "CelebrationPack" then
		return tostring(offer.CelebrationOwnedCount or 0) .. " owned  /  " .. tostring(offer.CelebrationUnownedCount or 0) .. " unowned"
	end
	return tostring(offer.Description or "")
end

function Card.new(props: any): Frame
	local offer = props.Offer
	local accent = TierAccent[offer.VisualTier] or Theme.Colors.Electric
	local frame = Panel.new({Name = tostring(offer.Id) .. "Card", Size = props.Size or UDim2.fromOffset(280, 260), Hoverable = true, Accent = accent, Color = Color3.fromHex("030604"), ClipsDescendants = true})
	frame:SetAttribute("OfferId", offer.Id)
	frame:SetAttribute("OfferKind", offer.Kind)
	frame:SetAttribute("VTRStoreOfferCard", true)
	frame.BackgroundTransparency = 0.02
	local frameCorner = frame:FindFirstChildOfClass("UICorner")
	if frameCorner then frameCorner.CornerRadius = UDim.new(0, 6) end
	local frameStroke = frame:FindFirstChild("PanelStroke")
	if frameStroke and frameStroke:IsA("UIStroke") then
		frameStroke.Color = accent
		frameStroke.Transparency = offer.VisualTier == "Hero" and 0.08 or 0.24
		frameStroke.Thickness = offer.VisualTier == "Hero" and 2 or 1
	end
	local grad = Instance.new("UIGradient")
	grad.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromHex("0E1A0D")),
		ColorSequenceKeypoint.new(0.45, Color3.fromHex("030604")),
		ColorSequenceKeypoint.new(0.76, Color3.fromHex("061009")),
		ColorSequenceKeypoint.new(1, Color3.fromHex("020302")),
	})
	grad.Rotation = 18
	grad.Parent = frame
	local shadow = Instance.new("Frame")
	shadow.Name = "StoreCardInnerShadow"
	shadow.BackgroundColor3 = Color3.fromHex("000000")
	shadow.BackgroundTransparency = 0.55
	shadow.BorderSizePixel = 0
	shadow.Position = UDim2.fromScale(.55, 0)
	shadow.Size = UDim2.fromScale(.45, 1)
	shadow.Parent = frame
	local shadowGrad = Instance.new("UIGradient")
	shadowGrad.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(.38, .38),
		NumberSequenceKeypoint.new(1, .08),
	})
	shadowGrad.Rotation = 0
	shadowGrad.Parent = shadow
	for index = 1, 4 do
		local slash = Instance.new("Frame")
		slash.Name = "StoreCardSlash"
		slash.BackgroundColor3 = accent
		slash.BackgroundTransparency = 0.9
		slash.BorderSizePixel = 0
		slash.Position = UDim2.fromScale(-0.1 + index * .23, .02)
		slash.Rotation = -24
		slash.Size = UDim2.fromScale(.008, .92)
		slash.Parent = frame
	end
	local topLine = Instance.new("Frame")
	topLine.Name = "StoreCardTopLine"
	topLine.BackgroundColor3 = accent
	topLine.BackgroundTransparency = 0.03
	topLine.BorderSizePixel = 0
	topLine.Size = UDim2.new(1, 0, 0, 3)
	topLine.Parent = frame
	local lineGradient = Instance.new("UIGradient")
	lineGradient.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.25),
		NumberSequenceKeypoint.new(0.72, 0),
		NumberSequenceKeypoint.new(1, 0.82),
	})
	lineGradient.Parent = topLine
	local sideLine = Instance.new("Frame")
	sideLine.Name = "StoreCardSideLine"
	sideLine.BackgroundColor3 = accent
	sideLine.BackgroundTransparency = 0.18
	sideLine.BorderSizePixel = 0
	sideLine.Position = UDim2.new(1, -2, 0, 12)
	sideLine.Size = UDim2.new(0, 2, 1, -84)
	sideLine.Parent = frame
	local imageGlow = Instance.new("Frame")
	imageGlow.Name = "OfferImageGlow"
	imageGlow.BackgroundColor3 = accent
	imageGlow.BackgroundTransparency = 0.88
	imageGlow.BorderSizePixel = 0
	imageGlow.Position = UDim2.new(1, -130, 0, 30)
	imageGlow.Size = UDim2.fromOffset(102, 102)
	imageGlow.Parent = frame
	local glowCorner = Instance.new("UICorner")
	glowCorner.CornerRadius = UDim.new(1, 0)
	glowCorner.Parent = imageGlow
	local image = Instance.new("ImageLabel")
	image.Name = "OfferImage"
	image.BackgroundTransparency = 1
	image.Image = tostring(offer.Icon or "")
	image.ImageTransparency = offer.Icon and 0 or 1
	image.ScaleType = Enum.ScaleType.Fit
	image.Position = UDim2.new(1, -136, 0, 22)
	image.Size = UDim2.fromOffset(118, 118)
	image.Parent = frame
	local imageTint = Instance.new("UIGradient")
	imageTint.Color = ColorSequence.new(Color3.fromHex("FFFFFF"), Color3.fromHex("C8FFD8"))
	imageTint.Rotation = 90
	imageTint.Parent = image
	local badgeX = 16
	for index, badge in ipairs(offer.Badges or {}) do
		if index > 2 then break end
		local badgeAccent = (badge == "OWNED" or badge == "EQUIPPED") and Color3.fromHex("8DA180") or accent
		local item = StoreBadge.new(tostring(badge), badgeAccent)
		item.Position = UDim2.fromOffset(badgeX, 16)
		item.Parent = frame
		badgeX += 124
	end
	addText(frame, "OfferKind", string.upper(tostring(offer.Subcategory or offer.Kind)), UDim2.fromOffset(18, 54), UDim2.new(1, -154, 0, 18), 9, accent, Theme.Fonts.Strong)
	addText(frame, "OfferTitle", string.upper(tostring(offer.Name)), UDim2.fromOffset(18, 80), UDim2.new(1, -154, 0, 58), 20, Theme.Colors.White, Theme.Fonts.Display)
	local divider = Instance.new("Frame")
	divider.Name = "StoreCardDivider"
	divider.BackgroundColor3 = accent
	divider.BackgroundTransparency = 0.3
	divider.BorderSizePixel = 0
	divider.Position = UDim2.fromOffset(18, 144)
	divider.Size = UDim2.new(0, 64, 0, 2)
	divider.Parent = frame
	local detail = addText(frame, "OfferDescription", detailLine(offer), UDim2.fromOffset(18, 154), UDim2.new(1, -36, 0, 34), 11, Theme.Colors.Silver, Theme.Fonts.Body)
	detail.Text = string.gsub(detail.Text, "  /  ", "\n")
	local price = StorePriceLabel.new(offer)
	price.Position = UDim2.fromOffset(18, 194)
	price.Size = UDim2.new(1, -36, 0, 24)
	price.Parent = frame
	frame:SetAttribute("VTRPriceLabelName", price.Name)
	local buttonText = tostring(offer.PurchaseAction and offer.PurchaseAction.Label or "VIEW")
	local disabled = offer.Available == false or (offer.PurchaseAction and offer.PurchaseAction.Label == "EQUIPPED")
	local action = Button.new({Text = buttonText, Variant = offer.Owned and "Secondary" or "Primary", Disabled = disabled, Size = UDim2.new(1, -36, 0, 42), OnActivated = function()
		if props.OnActivated then props.OnActivated(offer) end
	end})
	action.Position = UDim2.new(0, 18, 1, -54)
	action.Parent = frame
	local actionCorner = action:FindFirstChildOfClass("UICorner")
	if actionCorner then actionCorner.CornerRadius = UDim.new(0, 6) end
	local arrow = Instance.new("TextLabel")
	arrow.Name = "StoreActionArrow"
	arrow.BackgroundTransparency = 1
	arrow.Position = UDim2.new(1, -38, 0, 0)
	arrow.Size = UDim2.fromOffset(22, 42)
	arrow.Text = ">"
	arrow.TextColor3 = offer.Owned and Theme.Colors.White or Theme.Colors.Black
	arrow.TextSize = 20
	arrow.Font = Theme.Fonts.Display
	arrow.TextXAlignment = Enum.TextXAlignment.Right
	arrow.TextYAlignment = Enum.TextYAlignment.Center
	arrow.Parent = action
	frame:SetAttribute("VTRActionButtonName", action.Name)
	return frame
end

function Card.updatePrice(frame: Frame?, offer: any)
	if not frame then return end
	local price = frame:FindFirstChild("StorePriceLabel", true)
	if price and price:IsA("TextLabel") then StorePriceLabel.update(price, offer) end
end

return Card

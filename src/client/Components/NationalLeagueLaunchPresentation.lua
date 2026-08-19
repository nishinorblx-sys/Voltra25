--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Theme = require(ReplicatedStorage.VTR.Shared.Theme)
local BadgePreview = require(script.Parent.BadgePreview)
local Button = require(script.Parent.Button)

local Component = {}

local function label(parent: Instance, text: string, position: UDim2, size: UDim2, textSize: number, color: Color3, font: Enum.Font, alignment: Enum.TextXAlignment?): TextLabel
	local value = Instance.new("TextLabel")
	value.BackgroundTransparency = 1
	value.Position = position
	value.Size = size
	value.Text = text
	value.TextColor3 = color
	value.TextSize = textSize
	value.Font = font
	value.TextXAlignment = alignment or Enum.TextXAlignment.Center
	value.TextWrapped = true
	value.ZIndex = 702
	value.Parent = parent
	return value
end

local function leagueBadge(league: any): any
	return {
		PrimaryColor = league.Accent or "B7FF1A", SecondaryColor = "08120C", AccentColor = "F5F7F2",
		BadgeShape = "Circle", BadgePreset = "Elite", BadgeSymbol = "Football", BadgeText = string.sub(tostring(league.Country or "NAT"), 1, 3),
	}
end

function Component.Show(parent: Instance, props: any): CanvasGroup
	local existing = parent:FindFirstChild("NationalLeagueLaunchPresentation")
	if existing then existing:Destroy() end
	local league = props.League or {}
	local squad = props.Squad or {}
	local mobile = props.Mobile == true
	local overlay = Instance.new("CanvasGroup")
	overlay.Name = "NationalLeagueLaunchPresentation"
	overlay.BackgroundColor3 = Color3.fromRGB(2, 5, 3)
	overlay.BackgroundTransparency = .04
	overlay.BorderSizePixel = 0
	overlay.Size = UDim2.fromScale(1, 1)
	overlay.ZIndex = 700
	overlay.GroupTransparency = 1
	overlay.Parent = parent
	local card = Instance.new("Frame")
	card.Name = "NationalLeagueLaunchCard"
	card.AnchorPoint = Vector2.new(.5, .5)
	card.BackgroundColor3 = Color3.fromRGB(14, 22, 17)
	card.BorderSizePixel = 0
	card.ClipsDescendants = true
	card.Position = UDim2.fromScale(.5, .56)
	card.Size = mobile and UDim2.new(.92, 0, 0, 330) or UDim2.new(.66, 0, 0, 350)
	card.ZIndex = 701
	card.Parent = overlay
	local corner = Instance.new("UICorner") corner.CornerRadius = UDim.new(0, 16) corner.Parent = card
	local stroke = Instance.new("UIStroke") stroke.Color = Theme.Colors.Electric stroke.Thickness = 2 stroke.Transparency = .16 stroke.Parent = card
	local rail = Instance.new("Frame") rail.BackgroundColor3 = Theme.Colors.Electric rail.BorderSizePixel = 0 rail.Size = UDim2.new(0, 8, 1, 0) rail.ZIndex = 702 rail.Parent = card
	label(card, "PRESEASON COMPLETE", UDim2.fromOffset(28, 24), UDim2.new(1, -56, 0, 18), 10, Theme.Colors.Electric, Theme.Fonts.Strong)
	label(card, "THE NATIONAL LEAGUE\nBEGINS NOW", UDim2.fromOffset(28, 49), UDim2.new(1, -56, 0, 70), mobile and 25 or 32, Theme.Colors.White, Theme.Fonts.Display)
	label(card, string.upper(tostring(league.Name or "YOUR NATIONAL LEAGUE")), UDim2.fromOffset(28, 127), UDim2.new(1, -56, 0, 20), 10, Theme.Colors.Warning, Theme.Fonts.Strong)
	local homeBadge = BadgePreview.new(card, squad.BadgeIdentity or {}, UDim2.fromOffset(84, 84)) homeBadge.Position = UDim2.new(.5, -104, 0, 158) homeBadge.ZIndex = 702
	local nationalBadge = BadgePreview.new(card, leagueBadge(league), UDim2.fromOffset(84, 84)) nationalBadge.Position = UDim2.new(.5, 20, 0, 158) nationalBadge.ZIndex = 702
	label(card, "YOUR CLUB", UDim2.new(.5, -128, 0, 246), UDim2.fromOffset(132, 16), 7, Theme.Colors.Silver, Theme.Fonts.Strong)
	label(card, string.upper(tostring(league.Country or "NATIONAL")), UDim2.new(.5, 4, 0, 246), UDim2.fromOffset(132, 16), 7, Theme.Colors.Silver, Theme.Fonts.Strong)
	label(card, "MATCHDAY 1 IS READY IN THE CALENDAR", UDim2.fromOffset(28, 272), UDim2.new(1, -56, 0, 16), 8, Theme.Colors.Silver, Theme.Fonts.Strong)
	local begin = Button.new({ Text = "BEGIN MATCHDAY 1", Variant = "Primary", Size = UDim2.fromOffset(mobile and 220 or 250, 42), OnActivated = function()
		if overlay.Parent then overlay:Destroy() end
		if props.OnComplete then props.OnComplete() end
	end })
	begin.Name = "BeginNationalLeagueButton"
	begin.AnchorPoint = Vector2.new(.5, 0)
	begin.Position = UDim2.new(.5, 0, 1, -58)
	begin.ZIndex = 703
	begin.Parent = card
	TweenService:Create(overlay, TweenInfo.new(.28, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { GroupTransparency = 0 }):Play()
	TweenService:Create(card, TweenInfo.new(.38, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Position = UDim2.fromScale(.5, .5) }):Play()
	return overlay
end

return Component

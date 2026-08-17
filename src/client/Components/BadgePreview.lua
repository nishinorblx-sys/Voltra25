--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.VTR.Shared.ClubIdentityConfig)
local BadgeSymbolLibrary = require(script.Parent.BadgeSymbolLibrary)

local BadgePreview = {}

local legacySymbols = {
	Lightning = "Lightning Bolt", Ball = "Football", ["VTR Mark"] = "Volt V",
	Wolf = "Wolf Head", Dragon = "Dragon Head",
}

local function resolvedColor(value: any): Color3
	if typeof(value) == "Color3" then return value end
	return Color3.fromHex(Config.ResolveColor(value))
end

local function syncZIndex(root: GuiObject)
	for _, descendant in root:GetDescendants() do
		if descendant:IsA("GuiObject") then
			descendant.ZIndex = root.ZIndex
		end
	end
end

local function patternPart(parent: Instance, name: string, position: UDim2, size: UDim2, color: Color3, rotation: number?)
	local part = Instance.new("Frame")
	part.Name = name
	part.BackgroundColor3 = color
	part.BackgroundTransparency = .14
	part.BorderSizePixel = 0
	part.Position = position
	part.Rotation = rotation or 0
	part.Size = size
	part.Parent = parent
	return part
end

local function renderPattern(parent: Frame, pattern: string, primary: Color3, accent: Color3)
	if pattern == "Vertical Stripes" then
		for index = 0, 4 do patternPart(parent, "LogoStripe", UDim2.fromScale(index * .24 - .02, 0), UDim2.fromScale(.12, 1), index % 2 == 0 and primary or accent) end
	elseif pattern == "Hoops" then
		for index = 0, 3 do patternPart(parent, "LogoHoop", UDim2.fromScale(0, index * .27 + .02), UDim2.fromScale(1, .12), index % 2 == 0 and primary or accent) end
	elseif pattern == "Halves" then
		patternPart(parent, "LogoHalf", UDim2.fromScale(0, 0), UDim2.fromScale(.5, 1), primary)
		patternPart(parent, "LogoHalf", UDim2.fromScale(.5, 0), UDim2.fromScale(.5, 1), accent)
	elseif pattern == "Diagonal Sash" then
		patternPart(parent, "LogoSash", UDim2.fromScale(.39, -.18), UDim2.fromScale(.22, 1.38), accent, 28)
	elseif pattern == "Cross" then
		patternPart(parent, "LogoCross", UDim2.fromScale(.42, 0), UDim2.fromScale(.16, 1), accent)
		patternPart(parent, "LogoCross", UDim2.fromScale(0, .42), UDim2.fromScale(1, .16), accent)
	elseif pattern == "Rays" then
		for index = 0, 5 do
			local ray = patternPart(parent, "LogoRay", UDim2.fromScale(.45, -.18), UDim2.fromScale(.1, 1.36), index % 2 == 0 and primary or accent, index * 30)
			ray.AnchorPoint = Vector2.new(.5, .5)
			ray.Position = UDim2.fromScale(.5, .5)
		end
	end
end

function BadgePreview.new(parent: Instance, identity: any, size: UDim2?): Frame
	local root=Instance.new("Frame");root.Name="GeneratedBadge";root.BackgroundTransparency=1;root.Size=size or UDim2.fromOffset(110,110);root.Parent=parent
	root:SetAttribute("VTRLogoVersion", tonumber(identity.LogoVersion) or 1)
	root:SetAttribute("VTRIdentitySource", tostring(identity.IdentitySource or "CustomClub"))
	local primary=resolvedColor(identity.PrimaryColor);local secondary=resolvedColor(identity.SecondaryColor);local accent=resolvedColor(identity.AccentColor)
	local behavior=identity.BadgeColorBehavior or"Tri Color"
	if behavior=="Secondary Focus"then primary,secondary=secondary,primary elseif behavior=="Accent Focus"then primary,accent=accent,primary elseif behavior=="High Contrast"then secondary=primary:Lerp(Color3.new(1,1,1),.85)end

	local badge=Instance.new("Frame");badge.Name=identity.BadgeShape or"Shield";badge.AnchorPoint=Vector2.new(.5,.5);badge.Position=UDim2.fromScale(.5,.5);badge.Size=UDim2.fromScale(.72,.82);badge.BackgroundColor3=primary;badge.BorderSizePixel=0;badge.Parent=root
	local shape=identity.BadgeShape or"Shield";local corner=Instance.new("UICorner");corner.CornerRadius=UDim.new(shape=="Circle"and 1 or 0,shape=="Circle"and 0 or(shape=="Crest"and 18 or 8));corner.Parent=badge
	if shape=="Diamond"then badge.Rotation=45;badge.Size=UDim2.fromScale(.58,.58)elseif shape=="Hex"then badge.Rotation=30 elseif shape=="V Badge"then badge.Size=UDim2.fromScale(.68,.68);badge.Rotation=45 end

	local preset=identity.BadgePreset or"Modern";local border=Instance.new("UIStroke");border.Color=accent;border.Thickness=preset=="Elite"and 6 or preset=="Minimal"and 2 or 4;border.Transparency=preset=="Heritage"and .25 or .05;border.Parent=badge
	local inset=preset=="Minimal"and 7 or preset=="Classic"and 18 or 14
	local inner=Instance.new("Frame");inner.Name="SymbolField";inner.AnchorPoint=Vector2.new(.5,.5);inner.Position=UDim2.fromScale(.5,.5);inner.Size=UDim2.new(1,-inset,1,-inset);inner.BackgroundColor3=secondary;inner.BorderSizePixel=0;inner.Rotation=-badge.Rotation;inner.ClipsDescendants=true;inner.Parent=badge
	local innerCorner=corner:Clone();innerCorner.Parent=inner
	renderPattern(inner, tostring(identity.BadgePattern or ""), primary, accent)

	local selected=identity.BadgeSymbol or"Lightning Bolt"
	local badgeText = string.upper(string.sub(tostring(identity.BadgeText or ""), 1, 3))
	local symbol = BadgeSymbolLibrary.render(inner,legacySymbols[selected]or selected,{Primary=primary,Secondary=secondary,Accent=accent},badgeText ~= "" and UDim2.fromScale(.53,.53) or UDim2.fromScale(.78,.78))
	if badgeText ~= "" then
		symbol.Position = UDim2.fromScale(.5, .42)
		local ribbon = Instance.new("Frame")
		ribbon.Name = "ClubMonogramRibbon"
		ribbon.BackgroundColor3 = primary:Lerp(Color3.new(0, 0, 0), .18)
		ribbon.BorderSizePixel = 0
		ribbon.Position = UDim2.fromScale(.08, .69)
		ribbon.Size = UDim2.fromScale(.84, .21)
		ribbon.Parent = inner
		local ribbonCorner = Instance.new("UICorner") ribbonCorner.CornerRadius = UDim.new(0, 4) ribbonCorner.Parent = ribbon
		local monogram = Instance.new("TextLabel")
		monogram.Name = "ClubMonogram"
		monogram.BackgroundTransparency = 1
		monogram.Font = Enum.Font.GothamBlack
		monogram.Size = UDim2.fromScale(1, 1)
		monogram.Text = badgeText
		monogram.TextColor3 = accent
		monogram.TextScaled = true
		monogram.Parent = ribbon
		local padding = Instance.new("UIPadding") padding.PaddingTop = UDim.new(.12, 0) padding.PaddingBottom = UDim.new(.12, 0) padding.PaddingLeft = UDim.new(.08, 0) padding.PaddingRight = UDim.new(.08, 0) padding.Parent = monogram
	end
	syncZIndex(root)
	root:GetPropertyChangedSignal("ZIndex"):Connect(function()
		syncZIndex(root)
	end)
	return root
end

return BadgePreview

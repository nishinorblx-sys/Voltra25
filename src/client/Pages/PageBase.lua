--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Theme = require(ReplicatedStorage.VTR.Shared.Theme)
local ResponsiveLayoutService = require(script.Parent.Parent.Services.ResponsiveLayoutService)

local PageBase = {}

local function pageDiagnostics(group: Frame)
	if not RunService:IsStudio() then return end
	task.defer(function()
		if not group.Parent then return end
		local scale = 1
		local canvasGroups = 0
		local current: Instance? = group
		while current do
			if current:IsA("UIScale") then
				scale *= current.Scale
			elseif current:IsA("CanvasGroup") then
				canvasGroups += 1
			end
			for _, child in ipairs(current:GetChildren()) do
				if child:IsA("UIScale") then
					scale *= child.Scale
				end
			end
			current = current.Parent
		end
		group:SetAttribute("VTRPageRootClass", group.ClassName)
		group:SetAttribute("VTRAncestorScale", scale)
		group:SetAttribute("VTRCanvasGroupAncestorCount", canvasGroups)
	end)
end

local function rememberLayout(object: GuiObject)
	if object:GetAttribute("VTRDesktopLayoutStored") == true then return end
	object:SetAttribute("VTRDesktopLayoutStored", true)
	object:SetAttribute("VTRDesktopPositionXScale", object.Position.X.Scale)
	object:SetAttribute("VTRDesktopPositionXOffset", object.Position.X.Offset)
	object:SetAttribute("VTRDesktopPositionYScale", object.Position.Y.Scale)
	object:SetAttribute("VTRDesktopPositionYOffset", object.Position.Y.Offset)
	object:SetAttribute("VTRDesktopSizeXScale", object.Size.X.Scale)
	object:SetAttribute("VTRDesktopSizeXOffset", object.Size.X.Offset)
	object:SetAttribute("VTRDesktopSizeYScale", object.Size.Y.Scale)
	object:SetAttribute("VTRDesktopSizeYOffset", object.Size.Y.Offset)
end

local function restoreLayout(object: GuiObject)
	if object:GetAttribute("VTRDesktopLayoutStored") ~= true then return end
	object.Position = UDim2.new(
		tonumber(object:GetAttribute("VTRDesktopPositionXScale")) or object.Position.X.Scale,
		tonumber(object:GetAttribute("VTRDesktopPositionXOffset")) or object.Position.X.Offset,
		tonumber(object:GetAttribute("VTRDesktopPositionYScale")) or object.Position.Y.Scale,
		tonumber(object:GetAttribute("VTRDesktopPositionYOffset")) or object.Position.Y.Offset
	)
	object.Size = UDim2.new(
		tonumber(object:GetAttribute("VTRDesktopSizeXScale")) or object.Size.X.Scale,
		tonumber(object:GetAttribute("VTRDesktopSizeXOffset")) or object.Size.X.Offset,
		tonumber(object:GetAttribute("VTRDesktopSizeYScale")) or object.Size.Y.Scale,
		tonumber(object:GetAttribute("VTRDesktopSizeYOffset")) or object.Size.Y.Offset
	)
end

local function autoReflow(scroll: ScrollingFrame, profile: any)
	local children = {}
	for _, child in scroll:GetChildren() do
		if child:IsA("GuiObject") and child:GetAttribute("VTRNoAutoReflow") ~= true then
			rememberLayout(child)
			table.insert(children, child)
		end
	end
	if not profile.IsNarrow then
		for _, child in children do restoreLayout(child) end
		return
	end
	table.sort(children, function(a: GuiObject, b: GuiObject)
		if a.LayoutOrder ~= b.LayoutOrder then return a.LayoutOrder < b.LayoutOrder end
		return (tonumber(a:GetAttribute("VTRDesktopPositionYOffset")) or a.Position.Y.Offset) < (tonumber(b:GetAttribute("VTRDesktopPositionYOffset")) or b.Position.Y.Offset)
	end)
	local y = 0
	for _, child in children do
		local storedHeight = tonumber(child:GetAttribute("VTRDesktopSizeYOffset")) or child.Size.Y.Offset
		local height = math.max(child.Name == "Heading" and 106 or 44, storedHeight)
		if child:IsA("TextLabel") or child:IsA("TextButton") or child:IsA("TextBox") then
			local textObject = child :: TextLabel
			textObject.TextWrapped = true
			height = math.max(height, math.ceil(textObject.TextBounds.Y) + 12)
		end
		child.Position = UDim2.fromOffset(0, y)
		child.Size = UDim2.new(1, 0, 0, height)
		y += height + 14
	end
	for _, descendant in scroll:GetDescendants() do
		if descendant:IsA("UIGridLayout") and descendant:GetAttribute("VTRFixedResponsiveGrid") ~= true then
			local parent = descendant.Parent
			if parent and parent:IsA("GuiObject") then
				local width = math.max(1, parent.AbsoluteSize.X)
				local currentHeight = math.max(44, descendant.CellSize.Y.Offset)
				local minimumWidth = currentHeight >= 120 and 180 or currentHeight >= 80 and 132 or 96
				local columns = ResponsiveLayoutService.Columns(width, minimumWidth, currentHeight >= 120 and 3 or 5)
				descendant.CellSize = UDim2.new(1 / columns, -descendant.CellPadding.X.Offset, 0, currentHeight)
			end
		elseif descendant:IsA("TextLabel") or descendant:IsA("TextButton") or descendant:IsA("TextBox") then
			local textObject = descendant :: TextLabel
			if textObject.TextSize < 9 then textObject.TextSize = 9 end
			if textObject.TextTruncate == Enum.TextTruncate.None then textObject.TextWrapped = true end
		elseif descendant:IsA("ScrollingFrame") then
			descendant.AutomaticCanvasSize = descendant.AutomaticCanvasSize == Enum.AutomaticSize.None and Enum.AutomaticSize.Y or descendant.AutomaticCanvasSize
			descendant.ScrollBarThickness = 4
		end
	end
	scroll.CanvasSize = UDim2.fromOffset(0, y + 24)
end

function PageBase.new(name: string, canvasHeight: number?): (Frame, ScrollingFrame)
	local group = Instance.new("Frame")
	group.Name = name
	group.BackgroundTransparency = 1
	group.Size = UDim2.fromScale(1, 1)
	group.Visible = false
	group.Active = true
	group.Selectable = false
	for _, eventName in {"Mounted", "FirstShown", "Shown", "Hidden", "Refreshed", "Updated", "Cleanup", "Destroyed"} do
		local event = Instance.new("BindableEvent")
		event.Name = eventName
		event.Parent = group
	end

	local scroll = Instance.new("ScrollingFrame")
	scroll.Name = "Scroll"
	scroll.BackgroundTransparency = 1
	scroll.BorderSizePixel = 0
	scroll.Position = UDim2.fromOffset(Theme.Layout.ContentPadding, 0)
	scroll.Size = UDim2.new(1, -Theme.Layout.ContentPadding * 2, 1, 0)
	scroll.CanvasSize = UDim2.fromOffset(0, canvasHeight or 760)
	scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
	scroll.Active = true
	scroll.ScrollingEnabled = true
	scroll.ElasticBehavior = Enum.ElasticBehavior.WhenScrollable
	scroll.ScrollBarThickness = 4
	scroll.ScrollBarImageColor3 = Theme.Colors.Electric
	scroll.ScrollingDirection = Enum.ScrollingDirection.Y
	scroll.Parent = group

	local padding = Instance.new("UIPadding")
	padding.PaddingTop = UDim.new(0, Theme.Layout.ContentPadding)
	padding.PaddingBottom = UDim.new(0, Theme.Layout.ContentPadding)
	padding.PaddingLeft = UDim.new(0, 0)
	padding.PaddingRight = UDim.new(0, 0)
	padding.Parent = scroll
	group:SetAttribute("VTRResponsivePage", true)
	local reflowQueued = false
	local function queueReflow(profile: any?)
		if group:GetAttribute("VTRIntentionalComposition") == true then return end
		if reflowQueued then return end
		reflowQueued = true
		task.defer(function()
			reflowQueued = false
			if scroll.Parent then autoReflow(scroll, profile or ResponsiveLayoutService.GetProfile(group)) end
		end)
	end
	ResponsiveLayoutService.BindToRootAttributes(group, function(profile)
		local pad = profile.ContentPadding
		scroll.Position = UDim2.fromOffset(pad, 0)
		scroll.Size = UDim2.new(1, -pad * 2, 1, 0)
		padding.PaddingTop = UDim.new(0, math.max(12, pad))
		padding.PaddingBottom = UDim.new(0, math.max(pad, profile.BottomNavigationHeight + pad))
		scroll.ScrollBarThickness = profile.IsTouch and 3 or 4
		queueReflow(profile)
	end)
	scroll.ChildAdded:Connect(function()
		queueReflow()
	end)
	pageDiagnostics(group)
	return group, scroll
end

function PageBase.intentional(group: Frame, enabled: boolean?)
	group:SetAttribute("VTRIntentionalComposition", enabled ~= false)
	local scroll = group:FindFirstChild("Scroll")
	if scroll and scroll:IsA("ScrollingFrame") then
		scroll:SetAttribute("VTRIntentionalComposition", enabled ~= false)
	end
end

function PageBase.label(text: string, size: number, color: Color3?, font: Enum.Font?): TextLabel
	local result = Instance.new("TextLabel")
	result.BackgroundTransparency = 1
	result.Size = UDim2.fromScale(1, 1)
	result.Text = text
	result.TextColor3 = color or Theme.Colors.White
	result.TextSize = size
	result.Font = font or Theme.Fonts.Body
	result.TextXAlignment = Enum.TextXAlignment.Left
	result.TextYAlignment = Enum.TextYAlignment.Center
	return result
end

function PageBase.heading(parent: Instance, kicker: string, titleText: string, subtitle: string)
	local block = Instance.new("Frame")
	block.Name = "Heading"
	block.BackgroundTransparency = 1
	block.Size = UDim2.new(1, 0, 0, 86)
	block.AutomaticSize = Enum.AutomaticSize.Y
	block.Parent = parent
	local kick = PageBase.label(kicker, 11, Theme.Colors.Electric, Theme.Fonts.Strong)
	kick.Size = UDim2.new(1, 0, 0, 18)
	kick.TextWrapped = true
	kick.Parent = block
	local title = PageBase.label(titleText, 30, Theme.Colors.White, Theme.Fonts.Display)
	title.Position = UDim2.fromOffset(0, 17)
	title.Size = UDim2.new(1, 0, 0, 39)
	title.TextWrapped = true
	title.TextScaled = true
	local titleConstraint = Instance.new("UITextSizeConstraint")
	titleConstraint.MinTextSize = 20
	titleConstraint.MaxTextSize = 30
	titleConstraint.Parent = title
	title.Parent = block
	local sub = PageBase.label(subtitle, 12, Theme.Colors.Muted, Theme.Fonts.Body)
	sub.Position = UDim2.fromOffset(0, 59)
	sub.Size = UDim2.new(1, 0, 0, 26)
	sub.AutomaticSize = Enum.AutomaticSize.Y
	sub.TextWrapped = true
	sub.Parent = block
	block:SetAttribute("VTRHeadingEntrance", true)
	ResponsiveLayoutService.BindToRootAttributes(block, function(profile)
		local narrow = profile.IsNarrow
		title.TextSize = narrow and 24 or 30
		titleConstraint.MaxTextSize = narrow and 24 or 30
		titleConstraint.MinTextSize = narrow and 18 or 20
		title.Size = UDim2.new(1, 0, 0, narrow and 34 or 39)
		sub.Position = UDim2.fromOffset(0, narrow and 55 or 59)
		sub.TextSize = narrow and 11 or 12
		sub.Size = UDim2.new(1, 0, 0, narrow and 42 or 26)
		block.Size = UDim2.new(1, 0, 0, narrow and 106 or 86)
	end)
end

function PageBase.responsiveGrid(grid: UIGridLayout, minimumWidth: number, height: number, maximumColumns: number?)
	local parent = grid.Parent
	if not parent then return end
	ResponsiveLayoutService.BindToRootAttributes(parent, function()
		local width = parent:IsA("GuiObject") and math.max(1, parent.AbsoluteSize.X) or 1
		local columns = ResponsiveLayoutService.Columns(width, minimumWidth, maximumColumns)
		local gap = grid.CellPadding.X.Offset
		grid.CellSize = UDim2.new(1 / columns, -gap, 0, height)
	end)
end

function PageBase.on(page: Instance, eventName: string, callback: (...any) -> ()): RBXScriptConnection?
	local event = page:FindFirstChild(eventName)
	if event and event:IsA("BindableEvent") then return event.Event:Connect(callback) end
	return nil
end

function PageBase.text(parent: Instance, text: string, position: UDim2, size: UDim2, textSize: number, color: Color3?, font: Enum.Font?): TextLabel
	local result = PageBase.label(text, textSize, color, font)
	result.Position = position
	result.Size = size
	result.Parent = parent
	return result
end

return PageBase

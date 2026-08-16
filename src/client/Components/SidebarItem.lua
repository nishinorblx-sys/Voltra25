--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Theme = require(ReplicatedStorage.VTR.Shared.Theme)
local UIMotionService = require(script.Parent.Parent.Services.UIMotionService)

local SidebarItem = {}
SidebarItem.__index = SidebarItem

local WORLD_CUP_GOLD = Color3.fromRGB(255, 207, 64)
local WORLD_CUP_DEEP = Color3.fromRGB(49, 31, 4)

local function dockPart(parent: Frame, name: string, position: UDim2, size: UDim2, rotation: number): Frame
	local part = Instance.new("Frame")
	part.Name = name
	part.BackgroundColor3 = Theme.Colors.Graphite
	part.BackgroundTransparency = .08
	part.BorderSizePixel = 0
	part.Position = position
	part.Size = size
	part.Rotation = rotation
	part.ZIndex = parent.ZIndex + 1
	part.Parent = parent
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 5)
	corner.Parent = part
	local stroke = Instance.new("UIStroke")
	stroke.Name = "DockStroke"
	stroke.Color = Theme.Colors.Border
	stroke.Transparency = .62
	stroke.Thickness = 1
	stroke.Parent = part
	local gradient = Instance.new("UIGradient")
	gradient.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromHex("1A2118")),
		ColorSequenceKeypoint.new(.5, Color3.fromHex("080A08")),
		ColorSequenceKeypoint.new(1, Color3.fromHex("111611")),
	})
	gradient.Rotation = 12
	gradient.Parent = part
	return part
end

local function dockPlate(parent: TextButton): Frame
	local existing = parent:FindFirstChild("DockPlate")
	if existing and existing:IsA("Frame") then return existing end
	parent.ClipsDescendants = false
	local plate = Instance.new("Frame")
	plate.Name = "DockPlate"
	plate.BackgroundTransparency = 1
	plate.BorderSizePixel = 0
	plate.Position = UDim2.fromOffset(5, 0)
	plate.Size = UDim2.new(1, -10, 1, 0)
	plate.ClipsDescendants = true
	plate.Visible = false
	plate.ZIndex = math.max(1, parent.ZIndex - 1)
	plate.Parent = parent
	dockPart(plate, "Center", UDim2.fromOffset(7, 0), UDim2.new(1, -14, 1, 0), 0)
	dockPart(plate, "LeftBevel", UDim2.fromOffset(9, 6), UDim2.new(0, 2, 1, -12), -8)
	dockPart(plate, "RightBevel", UDim2.new(1, -11, 0, 6), UDim2.new(0, 2, 1, -12), 8)
	return plate
end

local function dockLabel(parent: TextButton): TextLabel
	local existing = parent:FindFirstChild("DockText")
	if existing and existing:IsA("TextLabel") then return existing end
	local label = Instance.new("TextLabel")
	label.Name = "DockText"
	label.BackgroundTransparency = 1
	label.BorderSizePixel = 0
	label.Position = UDim2.fromOffset(0, 0)
	label.Size = UDim2.fromScale(1, 1)
	label.Font = Theme.Fonts.Strong
	label.TextSize = 12
	label.TextXAlignment = Enum.TextXAlignment.Center
	label.TextYAlignment = Enum.TextYAlignment.Center
	label.TextColor3 = Theme.Colors.Muted
	label.TextTransparency = 0
	label.Visible = false
	label.ZIndex = parent.ZIndex + 10
	label.Parent = parent
	return label
end

local function commandFlyout(parent: TextButton): TextLabel
	local existing = parent:FindFirstChild("CommandFlyout")
	if existing and existing:IsA("TextLabel") then return existing end
	local flyout = Instance.new("TextLabel")
	flyout.Name = "CommandFlyout"
	flyout.AnchorPoint = Vector2.new(0, .5)
	flyout.BackgroundColor3 = Theme.Colors.RaisedEmerald
	flyout.BackgroundTransparency = .04
	flyout.BorderSizePixel = 0
	flyout.Position = UDim2.new(1, 10, .5, 0)
	flyout.Size = UDim2.fromOffset(142, 38)
	flyout.TextColor3 = Theme.Colors.White
	flyout.TextSize = Theme.Type.Caption
	flyout.Font = Theme.Fonts.Strong
	flyout.TextXAlignment = Enum.TextXAlignment.Left
	flyout.TextTransparency = 1
	flyout.Visible = false
	flyout.ZIndex = 120
	flyout.Parent = parent
	local padding = Instance.new("UIPadding")
	padding.PaddingLeft = UDim.new(0, 14)
	padding.Parent = flyout
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, Theme.Radius.Medium)
	corner.Parent = flyout
	local edge = Instance.new("UIStroke")
	edge.Color = Theme.Colors.Electric
	edge.Transparency = .44
	edge.Thickness = 1
	edge.Parent = flyout
	return flyout
end

local function styleDockPlate(button: TextButton, active: boolean, highlight: boolean, featured: boolean)
	local plate = dockPlate(button)
	plate.Visible = tostring(button:GetAttribute("VTRNavMode") or "Sidebar") == "Bottom"
	plate.ZIndex = math.max(1, button.ZIndex - 1)
	for _, part in plate:GetChildren() do
		if part:IsA("Frame") then
			part.ZIndex = plate.ZIndex + 1
			local partColor = active and (featured and WORLD_CUP_GOLD or Theme.Colors.Electric) or highlight and Color3.fromHex("151B13") or featured and WORLD_CUP_DEEP or Color3.fromHex("080B08")
			UIMotionService.Tween(part, "dock", {BackgroundColor3 = partColor, BackgroundTransparency = active and 0 or highlight and .02 or .08}, "Hover")
			local partStroke = part:FindFirstChild("DockStroke")
			if partStroke and partStroke:IsA("UIStroke") then
				UIMotionService.Tween(partStroke, "dockStroke", {Color = active and (featured and WORLD_CUP_GOLD or Theme.Colors.Electric) or Theme.Colors.Border, Transparency = active and .04 or highlight and .28 or .55, Thickness = active and 1.6 or 1}, "Hover")
			end
			local gradient = part:FindFirstChildOfClass("UIGradient")
			if gradient then
				gradient.Color = active and ColorSequence.new({
					ColorSequenceKeypoint.new(0, featured and WORLD_CUP_GOLD or Theme.Colors.Neon),
					ColorSequenceKeypoint.new(.55, featured and Color3.fromRGB(255, 225, 96) or Theme.Colors.Electric),
					ColorSequenceKeypoint.new(1, featured and Color3.fromRGB(175, 127, 20) or Color3.fromHex("76B900")),
				}) or ColorSequence.new({
					ColorSequenceKeypoint.new(0, Color3.fromHex("1A2118")),
					ColorSequenceKeypoint.new(.5, Color3.fromHex("080A08")),
					ColorSequenceKeypoint.new(1, Color3.fromHex("111611")),
				})
			end
		end
	end
end

export type SidebarItem = typeof(setmetatable({
	Instance = nil :: TextButton?,
	Warning = nil :: TextLabel?,
	Active = false,
	SetActive = nil :: any,
}, SidebarItem))

function SidebarItem.new(item: any, onActivated: (string) -> ()): SidebarItem
	local featured = item.Id == "WorldCup"
	local button = Instance.new("TextButton")
	button.Name = item.Id .. "Nav"
	button.AutoButtonColor = false
	button.BackgroundColor3 = featured and WORLD_CUP_DEEP or Theme.Colors.Graphite
	button.BackgroundTransparency = featured and 0.72 or 1
	button.BorderSizePixel = 0
	button.LayoutOrder = item.Order
	button.Size = UDim2.new(1, 0, 0, 43)
	button.Text = item.Icon .. "    " .. item.Label
	button.TextColor3 = featured and WORLD_CUP_GOLD or Theme.Colors.Muted
	button.TextTransparency = 0
	button.TextSize = 10
	button.Font = Theme.Fonts.Strong
	button.TextXAlignment = Enum.TextXAlignment.Left
	button.Selectable = true
	button:SetAttribute("VTRNavLabel", tostring(item.Label))
	button:SetAttribute("VTRNavIcon", tostring(item.Icon))
	button:SetAttribute("VTRNavMode", "Sidebar")
	local padding = Instance.new("UIPadding")
	padding.Name = "SidebarPadding"
	padding.PaddingLeft = UDim.new(0, 16)
	padding.Parent = button
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, Theme.Radius.Medium)
	corner.Parent = button
	local stroke = Instance.new("UIStroke")
	stroke.Name = "SidebarStroke"
	stroke.Color = featured and WORLD_CUP_GOLD or Theme.Colors.Border
	stroke.Transparency = featured and 0.68 or 1
	stroke.Thickness = 1
	stroke.Parent = button
	local rail = Instance.new("Frame")
	rail.Name = "ActiveRail"
	rail.AnchorPoint = Vector2.new(0, 0.5)
	rail.BackgroundColor3 = featured and WORLD_CUP_GOLD or Theme.Colors.Electric
	rail.BackgroundTransparency = 1
	rail.BorderSizePixel = 0
	rail.Position = UDim2.fromScale(0, 0.5)
	rail.Size = UDim2.fromOffset(3, 21)
	rail.Parent = button
	local railCorner = Instance.new("UICorner")
	railCorner.CornerRadius = UDim.new(1, 0)
	railCorner.Parent = rail
	dockPlate(button)
	dockLabel(button)
	commandFlyout(button)
	local warning = Instance.new("TextLabel")
	warning.Name = "IncompleteLineupWarning"
	warning.AnchorPoint = Vector2.new(1, 0.5)
	warning.BackgroundTransparency = 1
	warning.Position = UDim2.new(1, -10, 0.5, 0)
	warning.Size = UDim2.fromOffset(20, 26)
	warning.Text = "!"
	warning.TextColor3 = Theme.Colors.Danger
	warning.TextSize = 18
	warning.Font = Theme.Fonts.Display
	warning.Visible = false
	warning.ZIndex = button.ZIndex + 3
	warning.Parent = button

	local self = setmetatable({Instance = button, Warning = warning, Active = false}, SidebarItem)
	local hovered = false
	local focused = false
	local pressed = false
	local lastActivated = 0
	local function render()
		local mode = tostring(button:GetAttribute("VTRNavMode") or "Sidebar")
		local highlight = hovered or focused
		local active = self.Active
		local background = active and (featured and WORLD_CUP_GOLD or Theme.Colors.Electric) or featured and WORLD_CUP_DEEP or Theme.Colors.Graphite
		local dock = mode == "Bottom"
		local command = mode == "Dock" or mode == "Rail"
		local transparency = active and 0 or highlight and (featured and 0.28 or 0.3) or dock and .12 or featured and 0.72 or 1
		local textColor = active and Theme.Colors.Black or highlight and Theme.Colors.White or featured and WORLD_CUP_GOLD or Theme.Colors.Muted
		local left = mode == "Sidebar" and (active and 20 or highlight and 18 or 16) or dock and 14 or 0
		if pressed then left -= 1 end
		if dock then
			button.Text = ""
		end
		UIMotionService.Tween(button, "color", {BackgroundColor3 = background, BackgroundTransparency = dock and 1 or transparency, TextColor3 = textColor, TextTransparency = dock and 1 or 0}, "Hover")
		local label = dockLabel(button)
		label.Visible = dock
		label.ZIndex = button.ZIndex + 10
		label.TextColor3 = textColor
		label.Text = tostring(button:GetAttribute("VTRNavIcon") or "") .. "   " .. tostring(button:GetAttribute("VTRNavLabel") or "")
		UIMotionService.Tween(padding, "position", {PaddingLeft = UDim.new(0, left)}, pressed and "Press" or "Hover")
		UIMotionService.Tween(rail, "emphasis", {BackgroundTransparency = active and 0 or 1, Size = dock and UDim2.new(1, -28, 0, 3) or UDim2.fromOffset(3, active and 27 or 21)}, "Standard")
		UIMotionService.Tween(stroke, "color", {Transparency = active and (dock and .08 or .52) or highlight and 0.42 or dock and .62 or featured and 0.68 or 1}, "Hover")
		styleDockPlate(button, active, highlight, featured)
		local flyout = commandFlyout(button)
		flyout.Text = tostring(button:GetAttribute("VTRNavLabel") or "")
		flyout.Visible = command and highlight
		if flyout.Visible then UIMotionService.Tween(flyout, "flyout", {TextTransparency = 0, Position = UDim2.new(1, 8, .5, 0)}, "Hover") end
	end
	button.MouseEnter:Connect(function() hovered = true;render() end)
	button.MouseLeave:Connect(function() hovered = false;pressed = false;render() end)
	button.SelectionGained:Connect(function() focused = true;render() end)
	button.SelectionLost:Connect(function() focused = false;pressed = false;render() end)
	button.MouseButton1Down:Connect(function() pressed = true;render() end)
	button.MouseButton1Up:Connect(function() pressed = false;render() end)
	button.Activated:Connect(function()
		local now = os.clock()
		if now - lastActivated < 0.35 then return end
		lastActivated = now
		pressed = true
		render()
		task.delay(Theme.Animation.Press, function()
			if button.Parent then pressed = false;render() end
		end)
		onActivated(item.Id)
	end)
	return self
end

function SidebarItem:SetMode(mode: string)
	local button = self.Instance
	if not button then return end
	button:SetAttribute("VTRNavMode", mode)
	local labelText = tostring(button:GetAttribute("VTRNavLabel") or "")
	local iconText = tostring(button:GetAttribute("VTRNavIcon") or "")
	local padding = button:FindFirstChild("SidebarPadding")
	if mode == "Sidebar" then
		button.ZIndex = 1
		dockPlate(button).Visible = false
		dockLabel(button).Visible = false
		button.Text = iconText .. "    " .. labelText
		button.TextTransparency = 0
		button.TextXAlignment = Enum.TextXAlignment.Left
		button.TextSize = 10
		button.Size = UDim2.new(1, 0, 0, 43)
		if padding and padding:IsA("UIPadding") then padding.PaddingLeft = UDim.new(0, self.Active and 20 or 16) end
		local rail = button:FindFirstChild("ActiveRail")
		if rail and rail:IsA("Frame") then
			rail.ZIndex = button.ZIndex + 1
			rail.AnchorPoint = Vector2.new(0, .5)
			rail.Position = UDim2.fromScale(0, .5)
			rail.Size = UDim2.fromOffset(3, self.Active and 27 or 21)
		end
		styleDockPlate(button, false, false, button.Name == "WorldCupNav")
	elseif mode == "Bottom" then
		button.ZIndex = 52
		local plate = dockPlate(button)
		plate.Visible = true
		plate.ZIndex = math.max(1, button.ZIndex - 1)
		button.Text = ""
		button.TextTransparency = 1
		button.TextXAlignment = Enum.TextXAlignment.Left
		button.TextSize = 12
		button.Size = UDim2.new(1, 0, 1, 0)
		button.BackgroundTransparency = 1
		if padding and padding:IsA("UIPadding") then padding.PaddingLeft = UDim.new(0, 14) end
		local rail = button:FindFirstChild("ActiveRail")
		if rail and rail:IsA("Frame") then
			rail.ZIndex = button.ZIndex + 1
			rail.AnchorPoint = Vector2.new(.5, 1)
			rail.Position = UDim2.new(.5, 0, 1, -2)
			rail.Size = UDim2.new(1, -28, 0, 3)
		end
		local label = dockLabel(button)
		label.Visible = true
		label.Text = iconText .. "   " .. labelText
		label.TextColor3 = self.Active and Theme.Colors.Black or button.Name == "WorldCupNav" and WORLD_CUP_GOLD or Theme.Colors.Muted
		label.ZIndex = button.ZIndex + 10
		styleDockPlate(button, self.Active, false, button.Name == "WorldCupNav")
	else
		button.ZIndex = 1
		button.ClipsDescendants = false
		dockPlate(button).Visible = false
		dockLabel(button).Visible = false
		button.Text = iconText
		button.TextTransparency = 0
		button.TextXAlignment = Enum.TextXAlignment.Center
		button.TextSize = 14
		button.Size = UDim2.new(1, 0, 0, Theme.Nexus.DockItemHeight)
		if padding and padding:IsA("UIPadding") then padding.PaddingLeft = UDim.new(0, 0) end
		local rail = button:FindFirstChild("ActiveRail")
		if rail and rail:IsA("Frame") then
			rail.ZIndex = button.ZIndex + 1
			rail.AnchorPoint = Vector2.new(0, .5)
			rail.Position = UDim2.fromScale(0, .5)
			rail.Size = UDim2.fromOffset(3, self.Active and 27 or 21)
		end
		styleDockPlate(button, false, false, button.Name == "WorldCupNav")
	end
	commandFlyout(button).Visible = false
	button:SetAttribute("VTRFullText", iconText .. "    " .. labelText)
	button:SetAttribute("VTRIconText", iconText)
end

function SidebarItem:SetWarning(active: boolean)
	if self.Warning then self.Warning.Visible = active == true end
end

function SidebarItem:SetActive(active: boolean)
	self.Active = active == true
	local button = self.Instance
	if button then
		local rail = button:FindFirstChild("ActiveRail")
		local padding = button:FindFirstChild("SidebarPadding")
		local stroke = button:FindFirstChild("SidebarStroke")
		local featured = button.Name == "WorldCupNav"
		local mode = tostring(button:GetAttribute("VTRNavMode") or "Sidebar")
		if mode == "Bottom" then
			button.Text = ""
		end
		UIMotionService.Tween(button, "color", {
			BackgroundTransparency = mode == "Bottom" and 1 or self.Active and 0 or featured and 0.72 or 1,
			BackgroundColor3 = self.Active and (featured and WORLD_CUP_GOLD or Theme.Colors.Electric) or featured and WORLD_CUP_DEEP or Theme.Colors.Graphite,
			TextColor3 = self.Active and Theme.Colors.Black or featured and WORLD_CUP_GOLD or Theme.Colors.Muted,
			TextTransparency = mode == "Bottom" and 1 or 0,
		}, "Standard")
		local label = dockLabel(button)
		label.Visible = mode == "Bottom"
		label.ZIndex = button.ZIndex + 10
		label.TextColor3 = self.Active and Theme.Colors.Black or featured and WORLD_CUP_GOLD or Theme.Colors.Muted
		if rail and rail:IsA("Frame") then UIMotionService.Tween(rail, "emphasis", {BackgroundTransparency = self.Active and 0 or 1, Size = mode == "Bottom" and UDim2.new(1, -28, 0, 3) or UDim2.fromOffset(3, self.Active and 27 or 21)}, "Standard") end
		if padding and padding:IsA("UIPadding") then UIMotionService.Tween(padding, "position", {PaddingLeft = UDim.new(0, mode == "Sidebar" and (self.Active and 20 or 16) or mode == "Bottom" and 14 or 0)}, "Standard") end
		if stroke and stroke:IsA("UIStroke") then UIMotionService.Tween(stroke, "color", {Transparency = self.Active and (mode == "Bottom" and .08 or .52) or mode == "Bottom" and .62 or featured and 0.68 or 1}, "Standard") end
		styleDockPlate(button, self.Active, false, featured)
		commandFlyout(button).Visible = false
	end
end

return SidebarItem

--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Theme = require(ReplicatedStorage.VTR.Shared.Theme)
local UIMotionService = require(script.Parent.Parent.Services.UIMotionService)

local SidebarItem = {}
SidebarItem.__index = SidebarItem

local WORLD_CUP_GOLD = Color3.fromRGB(255, 207, 64)
local WORLD_CUP_DEEP = Color3.fromRGB(49, 31, 4)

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
	local function render()
		local mode = tostring(button:GetAttribute("VTRNavMode") or "Sidebar")
		local highlight = hovered or focused
		local active = self.Active
		local background = active and (featured and WORLD_CUP_GOLD or Theme.Colors.Electric) or featured and WORLD_CUP_DEEP or Theme.Colors.Graphite
		local transparency = active and 0 or highlight and (featured and 0.28 or 0.3) or featured and 0.72 or 1
		local textColor = active and Theme.Colors.Black or highlight and Theme.Colors.White or featured and WORLD_CUP_GOLD or Theme.Colors.Muted
		local left = mode == "Sidebar" and (active and 20 or highlight and 18 or 16) or 0
		if pressed then left -= 1 end
		UIMotionService.Tween(button, "color", {BackgroundColor3 = background, BackgroundTransparency = transparency, TextColor3 = textColor}, "Hover")
		UIMotionService.Tween(padding, "position", {PaddingLeft = UDim.new(0, left)}, pressed and "Press" or "Hover")
		UIMotionService.Tween(rail, "emphasis", {BackgroundTransparency = active and 0 or 1, Size = UDim2.fromOffset(3, active and 27 or 21)}, "Standard")
		UIMotionService.Tween(stroke, "color", {Transparency = active and 0.52 or highlight and 0.62 or featured and 0.68 or 1}, "Hover")
	end
	button.MouseEnter:Connect(function() hovered = true;render() end)
	button.MouseLeave:Connect(function() hovered = false;pressed = false;render() end)
	button.SelectionGained:Connect(function() focused = true;render() end)
	button.SelectionLost:Connect(function() focused = false;pressed = false;render() end)
	button.MouseButton1Down:Connect(function() pressed = true;render() end)
	button.MouseButton1Up:Connect(function() pressed = false;render() end)
	button.Activated:Connect(function()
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
		button.Text = iconText .. "    " .. labelText
		button.TextXAlignment = Enum.TextXAlignment.Left
		button.TextSize = 10
		button.Size = UDim2.new(1, 0, 0, 43)
		if padding and padding:IsA("UIPadding") then padding.PaddingLeft = UDim.new(0, self.Active and 20 or 16) end
	elseif mode == "Bottom" then
		button.Text = iconText .. "\n" .. labelText
		button.TextXAlignment = Enum.TextXAlignment.Center
		button.TextSize = 9
		button.Size = UDim2.new(1, 0, 1, 0)
		if padding and padding:IsA("UIPadding") then padding.PaddingLeft = UDim.new(0, 0) end
	else
		button.Text = iconText
		button.TextXAlignment = Enum.TextXAlignment.Center
		button.TextSize = 12
		button.Size = UDim2.new(1, 0, 0, 48)
		if padding and padding:IsA("UIPadding") then padding.PaddingLeft = UDim.new(0, 0) end
	end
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
		UIMotionService.Tween(button, "color", {
			BackgroundTransparency = self.Active and 0 or featured and 0.72 or 1,
			BackgroundColor3 = self.Active and (featured and WORLD_CUP_GOLD or Theme.Colors.Electric) or featured and WORLD_CUP_DEEP or Theme.Colors.Graphite,
			TextColor3 = self.Active and Theme.Colors.Black or featured and WORLD_CUP_GOLD or Theme.Colors.Muted,
		}, "Standard")
		if rail and rail:IsA("Frame") then UIMotionService.Tween(rail, "emphasis", {BackgroundTransparency = self.Active and 0 or 1, Size = UDim2.fromOffset(3, self.Active and 27 or 21)}, "Standard") end
		if padding and padding:IsA("UIPadding") then UIMotionService.Tween(padding, "position", {PaddingLeft = UDim.new(0, tostring(button:GetAttribute("VTRNavMode") or "Sidebar") == "Sidebar" and (self.Active and 20 or 16) or 0)}, "Standard") end
		if stroke and stroke:IsA("UIStroke") then UIMotionService.Tween(stroke, "color", {Transparency = self.Active and 0.52 or featured and 0.68 or 1}, "Standard") end
	end
end

return SidebarItem

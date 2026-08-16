--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Theme = require(ReplicatedStorage.VTR.Shared.Theme)
local UIMotionService = require(script.Parent.Parent.Services.UIMotionService)
local Telemetry = require(script.Parent.NexusTelemetry)

local LoadingScreen = {}

function LoadingScreen.new(parent: Instance, statusText: string?): Frame
	local group = Instance.new("Frame")
	group.Name = "LoadingScreen"
	group.BackgroundColor3 = Theme.Colors.Black
	group.BorderSizePixel = 0
	group.Size = UDim2.fromScale(1, 1)
	group.ZIndex = 100
	group.Parent = parent
	local topRail = Telemetry.TelemetryLine(Theme.Colors.DiagnosticCyan)
	topRail.Position = UDim2.fromScale(.08, .12)
	topRail.Size = UDim2.fromScale(.84, 0)
	topRail.ZIndex = 101
	topRail.Parent = group
	local routeCode = Instance.new("TextLabel")
	routeCode.BackgroundTransparency = 1
	routeCode.Position = UDim2.fromScale(.08, .135)
	routeCode.Size = UDim2.fromScale(.84, .04)
	routeCode.Text = "NEXUS//BOOT  •  PROFILE LINK  •  CLUB NETWORK  •  MATCH SYSTEM"
	routeCode.TextColor3 = Theme.Colors.DiagnosticCyan
	routeCode.TextSize = Theme.Type.Micro
	routeCode.Font = Theme.Fonts.Strong
	routeCode.TextTransparency = .38
	routeCode.TextXAlignment = Enum.TextXAlignment.Left
	routeCode.ZIndex = 101
	routeCode.Parent = group
	local logo = Instance.new("ImageLabel")
	logo.Name = "Logo"
	logo.AnchorPoint = Vector2.new(0.5, 0.5)
	logo.BackgroundTransparency = 1
	logo.BorderSizePixel = 0
	logo.Position = UDim2.fromScale(0.5, 0.44)
	logo.Size = UDim2.fromOffset(96, 96)
	logo.Image = "rbxassetid://132136572752114"
	logo.ScaleType = Enum.ScaleType.Fit
	logo.ZIndex = 101
	logo.Parent = group
	local scale = Instance.new("UIScale")
	scale.Name = "LaunchScale"
	scale.Scale = UIMotionService.IsReduced() and 1 or 0.9
	scale.Parent = logo
	UIMotionService.Tween(scale, "entrance", {Scale = 1}, "Emphasis")
	local title = Instance.new("TextLabel")
	title.AnchorPoint = Vector2.new(0.5, 0)
	title.BackgroundTransparency = 1
	title.Position = UDim2.fromScale(0.5, 0.515)
	title.Size = UDim2.fromOffset(320, 28)
	title.Text = "VOLTRA NEXUS"
	title.TextColor3 = Theme.Colors.White
	title.TextSize = 20
	title.Font = Theme.Fonts.Display
	title.ZIndex = 101
	title.Parent = group
	local status = Instance.new("TextLabel")
	status.Name = "Status"
	status.AnchorPoint = Vector2.new(0.5, 0)
	status.BackgroundTransparency = 1
	status.Position = UDim2.fromScale(0.5, 0.55)
	status.Size = UDim2.fromOffset(360, 28)
	status.Text = statusText or "CONNECTING TO VOLTRA SERVICES"
	status.TextColor3 = Theme.Colors.Muted
	status.TextSize = Theme.Type.Caption
	status.Font = Theme.Fonts.Strong
	status.ZIndex = 101
	status.Parent = group
	local bar = Instance.new("Frame")
	bar.AnchorPoint = Vector2.new(0.5, 0)
	bar.BackgroundColor3 = Theme.Colors.Gunmetal
	bar.BorderSizePixel = 0
	bar.Position = UDim2.fromScale(0.5, 0.59)
	bar.Size = UDim2.fromOffset(220, 3)
	bar.ZIndex = 101
	bar.Parent = group
	local fill = Instance.new("Frame")
	fill.Name = "Fill"
	fill.BackgroundColor3 = Theme.Colors.Electric
	fill.BorderSizePixel = 0
	fill.Size = UDim2.fromScale(0.18, 1)
	fill.ZIndex = 102
	fill.Parent = bar
	if not UIMotionService.IsReduced() then
		UIMotionService.StartAmbient(fill, "loading", function()
			local tween = UIMotionService.Tween(fill, "loading", {Position = UDim2.fromScale(0.82, 0)}, TweenInfo.new(1.6, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true))
			return function() if tween then tween:Cancel() end end
		end)
	end
	task.delay(1.7, function()
		if group.Parent and group:GetAttribute("VTRLoadingCompleting") ~= true then
			LoadingScreen.complete(group)
		end
	end)
	return group
end

function LoadingScreen.setStatus(group: Frame, value: string)
	local status = group:FindFirstChild("Status")
	if status and status:IsA("TextLabel") then status.Text = string.upper(value) end
end

function LoadingScreen.complete(group: Frame, callback: (() -> ())?)
	if not group.Parent then
		if callback then callback() end
		return
	end
	if group:GetAttribute("VTRLoadingCompleting") == true then
		if callback then task.delay(.25, callback) end
		return
	end
	group:SetAttribute("VTRLoadingCompleting", true)
	UIMotionService.CancelAll(group)
	UIMotionService.Tween(group, "exit", {BackgroundTransparency = 1}, "Page", function()
		if group.Parent then group:Destroy() end
		if callback then callback() end
	end)
	local logo = group:FindFirstChild("Logo")
	if logo and logo:IsA("ImageLabel") then UIMotionService.Tween(logo, "exit", {ImageTransparency = 1}, "Page") end
	local status = group:FindFirstChild("Status")
	if status and status:IsA("TextLabel") then UIMotionService.Tween(status, "exit", {TextTransparency = 1}, "Page") end
end

return LoadingScreen

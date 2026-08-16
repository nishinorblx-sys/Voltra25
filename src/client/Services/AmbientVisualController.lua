--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Theme = require(ReplicatedStorage.VTR.Shared.Theme)
local Config = require(ReplicatedStorage.VTR.Shared.NexusUIConfig)
local UIMotionService = require(script.Parent.UIMotionService)
local Telemetry = require(script.Parent.Parent.Components.NexusTelemetry)

local AmbientVisualController = {}
AmbientVisualController.__index = AmbientVisualController

local function routeRoot(instance: Instance): Instance
	local current = instance
	while current.Parent and current.Name ~= "Root" do current = current.Parent end
	return current
end

local function hash(value: string): number
	local result = 0
	for index = 1, #value do result = (result * 31 + string.byte(value, index)) % 997 end
	return result
end

function AmbientVisualController.new(parent: Instance)
	local self = setmetatable({}, AmbientVisualController)
	local holder = Instance.new("Frame")
	holder.Name = "BackgroundEnergy"
	holder.BackgroundColor3 = Theme.Colors.Black
	holder.BorderSizePixel = 0
	holder.Size = UDim2.fromScale(1, 1)
	holder.ClipsDescendants = true
	holder:SetAttribute("VTRAmbientController", true)
	holder.Parent = parent
	self.Root = holder
	self.ParentRoot = routeRoot(parent)
	self.Nodes = {}
	self.Lines = {}
	self.Route = "Play"
	local wash = Instance.new("Frame")
	wash.Name = "EmeraldWash"
	wash.BackgroundColor3 = Theme.Colors.DeepEmerald
	wash.BackgroundTransparency = .44
	wash.BorderSizePixel = 0
	wash.Position = UDim2.fromScale(.36, -.18)
	wash.Rotation = -12
	wash.Size = UDim2.fromScale(.92, 1.4)
	wash.Parent = holder
	local gradient = Instance.new("UIGradient")
	gradient.Color = ColorSequence.new({ColorSequenceKeypoint.new(0, Theme.Colors.Black), ColorSequenceKeypoint.new(.52, Theme.Colors.DeepEmerald), ColorSequenceKeypoint.new(1, Theme.Colors.Carbon)})
	gradient.Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, .28), NumberSequenceKeypoint.new(.56, .58), NumberSequenceKeypoint.new(1, .08)})
	gradient.Rotation = 18
	gradient.Parent = wash
	for index = 1, Theme.Nexus.MaxTelemetryLines do
		local line = Telemetry.TelemetryLine(Theme.Colors.DiagnosticCyan)
		line.Name = "RouteVector" .. tostring(index)
		line.AnchorPoint = Vector2.new(.5, .5)
		line.Position = UDim2.fromScale(.15 + index * .13, .16 + (index % 3) * .27)
		line.Rotation = -24 + index * 7
		line.Size = UDim2.fromScale(.3 + (index % 2) * .18, 0)
		line.BackgroundTransparency = .88
		line.Parent = holder
		table.insert(self.Lines, line)
	end
	for index = 1, Theme.Nexus.MaxAmbientNodes do
		local node = Telemetry.PulseNode(index % 3 == 0 and Theme.Colors.DiagnosticCyan or Theme.Colors.SignalGreen)
		node.Name = "FormationNode" .. tostring(index)
		node.Position = UDim2.fromScale(.12 + (index % 4) * .23, .18 + math.floor((index - 1) / 4) * .55)
		node.BackgroundTransparency = .58
		node.Parent = holder
		table.insert(self.Nodes, node)
	end
	local orbit = Telemetry.OrbitIndicator(Theme.Colors.DiagnosticCyan)
	orbit.Name = "FootballDataOrbit"
	orbit.AnchorPoint = Vector2.new(.5, .5)
	orbit.Position = UDim2.fromScale(.78, .68)
	orbit.Size = UDim2.fromOffset(180, 180)
	orbit.Parent = holder
	self.Orbit = orbit
	local scan = Telemetry.ScanSweep(Theme.Colors.DiagnosticCyan)
	scan.Position = UDim2.fromScale(0, .12)
	scan.BackgroundTransparency = .82
	scan.Parent = holder
	self.Scan = scan
	local code = Instance.new("TextLabel")
	code.Name = "RouteCode"
	code.AnchorPoint = Vector2.new(1, 1)
	code.BackgroundTransparency = 1
	code.Position = UDim2.fromScale(.975, .965)
	code.Size = UDim2.fromOffset(260, 36)
	code.Text = "MATCH//READY"
	code.TextColor3 = Theme.Colors.DiagnosticCyan
	code.TextSize = Theme.Type.Caption
	code.Font = Theme.Fonts.Strong
	code.TextTransparency = .72
	code.TextXAlignment = Enum.TextXAlignment.Right
	code.Parent = holder
	self.Code = code
	self.RouteConnection = self.ParentRoot:GetAttributeChangedSignal("VTRActiveRoute"):Connect(function()
		self:SetRoute(tostring(self.ParentRoot:GetAttribute("VTRActiveRoute") or "Play"))
	end)
	holder.Destroying:Connect(function()
		self:_stop()
		if self.RouteConnection then self.RouteConnection:Disconnect() end
		if self.VisibilityConnection then self.VisibilityConnection:Disconnect() end
		if self.MotionConnection then self.MotionConnection:Disconnect() end
	end)
	self:SetRoute(tostring(self.ParentRoot:GetAttribute("VTRActiveRoute") or "Play"))
	self.VisibilityConnection = holder:GetPropertyChangedSignal("Visible"):Connect(function()
		if holder.Visible then self:_start() else self:_stop() end
	end)
	self.MotionConnection = workspace:GetAttributeChangedSignal("VTRReducedMotion"):Connect(function()
		if workspace:GetAttribute("VTRReducedMotion") == true then self:_stop() else self:_start() end
	end)
	self:_start()
	return self
end

function AmbientVisualController:SetRoute(route: string)
	self.Route = route
	local motifs: any = Config.RouteMotifs
	local colors: any = Theme.Colors
	local motif = motifs[route] or motifs.Play
	local accent = colors[motif.Accent] or Theme.Colors.Electric
	self.Code.Text = motif.Code
	self.Code.TextColor3 = accent
	local routeHash = hash(route)
	for index, line in self.Lines do
		local x = .14 + ((routeHash + index * 71) % 70) / 100
		local y = .12 + ((routeHash + index * 43) % 74) / 100
		UIMotionService.Tween(line, "route", {Position = UDim2.fromScale(x, y), Rotation = -34 + ((routeHash + index * 19) % 68), BackgroundColor3 = accent, BackgroundTransparency = .9 - motif.Density * .12}, "Emphasis")
	end
	for index, node in self.Nodes do
		local x = .08 + ((routeHash + index * 29) % 84) / 100
		local y = .12 + ((routeHash + index * 53) % 76) / 100
		UIMotionService.Tween(node, "route", {Position = UDim2.fromScale(x, y), BackgroundColor3 = accent, BackgroundTransparency = .84 - motif.Density * .18}, "Emphasis")
	end
end

function AmbientVisualController:_start()
	if self.StopAmbient or not self.Root.Visible or workspace:GetAttribute("VTRReducedMotion") == true then return end
	self.StopAmbient = UIMotionService.StartAmbient(self.Root, "nexusAmbient", function(alive)
		if not alive() then return function() end end
		local tweens = {}
		local scanTween = TweenService:Create(self.Scan, TweenInfo.new(Theme.Animation.Ambient, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), {Position = UDim2.fromScale(0, .9)})
		table.insert(tweens, scanTween)
		local orbitTween = TweenService:Create(self.Orbit, TweenInfo.new(Theme.Animation.Ambient * 1.5, Enum.EasingStyle.Linear, Enum.EasingDirection.InOut, -1), {Rotation = 360})
		table.insert(tweens, orbitTween)
		for index, node in self.Nodes do
			local tween = TweenService:Create(node, TweenInfo.new(3 + index * .22, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), {BackgroundTransparency = index % 2 == 0 and .68 or .82})
			table.insert(tweens, tween)
		end
		for _, tween in tweens do tween:Play() end
		return function()
			for _, tween in tweens do tween:Cancel() end
		end
	end)
end

function AmbientVisualController:_stop()
	if not self.StopAmbient then return end
	local stop = self.StopAmbient
	self.StopAmbient = nil
	stop()
end

return AmbientVisualController

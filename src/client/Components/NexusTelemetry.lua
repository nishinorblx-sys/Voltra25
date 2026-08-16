--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Theme = require(ReplicatedStorage.VTR.Shared.Theme)

local Telemetry = {}

local function frame(name: string, color: Color3, size: UDim2?): Frame
	local value = Instance.new("Frame")
	value.Name = name
	value.BackgroundColor3 = color
	value.BorderSizePixel = 0
	value.Size = size or UDim2.fromScale(1, 1)
	return value
end

function Telemetry.DataRail(accent: Color3?): Frame
	local value = frame("DataRail", accent or Theme.Colors.Electric, UDim2.new(0, 3, 1, 0))
	value:SetAttribute("VTRTelemetry", true)
	return value
end

function Telemetry.DiagonalRibbon(accent: Color3?): Frame
	local value = frame("DiagonalRibbon", accent or Theme.Colors.SignalGreen, UDim2.new(1, 0, 0, 9))
	value.Rotation = -4
	value.BackgroundTransparency = 0.18
	return value
end

function Telemetry.TelemetryLine(accent: Color3?): Frame
	local value = frame("TelemetryLine", accent or Theme.Colors.DiagnosticCyan, UDim2.new(1, 0, 0, 1))
	value.BackgroundTransparency = 0.56
	return value
end

function Telemetry.ScanSweep(accent: Color3?): Frame
	local value = frame("ScanSweep", accent or Theme.Colors.DiagnosticCyan, UDim2.new(1, 0, 0, 2))
	value.BackgroundTransparency = 0.36
	local gradient = Instance.new("UIGradient")
	gradient.Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(.5, 0), NumberSequenceKeypoint.new(1, 1)})
	gradient.Parent = value
	return value
end

function Telemetry.HolographicDivider(accent: Color3?): Frame
	local value = Telemetry.TelemetryLine(accent)
	value.Name = "HolographicDivider"
	local node = frame("Node", accent or Theme.Colors.DiagnosticCyan, UDim2.fromOffset(6, 6))
	node.AnchorPoint = Vector2.new(.5, .5)
	node.Position = UDim2.fromScale(.12, .5)
	node.Parent = value
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(1, 0)
	corner.Parent = node
	return value
end

function Telemetry.PulseNode(accent: Color3?): Frame
	local value = frame("PulseNode", accent or Theme.Colors.SignalGreen, UDim2.fromOffset(9, 9))
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(1, 0)
	corner.Parent = value
	local stroke = Instance.new("UIStroke")
	stroke.Color = value.BackgroundColor3
	stroke.Transparency = 0.38
	stroke.Thickness = 2
	stroke.Parent = value
	return value
end

function Telemetry.OrbitIndicator(accent: Color3?): Frame
	local value = Instance.new("Frame")
	value.Name = "OrbitIndicator"
	value.BackgroundTransparency = 1
	value.Size = UDim2.fromOffset(26, 26)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(1, 0)
	corner.Parent = value
	local stroke = Instance.new("UIStroke")
	stroke.Color = accent or Theme.Colors.DiagnosticCyan
	stroke.Transparency = 0.34
	stroke.Thickness = 1
	stroke.Parent = value
	local node = Telemetry.PulseNode(accent)
	node.AnchorPoint = Vector2.new(.5, .5)
	node.Position = UDim2.fromScale(.5, 0)
	node.Size = UDim2.fromOffset(5, 5)
	node.Parent = value
	return value
end

return Telemetry

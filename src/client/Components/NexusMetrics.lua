--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Theme = require(ReplicatedStorage.VTR.Shared.Theme)
local Surface = require(script.Parent.NexusSurface)
local PortraitService = require(script.Parent.Parent.Services.PlayerPortraitService)

local Metrics = {}

local function label(parent: Instance, text: string, size: number, color: Color3, font: Enum.Font): TextLabel
	local value = Instance.new("TextLabel")
	value.BackgroundTransparency = 1
	value.Size = UDim2.fromScale(1, 1)
	value.Text = text
	value.TextColor3 = color
	value.TextSize = size
	value.Font = font
	value.TextXAlignment = Enum.TextXAlignment.Center
	value.TextYAlignment = Enum.TextYAlignment.Center
	value.Parent = parent
	return value
end

function Metrics.CircularMetric(value: number, caption: string, accent: Color3?): Frame
	local root = Instance.new("Frame")
	root.Name = "CircularMetric"
	root.BackgroundTransparency = 1
	root.Size = UDim2.fromOffset(84, 84)
	local ring = Instance.new("Frame")
	ring.AnchorPoint = Vector2.new(.5, .5)
	ring.BackgroundTransparency = 1
	ring.Position = UDim2.fromScale(.5, .42)
	ring.Size = UDim2.fromOffset(58, 58)
	ring.Parent = root
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(1, 0)
	corner.Parent = ring
	local stroke = Instance.new("UIStroke")
	stroke.Color = accent or Theme.Colors.SignalGreen
	stroke.Thickness = 3
	stroke.Transparency = 0.18 + (1 - math.clamp(value, 0, 1)) * 0.5
	stroke.Parent = ring
	label(ring, tostring(math.floor(value * 100 + .5)), Theme.Type.Section, Theme.Colors.White, Theme.Fonts.Display)
	local captionLabel = label(root, string.upper(caption), Theme.Type.Micro, Theme.Colors.Muted, Theme.Fonts.Strong)
	captionLabel.Position = UDim2.new(0, 0, 1, -18)
	captionLabel.Size = UDim2.new(1, 0, 0, 16)
	return root
end

function Metrics.SegmentedMetricRing(value: number, segments: number, accent: Color3?): Frame
	local root = Instance.new("Frame")
	root.Name = "SegmentedMetricRing"
	root.BackgroundTransparency = 1
	root.Size = UDim2.fromOffset(86, 86)
	for index = 1, segments do
		local segment = Instance.new("Frame")
		segment.AnchorPoint = Vector2.new(.5, 1)
		segment.BackgroundColor3 = index / segments <= value and (accent or Theme.Colors.Electric) or Theme.Colors.Border
		segment.BorderSizePixel = 0
		segment.Position = UDim2.fromScale(.5, .5)
		segment.Rotation = (index - 1) * (360 / segments)
		segment.Size = UDim2.fromOffset(3, 12)
		segment.Parent = root
	end
	return root
end

function Metrics.IconMetric(icon: string, value: string, caption: string, accent: Color3?): Frame
	local root = Surface.HexDataCell({Name = "IconMetric", Size = UDim2.fromOffset(132, 56), Accent = accent})
	local iconLabel = label(root, icon, Theme.Type.Section, accent or Theme.Colors.Electric, Theme.Fonts.Display)
	iconLabel.Position = UDim2.fromOffset(8, 7)
	iconLabel.Size = UDim2.fromOffset(34, 40)
	local valueLabel = label(root, value, Theme.Type.Section, Theme.Colors.White, Theme.Fonts.Display)
	valueLabel.Position = UDim2.fromOffset(46, 6)
	valueLabel.Size = UDim2.new(1, -54, 0, 24)
	valueLabel.TextXAlignment = Enum.TextXAlignment.Left
	local captionLabel = label(root, string.upper(caption), Theme.Type.Micro, Theme.Colors.Muted, Theme.Fonts.Strong)
	captionLabel.Position = UDim2.fromOffset(46, 29)
	captionLabel.Size = UDim2.new(1, -54, 0, 18)
	captionLabel.TextXAlignment = Enum.TextXAlignment.Left
	return root
end

function Metrics.StatusChip(textValue: string, kind: string?, zIndex: number?): Frame
	local color = kind == "Critical" and Theme.Colors.Critical or kind == "Info" and Theme.Colors.DiagnosticCyan or kind == "Warning" and Theme.Colors.Warning or Theme.Colors.SignalGreen
	local root = Surface.HexDataCell({Name = "StatusChip", Size = UDim2.fromOffset(116, 26), Accent = color, Transparency = .2, ZIndex = zIndex})
	local value = label(root, string.upper(textValue), Theme.Type.Micro, color, Theme.Fonts.Strong)
	value.ZIndex = root.ZIndex + 1
	return root
end

function Metrics.PortraitChip(parent: Instance, data: any, size: UDim2?): Frame
	local root = Surface.HexDataCell({Name = "PortraitChip", Size = size or UDim2.fromOffset(64, 64), Accent = Theme.Colors.SignalGreen})
	root.Parent = parent
	local portrait = PortraitService.new(root, data, UDim2.fromScale(1, 1), false)
	portrait.BackgroundTransparency = 1
	return root
end

function Metrics.ViewportPortrait(parent: Instance, data: any, size: UDim2?, interactive: boolean?): ViewportFrame
	local portrait = PortraitService.new(parent, data, size or UDim2.fromScale(1, 1), interactive == true)
	portrait.Name = "ViewportPortrait"
	portrait:SetAttribute("VTRNexusPortrait", true)
	return portrait
end

return Metrics

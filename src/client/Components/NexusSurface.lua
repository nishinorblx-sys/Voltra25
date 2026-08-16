--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Theme = require(ReplicatedStorage.VTR.Shared.Theme)

local NexusSurface = {}

export type SurfaceProps = {
	Name: string?,
	Size: UDim2?,
	Position: UDim2?,
	Color: Color3?,
	Accent: Color3?,
	Transparency: number?,
	ZIndex: number?,
	ClipsDescendants: boolean?,
}

local function base(props: SurfaceProps?): Frame
	props = props or {}
	local frame = Instance.new("Frame")
	frame.Name = props.Name or "NexusSurface"
	frame.BackgroundColor3 = props.Color or Theme.Colors.Graphite
	frame.BackgroundTransparency = props.Transparency or 0.08
	frame.BorderSizePixel = 0
	frame.Position = props.Position or UDim2.new()
	frame.Size = props.Size or UDim2.fromScale(1, 1)
	frame.ClipsDescendants = props.ClipsDescendants ~= false
	frame.ZIndex = props.ZIndex or 1
	frame:SetAttribute("VTRNexusSurface", true)
	return frame
end

local function stroke(frame: GuiObject, accent: Color3, transparency: number?): UIStroke
	local value = Instance.new("UIStroke")
	value.Name = "NexusEdge"
	value.Color = accent
	value.Transparency = transparency or 0.46
	value.Thickness = 1
	value.Parent = frame
	return value
end

local function corner(frame: GuiObject, radius: number)
	local value = Instance.new("UICorner")
	value.CornerRadius = UDim.new(0, radius)
	value.Parent = frame
end

function NexusSurface.CutCornerSurface(props: SurfaceProps?): Frame
	props = props or {}
	local frame = base(props)
	local accent = props.Accent or Theme.Colors.Electric
	stroke(frame, accent, 0.44)
	local cut = Instance.new("Frame")
	cut.Name = "CutCorner"
	cut.AnchorPoint = Vector2.new(1, 0)
	cut.BackgroundColor3 = accent
	cut.BorderSizePixel = 0
	cut.Position = UDim2.fromScale(1, 0)
	cut.Rotation = 45
	cut.Size = UDim2.fromOffset(Theme.Nexus.CutSize * 2, Theme.Nexus.CutSize * 2)
	cut.ZIndex = frame.ZIndex + 1
	cut.Parent = frame
	local rail = Instance.new("Frame")
	rail.Name = "DataRail"
	rail.BackgroundColor3 = accent
	rail.BorderSizePixel = 0
	rail.Size = UDim2.new(0, 3, 1, 0)
	rail.ZIndex = frame.ZIndex + 1
	rail.Parent = frame
	return frame
end

function NexusSurface.PrismSurface(props: SurfaceProps?): Frame
	props = props or {}
	local frame = base(props)
	corner(frame, Theme.Radius.Medium)
	stroke(frame, props.Accent or Theme.Colors.Electric, 0.6)
	local gradient = Instance.new("UIGradient")
	gradient.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, props.Color or Theme.Colors.RaisedEmerald),
		ColorSequenceKeypoint.new(0.66, Theme.Colors.Carbon),
		ColorSequenceKeypoint.new(1, Theme.Colors.DeepEmerald),
	})
	gradient.Rotation = 18
	gradient.Parent = frame
	return frame
end

function NexusSurface.GlassTelemetrySurface(props: SurfaceProps?): CanvasGroup
	props = props or {}
	local frame = Instance.new("CanvasGroup")
	frame.Name = props.Name or "GlassTelemetrySurface"
	frame.BackgroundColor3 = props.Color or Theme.Colors.Carbon
	frame.BackgroundTransparency = props.Transparency or 0.18
	frame.BorderSizePixel = 0
	frame.Position = props.Position or UDim2.new()
	frame.Size = props.Size or UDim2.fromScale(1, 1)
	frame.ClipsDescendants = props.ClipsDescendants ~= false
	frame.ZIndex = props.ZIndex or 1
	frame:SetAttribute("VTRNexusSurface", true)
	corner(frame, Theme.Radius.Medium)
	stroke(frame, props.Accent or Theme.Colors.DiagnosticCyan, 0.68)
	return frame
end

function NexusSurface.TicketSurface(props: SurfaceProps?): Frame
	props = props or {}
	local frame = NexusSurface.CutCornerSurface(props)
	frame.Name = props.Name or "TicketSurface"
	local perforation = Instance.new("Frame")
	perforation.Name = "Perforation"
	perforation.BackgroundColor3 = props.Accent or Theme.Colors.Electric
	perforation.BackgroundTransparency = 0.52
	perforation.BorderSizePixel = 0
	perforation.Position = UDim2.new(0, 18, 1, -8)
	perforation.Size = UDim2.new(1, -36, 0, 1)
	perforation.ZIndex = frame.ZIndex + 1
	perforation.Parent = frame
	return frame
end

function NexusSurface.HexDataCell(props: SurfaceProps?): Frame
	props = props or {}
	local frame = base(props)
	frame.Name = props.Name or "HexDataCell"
	corner(frame, Theme.Radius.Small)
	stroke(frame, props.Accent or Theme.Colors.SignalGreen, 0.62)
	frame:SetAttribute("VTRDataCell", true)
	return frame
end

function NexusSurface.DossierCard(props: SurfaceProps?): Frame
	props = props or {}
	local frame = NexusSurface.PrismSurface(props)
	frame.Name = props.Name or "DossierCard"
	local index = Instance.new("TextLabel")
	index.Name = "DossierIndex"
	index.BackgroundTransparency = 1
	index.Position = UDim2.fromOffset(12, 8)
	index.Size = UDim2.fromOffset(74, 16)
	index.Text = "DOSSIER//01"
	index.TextColor3 = props.Accent or Theme.Colors.DiagnosticCyan
	index.TextSize = Theme.Type.Micro
	index.Font = Theme.Fonts.Strong
	index.TextXAlignment = Enum.TextXAlignment.Left
	index.ZIndex = frame.ZIndex + 1
	index.Parent = frame
	return frame
end

return NexusSurface

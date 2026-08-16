--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Theme = require(ReplicatedStorage.VTR.Shared.Theme)
local Button = require(script.Parent.Button)
local NexusSurface = require(script.Parent.NexusSurface)
local NexusMetrics = require(script.Parent.NexusMetrics)

local ErrorState = {}

function ErrorState.new(parent: Instance, message: string, retry: () -> ()): Frame
	local frame = Instance.new("Frame")
	frame.Name = "ErrorState"
	frame.BackgroundColor3 = Theme.Colors.Black
	frame.BorderSizePixel = 0
	frame.Size = UDim2.fromScale(1, 1)
	frame.ZIndex = 100
	frame.Parent = parent
	local panel = NexusSurface.CutCornerSurface({Name = "RecoveryConsole", Size = UDim2.new(.72, 0, .42, 0), Accent = Theme.Colors.Critical, ZIndex = 101})
	panel.AnchorPoint = Vector2.new(.5, .5)
	panel.Position = UDim2.fromScale(.5, .5)
	panel.ZIndex = 101
	panel.Parent = frame
	local panelConstraint = Instance.new("UISizeConstraint")
	panelConstraint.MinSize = Vector2.new(300, 260)
	panelConstraint.MaxSize = Vector2.new(760, 380)
	panelConstraint.Parent = panel
	local status = NexusMetrics.StatusChip("LINK FAILURE", "Critical", 102)
	status.Position = UDim2.fromOffset(24, 24)
	status.ZIndex = 102
	status.Parent = panel
	local title = Instance.new("TextLabel")
	title.BackgroundTransparency = 1
	title.Position = UDim2.fromOffset(24, 64)
	title.Size = UDim2.new(1, -48, 0, 50)
	title.Text = "CONNECTION INTERRUPTED"
	title.TextColor3 = Theme.Colors.White
	title.TextSize = 25
	title.Font = Theme.Fonts.Display
	title.TextXAlignment = Enum.TextXAlignment.Left
	title.ZIndex = 102
	title.Parent = panel
	local copy = title:Clone()
	copy.Position = UDim2.fromOffset(24, 122)
	copy.Size = UDim2.new(1, -48, 0, 62)
	copy.Text = message
	copy.TextColor3 = Theme.Colors.Muted
	copy.TextSize = 10
	copy.Font = Theme.Fonts.Body
	copy.TextWrapped = true
	copy.Parent = panel
	local button = Button.new({ Text = "RETRY CONNECTION", Variant = "Primary", OnActivated = retry })
	button.Position = UDim2.fromOffset(24, 204)
	button.ZIndex = 102
	button.Parent = panel
	return frame
end

return ErrorState

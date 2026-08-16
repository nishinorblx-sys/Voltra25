--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Theme = require(ReplicatedStorage.VTR.Shared.Theme)

local LiveTicker = {}

function LiveTicker.new(items: {string}?): Frame
	local root = Instance.new("Frame")
	root.Name = "LiveTicker"
	root.BackgroundColor3 = Theme.Colors.Carbon
	root.BackgroundTransparency = .08
	root.BorderSizePixel = 0
	root.ClipsDescendants = true
	root.Size = UDim2.new(1, 0, 0, 28)
	local live = Instance.new("TextLabel")
	live.Name = "LiveNode"
	live.BackgroundColor3 = Theme.Colors.Electric
	live.BorderSizePixel = 0
	live.Size = UDim2.fromOffset(58, 28)
	live.Text = "LIVE"
	live.TextColor3 = Theme.Colors.Black
	live.TextSize = Theme.Type.Micro
	live.Font = Theme.Fonts.Display
	live.Parent = root
	local copy = Instance.new("TextLabel")
	copy.Name = "TickerCopy"
	copy.BackgroundTransparency = 1
	copy.Position = UDim2.fromOffset(70, 0)
	copy.Size = UDim2.new(1, -78, 1, 0)
	copy.Text = table.concat(items or {"SYSTEM ONLINE", "MATCH NETWORK READY", "CLUB DATA SYNCHRONISED"}, "   //   ")
	copy.TextColor3 = Theme.Colors.Silver
	copy.TextSize = Theme.Type.Micro
	copy.Font = Theme.Fonts.Strong
	copy.TextXAlignment = Enum.TextXAlignment.Left
	copy.TextTruncate = Enum.TextTruncate.AtEnd
	copy.Parent = root
	return root
end

return LiveTicker

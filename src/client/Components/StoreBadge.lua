--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Theme = require(ReplicatedStorage.VTR.Shared.Theme)

local Badge = {}

function Badge.new(label: string, accent: Color3?): TextLabel
	local item = Instance.new("TextLabel")
	item.Name = "StoreBadge"
	item.BackgroundColor3 = accent or Theme.Colors.Electric
	item.BackgroundTransparency = 0.1
	item.BorderSizePixel = 0
	item.Size = UDim2.fromOffset(118, 24)
	item.Text = string.upper(label)
	item.TextColor3 = Theme.Colors.Black
	item.TextSize = 9
	item.Font = Theme.Fonts.Strong
	item.TextWrapped = true
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, Theme.Radius.Small)
	corner.Parent = item
	local stroke = Instance.new("UIStroke")
	stroke.Color = Theme.Colors.White
	stroke.Transparency = 0.82
	stroke.Parent = item
	local constraint = Instance.new("UITextSizeConstraint")
	constraint.MinTextSize = 7
	constraint.MaxTextSize = 9
	constraint.Parent = item
	return item
end

return Badge

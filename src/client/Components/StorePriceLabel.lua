--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Theme = require(ReplicatedStorage.VTR.Shared.Theme)

local PriceLabel = {}

function PriceLabel.new(offer: any): TextLabel
	local label = Instance.new("TextLabel")
	label.Name = "StorePriceLabel"
	label.BackgroundTransparency = 1
	label.Size = UDim2.new(1, 0, 0, 22)
	label.Text = offer and tostring(offer.LocalizedPriceText or "ROBUX CHECKOUT") or "ROBUX CHECKOUT"
	label.TextColor3 = offer and offer.PriceLoaded == true and Theme.Colors.White or Theme.Colors.Muted
	label.TextSize = 12
	label.Font = Theme.Fonts.Strong
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.TextWrapped = true
	local constraint = Instance.new("UITextSizeConstraint")
	constraint.MinTextSize = 8
	constraint.MaxTextSize = 12
	constraint.Parent = label
	return label
end

function PriceLabel.update(label: TextLabel?, offer: any)
	if not label then return end
	label.Text = tostring(offer and offer.LocalizedPriceText or "ROBUX CHECKOUT")
	label.TextColor3 = offer and offer.PriceLoaded == true and Theme.Colors.White or Theme.Colors.Muted
end

return PriceLabel

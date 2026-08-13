--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Theme = require(ReplicatedStorage.VTR.Shared.Theme)
local AnimatedNumber = require(script.Parent.AnimatedNumber)

local CurrencyBar = {}

local function keyFor(currency: any, index: number): string
	return tostring(currency.Key or currency.Id or currency.Icon or index):gsub("%W", "")
end

function CurrencyBar.new(currencies: {any}): Frame
	local frame = Instance.new("Frame")
	frame.Name = "CurrencyBar"
	frame.BackgroundTransparency = 1
	frame.AutomaticSize = Enum.AutomaticSize.X
	frame.Size = UDim2.fromOffset(0, 44)
	local layout = Instance.new("UIListLayout")
	layout.FillDirection = Enum.FillDirection.Horizontal
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Right
	layout.VerticalAlignment = Enum.VerticalAlignment.Center
	layout.Padding = UDim.new(0, 18)
	layout.Parent = frame
	for index, currency in currencies do
		local holder = Instance.new("Frame")
		holder.Name = "Currency_" .. keyFor(currency, index)
		holder.AutomaticSize = Enum.AutomaticSize.X
		holder.BackgroundTransparency = 1
		holder.Size = UDim2.fromOffset(0, 44)
		holder.LayoutOrder = index
		holder.Parent = frame
		local row = Instance.new("UIListLayout")
		row.FillDirection = Enum.FillDirection.Horizontal
		row.VerticalAlignment = Enum.VerticalAlignment.Center
		row.Padding = UDim.new(0, 6)
		row.Parent = holder
		local prefix = tostring(currency.Icon or "")
		if currency.IconImage then
			local icon = Instance.new("ImageLabel")
			icon.Name = "Icon"
			icon.BackgroundTransparency = 1
			icon.Image = tostring(currency.IconImage)
			icon.ScaleType = Enum.ScaleType.Fit
			icon.Size = UDim2.fromOffset(22, 22)
			icon.Parent = holder
			prefix = ""
		end
		local label = Instance.new("TextLabel")
		label.Name = "Value"
		label.AutomaticSize = Enum.AutomaticSize.X
		label.BackgroundTransparency = 1
		label.Size = UDim2.fromOffset(0, 44)
		label.TextColor3 = currency.Color or Theme.Colors.Silver
		label.TextSize = 11
		label.Font = Theme.Fonts.Strong
		label.TextScaled = true
		local constraint = Instance.new("UITextSizeConstraint")
		constraint.MinTextSize = 9
		constraint.MaxTextSize = 12
		constraint.Parent = label
		label.Parent = holder
		label:SetAttribute("VTRCurrencyPrefix", prefix ~= "" and (prefix .. "  ") or "")
		AnimatedNumber.play(label, tonumber(currency.Value) or 0, {Prefix = label:GetAttribute("VTRCurrencyPrefix")})
	end
	return frame
end

function CurrencyBar.update(frame: Frame, currencies: {any}, animate: boolean?)
	for index, currency in currencies do
		local holder = frame:FindFirstChild("Currency_" .. keyFor(currency, index))
		local label = holder and holder:FindFirstChild("Value")
		if label and label:IsA("TextLabel") then
			local prefix = tostring(label:GetAttribute("VTRCurrencyPrefix") or "")
			AnimatedNumber.play(label, tonumber(currency.Value) or 0, {
				Prefix = prefix,
				Duration = animate == false and 0 or Theme.Animation.Standard,
			})
		end
	end
end

return CurrencyBar

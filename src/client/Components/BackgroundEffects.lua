--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Theme = require(ReplicatedStorage.VTR.Shared.Theme)

local BackgroundEffects = {}

function BackgroundEffects.new(parent: Instance): Frame
	local holder = Instance.new("Frame")
	holder.Name = "BackgroundEnergy"
	holder.BackgroundTransparency = 1
	holder.Size = UDim2.fromScale(1, 1)
	holder.ClipsDescendants = true
	holder.Parent = parent
	local shapes = {
		{UDim2.fromScale(0.72, 0.18), UDim2.fromScale(0.48, 0.08), -19, 0.9},
		{UDim2.fromScale(0.78, 0.58), UDim2.fromScale(0.58, 0.035), -19, 0.93},
		{UDim2.fromScale(0.34, 0.82), UDim2.fromScale(0.3, 0.025), 16, 0.95},
	}
	for index, info in shapes do
		local shape = Instance.new("Frame")
		shape.Name = "EnergyShape" .. index
		shape.AnchorPoint = Vector2.new(0.5, 0.5)
		shape.BackgroundColor3 = Theme.Colors.Electric
		shape.BackgroundTransparency = info[4]
		shape.BorderSizePixel = 0
		shape.Position = info[1]
		shape.Size = info[2]
		shape.Rotation = info[3]
		shape.Parent = holder
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(1, 0)
		corner.Parent = shape
	end
	return holder
end

return BackgroundEffects

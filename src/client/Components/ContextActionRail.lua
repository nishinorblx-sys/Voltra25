--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Theme = require(ReplicatedStorage.VTR.Shared.Theme)
local Button = require(script.Parent.Button)
local Surface = require(script.Parent.NexusSurface)
local ResponsiveLayoutService = require(script.Parent.Parent.Services.ResponsiveLayoutService)

local ContextActionRail = {}

export type Action = {Label: string, Primary: boolean?, Disabled: boolean?, OnActivated: (() -> ())?}

function ContextActionRail.new(title: string, actions: {Action}): Frame
	local root = Surface.GlassTelemetrySurface({Name = "ContextActionRail", Size = UDim2.new(1, 0, 0, 62), Accent = Theme.Colors.DiagnosticCyan})
	local titleLabel = Instance.new("TextLabel")
	titleLabel.BackgroundTransparency = 1
	titleLabel.Position = UDim2.fromOffset(16, 0)
	titleLabel.Size = UDim2.new(.3, -16, 1, 0)
	titleLabel.Text = string.upper(title)
	titleLabel.TextColor3 = Theme.Colors.DiagnosticCyan
	titleLabel.TextSize = Theme.Type.Caption
	titleLabel.Font = Theme.Fonts.Strong
	titleLabel.TextXAlignment = Enum.TextXAlignment.Left
	titleLabel.Parent = root
	local holder = Instance.new("ScrollingFrame")
	holder.BackgroundTransparency = 1
	holder.BorderSizePixel = 0
	holder.Position = UDim2.new(.3, 0, 0, 9)
	holder.Size = UDim2.new(.7, -12, 1, -18)
	holder.AutomaticCanvasSize = Enum.AutomaticSize.X
	holder.CanvasSize = UDim2.new()
	holder.ScrollingDirection = Enum.ScrollingDirection.X
	holder.ScrollBarThickness = 0
	holder.Parent = root
	local layout = Instance.new("UIListLayout")
	layout.FillDirection = Enum.FillDirection.Horizontal
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Right
	layout.Padding = UDim.new(0, 8)
	layout.Parent = holder
	for _, action in actions do
		local item = Button.new({Text = string.upper(action.Label), Variant = action.Primary and "Primary" or "Secondary", Size = UDim2.fromOffset(120, 44), OnActivated = action.OnActivated or function() end})
		item.Active = action.Disabled ~= true
		item.Selectable = action.Disabled ~= true
		item.TextTransparency = action.Disabled and .5 or 0
		item.Parent = holder
	end
	ResponsiveLayoutService.BindToRootAttributes(root, function(profile)
		if profile.IsNarrow then
			root.Size = UDim2.new(1, 0, 0, 104)
			titleLabel.Position = UDim2.fromOffset(12, 0)
			titleLabel.Size = UDim2.new(1, -24, 0, 34)
			holder.Position = UDim2.fromOffset(10, 36)
			holder.Size = UDim2.new(1, -20, 0, 58)
			layout.HorizontalAlignment = Enum.HorizontalAlignment.Left
		else
			root.Size = UDim2.new(1, 0, 0, 62)
			titleLabel.Position = UDim2.fromOffset(16, 0)
			titleLabel.Size = UDim2.new(.3, -16, 1, 0)
			holder.Position = UDim2.new(.3, 0, 0, 9)
			holder.Size = UDim2.new(.7, -12, 1, -18)
			layout.HorizontalAlignment = Enum.HorizontalAlignment.Right
		end
	end)
	return root
end

return ContextActionRail

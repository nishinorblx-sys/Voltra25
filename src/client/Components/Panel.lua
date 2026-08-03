--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Theme = require(ReplicatedStorage.VTR.Shared.Theme)
local UIMotionService = require(script.Parent.Parent.Services.UIMotionService)

local Panel = {}

export type Props = {
	Name: string?,
	Size: UDim2?,
	Position: UDim2?,
	Color: Color3?,
	ClipsDescendants: boolean?,
	Interactive: boolean?,
	Hoverable: boolean?,
	Selected: boolean?,
	Accent: Color3?,
	Entrance: string?,
	MotionDisabled: boolean?,
}

function Panel.new(props: Props?): Frame
	props = props or {}
	local frame = Instance.new("Frame")
	frame.Name = props.Name or "Panel"
	frame.BackgroundColor3 = props.Color or Theme.Colors.Graphite
	frame.BackgroundTransparency = 0.04
	frame.BorderSizePixel = 0
	frame.Size = props.Size or UDim2.fromScale(1, 1)
	frame.Position = props.Position or UDim2.new()
	frame.ClipsDescendants = if props.ClipsDescendants == nil then true else props.ClipsDescendants
	frame.Active = props.Interactive == true or props.Hoverable == true
	frame.Selectable = props.Interactive == true
	frame:SetAttribute("VTRPanelInteractive", props.Interactive == true)
	frame:SetAttribute("VTRPanelSelected", props.Selected == true)

	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, Theme.Radius.Large)
	corner.Parent = frame
	local stroke = Instance.new("UIStroke")
	stroke.Name = "PanelStroke"
	stroke.Color = props.Selected and (props.Accent or Theme.Colors.Electric) or Theme.Colors.Border
	stroke.Transparency = props.Selected and 0.18 or 0.12
	stroke.Thickness = 1
	stroke.Parent = frame

	if (props.Interactive == true or props.Hoverable == true) and props.MotionDisabled ~= true then
		local resting = frame.Position
		local function setHover(active: boolean)
			local selected = frame:GetAttribute("VTRPanelSelected") == true
			UIMotionService.Tween(frame, "position", {Position = active and resting - UDim2.fromOffset(0, 3) or resting}, "Hover")
			UIMotionService.Tween(stroke, "color", {
				Color = (active or selected) and (props.Accent or Theme.Colors.Electric) or Theme.Colors.Border,
				Transparency = active and 0.26 or selected and 0.18 or 0.12,
			}, "Hover")
		end
		frame.MouseEnter:Connect(function() setHover(true) end)
		frame.MouseLeave:Connect(function() setHover(false) end)
		frame.SelectionGained:Connect(function() setHover(true) end)
		frame.SelectionLost:Connect(function() setHover(false) end)
	end
	if props.Entrance and props.MotionDisabled ~= true then
		task.defer(function()
			if frame.Parent then UIMotionService.Enter(frame, props.Entrance) end
		end)
	end
	return frame
end

function Panel.setSelected(frame: Frame, selected: boolean, accent: Color3?)
	frame:SetAttribute("VTRPanelSelected", selected == true)
	local stroke = frame:FindFirstChild("PanelStroke")
	if stroke and stroke:IsA("UIStroke") then
		UIMotionService.Tween(stroke, "color", {
			Color = selected and (accent or Theme.Colors.Electric) or Theme.Colors.Border,
			Transparency = selected and 0.18 or 0.12,
		}, "Standard")
	end
end

return Panel

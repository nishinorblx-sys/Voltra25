--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Theme = require(ReplicatedStorage.VTR.Shared.Theme)
local UISoundService = require(script.Parent.Parent.Services.UISoundService)
local UIMotionService = require(script.Parent.Parent.Services.UIMotionService)

local C = Theme.Colors
local Button = {}

export type Props = {
	Text: string,
	Variant: string?,
	Size: UDim2?,
	OnActivated: (() -> ())?,
	RunImmediately: boolean?,
	Selected: boolean?,
	Disabled: boolean?,
	LoadingText: string?,
}

local function colors(instance: TextButton): (Color3, Color3, Color3, number)
	local primary = instance:GetAttribute("VTRPrimary") == true
	local danger = instance:GetAttribute("VTRDanger") == true
	local disabled = instance:GetAttribute("VTRDisabled") == true
	local selected = instance:GetAttribute("VTRSelected") == true
	local running = instance:GetAttribute("VTRActionRunning") == true or instance:GetAttribute("VTRLoading") == true
	local state = tostring(instance:GetAttribute("VTRVisualState") or "Idle")
	local background = primary and C.Electric or danger and C.Danger or C.Gunmetal
	local textColor = primary and C.Black or C.White
	local strokeColor = primary and C.Electric or danger and C.Danger or C.Border
	local strokeTransparency = primary and 0.3 or danger and 0.18 or 0
	if running and not disabled then
		background = primary and C.Neon or Color3.fromHex("263217")
		textColor = primary and C.Black or C.Electric
		strokeColor = C.Electric
		strokeTransparency = 0.04
	elseif selected and not primary then
		background = Color3.fromHex("273218")
		strokeColor = C.Electric
		strokeTransparency = 0.08
	elseif state == "Hover" or state == "Focus" then
		background = primary and C.Neon or danger and Color3.fromHex("FF606B") or C.Raised
		strokeColor = primary and C.Neon or danger and C.Danger or C.Electric
		strokeTransparency = primary and 0.16 or 0.2
	elseif state == "Pressed" then
		background = primary and C.Neon or danger and Color3.fromHex("D92E3D") or Color3.fromHex("20231D")
	elseif state == "Success" then
		background = C.Electric
		textColor = C.Black
		strokeColor = C.Electric
	elseif state == "Error" then
		background = C.Danger
		textColor = C.White
		strokeColor = C.Danger
	end
	if disabled then
		background = Color3.fromHex("171917")
		textColor = C.Muted
		strokeColor = C.Border
		strokeTransparency = 0.55
	end
	return background, textColor, strokeColor, strokeTransparency
end

function Button.new(props: Props): TextButton
	local instance = Instance.new("TextButton")
	instance.Name = props.Text:gsub("%W", "") .. "Button"
	instance.AutoButtonColor = false
	instance.BorderSizePixel = 0
	instance.Size = props.Size or UDim2.fromOffset(props.Variant == "Primary" and 176 or 144, 46)
	instance.Text = string.upper(props.Text)
	instance.TextSize = Theme.Type.Action
	instance.Font = Theme.Fonts.Strong
	instance.TextWrapped = true
	instance.Selectable = true
	instance:SetAttribute("VTRPrimary", props.Variant == "Primary")
	instance:SetAttribute("VTRDanger", props.Variant == "Danger")
	instance:SetAttribute("VTRUISoundBound", true)
	instance:SetAttribute("VTRActionRunning", false)
	instance:SetAttribute("VTRDisabled", props.Disabled == true)
	instance:SetAttribute("VTRLoading", false)
	instance:SetAttribute("VTRSelected", props.Selected == true)
	instance:SetAttribute("VTRVisualState", "Idle")
	instance:SetAttribute("VTRIdleText", string.upper(props.Text))
	instance:SetAttribute("VTRLoadingText", string.upper(props.LoadingText or "WORKING"))

	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, Theme.Radius.Medium)
	corner.Parent = instance
	local stroke = Instance.new("UIStroke")
	stroke.Name = "ButtonStroke"
	stroke.Thickness = 1
	stroke.Parent = instance
	local focusRing = Instance.new("UIStroke")
	focusRing.Name = "FocusRing"
	focusRing.Color = Theme.Colors.DiagnosticCyan
	focusRing.Thickness = Theme.Nexus.FocusThickness
	focusRing.Transparency = 1
	focusRing.Parent = instance
	local scale = Instance.new("UIScale")
	scale.Name = "ButtonMotionScale"
	scale.Parent = instance
	local textConstraint = Instance.new("UITextSizeConstraint")
	textConstraint.MinTextSize = Theme.Type.Micro
	textConstraint.MaxTextSize = Theme.Type.Action
	textConstraint.Parent = instance
	local sizeConstraint = Instance.new("UISizeConstraint")
	sizeConstraint.MinSize = Vector2.new(props.Variant == "Compact" and 32 or 44, props.Variant == "Compact" and 28 or 40)
	sizeConstraint.Parent = instance

	local hovered = false
	local focused = false
	local pressed = false

	local function render()
		if not instance.Parent and instance:GetAttribute("VTRMounted") == true then return end
		local disabled = instance:GetAttribute("VTRDisabled") == true
		local loading = instance:GetAttribute("VTRLoading") == true or instance:GetAttribute("VTRActionRunning") == true
		instance.Active = not disabled and not loading
		instance.Selectable = not disabled and not loading
		local state = disabled and "Disabled" or loading and "Pending" or pressed and "Pressed" or focused and "Focus" or hovered and "Hover" or tostring(instance:GetAttribute("VTRFeedback") or "Idle")
		instance:SetAttribute("VTRVisualState", state)
		local background, textColor, strokeColor, strokeTransparency = colors(instance)
		local scaleValue = state == "Pressed" and Theme.Animation.PressScale or (state == "Hover" or state == "Focus") and Theme.Animation.HoverScale or 1
		UIMotionService.Tween(scale, "scale", {Scale = scaleValue}, state == "Pressed" and "Press" or "Hover")
		UIMotionService.Tween(instance, "color", {BackgroundColor3 = background, TextColor3 = textColor}, "Hover")
		UIMotionService.Tween(stroke, "color", {Color = strokeColor, Transparency = strokeTransparency}, "Hover")
		UIMotionService.Tween(focusRing, "focus", {Transparency = focused and .04 or 1, Thickness = focused and Theme.Nexus.FocusThickness or 1}, "Hover")
		instance.Text = loading and tostring(instance:GetAttribute("VTRLoadingText") or "WORKING") or tostring(instance:GetAttribute("VTRIdleText") or instance.Text)
	end

	instance.MouseEnter:Connect(function()
		hovered = true
		if instance.Active then UISoundService.PlayHover() end
		render()
	end)
	instance.MouseLeave:Connect(function()
		hovered = false
		pressed = false
		render()
	end)
	instance.SelectionGained:Connect(function()
		focused = true
		if instance.Active then UISoundService.PlayHover() end
		render()
	end)
	instance.SelectionLost:Connect(function()
		focused = false
		pressed = false
		render()
	end)
	instance.MouseButton1Down:Connect(function()
		if not instance.Active then return end
		pressed = true
		render()
	end)
	instance.MouseButton1Up:Connect(function()
		pressed = false
		render()
	end)
	instance.Activated:Connect(function()
		if not instance.Active or instance:GetAttribute("VTRActionRunning") == true then return end
		instance:SetAttribute("VTRActionRunning", true)
		pressed = true
		render()
		UISoundService.PlayClick()
		task.delay(Theme.Animation.Press, function()
			if instance.Parent then
				pressed = false
				render()
			end
		end)
		local function run()
			local ok, err = true, nil
			if props.OnActivated then ok, err = pcall(props.OnActivated) end
			if not ok then
				warn("[VTR Button] Action failed: " .. tostring(err))
				instance:SetAttribute("VTRFeedback", "Error")
				task.delay(0.65, function()
					if instance.Parent then instance:SetAttribute("VTRFeedback", nil);render() end
				end)
			end
			if instance.Parent then
				instance:SetAttribute("VTRActionRunning", false)
				if instance:GetAttribute("VTRLoading") ~= true then render() end
			end
		end
		if props.RunImmediately == true then run() else task.defer(run) end
	end)
	for _, attribute in {"VTRPrimary", "VTRDanger", "VTRDisabled", "VTRLoading", "VTRSelected", "VTRFeedback", "VTRIdleText", "VTRActionRunning"} do
		instance:GetAttributeChangedSignal(attribute):Connect(render)
	end
	instance:SetAttribute("VTRMounted", true)
	local initialBackground, initialText, initialStroke, initialStrokeTransparency = colors(instance)
	instance.BackgroundColor3 = initialBackground
	instance.TextColor3 = initialText
	stroke.Color = initialStroke
	stroke.Transparency = initialStrokeTransparency
	render()
	task.defer(function()
		if instance.Parent then render() end
	end)
	return instance
end

function Button.setPrimary(instance: TextButton, primary: boolean)
	instance:SetAttribute("VTRPrimary", primary)
end

function Button.setDisabled(instance: TextButton, disabled: boolean)
	instance:SetAttribute("VTRDisabled", disabled == true)
end

function Button.setLoading(instance: TextButton, loading: boolean, text: string?)
	if text then instance:SetAttribute("VTRLoadingText", string.upper(text)) end
	instance:SetAttribute("VTRLoading", loading == true)
	instance:SetAttribute("VTRActionRunning", loading == true)
end

function Button.setText(instance: TextButton, text: string)
	instance:SetAttribute("VTRIdleText", string.upper(text))
end

function Button.setSelected(instance: TextButton, selected: boolean)
	instance:SetAttribute("VTRSelected", selected == true)
end

function Button.setFeedback(instance: TextButton, state: string?)
	instance:SetAttribute("VTRFeedback", state)
end

return Button

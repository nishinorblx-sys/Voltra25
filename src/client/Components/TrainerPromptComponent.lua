--!strict
local TweenService = game:GetService("TweenService")

local Component = {}
Component.__index = Component

function Component.new(parent: Instance)
	local group = Instance.new("Frame")
	group.Name = "VTRTrainerPrompt"
	group.AnchorPoint = Vector2.new(0.5, 0.5)
	group.Size = UDim2.fromOffset(178, 108)
	group.BackgroundTransparency = 1
	group.Visible = false
	group.ZIndex = 38
	group.Parent = parent
	local list = Instance.new("UIListLayout")
	list.Padding = UDim.new(0, 3)
	list.SortOrder = Enum.SortOrder.LayoutOrder
	list.Parent = group
	return setmetatable({Group = group, Visible = false}, Component)
end

function Component:SetAdornee(_part: BasePart?) end

function Component:SetScreenPosition(screenPoint: Vector2, viewport: Vector2)
	if self.StackMode == true then
		self.Group.AnchorPoint = Vector2.new(1, 0.5)
		local height = self.Group.Size.Y.Offset
		local minY = 118 + height * 0.5
		local maxY = viewport.Y - 92 - height * 0.5
		local y = if maxY >= minY then math.clamp(viewport.Y * 0.48, minY, maxY) else viewport.Y * 0.5
		self.Group.Position = UDim2.fromOffset(viewport.X - 26, y)
		return
	end
	self.Group.AnchorPoint = Vector2.new(0.5, 0.5)
	local desired = screenPoint + Vector2.new(0, -72)
	desired = Vector2.new(math.clamp(desired.X, 98, viewport.X - 98), math.clamp(desired.Y, 54, viewport.Y - 76))
	self.Group.Position = UDim2.fromOffset(desired.X, desired.Y)
end

function Component:SetPrompts(prompts: {{Label: string, Key: string}})
	local signatures = {}
	for _, prompt in prompts do table.insert(signatures, prompt.Key .. ":" .. prompt.Label) end
	local signature = table.concat(signatures, "|")
	if self.Signature == signature then return end
	self.Signature = signature
	self.StackMode = #prompts > 1
	for _, child in self.Group:GetChildren() do if child:IsA("Frame") then child:Destroy() end end
	for index, prompt in prompts do
		if index > 5 then break end
		local row = Instance.new("Frame")
		row.LayoutOrder = index
		row.Size = self.StackMode and UDim2.new(1, 0, 0, 32) or UDim2.new(1, 0, 0, 17)
		row.BackgroundColor3 = Color3.fromHex("050706")
		row.BackgroundTransparency = self.StackMode and .12 or 1
		row.BorderSizePixel = 0
		row.ZIndex = self.StackMode and 40 or 15
		row.Parent = self.Group
		if self.StackMode then
			local rowCorner = Instance.new("UICorner")
			rowCorner.CornerRadius = UDim.new(0, 6)
			rowCorner.Parent = row
			local rowStroke = Instance.new("UIStroke")
			rowStroke.Color = Color3.fromHex("F4F5F1")
			rowStroke.Transparency = .48
			rowStroke.Thickness = 1.1
			rowStroke.Parent = row
			local rowGlow = Instance.new("Frame")
			rowGlow.Name = "PromptAccent"
			rowGlow.BackgroundColor3 = Color3.fromHex("B7FF1A")
			rowGlow.BorderSizePixel = 0
			rowGlow.Position = UDim2.fromOffset(10, 27)
			rowGlow.Size = UDim2.fromOffset(48, 2)
			rowGlow.ZIndex = 42
			rowGlow.Parent = row
			local glowCorner = Instance.new("UICorner")
			glowCorner.CornerRadius = UDim.new(1, 0)
			glowCorner.Parent = rowGlow
		end
		local key = Instance.new("TextLabel")
		key.Size = self.StackMode and UDim2.fromOffset(48, 22) or UDim2.fromOffset(39, 17)
		key.Position = self.StackMode and UDim2.fromOffset(10, 5) or UDim2.fromOffset(0, 0)
		key.BackgroundColor3 = Color3.fromHex("050505")
		key.BackgroundTransparency = self.StackMode and .05 or 0.72
		key.Text = prompt.Key
		key.TextColor3 = Color3.fromHex("B7FF1A")
		key.TextSize = self.StackMode and 10 or 8
		key.Font = Enum.Font.GothamBlack
		key.ZIndex = self.StackMode and 43 or 16
		key.Parent = row
		if #prompt.Key > 4 then
			key.Size = self.StackMode and UDim2.fromOffset(math.clamp(31 + #prompt.Key * 5, 52, 68), 22) or UDim2.fromOffset(math.clamp(31 + #prompt.Key * 7, 64, 92), 17)
		end
		local corner = Instance.new("UICorner"); corner.CornerRadius = UDim.new(1, 0); corner.Parent = key
		if self.StackMode then
			local keyStroke = Instance.new("UIStroke")
			keyStroke.Color = Color3.fromHex("B7FF1A")
			keyStroke.Transparency = .2
			keyStroke.Thickness = 1.1
			keyStroke.Parent = key
		end
		local text = Instance.new("TextLabel")
		local keyWidth = key.Size.X.Offset
		text.Position = self.StackMode and UDim2.fromOffset(keyWidth + 19, 0) or UDim2.fromOffset(keyWidth + 6, 0)
		text.Size = self.StackMode and UDim2.new(1, -(keyWidth + 27), 1, 0) or UDim2.new(1, -(keyWidth + 6), 1, 0)
		text.BackgroundTransparency = 1
		text.Text = prompt.Label
		text.TextColor3 = Color3.fromHex("F4F5F1")
		text.TextStrokeColor3 = Color3.fromHex("050505")
		text.TextStrokeTransparency = 0.75
		text.TextSize = self.StackMode and 10 or 9
		text.Font = Enum.Font.GothamBold
		text.TextXAlignment = Enum.TextXAlignment.Left
		text.ZIndex = self.StackMode and 43 or 16
		text.Parent = row
	end
	self.Group.Size = self.StackMode and UDim2.fromOffset(162, math.max(32, math.min(5, #prompts) * 35)) or UDim2.fromOffset(178, math.max(24, math.min(5, #prompts) * 21))
end

function Component:SetVisible(visible: boolean)
	if self.Visible == visible then return end
	self.Visible = visible
	if self.Tween then self.Tween:Cancel() end
	if visible then self.Group.Visible = true end
	local targetTransparency = visible and 0 or 1
	for _, child in ipairs(self.Group:GetDescendants()) do
		if child:IsA("TextLabel") then
			self.Tween = TweenService:Create(child, TweenInfo.new(0.16, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {TextTransparency = targetTransparency})
			self.Tween:Play()
		end
	end
	if not visible then task.delay(0.18, function() if not self.Visible and self.Group.Parent then self.Group.Visible = false end end) end
end

function Component:Destroy()
	if self.Tween then self.Tween:Cancel() end
	self.Group:Destroy()
end

return Component

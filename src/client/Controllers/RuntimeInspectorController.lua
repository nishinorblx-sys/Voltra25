--!strict

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Theme = require(ReplicatedStorage.VTR.Shared.Theme)
local NetworkConfig = require(ReplicatedStorage.VTR.Shared.NetworkConfig)
local InspectorProperties = require(ReplicatedStorage.VTR.Shared.RuntimeInspectorProperties)
local RemoteResolver = require(script.Parent.Parent.Services.RemoteResolver)

local RuntimeInspectorController = {}
RuntimeInspectorController.__index = RuntimeInspectorController

local started = false
local ROW_HEIGHT = 23
local COLORS = {
	Window = Color3.fromHex("1E1E1E"),
	Title = Color3.fromHex("181818"),
	Toolbar = Color3.fromHex("252526"),
	Panel = Color3.fromHex("202020"),
	Raised = Color3.fromHex("2D2D30"),
	Border = Color3.fromHex("3F3F46"),
	Grid = Color3.fromHex("343438"),
	Text = Color3.fromHex("E8E8E8"),
	Muted = Color3.fromHex("A6A6A6"),
	Selection = Color3.fromHex("0E639C"),
	SelectionHover = Color3.fromHex("1177BB"),
	Hover = Color3.fromHex("2A2D2E"),
	Blue = Color3.fromHex("45A9F9"),
	Green = Color3.fromHex("78C97A"),
	Yellow = Color3.fromHex("E6C664"),
	Orange = Color3.fromHex("D99A5E"),
	Purple = Color3.fromHex("B78BDC"),
	Red = Color3.fromHex("E06C75"),
}

local function create(className: string, properties: {[string]: any}?, parent: Instance?): any
	local instance: any = Instance.new(className)
	for property, value in properties or {} do instance[property] = value end
	instance.Parent = parent
	return instance
end

local function addStroke(parent: Instance, color: Color3?, thickness: number?): UIStroke
	return create("UIStroke", {
		Color = color or COLORS.Border,
		Thickness = thickness or 1,
		Transparency = 0,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
	}, parent)
end

local function addCorner(parent: Instance, radius: number?): UICorner
	return create("UICorner", {CornerRadius = UDim.new(0, radius or 3)}, parent)
end

local function textLabel(parent: Instance, text: string, position: UDim2, size: UDim2, textSize: number, color: Color3?): TextLabel
	return create("TextLabel", {
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Position = position,
		Size = size,
		Font = Theme.Fonts.Regular,
		Text = text,
		TextColor3 = color or COLORS.Text,
		TextSize = textSize,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Center,
	}, parent)
end

local function textButton(parent: Instance, text: string, position: UDim2, size: UDim2): TextButton
	local button: TextButton = create("TextButton", {
		AutoButtonColor = false,
		BackgroundColor3 = COLORS.Raised,
		BorderSizePixel = 0,
		Position = position,
		Size = size,
		Font = Theme.Fonts.Strong,
		Text = text,
		TextColor3 = COLORS.Text,
		TextSize = 10,
	}, parent)
	addCorner(button, 2)
	addStroke(button, COLORS.Border)
	button.MouseEnter:Connect(function() button.BackgroundColor3 = COLORS.Hover end)
	button.MouseLeave:Connect(function() button.BackgroundColor3 = COLORS.Raised end)
	return button
end

local function clearDynamic(parent: Instance)
	for _, child in parent:GetChildren() do
		if child:GetAttribute("RuntimeInspectorDynamic") == true then child:Destroy() end
	end
end

local function classColor(className: string): Color3
	if string.find(className, "Script", 1, true) then return COLORS.Blue end
	if string.find(className, "Gui", 1, true) or string.find(className, "Frame", 1, true) or string.find(className, "Label", 1, true) or string.find(className, "Button", 1, true) then return COLORS.Purple end
	if string.find(className, "Part", 1, true) or className == "Model" or className == "Workspace" then return COLORS.Green end
	if className == "Player" or className == "Players" or className == "Humanoid" then return COLORS.Orange end
	if string.find(className, "Remote", 1, true) then return COLORS.Red end
	if string.find(className, "Value", 1, true) then return COLORS.Yellow end
	return COLORS.Blue
end

local function sortedInstances(instances: {Instance}): {Instance}
	table.sort(instances, function(left, right)
		local leftName = string.lower(left.Name)
		local rightName = string.lower(right.Name)
		if leftName == rightName then return left.ClassName < right.ClassName end
		return leftName < rightName
	end)
	return instances
end

function RuntimeInspectorController.new(remote: RemoteFunction)
	return setmetatable({
		Remote = remote,
		Scope = "Server",
		Generation = 0,
		Nodes = {} :: {[string]: any},
		RootIds = {} :: {string},
		Children = {} :: {[string]: {string}},
		Expanded = {} :: {[string]: boolean},
		Loading = {} :: {[string]: boolean},
		SelectedId = nil :: string?,
		PropertySignature = "",
		LocalNextId = 0,
		LocalById = {} :: {[string]: Instance},
		LocalByInstance = setmetatable({}, {__mode = "k"}),
		Visible = false,
		Authorized = false,
		LastClickedId = nil :: string?,
		LastClickedAt = 0,
	}, RuntimeInspectorController)
end

function RuntimeInspectorController:_invoke(action: string, payload: any?): (any?, string?)
	local ok, response = pcall(self.Remote.InvokeServer, self.Remote, action, payload or {})
	if not ok then return nil, "SERVER UNAVAILABLE" end
	if type(response) ~= "table" then return nil, "INVALID RESPONSE" end
	if response.Authorized == false then
		self.Authorized = false
		if self.Gui then self.Gui:Destroy() end
		return nil, "ACCESS REVOKED"
	end
	if response.Success ~= true then return nil, string.upper(tostring(response.Message or "REQUEST FAILED")) end
	return response.Data, nil
end

function RuntimeInspectorController:_localId(instance: Instance): string
	local existing = self.LocalByInstance[instance]
	if existing then return existing end
	self.LocalNextId += 1
	local id = "L" .. tostring(self.LocalNextId)
	self.LocalById[id] = instance
	self.LocalByInstance[instance] = id
	return id
end

function RuntimeInspectorController:_localNode(instance: Instance, parentId: string?): any
	local children = instance:GetChildren()
	return {
		Id = self:_localId(instance),
		ParentId = parentId,
		Name = instance.Name,
		ClassName = instance.ClassName,
		HasChildren = #children > 0,
		ChildCount = #children,
	}
end

function RuntimeInspectorController:_localRoots(): any
	self.LocalNextId = 0
	self.LocalById = {}
	self.LocalByInstance = setmetatable({}, {__mode = "k"})
	local localPlayer = Players.LocalPlayer
	local roots: {Instance} = {
		workspace,
		Players,
		ReplicatedStorage,
		game:GetService("Lighting"),
		game:GetService("SoundService"),
	}
	local playerGui = localPlayer:FindFirstChildOfClass("PlayerGui")
	local playerScripts = localPlayer:FindFirstChild("PlayerScripts")
	if playerGui then table.insert(roots, playerGui) end
	if playerScripts then table.insert(roots, playerScripts) end
	if workspace.CurrentCamera then table.insert(roots, workspace.CurrentCamera) end
	local nodes = {}
	for _, instance in roots do table.insert(nodes, self:_localNode(instance, nil)) end
	return {Nodes = nodes, PlaceId = game.PlaceId, JobId = game.JobId}
end

function RuntimeInspectorController:_localChildren(id: string): any?
	local instance = self.LocalById[id]
	if not instance then return nil end
	local children = sortedInstances(instance:GetChildren())
	local nodes = {}
	for index, child in children do
		if index > 400 then break end
		table.insert(nodes, self:_localNode(child, id))
	end
	return {Nodes = nodes, Total = #children, Truncated = #children > 400}
end

function RuntimeInspectorController:_localProperties(id: string): any?
	local instance = self.LocalById[id]
	if not instance then return nil end
	local ok, snapshot = pcall(InspectorProperties.Snapshot, instance)
	return ok and snapshot or nil
end

function RuntimeInspectorController:_setStatus(text: string, warning: boolean?)
	if not self.Status then return end
	self.Status.Text = text
	self.Status.TextColor3 = warning and COLORS.Yellow or COLORS.Muted
end

function RuntimeInspectorController:_updateScopeButtons()
	for name, button in self.ScopeButtons do
		local active = name == self.Scope
		button.BackgroundColor3 = active and COLORS.Selection or COLORS.Raised
		button.TextColor3 = active and Color3.new(1, 1, 1) or COLORS.Muted
		local stroke = button:FindFirstChildOfClass("UIStroke")
		if stroke then stroke.Color = active and COLORS.Blue or COLORS.Border end
	end
	self.ScopeBadge.Text = string.upper(self.Scope)
	self.ScopeBadge.TextColor3 = self.Scope == "Server" and COLORS.Orange or COLORS.Blue
end

function RuntimeInspectorController:_registerNodes(nodes: {any})
	for _, node in nodes do self.Nodes[node.Id] = node end
end

function RuntimeInspectorController:_applyRoots(data: any, generation: number)
	if generation ~= self.Generation or not data then return end
	local nodes = type(data.Nodes) == "table" and data.Nodes or {}
	self:_registerNodes(nodes)
	for _, node in nodes do table.insert(self.RootIds, node.Id) end
	local job = tostring(data.JobId or "")
	local suffix = job ~= "" and ("  |  JOB " .. string.sub(job, 1, 8)) or ""
	self:_setStatus(string.upper(self.Scope) .. "  |  " .. tostring(#nodes) .. " ROOTS" .. suffix)
	self:_renderTree()
end

function RuntimeInspectorController:_loadScope(scope: string)
	self.Scope = scope
	self.Generation += 1
	local generation = self.Generation
	self.Nodes = {}
	self.RootIds = {}
	self.Children = {}
	self.Expanded = {}
	self.Loading = {}
	self.SelectedId = nil
	self.PropertySignature = ""
	self.SelectedName.Text = "NO SELECTION"
	self.SelectedClass.Text = ""
	self.SelectedPath.Text = ""
	clearDynamic(self.PropertiesList)
	self:_updateScopeButtons()
	self:_setStatus("LOADING " .. string.upper(scope) .. "...", false)
	self:_renderTree()
	task.spawn(function()
		local data, message
		if scope == "Client" then
			data = self:_localRoots()
		else
			data, message = self:_invoke("Roots", {})
		end
		if generation ~= self.Generation then return end
		if not data then
			self:_setStatus(message or "UNAVAILABLE", true)
			return
		end
		self:_applyRoots(data, generation)
	end)
end

function RuntimeInspectorController:_flatten(): {any}
	local result = {}
	local query = string.lower(self.SearchBox.Text)
	if query ~= "" then
		for _, node in self.Nodes do
			local haystack = string.lower(tostring(node.Name) .. " " .. tostring(node.ClassName))
			if string.find(haystack, query, 1, true) then table.insert(result, {Node = node, Depth = 0}) end
		end
		table.sort(result, function(left, right) return string.lower(left.Node.Name) < string.lower(right.Node.Name) end)
		return result
	end
	local function visit(id: string, depth: number)
		local node = self.Nodes[id]
		if not node then return end
		table.insert(result, {Node = node, Depth = depth})
		if self.Expanded[id] then
			for _, childId in self.Children[id] or {} do visit(childId, depth + 1) end
		end
	end
	for _, id in self.RootIds do visit(id, 0) end
	return result
end

function RuntimeInspectorController:_toggleNode(id: string)
	local node = self.Nodes[id]
	if not node or not node.HasChildren then return end
	if self.Expanded[id] then
		self.Expanded[id] = nil
		self:_renderTree()
		return
	end
	self.Expanded[id] = true
	if self.Children[id] or self.Loading[id] then
		self:_renderTree()
		return
	end
	self.Loading[id] = true
	self:_renderTree()
	local generation = self.Generation
	local scope = self.Scope
	task.spawn(function()
		local data, message
		if scope == "Client" then
			data = self:_localChildren(id)
		else
			data, message = self:_invoke("Children", {Id = id})
		end
		if generation ~= self.Generation then return end
		self.Loading[id] = nil
		if not data then
			self.Expanded[id] = nil
			self:_setStatus(message or "CHILDREN UNAVAILABLE", true)
			self:_renderTree()
			return
		end
		local children = type(data.Nodes) == "table" and data.Nodes or {}
		self:_registerNodes(children)
		self.Children[id] = {}
		for _, child in children do table.insert(self.Children[id], child.Id) end
		if data.Truncated then self:_setStatus("SHOWING 400 OF " .. tostring(data.Total) .. " CHILDREN", true) end
		self:_renderTree()
	end)
end

function RuntimeInspectorController:_renderTree()
	if not self.TreeList then return end
	clearDynamic(self.TreeList)
	local flattened = self:_flatten()
	for index, item in flattened do
		local node = item.Node
		local depth = item.Depth
		local selected = self.SelectedId == node.Id
		local row: TextButton = create("TextButton", {
			AutoButtonColor = false,
			BackgroundColor3 = selected and COLORS.Selection or COLORS.Panel,
			BackgroundTransparency = selected and 0 or (index % 2 == 0 and 0.35 or 1),
			BorderSizePixel = 0,
			LayoutOrder = index,
			Size = UDim2.new(1, -4, 0, ROW_HEIGHT),
			Text = "",
			ZIndex = 22,
		}, self.TreeList)
		row:SetAttribute("RuntimeInspectorDynamic", true)
		local indent = 5 + depth * 14
		local arrow: TextButton = create("TextButton", {
			AutoButtonColor = false,
			BackgroundTransparency = 1,
			Position = UDim2.fromOffset(indent, 0),
			Size = UDim2.fromOffset(17, ROW_HEIGHT),
			Font = Enum.Font.Code,
			Text = node.HasChildren and (self.Loading[node.Id] and "..." or self.Expanded[node.Id] and "v" or ">") or "",
			TextColor3 = COLORS.Muted,
			TextSize = 11,
			ZIndex = 24,
		}, row)
		if node.HasChildren then arrow.Activated:Connect(function() self:_toggleNode(node.Id) end) end
		local icon = create("Frame", {
			BackgroundColor3 = classColor(node.ClassName),
			BorderSizePixel = 0,
			Position = UDim2.fromOffset(indent + 19, 5),
			Size = UDim2.fromOffset(13, 13),
			ZIndex = 24,
		}, row)
		addCorner(icon, 2)
		local glyph = textLabel(icon, string.upper(string.sub(node.ClassName, 1, 1)), UDim2.new(), UDim2.fromScale(1, 1), 8, COLORS.Title)
		glyph.Font = Theme.Fonts.Strong
		glyph.TextXAlignment = Enum.TextXAlignment.Center
		glyph.ZIndex = 25
		local name = textLabel(row, node.Name, UDim2.fromOffset(indent + 38, 0), UDim2.new(1, -(indent + 78), 1, 0), 11, COLORS.Text)
		name.TextTruncate = Enum.TextTruncate.AtEnd
		name.ZIndex = 24
		local count = textLabel(row, node.HasChildren and tostring(node.ChildCount or "") or "", UDim2.new(1, -36, 0, 0), UDim2.fromOffset(28, ROW_HEIGHT), 9, COLORS.Muted)
		count.TextXAlignment = Enum.TextXAlignment.Right
		count.ZIndex = 24
		row.MouseEnter:Connect(function()
			if self.SelectedId ~= node.Id then row.BackgroundColor3 = COLORS.Hover; row.BackgroundTransparency = 0 end
		end)
		row.MouseLeave:Connect(function()
			if self.SelectedId ~= node.Id then row.BackgroundColor3 = COLORS.Panel; row.BackgroundTransparency = index % 2 == 0 and 0.35 or 1 end
		end)
		row.Activated:Connect(function()
			local now = os.clock()
			local doubleClick = self.LastClickedId == node.Id and now - self.LastClickedAt <= 0.35
			self.LastClickedId = node.Id
			self.LastClickedAt = now
			self:_selectNode(node.Id)
			if doubleClick then self:_toggleNode(node.Id) end
		end)
	end
	self.LoadedCount.Text = tostring(#flattened) .. " VISIBLE"
end

function RuntimeInspectorController:_propertySignature(data: any): string
	local parts = {tostring(data.Name), tostring(data.ClassName), tostring(data.FullName)}
	for _, row in type(data.Properties) == "table" and data.Properties or {} do
		table.insert(parts, tostring(row.Category) .. "\0" .. tostring(row.Name) .. "\0" .. tostring(row.Value))
	end
	return table.concat(parts, "\1")
end

function RuntimeInspectorController:_renderProperties(data: any)
	local signature = self:_propertySignature(data)
	if signature == self.PropertySignature then return end
	self.PropertySignature = signature
	self.SelectedName.Text = tostring(data.Name or "NO SELECTION")
	self.SelectedClass.Text = tostring(data.ClassName or "")
	self.SelectedPath.Text = tostring(data.FullName or "")
	clearDynamic(self.PropertiesList)
	local lastCategory = ""
	local order = 0
	for _, property in type(data.Properties) == "table" and data.Properties or {} do
		local category = tostring(property.Category or "Properties")
		if category ~= lastCategory then
			order += 1
			local categoryRow = create("Frame", {
				BackgroundColor3 = COLORS.Raised,
				BorderSizePixel = 0,
				LayoutOrder = order,
				Size = UDim2.new(1, -4, 0, 23),
			}, self.PropertiesList)
			categoryRow:SetAttribute("RuntimeInspectorDynamic", true)
			local categoryLabel = textLabel(categoryRow, category, UDim2.fromOffset(8, 0), UDim2.new(1, -16, 1, 0), 10, COLORS.Text)
			categoryLabel.Font = Theme.Fonts.Strong
			lastCategory = category
		end
		order += 1
		local propertyRow = create("Frame", {
			BackgroundColor3 = order % 2 == 0 and Color3.fromHex("232323") or COLORS.Panel,
			BorderSizePixel = 0,
			LayoutOrder = order,
			Size = UDim2.new(1, -4, 0, 24),
		}, self.PropertiesList)
		propertyRow:SetAttribute("RuntimeInspectorDynamic", true)
		local key = textLabel(propertyRow, tostring(property.Name or ""), UDim2.fromOffset(8, 0), UDim2.new(0.41, -10, 1, 0), 10, COLORS.Muted)
		key.TextTruncate = Enum.TextTruncate.AtEnd
		local divider = create("Frame", {
			BackgroundColor3 = COLORS.Grid,
			BorderSizePixel = 0,
			Position = UDim2.new(0.41, 0, 0, 0),
			Size = UDim2.new(0, 1, 1, 0),
		}, propertyRow)
		divider:SetAttribute("RuntimeInspectorDynamic", true)
		local valueText = tostring(property.Value or "")
		local value = textLabel(propertyRow, valueText, UDim2.new(0.41, 8, 0, 0), UDim2.new(0.59, -14, 1, 0), 10, COLORS.Text)
		value.Font = Enum.Font.Code
		value.TextTruncate = Enum.TextTruncate.AtEnd
		local red, green, blue = string.match(valueText, "RGB%((%d+), (%d+), (%d+)%)")
		if red and green and blue then
			local swatch = create("Frame", {
				AnchorPoint = Vector2.new(1, 0.5),
				BackgroundColor3 = Color3.fromRGB(tonumber(red) or 0, tonumber(green) or 0, tonumber(blue) or 0),
				BorderSizePixel = 0,
				Position = UDim2.new(1, -5, 0.5, 0),
				Size = UDim2.fromOffset(12, 12),
			}, propertyRow)
			addStroke(swatch, COLORS.Border)
			value.Size = UDim2.new(0.59, -32, 1, 0)
		end
	end
end

function RuntimeInspectorController:_loadProperties(id: string, force: boolean?)
	local generation = self.Generation
	local scope = self.Scope
	task.spawn(function()
		local data, message
		if scope == "Client" then
			data = self:_localProperties(id)
		else
			data, message = self:_invoke("Properties", {Id = id})
		end
		if generation ~= self.Generation or self.SelectedId ~= id then return end
		if not data then
			if force then self:_setStatus(message or "PROPERTIES UNAVAILABLE", true) end
			return
		end
		self:_renderProperties(data)
	end)
end

function RuntimeInspectorController:_selectNode(id: string)
	if not self.Nodes[id] then return end
	self.SelectedId = id
	self.PropertySignature = ""
	self:_renderTree()
	self:_loadProperties(id, true)
end

function RuntimeInspectorController:_setVisible(visible: boolean)
	self.Visible = visible
	self.Window.Visible = visible
	self.Toggle.BackgroundColor3 = visible and COLORS.Selection or COLORS.Toolbar
	if visible and #self.RootIds == 0 then self:_loadScope(self.Scope) end
end

function RuntimeInspectorController:_responsiveSize()
	local camera = workspace.CurrentCamera
	if not camera or not self.Window then return end
	local viewport = camera.ViewportSize
	local width = math.max(280, math.min(1040, viewport.X - 20))
	local height = math.max(320, math.min(680, viewport.Y - 40))
	self.Window.Size = UDim2.fromOffset(width, height)
	local compact = width < 520
	if self.ServerScopeButton then
		self.ServerScopeButton.Position = UDim2.fromOffset(6, 7)
		self.ServerScopeButton.Size = UDim2.fromOffset(compact and 56 or 72, 24)
		self.ClientScopeButton.Position = UDim2.fromOffset(compact and 66 or 84, 7)
		self.ClientScopeButton.Size = UDim2.fromOffset(compact and 56 or 72, 24)
		self.RefreshButton.Position = UDim2.new(1, compact and -128 or -166, 0, 7)
		self.RefreshButton.Size = UDim2.fromOffset(compact and 58 or 74, 24)
		self.CollapseButton.Position = UDim2.new(1, compact and -66 or -88, 0, 7)
		self.CollapseButton.Size = UDim2.fromOffset(compact and 60 or 80, 24)
	end
	if self.ExplorerPanel then
		local split = compact and 0.5 or 0.48
		self.ExplorerPanel.Size = UDim2.new(split, -2, 1, 0)
		self.PropertiesPanel.Position = UDim2.new(split, 2, 0, 0)
		self.PropertiesPanel.Size = UDim2.new(1 - split, -2, 1, 0)
		self.PaneDivider.Position = UDim2.new(split, -1, 0, 0)
	end
end

function RuntimeInspectorController:_buildGui()
	local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")
	local old = playerGui:FindFirstChild("VTRRuntimeInspector")
	if old then old:Destroy() end
	local gui: ScreenGui = create("ScreenGui", {
		Name = "VTRRuntimeInspector",
		DisplayOrder = 9800,
		IgnoreGuiInset = true,
		ResetOnSpawn = false,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	}, playerGui)
	self.Gui = gui

	local toggle: TextButton = create("TextButton", {
		AnchorPoint = Vector2.new(1, 0.5),
		AutoButtonColor = false,
		BackgroundColor3 = COLORS.Toolbar,
		BorderSizePixel = 0,
		Position = UDim2.new(1, -12, 0.5, 0),
		Size = UDim2.fromOffset(42, 34),
		Font = Theme.Fonts.Strong,
		Text = "DEV",
		TextColor3 = COLORS.Blue,
		TextSize = 9,
		ZIndex = 9801,
	}, gui)
	addCorner(toggle, 3)
	addStroke(toggle, COLORS.Border)
	self.Toggle = toggle

	local tooltip = textLabel(gui, "Runtime Explorer  F8", UDim2.new(1, -174, 0.5, -15), UDim2.fromOffset(116, 28), 9, COLORS.Text)
	tooltip.BackgroundColor3 = COLORS.Title
	tooltip.BackgroundTransparency = 0
	tooltip.BorderSizePixel = 0
	tooltip.TextXAlignment = Enum.TextXAlignment.Center
	tooltip.Visible = false
	tooltip.ZIndex = 9802
	addCorner(tooltip, 2)
	addStroke(tooltip, COLORS.Border)
	toggle.MouseEnter:Connect(function() tooltip.Visible = true end)
	toggle.MouseLeave:Connect(function() tooltip.Visible = false end)

	local window = create("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundColor3 = COLORS.Window,
		BorderSizePixel = 0,
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(960, 620),
		Visible = false,
		ZIndex = 9810,
	}, gui)
	addCorner(window, 3)
	addStroke(window, Color3.fromHex("55555B"), 1)
	self.Window = window

	local titleBar = create("Frame", {
		Active = true,
		BackgroundColor3 = COLORS.Title,
		BorderSizePixel = 0,
		Size = UDim2.new(1, 0, 0, 32),
		ZIndex = 9811,
	}, window)
	local mark = create("Frame", {
		BackgroundColor3 = COLORS.Blue,
		BorderSizePixel = 0,
		Position = UDim2.fromOffset(9, 9),
		Size = UDim2.fromOffset(14, 14),
		ZIndex = 9812,
	}, titleBar)
	addCorner(mark, 2)
	local markText = textLabel(mark, "E", UDim2.new(), UDim2.fromScale(1, 1), 8, COLORS.Title)
	markText.Font = Theme.Fonts.Strong
	markText.TextXAlignment = Enum.TextXAlignment.Center
	markText.ZIndex = 9813
	local title = textLabel(titleBar, "RUNTIME EXPLORER", UDim2.fromOffset(31, 0), UDim2.new(1, -170, 1, 0), 11, COLORS.Text)
	title.Font = Theme.Fonts.Strong
	local scopeBadge = textLabel(titleBar, "SERVER", UDim2.new(1, -128, 0, 0), UDim2.fromOffset(82, 32), 9, COLORS.Orange)
	scopeBadge.TextXAlignment = Enum.TextXAlignment.Right
	self.ScopeBadge = scopeBadge
	local close = create("TextButton", {
		AutoButtonColor = false,
		BackgroundTransparency = 1,
		Position = UDim2.new(1, -38, 0, 0),
		Size = UDim2.fromOffset(38, 32),
		Font = Theme.Fonts.Regular,
		Text = "X",
		TextColor3 = COLORS.Muted,
		TextSize = 12,
		ZIndex = 9813,
	}, titleBar)
	close.MouseEnter:Connect(function() close.BackgroundColor3 = COLORS.Red; close.BackgroundTransparency = 0; close.TextColor3 = Color3.new(1, 1, 1) end)
	close.MouseLeave:Connect(function() close.BackgroundTransparency = 1; close.TextColor3 = COLORS.Muted end)
	close.Activated:Connect(function() self:_setVisible(false) end)

	local toolbar = create("Frame", {
		BackgroundColor3 = COLORS.Toolbar,
		BorderSizePixel = 0,
		Position = UDim2.fromOffset(0, 32),
		Size = UDim2.new(1, 0, 0, 38),
		ZIndex = 9811,
	}, window)
	local serverButton = textButton(toolbar, "SERVER", UDim2.fromOffset(8, 7), UDim2.fromOffset(72, 24))
	serverButton.ZIndex = 9813
	local clientButton = textButton(toolbar, "CLIENT", UDim2.fromOffset(84, 7), UDim2.fromOffset(72, 24))
	clientButton.ZIndex = 9813
	local refresh = textButton(toolbar, "REFRESH", UDim2.new(1, -166, 0, 7), UDim2.fromOffset(74, 24))
	refresh.ZIndex = 9813
	local collapse = textButton(toolbar, "COLLAPSE", UDim2.new(1, -88, 0, 7), UDim2.fromOffset(80, 24))
	collapse.ZIndex = 9813
	self.ScopeButtons = {Server = serverButton, Client = clientButton}
	self.ServerScopeButton = serverButton
	self.ClientScopeButton = clientButton
	self.RefreshButton = refresh
	self.CollapseButton = collapse
	serverButton.Activated:Connect(function() if self.Scope ~= "Server" then self:_loadScope("Server") end end)
	clientButton.Activated:Connect(function() if self.Scope ~= "Client" then self:_loadScope("Client") end end)
	serverButton.MouseLeave:Connect(function() self:_updateScopeButtons() end)
	clientButton.MouseLeave:Connect(function() self:_updateScopeButtons() end)
	refresh.Activated:Connect(function() self:_loadScope(self.Scope) end)
	collapse.Activated:Connect(function() self.Expanded = {}; self:_renderTree() end)

	local content = create("Frame", {
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Position = UDim2.fromOffset(0, 70),
		Size = UDim2.new(1, 0, 1, -92),
		ZIndex = 9811,
	}, window)
	local explorerPanel = create("Frame", {
		BackgroundColor3 = COLORS.Panel,
		BorderSizePixel = 0,
		Position = UDim2.fromOffset(0, 0),
		Size = UDim2.new(0.48, -2, 1, 0),
		ZIndex = 9811,
	}, content)
	local propertiesPanel = create("Frame", {
		BackgroundColor3 = COLORS.Panel,
		BorderSizePixel = 0,
		Position = UDim2.new(0.48, 2, 0, 0),
		Size = UDim2.new(0.52, -2, 1, 0),
		ZIndex = 9811,
	}, content)
	local paneDivider = create("Frame", {
		BackgroundColor3 = COLORS.Border,
		BorderSizePixel = 0,
		Position = UDim2.new(0.48, -1, 0, 0),
		Size = UDim2.new(0, 2, 1, 0),
		ZIndex = 9812,
	}, content)
	self.ExplorerPanel = explorerPanel
	self.PropertiesPanel = propertiesPanel
	self.PaneDivider = paneDivider

	local explorerHeader = create("Frame", {BackgroundColor3 = COLORS.Raised, BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, 28), ZIndex = 9812}, explorerPanel)
	local explorerTitle = textLabel(explorerHeader, "EXPLORER", UDim2.fromOffset(9, 0), UDim2.new(1, -110, 1, 0), 10, COLORS.Text)
	explorerTitle.Font = Theme.Fonts.Strong
	local loadedCount = textLabel(explorerHeader, "0 VISIBLE", UDim2.new(1, -100, 0, 0), UDim2.fromOffset(92, 28), 8, COLORS.Muted)
	loadedCount.TextXAlignment = Enum.TextXAlignment.Right
	self.LoadedCount = loadedCount
	local searchBox: TextBox = create("TextBox", {
		BackgroundColor3 = COLORS.Title,
		BorderSizePixel = 0,
		ClearTextOnFocus = false,
		Font = Theme.Fonts.Regular,
		PlaceholderColor3 = Color3.fromHex("777777"),
		PlaceholderText = "Search",
		Position = UDim2.fromOffset(6, 34),
		Size = UDim2.new(1, -12, 0, 27),
		Text = "",
		TextColor3 = COLORS.Text,
		TextSize = 10,
		TextXAlignment = Enum.TextXAlignment.Left,
		ZIndex = 9813,
	}, explorerPanel)
	addCorner(searchBox, 2)
	addStroke(searchBox, COLORS.Border)
	create("UIPadding", {PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8)}, searchBox)
	self.SearchBox = searchBox
	local treeList: ScrollingFrame = create("ScrollingFrame", {
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		CanvasSize = UDim2.new(),
		Position = UDim2.fromOffset(4, 66),
		ScrollBarImageColor3 = COLORS.Muted,
		ScrollBarThickness = 5,
		Size = UDim2.new(1, -8, 1, -70),
		ZIndex = 9812,
	}, explorerPanel)
	create("UIListLayout", {SortOrder = Enum.SortOrder.LayoutOrder}, treeList)
	self.TreeList = treeList
	searchBox:GetPropertyChangedSignal("Text"):Connect(function() self:_renderTree() end)

	local propertiesHeader = create("Frame", {BackgroundColor3 = COLORS.Raised, BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, 58), ZIndex = 9812}, propertiesPanel)
	local propertiesTitle = textLabel(propertiesHeader, "PROPERTIES", UDim2.fromOffset(10, 0), UDim2.new(1, -20, 0, 16), 8, COLORS.Muted)
	propertiesTitle.Font = Theme.Fonts.Strong
	local selectedName = textLabel(propertiesHeader, "NO SELECTION", UDim2.fromOffset(10, 14), UDim2.new(1, -112, 0, 22), 11, COLORS.Text)
	selectedName.Font = Theme.Fonts.Strong
	selectedName.TextTruncate = Enum.TextTruncate.AtEnd
	self.SelectedName = selectedName
	local selectedClass = textLabel(propertiesHeader, "", UDim2.new(1, -102, 0, 14), UDim2.fromOffset(92, 22), 9, COLORS.Blue)
	selectedClass.TextXAlignment = Enum.TextXAlignment.Right
	selectedClass.TextTruncate = Enum.TextTruncate.AtEnd
	self.SelectedClass = selectedClass
	local selectedPath = textLabel(propertiesHeader, "", UDim2.fromOffset(10, 35), UDim2.new(1, -20, 0, 18), 9, COLORS.Muted)
	selectedPath.Font = Enum.Font.Code
	selectedPath.TextTruncate = Enum.TextTruncate.AtEnd
	self.SelectedPath = selectedPath
	local propertiesList: ScrollingFrame = create("ScrollingFrame", {
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		CanvasSize = UDim2.new(),
		Position = UDim2.fromOffset(4, 62),
		ScrollBarImageColor3 = COLORS.Muted,
		ScrollBarThickness = 5,
		Size = UDim2.new(1, -8, 1, -66),
		ZIndex = 9812,
	}, propertiesPanel)
	create("UIListLayout", {SortOrder = Enum.SortOrder.LayoutOrder}, propertiesList)
	self.PropertiesList = propertiesList

	local statusBar = create("Frame", {
		BackgroundColor3 = COLORS.Title,
		BorderSizePixel = 0,
		Position = UDim2.new(0, 0, 1, -22),
		Size = UDim2.new(1, 0, 0, 22),
		ZIndex = 9812,
	}, window)
	local status = textLabel(statusBar, "READY", UDim2.fromOffset(8, 0), UDim2.new(1, -16, 1, 0), 8, COLORS.Muted)
	status.Font = Enum.Font.Code
	self.Status = status

	local dragging = false
	local dragInput: InputObject? = nil
	local dragStart = Vector2.zero
	local windowStart = window.Position
	titleBar.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = true
			dragStart = Vector2.new(input.Position.X, input.Position.Y)
			windowStart = window.Position
			input.Changed:Connect(function() if input.UserInputState == Enum.UserInputState.End then dragging = false end end)
		end
	end)
	titleBar.InputChanged:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then dragInput = input end
	end)
	UserInputService.InputChanged:Connect(function(input)
		if dragging and input == dragInput then
			local delta = Vector2.new(input.Position.X, input.Position.Y) - dragStart
			window.Position = UDim2.new(windowStart.X.Scale, windowStart.X.Offset + delta.X, windowStart.Y.Scale, windowStart.Y.Offset + delta.Y)
		end
	end)

	toggle.Activated:Connect(function() self:_setVisible(not self.Visible) end)
	UserInputService.InputBegan:Connect(function(input, processed)
		if not processed and input.KeyCode == Enum.KeyCode.F8 then self:_setVisible(not self.Visible) end
	end)
	self:_responsiveSize()
	local camera = workspace.CurrentCamera
	if camera then camera:GetPropertyChangedSignal("ViewportSize"):Connect(function() self:_responsiveSize() end) end
	workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(function()
		self:_responsiveSize()
		local current = workspace.CurrentCamera
		if current then current:GetPropertyChangedSignal("ViewportSize"):Connect(function() self:_responsiveSize() end) end
	end)
	self:_updateScopeButtons()
end

function RuntimeInspectorController:_startAuthorized()
	local data = self:_invoke("Authorize", {})
	if not data then return end
	self.Authorized = true
	self:_buildGui()
	self:_loadScope("Server")
	task.spawn(function()
		while self.Gui and self.Gui.Parent and self.Authorized do
			task.wait(1)
			if self.Visible and self.SelectedId then self:_loadProperties(self.SelectedId, false) end
		end
	end)
end

function RuntimeInspectorController.Start()
	if started then return end
	started = true
	task.spawn(function()
		local remote = RemoteResolver.WaitForFunction(NetworkConfig.RuntimeInspectorFunction)
		RuntimeInspectorController.new(remote):_startAuthorized()
	end)
end

return RuntimeInspectorController

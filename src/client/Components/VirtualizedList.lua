--!strict

local VirtualizedList = {}

function VirtualizedList.new(parent: Instance, props: any): ScrollingFrame
	local rowHeight = props.RowHeight or 120
	local gap = props.Gap or 9
	local stride = rowHeight + gap
	local buffer = props.Buffer or 9
	local items = props.Items or {}
	local scroll = Instance.new("ScrollingFrame")
	scroll.Name = "VirtualizedList"
	scroll.BackgroundTransparency = 1
	scroll.BorderSizePixel = 0
	scroll.ClipsDescendants = true
	scroll.Position = props.Position or UDim2.new()
	scroll.Size = props.Size or UDim2.fromScale(1, 1)
	scroll.AutomaticCanvasSize = Enum.AutomaticSize.None
	scroll.CanvasSize = UDim2.fromOffset(0, math.max(0, #items * stride - gap))
	scroll.ScrollBarThickness = 3
	scroll.ScrollBarImageColor3 = Color3.fromHex("B7FF1A")
	scroll.ScrollingDirection = Enum.ScrollingDirection.Y
	scroll.Parent = parent

	local rendered: {[number]: GuiObject} = {}
	local connections: {RBXScriptConnection} = {}
	local queued = false
	local lastTop = -1
	local lastHeight = -1

	local function update(force: boolean?)
		queued = false
		if not scroll.Parent then return end
		local top = math.max(0, scroll.CanvasPosition.Y)
		local height = math.max(1, scroll.AbsoluteWindowSize.Y > 1 and scroll.AbsoluteWindowSize.Y or scroll.AbsoluteSize.Y)
		if not force and math.abs(top - lastTop) < 0.5 and math.abs(height - lastHeight) < 0.5 then return end
		lastTop = top
		lastHeight = height
		local first = math.max(1, math.floor(top / stride) + 1 - buffer)
		local last = math.min(#items, math.ceil((top + height) / stride) + buffer)
		for index, node in rendered do
			if index < first or index > last then
				node:Destroy()
				rendered[index] = nil
			end
		end
		for index = first, last do
			if not rendered[index] then
				local node = props.RenderItem(scroll, items[index], index)
				node.AnchorPoint = Vector2.zero
				node.Position = UDim2.fromOffset(0, (index - 1) * stride)
				node.Size = UDim2.new(1, -8, 0, rowHeight)
				node.LayoutOrder = index
				node:SetAttribute("VTRVirtualizedRecycled", true)
				rendered[index] = node
			end
		end
	end

	local function request()
		if queued then return end
		queued = true
		task.defer(update)
	end

	table.insert(connections, scroll:GetPropertyChangedSignal("CanvasPosition"):Connect(request))
	table.insert(connections, scroll:GetPropertyChangedSignal("AbsoluteWindowSize"):Connect(request))
	table.insert(connections, scroll:GetPropertyChangedSignal("AbsoluteSize"):Connect(request))
	table.insert(connections, scroll:GetPropertyChangedSignal("Visible"):Connect(request))
	scroll.Destroying:Connect(function()
		for _, connection in connections do connection:Disconnect() end
		table.clear(connections)
		table.clear(rendered)
	end)
	task.defer(function() update(true) end)
	return scroll
end

return VirtualizedList

--!strict

local WorkspaceLifecycle = {}

export type Handlers = {
	Mounted: (() -> ())?,
	Shown: (() -> ())?,
	Hidden: (() -> ())?,
	Refreshed: (() -> ())?,
	Updated: ((any) -> ())?,
	Destroyed: (() -> ())?,
}

function WorkspaceLifecycle.Bind(page: Instance, handlers: Handlers): () -> ()
	local connections: {RBXScriptConnection} = {}
	local alive = true
	for name, callback in handlers do
		if callback then
			local event = page:FindFirstChild(name)
			if event and event:IsA("BindableEvent") then
				table.insert(connections, event.Event:Connect(callback))
			end
		end
	end
	local function cleanup()
		if not alive then return end
		alive = false
		for _, connection in connections do connection:Disconnect() end
		table.clear(connections)
	end
	page.Destroying:Connect(cleanup)
	return cleanup
end

return WorkspaceLifecycle

--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Core = require(ReplicatedStorage.VTR.Shared.UIResponsivenessCore)

local Store = {}
local state = Core.NewState()
local listeners: {[string]: {((...any) -> ())}} = {}

local function notify(resource: string, previous: any)
	for _, callback in listeners[resource] or {} do
		task.defer(callback, state.Resources[resource], previous)
	end
	for _, callback in listeners["*"] or {} do
		task.defer(callback, resource, state.Resources[resource], previous)
	end
end

function Store.Get(resource: string): any
	return Core.Get(state, resource)
end

function Store.GetRevision(resource: string): number
	return tonumber(state.Revisions[resource]) or 0
end

function Store.Set(resource: string, value: any, revision: number?)
	local previous = state.Resources[resource]
	Core.Set(state, resource, value, revision)
	notify(resource, previous)
end

function Store.ApplyServerPatch(resource: string, patch: any, revision: number?)
	local previous = state.Resources[resource]
	Core.ApplyPatch(state, resource, patch, revision)
	notify(resource, previous)
end

function Store.BeginMutation(resource: string, action: string, payload: any, patch: any?, mode: string?): any
	local previous = state.Resources[resource]
	local mutation = Core.BeginMutation(state, resource, action, payload, patch, mode)
	notify(resource, previous)
	return mutation
end

function Store.ConfirmMutation(response: any): boolean
	local resource = type(response) == "table" and tostring(response.Resource or "") or ""
	local previous = resource ~= "" and state.Resources[resource] or nil
	local applied = Core.ConfirmMutation(state, response)
	if applied and resource ~= "" then notify(resource, previous) end
	return applied
end

function Store.RejectMutation(id: string, reason: string?): boolean
	local mutation = state.Pending[id]
	local resource = mutation and mutation.Resource or ""
	local previous = resource ~= "" and state.Resources[resource] or nil
	local rolledBack = Core.RejectMutation(state, id, reason)
	if rolledBack and resource ~= "" then notify(resource, previous) end
	return rolledBack
end

function Store.Subscribe(resource: string, callback: (...any) -> ()): () -> ()
	listeners[resource] = listeners[resource] or {}
	table.insert(listeners[resource], callback)
	local connected = true
	return function()
		if not connected then return end
		connected = false
		local bucket = listeners[resource]
		local index = bucket and table.find(bucket, callback)
		if index then table.remove(bucket, index) end
	end
end

function Store.State(): any
	return state
end

return Store

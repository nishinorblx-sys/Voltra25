--!strict

local Core = {}

local function copy(value: any): any
	if type(value) ~= "table" then return value end
	local result = {}
	for key, child in value do result[key] = copy(child) end
	return result
end

local function pathSet(root: any, path: {any}, value: any)
	local target = root
	for index = 1, #path - 1 do
		local key = path[index]
		target[key] = type(target[key]) == "table" and target[key] or {}
		target = target[key]
	end
	target[path[#path]] = value
end

local function pathGet(root: any, path: {any}): any
	local target = root
	for _, key in path do
		if type(target) ~= "table" then return nil end
		target = target[key]
	end
	return target
end

local function pathMatches(left: {any}, right: {any}): boolean
	if #left ~= #right then return false end
	for index, key in left do
		if right[index] ~= key then return false end
	end
	return true
end

function Core.NewState(): any
	return {
		Resources = {},
		Revisions = {},
		Pending = {},
		Queues = {},
		CompletedTransactions = {},
		Serial = 0,
		Stats = {
			LocalPatches = 0,
			ServerPatches = 0,
			StaleResponsesIgnored = 0,
			Rollbacks = 0,
			DuplicateTransactions = 0,
			RequestsCoalesced = 0,
		},
	}
end

function Core.Get(state: any, resource: string): any
	return state.Resources[resource]
end

function Core.Set(state: any, resource: string, value: any, revision: number?)
	state.Resources[resource] = copy(value)
	state.Revisions[resource] = math.max(tonumber(state.Revisions[resource]) or 0, tonumber(revision) or 0)
end

function Core.ApplyPatch(state: any, resource: string, patch: any, revision: number?): any
	local base = copy(state.Resources[resource] or {})
	if type(patch) == "table" and type(patch.Set) == "table" then
		for _, item in patch.Set do
			if type(item) == "table" and type(item.Path) == "table" then
				pathSet(base, item.Path, copy(item.Value))
			end
		end
	end
	if type(patch) == "table" and type(patch.Delete) == "table" then
		for _, path in patch.Delete do
			if type(path) == "table" then pathSet(base, path, nil) end
		end
	end
	state.Resources[resource] = base
	if revision then state.Revisions[resource] = math.max(tonumber(state.Revisions[resource]) or 0, revision) end
	state.Stats.ServerPatches += 1
	return base
end

function Core.MakePatch(resourceState: any, changes: {[any]: any}): any
	local set = {}
	for key, value in changes do
		table.insert(set, {Path = {key}, Value = value, Previous = type(resourceState) == "table" and resourceState[key] or nil})
	end
	return {Set = set}
end

function Core.InvertPatch(state: any, resource: string, patch: any): any
	local set = {}
	local delete = {}
	if type(patch) == "table" and type(patch.Set) == "table" then
		for _, item in patch.Set do
			if type(item) == "table" and type(item.Path) == "table" then
				local previous = pathGet(state.Resources[resource], item.Path)
				if previous == nil then
					table.insert(delete, item.Path)
				else
					table.insert(set, {Path = item.Path, Value = copy(previous)})
				end
			end
		end
	end
	return {Set = set, Delete = delete}
end

function Core.BeginMutation(state: any, resource: string, action: string, payload: any, patch: any?, mode: string?): any
	state.Serial += 1
	local id = tostring(resource) .. ":" .. tostring(action) .. ":" .. tostring(state.Serial)
	local mutation = {
		ClientMutationId = id,
		Resource = resource,
		Action = action,
		BaseRevision = tonumber(state.Revisions[resource]) or 0,
		Payload = payload or {},
		CreatedAt = os.clock(),
		Patch = patch,
		InversePatch = patch and Core.InvertPatch(state, resource, patch) or nil,
		Status = "Pending",
		Mode = mode or "Ordered",
	}
	state.Pending[id] = mutation
	state.Queues[resource] = state.Queues[resource] or {}
	table.insert(state.Queues[resource], id)
	if patch then
		Core.ApplyPatch(state, resource, patch)
		state.Stats.LocalPatches += 1
	end
	return mutation
end

function Core.ConfirmMutation(state: any, response: any): boolean
	if type(response) ~= "table" then return false end
	local id = tostring(response.ClientMutationId or "")
	local mutation = state.Pending[id]
	if not mutation then
		if state.CompletedTransactions[id] then state.Stats.DuplicateTransactions += 1 else state.Stats.StaleResponsesIgnored += 1 end
		return false
	end
	local resource = tostring(response.Resource or mutation.Resource)
	local revision = tonumber(response.Revision) or mutation.BaseRevision
	if revision < (tonumber(state.Revisions[resource]) or 0) then
		state.Pending[id] = nil
		state.Stats.StaleResponsesIgnored += 1
		return false
	end
	if type(response.CanonicalState) == "table" then
		Core.Set(state, resource, response.CanonicalState, revision)
	elseif type(response.Patch) == "table" then
		Core.ApplyPatch(state, resource, response.Patch, revision)
	else
		state.Revisions[resource] = math.max(tonumber(state.Revisions[resource]) or 0, revision)
	end
	mutation.Status = response.Success == false and "Rejected" or "Confirmed"
	state.CompletedTransactions[id] = response
	state.Pending[id] = nil
	return true
end

function Core.RejectMutation(state: any, id: string, reason: string?): boolean
	local mutation = state.Pending[id]
	if not mutation then return false end
	if mutation.InversePatch then
		local current = state.Resources[mutation.Resource]
		local inverse = {Set = {}, Delete = {}}
		if type(mutation.Patch) == "table" and type(mutation.Patch.Set) == "table" then
			for index, item in mutation.Patch.Set do
				if type(item) == "table" and type(item.Path) == "table" and pathGet(current, item.Path) == item.Value then
					local inverseItem = mutation.InversePatch.Set and mutation.InversePatch.Set[index]
					if inverseItem and pathMatches(inverseItem.Path, item.Path) then
						table.insert(inverse.Set, inverseItem)
					elseif type(mutation.InversePatch.Delete) == "table" then
						for _, deletePath in mutation.InversePatch.Delete do
							if type(deletePath) == "table" and pathMatches(deletePath, item.Path) then
								table.insert(inverse.Delete, deletePath)
								break
							end
						end
					end
				end
			end
		end
		Core.ApplyPatch(state, mutation.Resource, inverse)
	end
	mutation.Status = "Rejected"
	mutation.Message = reason
	state.Pending[id] = nil
	state.Stats.Rollbacks += 1
	return true
end

function Core.TrackCoalescedRequest(state: any)
	state.Stats.RequestsCoalesced += 1
end

return table.freeze(Core)

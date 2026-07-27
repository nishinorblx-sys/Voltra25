--!strict

local Contract = {}

local function copy(value: any): any
	if type(value) ~= "table" then return value end
	local result = {}
	for key, child in value do result[key] = copy(child) end
	return result
end

local function merge(base: any, patch: any): any
	local result = type(base) == "table" and copy(base) or {}
	if type(patch) ~= "table" then return result end
	for key, value in patch do
		if key == "__Patch" or key == "__Service" or key == "__Revision" then
			continue
		end
		if type(value) == "table" and type(result[key]) == "table" and key ~= "CareerSaveSlots" and key ~= "Slots" then
			result[key] = merge(result[key], value)
		else
			result[key] = copy(value)
		end
	end
	return result
end

local function hasProgressionCore(value: any): boolean
	if type(value) ~= "table" then return false end
	return type(value.PlayabilityProgress) == "table" and type(value.Onboarding) == "table"
end

local function revisionOf(value: any): number
	if type(value) ~= "table" then return 0 end
	local direct = tonumber(value.Revision)
	if direct then return direct end
	local active = value.ActiveCareer
	if type(active) == "table" then return tonumber(active.Revision) or 0 end
	return 0
end

function Contract.IsCompleteSnapshot(serviceName: string, payload: any): boolean
	if type(payload) ~= "table" then return false end
	if serviceName == "Progression" then
		return hasProgressionCore(payload)
	end
	if serviceName == "Career" then
		return type(payload.Slots) == "table" and payload.SelectedSlot ~= nil
	end
	return true
end

function Contract.Normalize(serviceName: string, current: any, payload: any): (any?, boolean)
	if type(payload) ~= "table" then return nil, false end
	local isPatch = payload.__Patch == true
	if isPatch then
		return merge(current, payload), true
	end
	if Contract.IsCompleteSnapshot(serviceName, payload) then
		if serviceName == "Career" and type(current) == "table" and revisionOf(payload) > 0 and revisionOf(payload) < revisionOf(current) then
			return current, true
		end
		return copy(payload), true
	end
	if serviceName == "Progression" and type(current) == "table" then
		return merge(current, payload), true
	end
	return nil, false
end

function Contract.Copy(value: any): any
	return copy(value)
end

return Contract

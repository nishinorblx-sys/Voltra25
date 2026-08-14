--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local NetworkConfig = require(ReplicatedStorage.VTR.Shared.NetworkConfig)
local RemoteResolver = require(script.Parent.RemoteResolver)
local remote = RemoteResolver.WaitForFunction(NetworkConfig.PackFunction)

local PackService = {}
local pending: {[string]: boolean} = {}
local serial = 0

local function nextId(action: string, key: string): string
	serial += 1
	return action .. ":" .. key .. ":" .. tostring(serial)
end

local function request(action: string, payload: any?): any
	local ok, response = pcall(function() return remote:InvokeServer(action, payload or {}) end)
	if not ok or type(response) ~= "table" then return { Success = false, Message = "Pack service unavailable." } end
	return response
end

function PackService:GetInventory(): any return request("GetInventory") end
function PackService:Open(packInstanceId: string): any
	local key = "OpenPack:" .. tostring(packInstanceId)
	if pending[key] then return {Success = false, Message = "This pack is already opening.", Pending = true} end
	pending[key] = true
	local response = request("OpenPack", { PackInstanceId = packInstanceId, ClientMutationId = nextId("OpenPack", tostring(packInstanceId)) })
	pending[key] = nil
	return response
end
function PackService:OpenAll(packId: string): any
	local key = "OpenAll:" .. tostring(packId)
	if pending[key] then return {Success = false, Message = "These packs are already opening.", Pending = true} end
	pending[key] = true
	local response = request("OpenAll", { PackId = packId, ClientMutationId = nextId("OpenAll", tostring(packId)) })
	pending[key] = nil
	return response
end
function PackService:OpenAsync(packInstanceId: string, callback: (any) -> ())
	task.spawn(function() callback(PackService:Open(packInstanceId)) end)
end
function PackService:OpenAllAsync(packId: string, callback: (any) -> ())
	task.spawn(function() callback(PackService:OpenAll(packId)) end)
end

return PackService

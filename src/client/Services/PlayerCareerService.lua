--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local NetworkConfig = require(ReplicatedStorage.VTR.Shared.NetworkConfig)
local RemoteResolver = require(script.Parent.RemoteResolver)
local NetworkClient = require(script.Parent.NetworkClient)

local remote = RemoteResolver.WaitForFunction(NetworkConfig.CareerFunction)

local Service = {LatestRevision = 0}

local function revisionOf(value: any): number
	if type(value) ~= "table" then return 0 end
	local direct = tonumber(value.Revision)
	if direct then return direct end
	local active = value.ActiveCareer
	if type(active) == "table" then return tonumber(active.Revision) or 0 end
	return 0
end

function Service.ApplyHub(hub: any): any
	if type(hub) ~= "table" then return NetworkClient.Cache.Career end
	local revision = revisionOf(hub)
	if revision > 0 and revision < Service.LatestRevision then return NetworkClient.Cache.Career end
	Service.LatestRevision = math.max(Service.LatestRevision, revision)
	NetworkClient.Cache.Career = hub
	return hub
end

function Service.Action(action: string, payload: any?): any
	local ok, response = pcall(function() return remote:InvokeServer(action, type(payload) == "table" and payload or {}) end)
	if ok and type(response) == "table" then
		if response.Success == true then
			if type(response.Data) == "table" and (response.Data.Slots ~= nil or response.Data.ActiveCareer ~= nil) then
				Service.ApplyHub(response.Data)
			elseif action ~= "GetCareerHub" and action ~= "GetCareer" then
				local refreshOk, refresh = pcall(function() return remote:InvokeServer("GetCareerHub", {}) end)
				if refreshOk and type(refresh) == "table" and refresh.Success == true and type(refresh.Data) == "table" then
					Service.ApplyHub(refresh.Data)
				end
			end
		end
		return response
	end
	return {Success = false, Message = "Career unavailable right now."}
end

function Service.GetHub(): any
	local cached = NetworkClient.Cache.Career
	if type(cached) == "table" then return cached end
	local response = Service.Action("GetCareerHub", {})
	if response.Success == true and type(response.Data) == "table" then return Service.ApplyHub(response.Data) end
	return NetworkClient:Request("Career")
end

return Service

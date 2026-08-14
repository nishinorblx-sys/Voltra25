--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local VTRDataDefaults = require((ReplicatedStorage:FindFirstChild("VTR") and ReplicatedStorage.VTR:FindFirstChild("Shared") or ReplicatedStorage:WaitForChild("Shared")):WaitForChild("VTRDataDefaults"))
local NetworkConfig = require(ReplicatedStorage.VTR.Shared.NetworkConfig)
local ServicePayloadContract = require(ReplicatedStorage.VTR.Shared.ServicePayloadContract)
local RemoteResolver = require(script.Parent.RemoteResolver)
local UIDataStore = require(script.Parent.UIDataStore)
local UIDiagnostics = require(script.Parent.UIResponsivenessDiagnostics)

local remotes = ReplicatedStorage.VTR:WaitForChild(NetworkConfig.FolderName)
local requestData = RemoteResolver.WaitForFunction(NetworkConfig.RequestFunction)
local dataUpdated = remotes:WaitForChild(NetworkConfig.DataEvent) :: RemoteEvent

local STARTUP_TIMEOUT = 3.2
local RETRY_BASE = 0.25
local Player = game:GetService("Players").LocalPlayer

local NetworkClient = { Cache = {}, Listeners = {}, LastError = {}, InFlight = {}, Revision = {} }

dataUpdated.OnClientEvent:Connect(function(serviceName: any, payload: any)
	if type(serviceName) ~= "string" or not NetworkConfig.Services[serviceName] or type(payload) ~= "table" then return end
	local normalized = ServicePayloadContract.Normalize(serviceName, NetworkClient.Cache[serviceName], payload)
	if normalized == nil then return end
	local revision = tonumber(payload.Revision or payload._revision or payload.LastUpdate)
	if revision and revision < (tonumber(NetworkClient.Revision[serviceName]) or 0) then
		UIDiagnostics.Count("StaleResponsesIgnored")
		return
	end
	if revision then NetworkClient.Revision[serviceName] = revision end
	NetworkClient.Cache[serviceName] = normalized
	UIDataStore.Set(serviceName, normalized, revision)
	for _, callback in NetworkClient.Listeners[serviceName] or {} do task.spawn(callback, normalized) end
end)

function NetworkClient:Request(serviceName: string): any?
	return self:RequestCoalesced(serviceName)
end

function NetworkClient:GetCached(serviceName: string): any?
	return self.Cache[serviceName]
end

function NetworkClient:RequestCoalesced(serviceName: string): any?
	if not NetworkConfig.Services[serviceName] then return nil end
	if self.Cache[serviceName] then
		self:Revalidate(serviceName)
		return self.Cache[serviceName]
	end
	if self.InFlight[serviceName] then
		UIDiagnostics.Count("DuplicateNetworkRequests")
		local existing = self.InFlight[serviceName]
		existing.Event.Event:Wait()
		return self.Cache[serviceName]
	end
	local ticket = Instance.new("BindableEvent")
	self.InFlight[serviceName] = {Event = ticket}
	local deadline = os.clock() + STARTUP_TIMEOUT
	local attempt = 0
	local lastError = nil
	while os.clock() < deadline do
		attempt += 1
		local ok, response = pcall(function() return requestData:InvokeServer(serviceName) end)
		if ok and type(response) == "table" and response.Success and type(response.Data) == "table" then
			local normalized = ServicePayloadContract.Normalize(serviceName, self.Cache[serviceName], response.Data)
			self.Cache[serviceName] = normalized or response.Data
			local revision = tonumber(response.Data.Revision or response.Data._revision or response.Data.LastUpdate)
			if revision then self.Revision[serviceName] = math.max(tonumber(self.Revision[serviceName]) or 0, revision) end
			UIDataStore.Set(serviceName, self.Cache[serviceName], revision)
			self.LastError[serviceName] = nil
			self.InFlight[serviceName] = nil
			ticket:Fire()
			ticket:Destroy()
			return self.Cache[serviceName]
		end
		if ok and type(response) == "table" then
			lastError = response.Error or response.Message or "REQUEST_FAILED"
		elseif not ok then
			lastError = response
		else
			lastError = "BAD_RESPONSE"
		end
		if self.Cache[serviceName] then
			self.InFlight[serviceName] = nil
			ticket:Fire()
			ticket:Destroy()
			return self.Cache[serviceName]
		end
		task.wait(math.min(RETRY_BASE * attempt, 1.25))
	end
	self.LastError[serviceName] = lastError
	warn(("VTR data request still unavailable: %s (%s)"):format(serviceName, tostring(lastError)))
	local fallback = VTRDataDefaults.ForKey(Player, serviceName)
	self.Cache[serviceName] = fallback
	UIDataStore.Set(serviceName, fallback, self.Revision[serviceName])
	self.InFlight[serviceName] = nil
	ticket:Fire()
	ticket:Destroy()
	return fallback
end

function NetworkClient:Revalidate(serviceName: string)
	if self.InFlight[serviceName] then return end
	task.spawn(function()
		if not NetworkConfig.Services[serviceName] then return end
		local ticket = Instance.new("BindableEvent")
		self.InFlight[serviceName] = {Event = ticket}
		local ok, response = pcall(function() return requestData:InvokeServer(serviceName) end)
		if ok and type(response) == "table" and response.Success and type(response.Data) == "table" then
			local revision = tonumber(response.Data.Revision or response.Data._revision or response.Data.LastUpdate)
			if not revision or revision >= (tonumber(self.Revision[serviceName]) or 0) then
				local normalized = ServicePayloadContract.Normalize(serviceName, self.Cache[serviceName], response.Data)
				self.Cache[serviceName] = normalized or response.Data
				if revision then self.Revision[serviceName] = revision end
				UIDataStore.Set(serviceName, self.Cache[serviceName], revision)
				for _, callback in self.Listeners[serviceName] or {} do task.spawn(callback, self.Cache[serviceName]) end
			else
				UIDiagnostics.Count("StaleResponsesIgnored")
			end
		end
		self.InFlight[serviceName] = nil
		ticket:Fire()
		ticket:Destroy()
	end)
end

function NetworkClient:Observe(serviceName: string, callback: (any) -> ()): () -> ()
	self.Listeners[serviceName] = self.Listeners[serviceName] or {}
	table.insert(self.Listeners[serviceName], callback)
	local cached = self.Cache[serviceName]
	if cached then task.defer(callback, cached) end
	local connected = true
	return function()
		if not connected then return end
		connected = false
		local listeners = self.Listeners[serviceName]
		local index = table.find(listeners, callback)
		if index then table.remove(listeners, index) end
	end
end

return NetworkClient

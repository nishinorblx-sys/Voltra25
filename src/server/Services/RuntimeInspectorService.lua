--!strict

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local DeveloperAccessService = require(script.Parent.DeveloperAccessService)
local InspectorProperties = require(ReplicatedStorage.VTR.Shared.RuntimeInspectorProperties)

local Service = {}
Service.__index = Service

local MAX_CHILDREN = 400
local MAX_TRACKED_INSTANCES = 6000
local MAX_REQUESTS_PER_SECOND = 30

local ROOT_SERVICES = {
	"Workspace",
	"Players",
	"ReplicatedStorage",
	"Lighting",
	"SoundService",
	"Teams",
	"ServerStorage",
	"ServerScriptService",
	"StarterPlayer",
	"StarterGui",
}

local function isCreator(player: Player): boolean
	if DeveloperAccessService.IsCreator then return DeveloperAccessService.IsCreator(player) end
	return DeveloperAccessService.IsOwner(player)
end

local function childCount(instance: Instance): number
	local ok, children = pcall(instance.GetChildren, instance)
	return ok and #children or 0
end

local function sortedChildren(instance: Instance): {Instance}
	local children = instance:GetChildren()
	table.sort(children, function(left, right)
		local leftName = string.lower(left.Name)
		local rightName = string.lower(right.Name)
		if leftName == rightName then return left.ClassName < right.ClassName end
		return leftName < rightName
	end)
	return children
end

function Service.new()
	local self = setmetatable({
		Sessions = {} :: {[Player]: any},
	}, Service)
	Players.PlayerRemoving:Connect(function(player) self.Sessions[player] = nil end)
	return self
end

function Service:_session(player: Player, reset: boolean?): any
	local session = self.Sessions[player]
	if not session or reset then
		session = {
			NextId = 0,
			ById = {},
			ByInstance = setmetatable({}, {__mode = "k"}),
			RateWindow = os.clock(),
			RateCount = 0,
		}
		self.Sessions[player] = session
	end
	return session
end

function Service:_rateAllowed(session: any): boolean
	local now = os.clock()
	if now - session.RateWindow >= 1 then
		session.RateWindow = now
		session.RateCount = 0
	end
	session.RateCount += 1
	return session.RateCount <= MAX_REQUESTS_PER_SECOND
end

function Service:_idFor(session: any, instance: Instance): string?
	local existing = session.ByInstance[instance]
	if existing then return existing end
	if session.NextId >= MAX_TRACKED_INSTANCES then return nil end
	session.NextId += 1
	local id = "S" .. tostring(session.NextId)
	session.ById[id] = instance
	session.ByInstance[instance] = id
	return id
end

function Service:_node(session: any, instance: Instance, parentId: string?): any?
	local id = self:_idFor(session, instance)
	if not id then return nil end
	local count = childCount(instance)
	return {
		Id = id,
		ParentId = parentId,
		Name = string.sub(instance.Name, 1, 160),
		ClassName = instance.ClassName,
		HasChildren = count > 0,
		ChildCount = count,
	}
end

function Service:_roots(player: Player): any
	local session = self:_session(player, true)
	local nodes = {}
	for _, serviceName in ROOT_SERVICES do
		local ok, instance = pcall(game.GetService, game, serviceName)
		if ok and instance then
			local node = self:_node(session, instance, nil)
			if node then table.insert(nodes, node) end
		end
	end
	return {
		Nodes = nodes,
		PlaceId = game.PlaceId,
		JobId = game.JobId,
		CreatorId = game.CreatorId,
	}
end

function Service:_children(player: Player, id: string): any
	local session = self:_session(player)
	local instance = session.ById[id]
	if not instance then return nil, "Object is no longer available." end
	local children = sortedChildren(instance)
	local nodes = {}
	for index, child in children do
		if index > MAX_CHILDREN then break end
		local node = self:_node(session, child, id)
		if node then table.insert(nodes, node) end
	end
	return {
		Nodes = nodes,
		Total = #children,
		Truncated = #children > MAX_CHILDREN,
	}
end

function Service:_properties(player: Player, id: string): any
	local session = self:_session(player)
	local instance = session.ById[id]
	if not instance then return nil, "Object is no longer available." end
	local ok, snapshot = pcall(InspectorProperties.Snapshot, instance)
	if not ok then return nil, "Properties are unavailable." end
	return snapshot
end

function Service:Handle(player: Player, action: any, payload: any): any
	if not isCreator(player) then
		return {Success = false, Authorized = false, Message = "Creator authorization required."}
	end
	if type(action) ~= "string" or #action > 24 then
		return {Success = false, Authorized = true, Message = "Invalid inspector action."}
	end
	if action == "Authorize" then
		return {Success = true, Authorized = true, Data = {PlaceId = game.PlaceId, JobId = game.JobId}}
	end
	local session = self:_session(player)
	if not self:_rateAllowed(session) then
		return {Success = false, Authorized = true, Message = "Inspector request limit reached."}
	end
	payload = type(payload) == "table" and payload or {}
	if action == "Roots" then
		return {Success = true, Authorized = true, Data = self:_roots(player)}
	end
	local id = payload.Id
	if type(id) ~= "string" or #id > 32 then
		return {Success = false, Authorized = true, Message = "Invalid object identifier."}
	end
	if action == "Children" then
		local data, message = self:_children(player, id)
		return {Success = data ~= nil, Authorized = true, Message = message, Data = data}
	end
	if action == "Properties" then
		local data, message = self:_properties(player, id)
		return {Success = data ~= nil, Authorized = true, Message = message, Data = data}
	end
	return {Success = false, Authorized = true, Message = "Unsupported inspector action."}
end

return Service

--!strict
local Players = game:GetService("Players")

local Service = {}

type State = {
	Reasons: {[string]: boolean},
	Original: {[Instance]: any},
	Connections: {RBXScriptConnection},
}

local states: {[Player]: State} = {}

local function stateFor(player: Player): State
	local state = states[player]
	if not state then
		state = {Reasons = {}, Original = {}, Connections = {}}
		states[player] = state
	end
	return state
end

local function hidden(state: State): boolean
	for _, active in state.Reasons do
		if active then return true end
	end
	return false
end

local function remember(state: State, object: Instance, key: string, value: any)
	local bucket = state.Original[object]
	if not bucket then
		bucket = {}
		state.Original[object] = bucket
	end
	if bucket[key] == nil then
		bucket[key] = value
	end
end

local function hideObject(state: State, object: Instance)
	if object:IsA("BasePart") then
		remember(state, object, "Transparency", object.Transparency)
		object.Transparency = 1
	elseif object:IsA("Decal") or object:IsA("Texture") then
		remember(state, object, "Transparency", object.Transparency)
		object.Transparency = 1
	elseif object:IsA("BillboardGui") then
		remember(state, object, "Enabled", object.Enabled)
		object.Enabled = false
	end
end

local function applyCharacterHidden(player: Player, character: Model?)
	local state = stateFor(player)
	if not character or not hidden(state) then return end
	for _, object in character:GetDescendants() do
		hideObject(state, object)
	end
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if humanoid then
		remember(state, humanoid, "DisplayDistanceType", humanoid.DisplayDistanceType)
		remember(state, humanoid, "HealthDisplayType", humanoid.HealthDisplayType)
		humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
		humanoid.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
	end
end

local function disconnect(state: State)
	for _, connection in state.Connections do
		connection:Disconnect()
	end
	table.clear(state.Connections)
end

local function bind(player: Player)
	local state = stateFor(player)
	disconnect(state)
	table.insert(state.Connections, player.CharacterAdded:Connect(function(character)
		task.defer(function()
			applyCharacterHidden(player, character)
			if hidden(state) and character.Parent then
				table.insert(state.Connections, character.DescendantAdded:Connect(function(object)
					if hidden(state) then hideObject(state, object) end
				end))
			end
		end)
	end))
	local character = player.Character
	if character then
		table.insert(state.Connections, character.DescendantAdded:Connect(function(object)
			if hidden(state) then hideObject(state, object) end
		end))
	end
end

function Service.HidePlayer(player: Player?, reason: string?)
	if not player or player.Parent ~= Players then return end
	local state = stateFor(player)
	state.Reasons[tostring(reason or "Hidden")] = true
	bind(player)
	applyCharacterHidden(player, player.Character)
end

function Service.ShowPlayer(player: Player?, reason: string?)
	if not player then return end
	local state = states[player]
	if not state then return end
	if reason then
		state.Reasons[tostring(reason)] = nil
	else
		table.clear(state.Reasons)
	end
	if hidden(state) then
		applyCharacterHidden(player, player.Character)
		return
	end
	disconnect(state)
	for object, bucket in state.Original do
		if object.Parent then
			for key, value in bucket do
				pcall(function()
					(object :: any)[key] = value
				end)
			end
		end
	end
	table.clear(state.Original)
	states[player] = nil
end

Players.PlayerRemoving:Connect(function(player)
	local state = states[player]
	if state then disconnect(state) end
	states[player] = nil
end)

return Service

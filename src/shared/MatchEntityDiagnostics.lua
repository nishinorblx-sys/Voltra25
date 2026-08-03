--!nonstrict

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local GameplayConfig = require(script.Parent.GameplayConfig)

local Diagnostics = {}

local WATCHED_ATTRIBUTES = {
	"VTRAuthoritativeMatchBall",
	"VTRMatchBallId",
	"VTRMatchWorldName",
	"VTRRankedMatch",
	"VTRPredictionSource",
	"VTRPredictionBallId",
	"VTRPredictionUpdatedAt",
	"VTRMotionKind",
	"VTRKinematicFlight",
	"OwnerModel",
	"OwnerUserId",
	"controlledByUser",
	"aiControlled",
	"VTRTeam",
	"VTRSession",
	"VTRRankedControlUserId",
	"VTRCampaignControlUserId",
	"VTRFiveVFiveAssignedUserId",
	"VTRPlayControlledUserId",
	"VTRStunnedUntil",
	"VTRActionLockedUntil",
	"VTRForceIdle",
}

local INPUT_BLOCKING_GUIS = {
	"VTRMatchLoadSyncCover",
	"VTRRankedReservedBoot",
	"VTRMatchBootCover",
	"VTRReplicatedFirstCover",
	"VTRPlayQueueScreen",
	"VTRPlayTeleportCover",
	"VTRPlayQueuePresentation",
	"VTRRankedTeleportFound",
	"VTRPrematchBroadcast",
	"VTRPlayParkIntro",
}

local function fullName(instance)
	local ok, value = pcall(function()
		return instance:GetFullName()
	end)
	return if ok then value else tostring(instance)
end

local function round(value, places)
	local scale = 10 ^ (places or 2)
	return math.floor((tonumber(value) or 0) * scale + 0.5) / scale
end

local function v3(value)
	if typeof(value) ~= "Vector3" then
		return tostring(value)
	end
	return string.format("(%.2f, %.2f, %.2f)", value.X, value.Y, value.Z)
end

local function boolText(value)
	if value == true then
		return "true"
	elseif value == false then
		return "false"
	end
	return tostring(value)
end

local function attrSummary(instance)
	local parts = {}
	for _, name in WATCHED_ATTRIBUTES do
		local value = instance:GetAttribute(name)
		if value ~= nil then
			table.insert(parts, name .. "=" .. tostring(value))
		end
	end
	if #parts == 0 then
		return "-"
	end
	return table.concat(parts, ", ")
end

local function isBallCandidate(instance)
	local lower = string.lower(instance.Name)
	if instance:GetAttribute("VTRAuthoritativeMatchBall") == true then
		return true
	end
	if instance:GetAttribute("VTRPredictionBallId") ~= nil or instance:GetAttribute("VTRPredictionSource") ~= nil then
		return true
	end
	if instance.Name == GameplayConfig.Ball.Name or instance.Name == "VTRPredictedBall" or instance.Name == "VTRBallShadow" then
		return true
	end
	if string.find(lower, "ball", 1, true) or string.find(lower, "soccer", 1, true) then
		return true
	end
	if instance:IsA("BasePart") and instance.Shape == Enum.PartType.Ball and instance.Size.Magnitude <= 10 then
		return true
	end
	return false
end

local function classifyBall(instance)
	if instance:GetAttribute("VTRAuthoritativeMatchBall") == true then
		return "AUTHORITATIVE"
	end
	if instance:GetAttribute("VTRPredictionBallId") ~= nil or instance.Name == "VTRPredictedBall" then
		return "PREDICTED_VISUAL"
	end
	if instance.Name == "VTRBallShadow" then
		return "SHADOW"
	end
	if string.lower(instance.Name) == "matchball" and instance:IsA("BasePart") and instance.Anchored then
		return "MARKER_OR_STATIC"
	end
	return "BALL_LIKE"
end

local function describePart(part)
	local owner = "?"
	local ok, value = pcall(function()
		return part:GetNetworkOwner()
	end)
	if ok then
		owner = if value then value.Name else "server"
	end
	return string.format(
		"pos=%s vel=%s anchored=%s collide=%s touch=%s query=%s trans=%.2f localTrans=%.2f owner=%s",
		v3(part.Position),
		v3(part.AssemblyLinearVelocity),
		boolText(part.Anchored),
		boolText(part.CanCollide),
		boolText(part.CanTouch),
		boolText(part.CanQuery),
		round(part.Transparency, 2),
		round(part.LocalTransparencyModifier, 2),
		owner
	)
end

local function describeBall(instance)
	if instance:IsA("BasePart") then
		return describePart(instance)
	end
	if instance:IsA("Model") then
		local primary = instance.PrimaryPart
		local pivot = instance:GetPivot()
		return string.format("pivot=%s primary=%s attrs=[%s]", v3(pivot.Position), primary and primary.Name or "nil", attrSummary(instance))
	end
	return "class=" .. instance.ClassName
end

local function scanBalls(report, flags)
	local candidates = {}
	local authoritative = {}
	local predicted = {}
	for _, instance in Workspace:GetDescendants() do
		if isBallCandidate(instance) then
			local kind = classifyBall(instance)
			table.insert(candidates, {Instance = instance, Kind = kind})
			if kind == "AUTHORITATIVE" then
				table.insert(authoritative, instance)
			elseif kind == "PREDICTED_VISUAL" then
				table.insert(predicted, instance)
			end
		end
	end

	table.sort(candidates, function(a, b)
		local order = {AUTHORITATIVE = 1, PREDICTED_VISUAL = 2, BALL_LIKE = 3, MARKER_OR_STATIC = 4, SHADOW = 5}
		local ao = order[a.Kind] or 99
		local bo = order[b.Kind] or 99
		if ao == bo then
			return fullName(a.Instance) < fullName(b.Instance)
		end
		return ao < bo
	end)

	table.insert(report, "BALL CANDIDATES: " .. tostring(#candidates))
	if #authoritative == 0 then
		table.insert(flags, "NO_AUTHORITATIVE_BALL_FOUND")
	elseif #authoritative > 1 then
		table.insert(flags, "MULTIPLE_AUTHORITATIVE_BALLS=" .. tostring(#authoritative))
	end
	if #predicted > 1 then
		table.insert(flags, "MULTIPLE_PREDICTED_VISUAL_BALLS=" .. tostring(#predicted))
	end

	local now = os.clock()
	for index, entry in ipairs(candidates) do
		if index > 80 then
			table.insert(report, "  ... truncated " .. tostring(#candidates - 80) .. " more ball-like instances")
			break
		end
		local instance = entry.Instance
		local updatedAt = tonumber(instance:GetAttribute("VTRPredictionUpdatedAt"))
		local freshness = updatedAt and (" freshAge=" .. tostring(round(now - updatedAt, 2)) .. "s") or ""
		table.insert(report, string.format(
			"  [%s] %s :: %s%s :: attrs=[%s]",
			entry.Kind,
			fullName(instance),
			describeBall(instance),
			freshness,
			attrSummary(instance)
		))
	end

	for _, instance in ipairs(predicted) do
		local updatedAt = tonumber(instance:GetAttribute("VTRPredictionUpdatedAt"))
		if updatedAt and now - updatedAt < 2 then
			table.insert(flags, "FRESH_PREDICTED_BALL_VISIBLE=" .. fullName(instance))
		end
	end

	return candidates, authoritative, predicted
end

local function scanCamera(report, flags, authoritative)
	local camera = Workspace.CurrentCamera
	if not camera then
		table.insert(report, "CAMERA: unavailable in this context")
		return
	end
	local subject = camera.CameraSubject
	table.insert(report, string.format(
		"CAMERA: type=%s subject=%s cframePos=%s look=%s",
		tostring(camera.CameraType),
		subject and fullName(subject) or "nil",
		v3(camera.CFrame.Position),
		v3(camera.CFrame.LookVector)
	))
	if subject then
		local subjectRoot = subject
		if subject:IsA("Humanoid") and subject.Parent then
			subjectRoot = subject.Parent
		end
		if isBallCandidate(subjectRoot) and classifyBall(subjectRoot) ~= "AUTHORITATIVE" then
			table.insert(flags, "CAMERA_SUBJECT_IS_NON_AUTHORITATIVE_BALL=" .. fullName(subjectRoot))
		end
	end
	if #authoritative > 0 then
		local closestDistance = math.huge
		local closestName = ""
		for _, ball in ipairs(authoritative) do
			if ball:IsA("BasePart") then
				local distance = (camera.CFrame.Position - ball.Position).Magnitude
				if distance < closestDistance then
					closestDistance = distance
					closestName = fullName(ball)
				end
			end
		end
		if closestDistance < math.huge then
			table.insert(report, string.format("CAMERA_TO_ACTIVE_BALL: %.2f studs -> %s", closestDistance, closestName))
		end
	end
end

local function scanGui(report, flags)
	local localPlayer = Players.LocalPlayer
	if not localPlayer then
		table.insert(report, "PLAYER GUI: unavailable from server context")
		return
	end
	local playerGui = localPlayer:FindFirstChildOfClass("PlayerGui")
	if not playerGui then
		table.insert(report, "PLAYER GUI: none")
		return
	end
	table.insert(report, "INPUT / LOADING UI COVERS:")
	for _, name in INPUT_BLOCKING_GUIS do
		local gui = playerGui:FindFirstChild(name)
		if gui then
			local visible = if gui:IsA("ScreenGui") then gui.Enabled else ((gui :: any).Visible == true)
			table.insert(report, string.format("  %s class=%s visible/enabled=%s displayOrder=%s", fullName(gui), gui.ClassName, boolText(visible), tostring((gui :: any).DisplayOrder)))
			if visible and (name == "VTRMatchLoadSyncCover" or name == "VTRMatchBootCover" or name == "VTRPlayQueueScreen" or name == "VTRPlayTeleportCover") then
				table.insert(flags, "VISIBLE_INPUT_BLOCKING_COVER=" .. name)
			end
		end
	end
end

local function hasControlledAttributes(model)
	for _, name in {"controlledByUser", "VTRRankedControlUserId", "VTRCampaignControlUserId", "VTRFiveVFiveAssignedUserId", "VTRPlayControlledUserId"} do
		if model:GetAttribute(name) ~= nil then
			return true
		end
	end
	return false
end

local function scanPlayerModel(report, flags, model, label)
	local humanoid = model:FindFirstChildOfClass("Humanoid")
	local root = model:FindFirstChild("HumanoidRootPart")
	if not humanoid or not root or not root:IsA("BasePart") then
		return
	end
	local now = os.clock()
	local stunUntil = tonumber(model:GetAttribute("VTRStunnedUntil")) or tonumber(root:GetAttribute("VTRStunnedUntil")) or 0
	local actionUntil = tonumber(model:GetAttribute("VTRActionLockedUntil")) or tonumber(root:GetAttribute("VTRActionLockedUntil")) or 0
	table.insert(report, string.format(
		"  [%s] %s root=%s state=%s walk=%.2f jump=%.2f moveDir=%s anchored=%s platform=%s sit=%s autoRotate=%s attrs=[%s]",
		label,
		fullName(model),
		v3(root.Position),
		tostring(humanoid:GetState()),
		round(humanoid.WalkSpeed, 2),
		round(humanoid.JumpPower, 2),
		v3(humanoid.MoveDirection),
		boolText(root.Anchored),
		boolText(humanoid.PlatformStand),
		boolText(humanoid.Sit),
		boolText(humanoid.AutoRotate),
		attrSummary(model)
	))
	if root.Anchored then
		table.insert(flags, "CONTROLLED_ROOT_ANCHORED=" .. fullName(model))
	end
	if humanoid.PlatformStand or humanoid.Sit then
		table.insert(flags, "CONTROLLED_HUMANOID_LOCKED=" .. fullName(model))
	end
	if humanoid.WalkSpeed <= 0.1 then
		table.insert(flags, "CONTROLLED_WALKSPEED_ZERO=" .. fullName(model))
	end
	if model:GetAttribute("VTRForceIdle") == true then
		table.insert(flags, "CONTROLLED_FORCE_IDLE=" .. fullName(model))
	end
	if stunUntil > now then
		table.insert(flags, "CONTROLLED_STUNNED=" .. fullName(model) .. " remaining=" .. tostring(round(stunUntil - now, 2)))
	end
	if actionUntil > now then
		table.insert(flags, "CONTROLLED_ACTION_LOCKED=" .. fullName(model) .. " remaining=" .. tostring(round(actionUntil - now, 2)))
	end
end

local function scanMovement(report, flags)
	table.insert(report, "CONTROLLED PLAYER MODELS:")
	local count = 0
	local localPlayer = Players.LocalPlayer
	if localPlayer and localPlayer.Character then
		count += 1
		scanPlayerModel(report, flags, localPlayer.Character, "LOCAL_CHARACTER")
	end
	for _, model in Workspace:GetDescendants() do
		if model:IsA("Model") and hasControlledAttributes(model) and model:FindFirstChildOfClass("Humanoid") then
			if not (localPlayer and localPlayer.Character == model) then
				count += 1
				scanPlayerModel(report, flags, model, "MATCH_MODEL")
			end
		end
	end
	if count == 0 then
		table.insert(report, "  none found")
		table.insert(flags, "NO_CONTROLLED_PLAYER_MODEL_FOUND")
	end
end

local function scanWorlds(report)
	local worlds = {}
	for _, instance in Workspace:GetChildren() do
		if instance:IsA("Folder") or instance:IsA("Model") then
			local hasBall = false
			local hasPitch = instance:FindFirstChild("Pitch", true) ~= nil
			for _, descendant in instance:GetDescendants() do
				if descendant:IsA("BasePart") and descendant.Name == GameplayConfig.Ball.Name and descendant:GetAttribute("VTRAuthoritativeMatchBall") == true then
					hasBall = true
					break
				end
			end
			if hasBall or hasPitch or string.find(string.lower(instance.Name), "match", 1, true) or string.find(string.lower(instance.Name), "voltra", 1, true) then
				table.insert(worlds, instance)
			end
		end
	end
	table.insert(report, "MATCH WORLD CANDIDATES: " .. tostring(#worlds))
	for index, world in ipairs(worlds) do
		if index > 30 then
			table.insert(report, "  ... truncated " .. tostring(#worlds - 30) .. " more worlds")
			break
		end
		table.insert(report, string.format("  %s class=%s attrs=[%s]", fullName(world), world.ClassName, attrSummary(world)))
	end
end

function Diagnostics.Analyze(printReport)
	local report = {}
	local flags = {}
	table.insert(report, "=== VTR MATCH ENTITY DIAGNOSTICS ===")
	table.insert(report, "context=" .. (RunService:IsClient() and "CLIENT" or "SERVER") .. " time=" .. tostring(round(os.clock(), 2)))
	scanWorlds(report)
	local _, authoritative = scanBalls(report, flags)
	scanCamera(report, flags, authoritative)
	scanGui(report, flags)
	scanMovement(report, flags)
	table.insert(report, "FLAGS: " .. (#flags > 0 and table.concat(flags, " | ") or "none"))
	table.insert(report, "=== END VTR MATCH ENTITY DIAGNOSTICS ===")

	local output = table.concat(report, "\n")
	if printReport ~= false then
		print(output)
	end
	return {
		Output = output,
		Flags = flags,
	}
end

return Diagnostics

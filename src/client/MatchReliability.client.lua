local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local GameplayController = require(script.Parent.Gameplay.GameplayController)
local ReplayController = require(script.Parent.Gameplay.ReplayController)
local GoalModelResolver = require(ReplicatedStorage.VTR.Shared.GoalModelResolver)
local PenaltyConfig = require(ReplicatedStorage.VTR.Shared.PenaltyConfig)

if GameplayController.__VTRMatchReliabilityPatched == true then
	return
end
GameplayController.__VTRMatchReliabilityPatched = true

local function replayTeam(model)
	if not model or not model:IsA("Model") then
		return nil
	end
	local side = tostring(model:GetAttribute("VTRTeam") or "")
	if side == "Home" or side == "Away" then
		return side
	end
	return nil
end

local function replayFootballer(model)
	return replayTeam(model) ~= nil
		and model:FindFirstChild("HumanoidRootPart") ~= nil
		and model:FindFirstChildOfClass("Humanoid") ~= nil
end

local function replayRosterComplete(controller)
	controller:_refreshActiveModels(true)
	local expected = controller.ExpectedTeamCounts or {}
	local actual = controller.TeamModelCounts or {}
	for _, side in {"Home", "Away"} do
		local target = tonumber(expected[side]) or 0
		if target > 0 and (tonumber(actual[side]) or 0) < target then
			return false
		end
	end
	return true
end

local function disconnect(connection)
	if connection then
		connection:Disconnect()
	end
end

local function restartReplayRecording(controller)
	if controller.Destroyed or controller.GoalClipSealed or controller.Replay and controller.Replay.Playing then
		return false
	end
	controller:_refreshActiveModels(true)
	controller:_startRecording()
	controller.ReliabilityRosterReady = replayRosterComplete(controller)
	return true
end

local function connectReplayWorld(controller)
	if controller.ReliabilityWorldConnection then
		return
	end
	if not controller.World and controller.WorldName ~= "" then
		controller.World = Workspace:FindFirstChild(controller.WorldName)
	end
	if not controller.World then
		return
	end
	controller.ReliabilityWorldConnection = controller.World.DescendantAdded:Connect(function(instance)
		local model = instance:IsA("Model") and instance or instance:FindFirstAncestorOfClass("Model")
		if not replayFootballer(model) or controller.ActiveModelSeen[model] then
			return
		end
		controller.ReliabilityRosterGeneration = (tonumber(controller.ReliabilityRosterGeneration) or 0) + 1
		local generation = controller.ReliabilityRosterGeneration
		task.delay(0.35, function()
			if controller.Destroyed or generation ~= controller.ReliabilityRosterGeneration then
				return
			end
			restartReplayRecording(controller)
		end)
	end)
end

local originalReplayNew = ReplayController.new
function ReplayController.new(data, ball)
	local controller = originalReplayNew(data, ball)
	controller.ReliabilityRosterGeneration = 0
	controller.ReliabilityRosterReady = replayRosterComplete(controller)
	connectReplayWorld(controller)
	if not controller.ReliabilityRosterReady then
		if controller.Replay and controller.Replay.Recording then
			controller.Replay:StopRecording()
		end
		controller.ReliabilityRosterTask = task.spawn(function()
			local deadline = os.clock() + 10
			while not controller.Destroyed do
				connectReplayWorld(controller)
				local complete = replayRosterComplete(controller)
				if complete or os.clock() >= deadline then
					restartReplayRecording(controller)
					break
				end
				task.wait(0.1)
			end
		end)
	end
	return controller
end

local originalSealGoalClip = ReplayController.SealGoalClip
function ReplayController:SealGoalClip()
	if self.ReliabilityRosterReady == true and replayRosterComplete(self) then
		return originalSealGoalClip(self)
	end
	self.GoalClipSealed = false
end

local originalPlayGoalReplay = ReplayController.PlayGoalReplay
function ReplayController:PlayGoalReplay(onFinished)
	if self.ReliabilityRosterReady ~= true or not replayRosterComplete(self) then
		if onFinished then
			onFinished()
		end
		return false
	end
	return originalPlayGoalReplay(self, onFinished)
end

local originalReplayDestroy = ReplayController.Destroy
function ReplayController:Destroy()
	disconnect(self.ReliabilityWorldConnection)
	self.ReliabilityWorldConnection = nil
	self.ReliabilityRosterGeneration = (tonumber(self.ReliabilityRosterGeneration) or 0) + 1
	self.ReliabilitySealGeneration = (tonumber(self.ReliabilitySealGeneration) or 0) + 1
	return originalReplayDestroy(self)
end

local originalGameplayNew = GameplayController.new
function GameplayController.new(...)
	local controller = originalGameplayNew(...)
	local token = {}
	controller.ReliabilityBallToken = token
	task.spawn(function()
		while controller.ReliabilityBallToken == token do
			task.wait(0.2)
			if controller.Active and controller._resolveAuthoritativeBall and controller._setMatchBall then
				local matchData = controller.MatchData or {}
				local ball = controller:_resolveAuthoritativeBall({
					WorldName = matchData.WorldName,
					MatchSessionId = matchData.MatchSessionId,
				})
				if ball and ball.Parent and ball ~= controller.Ball then
					controller:_setMatchBall(ball)
				elseif ball and ball.Parent and controller._quarantineDuplicateMatchBalls then
					controller:_quarantineDuplicateMatchBalls()
				end
			end
		end
	end)
	return controller
end

local originalGameplayDestroy = GameplayController.Destroy
if originalGameplayDestroy then
	function GameplayController:Destroy(...)
		self.ReliabilityBallToken = nil
		return originalGameplayDestroy(self, ...)
	end
end

local originalMobileAimPayload = GameplayController._mobileAimPayload
function GameplayController:_mobileAimPayload(kind, charge, root)
	local penaltyAction = kind == "Shot" or kind == "GamepadShot"
	local penaltyMode = self.SetPieceMode == "Penalty" or self.SetPieceMode == "PenaltyDefense"
	if not penaltyAction or not penaltyMode or not self.Camera or not self.Camera.PitchCFrame or not self.Input or not self.Input.MobileAimVector then
		return originalMobileAimPayload(self, kind, charge, root)
	end
	local vector = self.Input:MobileAimVector(kind)
	if not vector or vector.Magnitude <= 0.08 then
		return nil
	end
	local goalSign = tonumber(self.Ball and self.Ball:GetAttribute("VTRPenaltyGoalSign")) or self.SetPieceGoalSign or (self.ControlledSide == "Home" and -1 or 1)
	local rectangle = GoalModelResolver.ResolveByAttackSign(goalSign, self.Camera.PitchCFrame, self.Camera.Width, self.Camera.Length)
	local camera = Workspace.CurrentCamera
	local orientation = camera and camera.CFrame.RightVector:Dot(rectangle.Right) >= 0 and 1 or -1
	local width = rectangle.RightBound - rectangle.Left
	local height = rectangle.Top - rectangle.Bottom
	local horizontal = rectangle.Left + width * math.clamp(0.5 + vector.X * orientation * 0.46, 0.04, 0.96)
	local vertical = rectangle.Bottom + height * math.clamp(0.52 + vector.Y * 0.42, 0.08, 0.94)
	local position = GoalModelResolver.Point(rectangle, horizontal, vertical)
	local slot = PenaltyConfig.SlotFromGoalPoint(self.Camera.PitchCFrame, self.Camera.Length, goalSign, position, self.Camera.Width)
	self.PenaltyAimSlot = slot
	self.PenaltyAimPoint = position
	local offset = position - root.Position
	local direction = offset.Magnitude > 0.01 and offset.Unit or self.Camera:Aim("Shot")
	return {
		Direction = direction,
		Position = position,
		GoalTarget = true,
		TargetModel = nil,
		PenaltySlot = slot,
		PenaltyDefense = self.SetPieceMode == "PenaltyDefense",
		PenaltyAttempt = self.PenaltyAttempt,
	}
end

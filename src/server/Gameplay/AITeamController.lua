--!strict
local AIContextBuilder = require(script.Parent.AIContextBuilder)
local AIPhaseService = require(script.Parent.AIPhaseService)
local AIAssignmentService = require(script.Parent.AIAssignmentService)
local AIMovementService = require(script.Parent.AIMovementService)
local AIPlayerBrain = require(script.Parent.AIPlayerBrain)
local AIDebugService = require(script.Parent.AIDebugService)
local AIDifficultyService = require(script.Parent.AIDifficultyService)
local AITacticalStyleService = require(script.Parent.AITacticalStyleService)
local AITacticalStoryService = require(script.Parent.AITacticalStoryService)
local RunService = game:GetService("RunService")

local Service = {}
Service.__index = Service

function Service.new(teams: any, formations: any, pitchCFrame: CFrame, width: number, length: number, ball: BasePart, possession: any, ballService: any, difficultyName: string, tactics: any?, executor: any)
	local homeTactics = type(tactics) == "table" and tactics.HomeTactics or tactics
	local awayTactics = type(tactics) == "table" and tactics.AwayTactics or tactics
	local homeStyle = AITacticalStyleService.new(homeTactics)
	local awayStyle = AITacticalStyleService.new(awayTactics)
	local difficulty = AIDifficultyService.Resolve(difficultyName, Random.new())
	local self = setmetatable({
		Teams = teams,
		Formations = formations,
		PitchCFrame = pitchCFrame,
		Width = width,
		Length = length,
		Ball = ball,
		Possession = possession,
		BallService = ballService,
		Half = 1,
		ExternalPhase = nil,
		Style = homeStyle,
		Styles = {Home = homeStyle, Away = awayStyle},
		Difficulty = difficulty,
		Phase = AIPhaseService.new(),
		Assignments = {
			Home = AIAssignmentService.new(homeStyle),
			Away = AIAssignmentService.new(awayStyle),
		},
		Movement = AIMovementService.new(executor),
		Brain = {
			Home = AIPlayerBrain.new(ballService, homeStyle, difficulty),
			Away = AIPlayerBrain.new(ballService, awayStyle, difficulty),
		},
		Debug = AIDebugService.new(),
		Stories = AITacticalStoryService.new(),
		Accum = {Phase = 0.16, Assignment = 0.12, OnBall = 0.04, Movement = 0.03, Debug = 0.25},
		Phases = {Home = "LooseBall", Away = "LooseBall"},
		CurrentAssignments = {Home = {}, Away = {}},
		LastContext = nil,
		WasLive = false,
		LastDebugLive = nil,
		LastDebugOwner = nil,
		PressState = {
			LastOwner = nil,
			LastOwnerSide = nil,
			Primary = {Home = nil, Away = nil},
			PrimaryOwner = {Home = nil, Away = nil},
			Shadow = {},
		},
		ManualTackleSides = {},
		FirstMatchAssistance = nil,
		LastPassStateKey = "",
		ReceiverRouteSequence = 0,
	}, Service)
	local function routeReceiver(model: Model, target: Vector3, passKind: string?, execution: any)
		self:_routeReceiverBeforePass(model, target, passKind, execution)
	end
	self.Brain.Home:SetImmediateReceiverRoute(routeReceiver)
	self.Brain.Away:SetImmediateReceiverRoute(routeReceiver)
	return self
end

function Service:_routeReceiverBeforePass(model: Model, target: Vector3, passKind: string?, execution: any)
	if typeof(target) ~= "Vector3" or not model or not model.Parent then return end
	local modelRoot = model:FindFirstChild("HumanoidRootPart") :: BasePart?
	local humanoid = model:FindFirstChildOfClass("Humanoid")
	if not modelRoot or not humanoid or humanoid.Health <= 0 then return end
	local side = tostring(model:GetAttribute("VTRTeam") or "")
	local sprint = model:GetAttribute("VTRReceiveRouteSprintRequested") == true or tostring(passKind or "") == "Lofted" or (target - modelRoot.Position).Magnitude > 7
	local forcedUntil = (self.LastContext and self.LastContext.Now or os.clock()) + math.clamp((tonumber(execution and execution.BallETA) or 0.9) + 1.2, 1.35, 4.8)
	local assignment = {
		PrimaryAssignment = "ReceivePass",
		TargetWorld = target,
		MovementTarget = target,
		FaceWorld = self.Ball and self.Ball.Position or target,
		MovementUrgency = 1,
		SprintAllowed = sprint,
		Phase = "PassReception",
		SprintConservation = 0,
		ForcedReceiver = true,
	}
	if self.CurrentAssignments[side] then
		self.CurrentAssignments[side][model] = assignment
	end
	self.Movement.State[model] = nil
	self.ReceiverRouteSequence = (tonumber(self.ReceiverRouteSequence) or 0) + 1
	local ticket = "ReceivePass:PreKick:" .. tostring(self.ReceiverRouteSequence)
	self.Movement.Executor:SetCommand(model, {
		Target = Vector3.new(target.X, modelRoot.Position.Y, target.Z),
		Urgency = 1,
		LocomotionMode = sprint and "SprintBurst" or "Run",
		SprintAllowed = sprint,
		SprintRequired = sprint,
		Essential = true,
		BurstMaximumSeconds = 3.4,
		RecoveryMinimumSeconds = 0.45,
		MinimumEnergy = 5,
		AssignmentId = ticket,
		RunTicketId = ticket,
		FaceTarget = self.Ball and self.Ball.Position or target,
	})
	model:SetAttribute("currentAssignment", "ReceivePass")
	model:SetAttribute("AIAssignment", "ReceivePass")
	model:SetAttribute("targetPosition", target)
	model:SetAttribute("MovementTarget", target)
	model:SetAttribute("SupportRole", "ReceivePass")
	model:SetAttribute("AttackAssignment", "ReceivePass")
	model:SetAttribute("TeamPhase", "PassReception")
	model:SetAttribute("MovementMode", sprint and "SprintBurst" or "Run")
	model:SetAttribute("VTRReceiveTarget", target)
	model:SetAttribute("VTRReceiveIntercept", target)
	model:SetAttribute("VTRPreparingReceive", true)
	model:SetAttribute("VTRReceiveCommitted", true)
	model:SetAttribute("VTRReceiveHardLock", true)
	model:SetAttribute("VTRReceiveHardLockUntil", forcedUntil)
	model:SetAttribute("VTRForcedPassReceiver", true)
	model:SetAttribute("VTRForcedReceiveUntil", forcedUntil)
	model:SetAttribute("VTRAITargetedPass", true)
	model:SetAttribute("VTRAIAlternatePassChaser", false)
	model:SetAttribute("VTRRunTicketId", nil)
	model:SetAttribute("VTRRunApproved", false)
	model:SetAttribute("VTRRunKind", nil)
	model:SetAttribute("VTRRunTrigger", nil)
	model:SetAttribute("VTRRunTarget", nil)
	model:SetAttribute("VTRRunExpiry", nil)
	model:SetAttribute("VTRSupportRun", nil)
	model:SetAttribute("VTRSupportKind", nil)
	model:SetAttribute("AIDefensiveDuty", nil)
	model:SetAttribute("AIIncomingPassDuty", nil)
	model:SetAttribute("VTRAIMovementIntensity", 1)
	model:SetAttribute("VTRAIIntentionUntil", forcedUntil)
end

local function debugEnabled(): boolean
	return workspace:GetAttribute("VTRKickoffDebug") == true and (RunService:IsStudio() or game.PrivateServerId ~= "")
end

local function debugKickoff(message: string, ...: any)
	if debugEnabled() then
		print("[VTR KICKOFF][AI] " .. message, ...)
	end
end

function Service:_attackSigns(): {[string]: number}
	local home = (self.Half or 1) >= 2 and 1 or -1
	return {Home = home, Away = -home}
end

function Service:SetHalf(half: number?)
	local nextHalf = half or 1
	if self.Half ~= nextHalf then
		self.CurrentAssignments = {Home = {}, Away = {}}
		self.Phases = {Home = "LooseBall", Away = "LooseBall"}
		self.Movement:Clear()
		self.Brain.Home:Clear()
		self.Brain.Away:Clear()
		if self.Stories then self.Stories:Reset() end
	end
	self.Half = nextHalf
end

function Service:SetExternalPhase(phase: string?)
	self.ExternalPhase = phase
end

function Service:SetManualTackleSides(sides: {[string]: boolean}?)
	self.ManualTackleSides = sides or {}
end

function Service:ResetFootballer(model: Model)
		self.Movement.State[model] = nil
	self.Movement.Executor:Clear(model)
	for _, side in {"Home", "Away"} do
		local assignmentService = self.Assignments[side]
		if assignmentService and assignmentService.RunCoordinator then assignmentService.RunCoordinator.Tickets[model] = nil end
		local brain = self.Brain[side]
		if brain then brain.NextDecision[model] = nil;brain.CarrySince[model] = nil;brain.LastAction[model] = nil end
		self.CurrentAssignments[side][model] = nil
	end
	for _, attribute in {"VTRAISprintRequested", "VTRReceiveTarget", "VTRPreparingReceive", "VTRReceiveUntil", "VTRReceiveRouteSprintRequested", "VTRAIAlternatePassChaser", "AIMiddlePassMistakeMemory"} do model:SetAttribute(attribute, nil) end
end

function Service:SetFirstMatchAssistance(active: boolean)
	self.FirstMatchAssistance = active and {RestoreStartedAt = nil} or nil
end

function Service:BeginFirstMatchRestoration()
	if self.FirstMatchAssistance then
		self.FirstMatchAssistance.RestoreStartedAt = os.clock()
	end
end

function Service:_firstMatchBlend(now: number): number
	local state = self.FirstMatchAssistance
	if not state then return 0 end
	local blend = AIDifficultyService.FirstMatchBlend(state.RestoreStartedAt, now)
	if blend <= 0 then self.FirstMatchAssistance = nil end
	return blend
end

function Service:UpdateTactics(side: string, tactics: any)
	local targetSide = side == "Away" and "Away" or "Home"
	local style = AITacticalStyleService.new(tactics)
	self.Styles[targetSide] = style
	self.Assignments[targetSide] = AIAssignmentService.new(style)
	self.Brain[targetSide] = AIPlayerBrain.new(self.BallService, style, self.Difficulty)
	self.Brain[targetSide]:SetImmediateReceiverRoute(function(model: Model, target: Vector3, passKind: string?, execution: any)
		self:_routeReceiverBeforePass(model, target, passKind, execution)
	end)
	self.CurrentAssignments[targetSide] = {}
	if self.Stories then self.Stories:Reset(targetSide) end
end

function Service:_isLive(): boolean
	return self.ExternalPhase == nil or self.ExternalPhase == "Live" or self.ExternalPhase == "IN PLAY"
end

function Service:_context(): any
	local context = AIContextBuilder.Build(self.Teams, self.Formations, self.PitchCFrame, self.Width, self.Length, self.Ball, self.Possession, self:_attackSigns())
	context.FirstMatchAssistance = self:_firstMatchBlend(context.Now or os.clock())
	context.FirstMatchPassTempoCap = AIDifficultyService.FirstMatchPassTempoCap(context.FirstMatchAssistance)
	return context
end

function Service:_updatePressState(context: any)
	local owner = context.Owner
	local side = context.OwnerSide
	local firstMatchAssistance = math.clamp(tonumber(context.FirstMatchAssistance) or 0, 0, 1)
	context.DefensivePress = {Home = {}, Away = {}}
	context.PressPaused = {Home = false, Away = false}
	local now = context.Now
	for model, shadow in pairs(self.PressState.Shadow) do
		if not model.Parent or (shadow.Until or 0) <= now then
			self.PressState.Shadow[model] = nil
		end
	end
	for _, defendingSide in ipairs({"Home", "Away"}) do
		local press = context.DefensivePress[defendingSide]
		local defending = owner and side and side ~= defendingSide
		local ballPitch = context.BallTeam[defendingSide]
		local ownerInfo = owner and context.Players[owner] or nil
		local strikerInDefensiveThird = ownerInfo and ownerInfo.Role == "ST" and ownerInfo.Pitch.Z <= (742 / 3)
		local trigger = defending and (ballPitch.Z <= 192 - firstMatchAssistance * 82 or strikerInDefensiveThird and firstMatchAssistance < .45)
		if not trigger then
			self.PressState.Primary[defendingSide] = nil
			self.PressState.PrimaryOwner[defendingSide] = nil
			continue
		end
		if not ownerInfo then
			continue
		end
		local current = self.PressState.Primary[defendingSide]
		local currentOwner = self.PressState.PrimaryOwner[defendingSide]
		if current and currentOwner and currentOwner ~= owner then
			self.PressState.Shadow[current] = {Target = currentOwner, Until = now + 1}
			current = nil
		end
		if not current or not current.Parent or current:GetAttribute("VTRSentOff") == true or current:GetAttribute("VTRRedCard") == true then
			local bestMidfielder, bestMidDistance = nil, math.huge
			local bestDefender, bestDefDistance = nil, math.huge
			for _, info in ipairs(context.Teams[defendingSide].List) do
				if info.Root and not info.IsGoalkeeper and self.PressState.Shadow[info.Model] == nil then
					local role = info.Role
					local eligibleMid = role == "CDM" or role == "CM" or role == "CAM"
					local eligibleDef = role == "Fullback" or role == "CB"
					if eligibleMid or eligibleDef then
						local delta = info.World - ownerInfo.World
						local distance = Vector3.new(delta.X, 0, delta.Z).Magnitude
						if eligibleMid and distance < bestMidDistance then
							bestMidfielder, bestMidDistance = info.Model, distance
						elseif eligibleDef and distance < bestDefDistance then
							bestDefender, bestDefDistance = info.Model, distance
						end
					end
				end
			end
			current = bestMidfielder or bestDefender
			self.PressState.Primary[defendingSide] = current
			self.PressState.PrimaryOwner[defendingSide] = owner
		end
		press.Active = current ~= nil
		press.Primary = current
		press.Owner = owner
		press.Shadow = self.PressState.Shadow
	end
end

function Service:Step(dt: number)
	local live = self:_isLive()
	if self.LastDebugLive ~= live then
		self.LastDebugLive = live
		debugKickoff("live state changed", "live", live, "externalPhase", self.ExternalPhase)
	end
	if not live then
		if self.WasLive then
			for _, side in ipairs({"Home", "Away"}) do
				for _, model in ipairs(self.Teams[side] or {}) do
					self.Movement.Executor:Clear(model)
				end
			end
			self.CurrentAssignments = {Home = {}, Away = {}}
			self.Brain.Home:Clear()
			self.Brain.Away:Clear()
			self.Movement:Clear()
		end
		self.WasLive = false
		return
	end
	self.WasLive = true

	local context = self:_context()
	context.ManualTackleSides = self.ManualTackleSides
	self:_updatePressState(context)
	self.LastContext = context
	local passStateKey = context.PassInFlight and (tostring(self.Ball:GetAttribute("VTRPassStartedAt") or "") .. ":" .. tostring(self.Ball:GetAttribute("VTRPassReceiver") or "") .. ":" .. tostring(self.Ball:GetAttribute("VTRTrajectoryId") or "")) or ""
	local passStateChanged = passStateKey ~= self.LastPassStateKey
	self.LastPassStateKey = passStateKey
	local urgentBallState = context.PassInFlight or context.LooseBall
	if context.Owner ~= self.LastDebugOwner then
		self.LastDebugOwner = context.Owner
		debugKickoff("context owner changed", "owner", context.Owner and context.Owner.Name or "nil", "ownerSide", context.OwnerSide or "nil", "loose", context.LooseBall, "motion", context.MotionKind)
	end
	for _, side in ipairs({"Home", "Away"}) do
		for _, model in ipairs(self.Teams[side] or {}) do
			if model:GetAttribute("VTRSentOff") ~= true and model:GetAttribute("VTRRedCard") ~= true then
				if model:GetAttribute("aiControlled") == true then
					if model:GetAttribute("controlledByUser") == true then model:SetAttribute("controlledByUser", false) end
					if model:GetAttribute("VTRUserId") ~= nil then model:SetAttribute("VTRUserId", nil) end
				end
				if model:GetAttribute("VTRForceIdle") == true then model:SetAttribute("VTRForceIdle", nil) end
				if model:GetAttribute("VTRFrozenIdle") == true then model:SetAttribute("VTRFrozenIdle", nil) end
				if model:GetAttribute("VTRSetPieceWall") == true then model:SetAttribute("VTRSetPieceWall", nil) end
				if model:GetAttribute("VTRPresentationState") ~= nil then model:SetAttribute("VTRPresentationState", nil) end
			end
		end
	end

	if context.LooseBall then
		self.Phases = self.Phase:Update(context, true)
		if self.Stories then self.Stories:Step(context, self.Styles, self.Phases) end
		self.CurrentAssignments = {
			Home = self.Assignments.Home:BuildSide(context, "Home", "LooseBall"),
			Away = self.Assignments.Away:BuildSide(context, "Away", "LooseBall"),
		}
		self.Accum.Phase = 0
		self.Accum.Assignment = 0
	end

	self.Accum.Phase += dt
	if self.Accum.Phase >= 0.16 then
		self.Accum.Phase = 0
		self.Phases = self.Phase:Update(context, true)
	end
	if self.Stories then
		self.Stories:Step(context, self.Styles, self.Phases)
	end

	self.Accum.Assignment += dt
	if urgentBallState or passStateChanged or self.Accum.Assignment >= 0.12 or not next(self.CurrentAssignments.Home) then
		self.Accum.Assignment = 0
		self.CurrentAssignments = {
			Home = self.Assignments.Home:BuildSide(context, "Home", self.Phases.Home or "LooseBall"),
			Away = self.Assignments.Away:BuildSide(context, "Away", self.Phases.Away or "LooseBall"),
		}
		if debugEnabled() and context.Owner and (tonumber(context.Owner:GetAttribute("VTRKickoffReturnUntil")) or 0)>context.Now then
			local debugAt=tonumber(context.Owner:GetAttribute("VTRKickoffAIDebugAt"))or 0
			if context.Now-debugAt>.35 then
				context.Owner:SetAttribute("VTRKickoffAIDebugAt",context.Now)
				for model,assignment in pairs(self.CurrentAssignments[context.OwnerSide=="Home"and"Away"or"Home"])do
					if assignment.PrimaryAssignment=="PressBallCarrier"or assignment.PrimaryAssignment=="ContainBallCarrier"or assignment.PrimaryAssignment=="CoverPresser"then
						local root=model:FindFirstChild("HumanoidRootPart")::BasePart?
						local ownerRoot=context.Owner:FindFirstChild("HumanoidRootPart")::BasePart?
						debugKickoff("defensive pressure assigned","defender",model.Name,"assignment",assignment.PrimaryAssignment,"distance",root and ownerRoot and math.floor((root.Position-ownerRoot.Position).Magnitude*10)/10 or "n/a","target",assignment.MovementTarget)
					end
				end
			end
		end
	end

	self.Accum.OnBall += dt
	if self.Accum.OnBall >= 0.04 then
		self.Accum.OnBall = 0
		self.Brain.Home:StepSide(context, self.CurrentAssignments, "Home")
		self.Brain.Away:StepSide(context, self.CurrentAssignments, "Away")
	end

	self.Accum.Movement += dt
	if self.Accum.Movement >= 0.03 then
		self.Accum.Movement = 0
		for _, side in ipairs({"Home", "Away"}) do
			for model, assignment in pairs(self.CurrentAssignments[side]) do
				local info = context.Players[model]
				if info and assignment then
					self.Movement:Apply(info, assignment, context, dt)
				end
			end
		end
	end
	self.Movement:Step(dt)

	self.Accum.Debug += dt
	if self.Accum.Debug >= 0.25 then
		self.Accum.Debug = 0
		self.Debug:Update(context, self.CurrentAssignments)
	end
end

function Service:Destroy()
	self.Debug:Destroy()
	self.Movement:Clear()
	self.Brain.Home:Clear()
	self.Brain.Away:Clear()
end

return Service

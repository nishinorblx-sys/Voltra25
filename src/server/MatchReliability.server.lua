local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local HttpService = game:GetService("HttpService")

local RuntimeService = require(script.Parent.Gameplay.MatchRuntimeService)
local MatchSetupService = require(script.Parent.Services.MatchSetupService)
local SetPieceService = require(script.Parent.Gameplay.SetPieceService)
local BallFactoryService = require(script.Parent.Gameplay.BallFactoryService)
local MatchCharacterFactory = require(script.Parent.Gameplay.MatchCharacterFactory)
local GoalShotPassThroughService = require(script.Parent.Gameplay.GoalShotPassThroughService)
local GoalModelResolver = require(ReplicatedStorage.VTR.Shared.GoalModelResolver)
local PenaltyConfig = require(ReplicatedStorage.VTR.Shared.PenaltyConfig)
local GameplayConfig = require(ReplicatedStorage.VTR.Shared.GameplayConfig)

if RuntimeService.__VTRMatchReliabilityPatched == true then
	return
end
RuntimeService.__VTRMatchReliabilityPatched = true

local setPieceSessions = setmetatable({}, {__mode = "k"})
local preparedSessions = setmetatable({}, {__mode = "k"})

local originalCharacterCreate = MatchCharacterFactory.Create
function MatchCharacterFactory.Create(data, team, side, index, kit)
	local model = originalCharacterCreate(data, team, side, index, kit)
	model.Archivable = true
	pcall(function()
		model.ModelStreamingMode = Enum.ModelStreamingMode.Persistent
	end)
	local identity = tostring(model:GetAttribute("playerId") or model:GetAttribute("VTRPlayerId") or model.Name)
	model:SetAttribute("VTRReplayId", tostring(side) .. ":" .. tostring(index) .. ":" .. identity)
	model:SetAttribute("VTRReplayIndex", index)
	model:SetAttribute("VTRReplayTeam", side)
	return model
end

local function deepCopy(value, seen)
	if type(value) ~= "table" then
		return value
	end
	seen = seen or {}
	if seen[value] then
		return seen[value]
	end
	local result = {}
	seen[value] = result
	for key, item in value do
		result[deepCopy(key, seen)] = deepCopy(item, seen)
	end
	return result
end

local function modelRoot(model)
	if not model or not model.Parent then
		return nil
	end
	local root = model:FindFirstChild("HumanoidRootPart")
	return root and root:IsA("BasePart") and root or nil
end

local function isGoalkeeper(model)
	return tostring(model and model:GetAttribute("position") or "") == "GK"
		or model and model:GetAttribute("IsGoalkeeper") == true
		or model and model:GetAttribute("Goalkeeper") == true
		or model and model:GetAttribute("VTRGoalkeeper") == true
end

local function getGoalkeeper(team)
	for _, model in team or {} do
		if model and model.Parent and isGoalkeeper(model) then
			return model
		end
	end
	return nil
end

local function setServerNetworkOwner(ball)
	if not ball or not ball.Parent then
		return
	end
	pcall(function()
		ball:SetNetworkOwner(nil)
	end)
end

local function fireClient(runtime, player, payload)
	if runtime and runtime.State and player and player.Parent == Players then
		runtime.State:FireClient(player, payload)
	end
end

local function fireSession(runtime, session, payload)
	for _, participant in session and session.Players or {} do
		fireClient(runtime, participant, payload)
	end
end

local function authoritativeBallCandidate(instance)
	return instance:IsA("BasePart")
		and instance:GetAttribute("VTRStaticMatchBallQuarantined") ~= true
		and (
			instance:GetAttribute("VTRAuthoritativeMatchBall") == true
			or instance:GetAttribute("VTRMatchBallId") ~= nil
			or instance.Name == GameplayConfig.Ball.Name
		)
end

local function rebindBallObject(object, ball)
	if type(object) == "table" then
		object.Ball = ball
	end
end

local function rebindSessionBall(session, ball)
	if not session or not ball or not ball.Parent then
		return nil
	end
	local world = session.World
	if not world then
		return nil
	end
	local previous = world.Ball
	local changed = previous ~= ball
	world.Ball = ball
	ball:SetAttribute("VTRAuthoritativeMatchBall", true)
	ball:SetAttribute("VTRBallRoot", true)
	ball:SetAttribute("VTRMatchWorldName", world.Folder and world.Folder.Name or nil)
	if ball:GetAttribute("VTRMatchBallId") == nil then
		ball:SetAttribute("VTRMatchBallId", HttpService:GenerateGUID(false))
	end
	if session.Ranked == true then
		ball:SetAttribute("VTRRankedMatch", true)
	end
	ball.CanCollide = true
	ball.CanTouch = true
	ball.CanQuery = true
	setServerNetworkOwner(ball)
	rebindBallObject(session.BallService, ball)
	rebindBallObject(session.Possession, ball)
	rebindBallObject(session.TeamControl, ball)
	rebindBallObject(session.Grounding, ball)
	rebindBallObject(session.Goals, ball)
	rebindBallObject(session.Goalkeepers, ball)
	rebindBallObject(session.OutOfBounds, ball)
	rebindBallObject(session.AI, ball)
	rebindBallObject(session.Offside, ball)
	if session.SetPieces then
		session.SetPieces.World = session.SetPieces.World or world
		session.SetPieces.World.Ball = ball
		session.SetPieces.BallService = session.BallService
	end
	if session.BallService then
		rebindBallObject(session.BallService.PassReception, ball)
		rebindBallObject(session.BallService.Curve, ball)
		rebindBallObject(session.BallService.Controller, ball)
		rebindBallObject(session.BallService.GoalkeeperService, ball)
		rebindBallObject(session.BallService.OutOfBounds, ball)
		session.BallService.LastContactBallPosition = ball.Position
		if session.BallService.Raycast then
			local excluded = {ball}
			for _, model in session.Models or {} do
				table.insert(excluded, model)
			end
			session.BallService.Raycast.FilterDescendantsInstances = excluded
		end
		if changed then
			session.BallService.ActiveTrajectory = nil
			session.BallService.PassPlan = nil
			session.BallService.ShotPlan = nil
			session.BallService.PassTargetPoint = nil
			session.BallService.ExpectedReceiver = nil
		end
	end
	if changed and session.Possession then
		session.Possession:Reset()
	end
	local canonicalWorld = tostring(ball:GetAttribute("VTRReliabilityCanonicalWorld") or "")
	if world.Folder and (changed or canonicalWorld ~= world.Folder.Name) then
		pcall(function()
			BallFactoryService.EnforceSingle(world.Folder, ball)
		end)
		ball:SetAttribute("VTRReliabilityCanonicalWorld", world.Folder.Name)
	end
	return ball
end

local function ensureCanonicalBall(session)
	if not session or session.Ended or not session.World then
		return nil
	end
	local world = session.World
	local current = world.Ball
	local ball = current and current.Parent and current:IsA("BasePart") and current or nil
	if not ball or ball:GetAttribute("VTRAuthoritativeMatchBall") ~= true then
		local folder = world.Folder
		if folder then
			local expectedId = ball and tostring(ball:GetAttribute("VTRMatchBallId") or "") or ""
			for _, descendant in folder:GetDescendants() do
				if authoritativeBallCandidate(descendant) then
					if not ball then
						ball = descendant
					end
					if descendant:GetAttribute("VTRAuthoritativeMatchBall") == true then
						if expectedId == "" or tostring(descendant:GetAttribute("VTRMatchBallId") or "") == expectedId then
							ball = descendant
							break
						end
					end
				end
			end
		end
	end
	if not ball and world.Folder and typeof(world.PitchCFrame) == "CFrame" then
		ball = BallFactoryService.Create(world.Folder, world.PitchCFrame * CFrame.new(0, 1.3, 0))
	end
	return ball and rebindSessionBall(session, ball) or nil
end

local function releaseFootballer(model)
	if not model or not model.Parent then
		return
	end
	for _, attribute in {
		"VTRFrozen",
		"VTRFrozenIdle",
		"VTRForceIdle",
		"VTRTutorialFrozen",
		"VTRWorldPaused",
		"VTRStunnedUntil",
		"VTRCannotRecoverBallUntil",
		"VTRNoBallUntil",
		"VTRNoAutoPassUntil",
	} do
		model:SetAttribute(attribute, nil)
	end
	local root = modelRoot(model)
	if root then
		root.Anchored = false
		root.AssemblyLinearVelocity = Vector3.zero
		root.AssemblyAngularVelocity = Vector3.zero
	end
	local humanoid = model:FindFirstChildOfClass("Humanoid")
	if humanoid then
		humanoid.PlatformStand = false
		humanoid.Sit = false
		humanoid.AutoRotate = true
		if humanoid.WalkSpeed <= 0 then
			humanoid.WalkSpeed = 16
		end
		humanoid:ChangeState(Enum.HumanoidStateType.Running)
	end
end

local function markReplayModels(session)
	local worldName = session.World and session.World.Folder and session.World.Folder.Name or "Match"
	for _, side in {"Home", "Away"} do
		for index, model in session.Teams and session.Teams[side] or {} do
			if model and model.Parent then
				model.Archivable = true
				pcall(function()
					model.ModelStreamingMode = Enum.ModelStreamingMode.Persistent
				end)
				local identity = tostring(model:GetAttribute("playerId") or model:GetAttribute("VTRPlayerId") or model.Name)
				model:SetAttribute("VTRReplayId", worldName .. ":" .. side .. ":" .. tostring(index) .. ":" .. identity)
				model:SetAttribute("VTRReplayIndex", index)
				model:SetAttribute("VTRReplayTeam", side)
			end
		end
	end
	for _, participant in session.Players or {} do
		if participant and participant.Parent == Players then
			local active = session.TeamControl and session.TeamControl:GetActive(participant) or nil
			local focus = modelRoot(active) or session.World and session.World.Ball
			if focus then
				pcall(function()
					participant.ReplicationFocus = focus
				end)
			end
		end
	end
end

local function nearestKickoffPartner(session, side, taker)
	local takerRoot = modelRoot(taker)
	local best = nil
	local bestDistance = math.huge
	for _, model in session.Teams and session.Teams[side] or {} do
		if model ~= taker and model and model.Parent and not isGoalkeeper(model) and model:GetAttribute("VTRSentOff") ~= true then
			local root = modelRoot(model)
			if root and takerRoot then
				local distance = (root.Position - takerRoot.Position).Magnitude
				if distance < bestDistance then
					best = model
					bestDistance = distance
				end
			end
		end
	end
	return best, bestDistance
end

local function kickoffReleased(session, arm)
	local ball = session.World and session.World.Ball
	if not ball or not ball.Parent then
		return false
	end
	local startedAt = tonumber(arm and arm.StartedAt) or 0
	local passAt = tonumber(ball:GetAttribute("VTRPassStartedAt")) or 0
	if passAt >= startedAt - 0.05 then
		return true
	end
	local service = session.BallService
	if service and tostring(service.MotionKind or "") == "Pass" and (tonumber(service.MotionStarted) or 0) >= startedAt - 0.05 then
		return true
	end
	local owner = session.Possession and session.Possession:GetOwner() or nil
	if owner and arm and arm.Taker and owner ~= arm.Taker then
		return true
	end
	local center = session.World.PitchCFrame and session.World.PitchCFrame.Position or ball.Position
	local horizontal = Vector3.new(ball.Position.X - center.X, 0, ball.Position.Z - center.Z).Magnitude
	return horizontal >= 2.25 or ball.AssemblyLinearVelocity.Magnitude >= 4
end

local function syncRankedState(runtime, session, reason)
	local ball = ensureCanonicalBall(session)
	for _, participant in session.Players or {} do
		if participant and participant.Parent == Players then
			local active = session.TeamControl and session.TeamControl:GetActive(participant) or nil
			if session.Ranked == true then
				fireClient(runtime, participant, {
					Type = "RankedLiveState",
					Ranked = true,
					MatchSessionId = session.World and session.World.Folder and session.World.Folder.Name,
					WorldName = session.World and session.World.Folder and session.World.Folder.Name,
					Ball = ball,
					Position = ball and ball.Position,
					TeamModels = session.Teams,
					ActivePlayer = active,
					PitchCFrame = session.World and session.World.PitchCFrame,
					PitchWidth = session.World and session.World.Width,
					PitchLength = session.World and session.World.Length,
					Reason = reason,
				})
			end
			if active and active.Parent then
				fireClient(runtime, participant, {
					Type = "ActivePlayer",
					Model = active,
					Name = active:GetAttribute("DisplayName"),
					Position = active:GetAttribute("position"),
					Reason = reason,
				})
			end
			fireClient(runtime, participant, {Type = "Phase", Phase = "IN PLAY"})
		end
	end
end

local function physicalKickoffPass(runtime, session, setPieces, arm)
	if not session or session.Ended then
		return false
	end
	local ball = ensureCanonicalBall(session)
	if not ball then
		return false
	end
	local side = tostring(arm and arm.Side or setPieces.RestartTeam or "Home")
	local taker = arm and arm.Taker or setPieces.RestartTaker
	if not taker or not taker.Parent or tostring(taker:GetAttribute("VTRTeam") or "") ~= side or isGoalkeeper(taker) then
		for _, model in session.Teams and session.Teams[side] or {} do
			if model and model.Parent and not isGoalkeeper(model) and model:GetAttribute("VTRSentOff") ~= true then
				taker = model
				break
			end
		end
	end
	local partner, distance = nearestKickoffPartner(session, side, taker)
	local takerRoot = modelRoot(taker)
	local partnerRoot = modelRoot(partner)
	if not takerRoot or not partnerRoot then
		return false
	end
	releaseFootballer(taker)
	releaseFootballer(partner)
	if session.BallService and session.BallService.ResumeFromRestart then
		pcall(function()
			session.BallService:ResumeFromRestart()
		end)
	end
	ball.Anchored = false
	ball.CanCollide = true
	ball.CanTouch = true
	ball.CanQuery = true
	ball:SetAttribute("VTRWorldPaused", nil)
	ball:SetAttribute("VTRSetPieceReady", nil)
	setServerNetworkOwner(ball)
	local startPosition = takerRoot.Position + takerRoot.CFrame.LookVector * 2.25 + Vector3.new(0, -1.55, 0)
	BallFactoryService.MoveTo(ball, CFrame.new(startPosition))
	ball.AssemblyLinearVelocity = Vector3.zero
	ball.AssemblyAngularVelocity = Vector3.zero
	if session.Possession then
		session.Possession:Reset()
		session.Possession:ForcePickup(taker)
	end
	if session.BallService and session.BallService.Last then
		session.BallService.Last[taker] = {}
	end
	local offset = partnerRoot.Position - takerRoot.Position
	local target = partnerRoot.Position + (offset.Magnitude > 0.1 and offset.Unit or takerRoot.CFrame.LookVector) * 2.4
	local released = false
	if session.BallService and session.BallService.Kick then
		released = session.BallService:Kick(taker, "Pass", target - takerRoot.Position, 0.2, partner, "Ground", math.max(distance or offset.Magnitude, 1), target) == true
	end
	if not released then
		local direction = offset.Magnitude > 0.1 and offset.Unit or takerRoot.CFrame.LookVector
		local velocity = direction * math.clamp(math.max(offset.Magnitude, 8) * 2.8, 42, 62) + Vector3.yAxis * 1.8
		if session.Possession then
			session.Possession:Release(velocity, 0.82)
		end
		ball.Anchored = false
		setServerNetworkOwner(ball)
		ball.AssemblyLinearVelocity = velocity
		ball.AssemblyAngularVelocity = Vector3.new(direction.Z, 0, -direction.X) * 9
		ball:SetAttribute("VTRMotionKind", "Pass")
		ball:SetAttribute("VTRPassStartedAt", os.clock())
		ball:SetAttribute("VTRPassTeam", side)
		ball:SetAttribute("VTRPassReceiver", partner.Name)
		ball:SetAttribute("VTRPassTarget", target)
		if session.BallService then
			session.BallService.MotionKind = "Pass"
			session.BallService.MotionStarted = os.clock()
			session.BallService.LastPassTeam = side
			session.BallService.LastPasser = taker
			session.BallService.LastPassOrigin = takerRoot.Position
			session.BallService.ExpectedReceiver = partner
			session.BallService.PassTargetPoint = target
			session.BallService.PassSequence = (tonumber(session.BallService.PassSequence) or 0) + 1
		end
		released = true
	end
	if released then
		if setPieces.ReleaseRestartTaker then
			setPieces:ReleaseRestartTaker()
		end
		for _, participant in session.Players or {} do
			if tostring(session.PlayerSides and session.PlayerSides[participant] or "") == side and session.TeamControl then
				session.TeamControl:SetActive(participant, partner, "KickoffReceiver")
			end
		end
		partner:SetAttribute("VTRKickoffReturnUntil", os.clock() + 1.35)
		if arm then
			arm.Repaired = true
			arm.ReleasedAt = os.clock()
		end
		return true
	end
	return false
end

local function prepareSession(runtime, session)
	if not session or session.Ended then
		return
	end
	if session.SetPieces then
		setPieceSessions[session.SetPieces] = {Runtime = runtime, Session = session}
		if not session.KickoffReliability and (session.Phase == "Kickoff" or session.SetPieces.RestartTeam ~= nil) then
			session.KickoffReliability = {
				Sequence = session.SetPieces.Sequence,
				Side = session.SetPieces.RestartTeam or "Home",
				Taker = session.SetPieces.RestartTaker,
				StartedAt = os.clock(),
				VerifyAt = os.clock() + 0.7,
				ReadyCalled = false,
			}
		end
	end
	ensureCanonicalBall(session)
	markReplayModels(session)
	if preparedSessions[session] then
		return
	end
	preparedSessions[session] = true
	task.spawn(function()
		local streamingAccumulator = 0
		while preparedSessions[session] and not session.Ended do
			local dt = task.wait(0.25)
			ensureCanonicalBall(session)
			streamingAccumulator += tonumber(dt) or 0.25
			if streamingAccumulator >= 1 then
				streamingAccumulator = 0
				markReplayModels(session)
			end
			local arm = session.KickoffReliability
			if arm and arm.Sequence == session.SetPieces.Sequence and os.clock() - (tonumber(arm.StartedAt) or 0) <= 6 then
				if not kickoffReleased(session, arm) and os.clock() >= (tonumber(arm.VerifyAt) or math.huge) then
					physicalKickoffPass(runtime, session, session.SetPieces, arm)
					if session.Running == true or arm.ReadyCalled == true then
						session.Running = true
						session.Phase = "IN PLAY"
						syncRankedState(runtime, session, "KickoffRecovery")
					end
				end
			end
		end
		preparedSessions[session] = nil
	end)
end

local originalSetPieceStart = SetPieceService.Start
function SetPieceService:Start(player, kind, restartTeam, location, onReady, userControlled, forcedTaker)
	if kind ~= "Kickoff" then
		return originalSetPieceStart(self, player, kind, restartTeam, location, onReady, userControlled, forcedTaker)
	end
	local mapping = setPieceSessions[self]
	local runtime = mapping and mapping.Runtime or nil
	local session = mapping and mapping.Session or nil
	local arm = {
		Sequence = self.Sequence + 1,
		Side = restartTeam,
		StartedAt = os.clock(),
		VerifyAt = os.clock() + ((self.World and self.World.Ball and self.World.Ball:GetAttribute("VTRRankedMatch") == true) and 0.72 or 1.75),
		ReadyCalled = false,
	}
	if session then
		session.KickoffReliability = arm
	end
	local function reliableReady()
		if arm.ReadyCalled then
			return
		end
		arm.ReadyCalled = true
		if session and not session.Ended and not kickoffReleased(session, arm) then
			physicalKickoffPass(runtime, session, self, arm)
		end
		if onReady then
			onReady()
		end
		if session and runtime then
			task.defer(function()
				if not session.Ended then
					ensureCanonicalBall(session)
					syncRankedState(runtime, session, "KickoffReady")
				end
			end)
		end
	end
	local results = table.pack(originalSetPieceStart(self, player, kind, restartTeam, location, reliableReady, userControlled, forcedTaker))
	arm.Taker = self.RestartTaker or forcedTaker
	arm.VerifyAt = math.max(arm.VerifyAt, os.clock() + 0.15)
	task.delay(math.max(0.25, arm.VerifyAt - os.clock()), function()
		if not arm.ReadyCalled and self.Sequence == arm.Sequence and session and not session.Ended then
			physicalKickoffPass(runtime, session, self, arm)
			reliableReady()
		end
	end)
	return table.unpack(results, 1, results.n)
end

local originalStartMatch = RuntimeService.StartMatch
function RuntimeService:StartMatch(player, ...)
	local results = table.pack(originalStartMatch(self, player, ...))
	if results[1] == true then
		local session = self:GetSession(player)
		if session then
			prepareSession(self, session)
		end
	end
	return table.unpack(results, 1, results.n)
end

local originalStartRankedMatch = RuntimeService.StartRankedMatch
function RuntimeService:StartRankedMatch(...)
	local arguments = table.pack(...)
	local results = table.pack(originalStartRankedMatch(self, table.unpack(arguments, 1, arguments.n)))
	if results[1] == true then
		for index = 1, arguments.n do
			local value = arguments[index]
			if typeof(value) == "Instance" and value:IsA("Player") then
				local session = self:GetSession(value)
				if session then
					prepareSession(self, session)
					break
				end
			end
		end
	end
	return table.unpack(results, 1, results.n)
end

local originalWorldCupStart = MatchSetupService.StartWorldCupMatch
function MatchSetupService:StartWorldCupMatch(player, payload)
	local onboarding = type(payload) == "table" and payload.Onboarding == true
	local profile = onboarding and self.Profiles and self.Profiles:GetProfile(player) or nil
	local onboardingSnapshot = profile and deepCopy(profile.Onboarding) or nil
	local completedSnapshot = profile and profile.OnboardingCompleted or nil
	local results = table.pack(originalWorldCupStart(self, player, payload))
	if onboarding and profile then
		profile.Onboarding = onboardingSnapshot and deepCopy(onboardingSnapshot) or nil
		profile.OnboardingCompleted = completedSnapshot
		if self.Profiles.Save then
			self.Profiles:Save(player, true)
		end
	end
	if onboarding and profile and results[1] == true then
		local session = self.Runtime and self.Runtime:GetSession(player) or nil
		if session and session.WorldCupTutorial == true then
			local completed = session.OnCompleted
			session.OnCompleted = function(ended)
				if completed then
					completed(ended)
				end
				if session.TutorialOnboardingPersisted == true then
					return
				end
				session.TutorialOnboardingPersisted = true
				local currentProfile = self.Profiles:GetProfile(player)
				if not currentProfile then
					return
				end
				local state = type(currentProfile.Onboarding) == "table" and currentProfile.Onboarding or {}
				state.Complete = true
				state.Step = 10
				state.ObjectivesActivated = true
				currentProfile.Onboarding = state
				currentProfile.OnboardingCompleted = true
				if self.Profiles.Save then
					self.Profiles:Save(player, true)
				end
			end
		end
	end
	return table.unpack(results, 1, results.n)
end

function RuntimeService:_startWorldCupTutorial(session)
	if not session or session.Ended then
		return
	end
	session.GuidedTutorialFlow = false
	session.WorldCupTutorial = true
	session.WorldCupOnboarding = true
	session.PrematchSkipped = true
	session.TutorialStage = 0
	session.TutorialAllowAI = false
	session.TutorialStartedAt = os.clock()
	session.TutorialMatchRequirePenalties = false
	if session.World then
		session.World.HomeScore.Value = 0
		session.World.AwayScore.Value = 0
		local ball = ensureCanonicalBall(session)
		if ball then
			ball:SetAttribute("VTRTutorialPhysics", nil)
			ball:SetAttribute("VTRWorldCupFirstPassPending", nil)
		end
	end
	if session.SetPieces then
		session.SetPieces.OnboardingNoAutoKickoff = true
		if session.SetPieces.Cancel then
			session.SetPieces:Cancel()
		end
	end
	if session.Possession then
		session.Possession:Reset()
	end
	session.OffsideDisabled = true
	if session.BallService and session.BallService.SetOffsideService then
		session.BallService:SetOffsideService(nil)
	end
	self:_setTutorialDrillMode(session, true)
	self:StartTutorialPhase(session, tostring(session.Setup and session.Setup.TutorialResumePhase or "Movement"))
end

local originalCompleteWorldCupTutorial = RuntimeService._completeWorldCupTutorial
function RuntimeService:_completeWorldCupTutorial(session)
	originalCompleteWorldCupTutorial(self, session)
	if not session or session.Ended then
		return
	end
	if session.OnTutorialCompleted then
		pcall(session.OnTutorialCompleted)
	end
	session.TutorialMatchRequirePenalties = true
	if type(session.Setup) == "table" then
		session.Setup.WorldCupTutorialMatch = true
		session.Setup.RequireWinner = true
	end
	session.World.HomeScore.Value = 1
	session.World.AwayScore.Value = 1
	session.Running = false
	session.Phase = "HALF TIME"
	session.HalfTimeBreak = false
	session.HalfTimeTriggered = false
	session.HalfTimeResuming = true
	if session.Clock and session.Clock.Payload and (session.Clock:Payload().Half or 1) < 2 then
		session.Clock:StartSecondHalf()
	end
	for _, service in {session.AI, session.Referee, session.Offside, session.Goalkeepers, session.OutOfBounds, session.SetPieces} do
		if service then
			if service.SetHalf then
				pcall(function()
					service:SetHalf(2)
				end)
			else
				service.Half = 2
			end
		end
	end
	if session.SetPieces then
		session.SetPieces.OnboardingNoAutoKickoff = false
	end
	self:_resetForSecondHalfKickoff(session)
	self:_restoreTutorialFullMatchFormation(session, "Away")
	ensureCanonicalBall(session)
	fireSession(self, session, {Type = "Info", Message = "TUTORIAL COMPLETE. SECOND HALF STARTS 1-1.", Important = true})
	local clockPayload = session.Clock and session.Clock:Payload() or {}
	fireSession(self, session, {
		Type = "Clock",
		GameSeconds = clockPayload.GameSeconds or 2700,
		Half = 2,
		AddedMinutes = 0,
		InAddedTime = false,
		AddedElapsed = 0,
		Home = 1,
		Away = 1,
	})
	self:_startSetPiece(session, "Kickoff", "Away", session.World.PitchCFrame.Position)
	local tutorialAttemptId = session.TutorialAttemptId
	task.delay(3.25, function()
		if not session.Ended and session.HalfTimeResuming == true and self:_tutorialSessionCurrent(session, nil, tutorialAttemptId) then
			self:_forceSecondHalfKickoffLive(session, "TutorialSecondHalf")
		end
	end)
end

local originalIsWorldCupKnockoutTiebreakMatch = RuntimeService._isWorldCupKnockoutTiebreakMatch
function RuntimeService:_isWorldCupKnockoutTiebreakMatch(session)
	if session and session.TutorialMatchRequirePenalties == true then
		return true
	end
	return originalIsWorldCupKnockoutTiebreakMatch(self, session)
end

local originalResolveWorldCupKnockoutTiebreak = RuntimeService._resolveWorldCupKnockoutTiebreak
function RuntimeService:_resolveWorldCupKnockoutTiebreak(session)
	if session and session.TutorialMatchRequirePenalties == true then
		if not self:_scoreTied(session) then
			return false
		end
		if session.Setup and session.Setup.ClubFoundationTutorial == true then
			if not self:_ensureTutorialPenaltyCheckpoint(session) then
				return true
			end
			session.ExtraTimeStarted = true
			session.ExtraTimeCompleted = true
			return self:_startRankedPenaltyShootout(session)
		end
		session.ExtraTimeStarted = true
		session.ExtraTimeCompleted = true
		return self:_startWorldCupPenaltyShootout(session)
	end
	return originalResolveWorldCupKnockoutTiebreak(self, session)
end

local function penaltyGoalSign(session, side)
	local sign = tonumber(session.SetPieces and session.SetPieces.RestartGoalSign)
	if sign then
		return sign >= 0 and 1 or -1
	end
	return side == "Home" and -1 or 1
end

local function penaltyPlanePoint(session, goalSign, aim)
	local rectangle = GoalModelResolver.ResolveByAttackSign(goalSign, session.World.PitchCFrame, session.World.Width, session.World.Length)
	local source = typeof(aim) == "Vector3" and aim or rectangle.PlanePoint + rectangle.Right * ((rectangle.Left + rectangle.RightBound) * 0.5) + rectangle.Up * ((rectangle.Bottom + rectangle.Top) * 0.42)
	local offset = source - rectangle.PlanePoint
	local radius = session.World.Ball and math.max(session.World.Ball.Size.X, session.World.Ball.Size.Y, session.World.Ball.Size.Z) * 0.5 or 1
	local horizontalMargin = math.min((rectangle.RightBound - rectangle.Left) * 0.18, math.max(0.35, radius * 0.45))
	local verticalMargin = math.min((rectangle.Top - rectangle.Bottom) * 0.2, math.max(0.3, radius * 0.35))
	local horizontal = math.clamp(offset:Dot(rectangle.Right), rectangle.Left + horizontalMargin, rectangle.RightBound - horizontalMargin)
	local vertical = math.clamp(offset:Dot(rectangle.Up), rectangle.Bottom + verticalMargin, rectangle.Top - verticalMargin)
	return rectangle.PlanePoint + rectangle.Right * horizontal + rectangle.Up * vertical, rectangle
end

function RuntimeService:_penaltyTarget(session, shooter, payload)
	local side = tostring(shooter:GetAttribute("VTRTeam") or "Home")
	local goalSign = penaltyGoalSign(session, side)
	local planePoint, rectangle = penaltyPlanePoint(session, goalSign, payload.AimPosition)
	local slot = PenaltyConfig.SlotFromGoalPoint(session.World.PitchCFrame, session.World.Length, goalSign, planePoint, session.World.Width)
	local charge = math.clamp(tonumber(payload.Charge) or 0.55, 0, 1)
	local target = planePoint + rectangle.Normal * math.max(8, (session.World.Ball and session.World.Ball.Size.X or 2) * 4)
	shooter:SetAttribute("VTRPenaltySlot", slot)
	shooter:SetAttribute("VTRPenaltyMissHigh", false)
	shooter:SetAttribute("VTRPenaltyAimPoint", planePoint)
	shooter:SetAttribute("VTRPenaltyAimX", planePoint.X)
	shooter:SetAttribute("VTRPenaltyAimY", planePoint.Y)
	shooter:SetAttribute("VTRPenaltyAimZ", planePoint.Z)
	shooter:SetAttribute("VTRPenaltyAimUpdatedAt", os.clock())
	return target, slot, charge
end

local originalSetPenaltyKeeperGuess = RuntimeService._setPenaltyKeeperGuess
function RuntimeService:_setPenaltyKeeperGuess(session, defendingSide, slot)
	originalSetPenaltyKeeperGuess(self, session, defendingSide, slot)
	local keeper = getGoalkeeper(session.Teams and session.Teams[defendingSide])
	if not keeper then
		return
	end
	local updatedAt = tonumber(keeper:GetAttribute("VTRPenaltyExactGuessAt")) or 0
	local exact = keeper:GetAttribute("VTRPenaltyExactGuessPoint")
	if typeof(exact) == "Vector3" and os.clock() - updatedAt <= 2.5 then
		local goalSign = penaltyGoalSign(session, defendingSide == "Home" and "Away" or "Home")
		local point = penaltyPlanePoint(session, goalSign, exact)
		keeper:SetAttribute("VTRPenaltyGuessPoint", point)
		keeper:SetAttribute("VTRPenaltyGuessSlot", PenaltyConfig.SlotFromGoalPoint(session.World.PitchCFrame, session.World.Length, goalSign, point, session.World.Width))
	end
end

local originalRuntimeAction = RuntimeService._action
function RuntimeService:_action(player, payload)
	local session = self.Sessions[player]
	if session and type(payload) == "table" and typeof(payload.AimPosition) == "Vector3" then
		local action = tostring(payload.Type or "")
		if action == "PenaltyGuess" or session.Phase == "Penalty" and action == "Shot" then
			local attackingSide = session.RankedShootout and session.RankedShootout.Active == true and tostring(session.RankedShootout.ActiveSide or "") or tostring(session.SetPieces and session.SetPieces.RestartTeam or "")
			local playerSide = tostring(session.PlayerSides and session.PlayerSides[player] or "Home")
			local defendingSide = attackingSide == "Home" and "Away" or "Home"
			if playerSide == defendingSide then
				local goalSign = penaltyGoalSign(session, attackingSide)
				local point = penaltyPlanePoint(session, goalSign, payload.AimPosition)
				local keeper = getGoalkeeper(session.Teams and session.Teams[defendingSide])
				if keeper then
					keeper:SetAttribute("VTRPenaltyExactGuessPoint", point)
					keeper:SetAttribute("VTRPenaltyExactGuessAt", os.clock())
				end
			end
		end
	end
	return originalRuntimeAction(self, player, payload)
end

local originalBeginRankedShootoutAttempt = RuntimeService._beginRankedShootoutAttempt
function RuntimeService:_beginRankedShootoutAttempt(session)
	for _, side in {"Home", "Away"} do
		local keeper = getGoalkeeper(session.Teams and session.Teams[side])
		if keeper then
			keeper:SetAttribute("VTRPenaltyExactGuessPoint", nil)
			keeper:SetAttribute("VTRPenaltyExactGuessAt", nil)
		end
	end
	if session.RankedShootout then
		session.RankedShootout.LastPlaneDistance = nil
		session.RankedShootout.SettledAt = nil
	end
	return originalBeginRankedShootoutAttempt(self, session)
end

local originalCompleteRankedShootoutAttempt = RuntimeService._completeRankedShootoutAttempt
function RuntimeService:_completeRankedShootoutAttempt(session, side, scored, reason)
	local ball = ensureCanonicalBall(session)
	local velocity = ball and ball.AssemblyLinearVelocity or Vector3.zero
	local angularVelocity = ball and ball.AssemblyAngularVelocity or Vector3.zero
	local goalSign = side == "Home" and -1 or 1
	local results = table.pack(originalCompleteRankedShootoutAttempt(self, session, side, scored, reason))
	if scored and ball and ball.Parent then
		local rectangle = GoalModelResolver.ResolveByAttackSign(goalSign, session.World.PitchCFrame, session.World.Width, session.World.Length)
		if velocity.Magnitude < 8 then
			velocity = rectangle.Normal * 58 + Vector3.yAxis * 1.5
		end
		GoalShotPassThroughService.Force(ball, 1.15)
		ball:SetAttribute("VTRWorldPaused", nil)
		ball:SetAttribute("VTRPenaltyShotActive", true)
		ball.Anchored = false
		setServerNetworkOwner(ball)
		ball.AssemblyLinearVelocity = velocity
		ball.AssemblyAngularVelocity = angularVelocity.Magnitude > 0.5 and angularVelocity or Vector3.new(rectangle.Normal.Z, 0, -rectangle.Normal.X) * 8
		task.spawn(function()
			local started = os.clock()
			while ball.Parent and os.clock() - started < 0.48 do
				RunService.Heartbeat:Wait()
				if ball.Anchored then
					ball.Anchored = false
				end
				setServerNetworkOwner(ball)
				if ball.AssemblyLinearVelocity.Magnitude < 3 then
					ball.AssemblyLinearVelocity = velocity * math.max(0.35, 1 - (os.clock() - started) * 1.35)
				end
			end
		end)
	end
	return table.unpack(results, 1, results.n)
end

function RuntimeService:_stepRankedPenaltyShootout(session)
	local shootout = session.RankedShootout
	if not shootout or shootout.Active ~= true or session.PenaltyShootoutResolved == true then
		return
	end
	local ball = ensureCanonicalBall(session)
	if not ball then
		return
	end
	local side = tostring(shootout.ActiveSide or "Home")
	local defendingSide = side == "Home" and "Away" or "Home"
	local keeper = getGoalkeeper(session.Teams and session.Teams[defendingSide])
	local owner = session.Possession and session.Possession:GetOwner() or nil
	if owner == keeper or keeper and keeper:GetAttribute("VTRGoalkeeperHolding") == true or session.BallService and session.BallService.MotionKind == "Save" then
		self:_completeRankedShootoutAttempt(session, side, false, "Save")
		return
	end
	local shotStarted = tonumber(shootout.ShotStartedAt) or 0
	if shotStarted <= 0 and session.BallService and session.BallService.MotionKind == "Shot" and session.BallService:GetLastTouchTeam() == side then
		shotStarted = tonumber(session.BallService.MotionStarted) or os.clock()
		shootout.ShotStartedAt = shotStarted
		shootout.LastPlaneDistance = nil
		shootout.SettledAt = nil
	end
	if shotStarted <= 0 then
		return
	end
	local goalSign = side == "Home" and -1 or 1
	local rectangle = GoalModelResolver.ResolveByAttackSign(goalSign, session.World.PitchCFrame, session.World.Width, session.World.Length)
	local signedDistance = (ball.Position - rectangle.PlanePoint):Dot(rectangle.Normal)
	local previousDistance = tonumber(shootout.LastPlaneDistance)
	local elapsed = os.clock() - shotStarted
	shootout.LastPlaneDistance = signedDistance
	if (previousDistance and previousDistance < 0 and signedDistance >= 0) or (previousDistance == nil and signedDistance >= 0 and elapsed <= 0.45) then
		local offset = ball.Position - rectangle.PlanePoint
		local horizontal = offset:Dot(rectangle.Right)
		local vertical = offset:Dot(rectangle.Up)
		local radius = math.max(ball.Size.X, ball.Size.Y, ball.Size.Z) * 0.5
		local inside = horizontal >= rectangle.Left - radius * 0.2
			and horizontal <= rectangle.RightBound + radius * 0.2
			and vertical >= rectangle.Bottom - radius * 0.15
			and vertical <= rectangle.Top + radius * 0.15
		self:_completeRankedShootoutAttempt(session, side, inside, inside and "GoalPlane" or vertical > rectangle.Top and "High" or "Wide")
		return
	end
	local speed = ball.AssemblyLinearVelocity.Magnitude
	if elapsed >= 0.65 and speed < 1.25 then
		shootout.SettledAt = shootout.SettledAt or os.clock()
	elseif speed >= 1.25 then
		shootout.SettledAt = nil
	end
	local localPosition = session.World.PitchCFrame:PointToObjectSpace(ball.Position)
	local farOutside = math.abs(localPosition.X) > session.World.Width * 0.5 + 22 or math.abs(localPosition.Z) > session.World.Length * 0.5 + 38
	local settled = shootout.SettledAt and os.clock() - shootout.SettledAt >= 0.55
	if farOutside or settled or elapsed >= 3.6 then
		self:_completeRankedShootoutAttempt(session, side, false, farOutside and "Wide" or settled and "Stopped" or "Miss")
	end
end

local originalForceSecondHalfKickoffLive = RuntimeService._forceSecondHalfKickoffLive
function RuntimeService:_forceSecondHalfKickoffLive(session, reason)
	local results = table.pack(originalForceSecondHalfKickoffLive(self, session, reason))
	task.delay(0.2, function()
		if session and not session.Ended then
			local arm = session.KickoffReliability
			if arm and not kickoffReleased(session, arm) then
				physicalKickoffPass(self, session, session.SetPieces, arm)
			end
			ensureCanonicalBall(session)
			syncRankedState(self, session, "SecondHalfKickoffRecovery")
		end
	end)
	return table.unpack(results, 1, results.n)
end

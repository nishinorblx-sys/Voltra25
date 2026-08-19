local ReplicatedStorage = game:GetService("ReplicatedStorage")
local PhysicsService = game:GetService("PhysicsService")

local AIGoalkeeperService = require(script.Parent.Parent.Gameplay.AIGoalkeeperService)
local BallCollisionService = require(script.Parent.Parent.Gameplay.BallCollisionService)
local GoalService = require(script.Parent.Parent.Gameplay.GoalService)
local KickoffPositionService = require(script.Parent.Parent.Gameplay.KickoffPositionService)
local PitchConfig = require(script.Parent.Parent.Gameplay.PitchConfig)
local PossessionService = require(script.Parent.Parent.Gameplay.PossessionService)
local ReceiverMovementService = require(script.Parent.Parent.Gameplay.ReceiverMovementService)
local PassTargetingService = require(script.Parent.Parent.Gameplay.PassTargetingService)
local FormationConfig = require(ReplicatedStorage.VTR.Shared.FormationConfig)
local GoalModelResolver = require(ReplicatedStorage.VTR.Shared.GoalModelResolver)
local TackleResolver = require(ReplicatedStorage.VTR.Shared.TackleResolver)
local GoalkeeperReturnService = require(script.Parent.Parent.Gameplay.GoalkeeperReturnService)

local Tests = {}

local function expect(condition: any, message: string)
	if not condition then error(message, 2) end
end

local function model(name: string, side: string, position: string, parent: Instance): Model
	local value = Instance.new("Model")
	value.Name = name
	value:SetAttribute("VTRTeam", side)
	value:SetAttribute("position", position)
	local root = Instance.new("Part")
	root.Name = "HumanoidRootPart"
	root.Anchored = false
	root.CFrame = CFrame.new(0, -70, 0)
	root.Parent = value
	value.Parent = parent
	return value
end

function Tests.Run(): any
	local results = { Passed = 0, Failed = 0, Failures = {}, Names = {} }
	local function test(name: string, callback: () -> ())
		local ok, message = pcall(callback)
		table.insert(results.Names, name)
		if ok then results.Passed += 1 else results.Failed += 1 table.insert(results.Failures, name .. ": " .. tostring(message)) end
	end

	test("tutorial full match restores both starting elevens", function()
		local folder = Instance.new("Folder")
		folder.Name = "TutorialFullMatchTest"
		folder.Parent = workspace
		local slots = {"GK", "LB", "CB", "CB", "RB", "CM", "CDM", "CM", "LW", "ST", "RW"}
		local teams = { Home = {}, Away = {} }
		for index, slot in slots do
			table.insert(teams.Home, model("Home" .. index, "Home", slot, folder))
			table.insert(teams.Away, model("Away" .. index, "Away", slot, folder))
		end
		local formation = {
			Home = FormationConfig.BuildSpawn("4-3-3", FormationConfig.PitchWidth, FormationConfig.PitchLength),
			Away = FormationConfig.BuildSpawn("4-3-3", FormationConfig.PitchWidth, FormationConfig.PitchLength),
		}
		KickoffPositionService.Position(teams, formation, CFrame.new(), "Away", 2)
		expect(#teams.Home == 11 and #teams.Away == 11, "Full match did not retain 11 players per side")
		for _, side in {"Home", "Away"} do
			for _, playerModel in teams[side] do
				local playerRoot = playerModel:FindFirstChild("HumanoidRootPart") :: BasePart
				expect(playerRoot.Position.Y > 0, "A starting player remained parked after the drill")
			end
		end
		local homeKeeperRoot = teams.Home[1]:FindFirstChild("HumanoidRootPart") :: BasePart
		local awayKeeperRoot = teams.Away[1]:FindFirstChild("HumanoidRootPart") :: BasePart
		expect(homeKeeperRoot.Position.Z <= -300, "Home goalkeeper was not restored to the goal line")
		expect(awayKeeperRoot.Position.Z >= 300, "Away goalkeeper was not restored to the goal line")
		folder:Destroy()
	end)

	test("legacy goal detection parts never collide with shots", function()
		local folder = Instance.new("Folder")
		folder.Parent = workspace
		for _, name in {"HomeDetection", "AwayDetection", "HomeGoalRegister", "AwayGoalSensor", "GoalTrigger", "ScoringZone"} do
			local detector = Instance.new("Part")
			detector.Name = name
			detector.CanCollide = true
			detector.CanTouch = true
			detector.Parent = folder
		end
		BallCollisionService.ApplyWorld(folder)
		for _, detector in folder:GetChildren() do
			expect(detector:IsA("BasePart") and detector.CanCollide == false and detector.CanQuery == true and detector.CollisionGroup == "GoalDetector" and detector:GetAttribute("VTRGoalDetector") == true, detector.Name .. " remained physical")
		end
		folder:Destroy()
	end)

	test("live shots cross the net before scored-ball rebound collision", function()
		BallCollisionService.Configure()
		expect(PhysicsService:CollisionGroupsAreCollidable("Ball", "GoalDetector") == false, "Live ball still collides with the goal detector")
		expect(PhysicsService:CollisionGroupsAreCollidable("Ball", "GoalNet") == false, "Live ball can bounce from the net before the goal is registered")
		expect(PhysicsService:CollisionGroupsAreCollidable("ScoredBall", "GoalNet") == true, "Scored ball no longer rebounds from the net")
	end)

	test("long-range high-speed shot registers by swept goal-line crossing", function()
		local folder = Instance.new("Folder")
		folder.Name = "SweptGoalRegression"
		folder.Parent = workspace
		local halfLength = PitchConfig.PITCH_LENGTH * 0.5
		for name, z in {AwayDetection = -halfLength, HomeDetection = halfLength} do
			local detector = Instance.new("Part")
			detector.Name = name
			detector.Size = Vector3.new(24, 10, 2)
			detector.CFrame = CFrame.new(0, 5, z)
			detector.Anchored = true
			detector.Parent = folder
		end
		BallCollisionService.ApplyWorld(folder)
		local ball = Instance.new("Part")
		ball.Name = "Ball"
		ball.Shape = Enum.PartType.Ball
		ball.Size = Vector3.new(2, 2, 2)
		ball.CFrame = CFrame.new(0, 3, -halfLength + 150)
		ball.Anchored = true
		ball:SetAttribute("VTRMotionKind", "Shot")
		ball.Parent = folder
		local scoredSide: string? = nil
		local goals = GoalService.new(ball, CFrame.new(), PitchConfig.PITCH_WIDTH, PitchConfig.PITCH_LENGTH, function(side)
			scoredSide = side
		end, folder)
		ball.CFrame = CFrame.new(0, 3, -halfLength - 20)
		goals:Step()
		expect(scoredSide == "Home", "A long-range shot crossed the mouth without registering a goal")
		folder:Destroy()
	end)

	test("keeper stays near the line against a carrier 170 studs away", function()
		local options = {PitchCFrame = CFrame.new(), Width = PitchConfig.PITCH_WIDTH, Length = PitchConfig.PITCH_LENGTH, AttackSigns = {Home = 1, Away = -1}}
		local keeperModel = Instance.new("Model")
		keeperModel:SetAttribute("VTRTeam", "Home")
		local keeperRoot = Instance.new("Part")
		keeperRoot.Name = "HumanoidRootPart"
		keeperRoot.CFrame = CFrame.new(PitchConfig.TeamPitchPositionToWorld(Vector3.new(212, 3, 18), "Home", options))
		keeperRoot.Parent = keeperModel
		local carrier = Instance.new("Model")
		carrier:SetAttribute("VTRTeam", "Away")
		local keeper = {Model = keeperModel, Root = keeperRoot, Side = "Home", OpponentSide = "Away", Pitch = Vector3.new(212, 3, 18), World = keeperRoot.Position, Stats = {pace = 72, overall = 72}, IsGoalkeeper = true}
		local ballPitch = Vector3.new(280, 3, 170)
		local ballWorld = PitchConfig.TeamPitchPositionToWorld(ballPitch, "Home", options)
		local context = {BallWorld = ballWorld, BallVelocity = Vector3.zero, BallTeam = {Home = ballPitch, Away = PitchConfig.WorldToTeamPitchPosition(ballWorld, "Away", options)}, Teams = {Home = {List = {keeper}}, Away = {List = {}}}, Options = options, Owner = carrier, MotionKind = "Carry"}
		local target = AIGoalkeeperService.PositionTarget(context, keeper)
		local targetPitch = PitchConfig.WorldToTeamPitchPosition(target, "Home", options)
		expect(targetPitch.Z <= 22, "Keeper advanced too far from the goal line")
		expect(keeperModel:GetAttribute("GKState") == "GoalkeeperReady" and keeperModel:GetAttribute("GKSweepTarget") == nil, "Keeper remained in a sweep state against established possession")
		keeperModel:Destroy()
		carrier:Destroy()
	end)

	test("passing drill defender can take possession and trigger the turnover state", function()
		local remote = Instance.new("RemoteEvent")
		remote.Parent = workspace
		local ball = Instance.new("Part")
		ball.Anchored = false
		ball.Position = Vector3.new(0, 3, 0)
		ball.Parent = workspace
		local defender = Instance.new("Model")
		defender:SetAttribute("VTRTeam", "Away")
		local defenderRoot = Instance.new("Part")
		defenderRoot.Name = "HumanoidRootPart"
		defenderRoot.Position = ball.Position
		defenderRoot.Parent = defender
		local humanoid = Instance.new("Humanoid")
		humanoid.Parent = defender
		defender.Parent = workspace
		local possession = PossessionService.new(ball, remote)
		expect(possession:ForcePickup(defender, 6.5) == true, "Passing defender could not force the turnover")
		expect(possession:GetOwner() == defender and ball:GetAttribute("VTRPossessionTeam") == "Away", "Passing defender turnover did not enter the restart state")
		defender:Destroy()
		ball:Destroy()
		remote:Destroy()
	end)

	test("passing drill receives an authoritative possession completion callback", function()
		local remote=Instance.new("RemoteEvent")
		remote.Parent=workspace
		local ball=Instance.new("Part")
		ball.Position=Vector3.new(0,3,0)
		ball.Parent=workspace
		local receiver=Instance.new("Model")
		receiver:SetAttribute("VTRTeam","Home")
		local receiverRoot=Instance.new("Part")
		receiverRoot.Name="HumanoidRootPart"
		receiverRoot.Position=ball.Position
		receiverRoot.Parent=receiver
		Instance.new("Humanoid",receiver)
		receiver.Parent=workspace
		local possession=PossessionService.new(ball,remote)
		local callbackReceiver=nil
		possession:SetOwnerChangedCallback(function(model)callbackReceiver=model end)
		expect(possession:ForcePickup(receiver,6.5)==true,"Tutorial receiver could not collect the completed pass")
		expect(callbackReceiver==receiver,"Tutorial pass completion did not receive the possession callback")
		receiver:Destroy()
		ball:Destroy()
		remote:Destroy()
	end)

	test("passing drill pressure produces a registered standing tackle", function()
		local result=TackleResolver.Resolve({Slide=false,StartPosition=Vector3.new(0,3,0),EndPosition=Vector3.new(0,3,0),BallStartPosition=Vector3.new(0,3,2.2),BallPosition=Vector3.new(0,3,2.2),OwnerStartPosition=Vector3.new(0,3,2.8),OwnerPosition=Vector3.new(0,3,2.8),Facing=Vector3.zAxis,OwnerFacing=-Vector3.zAxis,Tackle=99,Dribbling=55,Strength=99,OwnerBalance=60,Stamina=100,Exposure=.45})
		expect(result.Outcome=="TackleWonPossession", "Tutorial pressure did not resolve as a registered tackle win")
	end)

	test("passing drill receiver routes toward the live interception point", function()
		local receiver=Instance.new("Model")
		local receiverRoot=Instance.new("Part")
		receiverRoot.Name="HumanoidRootPart"
		receiverRoot.Position=Vector3.new(0,3,0)
		receiverRoot.Parent=receiver
		local direction=ReceiverMovementService.RouteDirection(receiver,Vector3.new(18,3,24))
		expect(direction.Magnitude>.99 and direction:Dot(Vector3.new(18,0,24).Unit)>.999,"Tutorial receiver route did not lead to the pass interception point")
		receiver:Destroy()
	end)

	test("passing drill PCI selects the nearby assisted receiver", function()
		local folder=Instance.new("Folder")
		folder.Name="TutorialPassingPCITest"
		folder.Parent=workspace
		local passer=model("Passer","Home","CM",folder)
		local near=model("NearPCI","Home","RW",folder)
		local far=model("FarFromPCI","Home","LW",folder)
		local passerRoot=passer:FindFirstChild("HumanoidRootPart")::BasePart
		local nearRoot=near:FindFirstChild("HumanoidRootPart")::BasePart
		local farRoot=far:FindFirstChild("HumanoidRootPart")::BasePart
		passerRoot.Position=Vector3.new(0,3,0)
		nearRoot.Position=Vector3.new(22,3,-34)
		farRoot.Position=Vector3.new(-24,3,-32)
		local targeting=PassTargetingService.new({Home={passer,near,far},Away={}},CFrame.new())
		local receiver=targeting:ChooseAtPoint(passer,nearRoot.Position+Vector3.new(2,0,1),.55,"Ground",0)
		expect(receiver==near,"Standard assisted passing did not select the teammate nearest the PCI")
		folder:Destroy()
	end)

	test("legacy goalkeeper return excludes managed match and tutorial keepers", function()
		local matchFolder = Instance.new("Folder")
		matchFolder.Name = "VTRMatch_ReturnAuthorityTest"
		matchFolder.Parent = workspace
		local managed = model("ManagedKeeper", "Away", "GK", matchFolder)
		local tutorial = model("TutorialShootingGoalkeeper", "Away", "GK", workspace)
		tutorial:SetAttribute("VTRTutorialKeeper", true)
		local standalone = model("StandaloneKeeper", "Away", "GK", workspace)
		expect(GoalkeeperReturnService.IsKeeperExcluded(managed) == true, "Managed match goalkeeper was exposed to the legacy return service")
		expect(GoalkeeperReturnService.IsKeeperExcluded(tutorial) == true, "Tutorial goalkeeper was exposed to the legacy return service")
		expect(GoalkeeperReturnService.IsKeeperExcluded(standalone) == false, "Standalone legacy goalkeeper was incorrectly excluded")
		matchFolder:Destroy()
		tutorial:Destroy()
		standalone:Destroy()
	end)

	test("goal resolution stays inside the current match folder", function()
		local first = Instance.new("Folder")
		first.Name = "VTRMatch_GoalScopeOne"
		first.Parent = workspace
		local second = Instance.new("Folder")
		second.Name = "VTRMatch_GoalScopeTwo"
		second.Parent = workspace
		local firstGoal = Instance.new("Part")
		firstGoal.Name = "AwayDetection"
		firstGoal.Size = Vector3.new(24, 8, 1)
		firstGoal.CFrame = CFrame.new(0, 4, 371)
		firstGoal.Parent = first
		local secondGoal = firstGoal:Clone()
		secondGoal.CFrame = CFrame.new(1000, -50, 371)
		secondGoal.Parent = second
		local resolved = GoalModelResolver.ResolveByAttackSign(1, CFrame.new(), PitchConfig.PITCH_WIDTH, PitchConfig.PITCH_LENGTH, first)
		expect(resolved.Hitbox == firstGoal, "Goal resolver selected another match folder's goal")
		first:Destroy()
		second:Destroy()
	end)

	return results
end

return Tests

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local AIGoalkeeperService = require(script.Parent.Parent.Gameplay.AIGoalkeeperService)
local BallCollisionService = require(script.Parent.Parent.Gameplay.BallCollisionService)
local KickoffPositionService = require(script.Parent.Parent.Gameplay.KickoffPositionService)
local PitchConfig = require(script.Parent.Parent.Gameplay.PitchConfig)
local PossessionService = require(script.Parent.Parent.Gameplay.PossessionService)
local FormationConfig = require(ReplicatedStorage.VTR.Shared.FormationConfig)
local GoalModelResolver = require(ReplicatedStorage.VTR.Shared.GoalModelResolver)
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
		for _, name in {"HomeDetection", "AwayDetection"} do
			local detector = Instance.new("Part")
			detector.Name = name
			detector.CanCollide = true
			detector.CanTouch = true
			detector.Parent = folder
		end
		BallCollisionService.ApplyWorld(folder)
		for _, detector in folder:GetChildren() do
			expect(detector:IsA("BasePart") and detector.CanCollide == false and detector.CanQuery == true and detector:GetAttribute("VTRGoalDetector") == true, detector.Name .. " remained physical")
		end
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

	test("passing drill defender applies pressure without taking possession", function()
		local remote = Instance.new("RemoteEvent")
		remote.Parent = workspace
		local ball = Instance.new("Part")
		ball.Anchored = false
		ball.Position = Vector3.new(0, 3, 0)
		ball.Parent = workspace
		local defender = Instance.new("Model")
		defender:SetAttribute("VTRTeam", "Away")
		defender:SetAttribute("VTRCannotPossessBall", true)
		local defenderRoot = Instance.new("Part")
		defenderRoot.Name = "HumanoidRootPart"
		defenderRoot.Position = ball.Position
		defenderRoot.Parent = defender
		local humanoid = Instance.new("Humanoid")
		humanoid.Parent = defender
		defender.Parent = workspace
		local possession = PossessionService.new(ball, remote)
		expect(possession:Pickup(defender) == false, "Pressure defender picked up a loose pass")
		expect(possession:ForcePickup(defender) == false, "Pressure defender forced a turnover")
		defender:SetAttribute("VTRCannotPossessBall", nil)
		expect(possession:ForcePickup(defender) == true, "Normal possession did not resume after the drill restriction cleared")
		defender:Destroy()
		ball:Destroy()
		remote:Destroy()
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

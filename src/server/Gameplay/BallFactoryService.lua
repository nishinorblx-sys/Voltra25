--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local Config = require(ReplicatedStorage.VTR.Shared.GameplayConfig)
local BallCollisionService = require(script.Parent.BallCollisionService)

local Service = {}
local MATCH_BALL_NAMES = {
	[string.lower(Config.Ball.Name)] = true,
	ball = true,
	centerball = true,
	football = true,
	kickoffball = true,
	matchball = true,
	soccerball = true,
	vtrballmodel = true,
}

local function templateModelFor(root: BasePart): Model?
	local parent = root.Parent
	if parent and parent:IsA("Model") and (parent.Name == "VTRBallModel" or parent.PrimaryPart == root or tostring(root:GetAttribute("BallTemplateModel") or "") == parent.Name) then
		return parent
	end
	return nil
end

local function templateBallSize(template: Instance?): Vector3
	if template and template:IsA("BasePart") then
		return template.Size
	end
	if template and template:IsA("Model") then
		local root = template.PrimaryPart or template:FindFirstChildWhichIsA("BasePart", true)
		if root then return root.Size end
		local extents = template:GetExtentsSize()
		if extents.Magnitude > 0 then
			local diameter = math.max(extents.X, extents.Y, extents.Z)
			return Vector3.one * diameter
		end
	end
	return Vector3.one * Config.Ball.Radius * 2
end

local function isMatchBallCandidate(instance: Instance): boolean
	if instance:GetAttribute("VTRAuthoritativeMatchBall") == true then
		return true
	end
	if instance:GetAttribute("VTRMatchBallId") ~= nil then
		return true
	end
	if (instance:IsA("BasePart") or instance:IsA("Model")) and MATCH_BALL_NAMES[string.lower(instance.Name)] == true then
		return true
	end
	if instance:IsA("BasePart") and (instance:GetAttribute("VTRBall") == true or instance:GetAttribute("IsBall") == true) then return true end
	return false
end

local function matchWorldAncestor(instance: Instance): Instance?
	local current: Instance? = instance
	while current and current ~= Workspace do
		if string.sub(current.Name, 1, 9) == "VTRMatch_" then return current end
		current = current.Parent
	end
	return nil
end

local function candidateContainer(instance: Instance): Instance?
	local current: Instance? = instance
	while current and current ~= Workspace do
		if isMatchBallCandidate(current) then return current end
		current = current.Parent
	end
	return nil
end

local function candidatePosition(candidate: Instance): Vector3?
	if candidate:IsA("BasePart") then return candidate.Position end
	if candidate:IsA("Model") then
		local root = candidate.PrimaryPart or candidate:FindFirstChildWhichIsA("BasePart", true)
		return root and root.Position or nil
	end
	return nil
end

local function insidePitch(candidate: Instance, pitchCFrame: CFrame, width: number, length: number): boolean
	local position = candidatePosition(candidate)
	if not position then return false end
	local localPosition = pitchCFrame:PointToObjectSpace(position)
	return math.abs(localPosition.X) <= width * 0.62
		and math.abs(localPosition.Z) <= length * 0.62
		and math.abs(localPosition.Y) <= 24
end

local function quarantinePart(part: BasePart): any?
	if part:GetAttribute("VTRStaticMatchBallQuarantined") == true then return nil end
	local snapshot: any = {
		Instance = part,
		Kind = "BasePart",
		Anchored = part.Anchored,
		CanCollide = part.CanCollide,
		CanQuery = part.CanQuery,
		CanTouch = part.CanTouch,
		CFrame = part.CFrame,
		LinearVelocity = part.AssemblyLinearVelocity,
		AngularVelocity = part.AssemblyAngularVelocity,
		Transparency = part.Transparency,
		Connections = {},
	}
	part:SetAttribute("VTRStaticMatchBallQuarantined", true)
	local enforcing = false
	local function enforce()
		if enforcing or not part.Parent or part:GetAttribute("VTRStaticMatchBallQuarantined") ~= true then return end
		enforcing = true
		part.Anchored = true
		part.CanCollide = false
		part.CanQuery = false
		part.CanTouch = false
		part.Transparency = 1
		part.AssemblyLinearVelocity = Vector3.zero
		part.AssemblyAngularVelocity = Vector3.zero
		enforcing = false
	end
	enforce()
	for _, property in {"Anchored", "CanCollide", "CanQuery", "CanTouch", "Transparency"} do
		table.insert(snapshot.Connections, part:GetPropertyChangedSignal(property):Connect(enforce))
	end
	return snapshot
end

local function quarantineSurface(surface: Decal | Texture): any?
	if surface:GetAttribute("VTRStaticMatchBallQuarantined") == true then return nil end
	local snapshot: any = {Instance = surface, Kind = "Surface", Transparency = surface.Transparency, Connections = {}}
	surface:SetAttribute("VTRStaticMatchBallQuarantined", true)
	surface.Transparency = 1
	table.insert(snapshot.Connections, surface:GetPropertyChangedSignal("Transparency"):Connect(function()
		if surface.Parent and surface:GetAttribute("VTRStaticMatchBallQuarantined") == true and surface.Transparency ~= 1 then surface.Transparency = 1 end
	end))
	return snapshot
end

local function quarantineScript(baseScript: BaseScript): any?
	if baseScript:GetAttribute("VTRStaticMatchBallQuarantined") == true then return nil end
	local snapshot: any = {Instance = baseScript, Kind = "BaseScript", Disabled = baseScript.Disabled, Connections = {}}
	baseScript:SetAttribute("VTRStaticMatchBallQuarantined", true)
	baseScript.Disabled = true
	table.insert(snapshot.Connections, baseScript:GetPropertyChangedSignal("Disabled"):Connect(function()
		if baseScript.Parent and baseScript:GetAttribute("VTRStaticMatchBallQuarantined") == true and baseScript.Disabled ~= true then baseScript.Disabled = true end
	end))
	return snapshot
end

function Service.QuarantinePitchCandidate(instance: Instance, keeper: BasePart, pitchCFrame: CFrame, width: number, length: number): {any}
	local candidate = candidateContainer(instance)
	if not candidate or candidate == keeper or keeper:IsDescendantOf(candidate) or candidate:IsDescendantOf(keeper) then return {} end
	if matchWorldAncestor(candidate) then return {} end
	if not insidePitch(candidate, pitchCFrame, width, length) then return {} end
	local snapshots = {}
	local instances = {candidate}
	for _, descendant in candidate:GetDescendants() do table.insert(instances, descendant) end
	for _, descendant in instances do
		local snapshot = if descendant:IsA("BasePart") then quarantinePart(descendant)
			elseif descendant:IsA("Decal") or descendant:IsA("Texture") then quarantineSurface(descendant)
			elseif descendant:IsA("BaseScript") then quarantineScript(descendant)
			else nil
		if snapshot then table.insert(snapshots, snapshot) end
	end
	return snapshots
end

function Service.QuarantinePitchDuplicates(keeper: BasePart, pitchCFrame: CFrame, width: number, length: number): {any}
	local snapshots = {}
	local seen: {[Instance]: boolean} = {}
	for _, descendant in Workspace:GetDescendants() do
		local candidate = candidateContainer(descendant)
		if candidate and not seen[candidate] then
			seen[candidate] = true
			for _, snapshot in Service.QuarantinePitchCandidate(candidate, keeper, pitchCFrame, width, length) do
				table.insert(snapshots, snapshot)
			end
		end
	end
	return snapshots
end

function Service.RestoreQuarantined(snapshots: {any}?)
	for _, snapshot in snapshots or {} do
		for _, connection in snapshot.Connections or {} do connection:Disconnect() end
		local instance = snapshot.Instance
		if not instance or not instance.Parent then continue end
		instance:SetAttribute("VTRStaticMatchBallQuarantined", nil)
		if snapshot.Kind == "BasePart" and instance:IsA("BasePart") then
			instance.Anchored = true
			instance.CFrame = snapshot.CFrame
			instance.Transparency = snapshot.Transparency
			instance.CanCollide = snapshot.CanCollide
			instance.CanQuery = snapshot.CanQuery
			instance.CanTouch = snapshot.CanTouch
			instance.Anchored = snapshot.Anchored
			if snapshot.Anchored ~= true then
				instance.AssemblyLinearVelocity = snapshot.LinearVelocity
				instance.AssemblyAngularVelocity = snapshot.AngularVelocity
			end
		elseif snapshot.Kind == "Surface" and (instance:IsA("Decal") or instance:IsA("Texture")) then
			instance.Transparency = snapshot.Transparency
		elseif snapshot.Kind == "BaseScript" and instance:IsA("BaseScript") then
			instance.Disabled = snapshot.Disabled
		end
	end
end

function Service.EnforceSingle(parent: Instance?, keeper: BasePart?)
	if not parent or not keeper then return end
	local keeperModel = templateModelFor(keeper)
	for _, descendant in parent:GetDescendants() do
		if descendant == keeper or descendant == keeperModel or (keeperModel and descendant:IsDescendantOf(keeperModel)) then
			continue
		end
		if isMatchBallCandidate(descendant) then
			descendant:Destroy()
		end
	end
end

function Service.MoveTo(root: BasePart?, cframe: CFrame)
	if not root then return end
	local model = templateModelFor(root)
	if model then
		model:PivotTo(cframe)
	else
		root.CFrame = cframe
	end
end

local function configureRoot(root: BasePart, cframe: CFrame)
	root.Name = Config.Ball.Name
	Service.MoveTo(root, cframe)
	root.Anchored = false
	root.Shape = Enum.PartType.Ball
	root.Size = Vector3.one * math.max(root.Size.X, root.Size.Y, root.Size.Z)
	root.Color = Color3.fromHex("F5F7F2")
	root.Material = Enum.Material.SmoothPlastic
	root.Transparency = 0
	root.CanCollide = true
	root.CanTouch = true
	root.CanQuery = true
	root.Massless = false
	root.CustomPhysicalProperties = PhysicalProperties.new(0.7, 0.42, 0.55, 1, 1)
	BallCollisionService.ApplyBall(root)
	root:SetNetworkOwner(nil)
	root:SetAttribute("VTRAuthoritativeMatchBall", true)
	root:SetAttribute("VTRBallRoot", true)
	root:SetAttribute("VTRPlainMatchBall", true)
end

local function plainBall(parent: Instance, cframe: CFrame, size: Vector3): BasePart
	local ball = Instance.new("Part")
	ball.Size = size
	ball.Parent = parent
	configureRoot(ball, cframe)
	return ball
end

local function templateRoot(template: Instance?): BasePart?
	if template and template:IsA("BasePart") then
		return template
	end
	if template and template:IsA("Model") then
		return template.PrimaryPart or template:FindFirstChildWhichIsA("BasePart", true)
	end
	return nil
end

local function isTemplateVisual(instance: Instance): boolean
	return instance:IsA("Decal")
		or instance:IsA("Texture")
		or instance:IsA("SurfaceAppearance")
		or instance:IsA("SpecialMesh")
end

local function clearTemplateVisuals(root: BasePart)
	for _, child in root:GetChildren() do
		if isTemplateVisual(child) and child:GetAttribute("VTRCopiedBallTemplateVisual") == true then
			child:Destroy()
		end
	end
end

local function copyTemplateVisuals(root: BasePart, template: Instance?)
	local sourceRoot = templateRoot(template)
	if not sourceRoot then
		return false
	end
	clearTemplateVisuals(root)
	root.Color = sourceRoot.Color
	root.Material = sourceRoot.Material
	root.Transparency = sourceRoot.Transparency
	if root:IsA("Part") and sourceRoot:IsA("Part") then
		root.Shape = sourceRoot.Shape
	end
	for _, child in sourceRoot:GetChildren() do
		if isTemplateVisual(child) then
			local visual = child:Clone()
			visual:SetAttribute("VTRCopiedBallTemplateVisual", true)
			visual.Parent = root
		end
	end
	root:SetAttribute("VTRPlainMatchBall", false)
	root:SetAttribute("VTRTemplateVisualBall", true)
	return true
end

function Service.Create(parent: Instance, cframe: CFrame): BasePart
	local template = ReplicatedStorage:FindFirstChild("BallTemplate")
	if not template then warn("[VTR BALL] ReplicatedStorage/BallTemplate is missing; using fallback sphere.") end
	local ball = plainBall(parent, cframe, templateBallSize(template))
	if template and not copyTemplateVisuals(ball, template) then
		warn("[VTR BALL] BallTemplate must contain a BasePart; using fallback sphere visuals.")
	end
	Service.EnforceSingle(parent, ball)
	return ball
end

return Service

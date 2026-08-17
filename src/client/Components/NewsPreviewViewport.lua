--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Theme = require(ReplicatedStorage.VTR.Shared.Theme)
local PlayerPortraitService = require(script.Parent.Parent.Services.PlayerPortraitService)

local Preview = {}
local SCOPE_COLORS = { Club = Theme.Colors.Electric, Nation = Theme.Colors.Warning, Global = Theme.Colors.DiagnosticCyan }

local function part(world: Instance, name: string, size: Vector3, cframe: CFrame, color: Color3, shape: Enum.PartType?): Part
	local value = Instance.new("Part")
	value.Name = name
	value.Anchored = true
	value.CanCollide = false
	value.CastShadow = false
	value.Material = Enum.Material.SmoothPlastic
	value.Size = size
	value.CFrame = cframe
	value.Color = color
	if shape then value.Shape = shape end
	value.Parent = world
	return value
end

local function addPlayer(world: Instance, player: any, position: Vector3, rotation: number): boolean
	if type(player) ~= "table" then return false end
	local ok, model = pcall(PlayerPortraitService.ClonePortraitModel, player)
	if not ok or not model then return false end
	model:PivotTo(CFrame.new(position) * CFrame.Angles(0, math.rad(rotation), 0))
	model.Parent = world
	return true
end

local function pressScene(world: Instance, story: any, accent: Color3)
	part(world, "PressWall", Vector3.new(12, 7, .3), CFrame.new(0, .1, 2.1), Color3.fromRGB(16, 35, 26))
	for row = -1, 1 do
		for column = -3, 3 do
			local tileColor = (row + column) % 3 == 0 and accent or (row + column) % 3 == 1 and Color3.fromRGB(238, 242, 236) or Color3.fromRGB(25, 67, 47)
			part(world, "SponsorTile", Vector3.new(1.2, .58, .08), CFrame.new(column * 1.55, row * 1.05 + 1.2, 1.9), tileColor)
		end
	end
	part(world, "Desk", Vector3.new(5.4, .26, 1.45), CFrame.new(0, -1.75, -.2), Color3.fromRGB(28, 32, 30))
	part(world, "MicrophoneStand", Vector3.new(.12, 2.3, .12), CFrame.new(-.75, -.65, -1.05) * CFrame.Angles(math.rad(-10), 0, 0), Color3.fromRGB(28, 30, 29))
	part(world, "Microphone", Vector3.new(.7, .34, .34), CFrame.new(-.75, .5, -1.24) * CFrame.Angles(0, 0, math.rad(76)), accent, Enum.PartType.Cylinder)
	addPlayer(world, story.Player, Vector3.new(.75, .2, 0), -8)
end

local function showcaseScene(world: Instance, story: any, accent: Color3)
	part(world, "ShowcaseBackdrop", Vector3.new(12, 7, .3), CFrame.new(0, .1, 2.2), Color3.fromRGB(8, 18, 12))
	part(world, "ShowcaseSlash", Vector3.new(2.3, 8, .12), CFrame.new(-3.2, .2, 1.95) * CFrame.Angles(0, 0, math.rad(-18)), accent)
	part(world, "ShowcaseSlash", Vector3.new(.7, 8, .12), CFrame.new(3.6, .2, 1.94) * CFrame.Angles(0, 0, math.rad(-18)), Color3.fromRGB(232, 240, 231))
	part(world, "ShowcasePodium", Vector3.new(5.8, .35, 2.4), CFrame.new(.8, -2.3, .2), Color3.fromRGB(27, 40, 31))
	addPlayer(world, story.Player, Vector3.new(.7, .1, 0), -7)
end

function Preview.Supports(story: any): boolean
	local kind = tostring(story and story.PreviewKind or "")
	return (kind == "Interview" or kind == "PlayerShowcase") and type(story.Player) == "table"
end

function Preview.new(parent: Instance, story: any, size: UDim2?): ViewportFrame
	assert(Preview.Supports(story), "News ViewportFrames are restricted to interviews and earned player showcases")
	local viewport = Instance.new("ViewportFrame")
	viewport.Name = "NewsPreviewViewport"
	viewport:SetAttribute("VTRPlayerNewsViewport", true)
	viewport:SetAttribute("VTRPreviewKind", tostring(story.PreviewKind))
	viewport.BackgroundColor3 = Color3.fromRGB(8, 15, 11)
	viewport.BorderSizePixel = 0
	viewport.ClipsDescendants = true
	viewport.Size = size or UDim2.fromScale(1, 1)
	viewport.Ambient = Color3.fromRGB(138, 157, 143)
	viewport.LightColor = Color3.fromRGB(248, 255, 244)
	viewport.LightDirection = Vector3.new(-.8, -1, -.6)
	viewport.Parent = parent

	local world = Instance.new("WorldModel")
	world.Name = "NewsPreviewWorld"
	world.Parent = viewport
	local accent = SCOPE_COLORS[tostring(story.Scope or "Global")] or Theme.Colors.Electric
	if story.PreviewKind == "PlayerShowcase" then showcaseScene(world, story, accent) else pressScene(world, story, accent) end

	local camera = Instance.new("Camera")
	camera.FieldOfView = story.PreviewKind == "PlayerShowcase" and 28 or 31
	camera.CFrame = CFrame.lookAt(story.PreviewKind == "PlayerShowcase" and Vector3.new(6.4, 2.8, -13.8) or Vector3.new(7.3, 3.4, -12.8), Vector3.new(0, -.05, .2))
	camera.Parent = viewport
	viewport.CurrentCamera = camera
	return viewport
end

return Preview

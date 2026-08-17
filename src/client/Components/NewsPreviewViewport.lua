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
	part(world, "Microphone", Vector3.new(.34, .34, .7), CFrame.new(-.75, .5, -1.24) * CFrame.Angles(math.rad(12), 0, 0), accent, Enum.PartType.Cylinder)
	if not addPlayer(world, story.Player, Vector3.new(.75, .2, 0), -8) then part(world, "InterviewSeat", Vector3.new(2.2, 3.4, 1.1), CFrame.new(.7, -.15, .2), Color3.fromRGB(44, 61, 51)) end
end

local function pitchScene(world: Instance, story: any, accent: Color3)
	part(world, "Pitch", Vector3.new(12, .2, 7), CFrame.new(0, -2.5, 0), Color3.fromRGB(23, 100, 51))
	for index = -2, 2 do part(world, "PitchStripe", Vector3.new(1.1, .03, 6.9), CFrame.new(index * 2.35, -2.38, 0), index % 2 == 0 and Color3.fromRGB(33, 124, 62) or Color3.fromRGB(28, 111, 55)) end
	part(world, "Halfway", Vector3.new(.05, .04, 6.8), CFrame.new(0, -2.34, 0), Color3.fromRGB(235, 240, 232))
	local ball = part(world, "Ball", Vector3.new(.65, .65, .65), CFrame.new(0, -1.95, -.3), Color3.fromRGB(242, 244, 238), Enum.PartType.Ball)
	local ballStroke = Instance.new("Highlight") ballStroke.FillTransparency = 1 ballStroke.OutlineColor = accent ballStroke.OutlineTransparency = .2 ballStroke.Adornee = ball ballStroke.Parent = ball
	part(world, "HomePillar", Vector3.new(2.2, 4.6, 1), CFrame.new(-3.4, -.1, 1.4), accent)
	part(world, "AwayPillar", Vector3.new(2.2, 4.6, 1), CFrame.new(3.4, -.1, 1.4), Color3.fromRGB(224, 232, 225))
	if story.Player then addPlayer(world, story.Player, Vector3.new(0, .35, .5), 0) end
end

local function trainingScene(world: Instance, story: any, accent: Color3)
	part(world, "TrainingPitch", Vector3.new(12, .2, 7), CFrame.new(0, -2.7, 0), Color3.fromRGB(19, 78, 42))
	for index = -2, 2 do
		part(world, "Cone", Vector3.new(.45, .65, .45), CFrame.new(index * 1.5, -2.28, -.2 + math.abs(index % 2)), Theme.Colors.Warning)
	end
	part(world, "TrainingBall", Vector3.new(.62, .62, .62), CFrame.new(-1.1, -2.18, -1), Color3.fromRGB(244, 246, 241), Enum.PartType.Ball)
	if not addPlayer(world, story.Player, Vector3.new(1.2, .2, .25), -12) then
		part(world, "TrainingMannequin", Vector3.new(1.35, 4.2, .5), CFrame.new(1.2, -.5, .5), accent)
		part(world, "MannequinHead", Vector3.new(1.2, 1.2, 1.2), CFrame.new(1.2, 2, .5), Color3.fromRGB(214, 223, 214), Enum.PartType.Ball)
	end
end

local function transferScene(world: Instance, story: any, accent: Color3)
	part(world, "TransferStage", Vector3.new(12, .25, 6), CFrame.new(0, -2.65, .3), Color3.fromRGB(18, 23, 20))
	part(world, "FromGate", Vector3.new(3.8, 5.8, .4), CFrame.new(-3.6, .15, 2), Color3.fromRGB(52, 61, 56))
	part(world, "ToGate", Vector3.new(3.8, 5.8, .4), CFrame.new(3.6, .15, 2), accent)
	for index = -2, 2 do part(world, "TransferArrow", Vector3.new(.72, .18, .18), CFrame.new(index * .68, 1.8, 1.3) * CFrame.Angles(0, 0, math.rad(-12)), accent) end
	if not addPlayer(world, story.Player, Vector3.new(0, .15, 0), 0) then part(world, "TransferCard", Vector3.new(2.4, 4.2, .5), CFrame.new(0, -.35, .3), Color3.fromRGB(225, 232, 224)) end
end

local function trophyScene(world: Instance, accent: Color3)
	part(world, "Podium", Vector3.new(6, 1.1, 4), CFrame.new(0, -2.1, .3), Color3.fromRGB(32, 38, 34))
	part(world, "TrophyStem", Vector3.new(.7, 2.8, .7), CFrame.new(0, -.2, 0), accent, Enum.PartType.Cylinder)
	part(world, "TrophyCup", Vector3.new(2.6, 2.2, 2.6), CFrame.new(0, 1.65, 0), accent, Enum.PartType.Ball)
	part(world, "CupCutout", Vector3.new(1.7, 1.3, 2.8), CFrame.new(0, 2.18, -.25), Color3.fromRGB(9, 15, 11), Enum.PartType.Ball)
	part(world, "LeftHandle", Vector3.new(.35, 1.4, 1.6), CFrame.new(-1.55, 1.65, 0) * CFrame.Angles(0, 0, math.rad(-18)), accent)
	part(world, "RightHandle", Vector3.new(.35, 1.4, 1.6), CFrame.new(1.55, 1.65, 0) * CFrame.Angles(0, 0, math.rad(18)), accent)
end

local function dataScene(world: Instance, story: any, accent: Color3)
	part(world, "DataFloor", Vector3.new(12, .2, 7), CFrame.new(0, -2.65, .3), Color3.fromRGB(13, 20, 16))
	local seed = #tostring(story.StableId or story.Headline or "news")
	for index = 1, 7 do
		local height = 1.1 + ((seed + index * 7) % 8) * .48
		part(world, "DataBar", Vector3.new(.82, height, .82), CFrame.new((index - 4) * 1.15, -2.5 + height / 2, .6 + math.abs(index - 4) * .12), index == 7 and accent or Color3.fromRGB(44, 77, 58))
	end
	part(world, "DataOrb", Vector3.new(1.4, 1.4, 1.4), CFrame.new(0, 2.25, .2), accent, Enum.PartType.Ball)
end

function Preview.new(parent: Instance, story: any, size: UDim2?): ViewportFrame
	local viewport = Instance.new("ViewportFrame")
	viewport.Name = "NewsPreviewViewport"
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
	local kind = tostring(story.PreviewKind or "Data")
	if kind == "Interview" then pressScene(world, story, accent)
	elseif kind == "Match" or kind == "Stadium" then pitchScene(world, story, accent)
	elseif kind == "Training" or kind == "Academy" then trainingScene(world, story, accent)
	elseif kind == "Transfer" or kind == "Contract" then transferScene(world, story, accent)
	elseif kind == "Trophy" or kind == "Award" then trophyScene(world, accent)
	else dataScene(world, story, accent) end

	local camera = Instance.new("Camera")
	camera.FieldOfView = 31
	camera.CFrame = CFrame.lookAt(Vector3.new(7.3, 3.4, -12.8), Vector3.new(0, -.05, .2))
	camera.Parent = viewport
	viewport.CurrentCamera = camera
	return viewport
end

return Preview

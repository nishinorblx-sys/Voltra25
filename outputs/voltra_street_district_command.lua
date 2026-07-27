-- Paste this whole script into the Roblox Studio Command Bar and press Enter.
-- It rebuilds the district each time, so running it twice will not duplicate the map.

local Workspace = game:GetService("Workspace")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Lighting = game:GetService("Lighting")

local existing = Workspace:FindFirstChild("VoltraStreetDistrict")
if existing then
	existing:Destroy()
end

local existingAssets = ReplicatedStorage:FindFirstChild("VoltraStreetDistrictAssets")
if existingAssets then
	existingAssets:Destroy()
end

local District = Instance.new("Model")
District.Name = "VoltraStreetDistrict"
District.Parent = Workspace

local GenerationStatus = Instance.new("StringValue")
GenerationStatus.Name = "GenerationStatus"
GenerationStatus.Value = "Started"
GenerationStatus.Parent = District

local Assets = Instance.new("Folder")
Assets.Name = "VoltraStreetDistrictAssets"
Assets.Parent = ReplicatedStorage

local assetFolders = {"Config", "UIAssets", "SharedModules"}
for _, name in ipairs(assetFolders) do
	local f = Instance.new("Folder")
	f.Name = name
	f.Parent = Assets
end

local folders = {
	Arena = {"Pitch", "PitchLines", "Goals", "Enclosure", "Gates", "Scoreboard", "SpectatorStand", "LightTowers", "CameraPoints"},
	Buildings = {"LockerBuilding", "SportsShop", "Cafe", "TrainingLab", "CommunityCenter", "BackgroundBuildings"},
	Plaza = {"MainEntrance", "SpawnArea", "Benches", "Planters", "Signs", "Kiosk"},
	TrainingArea = {"TrainingWall", "Equipment", "WarmupZone"},
	City = {"Roads", "Sidewalks", "StreetLights", "ParkedCars", "BusStop", "CityProps"},
	Park = {"Trees", "Hedges", "GrassAreas", "Planters"},
	Branding = {"Banners", "WallGraphics", "DirectionSigns", "Logos"},
}

local root = {}
for parentName, children in pairs(folders) do
	local parent = Instance.new("Folder")
	parent.Name = parentName
	parent.Parent = District
	root[parentName] = parent
	for _, childName in ipairs(children) do
		local child = Instance.new("Folder")
		child.Name = childName
		child.Parent = parent
		root[parentName .. "_" .. childName] = child
	end
end

for _, name in ipairs({"FreestyleArea", "Skyline", "EnvironmentLighting"}) do
	local f = Instance.new("Folder")
	f.Name = name
	f.Parent = District
	root[name] = f
end

local C = {
	Charcoal = Color3.fromRGB(25, 29, 35),
	DarkNavy = Color3.fromRGB(10, 28, 18),
	DeepBlue = Color3.fromRGB(18, 82, 38),
	Cyan = Color3.fromRGB(50, 255, 120),
	Green = Color3.fromRGB(80, 255, 130),
	BlueAccent = Color3.fromRGB(125, 255, 95),
	White = Color3.fromRGB(225, 240, 245),
	Concrete = Color3.fromRGB(90, 100, 110),
	Concrete2 = Color3.fromRGB(112, 120, 128),
	Road = Color3.fromRGB(38, 42, 48),
	TurfDark = Color3.fromRGB(45, 115, 65),
	TurfLight = Color3.fromRGB(55, 135, 75),
	Glass = Color3.fromRGB(24, 90, 48),
	Leaf1 = Color3.fromRGB(45, 145, 58),
	Leaf2 = Color3.fromRGB(66, 170, 70),
	Leaf3 = Color3.fromRGB(32, 115, 54),
	Soil = Color3.fromRGB(52, 42, 34),
}

local function mat(name)
	return Enum.Material[name]
end

local function setDecor(part, collide)
	part.Anchored = true
	part.CanCollide = collide == true
	part.CanTouch = false
	part.CanQuery = collide == true
end

local function part(parent, name, size, cf, color, material, collide, transparency, className)
	local p = Instance.new(className or "Part")
	p.Name = name
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = material or mat("SmoothPlastic")
	p.Transparency = transparency or 0
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	setDecor(p, collide)
	p.Parent = parent
	return p
end

local function textPanel(parent, name, size, cf, text, color, textColor, face, textSize)
	local p = part(parent, name, size, cf, color or C.DarkNavy, mat("SmoothPlastic"), false)
	local gui = Instance.new("SurfaceGui")
	gui.Name = name .. "Gui"
	gui.Face = face or Enum.NormalId.Front
	gui.LightInfluence = 0
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 45
	gui.Parent = p
	local label = Instance.new("TextLabel")
	label.Name = "Text"
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Text = text
	label.Font = Enum.Font.GothamBlack
	label.TextScaled = true
	label.TextColor3 = textColor or C.Cyan
	label.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)
	label.TextStrokeTransparency = 0.45
	label.Parent = gui
	return p, label
end

local function neon(parent, name, size, cf, color)
	return part(parent, name, size, cf, color or C.Cyan, mat("Neon"), false)
end

local function model(parent, name)
	local m = Instance.new("Model")
	m.Name = name
	m.Parent = parent
	return m
end

local function wedge(parent, name, size, cf, color, material, collide)
	return part(parent, name, size, cf, color, material, collide, 0, "WedgePart")
end

local function cyl(parent, name, size, cf, color, material, collide)
	return part(parent, name, size, cf, color, material, collide, 0, "Part")
end

local function cylinder(parent, name, size, cf, color, material, collide)
	local p = part(parent, name, size, cf, color, material, collide, 0, "Part")
	p.Shape = Enum.PartType.Cylinder
	return p
end

local function addSurfaceLight(parentPart, face, brightness, range, color)
	local l = Instance.new("SurfaceLight")
	l.Name = "SoftLamp"
	l.Face = face or Enum.NormalId.Bottom
	l.Brightness = brightness or 1.5
	l.Range = range or 34
	l.Color = color or C.White
	l.Angle = 120
	l.Shadows = false
	l.Parent = parentPart
	return l
end

local function addSpotLight(parentPart, face, brightness, range, color)
	local l = Instance.new("SpotLight")
	l.Name = "FieldSpot"
	l.Face = face or Enum.NormalId.Bottom
	l.Brightness = brightness or 1.8
	l.Range = range or 58
	l.Angle = 78
	l.Color = color or C.White
	l.Shadows = true
	l.Parent = parentPart
	return l
end

local function createCircleSegments(parent, namePrefix, center, radius, thickness, height, color, segmentCount, startAngle, endAngle)
	local a0 = math.rad(startAngle or 0)
	local a1 = math.rad(endAngle or 360)
	local count = segmentCount or 40
	local arc = a1 - a0
	for i = 1, count do
		local t = a0 + arc * ((i - 0.5) / count)
		local segLen = math.abs(arc) * radius / count * 0.9
		local x = center.X + math.cos(t) * radius
		local z = center.Z + math.sin(t) * radius
		local cf = CFrame.new(x, center.Y, z) * CFrame.Angles(0, -t, 0)
		part(parent, namePrefix .. string.format("%02d", i), Vector3.new(segLen, height, thickness), cf, color, mat("SmoothPlastic"), false)
	end
end

local function createPitch()
	local pitch = root.Arena_Pitch
	part(pitch, "PitchBase", Vector3.new(124, 1, 76), CFrame.new(0, 0, 0), Color3.fromRGB(30, 80, 48), mat("SmoothPlastic"), true)
	for i = 1, 12 do
		local x = -55 + (i - 1) * 10
		local color = (i % 2 == 0) and C.TurfLight or C.TurfDark
		part(pitch, "TurfStripe" .. string.format("%02d", i), Vector3.new(10, 0.18, 72), CFrame.new(x, 0.65, 0), color, mat("SmoothPlastic"), true)
	end
	local lines = root.Arena_PitchLines
	local y = 0.82
	local white = C.White
	part(lines, "BoundaryNorth", Vector3.new(120, 0.16, 0.55), CFrame.new(0, y, -36), white, mat("SmoothPlastic"), false)
	part(lines, "BoundarySouth", Vector3.new(120, 0.16, 0.55), CFrame.new(0, y, 36), white, mat("SmoothPlastic"), false)
	part(lines, "BoundaryWest", Vector3.new(0.55, 0.16, 72), CFrame.new(-60, y, 0), white, mat("SmoothPlastic"), false)
	part(lines, "BoundaryEast", Vector3.new(0.55, 0.16, 72), CFrame.new(60, y, 0), white, mat("SmoothPlastic"), false)
	part(lines, "HalfwayLine", Vector3.new(0.55, 0.16, 72), CFrame.new(0, y + 0.01, 0), white, mat("SmoothPlastic"), false)
	createCircleSegments(lines, "CenterCircleSegment", Vector3.new(0, y + 0.02, 0), 11, 0.5, 0.16, white, 36)
	cylinder(lines, "CenterSpot", Vector3.new(1.3, 0.12, 1.3), CFrame.new(0, y + 0.07, 0), white, mat("SmoothPlastic"), false)
	for _, x in ipairs({-52, 52}) do
		local prefix = x < 0 and "West" or "East"
		part(lines, prefix .. "GoalAreaBack", Vector3.new(0.55, 0.16, 28), CFrame.new(x, y + 0.02, 0), white, mat("SmoothPlastic"), false)
		part(lines, prefix .. "GoalAreaTop", Vector3.new(16, 0.16, 0.55), CFrame.new(x + (x < 0 and 8 or -8), y + 0.03, -14), white, mat("SmoothPlastic"), false)
		part(lines, prefix .. "GoalAreaBottom", Vector3.new(16, 0.16, 0.55), CFrame.new(x + (x < 0 and 8 or -8), y + 0.03, 14), white, mat("SmoothPlastic"), false)
		createCircleSegments(lines, prefix .. "PenaltyArc", Vector3.new(x + (x < 0 and 12 or -12), y + 0.04, 0), 7.5, 0.45, 0.14, white, 16, x < 0 and -70 or 110, x < 0 and 70 or 250)
	end
	for _, pos in ipairs({Vector3.new(-58, y, -34), Vector3.new(-58, y, 34), Vector3.new(58, y, -34), Vector3.new(58, y, 34)}) do
		createCircleSegments(lines, "CornerMarker", pos, 3.2, 0.35, 0.12, white, 8, 0, 90)
	end

	local detailY = y + 0.11
	local lineH = 0.13
	local lineW = 0.42
	part(lines, "PitchOuterGreenGlowNorth", Vector3.new(122, 0.08, 0.22), CFrame.new(0, detailY + 0.02, -37.2), C.Green, mat("Neon"), false)
	part(lines, "PitchOuterGreenGlowSouth", Vector3.new(122, 0.08, 0.22), CFrame.new(0, detailY + 0.02, 37.2), C.Green, mat("Neon"), false)
	part(lines, "PitchOuterGreenGlowWest", Vector3.new(0.22, 0.08, 74), CFrame.new(-61.2, detailY + 0.02, 0), C.Green, mat("Neon"), false)
	part(lines, "PitchOuterGreenGlowEast", Vector3.new(0.22, 0.08, 74), CFrame.new(61.2, detailY + 0.02, 0), C.Green, mat("Neon"), false)

	for _, x in ipairs({-60, 60}) do
		local prefix = x < 0 and "WestDetailed" or "EastDetailed"
		local dir = x < 0 and 1 or -1
		local boxCenterX = x + dir * 9
		local bigCenterX = x + dir * 18
		part(lines, prefix .. "GoalMouthLine", Vector3.new(lineW, lineH, 22), CFrame.new(x + dir * 0.55, detailY, 0), white, mat("SmoothPlastic"), false)
		part(lines, prefix .. "GoalBoxBackLine", Vector3.new(lineW, lineH, 24), CFrame.new(x + dir * 7, detailY, 0), white, mat("SmoothPlastic"), false)
		part(lines, prefix .. "GoalBoxTopLine", Vector3.new(7, lineH, lineW), CFrame.new(x + dir * 3.5, detailY, -12), white, mat("SmoothPlastic"), false)
		part(lines, prefix .. "GoalBoxBottomLine", Vector3.new(7, lineH, lineW), CFrame.new(x + dir * 3.5, detailY, 12), white, mat("SmoothPlastic"), false)
		part(lines, prefix .. "PenaltyAreaBackLine", Vector3.new(lineW, lineH, 44), CFrame.new(x + dir * 18, detailY + 0.01, 0), white, mat("SmoothPlastic"), false)
		part(lines, prefix .. "PenaltyAreaTopLine", Vector3.new(18, lineH, lineW), CFrame.new(x + dir * 9, detailY + 0.01, -22), white, mat("SmoothPlastic"), false)
		part(lines, prefix .. "PenaltyAreaBottomLine", Vector3.new(18, lineH, lineW), CFrame.new(x + dir * 9, detailY + 0.01, 22), white, mat("SmoothPlastic"), false)
		cylinder(lines, prefix .. "PenaltySpot", Vector3.new(1.1, 0.1, 1.1), CFrame.new(x + dir * 14, detailY + 0.08, 0), white, mat("SmoothPlastic"), false)
		createCircleSegments(lines, prefix .. "PenaltyDArc", Vector3.new(x + dir * 14, detailY + 0.03, 0), 8.5, lineW, lineH, white, 18, x < 0 and -58 or 122, x < 0 and 58 or 238)
		neon(lines, prefix .. "KeeperZoneGreenTop", Vector3.new(11, 0.08, 0.2), CFrame.new(boxCenterX, detailY + 0.07, -9.5), C.Green)
		neon(lines, prefix .. "KeeperZoneGreenBottom", Vector3.new(11, 0.08, 0.2), CFrame.new(boxCenterX, detailY + 0.07, 9.5), C.Green)
		neon(lines, prefix .. "PenaltyAreaGreenEdge", Vector3.new(0.2, 0.08, 42), CFrame.new(bigCenterX, detailY + 0.07, 0), C.Green)
	end

	createCircleSegments(lines, "CornerArcNorthWest", Vector3.new(-60, detailY + 0.02, -36), 4, 0.35, lineH, white, 8, 0, 90)
	createCircleSegments(lines, "CornerArcSouthWest", Vector3.new(-60, detailY + 0.02, 36), 4, 0.35, lineH, white, 8, -90, 0)
	createCircleSegments(lines, "CornerArcNorthEast", Vector3.new(60, detailY + 0.02, -36), 4, 0.35, lineH, white, 8, 90, 180)
	createCircleSegments(lines, "CornerArcSouthEast", Vector3.new(60, detailY + 0.02, 36), 4, 0.35, lineH, white, 8, 180, 270)

	for i = 1, 9 do
		local x = -45 + (i - 1) * 11.25
		part(lines, "NorthTouchlineTick" .. i, Vector3.new(0.35, 0.1, 3.2), CFrame.new(x, detailY + 0.05, -34.2), C.Green, mat("Neon"), false)
		part(lines, "SouthTouchlineTick" .. i, Vector3.new(0.35, 0.1, 3.2), CFrame.new(x, detailY + 0.05, 34.2), C.Green, mat("Neon"), false)
	end

	for i = 1, 5 do
		local x = -16 + (i - 1) * 8
		part(lines, "SubstitutionZoneDashNorth" .. i, Vector3.new(4.5, 0.1, 0.35), CFrame.new(x, detailY + 0.05, -39), C.Green, mat("Neon"), false)
		part(lines, "SubstitutionZoneDashSouth" .. i, Vector3.new(4.5, 0.1, 0.35), CFrame.new(x, detailY + 0.05, 39), C.Green, mat("Neon"), false)
	end

	for i = 1, 10 do
		local x = -54 + (i - 1) * 12
		local shade = i % 2 == 0 and Color3.fromRGB(65, 150, 78) or Color3.fromRGB(38, 100, 58)
		part(pitch, "FineTurfCenterLane" .. i, Vector3.new(0.35, 0.07, 70), CFrame.new(x, 0.88, 0), shade, mat("SmoothPlastic"), false, 0.28)
	end
end

local function createGoal(name, x, rot)
	local g = model(root.Arena_Goals, name)
	local cf = CFrame.new(x, 3.9, 0) * CFrame.Angles(0, rot, 0)
	part(g, "GoalBackStop", Vector3.new(1, 8, 22), CFrame.new(x + (x < 0 and -2.8 or 2.8), 4.5, 0), C.Charcoal, mat("SmoothPlastic"), true)
	part(g, "GoalCrossbar", Vector3.new(1.1, 1.1, 18), cf * CFrame.new(0, 4.3, 0), C.White, mat("SmoothPlastic"), true)
	part(g, "GoalLeftPost", Vector3.new(1.1, 8.6, 1.1), cf * CFrame.new(0, 0, -9), C.White, mat("SmoothPlastic"), true)
	part(g, "GoalRightPost", Vector3.new(1.1, 8.6, 1.1), cf * CFrame.new(0, 0, 9), C.White, mat("SmoothPlastic"), true)
	part(g, "GoalRearBar", Vector3.new(5, 0.6, 18), cf * CFrame.new(-4, 4.2, 0), C.Concrete, mat("Metal"), false)
	neon(g, "CyanGoalTopTrim", Vector3.new(0.35, 0.35, 20), cf * CFrame.new(0.05, 4.95, 0), C.Cyan)
	neon(g, "GreenGoalBaseTrim", Vector3.new(0.35, 0.3, 20), cf * CFrame.new(0.05, -3.65, 0), C.Green)
	for i = -4, 4 do
		part(g, "NetVertical" .. (i + 5), Vector3.new(0.13, 7.8, 0.13), cf * CFrame.new(-2.5, 0, i * 2), C.White, mat("Glass"), false, 0.42)
	end
	for i = 1, 4 do
		part(g, "NetHorizontal" .. i, Vector3.new(0.13, 0.12, 18), cf * CFrame.new(-2.5, -3.2 + i * 1.6, 0), C.White, mat("Glass"), false, 0.42)
	end
end

local wallTexts = {
	"OWN THE PITCH", "PLAY WITH INTENT", "VOLTRA STREET", "NO FREE SPACE",
	"CREATE THE MOMENT", "CONTROL THE GAME", "NEXT PLAY", "ENERGY IN MOTION"
}

local function createFenceSection(parent, name, cf, length, horizontal)
	local m = model(parent, name)
	part(m, "SolidLowerWall", horizontal and Vector3.new(length, 4, 1.1) or Vector3.new(1.1, 4, length), cf * CFrame.new(0, 2.5, 0), C.Charcoal, mat("SmoothPlastic"), true)
	part(m, "UpperGlassFence", horizontal and Vector3.new(length, 8, 0.35) or Vector3.new(0.35, 8, length), cf * CFrame.new(0, 8.5, 0), C.Glass, mat("Glass"), false, 0.42)
	neon(m, "TopCyanLightStrip", horizontal and Vector3.new(length - 1, 0.22, 0.28) or Vector3.new(0.28, 0.22, length - 1), cf * CFrame.new(0, 12.65, 0), C.Cyan)
	neon(m, "BaseGreenLightStrip", horizontal and Vector3.new(length - 1, 0.18, 0.25) or Vector3.new(0.25, 0.18, length - 1), cf * CFrame.new(0, 4.8, 0), C.Green)
	return m
end

local function createArenaWalls()
	local e = root.Arena_Enclosure
	for _, x in ipairs({-68, 68}) do
		for i = 1, 4 do
			local z = -33 + (i - 1) * 22
			createFenceSection(e, (x < 0 and "West" or "East") .. "ArenaWall" .. i, CFrame.new(x, 0, z), 20, false)
		end
	end
	for _, z in ipairs({-44, 44}) do
		for i = 1, 6 do
			local x = -55 + (i - 1) * 22
			createFenceSection(e, (z < 0 and "North" or "South") .. "ArenaWall" .. i, CFrame.new(x, 0, z), 20, true)
		end
	end
	for _, p in ipairs({Vector3.new(-68, 7, -44), Vector3.new(68, 7, -44), Vector3.new(-68, 7, 44), Vector3.new(68, 7, 44)}) do
		part(e, "ArenaCornerPost", Vector3.new(4, 14, 4), CFrame.new(p), C.Charcoal, mat("SmoothPlastic"), true)
		neon(e, "CornerPostLight", Vector3.new(0.35, 11, 0.35), CFrame.new(p + Vector3.new(0, 0, -2.05)), C.Cyan)
	end
	for i, txt in ipairs(wallTexts) do
		local z = i <= 4 and -45.1 or 45.1
		local x = -48 + ((i - 1) % 4) * 32
		textPanel(root.Branding_WallGraphics, "WallPhrase" .. i, Vector3.new(18, 5, 0.3), CFrame.new(x, 4.2, z), txt, C.DarkNavy, i % 2 == 0 and C.Green or C.Cyan, z < 0 and Enum.NormalId.Front or Enum.NormalId.Back)
	end
	local gates = root.Arena_Gates
	textPanel(gates, "MainGateHeader", Vector3.new(24, 4, 0.5), CFrame.new(0, 8, 45.8), "VOLTRA COURT", C.DarkNavy, C.Cyan, Enum.NormalId.Back)
	neon(gates, "MainGateLeftOutline", Vector3.new(0.35, 8, 0.35), CFrame.new(-12, 4, 45.5), C.Cyan)
	neon(gates, "MainGateRightOutline", Vector3.new(0.35, 8, 0.35), CFrame.new(12, 4, 45.5), C.Cyan)
	textPanel(gates, "ServiceGateSign", Vector3.new(14, 3, 0.5), CFrame.new(69, 6, 24), "TEAM ENTRY", C.DarkNavy, C.Green, Enum.NormalId.Left)
end

local function createSeat(parent, name, cf, color)
	local s = Instance.new("Seat")
	s.Name = name
	s.Size = Vector3.new(3.2, 1, 2.5)
	s.CFrame = cf
	s.Color = color
	s.Material = mat("SmoothPlastic")
	setDecor(s, true)
	s.Parent = parent
	return s
end

local function createSpectatorStand()
	local st = root.Arena_SpectatorStand
	part(st, "StandBase", Vector3.new(62, 2, 18), CFrame.new(-8, 1, -61), C.Concrete, mat("Concrete"), true)
	for row = 1, 5 do
		part(st, "TierStep" .. row, Vector3.new(62, 1.5, 4), CFrame.new(-8, 1.7 + row * 1.35, -69 + row * 3.3), C.Charcoal, mat("Concrete"), true)
		for i = 1, 12 do
			if i ~= 6 and i ~= 7 then
				local x = -36 + i * 4.6
				local color = (i + row) % 3 == 0 and C.DeepBlue or ((i + row) % 4 == 0 and C.Cyan or C.Concrete)
				createSeat(st, "Seat_R" .. row .. "_" .. i, CFrame.new(x, 3 + row * 1.35, -69 + row * 3.3), color)
			end
		end
	end
	part(st, "CentralStair", Vector3.new(8, 8, 18), CFrame.new(-8, 5, -61), Color3.fromRGB(66, 72, 82), mat("Concrete"), true)
	part(st, "BackWall", Vector3.new(66, 10, 1.2), CFrame.new(-8, 9, -75), C.DarkNavy, mat("SmoothPlastic"), true)
	textPanel(st, "SpectatorVoltraSign", Vector3.new(32, 5, 0.4), CFrame.new(-8, 11, -75.8), "STREET\nFOOTBALL", C.DarkNavy, C.Cyan, Enum.NormalId.Back)
	part(st, "CanopyRoof", Vector3.new(72, 1, 18), CFrame.new(-8, 17, -64), C.Charcoal, mat("Metal"), false)
	neon(st, "CanopyCyanFrontEdge", Vector3.new(72, 0.25, 0.35), CFrame.new(-8, 16.5, -54.7), C.Cyan)
	for _, x in ipairs({-42, 26}) do
		part(st, "CanopyColumn", Vector3.new(1.5, 16, 1.5), CFrame.new(x, 8.5, -56), C.Charcoal, mat("Metal"), true)
	end
end

local function createScoreboard()
	local s = model(root.Arena_Scoreboard, "MainScoreboard")
	part(s, "ScoreboardOuterFrame", Vector3.new(38, 16, 2), CFrame.new(40, 24, -54), C.Charcoal, mat("Metal"), false)
	neon(s, "ScoreboardCyanTop", Vector3.new(39, 0.5, 2.3), CFrame.new(40, 32.4, -54), C.Cyan)
	neon(s, "ScoreboardGreenBottom", Vector3.new(35, 0.35, 2.3), CFrame.new(40, 15.8, -54), C.Green)
	local face = part(s, "ScoreboardDisplayFace", Vector3.new(34, 13, 0.4), CFrame.new(40, 24, -55.15), Color3.fromRGB(3, 10, 18), mat("SmoothPlastic"), false)
	local gui = Instance.new("SurfaceGui")
	gui.Name = "ScoreboardGui"
	gui.Face = Enum.NormalId.Front
	gui.LightInfluence = 0
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 50
	gui.Parent = face
	local function label(name, text, pos, size, color, font)
		local l = Instance.new("TextLabel")
		l.Name = name
		l.Text = text
		l.Position = pos
		l.Size = size
		l.BackgroundTransparency = 1
		l.TextColor3 = color or C.Cyan
		l.Font = font or Enum.Font.GothamBlack
		l.TextScaled = true
		l.Parent = gui
		return l
	end
	label("HomeScore", "5", UDim2.fromScale(0.08, 0.12), UDim2.fromScale(0.22, 0.42), C.Cyan)
	label("AwayScore", "3", UDim2.fromScale(0.70, 0.12), UDim2.fromScale(0.22, 0.42), C.Cyan)
	label("MatchTimer", "02:30", UDim2.fromScale(0.37, 0.22), UDim2.fromScale(0.26, 0.24), C.White)
	label("HomeName", "HOME", UDim2.fromScale(0.10, 0.60), UDim2.fromScale(0.20, 0.16), C.Cyan, Enum.Font.GothamBold)
	label("AwayName", "AWAY", UDim2.fromScale(0.70, 0.60), UDim2.fromScale(0.20, 0.16), C.Cyan, Enum.Font.GothamBold)
	label("MatchStatus", "VOLTRA DISTRICT", UDim2.fromScale(0.31, 0.66), UDim2.fromScale(0.38, 0.17), C.Green, Enum.Font.GothamBold)
	label("VTRIcon", "VTR", UDim2.fromScale(0.40, 0.02), UDim2.fromScale(0.20, 0.14), C.Green, Enum.Font.GothamBlack)
	for _, x in ipairs({22, 58}) do
		part(s, "ScoreboardSupport", Vector3.new(3, 24, 3), CFrame.new(x, 11, -53), C.Charcoal, mat("Metal"), true)
	end
end

local function createLightTower(parent, name, x, z, angle, active)
	local m = model(parent, name)
	part(m, "TowerBase", Vector3.new(5, 2, 5), CFrame.new(x, 1, z), C.Charcoal, mat("Metal"), true)
	part(m, "TowerColumn", Vector3.new(2, 34, 2), CFrame.new(x, 18, z), C.Charcoal, mat("Metal"), true)
	neon(m, "VerticalCyanStrip", Vector3.new(0.35, 27, 0.35), CFrame.new(x, 18, z - 1.08), C.Cyan)
	local headCf = CFrame.new(x, 36, z) * CFrame.Angles(0, angle, math.rad(-12))
	part(m, "AngledLampHousing", Vector3.new(12, 2.5, 4), headCf, C.Charcoal, mat("Metal"), false)
	for i = -1, 1 do
		local lamp = part(m, "LampPanel" .. (i + 2), Vector3.new(3.2, 0.35, 2.8), headCf * CFrame.new(i * 3.2, -1.35, 0), C.White, mat("Neon"), false)
		if active and i == 0 then
			addSpotLight(lamp, Enum.NormalId.Bottom, 1.4, 65, C.White)
		end
	end
	neon(m, "GreenMarkerLight", Vector3.new(1, 1, 1), CFrame.new(x, 35.7, z), C.Green)
end

local function createLightTowers()
	local p = root.Arena_LightTowers
	local coords = {
		{-82, -58, math.rad(35), true}, {-28, -82, math.rad(0), false}, {30, -82, math.rad(0), true}, {82, -58, math.rad(-35), false},
		{-82, 58, math.rad(145), true}, {-28, 82, math.rad(180), false}, {30, 82, math.rad(180), true}, {82, 58, math.rad(-145), false},
	}
	for i, c in ipairs(coords) do
		createLightTower(p, "ArenaLightTower" .. string.format("%02d", i), c[1], c[2], c[3], c[4])
	end
end

local function createBench(parent, name, x, y, z, rot)
	local m = model(parent, name)
	local cf = CFrame.new(x, y, z) * CFrame.Angles(0, rot or 0, 0)
	part(m, "BenchSeat", Vector3.new(10, 0.7, 2), cf * CFrame.new(0, 2, 0), C.Concrete2, mat("SmoothPlastic"), true)
	part(m, "BenchBack", Vector3.new(10, 2.2, 0.6), cf * CFrame.new(0, 3.1, 1.1), C.DeepBlue, mat("SmoothPlastic"), true)
	for sx = -3.6, 3.6, 7.2 do
		part(m, "BenchLeg", Vector3.new(0.7, 2, 0.7), cf * CFrame.new(sx, 1, 0), C.Charcoal, mat("Metal"), true)
	end
end

local function createPlanter(parent, name, x, z, sx, sz)
	local m = model(parent, name)
	part(m, "PlanterBox", Vector3.new(sx, 2, sz), CFrame.new(x, 1, z), C.Concrete, mat("Concrete"), true)
	part(m, "Soil", Vector3.new(sx - 1, 0.25, sz - 1), CFrame.new(x, 2.15, z), C.Soil, mat("Ground"), false)
	for i = 1, math.max(2, math.floor(sx / 4)) do
		local ox = -sx / 2 + i * (sx / (math.floor(sx / 4) + 1))
		part(m, "BlockBush" .. i, Vector3.new(2.4, 1.8, 2.4), CFrame.new(x + ox, 3, z), (i % 2 == 0) and C.Leaf1 or C.Leaf2, mat("SmoothPlastic"), false)
	end
	neon(m, "PlanterGroundLight", Vector3.new(sx - 1, 0.15, 0.25), CFrame.new(x, 2.35, z + sz / 2 - 0.3), C.Green)
end

local function createTree(parent, name, x, z, scale)
	local m = model(parent, name)
	local s = scale or 1
	part(m, "Trunk", Vector3.new(2.2 * s, 9 * s, 2.2 * s), CFrame.new(x, 4.5 * s, z), Color3.fromRGB(92, 62, 38), mat("Wood"), true)
	local leaves = {
		{0, 10, 0, 7, 5, 7, C.Leaf1},
		{-2.2, 12.6, 1, 6, 4, 6, C.Leaf2},
		{2.3, 13, -1, 5.5, 4, 5.5, C.Leaf3},
		{0, 15, 0, 5, 3.5, 5, C.Leaf1},
	}
	for i, l in ipairs(leaves) do
		part(m, "LeafCluster" .. i, Vector3.new(l[4] * s, l[5] * s, l[6] * s), CFrame.new(x + l[1] * s, l[2] * s, z + l[3] * s) * CFrame.Angles(0, math.rad((i * 17) % 45), 0), l[7], mat("SmoothPlastic"), false)
	end
end

local function createLockerBuilding()
	local b = root.Buildings_LockerBuilding
	part(b, "LockerBuildingBody", Vector3.new(32, 14, 20), CFrame.new(92, 7, -16), C.Charcoal, mat("Concrete"), true)
	part(b, "LockerRoofCap", Vector3.new(34, 1.2, 22), CFrame.new(92, 14.8, -16), C.DarkNavy, mat("Metal"), true)
	neon(b, "RoofCyanEdge", Vector3.new(34, 0.25, 0.25), CFrame.new(92, 15.5, -5), C.Cyan)
	textPanel(b, "LockerSign", Vector3.new(20, 4, 0.4), CFrame.new(92, 12, -5.7), "VOLTRA LOCKER", C.DarkNavy, C.Cyan, Enum.NormalId.Front)
	for i, door in ipairs({"HOME", "AWAY", "STAFF"}) do
		local x = 80 + i * 6
		part(b, "LockerDoor" .. door, Vector3.new(4.2, 7.5, 0.4), CFrame.new(x, 4, -5.6), C.DeepBlue, mat("SmoothPlastic"), false)
		neon(b, "LockerDoor" .. door .. "Outline", Vector3.new(4.8, 0.25, 0.35), CFrame.new(x, 7.9, -5.9), C.Cyan)
		textPanel(b, "LockerLabel" .. door, Vector3.new(4.6, 1.4, 0.25), CFrame.new(x, 8.8, -6), door, C.DarkNavy, C.Green, Enum.NormalId.Front)
	end
	for i = 1, 5 do
		part(b, "VentPanel" .. i, Vector3.new(3, 0.45, 0.4), CFrame.new(78 + i * 5, 10.2, -5.8), C.Concrete2, mat("Metal"), false)
	end
end

local function createBuilding(parent, name, x, z, sx, sy, sz, label, accent)
	local m = model(parent, name)
	part(m, "BuildingBody", Vector3.new(sx, sy, sz), CFrame.new(x, sy / 2, z), C.Charcoal, mat("Concrete"), true)
	part(m, "RooftopBlock", Vector3.new(sx * 0.5, 4, sz * 0.45), CFrame.new(x + sx * 0.16, sy + 2, z - sz * 0.1), C.DarkNavy, mat("Concrete"), false)
	for row = 1, math.max(2, math.floor(sy / 9)) do
		part(m, "WindowBand" .. row, Vector3.new(sx - 4, 2.2, 0.35), CFrame.new(x, row * 7, z - sz / 2 - 0.2), C.Glass, mat("Glass"), false, 0.18)
	end
	textPanel(m, "StorefrontSign", Vector3.new(math.min(sx - 4, 22), 3, 0.4), CFrame.new(x, 5, z - sz / 2 - 0.45), label, C.DarkNavy, accent or C.Cyan, Enum.NormalId.Front)
	neon(m, "StorefrontTrim", Vector3.new(sx - 3, 0.25, 0.3), CFrame.new(x, 7, z - sz / 2 - 0.55), accent or C.Cyan)
	return m
end

local function createCity()
	local roads = root.City_Roads
	part(roads, "NorthRoad", Vector3.new(320, 0.25, 28), CFrame.new(0, 0.05, -128), C.Road, mat("Asphalt"), true)
	part(roads, "SouthRoad", Vector3.new(320, 0.25, 28), CFrame.new(0, 0.05, 128), C.Road, mat("Asphalt"), true)
	part(roads, "WestRoad", Vector3.new(26, 0.25, 260), CFrame.new(-156, 0.06, 0), C.Road, mat("Asphalt"), true)
	part(roads, "EastRoad", Vector3.new(26, 0.25, 260), CFrame.new(156, 0.06, 0), C.Road, mat("Asphalt"), true)
	for x = -140, 140, 24 do
		part(roads, "NorthLaneMark", Vector3.new(10, 0.08, 0.45), CFrame.new(x, 0.22, -128), C.White, mat("SmoothPlastic"), false)
		part(roads, "SouthLaneMark", Vector3.new(10, 0.08, 0.45), CFrame.new(x, 0.22, 128), C.White, mat("SmoothPlastic"), false)
	end
	local sidewalks = root.City_Sidewalks
	part(sidewalks, "MainPlazaSidewalk", Vector3.new(150, 0.35, 36), CFrame.new(0, 0.18, 78), C.Concrete, mat("Concrete"), true)
	part(sidewalks, "NorthSidewalk", Vector3.new(300, 0.35, 14), CFrame.new(0, 0.18, -108), C.Concrete, mat("Concrete"), true)
	part(sidewalks, "WestSidewalk", Vector3.new(14, 0.35, 240), CFrame.new(-134, 0.18, 0), C.Concrete, mat("Concrete"), true)
	part(sidewalks, "EastSidewalk", Vector3.new(14, 0.35, 240), CFrame.new(134, 0.18, 0), C.Concrete, mat("Concrete"), true)
	for i = -60, 60, 10 do
		part(sidewalks, "CrosswalkStripe" .. i, Vector3.new(2, 0.08, 12), CFrame.new(i, 0.35, 108), C.White, mat("SmoothPlastic"), false)
	end
	local buildings = root.Buildings_BackgroundBuildings
	local data = {
		{"SportsShop", -112, -84, 28, 20, 18, "VTR SUPPLY", C.Cyan},
		{"Cafe", -74, -88, 24, 18, 18, "VOLTRA CAFE", C.Green},
		{"TrainingLab", 96, -86, 34, 26, 22, "VOLTRA LAB", C.Cyan},
		{"CommunityCenter", 124, 42, 34, 22, 24, "PLAYMAKER", C.Green},
		{"Arcade", -118, 48, 30, 28, 20, "THE GRID", C.Cyan},
		{"Market", -104, 92, 26, 20, 18, "PULSE MARKET", C.Green},
		{"Residential", 122, 92, 28, 35, 20, "DISTRICT 05", C.Cyan},
		{"TransitBlock", 72, 112, 32, 24, 18, "RUNLINE", C.Green},
	}
	for _, d in ipairs(data) do
		createBuilding(buildings, d[1], d[2], d[3], d[4], d[5], d[6], d[7], d[8])
	end
	local carParent = root.City_ParkedCars
	for i, c in ipairs({{-116, -124, 0}, {-74, 124, math.pi}, {138, -70, math.pi / 2}, {-156, 76, -math.pi / 2}, {104, 126, math.pi}}) do
		local m = model(carParent, "LowPolyParkedCar" .. i)
		local cf = CFrame.new(c[1], 1, c[2]) * CFrame.Angles(0, c[3], 0)
		part(m, "CarBody", Vector3.new(10, 2.5, 5), cf * CFrame.new(0, 1.6, 0), i % 2 == 0 and C.DeepBlue or C.Charcoal, mat("SmoothPlastic"), true)
		wedge(m, "CarHood", Vector3.new(4, 2, 5), cf * CFrame.new(-4.8, 1.8, 0), C.Concrete2, mat("SmoothPlastic"), false)
		part(m, "CarWindows", Vector3.new(4, 2, 4.4), cf * CFrame.new(1, 3.2, 0), C.Glass, mat("Glass"), false, 0.25)
		for _, ox in ipairs({-3, 3}) do
			for _, oz in ipairs({-2.8, 2.8}) do
				cylinder(m, "Wheel", Vector3.new(1.2, 1.2, 1.2), cf * CFrame.new(ox, 0.9, oz) * CFrame.Angles(math.rad(90), 0, 0), Color3.fromRGB(12, 12, 14), mat("SmoothPlastic"), false)
			end
		end
		neon(m, "CyanHeadlight", Vector3.new(0.25, 0.3, 4), cf * CFrame.new(-5.2, 2.1, 0), C.Cyan)
	end
end

local function createPlaza()
	local p = root.Plaza_MainEntrance
	part(p, "MainPlazaFloor", Vector3.new(96, 0.3, 50), CFrame.new(0, 0.2, 88), C.Concrete, mat("Concrete"), true)
	for ix = -4, 4 do
		for iz = -2, 2 do
			local color = ((ix + iz) % 2 == 0) and C.Concrete or C.Concrete2
			part(p, "PlazaTile", Vector3.new(10, 0.08, 10), CFrame.new(ix * 10, 0.42, 88 + iz * 10), color, mat("Concrete"), false)
		end
	end
	neon(p, "CyanNavigationStripToCourt", Vector3.new(3, 0.12, 46), CFrame.new(-8, 0.55, 66), C.Cyan)
	neon(p, "GreenNavigationStripToLockers", Vector3.new(76, 0.12, 2), CFrame.new(35, 0.56, 93), C.Green)
	textPanel(root.Branding_Logos, "CentralVoltraEmblem", Vector3.new(20, 0.2, 20), CFrame.new(0, 0.68, 88) * CFrame.Angles(math.rad(-90), 0, 0), "VTR", C.DarkNavy, C.Cyan, Enum.NormalId.Front)
	local spawn = Instance.new("SpawnLocation")
	spawn.Name = "VoltraPlazaSpawn"
	spawn.Size = Vector3.new(8, 0.4, 8)
	spawn.CFrame = CFrame.new(0, 0.8, 108)
	spawn.Color = C.Green
	spawn.Material = mat("Neon")
	spawn.Neutral = true
	spawn.Transparency = 0.55
	spawn.Anchored = true
	spawn.CanCollide = false
	spawn.Parent = root.Plaza_SpawnArea
	textPanel(root.Plaza_Signs, "WelcomeMarker", Vector3.new(18, 4, 0.5), CFrame.new(0, 4, 119), "WELCOME TO VOLTRA", C.DarkNavy, C.Green, Enum.NormalId.Back)
	for i, x in ipairs({-32, -18, 22, 36}) do
		createBench(root.Plaza_Benches, "PlazaBench" .. i, x, 0, 104, math.rad(180))
	end
	for i, pos in ipairs({{-44, 74}, {42, 74}, {-42, 108}, {42, 108}}) do
		createPlanter(root.Plaza_Planters, "PlazaPlanter" .. i, pos[1], pos[2], 12, 5)
	end
	local arch = root.Plaza_MainEntrance
	part(arch, "WelcomeLeftPillar", Vector3.new(5, 18, 5), CFrame.new(-28, 9, 124), C.Charcoal, mat("Metal"), true)
	part(arch, "WelcomeRightPillar", Vector3.new(5, 18, 5), CFrame.new(28, 9, 124), C.Charcoal, mat("Metal"), true)
	part(arch, "WelcomeTopBeam", Vector3.new(60, 5, 5), CFrame.new(0, 18, 124), C.DarkNavy, mat("Metal"), true)
	textPanel(arch, "WelcomeDistrictText", Vector3.new(46, 4, 0.4), CFrame.new(0, 18.5, 121.1), "VOLTRA STREET DISTRICT", C.DarkNavy, C.Cyan, Enum.NormalId.Front)
	neon(arch, "WelcomeUndersideGreenLight", Vector3.new(52, 0.35, 0.35), CFrame.new(0, 15.25, 121.5), C.Green)
end

local function createTrainingAndFreestyle()
	local tr = root.TrainingArea_TrainingWall
	part(tr, "TrainingWallBase", Vector3.new(34, 16, 2), CFrame.new(102, 8, 34), C.Charcoal, mat("Metal"), true)
	textPanel(tr, "TrainingDisplay", Vector3.new(18, 4, 0.4), CFrame.new(102, 14, 32.8), "TRAINING 000", C.DarkNavy, C.Cyan, Enum.NormalId.Front)
	for i = 1, 5 do
		local x = 88 + i * 5.6
		local y = 5 + (i % 2) * 4
		part(tr, "Target" .. string.format("%02d", i), Vector3.new(4.2, 4.2, 0.45), CFrame.new(x, y, 32.6), C.DeepBlue, mat("SmoothPlastic"), false)
		neon(tr, "Target" .. string.format("%02d", i) .. "Outline", Vector3.new(4.8, 0.2, 0.25), CFrame.new(x, y + 2.2, 32.3), C.Green)
	end
	part(tr, "ResetButton", Vector3.new(3, 1.5, 0.5), CFrame.new(118, 3, 32.3), C.Cyan, mat("Neon"), false)
	for i, x in ipairs({78, 83}) do
		createBench(root.TrainingArea_Equipment, "WarmupBench" .. i, x, 0, 18, math.rad(90))
	end
	part(root.TrainingArea_Equipment, "TacticalBoard", Vector3.new(8, 5, 0.5), CFrame.new(78, 5, 28), C.DarkNavy, mat("SmoothPlastic"), false)
	for i = 1, 5 do
		cylinder(root.TrainingArea_Equipment, "TrainingCone" .. i, Vector3.new(1.4, 2, 1.4), CFrame.new(84 + i * 2, 1, 20 + (i % 2) * 4), C.Green, mat("Neon"), false)
	end
	local fs = root.FreestyleArea
	part(fs, "FreestyleFloor", Vector3.new(30, 0.3, 24), CFrame.new(-94, 0.35, 38), C.Concrete2, mat("Concrete"), true)
	createCircleSegments(fs, "FreestyleCircle", Vector3.new(-94, 0.62, 38), 8, 0.35, 0.1, C.Cyan, 24)
	textPanel(fs, "TrickScoreDisplay", Vector3.new(15, 4, 0.5), CFrame.new(-94, 5, 25.8), "TRICK SCORE", C.DarkNavy, C.Green, Enum.NormalId.Front)
	createBench(fs, "FreestyleBenchLeft", -108, 0, 38, math.rad(90))
	createBench(fs, "FreestyleBenchRight", -80, 0, 38, math.rad(-90))
	cylinder(fs, "BallSpawnStand", Vector3.new(3, 1.5, 3), CFrame.new(-94, 1, 38), C.Charcoal, mat("Metal"), false)
	local ball = part(fs, "DisplayFootball", Vector3.new(2.8, 2.8, 2.8), CFrame.new(-94, 3, 38), C.White, mat("SmoothPlastic"), false)
	ball.Shape = Enum.PartType.Ball
end

local function createPark()
	local park = root.Park_GrassAreas
	for _, area in ipairs({{-78, 86, 50, 34}, {76, 80, 38, 28}, {-112, -28, 34, 70}, {112, -56, 34, 52}}) do
		part(park, "GrassPatch", Vector3.new(area[3], 0.25, area[4]), CFrame.new(area[1], 0.25, area[2]), Color3.fromRGB(54, 130, 62), mat("Grass"), true)
	end
	local treeParent = root.Park_Trees
	local positions = {
		{-122, -56, 1.0}, {-118, 8, 0.85}, {-122, 76, 1.1}, {-78, 104, 0.9}, {-52, 112, 0.8},
		{70, 104, 1.0}, {108, 72, 0.85}, {122, 12, 1.05}, {118, -82, 0.95}, {76, -104, 0.8},
		{-58, -104, 1.0}, {-104, -94, 0.75}, {92, -38, 0.85}, {-96, 42, 0.75}, {34, 106, 0.8},
		{-138, 112, 0.7}, {138, 108, 0.72}, {-138, -112, 0.76}, {138, -112, 0.76}
	}
	for i, p in ipairs(positions) do
		createTree(treeParent, "BlockyTree" .. string.format("%02d", i), p[1], p[2], p[3])
	end
	for i, z in ipairs({-70, -50, -30, 50, 70}) do
		part(root.Park_Hedges, "ArenaHedgeWest" .. i, Vector3.new(4, 3, 14), CFrame.new(-84, 1.5, z), C.Leaf3, mat("SmoothPlastic"), false)
		part(root.Park_Hedges, "ArenaHedgeEast" .. i, Vector3.new(4, 3, 14), CFrame.new(84, 1.5, z), C.Leaf2, mat("SmoothPlastic"), false)
	end
end

local function createSignsAndBanners()
	local signs = {
		{"COURT", -18, 74, 0}, {"LOCKERS", 58, 78, math.rad(-25)}, {"TRAINING", 78, 46, math.rad(-45)},
		{"FREESTYLE", -66, 58, math.rad(35)}, {"PLAZA", 12, 116, math.rad(180)}, {"EXIT", -42, 122, math.rad(180)}
	}
	for i, s in ipairs(signs) do
		textPanel(root.Branding_DirectionSigns, "DirectionSign" .. i, Vector3.new(10, 3, 0.35), CFrame.new(s[2], 4, s[3]) * CFrame.Angles(0, s[4], 0), s[1] .. " >", C.DarkNavy, C.Cyan, Enum.NormalId.Front)
	end
	for i, p in ipairs({{-74, -52}, {74, -52}, {-74, 54}, {74, 54}, {-136, 24}, {136, -24}}) do
		part(root.Branding_Banners, "BannerPole" .. i, Vector3.new(0.8, 14, 0.8), CFrame.new(p[1], 7, p[2]), C.Charcoal, mat("Metal"), false)
		textPanel(root.Branding_Banners, "VoltraBanner" .. i, Vector3.new(5, 9, 0.25), CFrame.new(p[1], 10, p[2] - 0.45), "VTR\nBALL", C.DeepBlue, i % 2 == 0 and C.Green or C.Cyan, Enum.NormalId.Front)
	end
end

local function createSkyline()
	local sky = root.Skyline
	for i = 1, 24 do
		local x = -160 + i * 14
		local z = -175 - (i % 3) * 10
		local h = 18 + (i * 7 % 45)
		local sx = 10 + (i % 4) * 5
		local color = Color3.fromRGB(42 + (i % 4) * 4, 82 + (i % 5) * 7, 56 + (i % 6) * 4)
		part(sky, "SkylineBuilding" .. string.format("%02d", i), Vector3.new(sx, h, 12), CFrame.new(x, h / 2, z), color, mat("SmoothPlastic"), false, 0.05)
		if i % 4 == 0 then
			part(sky, "SkylineAntenna" .. i, Vector3.new(0.5, 10, 0.5), CFrame.new(x, h + 5, z), color, mat("Metal"), false)
		end
	end
end

local function createCameraPoints()
	local parent = root.Arena_CameraPoints
	local data = {
		{"Camera_MainOverview", Vector3.new(0, 78, 112), Vector3.new(0, 0, 0)},
		{"Camera_FieldEntrance", Vector3.new(0, 18, 74), Vector3.new(0, 4, 0)},
		{"Camera_Scoreboard", Vector3.new(18, 22, -16), Vector3.new(40, 24, -54)},
		{"Camera_StandOverview", Vector3.new(-48, 30, -40), Vector3.new(-8, 8, -61)},
		{"Camera_CityReveal", Vector3.new(-138, 42, 126), Vector3.new(0, 4, 0)},
		{"Camera_MatchIntroHome", Vector3.new(-44, 11, 18), Vector3.new(0, 3, 0)},
		{"Camera_MatchIntroAway", Vector3.new(44, 11, -18), Vector3.new(0, 3, 0)},
		{"Camera_FreestyleArea", Vector3.new(-112, 16, 58), Vector3.new(-94, 3, 38)},
		{"Camera_Plaza", Vector3.new(0, 22, 130), Vector3.new(0, 3, 80)},
	}
	for _, d in ipairs(data) do
		local cf = CFrame.lookAt(d[2], d[3])
		local p = part(parent, d[1], Vector3.new(2, 2, 2), cf, C.Green, mat("Neon"), false, 1)
		p.CanQuery = false
		p.CanTouch = false
	end
end

local function createLighting()
	local function safeSet(instance, property, value)
		pcall(function()
			instance[property] = value
		end)
	end

	-- Command Bar can block Lighting.Technology in some Studio security contexts.
	-- Set Future manually in Lighting properties if Studio refuses this capability.
	safeSet(Lighting, "GlobalShadows", true)
	safeSet(Lighting, "Brightness", 2.2)
	safeSet(Lighting, "ClockTime", 15)
	safeSet(Lighting, "OutdoorAmbient", Color3.fromRGB(116, 135, 155))
	safeSet(Lighting, "Ambient", Color3.fromRGB(80, 92, 105))
	local old = {"VoltraBloom", "VoltraColorCorrection", "VoltraAtmosphere", "VoltraSunRays"}
	for _, name in ipairs(old) do
		local o = Lighting:FindFirstChild(name)
		if o then
			pcall(function()
				o:Destroy()
			end)
		end
	end
	pcall(function()
		local bloom = Instance.new("BloomEffect")
		bloom.Name = "VoltraBloom"
		bloom.Intensity = 0.16
		bloom.Size = 18
		bloom.Threshold = 1.25
		bloom.Parent = Lighting
	end)
	pcall(function()
		local cc = Instance.new("ColorCorrectionEffect")
		cc.Name = "VoltraColorCorrection"
		cc.Brightness = 0.02
		cc.Contrast = 0.08
		cc.Saturation = 0.12
		cc.TintColor = Color3.fromRGB(235, 248, 255)
		cc.Parent = Lighting
	end)
	pcall(function()
		local at = Instance.new("Atmosphere")
		at.Name = "VoltraAtmosphere"
		at.Density = 0.18
		at.Offset = 0.15
		at.Color = Color3.fromRGB(190, 225, 255)
		at.Decay = Color3.fromRGB(92, 120, 150)
		at.Glare = 0.08
		at.Haze = 0.55
		at.Parent = Lighting
	end)
	pcall(function()
		local sr = Instance.new("SunRaysEffect")
		sr.Name = "VoltraSunRays"
		sr.Intensity = 0.035
		sr.Spread = 0.8
		sr.Parent = Lighting
	end)
	local marker = Instance.new("Folder")
	marker.Name = "LightingConfigured"
	marker.Parent = root.EnvironmentLighting
end

local function runStep(stepName, callback)
	GenerationStatus.Value = "Building step: " .. stepName
	print("VoltraStreetDistrict building step: " .. stepName)
	local ok, err = pcall(callback)
	if not ok then
		GenerationStatus.Value = "Failed step: " .. stepName
		warn("VoltraStreetDistrict failed during step '" .. stepName .. "': " .. tostring(err))
		error(err)
	end
end

runStep("Pitch", createPitch)
runStep("Goals", function()
	createGoal("WestGoal", -60, 0)
	createGoal("EastGoal", 60, math.pi)
end)
runStep("ArenaWalls", createArenaWalls)
runStep("SpectatorStand", createSpectatorStand)
runStep("Scoreboard", createScoreboard)
runStep("LightTowers", createLightTowers)
runStep("LockerBuilding", createLockerBuilding)
runStep("City", createCity)
runStep("Plaza", createPlaza)
runStep("TrainingAndFreestyle", createTrainingAndFreestyle)
runStep("Park", createPark)
runStep("SignsAndBanners", createSignsAndBanners)
runStep("Skyline", createSkyline)
runStep("CameraPoints", createCameraPoints)
runStep("Lighting", createLighting)

District:PivotTo(CFrame.new(0, 0, 0))
GenerationStatus.Value = "Complete"
print("VoltraStreetDistrict generated: futuristic low-poly street-football arena, plaza, lockers, training, freestyle area, city, park, skyline, lighting, and organized folders.")

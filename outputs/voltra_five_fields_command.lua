-- Paste this whole script into Roblox Studio Command Bar.
-- It creates five separate Voltra 5v5 street-football environment models in Workspace.

local Workspace = game:GetService("Workspace")

local old = Workspace:FindFirstChild("VoltraFields")
if old then
	old:Destroy()
end

local root = Instance.new("Model")
root.Name = "VoltraFields"
root.Parent = Workspace

local marker = Instance.new("Part")
marker.Name = "VOLTRA_FIVE_FIELDS_COMMAND_RAN"
marker.Size = Vector3.new(12, 12, 12)
marker.Position = Vector3.new(0, 60, 0)
marker.Color = Color3.fromRGB(90, 255, 120)
marker.Material = Enum.Material.Neon
marker.Anchored = true
marker.CanCollide = false
marker.Parent = root

local CFG = {
	PitchLength = 120,
	PitchWidth = 72,
	GoalWidth = 18,
	GoalHeight = 8,
	GoalDepth = 5,
	WallHeight = 4,
	FenceHeight = 9,
	StandRows = 4,
}

local COMMON = {
	White = Color3.fromRGB(235, 245, 240),
	Black = Color3.fromRGB(8, 10, 12),
	Charcoal = Color3.fromRGB(25, 29, 35),
	Grey = Color3.fromRGB(95, 105, 115),
	DarkGlass = Color3.fromRGB(20, 55, 65),
}

local THEMES = {
	CorePark = {
		Display = "VOLTRA CORE PARK",
		Origin = Vector3.new(0, 0, 0),
		Pitch = Color3.fromRGB(35, 53, 48),
		PitchAlt = Color3.fromRGB(42, 70, 58),
		Accent = Color3.fromRGB(0, 200, 255),
		Accent2 = Color3.fromRGB(90, 255, 120),
		Wall = Color3.fromRGB(18, 23, 30),
		Seat = Color3.fromRGB(22, 55, 92),
		Ground = Color3.fromRGB(92, 100, 108),
		Building = Color3.fromRGB(30, 36, 45),
		Window = Color3.fromRGB(18, 90, 130),
		Style = "Core",
	},
	NeonNight = {
		Display = "VOLTRA NEON NIGHT",
		Origin = Vector3.new(430, 0, 0),
		Pitch = Color3.fromRGB(18, 18, 28),
		PitchAlt = Color3.fromRGB(25, 20, 42),
		Accent = Color3.fromRGB(235, 40, 255),
		Accent2 = Color3.fromRGB(0, 220, 255),
		Wall = Color3.fromRGB(10, 8, 16),
		Seat = Color3.fromRGB(75, 25, 115),
		Ground = Color3.fromRGB(34, 30, 45),
		Building = Color3.fromRGB(16, 14, 26),
		Window = Color3.fromRGB(180, 45, 255),
		Style = "Night",
	},
	BeachsidePark = {
		Display = "VOLTRA BEACHSIDE PARK",
		Origin = Vector3.new(860, 0, 0),
		Pitch = Color3.fromRGB(45, 50, 55),
		PitchAlt = Color3.fromRGB(55, 60, 64),
		Accent = Color3.fromRGB(25, 145, 160),
		Accent2 = Color3.fromRGB(0, 205, 235),
		Wall = Color3.fromRGB(235, 225, 200),
		Seat = Color3.fromRGB(25, 105, 190),
		Ground = Color3.fromRGB(225, 200, 155),
		Building = Color3.fromRGB(235, 225, 200),
		Window = Color3.fromRGB(35, 135, 175),
		Style = "Beach",
	},
	IndustrialYard = {
		Display = "VOLTRA INDUSTRIAL YARD",
		Origin = Vector3.new(1290, 0, 0),
		Pitch = Color3.fromRGB(42, 42, 42),
		PitchAlt = Color3.fromRGB(50, 50, 48),
		Accent = Color3.fromRGB(225, 105, 35),
		Accent2 = Color3.fromRGB(0, 190, 215),
		Wall = Color3.fromRGB(70, 70, 70),
		Seat = Color3.fromRGB(190, 80, 30),
		Ground = Color3.fromRGB(55, 55, 55),
		Building = Color3.fromRGB(45, 45, 47),
		Window = Color3.fromRGB(70, 115, 125),
		Style = "Industrial",
	},
	RooftopSkycourt = {
		Display = "VOLTRA ROOFTOP SKYCOURT",
		Origin = Vector3.new(1720, 70, 0),
		Pitch = Color3.fromRGB(10, 30, 50),
		PitchAlt = Color3.fromRGB(13, 42, 70),
		Accent = Color3.fromRGB(0, 220, 240),
		Accent2 = Color3.fromRGB(135, 50, 225),
		Wall = Color3.fromRGB(235, 240, 245),
		Seat = Color3.fromRGB(30, 140, 255),
		Ground = Color3.fromRGB(180, 190, 200),
		Building = Color3.fromRGB(210, 218, 226),
		Window = Color3.fromRGB(95, 170, 220),
		Style = "Rooftop",
	},
}

local function addFolder(parent, name)
	local f = Instance.new("Folder")
	f.Name = name
	f.Parent = parent
	return f
end

local function part(parent, name, size, cf, color, material, collide, transparency)
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = material or Enum.Material.SmoothPlastic
	p.Transparency = transparency or 0
	p.Anchored = true
	p.CanCollide = collide == true
	p.CanTouch = false
	p.CanQuery = collide == true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = parent
	return p
end

local function wedge(parent, name, size, cf, color, material, collide)
	local p = Instance.new("WedgePart")
	p.Name = name
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = material or Enum.Material.SmoothPlastic
	p.Anchored = true
	p.CanCollide = collide == true
	p.CanTouch = false
	p.CanQuery = collide == true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = parent
	return p
end

local function cyl(parent, name, size, cf, color, material, collide)
	local p = part(parent, name, size, cf, color, material, collide)
	p.Shape = Enum.PartType.Cylinder
	return p
end

local function neon(parent, name, size, cf, color)
	return part(parent, name, size, cf, color, Enum.Material.Neon, false)
end

local function model(parent, name)
	local m = Instance.new("Model")
	m.Name = name
	m.Parent = parent
	return m
end

local function textPanel(parent, name, size, cf, text, bg, fg, face)
	local p = part(parent, name, size, cf, bg, Enum.Material.SmoothPlastic, false)
	local gui = Instance.new("SurfaceGui")
	gui.Name = "SurfaceGui"
	gui.Face = face or Enum.NormalId.Front
	gui.LightInfluence = 0
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 42
	gui.Parent = p
	local label = Instance.new("TextLabel")
	label.Name = "Text"
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Text = text
	label.Font = Enum.Font.GothamBlack
	label.TextScaled = true
	label.TextColor3 = fg
	label.TextStrokeColor3 = Color3.new(0, 0, 0)
	label.TextStrokeTransparency = 0.35
	label.Parent = gui
	return p
end

local function circle(parent, prefix, origin, cx, cz, radius, startDeg, endDeg, segments, width, color)
	local startR = math.rad(startDeg or 0)
	local endR = math.rad(endDeg or 360)
	local arc = endR - startR
	local count = segments or 48
	for i = 1, count do
		local t = startR + arc * ((i - 0.5) / count)
		local len = math.abs(arc) * radius / count
		local x = cx + math.cos(t) * radius
		local z = cz + math.sin(t) * radius
		part(parent, prefix .. string.format("%02d", i), Vector3.new(len * 1.04, 0.13, width or 0.42), CFrame.new(origin + Vector3.new(x, 1.08, z)) * CFrame.Angles(0, -t, 0), color, Enum.Material.SmoothPlastic, false)
	end
end

local function createLineX(parent, name, origin, x, z, length, width, color)
	return part(parent, name, Vector3.new(length, 0.15, width or 0.48), CFrame.new(origin + Vector3.new(x, 1.06, z)), color, Enum.Material.SmoothPlastic, false)
end

local function createLineZ(parent, name, origin, x, z, length, width, color)
	return part(parent, name, Vector3.new(width or 0.48, 0.15, length), CFrame.new(origin + Vector3.new(x, 1.06, z)), color, Enum.Material.SmoothPlastic, false)
end

local function createPitch(map, folders, theme)
	local o = theme.Origin
	local pitch = folders.Pitch
	part(pitch, "PitchBase", Vector3.new(124, 1, 76), CFrame.new(o), theme.Pitch, Enum.Material.SmoothPlastic, true)
	for i = 1, 12 do
		local x = -55 + (i - 1) * 10
		part(pitch, "TurfOrCourtStripe" .. i, Vector3.new(10, 0.2, 74), CFrame.new(o + Vector3.new(x, 0.65, 0)), i % 2 == 0 and theme.PitchAlt or theme.Pitch, Enum.Material.SmoothPlastic, true)
	end
	local white = COMMON.White
	createLineX(pitch, "BoundaryNorth", o, 0, -36, 120, 0.55, white)
	createLineX(pitch, "BoundarySouth", o, 0, 36, 120, 0.55, white)
	createLineZ(pitch, "BoundaryWest", o, -60, 0, 72, 0.55, white)
	createLineZ(pitch, "BoundaryEast", o, 60, 0, 72, 0.55, white)
	createLineZ(pitch, "HalfwayLine", o, 0, 0, 72, 0.5, white)
	circle(pitch, "CenterCircleSegment", o, 0, 0, 11, 0, 360, 64, 0.45, white)
	cyl(pitch, "CenterSpot", Vector3.new(1.25, 0.12, 1.25), CFrame.new(o + Vector3.new(0, 1.16, 0)), white, Enum.Material.SmoothPlastic, false)
	circle(pitch, "CenterAccentHalo", o, 0, 0, 12.3, 0, 360, 64, 0.16, theme.Accent)

	for _, side in ipairs({{-60, 1, "West"}, {60, -1, "East"}}) do
		local gx, dir, prefix = side[1], side[2], side[3]
		createLineZ(pitch, prefix .. "GoalMouthLine", o, gx + dir * 0.7, 0, 22, 0.42, white)
		createLineZ(pitch, prefix .. "GoalBoxBack", o, gx + dir * 7, 0, 24, 0.42, white)
		createLineX(pitch, prefix .. "GoalBoxTop", o, gx + dir * 3.5, -12, 7, 0.42, white)
		createLineX(pitch, prefix .. "GoalBoxBottom", o, gx + dir * 3.5, 12, 7, 0.42, white)
		createLineZ(pitch, prefix .. "PenaltyAreaBack", o, gx + dir * 18, 0, 44, 0.48, white)
		createLineX(pitch, prefix .. "PenaltyAreaTop", o, gx + dir * 9, -22, 18, 0.48, white)
		createLineX(pitch, prefix .. "PenaltyAreaBottom", o, gx + dir * 9, 22, 18, 0.48, white)
		cyl(pitch, prefix .. "PenaltySpot", Vector3.new(1.15, 0.12, 1.15), CFrame.new(o + Vector3.new(gx + dir * 14, 1.16, 0)), white, Enum.Material.SmoothPlastic, false)
		if prefix == "West" then
			circle(pitch, prefix .. "PenaltyArcSegment", o, gx + dir * 14, 0, 8.5, -58, 58, 28, 0.42, white)
		else
			circle(pitch, prefix .. "PenaltyArcSegment", o, gx + dir * 14, 0, 8.5, 122, 238, 28, 0.42, white)
		end
		neon(pitch, prefix .. "GoalAreaAccentTop", Vector3.new(10, 0.08, 0.18), CFrame.new(o + Vector3.new(gx + dir * 5, 1.2, -9.5)), theme.Accent)
		neon(pitch, prefix .. "GoalAreaAccentBottom", Vector3.new(10, 0.08, 0.18), CFrame.new(o + Vector3.new(gx + dir * 5, 1.2, 9.5)), theme.Accent)
	end

	circle(pitch, "CornerArcNW", o, -60, -36, 4, 0, 90, 14, 0.38, white)
	circle(pitch, "CornerArcSW", o, -60, 36, 4, -90, 0, 14, 0.38, white)
	circle(pitch, "CornerArcNE", o, 60, -36, 4, 90, 180, 14, 0.38, white)
	circle(pitch, "CornerArcSE", o, 60, 36, 4, 180, 270, 14, 0.38, white)
	for i = 1, 9 do
		local x = -44 + (i - 1) * 11
		createLineZ(pitch, "NorthTouchlineHash" .. i, o, x, -34.2, 3, 0.18, theme.Accent)
		createLineZ(pitch, "SouthTouchlineHash" .. i, o, x, 34.2, 3, 0.18, theme.Accent)
	end
end

local function createGoal(folders, theme, sideName, x, rot)
	local o = theme.Origin
	local g = model(folders.Goals, sideName .. "Goal")
	local cf = CFrame.new(o + Vector3.new(x, 4, 0)) * CFrame.Angles(0, rot, 0)
	part(g, "GoalFrameCrossbar", Vector3.new(1.1, 1.1, CFG.GoalWidth), cf * CFrame.new(0, 4, 0), COMMON.White, Enum.Material.SmoothPlastic, true)
	part(g, "GoalFrameLeftPost", Vector3.new(1.1, CFG.GoalHeight, 1.1), cf * CFrame.new(0, 0, -CFG.GoalWidth / 2), COMMON.White, Enum.Material.SmoothPlastic, true)
	part(g, "GoalFrameRightPost", Vector3.new(1.1, CFG.GoalHeight, 1.1), cf * CFrame.new(0, 0, CFG.GoalWidth / 2), COMMON.White, Enum.Material.SmoothPlastic, true)
	part(g, "GoalDepthFrame", Vector3.new(CFG.GoalDepth, 0.6, CFG.GoalWidth), cf * CFrame.new(-CFG.GoalDepth / 2, 4, 0), theme.Wall, Enum.Material.Metal, false)
	neon(g, "GoalAccentTrim", Vector3.new(0.35, 0.35, CFG.GoalWidth + 2), cf * CFrame.new(0, 4.8, 0), theme.Accent)
	part(g, "GoalNetPanel", Vector3.new(0.35, 7, CFG.GoalWidth), cf * CFrame.new(-CFG.GoalDepth, 0, 0), COMMON.White, Enum.Material.Glass, false, 0.55)
	part(g, "BackStop", Vector3.new(1, 9, CFG.GoalWidth + 6), CFrame.new(o + Vector3.new(x + (x < 0 and -4 or 4), 4.5, 0)), theme.Wall, Enum.Material.SmoothPlastic, true)
	local trigger = part(g, "GoalTrigger", Vector3.new(3, 7, CFG.GoalWidth - 1), cf * CFrame.new(-1.5, 0, 0), Color3.fromRGB(255, 255, 255), Enum.Material.SmoothPlastic, false, 1)
	trigger.CanQuery = true
	part(g, "GoalLine", Vector3.new(0.25, 0.12, CFG.GoalWidth), CFrame.new(o + Vector3.new(x, 1.18, 0)), theme.Accent, Enum.Material.Neon, false)
end

local function createEnclosure(folders, theme)
	local o = theme.Origin
	local e = folders.Enclosure
	for _, z in ipairs({-45, 45}) do
		for i = 1, 10 do
			local x = -60 + (i - 1) * 13.3
			part(e, "WallPanel_" .. z .. "_" .. i, Vector3.new(12, CFG.WallHeight, 1.1), CFrame.new(o + Vector3.new(x, 2.5, z)), theme.Wall, Enum.Material.SmoothPlastic, true)
			part(e, "FencePanel_" .. z .. "_" .. i, Vector3.new(12, CFG.FenceHeight, 0.35), CFrame.new(o + Vector3.new(x, 9, z)), COMMON.DarkGlass, Enum.Material.Glass, false, 0.45)
			neon(e, "TopRail_" .. z .. "_" .. i, Vector3.new(12, 0.22, 0.3), CFrame.new(o + Vector3.new(x, 13.7, z)), theme.Accent)
		end
	end
	for _, x in ipairs({-69, 69}) do
		for i = 1, 7 do
			local z = -36 + (i - 1) * 12
			part(e, "SideWallPanel_" .. x .. "_" .. i, Vector3.new(1.1, CFG.WallHeight, 11), CFrame.new(o + Vector3.new(x, 2.5, z)), theme.Wall, Enum.Material.SmoothPlastic, true)
			part(e, "SideFencePanel_" .. x .. "_" .. i, Vector3.new(0.35, CFG.FenceHeight, 11), CFrame.new(o + Vector3.new(x, 9, z)), COMMON.DarkGlass, Enum.Material.Glass, false, 0.45)
			neon(e, "SideTopRail_" .. x .. "_" .. i, Vector3.new(0.3, 0.22, 11), CFrame.new(o + Vector3.new(x, 13.7, z)), theme.Accent)
		end
	end
	for _, c in ipairs({Vector3.new(-69, 7, -45), Vector3.new(69, 7, -45), Vector3.new(-69, 7, 45), Vector3.new(69, 7, 45)}) do
		part(e, "CornerPost", Vector3.new(4, 14, 4), CFrame.new(o + c), theme.Wall, Enum.Material.Metal, true)
		neon(e, "CornerPostAccent", Vector3.new(0.35, 11, 0.35), CFrame.new(o + c + Vector3.new(0, 0, -2.1)), theme.Accent)
	end
	textPanel(folders.Branding, "MainGateSign", Vector3.new(24, 4, 0.5), CFrame.new(o + Vector3.new(0, 8, 47)), theme.Display, COMMON.Black, theme.Accent, Enum.NormalId.Back)
	textPanel(folders.Branding, "TeamEntranceSign", Vector3.new(16, 3, 0.5), CFrame.new(o + Vector3.new(70, 6, 20)) * CFrame.Angles(0, math.rad(-90), 0), "TEAM ENTRY", COMMON.Black, theme.Accent2, Enum.NormalId.Front)
end

local function createStand(folders, theme)
	local o = theme.Origin
	local s = folders.SpectatorStand
	part(s, "StandBase", Vector3.new(64, 2, 18), CFrame.new(o + Vector3.new(-12, 1, -65)), theme.Ground, Enum.Material.Concrete, true)
	for row = 1, CFG.StandRows do
		part(s, "TierStep" .. row, Vector3.new(64, 1.1, 3.2), CFrame.new(o + Vector3.new(-12, 2 + row * 1.2, -72 + row * 3.2)), theme.Wall, Enum.Material.Concrete, true)
		for i = 1, 12 do
			if i ~= 6 and i ~= 7 then
				part(s, "Seat_R" .. row .. "_" .. i, Vector3.new(3.4, 0.8, 2.2), CFrame.new(o + Vector3.new(-42 + i * 4.5, 3 + row * 1.2, -72 + row * 3.2)), (i + row) % 3 == 0 and theme.Accent or theme.Seat, Enum.Material.SmoothPlastic, true)
			end
		end
	end
	part(s, "CentralStairs", Vector3.new(7, 7, 18), CFrame.new(o + Vector3.new(-12, 5, -65)), theme.Ground, Enum.Material.Concrete, true)
	part(s, "CanopyRoof", Vector3.new(72, 1, 18), CFrame.new(o + Vector3.new(-12, 16, -65)), theme.Wall, Enum.Material.Metal, false)
	neon(s, "CanopyAccentStrip", Vector3.new(72, 0.25, 0.35), CFrame.new(o + Vector3.new(-12, 15.4, -55.5)), theme.Accent)
	textPanel(s, "StandHeader", Vector3.new(30, 4, 0.5), CFrame.new(o + Vector3.new(-12, 11, -76)), "VOLTRA", COMMON.Black, theme.Accent, Enum.NormalId.Back)
end

local function createScoreboard(folders, theme)
	local o = theme.Origin
	local sb = model(folders.Scoreboard, "MainScoreboard")
	part(sb, "Frame", Vector3.new(34, 13, 2), CFrame.new(o + Vector3.new(38, 21, -55)), COMMON.Black, Enum.Material.Metal, false)
	neon(sb, "TopAccent", Vector3.new(35, 0.35, 2.2), CFrame.new(o + Vector3.new(38, 27.8, -55)), theme.Accent)
	local face = part(sb, "DisplayFace", Vector3.new(30, 10, 0.4), CFrame.new(o + Vector3.new(38, 21, -56.2)), Color3.fromRGB(3, 6, 8), Enum.Material.SmoothPlastic, false)
	local gui = Instance.new("SurfaceGui")
	gui.Name = "ScoreboardGui"
	gui.Face = Enum.NormalId.Front
	gui.LightInfluence = 0
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 50
	gui.Parent = face
	local function label(name, text, pos, size, color)
		local l = Instance.new("TextLabel")
		l.Name = name
		l.Text = text
		l.Position = pos
		l.Size = size
		l.BackgroundTransparency = 1
		l.Font = Enum.Font.GothamBlack
		l.TextScaled = true
		l.TextColor3 = color
		l.Parent = gui
	end
	label("HomeName", "HOME", UDim2.fromScale(0.08, 0.12), UDim2.fromScale(0.22, 0.16), COMMON.White)
	label("AwayName", "AWAY", UDim2.fromScale(0.70, 0.12), UDim2.fromScale(0.22, 0.16), COMMON.White)
	label("HomeScore", "00", UDim2.fromScale(0.08, 0.34), UDim2.fromScale(0.22, 0.36), theme.Accent2)
	label("AwayScore", "00", UDim2.fromScale(0.70, 0.34), UDim2.fromScale(0.22, 0.36), theme.Accent2)
	label("MatchTimer", "05:00", UDim2.fromScale(0.36, 0.36), UDim2.fromScale(0.28, 0.20), theme.Accent)
	label("MatchStatus", theme.Display, UDim2.fromScale(0.25, 0.72), UDim2.fromScale(0.50, 0.16), COMMON.White)
	part(sb, "LeftSupport", Vector3.new(2.5, 18, 2.5), CFrame.new(o + Vector3.new(22, 10, -54)), theme.Wall, Enum.Material.Metal, true)
	part(sb, "RightSupport", Vector3.new(2.5, 18, 2.5), CFrame.new(o + Vector3.new(54, 10, -54)), theme.Wall, Enum.Material.Metal, true)
end

local function createLightTower(folders, theme, name, x, z, active)
	local o = theme.Origin
	local m = model(folders.Lighting, name)
	part(m, "Base", Vector3.new(5, 2, 5), CFrame.new(o + Vector3.new(x, 1, z)), theme.Wall, Enum.Material.Metal, true)
	part(m, "Column", Vector3.new(2, 30, 2), CFrame.new(o + Vector3.new(x, 16, z)), theme.Wall, Enum.Material.Metal, true)
	neon(m, "VerticalAccent", Vector3.new(0.35, 24, 0.35), CFrame.new(o + Vector3.new(x, 16, z - 1.1)), theme.Accent)
	local lamp = neon(m, "LampPanel", Vector3.new(13, 2, 4), CFrame.new(o + Vector3.new(x, 32, z)), COMMON.White)
	if active then
		local light = Instance.new("SpotLight")
		light.Name = "FieldSpot"
		light.Face = Enum.NormalId.Bottom
		light.Brightness = 1.1
		light.Range = 70
		light.Angle = 85
		light.Color = COMMON.White
		light.Parent = lamp
	end
end

local function createSharedProps(folders, theme)
	local o = theme.Origin
	for i, p in ipairs({{-80, -60}, {80, -60}, {-80, 60}, {80, 60}, {0, 72}, {0, -82}}) do
		createLightTower(folders, theme, "LightTower" .. i, p[1], p[2], i <= 4)
	end
	for i, x in ipairs({-38, -20, 22, 40}) do
		part(folders.Props, "BenchSeat" .. i, Vector3.new(10, 0.7, 2), CFrame.new(o + Vector3.new(x, 2, 70)), theme.Ground, Enum.Material.SmoothPlastic, true)
		part(folders.Props, "BenchBack" .. i, Vector3.new(10, 2, 0.6), CFrame.new(o + Vector3.new(x, 3, 71.2)), theme.Wall, Enum.Material.SmoothPlastic, true)
	end
	local spawn = Instance.new("SpawnLocation")
	spawn.Name = "Spawn_Main"
	spawn.Size = Vector3.new(8, 0.4, 8)
	spawn.CFrame = CFrame.new(o + Vector3.new(0, 1.2, 88))
	spawn.Color = theme.Accent
	spawn.Material = Enum.Material.Neon
	spawn.Transparency = 0.55
	spawn.Anchored = true
	spawn.Neutral = true
	spawn.CanCollide = false
	spawn.Parent = folders.SpawnPoints
	for _, cam in ipairs({
		{"Camera_Overview", Vector3.new(0, 74, 110), Vector3.new(0, 0, 0)},
		{"Camera_Entrance", Vector3.new(0, 18, 84), Vector3.new(0, 3, 0)},
		{"Camera_HomeIntro", Vector3.new(-44, 10, 20), Vector3.new(0, 3, 0)},
		{"Camera_AwayIntro", Vector3.new(44, 10, -20), Vector3.new(0, 3, 0)},
		{"Camera_Scoreboard", Vector3.new(20, 25, -24), Vector3.new(38, 21, -55)},
		{"Camera_Spectator", Vector3.new(-50, 28, -44), Vector3.new(-12, 8, -65)},
		{"Camera_Corner", Vector3.new(-74, 22, 54), Vector3.new(0, 2, 0)},
		{"Camera_CityReveal", Vector3.new(-120, 44, 116), Vector3.new(0, 2, 0)},
	}) do
		local p = part(folders.CameraPoints, cam[1], Vector3.new(2, 2, 2), CFrame.lookAt(o + cam[2], o + cam[3]), theme.Accent, Enum.Material.Neon, false, 1)
		p.CanQuery = false
	end
end

local function createBlockBuilding(parent, theme, name, x, z, sx, sy, sz, label)
	local o = theme.Origin
	local m = model(parent, name)
	part(m, "Body", Vector3.new(sx, sy, sz), CFrame.new(o + Vector3.new(x, sy / 2, z)), theme.Building, Enum.Material.Concrete, true)
	part(m, "RoofCap", Vector3.new(sx + 2, 1, sz + 2), CFrame.new(o + Vector3.new(x, sy + 0.6, z)), theme.Wall, Enum.Material.SmoothPlastic, false)
	part(m, "WindowBandFront", Vector3.new(sx - 4, 3, 0.35), CFrame.new(o + Vector3.new(x, sy * 0.58, z - sz / 2 - 0.2)), theme.Window, Enum.Material.Glass, false, 0.15)
	neon(m, "AccentSignStrip", Vector3.new(sx - 4, 0.35, 0.3), CFrame.new(o + Vector3.new(x, 5.8, z - sz / 2 - 0.4)), theme.Accent)
	textPanel(m, "Sign", Vector3.new(math.min(sx - 4, 22), 3, 0.4), CFrame.new(o + Vector3.new(x, 4, z - sz / 2 - 0.6)), label, COMMON.Black, theme.Accent, Enum.NormalId.Front)
	return m
end

local function createTree(parent, theme, name, x, z)
	local o = theme.Origin
	local m = model(parent, name)
	part(m, "Trunk", Vector3.new(2, 8, 2), CFrame.new(o + Vector3.new(x, 4, z)), Color3.fromRGB(95, 62, 35), Enum.Material.Wood, true)
	for i, off in ipairs({Vector3.new(0, 9, 0), Vector3.new(-2, 11, 1), Vector3.new(2, 11, -1), Vector3.new(0, 13, 0)}) do
		part(m, "LeafCluster" .. i, Vector3.new(6 - i * 0.4, 4, 6 - i * 0.4), CFrame.new(o + Vector3.new(x, 0, z) + off) * CFrame.Angles(0, math.rad(i * 18), 0), Color3.fromRGB(55, 145 + i * 10, 65), Enum.Material.SmoothPlastic, false)
	end
end

local function createPalm(parent, theme, name, x, z)
	local o = theme.Origin
	local m = model(parent, name)
	for i = 1, 4 do
		cyl(m, "PalmTrunk" .. i, Vector3.new(2, 5, 2), CFrame.new(o + Vector3.new(x + i * 0.4, 2.5 + i * 3, z)) * CFrame.Angles(0, 0, math.rad(8)), Color3.fromRGB(145, 92, 42), Enum.Material.Wood, true)
	end
	for i = 1, 8 do
		local a = math.rad(i * 45)
		wedge(m, "PalmLeaf" .. i, Vector3.new(4, 1, 10), CFrame.new(o + Vector3.new(x + math.cos(a) * 3, 16, z + math.sin(a) * 3)) * CFrame.Angles(0, -a, math.rad(18)), Color3.fromRGB(50, 170, 65), Enum.Material.SmoothPlastic, false)
	end
end

local function createContainer(parent, theme, name, x, z, color)
	local o = theme.Origin
	local m = model(parent, name)
	part(m, "ContainerBox", Vector3.new(22, 9, 9), CFrame.new(o + Vector3.new(x, 4.5, z)), color, Enum.Material.Metal, true)
	for i = -4, 4, 2 do
		part(m, "Rib" .. i, Vector3.new(0.35, 9.4, 9.3), CFrame.new(o + Vector3.new(x + i * 2, 4.7, z)), theme.Wall, Enum.Material.Metal, false)
	end
	textPanel(m, "ContainerLogo", Vector3.new(10, 3, 0.35), CFrame.new(o + Vector3.new(x, 5, z - 4.7)), "VOLTRA", COMMON.Black, theme.Accent, Enum.NormalId.Front)
end

local function createPipe(parent, theme, name, x, y, z, length, horizontal)
	local o = theme.Origin
	local cf = CFrame.new(o + Vector3.new(x, y, z)) * (horizontal and CFrame.Angles(0, 0, math.rad(90)) or CFrame.Angles(math.rad(90), 0, 0))
	cyl(parent, name, Vector3.new(2, length, 2), cf, Color3.fromRGB(95, 95, 95), Enum.Material.Metal, false)
end

local function createPlanter(parent, theme, name, x, z, sx, sz)
	local o = theme.Origin
	local m = model(parent, name)
	part(m, "PlanterBox", Vector3.new(sx, 2, sz), CFrame.new(o + Vector3.new(x, 1, z)), theme.Ground, Enum.Material.Concrete, true)
	part(m, "Soil", Vector3.new(sx - 1, 0.25, sz - 1), CFrame.new(o + Vector3.new(x, 2.15, z)), Color3.fromRGB(48, 38, 30), Enum.Material.Ground, false)
	for i = 1, math.max(2, math.floor(sx / 4)) do
		local ox = -sx / 2 + i * (sx / (math.floor(sx / 4) + 1))
		part(m, "LowBush" .. i, Vector3.new(2.5, 1.8, 2.5), CFrame.new(o + Vector3.new(x + ox, 3, z)), Color3.fromRGB(60, 155, 65), Enum.Material.SmoothPlastic, false)
	end
	neon(m, "PlanterAccent", Vector3.new(sx - 1, 0.16, 0.25), CFrame.new(o + Vector3.new(x, 2.35, z + sz / 2 - 0.35)), theme.Accent)
end

local function createLowPolyVehicle(parent, theme, name, x, z, rot)
	local o = theme.Origin
	local m = model(parent, name)
	local cf = CFrame.new(o + Vector3.new(x, 1.2, z)) * CFrame.Angles(0, rot or 0, 0)
	part(m, "CarBody", Vector3.new(10, 2.4, 5), cf * CFrame.new(0, 1.3, 0), theme.Style == "Industrial" and theme.Accent or theme.Wall, Enum.Material.SmoothPlastic, true)
	wedge(m, "CarHood", Vector3.new(4, 1.8, 5), cf * CFrame.new(-4.8, 1.6, 0), theme.Ground, Enum.Material.SmoothPlastic, false)
	part(m, "WindowBlock", Vector3.new(4, 1.8, 4.4), cf * CFrame.new(1, 2.8, 0), theme.Window, Enum.Material.Glass, false, 0.2)
	for _, ox in ipairs({-3, 3}) do
		for _, oz in ipairs({-2.8, 2.8}) do
			cyl(m, "Wheel", Vector3.new(1.2, 1.2, 1.2), cf * CFrame.new(ox, 0.5, oz) * CFrame.Angles(math.rad(90), 0, 0), COMMON.Black, Enum.Material.SmoothPlastic, false)
		end
	end
	neon(m, "HeadlightStrip", Vector3.new(0.25, 0.28, 4), cf * CFrame.new(-5.2, 1.8, 0), theme.Accent)
end

local function createRoadsAndCityFurniture(folders, theme)
	local o = theme.Origin
	local roadColor = theme.Style == "Beach" and Color3.fromRGB(72, 78, 82) or Color3.fromRGB(34, 38, 44)
	if theme.Style ~= "Rooftop" then
		part(folders.Environment, "NorthRoad", Vector3.new(320, 0.25, 24), CFrame.new(o + Vector3.new(0, 0.02, -132)), roadColor, Enum.Material.Asphalt, true)
		part(folders.Environment, "SouthRoad", Vector3.new(320, 0.25, 24), CFrame.new(o + Vector3.new(0, 0.02, 132)), roadColor, Enum.Material.Asphalt, true)
		part(folders.Environment, "WestRoad", Vector3.new(24, 0.25, 240), CFrame.new(o + Vector3.new(-154, 0.02, 0)), roadColor, Enum.Material.Asphalt, true)
		part(folders.Environment, "EastRoad", Vector3.new(24, 0.25, 240), CFrame.new(o + Vector3.new(154, 0.02, 0)), roadColor, Enum.Material.Asphalt, true)
		for x = -130, 130, 26 do
			part(folders.Environment, "NorthLaneMark" .. x, Vector3.new(10, 0.08, 0.45), CFrame.new(o + Vector3.new(x, 0.25, -132)), COMMON.White, Enum.Material.SmoothPlastic, false)
			part(folders.Environment, "SouthLaneMark" .. x, Vector3.new(10, 0.08, 0.45), CFrame.new(o + Vector3.new(x, 0.25, 132)), COMMON.White, Enum.Material.SmoothPlastic, false)
		end
		for x = -46, 46, 8 do
			part(folders.Environment, "CrosswalkSouth" .. x, Vector3.new(3, 0.09, 12), CFrame.new(o + Vector3.new(x, 0.32, 116)), COMMON.White, Enum.Material.SmoothPlastic, false)
			part(folders.Environment, "CrosswalkNorth" .. x, Vector3.new(3, 0.09, 12), CFrame.new(o + Vector3.new(x, 0.32, -116)), COMMON.White, Enum.Material.SmoothPlastic, false)
		end
		for i, v in ipairs({{-122, 124, 0}, {-82, 124, 0}, {118, 124, math.pi}, {-154, 54, math.rad(90)}, {154, -62, math.rad(-90)}}) do
			createLowPolyVehicle(folders.Props, theme, "ParkedVehicle" .. i, v[1], v[2], v[3])
		end
	else
		for _, edge in ipairs({{-108, 0, 0.6, 160}, {108, 0, 0.6, 160}, {0, -78, 220, 0.6}, {0, 78, 220, 0.6}}) do
			part(folders.Environment, "RooftopSafetyRail", Vector3.new(edge[3], 4, edge[4]), CFrame.new(o + Vector3.new(edge[1], 6, edge[2])), theme.Window, Enum.Material.Glass, false, 0.35)
			neon(folders.Environment, "RooftopRailGlow", Vector3.new(math.max(edge[3], 0.3), 0.25, math.max(edge[4], 0.3)), CFrame.new(o + Vector3.new(edge[1], 8.4, edge[2])), theme.Accent)
		end
	end

	for i, p in ipairs({{-92, 82}, {-56, 104}, {-18, 96}, {28, 104}, {68, 84}, {112, 28}, {-118, 20}, {118, -28}}) do
		createPlanter(folders.Environment, theme, "DistrictPlanter" .. i, p[1], p[2], i % 2 == 0 and 12 or 9, 6)
	end
	for i, p in ipairs({{-96, 66}, {-44, 66}, {44, 66}, {96, 66}, {-96, -66}, {96, -66}}) do
		textPanel(folders.Branding, "DirectionBoard" .. i, Vector3.new(12, 3.2, 0.35), CFrame.new(o + Vector3.new(p[1], 5, p[2])), i % 2 == 0 and "COURT" or "VOLTRA", COMMON.Black, theme.Accent, Enum.NormalId.Front)
	end
end

local function createMapSpecificLandmarks(folders, theme)
	local o = theme.Origin
	if theme.Style == "Core" then
		textPanel(folders.Branding, "LargeVoltraEntranceArchSign", Vector3.new(58, 7, 1), CFrame.new(o + Vector3.new(-28, 20, 126)), "VOLTRA", COMMON.Black, theme.Accent, Enum.NormalId.Front)
		part(folders.Props, "EntranceArchLeftPillar", Vector3.new(6, 22, 6), CFrame.new(o + Vector3.new(-62, 11, 126)), theme.Wall, Enum.Material.Metal, true)
		part(folders.Props, "EntranceArchRightPillar", Vector3.new(6, 22, 6), CFrame.new(o + Vector3.new(6, 11, 126)), theme.Wall, Enum.Material.Metal, true)
		neon(folders.Props, "EntranceArchUnderglow", Vector3.new(64, 0.35, 0.35), CFrame.new(o + Vector3.new(-28, 16, 124)), theme.Accent2)
		createBlockBuilding(folders.Buildings, theme, "RooftopLounge", -18, -134, 46, 26, 24, "ROOFTOP LOUNGE")
		createBlockBuilding(folders.Buildings, theme, "FreestyleCourtBuilding", 130, 82, 40, 20, 24, "FREESTYLE")
		createBlockBuilding(folders.Buildings, theme, "ApartmentTower", 132, -90, 34, 54, 26, "APARTMENTS")
		for i = 1, 14 do
			createTree(folders.Environment, theme, "DenseCityTree" .. i, -140 + (i % 7) * 42, -102 + math.floor(i / 7) * 190)
		end
	elseif theme.Style == "Night" then
		for i = 1, 5 do
			textPanel(folders.Branding, "VerticalNeonBillboard" .. i, Vector3.new(8, 22, 0.6), CFrame.new(o + Vector3.new(-138 + i * 58, 20, -112)), i % 2 == 0 and "GAME\nON" or "VTR", COMMON.Black, i % 2 == 0 and theme.Accent or theme.Accent2, Enum.NormalId.Front)
		end
	elseif theme.Style == "Beach" then
		textPanel(folders.Branding, "PromenadeArch", Vector3.new(38, 6, 1), CFrame.new(o + Vector3.new(-26, 11, 126)), "VOLTRA BEACH", COMMON.Black, theme.Accent2, Enum.NormalId.Front)
		for i = 1, 4 do
			part(folders.Props, "Surfboard" .. i, Vector3.new(2, 8, 0.35), CFrame.new(o + Vector3.new(-130 + i * 14, 4.5, -84)) * CFrame.Angles(0, 0, math.rad(16)), i % 2 == 0 and theme.Accent or theme.Accent2, Enum.Material.SmoothPlastic, false)
		end
	elseif theme.Style == "Industrial" then
		for i = 1, 4 do
			part(folders.Environment, "CraneMast" .. i, Vector3.new(3, 42, 3), CFrame.new(o + Vector3.new(-148 + i * 85, 21, -142)), theme.Wall, Enum.Material.Metal, false)
			part(folders.Environment, "CraneArm" .. i, Vector3.new(48, 2, 2), CFrame.new(o + Vector3.new(-128 + i * 85, 42, -142)), theme.Accent, Enum.Material.Metal, false)
			part(folders.Environment, "CraneHook" .. i, Vector3.new(2, 8, 2), CFrame.new(o + Vector3.new(-108 + i * 85, 36, -142)), COMMON.Black, Enum.Material.Metal, false)
		end
	elseif theme.Style == "Rooftop" then
		textPanel(folders.Branding, "SkycourtArrivalSign", Vector3.new(36, 6, 0.6), CFrame.new(o + Vector3.new(-68, 12, 96)), "VOLTRA SKYCOURT", COMMON.Black, theme.Accent, Enum.NormalId.Front)
		for i = 1, 6 do
			local m = model(folders.Props, "DroneProp" .. i)
			part(m, "DroneBody", Vector3.new(3, 0.8, 3), CFrame.new(o + Vector3.new(-70 + i * 24, 18 + (i % 2) * 4, 104)), theme.Wall, Enum.Material.Metal, false)
			neon(m, "DroneGlow", Vector3.new(4.5, 0.15, 0.15), CFrame.new(o + Vector3.new(-70 + i * 24, 18.7 + (i % 2) * 4, 104)), theme.Accent)
		end
	end
end

local function createEnvironment(folders, theme)
	local o = theme.Origin
	part(folders.Arena, "MapBase", Vector3.new(310, 0.4, 230), CFrame.new(o + Vector3.new(0, -0.3, 0)), theme.Ground, Enum.Material.Concrete, true)
	part(folders.Environment, "MainWalkway", Vector3.new(170, 0.25, 42), CFrame.new(o + Vector3.new(0, 0.1, 82)), theme.Ground, Enum.Material.Concrete, true)

	if theme.Style == "Core" then
		for i, b in ipairs({{-112, -78, 28, 22, 18, "GEAR SHOP"}, {-78, -92, 24, 18, 18, "CAFE"}, {108, -82, 34, 30, 22, "VOLTRA HQ"}, {116, 62, 30, 24, 20, "TRAINING"}, {-112, 58, 28, 24, 20, "COMMUNITY"}, {-88, 102, 30, 20, 18, "VTR OFFICE"}, {86, 106, 28, 26, 18, "MATCH HUB"}, {-138, 0, 24, 20, 18, "UTILITY"}}) do
			createBlockBuilding(folders.Buildings, theme, "CoreBuilding" .. i, b[1], b[2], b[3], b[4], b[5], b[6])
		end
		for i, p in ipairs({{-124, -42}, {-118, 28}, {-70, 108}, {78, 94}, {122, 20}, {108, -45}, {-40, 100}, {40, -102}}) do
			createTree(folders.Environment, theme, "CoreTree" .. i, p[1], p[2])
		end
		textPanel(folders.Props, "CoreMonument", Vector3.new(28, 6, 1), CFrame.new(o + Vector3.new(-44, 4, 104)), "VOLTRA CORE", COMMON.Black, theme.Accent, Enum.NormalId.Front)
	elseif theme.Style == "Night" then
		for i, b in ipairs({{-116, -82, 26, 34, 18, "GAME ON"}, {-82, -104, 24, 28, 16, "ENERGY"}, {104, -82, 30, 38, 20, "NIGHT"}, {132, -10, 24, 46, 18, "FUEL"}, {100, 78, 28, 30, 18, "VTR"}, {-126, 62, 28, 32, 18, "STREET"}, {-82, 100, 24, 28, 16, "PLAY HARD"}, {0, -118, 28, 26, 16, "VOLTRA"}}) do
			createBlockBuilding(folders.Buildings, theme, "NightBuilding" .. i, b[1], b[2], b[3], b[4], b[5], b[6])
			neon(folders.Buildings, "NightRoofGlow" .. i, Vector3.new(b[3] - 2, 0.35, 0.35), CFrame.new(o + Vector3.new(b[1], b[4] + 1.5, b[2] - b[5] / 2)), i % 2 == 0 and theme.Accent or theme.Accent2)
		end
		textPanel(folders.Props, "NeonChallengeBoard", Vector3.new(22, 7, 0.6), CFrame.new(o + Vector3.new(-84, 5, 92)), "STREET IS OURS", COMMON.Black, theme.Accent, Enum.NormalId.Front)
		part(folders.Props, "NightVendingMachine", Vector3.new(5, 9, 4), CFrame.new(o + Vector3.new(76, 4.5, 76)), COMMON.Black, Enum.Material.SmoothPlastic, true)
		neon(folders.Props, "VendingGlow", Vector3.new(4, 5, 0.3), CFrame.new(o + Vector3.new(76, 5, 73.8)), theme.Accent2)
	elseif theme.Style == "Beach" then
		part(folders.Environment, "BeachSand", Vector3.new(310, 0.35, 70), CFrame.new(o + Vector3.new(0, 0.05, -130)), Color3.fromRGB(225, 200, 155), Enum.Material.Sand, true)
		part(folders.Environment, "OceanWater", Vector3.new(310, 0.25, 80), CFrame.new(o + Vector3.new(0, -0.05, -185)), Color3.fromRGB(25, 105, 190), Enum.Material.Glass, false, 0.25)
		for i, b in ipairs({{-112, -72, 28, 20, 18, "SURF"}, {-76, -92, 28, 22, 18, "JUICE"}, {98, -84, 34, 26, 22, "HOTEL"}, {124, 48, 28, 20, 18, "VOLTRA"}, {-116, 62, 28, 22, 20, "BEACH CAFE"}, {84, 102, 28, 20, 18, "RENTAL"}}) do
			createBlockBuilding(folders.Buildings, theme, "BeachBuilding" .. i, b[1], b[2], b[3], b[4], b[5], b[6])
		end
		for i, p in ipairs({{-132, -92}, {-94, -124}, {-34, -116}, {62, -122}, {118, -96}, {-112, 92}, {112, 82}}) do
			createPalm(folders.Environment, theme, "Palm" .. i, p[1], p[2])
		end
		for i, x in ipairs({-100, -60, 80, 120}) do
			cyl(folders.Props, "UmbrellaPole" .. i, Vector3.new(0.8, 7, 0.8), CFrame.new(o + Vector3.new(x, 3.5, -96)), COMMON.White, Enum.Material.SmoothPlastic, false)
			part(folders.Props, "UmbrellaTop" .. i, Vector3.new(10, 0.7, 10), CFrame.new(o + Vector3.new(x, 7.3, -96)), i % 2 == 0 and theme.Accent or COMMON.White, Enum.Material.SmoothPlastic, false)
		end
	elseif theme.Style == "Industrial" then
		for i, b in ipairs({{-116, -76, 40, 34, 24, "FACTORY"}, {104, -82, 42, 38, 24, "POWER"}, {122, 40, 34, 28, 22, "07"}, {-110, 72, 34, 28, 20, "YARD"}, {0, -120, 46, 26, 20, "LOADING"}}) do
			createBlockBuilding(folders.Buildings, theme, "IndustrialBuilding" .. i, b[1], b[2], b[3], b[4], b[5], b[6])
		end
		for i, p in ipairs({{-132, 100}, {-104, 116}, {-76, 100}, {86, 106}, {116, 92}, {134, 112}, {-138, -20}, {138, -20}, {-138, -50}, {138, -50}}) do
			createContainer(folders.Props, theme, "Container" .. i, p[1], p[2], i % 2 == 0 and theme.Accent or Color3.fromRGB(75, 75, 75))
		end
		for i = 1, 8 do
			cyl(folders.Props, "Barrel" .. i, Vector3.new(3, 4, 3), CFrame.new(o + Vector3.new(-120 + i * 8, 2, 88)), theme.Accent, Enum.Material.Metal, false)
		end
		createPipe(folders.Environment, theme, "FactoryPipeLong", -20, 23, -106, 90, true)
		createPipe(folders.Environment, theme, "FactoryPipeSide", 118, 18, -20, 80, false)
		textPanel(folders.Branding, "IndustrialMotto", Vector3.new(24, 8, 0.5), CFrame.new(o + Vector3.new(122, 10, -6)) * CFrame.Angles(0, math.rad(-90), 0), "WORK.\nCOMPETE.\nWIN.", COMMON.Black, theme.Accent, Enum.NormalId.Front)
	elseif theme.Style == "Rooftop" then
		part(folders.Environment, "RooftopPlatform", Vector3.new(210, 8, 150), CFrame.new(o + Vector3.new(0, -4, 0)), theme.Wall, Enum.Material.Concrete, true)
		part(folders.Environment, "TowerBelow", Vector3.new(150, 90, 120), CFrame.new(o + Vector3.new(0, -53, 0)), Color3.fromRGB(45, 60, 78), Enum.Material.Concrete, true)
		for i = 1, 8 do
			part(folders.Environment, "TowerWindowBand" .. i, Vector3.new(152, 3, 0.4), CFrame.new(o + Vector3.new(0, -20 - i * 8, -60.3)), theme.Window, Enum.Material.Glass, false, 0.12)
		end
		createBlockBuilding(folders.Buildings, theme, "ElevatorLobby", -92, 78, 24, 16, 18, "ELEVATOR")
		createBlockBuilding(folders.Buildings, theme, "MediaRoom", 92, -78, 26, 14, 18, "MEDIA")
		for i = 1, 28 do
			local x = -220 + (i % 14) * 34
			local z = -210 - math.floor(i / 14) * 46
			local h = 40 + (i * 11 % 90)
			part(folders.Environment, "SkylineTower" .. i, Vector3.new(22, h, 22), CFrame.new(o + Vector3.new(x, -70 + h / 2, z)), Color3.fromRGB(80, 105, 130), Enum.Material.SmoothPlastic, false, 0.05)
			neon(folders.Environment, "SkylineGlow" .. i, Vector3.new(2, h * 0.55, 0.4), CFrame.new(o + Vector3.new(x - 8, -70 + h / 2, z - 11.3)), i % 3 == 0 and theme.Accent2 or theme.Accent)
		end
		for i, p in ipairs({{-82, 52}, {82, 52}, {-82, -52}, {82, -52}}) do
			part(folders.Props, "VentUnit" .. i, Vector3.new(12, 5, 8), CFrame.new(o + Vector3.new(p[1], 2.5, p[2])), theme.Ground, Enum.Material.Metal, true)
			cyl(folders.Props, "VentFan" .. i, Vector3.new(5, 0.4, 5), CFrame.new(o + Vector3.new(p[1], 5.3, p[2])) * CFrame.Angles(0, 0, math.rad(90)), theme.Window, Enum.Material.Metal, false)
		end
	end
end

local function createConfig()
	local config = Instance.new("Folder")
	config.Name = "VoltraFieldsConfig"
	config.Parent = root
	for k, v in pairs(CFG) do
		local n = Instance.new("NumberValue")
		n.Name = k
		n.Value = v
		n.Parent = config
	end
	local active = Instance.new("StringValue")
	active.Name = "ActiveMap"
	active.Value = "CorePark"
	active.Parent = config
	local mode = Instance.new("StringValue")
	mode.Name = "DayOrNightMode"
	mode.Value = "PerMap"
	mode.Parent = config
	local module = Instance.new("ModuleScript")
	module.Name = "VoltraFieldsConfigModule"
	module.Parent = root
	pcall(function()
		module.Source = [[
local Config = {}

Config.Field = {
	PitchLength = 120,
	PitchWidth = 72,
	GoalWidth = 18,
	GoalHeight = 8,
	GoalDepth = 5,
	WallHeight = 4,
	FenceHeight = 9,
	StandRows = 4,
}

Config.ActiveMap = "CorePark"
Config.DayOrNightMode = "PerMap"
Config.MapPositions = {
	CorePark = Vector3.new(0, 0, 0),
	NeonNight = Vector3.new(430, 0, 0),
	BeachsidePark = Vector3.new(860, 0, 0),
	IndustrialYard = Vector3.new(1290, 0, 0),
	RooftopSkycourt = Vector3.new(1720, 70, 0),
}
Config.SignText = {
	"VOLTRA",
	"OWN THE PITCH",
	"PLAY WITH INTENT",
	"CREATE THE MOMENT",
	"CONTROL THE GAME",
}

return Config
]]
	end)
end

local function createMap(name, theme)
	print("Building Voltra field:", name)
	local map = Instance.new("Model")
	map.Name = name
	map.Parent = root
	local folders = {}
	for _, folderName in ipairs({"Arena", "Pitch", "Goals", "Enclosure", "SpectatorStand", "Scoreboard", "Lighting", "Buildings", "Environment", "Props", "Branding", "CameraPoints", "SpawnPoints"}) do
		folders[folderName] = addFolder(map, folderName)
	end
	createPitch(map, folders, theme)
	createGoal(folders, theme, "West", -60, 0)
	createGoal(folders, theme, "East", 60, math.pi)
	createEnclosure(folders, theme)
	createStand(folders, theme)
	createScoreboard(folders, theme)
	createSharedProps(folders, theme)
	createEnvironment(folders, theme)
	createRoadsAndCityFurniture(folders, theme)
	createMapSpecificLandmarks(folders, theme)
	textPanel(folders.Branding, "MapTitleMonument", Vector3.new(34, 7, 1), CFrame.new(theme.Origin + Vector3.new(-72, 5, 105)), theme.Display, COMMON.Black, theme.Accent, Enum.NormalId.Front)
end

local function runStep(stepName, callback)
	print("VoltraFields step:", stepName)
	local ok, err = pcall(callback)
	if not ok then
		warn("VoltraFields failed at " .. stepName .. ": " .. tostring(err))
		error(err)
	end
end

runStep("Config", createConfig)
runStep("CorePark", function() createMap("CorePark", THEMES.CorePark) end)
runStep("NeonNight", function() createMap("NeonNight", THEMES.NeonNight) end)
runStep("BeachsidePark", function() createMap("BeachsidePark", THEMES.BeachsidePark) end)
runStep("IndustrialYard", function() createMap("IndustrialYard", THEMES.IndustrialYard) end)
runStep("RooftopSkycourt", function() createMap("RooftopSkycourt", THEMES.RooftopSkycourt) end)

pcall(function()
	game:GetService("Selection"):Set({root})
end)



pcall(function()
	local camera = Workspace.CurrentCamera
	if camera then
		camera.CameraType = Enum.CameraType.Scriptable
		camera.CFrame = CFrame.new(Vector3.new(860, 360, 620), Vector3.new(860, 0, 0))
	end
end)

print("VoltraFields complete. Created five models in Workspace.VoltraFields: CorePark, NeonNight, BeachsidePark, IndustrialYard, RooftopSkycourt. Child count:", #root:GetChildren())

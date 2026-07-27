-- Paste this entire script into Roblox Studio Command Bar.
-- This creates a visible standalone green stadium directly in Workspace.

local stadium = Instance.new("Model")
stadium.Name = "VOLTRA_GREEN_STADIUM_VISIBLE_TEST"
stadium.Parent = workspace

local green = Color3.fromRGB(60, 255, 115)
local lime = Color3.fromRGB(150, 255, 90)
local dark = Color3.fromRGB(10, 18, 12)
local charcoal = Color3.fromRGB(25, 32, 26)
local turf1 = Color3.fromRGB(35, 125, 58)
local turf2 = Color3.fromRGB(50, 155, 72)
local white = Color3.fromRGB(235, 245, 235)
local concrete = Color3.fromRGB(80, 95, 82)

local function makePart(name, size, pos, color, material, collide)
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.Position = pos
	p.Color = color
	p.Material = material or Enum.Material.SmoothPlastic
	p.Anchored = true
	p.CanCollide = collide == true
	p.CanTouch = false
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = stadium
	return p
end

local function neon(name, size, pos, color)
	return makePart(name, size, pos, color or green, Enum.Material.Neon, false)
end

local function textSign(name, size, pos, text)
	local p = makePart(name, size, pos, dark, Enum.Material.SmoothPlastic, false)
	local gui = Instance.new("SurfaceGui")
	gui.Name = "Gui"
	gui.Face = Enum.NormalId.Front
	gui.LightInfluence = 0
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 40
	gui.Parent = p
	local label = Instance.new("TextLabel")
	label.Name = "Text"
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Text = text
	label.Font = Enum.Font.GothamBlack
	label.TextScaled = true
	label.TextColor3 = green
	label.TextStrokeTransparency = 0.35
	label.Parent = gui
	return p
end

-- Pitch
makePart("PitchBase", Vector3.new(126, 1, 78), Vector3.new(0, 0, 0), turf1, Enum.Material.SmoothPlastic, true)
for i = 1, 12 do
	local x = -55 + (i - 1) * 10
	makePart("TurfStripe" .. i, Vector3.new(10, 0.2, 74), Vector3.new(x, 0.65, 0), i % 2 == 0 and turf2 or turf1, Enum.Material.SmoothPlastic, true)
end

local y = 1.05
makePart("BoundaryNorth", Vector3.new(120, 0.18, 0.55), Vector3.new(0, y, -36), white, Enum.Material.SmoothPlastic, false)
makePart("BoundarySouth", Vector3.new(120, 0.18, 0.55), Vector3.new(0, y, 36), white, Enum.Material.SmoothPlastic, false)
makePart("BoundaryWest", Vector3.new(0.55, 0.18, 72), Vector3.new(-60, y, 0), white, Enum.Material.SmoothPlastic, false)
makePart("BoundaryEast", Vector3.new(0.55, 0.18, 72), Vector3.new(60, y, 0), white, Enum.Material.SmoothPlastic, false)
makePart("HalfwayLine", Vector3.new(0.55, 0.18, 72), Vector3.new(0, y + 0.02, 0), white, Enum.Material.SmoothPlastic, false)
neon("GreenPitchGlowNorth", Vector3.new(124, 0.12, 0.25), Vector3.new(0, y + 0.1, -38), green)
neon("GreenPitchGlowSouth", Vector3.new(124, 0.12, 0.25), Vector3.new(0, y + 0.1, 38), green)
neon("GreenPitchGlowWest", Vector3.new(0.25, 0.12, 76), Vector3.new(-62, y + 0.1, 0), green)
neon("GreenPitchGlowEast", Vector3.new(0.25, 0.12, 76), Vector3.new(62, y + 0.1, 0), green)

for _, side in ipairs({{-60, 1, "West"}, {60, -1, "East"}}) do
	local gx = side[1]
	local dir = side[2]
	local prefix = side[3]
	makePart(prefix .. "GoalBoxBack", Vector3.new(0.5, 0.16, 24), Vector3.new(gx + dir * 7, y + 0.04, 0), white, Enum.Material.SmoothPlastic, false)
	makePart(prefix .. "GoalBoxTop", Vector3.new(7, 0.16, 0.5), Vector3.new(gx + dir * 3.5, y + 0.04, -12), white, Enum.Material.SmoothPlastic, false)
	makePart(prefix .. "GoalBoxBottom", Vector3.new(7, 0.16, 0.5), Vector3.new(gx + dir * 3.5, y + 0.04, 12), white, Enum.Material.SmoothPlastic, false)
	makePart(prefix .. "PenaltyAreaBack", Vector3.new(0.5, 0.16, 44), Vector3.new(gx + dir * 18, y + 0.06, 0), white, Enum.Material.SmoothPlastic, false)
	makePart(prefix .. "PenaltyAreaTop", Vector3.new(18, 0.16, 0.5), Vector3.new(gx + dir * 9, y + 0.06, -22), white, Enum.Material.SmoothPlastic, false)
	makePart(prefix .. "PenaltyAreaBottom", Vector3.new(18, 0.16, 0.5), Vector3.new(gx + dir * 9, y + 0.06, 22), white, Enum.Material.SmoothPlastic, false)
	local spot = makePart(prefix .. "PenaltySpot", Vector3.new(1.2, 0.12, 1.2), Vector3.new(gx + dir * 14, y + 0.12, 0), white, Enum.Material.SmoothPlastic, false)
	spot.Shape = Enum.PartType.Cylinder
	neon(prefix .. "PenaltyGreenEdge", Vector3.new(0.25, 0.12, 42), Vector3.new(gx + dir * 18.7, y + 0.12, 0), green)
end

for i = 1, 44 do
	local a = math.rad((i - 1) * 360 / 44)
	local x = math.cos(a) * 11
	local z = math.sin(a) * 11
	local seg = makePart("CenterCircleSegment" .. i, Vector3.new(1.45, 0.15, 0.42), Vector3.new(x, y + 0.09, z), white, Enum.Material.SmoothPlastic, false)
	seg.CFrame = CFrame.new(x, y + 0.09, z) * CFrame.Angles(0, -a, 0)
end
local centerSpot = makePart("CenterSpot", Vector3.new(1.3, 0.12, 1.3), Vector3.new(0, y + 0.15, 0), white, Enum.Material.SmoothPlastic, false)
centerSpot.Shape = Enum.PartType.Cylinder

-- Four obvious stadium stands
local function stand(name, z, faceSouth)
	makePart(name .. "_Foundation", Vector3.new(140, 2, 26), Vector3.new(0, 1, z), concrete, Enum.Material.Concrete, true)
	for row = 1, 6 do
		makePart(name .. "_Tier" .. row, Vector3.new(132, 1.2, 3.2), Vector3.new(0, 2 + row * 1.3, z + (faceSouth and -row * 3.2 or row * 3.2)), row % 2 == 0 and dark or charcoal, Enum.Material.Concrete, true)
		for i = 1, 26 do
			local seat = makePart(name .. "_GreenSeat" .. row .. "_" .. i, Vector3.new(3.3, 0.8, 2.2), Vector3.new(-62 + i * 4.7, 3 + row * 1.3, z + (faceSouth and -row * 3.2 or row * 3.2)), (i + row) % 3 == 0 and green or lime, Enum.Material.SmoothPlastic, true)
			seat.CFrame = seat.CFrame * CFrame.Angles(0, faceSouth and math.rad(180) or 0, 0)
		end
	end
	makePart(name .. "_Roof", Vector3.new(150, 1.2, 28), Vector3.new(0, 16, z + (faceSouth and -18 or 18)), dark, Enum.Material.Metal, false)
	neon(name .. "_RoofGreenTrim", Vector3.new(150, 0.3, 0.4), Vector3.new(0, 15.25, z + (faceSouth and -4 or 4)), green)
	local sign = textSign(name .. "_Sign", Vector3.new(44, 5, 0.5), Vector3.new(0, 11, z + (faceSouth and -3 or 3)), "VOLTRA GREEN STAND")
	if faceSouth then
		sign.CFrame = sign.CFrame * CFrame.Angles(0, math.rad(180), 0)
	end
end

stand("NorthStand", -72, false)
stand("SouthStand", 72, true)

local function sideStand(name, x, faceEast)
	makePart(name .. "_Foundation", Vector3.new(24, 2, 92), Vector3.new(x, 1, 0), concrete, Enum.Material.Concrete, true)
	for row = 1, 5 do
		makePart(name .. "_Tier" .. row, Vector3.new(3.2, 1.2, 86), Vector3.new(x + (faceEast and row * 3.2 or -row * 3.2), 2 + row * 1.3, 0), row % 2 == 0 and dark or charcoal, Enum.Material.Concrete, true)
		for i = 1, 16 do
			local seat = makePart(name .. "_GreenSeat" .. row .. "_" .. i, Vector3.new(3.3, 0.8, 2.2), Vector3.new(x + (faceEast and row * 3.2 or -row * 3.2), 3 + row * 1.3, -39 + i * 4.7), (i + row) % 3 == 0 and green or lime, Enum.Material.SmoothPlastic, true)
			seat.CFrame = seat.CFrame * CFrame.Angles(0, faceEast and math.rad(-90) or math.rad(90), 0)
		end
	end
	makePart(name .. "_Roof", Vector3.new(28, 1.2, 100), Vector3.new(x + (faceEast and 18 or -18), 15, 0), dark, Enum.Material.Metal, false)
	neon(name .. "_RoofGreenTrim", Vector3.new(0.4, 0.3, 100), Vector3.new(x + (faceEast and 4 or -4), 14.25, 0), green)
	local sign = textSign(name .. "_Sign", Vector3.new(34, 5, 0.5), Vector3.new(x + (faceEast and 3 or -3), 10, 0), "GREEN SIDE")
	sign.CFrame = sign.CFrame * CFrame.Angles(0, faceEast and math.rad(-90) or math.rad(90), 0)
end

sideStand("WestStand", -86, false)
sideStand("EastStand", 86, true)

-- Goals, boards, and floodlights
for _, side in ipairs({{-62, "WestGoal"}, {62, "EastGoal"}}) do
	local gx = side[1]
	makePart(side[2] .. "_FrameTop", Vector3.new(1, 1, 20), Vector3.new(gx, 8, 0), white, Enum.Material.SmoothPlastic, true)
	makePart(side[2] .. "_LeftPost", Vector3.new(1, 8, 1), Vector3.new(gx, 4, -10), white, Enum.Material.SmoothPlastic, true)
	makePart(side[2] .. "_RightPost", Vector3.new(1, 8, 1), Vector3.new(gx, 4, 10), white, Enum.Material.SmoothPlastic, true)
	neon(side[2] .. "_GreenTrim", Vector3.new(0.35, 0.35, 22), Vector3.new(gx, 8.7, 0), green)
end

for i = 1, 14 do
	local x = -64 + i * 8.6
	textSign("NorthAdBoard" .. i, Vector3.new(7.8, 2.7, 0.35), Vector3.new(x, 3.2, -43), i % 2 == 0 and "GREEN PRESS" or "VOLTRA")
	local south = textSign("SouthAdBoard" .. i, Vector3.new(7.8, 2.7, 0.35), Vector3.new(x, 3.2, 43), i % 2 == 0 and "OWN SPACE" or "VTR")
	south.CFrame = south.CFrame * CFrame.Angles(0, math.rad(180), 0)
end

for _, pos in ipairs({{-78, -54}, {78, -54}, {-78, 54}, {78, 54}}) do
	makePart("FloodlightTower", Vector3.new(4, 30, 4), Vector3.new(pos[1], 15, pos[2]), dark, Enum.Material.Metal, true)
	local lamp = neon("GreenFloodlight", Vector3.new(16, 2.5, 4), Vector3.new(pos[1], 31, pos[2]), lime)
	local light = Instance.new("SpotLight")
	light.Name = "FieldLight"
	light.Face = Enum.NormalId.Bottom
	light.Brightness = 1
	light.Range = 80
	light.Angle = 90
	light.Color = white
	light.Parent = lamp
end

print("Created VOLTRA_GREEN_STADIUM_VISIBLE_TEST in Workspace.")

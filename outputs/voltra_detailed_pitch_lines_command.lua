-- Paste this entire script into Roblox Studio Command Bar.
-- It adds a denser, cleaner football pitch-line overlay to the current Voltra pitch.
-- First it creates an obvious marker, so you can confirm the command actually ran.

local runMarker = Instance.new("Part")
runMarker.Name = "PITCH_LINE_COMMAND_RAN_MARKER"
runMarker.Size = Vector3.new(8, 8, 8)
runMarker.Position = Vector3.new(0, 18, 0)
runMarker.Color = Color3.fromRGB(65, 255, 115)
runMarker.Material = Enum.Material.Neon
runMarker.Anchored = true
runMarker.CanCollide = false
runMarker.Parent = workspace

local old = workspace:FindFirstChild("VOLTRA_DETAILED_PITCH_LINES")
if old then
	old:Destroy()
end

local model = Instance.new("Model")
model.Name = "VOLTRA_DETAILED_PITCH_LINES"
model.Parent = workspace

local WHITE = Color3.fromRGB(238, 255, 240)
local GREEN = Color3.fromRGB(65, 255, 115)
local DARK_GREEN = Color3.fromRGB(8, 45, 22)

local Y = 1.42
local LINE_H = 0.14
local LINE_W = 0.44

local function part(name, size, cf, color, material, transparency)
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = material or Enum.Material.SmoothPlastic
	p.Transparency = transparency or 0
	p.Anchored = true
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = model
	return p
end

local function neon(name, size, cf)
	return part(name, size, cf, GREEN, Enum.Material.Neon, 0)
end

local function lineX(name, x, z, length, width, color)
	return part(name, Vector3.new(length, LINE_H, width or LINE_W), CFrame.new(x, Y, z), color or WHITE, Enum.Material.SmoothPlastic, 0)
end

local function lineZ(name, x, z, length, width, color)
	return part(name, Vector3.new(width or LINE_W, LINE_H, length), CFrame.new(x, Y, z), color or WHITE, Enum.Material.SmoothPlastic, 0)
end

local function circle(name, cx, cz, radius, startDeg, endDeg, segments, width, color)
	local startR = math.rad(startDeg or 0)
	local endR = math.rad(endDeg or 360)
	local arc = endR - startR
	local count = segments or 96
	for i = 1, count do
		local t = startR + arc * ((i - 0.5) / count)
		local len = math.abs(arc) * radius / count * 1.03
		local x = cx + math.cos(t) * radius
		local z = cz + math.sin(t) * radius
		part(name .. string.format("_%03d", i), Vector3.new(len, LINE_H, width or LINE_W), CFrame.new(x, Y + 0.03, z) * CFrame.Angles(0, -t, 0), color or WHITE, Enum.Material.SmoothPlastic, 0)
	end
end

local function dot(name, x, z, diameter, color)
	local p = part(name, Vector3.new(diameter, 0.12, diameter), CFrame.new(x, Y + 0.08, z), color or WHITE, Enum.Material.SmoothPlastic, 0)
	p.Shape = Enum.PartType.Cylinder
	return p
end

-- Main outer football pitch lines.
lineX("OuterTouchlineNorth", 0, -36, 120, 0.62)
lineX("OuterTouchlineSouth", 0, 36, 120, 0.62)
lineZ("OuterGoalLineWest", -60, 0, 72, 0.62)
lineZ("OuterGoalLineEast", 60, 0, 72, 0.62)
lineZ("HalfwayLine", 0, 0, 72, 0.52)

-- Subtle green glow just outside the white paint.
neon("GreenGlowNorth", Vector3.new(122, 0.08, 0.18), CFrame.new(0, Y - 0.02, -37.05))
neon("GreenGlowSouth", Vector3.new(122, 0.08, 0.18), CFrame.new(0, Y - 0.02, 37.05))
neon("GreenGlowWest", Vector3.new(0.18, 0.08, 74), CFrame.new(-61.05, Y - 0.02, 0))
neon("GreenGlowEast", Vector3.new(0.18, 0.08, 74), CFrame.new(61.05, Y - 0.02, 0))

-- Center circle is intentionally dense so it reads as a smooth painted ring from above.
circle("CenterCircleSolid", 0, 0, 11, 0, 360, 128, 0.5)
dot("CenterSpot", 0, 0, 1.45)

-- Small green center halo under the white center spot/circle.
circle("CenterCircleGreenHalo", 0, 0, 12.15, 0, 360, 128, 0.18, GREEN)

-- Penalty and goal areas for both ends.
for _, side in ipairs({
	{-60, 1, "West"},
	{60, -1, "East"},
}) do
	local goalLineX = side[1]
	local dir = side[2]
	local prefix = side[3]

	-- Goal mouth and 5v5 keeper box.
	lineZ(prefix .. "GoalMouthLine", goalLineX + dir * 0.8, 0, 22, 0.46)
	lineZ(prefix .. "GoalBoxBack", goalLineX + dir * 7, 0, 24, 0.46)
	lineX(prefix .. "GoalBoxTop", goalLineX + dir * 3.5, -12, 7, 0.46)
	lineX(prefix .. "GoalBoxBottom", goalLineX + dir * 3.5, 12, 7, 0.46)

	-- Larger penalty area.
	lineZ(prefix .. "PenaltyAreaBack", goalLineX + dir * 18, 0, 44, 0.5)
	lineX(prefix .. "PenaltyAreaTop", goalLineX + dir * 9, -22, 18, 0.5)
	lineX(prefix .. "PenaltyAreaBottom", goalLineX + dir * 9, 22, 18, 0.5)
	dot(prefix .. "PenaltySpot", goalLineX + dir * 14, 0, 1.25)

	-- Penalty D, dense and smooth.
	if prefix == "West" then
		circle(prefix .. "PenaltyArcSolid", goalLineX + dir * 14, 0, 8.5, -58, 58, 38, 0.46)
	else
		circle(prefix .. "PenaltyArcSolid", goalLineX + dir * 14, 0, 8.5, 122, 238, 38, 0.46)
	end

	-- Green detail paint inside the boxes.
	lineX(prefix .. "KeeperBoxGreenGuideTop", goalLineX + dir * 4.5, -9.4, 8.5, 0.18, GREEN)
	lineX(prefix .. "KeeperBoxGreenGuideBottom", goalLineX + dir * 4.5, 9.4, 8.5, 0.18, GREEN)
	lineZ(prefix .. "PenaltyGreenSpine", goalLineX + dir * 18.85, 0, 42, 0.16, GREEN)
end

-- Correct corner arcs.
circle("CornerArcNorthWest", -60, -36, 4.2, 0, 90, 18, 0.42)
circle("CornerArcSouthWest", -60, 36, 4.2, -90, 0, 18, 0.42)
circle("CornerArcNorthEast", 60, -36, 4.2, 90, 180, 18, 0.42)
circle("CornerArcSouthEast", 60, 36, 4.2, 180, 270, 18, 0.42)

-- Touchline hash marks, substitution areas, and 5v5 court detail.
for i = 1, 11 do
	local x = -55 + (i - 1) * 11
	lineZ("NorthTouchlineHash" .. i, x, -34.1, 3.2, 0.22, GREEN)
	lineZ("SouthTouchlineHash" .. i, x, 34.1, 3.2, 0.22, GREEN)
end

for i = 1, 7 do
	local x = -24 + (i - 1) * 8
	lineX("NorthSubstitutionDash" .. i, x, -39, 4.2, 0.24, GREEN)
	lineX("SouthSubstitutionDash" .. i, x, 39, 4.2, 0.24, GREEN)
end

-- Faint tactical lane lines: visible enough to add detail, not stronger than the real white markings.
for i = 1, 6 do
	local x = -42 + (i - 1) * 14
	lineZ("FaintVerticalTacticalLane" .. i, x, 0, 68, 0.09, DARK_GREEN).Transparency = 0.18
end

for i = 1, 4 do
	local z = -24 + (i - 1) * 16
	lineX("FaintHorizontalTacticalLane" .. i, 0, z, 116, 0.09, DARK_GREEN).Transparency = 0.18
end

print("Added VOLTRA_DETAILED_PITCH_LINES: dense center circle, accurate boxes, penalty arcs, corner arcs, hashes, and green detail lines.")

pcall(function()
	game:GetService("Selection"):Set({model})
end)

pcall(function()
	local camera = workspace.CurrentCamera
	if camera then
		camera.CameraType = Enum.CameraType.Scriptable
		camera.CFrame = CFrame.new(Vector3.new(0, 120, 105), Vector3.new(0, 0, 0))
	end
end)

print("SELECTED:", model:GetFullName(), "PART_COUNT:", #model:GetChildren())

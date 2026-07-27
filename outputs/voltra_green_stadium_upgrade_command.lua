-- Paste this into Roblox Studio Command Bar after generating the map.
-- It adds a clear green-themed football stadium expansion and detailed pitch overlay.

local Workspace = game:GetService("Workspace")

local district = Workspace:FindFirstChild("VoltraStreetDistrict")
if not district then
	district = Instance.new("Model")
	district.Name = "VoltraStreetDistrict"
	district.Parent = Workspace
end

local function getFolder(parent, name)
	local f = parent:FindFirstChild(name)
	if not f then
		f = Instance.new("Folder")
		f.Name = name
		f.Parent = parent
	end
	return f
end

local arena = getFolder(district, "Arena")
local stadium = arena:FindFirstChild("GreenStadiumExpansion")
if stadium then
	stadium:Destroy()
end
stadium = Instance.new("Folder")
stadium.Name = "GreenStadiumExpansion"
stadium.Parent = arena

local pitchLines = getFolder(arena, "PitchLines")
local overlay = pitchLines:FindFirstChild("DetailedGreenPitchOverlay")
if overlay then
	overlay:Destroy()
end
overlay = Instance.new("Folder")
overlay.Name = "DetailedGreenPitchOverlay"
overlay.Parent = pitchLines

local C = {
	Black = Color3.fromRGB(10, 14, 12),
	Charcoal = Color3.fromRGB(20, 26, 22),
	DarkGreen = Color3.fromRGB(12, 62, 32),
	MidGreen = Color3.fromRGB(34, 130, 58),
	VoltraGreen = Color3.fromRGB(70, 255, 115),
	Lime = Color3.fromRGB(145, 255, 90),
	White = Color3.fromRGB(232, 245, 235),
	Concrete = Color3.fromRGB(80, 94, 84),
	GlassGreen = Color3.fromRGB(25, 95, 50),
}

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

local function neon(parent, name, size, cf, color)
	return part(parent, name, size, cf, color or C.VoltraGreen, Enum.Material.Neon, false)
end

local function model(parent, name)
	local m = Instance.new("Model")
	m.Name = name
	m.Parent = parent
	return m
end

local function textPanel(parent, name, size, cf, text)
	local p = part(parent, name, size, cf, C.Black, Enum.Material.SmoothPlastic, false)
	local gui = Instance.new("SurfaceGui")
	gui.Name = name .. "Gui"
	gui.Face = Enum.NormalId.Front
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
	label.TextColor3 = C.VoltraGreen
	label.TextStrokeColor3 = Color3.new(0, 0, 0)
	label.TextStrokeTransparency = 0.35
	label.Parent = gui
	return p
end

local function cylinder(parent, name, size, cf, color, material, collide)
	local p = part(parent, name, size, cf, color, material, collide)
	p.Shape = Enum.PartType.Cylinder
	return p
end

local function circle(parent, prefix, cx, cz, radius, startDeg, endDeg, count)
	local y = 1.08
	local startR = math.rad(startDeg or 0)
	local endR = math.rad(endDeg or 360)
	local arc = endR - startR
	for i = 1, count do
		local t = startR + arc * ((i - 0.5) / count)
		local len = math.abs(arc) * radius / count * 0.9
		part(parent, prefix .. string.format("%02d", i), Vector3.new(len, 0.13, 0.42), CFrame.new(cx + math.cos(t) * radius, y, cz + math.sin(t) * radius) * CFrame.Angles(0, -t, 0), C.White, Enum.Material.SmoothPlastic, false)
	end
end

local function createSeat(parent, name, cf, color)
	local s = Instance.new("Seat")
	s.Name = name
	s.Size = Vector3.new(3.2, 1, 2.4)
	s.CFrame = cf
	s.Color = color
	s.Material = Enum.Material.SmoothPlastic
	s.Anchored = true
	s.CanCollide = true
	s.CanTouch = false
	s.Parent = parent
	return s
end

local function createStand(name, center, length, rows, side)
	local m = model(stadium, name)
	local horizontal = side == "North" or side == "South"
	local outward = side == "North" and -1 or side == "South" and 1 or side == "West" and -1 or 1
	local rot = horizontal and 0 or math.rad(90)
	local baseSize = horizontal and Vector3.new(length, 1.5, 18) or Vector3.new(18, 1.5, length)
	part(m, "StandFoundation", baseSize, CFrame.new(center.X, 0.75, center.Z), C.Concrete, Enum.Material.Concrete, true)

	for row = 1, rows do
		local rise = 1.1 + row * 1.25
		local setback = row * 3
		local tierSize = horizontal and Vector3.new(length - 4, 1, 3) or Vector3.new(3, 1, length - 4)
		local tierCf
		if horizontal then
			tierCf = CFrame.new(center.X, rise, center.Z + outward * setback)
		else
			tierCf = CFrame.new(center.X + outward * setback, rise, center.Z)
		end
		part(m, "TierStep" .. row, tierSize, tierCf, row % 2 == 0 and C.Charcoal or C.DarkGreen, Enum.Material.Concrete, true)

		local seatCount = math.floor((length - 14) / 4.2)
		for i = 1, seatCount do
			local offset = -length / 2 + 7 + i * 4.2
			if i % 7 ~= 0 then
				local seatCf
				if horizontal then
					seatCf = CFrame.new(center.X + offset, rise + 1.2, center.Z + outward * setback) * CFrame.Angles(0, side == "North" and math.rad(180) or 0, 0)
				else
					seatCf = CFrame.new(center.X + outward * setback, rise + 1.2, center.Z + offset) * CFrame.Angles(0, side == "West" and math.rad(90) or math.rad(-90), 0)
				end
				local color = (i + row) % 3 == 0 and C.VoltraGreen or ((i + row) % 4 == 0 and C.Lime or C.Concrete)
				createSeat(m, "Seat_R" .. row .. "_" .. i, seatCf, color)
			end
		end
	end

	local roofSize = horizontal and Vector3.new(length + 8, 1, 20) or Vector3.new(20, 1, length + 8)
	local roofCf
	if horizontal then
		roofCf = CFrame.new(center.X, 12 + rows * 1.15, center.Z + outward * (rows * 3 + 2))
	else
		roofCf = CFrame.new(center.X + outward * (rows * 3 + 2), 12 + rows * 1.15, center.Z)
	end
	part(m, "GreenStandRoof", roofSize, roofCf, C.Black, Enum.Material.Metal, false)
	if horizontal then
		neon(m, "RoofFrontGreenTrim", Vector3.new(length + 8, 0.25, 0.35), roofCf * CFrame.new(0, -0.65, -outward * 9.8), C.VoltraGreen)
	else
		neon(m, "RoofFrontGreenTrim", Vector3.new(0.35, 0.25, length + 8), roofCf * CFrame.new(-outward * 9.8, -0.65, 0), C.VoltraGreen)
	end

	local signCf
	if horizontal then
		signCf = CFrame.new(center.X, 8 + rows * 1.15, center.Z - outward * 7) * CFrame.Angles(0, side == "South" and math.rad(180) or 0, 0)
	else
		signCf = CFrame.new(center.X - outward * 7, 8 + rows * 1.15, center.Z) * CFrame.Angles(0, side == "East" and math.rad(-90) or math.rad(90), 0)
	end
	textPanel(m, "GreenStandSign", horizontal and Vector3.new(34, 4, 0.4) or Vector3.new(30, 4, 0.4), signCf, name:gsub("Green", "GREEN "))
end

createStand("NorthGreenStand", Vector3.new(0, 0, -66), 120, 5, "North")
createStand("SouthGreenStand", Vector3.new(0, 0, 66), 120, 5, "South")
createStand("WestGreenStand", Vector3.new(-84, 0, 0), 78, 4, "West")
createStand("EastGreenStand", Vector3.new(84, 0, 0), 78, 4, "East")

for _, p in ipairs({
	{-72, -52}, {72, -52}, {-72, 52}, {72, 52}
}) do
	local m = model(stadium, "GreenCornerTower")
	part(m, "TowerBase", Vector3.new(8, 3, 8), CFrame.new(p[1], 1.5, p[2]), C.Charcoal, Enum.Material.Metal, true)
	part(m, "TowerColumn", Vector3.new(4, 28, 4), CFrame.new(p[1], 16, p[2]), C.Black, Enum.Material.Metal, true)
	neon(m, "VerticalGreenBlade", Vector3.new(0.35, 24, 0.35), CFrame.new(p[1], 16, p[2] - 2.2), C.VoltraGreen)
	local lamp = neon(m, "GreenFloodlightPanel", Vector3.new(14, 2, 4), CFrame.new(p[1], 31, p[2]), C.Lime)
	local light = Instance.new("SpotLight")
	light.Name = "GreenFieldSpot"
	light.Face = Enum.NormalId.Bottom
	light.Brightness = 1.2
	light.Range = 70
	light.Angle = 80
	light.Color = C.White
	light.Parent = lamp
end

for i = 1, 14 do
	local x = -63 + i * 8.4
	textPanel(stadium, "NorthGreenAdBoard" .. i, Vector3.new(7.6, 2.6, 0.3), CFrame.new(x, 3.2, -45.7), i % 2 == 0 and "GREEN PRESS" or "VOLTRA")
	textPanel(stadium, "SouthGreenAdBoard" .. i, Vector3.new(7.6, 2.6, 0.3), CFrame.new(x, 3.2, 45.7) * CFrame.Angles(0, math.rad(180), 0), i % 2 == 0 and "OWN SPACE" or "VTR")
end

for i = 1, 9 do
	local z = -36 + i * 8
	textPanel(stadium, "WestGreenAdBoard" .. i, Vector3.new(7, 2.6, 0.3), CFrame.new(-69.5, 3.2, z) * CFrame.Angles(0, math.rad(90), 0), "ATTACK")
	textPanel(stadium, "EastGreenAdBoard" .. i, Vector3.new(7, 2.6, 0.3), CFrame.new(69.5, 3.2, z) * CFrame.Angles(0, math.rad(-90), 0), "PRESS")
end

local y = 1.05
part(overlay, "CorrectBoundaryNorth", Vector3.new(120, 0.16, 0.55), CFrame.new(0, y, -36), C.White, Enum.Material.SmoothPlastic, false)
part(overlay, "CorrectBoundarySouth", Vector3.new(120, 0.16, 0.55), CFrame.new(0, y, 36), C.White, Enum.Material.SmoothPlastic, false)
part(overlay, "CorrectBoundaryWest", Vector3.new(0.55, 0.16, 72), CFrame.new(-60, y, 0), C.White, Enum.Material.SmoothPlastic, false)
part(overlay, "CorrectBoundaryEast", Vector3.new(0.55, 0.16, 72), CFrame.new(60, y, 0), C.White, Enum.Material.SmoothPlastic, false)
part(overlay, "HalfwayLine", Vector3.new(0.55, 0.16, 72), CFrame.new(0, y + 0.01, 0), C.White, Enum.Material.SmoothPlastic, false)
circle(overlay, "CenterCircle", 0, 0, 11, 0, 360, 44)
cylinder(overlay, "CenterSpot", Vector3.new(1.2, 0.12, 1.2), CFrame.new(0, y + 0.1, 0), C.White, Enum.Material.SmoothPlastic, false)

for _, side in ipairs({{-60, 1, "West"}, {60, -1, "East"}}) do
	local goalX, dir, prefix = side[1], side[2], side[3]
	part(overlay, prefix .. "GoalBoxBack", Vector3.new(0.5, 0.14, 24), CFrame.new(goalX + dir * 7, y + 0.02, 0), C.White, Enum.Material.SmoothPlastic, false)
	part(overlay, prefix .. "GoalBoxTop", Vector3.new(7, 0.14, 0.5), CFrame.new(goalX + dir * 3.5, y + 0.02, -12), C.White, Enum.Material.SmoothPlastic, false)
	part(overlay, prefix .. "GoalBoxBottom", Vector3.new(7, 0.14, 0.5), CFrame.new(goalX + dir * 3.5, y + 0.02, 12), C.White, Enum.Material.SmoothPlastic, false)
	part(overlay, prefix .. "PenaltyAreaBack", Vector3.new(0.5, 0.14, 44), CFrame.new(goalX + dir * 18, y + 0.03, 0), C.White, Enum.Material.SmoothPlastic, false)
	part(overlay, prefix .. "PenaltyAreaTop", Vector3.new(18, 0.14, 0.5), CFrame.new(goalX + dir * 9, y + 0.03, -22), C.White, Enum.Material.SmoothPlastic, false)
	part(overlay, prefix .. "PenaltyAreaBottom", Vector3.new(18, 0.14, 0.5), CFrame.new(goalX + dir * 9, y + 0.03, 22), C.White, Enum.Material.SmoothPlastic, false)
	cylinder(overlay, prefix .. "PenaltySpot", Vector3.new(1.1, 0.1, 1.1), CFrame.new(goalX + dir * 14, y + 0.1, 0), C.White, Enum.Material.SmoothPlastic, false)
	circle(overlay, prefix .. "PenaltyArc", goalX + dir * 14, 0, 8.5, prefix == "West" and -58 or 122, prefix == "West" and 58 or 238, 18)
	neon(overlay, prefix .. "GreenPenaltyGlow", Vector3.new(0.22, 0.08, 42), CFrame.new(goalX + dir * 18.7, y + 0.08, 0), C.VoltraGreen)
end

circle(overlay, "CornerArcNW", -60, -36, 4, 0, 90, 8)
circle(overlay, "CornerArcSW", -60, 36, 4, -90, 0, 8)
circle(overlay, "CornerArcNE", 60, -36, 4, 90, 180, 8)
circle(overlay, "CornerArcSE", 60, 36, 4, 180, 270, 8)

neon(overlay, "OuterGreenGlowNorth", Vector3.new(122, 0.1, 0.25), CFrame.new(0, y + 0.12, -37.2), C.VoltraGreen)
neon(overlay, "OuterGreenGlowSouth", Vector3.new(122, 0.1, 0.25), CFrame.new(0, y + 0.12, 37.2), C.VoltraGreen)
neon(overlay, "OuterGreenGlowWest", Vector3.new(0.25, 0.1, 74), CFrame.new(-61.2, y + 0.12, 0), C.VoltraGreen)
neon(overlay, "OuterGreenGlowEast", Vector3.new(0.25, 0.1, 74), CFrame.new(61.2, y + 0.12, 0), C.VoltraGreen)

for i = 1, 9 do
	local x = -45 + (i - 1) * 11.25
	neon(overlay, "TouchlineTickNorth" .. i, Vector3.new(0.35, 0.08, 3), CFrame.new(x, y + 0.15, -34.2), C.VoltraGreen)
	neon(overlay, "TouchlineTickSouth" .. i, Vector3.new(0.35, 0.08, 3), CFrame.new(x, y + 0.15, 34.2), C.VoltraGreen)
end

print("Voltra green stadium upgrade complete: added full stands, green stadium theme, ad boards, lights, and corrected pitch markings.")

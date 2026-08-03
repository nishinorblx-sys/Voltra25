-- Paste this whole script into Roblox Studio Command Bar after running voltra_city_complete_command.lua.
-- It expands Workspace.VoltraCity with missing interiors, dense props, extra buildings, signs, roads, parks, and validation markers.

local Workspace = game:GetService("Workspace")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local City = Workspace:FindFirstChild("VoltraCity")
if not City then
	City = Instance.new("Model")
	City.Name = "VoltraCity"
	City.Parent = Workspace
end

local Assets = ReplicatedStorage:FindFirstChild("VoltraCityAssets")
if not Assets then
	Assets = Instance.new("Folder")
	Assets.Name = "VoltraCityAssets"
	Assets.Parent = ReplicatedStorage
end

local old = City:FindFirstChild("CompletionPass")
if old then old:Destroy() end

local Completion = Instance.new("Folder")
Completion.Name = "CompletionPass"
Completion.Parent = City

local C = {
	Black = Color3.fromRGB(8, 12, 16),
	Charcoal = Color3.fromRGB(24, 29, 35),
	Navy = Color3.fromRGB(13, 28, 45),
	Blue = Color3.fromRGB(20, 110, 185),
	Cyan = Color3.fromRGB(0, 205, 255),
	Green = Color3.fromRGB(80, 255, 130),
	White = Color3.fromRGB(230, 240, 245),
	Grey = Color3.fromRGB(95, 105, 115),
	Concrete = Color3.fromRGB(88, 96, 104),
	Road = Color3.fromRGB(35, 40, 48),
	Glass = Color3.fromRGB(22, 90, 132),
	Leaf1 = Color3.fromRGB(42, 135, 55),
	Leaf2 = Color3.fromRGB(78, 170, 62),
	Soil = Color3.fromRGB(48, 38, 30),
	Orange = Color3.fromRGB(225, 105, 35),
}

local counts = {parts=0, models=0, guis=0, lights=0, buildings=0, props=0, interiors=0, warnings={}}

local function ensureFolder(parent, name)
	local f = parent:FindFirstChild(name)
	if not f then
		f = Instance.new("Folder")
		f.Name = name
		f.Parent = parent
	end
	return f
end

local function getPath(path)
	local current = City
	for _, name in ipairs(path) do
		current = ensureFolder(current, name)
	end
	return current
end

local F = {
	Commercial = getPath({"CommercialDistrict","ShopInteriors"}),
	CommercialProps = getPath({"CommercialDistrict","CommercialProps"}),
	Training = getPath({"TrainingDistrict","TrainingProps"}),
	Freestyle = getPath({"FreestyleDistrict","FreestyleProps"}),
	ResidentialInteriors = getPath({"ResidentialDistrict","ApartmentInteriors"}),
	ResidentialProps = getPath({"ResidentialDistrict","ResidentialProps"}),
	Transit = getPath({"TransitDistrict","TransitProps"}),
	Competitive = getPath({"CompetitiveDistrict","TrophyHall"}),
	Media = getPath({"CompetitiveDistrict","BroadcastStudio"}),
	Rooftop = getPath({"RooftopDistrict","RooftopProps"}),
	Parks = getPath({"CommunityParks","ParkProps"}),
	Trees = getPath({"CommunityParks","Trees"}),
	Roads = getPath({"Roads","RoadMarkings"}),
	RoadSigns = getPath({"Roads","RoadSigns"}),
	Sidewalks = getPath({"Sidewalks"}),
	Parking = getPath({"Parking","ParkingProps"}),
	Vehicles = getPath({"Vehicles"}),
	StreetFurniture = getPath({"StreetFurniture"}),
	Landscaping = getPath({"Landscaping"}),
	DigitalScreens = getPath({"DigitalScreens"}),
	Branding = getPath({"Branding","WallGraphics"}),
	DirectionSigns = getPath({"Branding","DirectionSigns"}),
	Utilities = getPath({"Utilities"}),
	ServiceAreas = getPath({"ServiceAreas"}),
	Lighting = getPath({"CityLighting","DecorativeLights"}),
	SpawnPoints = getPath({"SpawnPoints"}),
	CameraPoints = getPath({"CameraPoints"}),
	Locker = getPath({"CorePark","LockerBuilding"}),
}

local function decor(p, collide)
	p.Anchored = true
	p.CanCollide = collide == true
	p.CanTouch = false
	p.CanQuery = collide == true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
end

local function part(parent, name, size, cf, color, material, collide, transparency, className)
	local p = Instance.new(className or "Part")
	p.Name = name
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = material or Enum.Material.SmoothPlastic
	p.Transparency = transparency or 0
	decor(p, collide)
	p.Parent = parent
	counts.parts += 1
	return p
end

local function wedge(parent, name, size, cf, color, material, collide)
	return part(parent, name, size, cf, color, material, collide, 0, "WedgePart")
end

local function cyl(parent, name, size, cf, color, material, collide)
	local p = part(parent, name, size, cf, color, material, collide)
	p.Shape = Enum.PartType.Cylinder
	return p
end

local function neon(parent, name, size, cf, color)
	return part(parent, name, size, cf, color or C.Cyan, Enum.Material.Neon, false)
end

local function model(parent, name)
	local m = Instance.new("Model")
	m.Name = name
	m.Parent = parent
	counts.models += 1
	return m
end

local function textPanel(parent, name, size, cf, text, fg, bg)
	local p = part(parent, name, size, cf, bg or C.Black, Enum.Material.SmoothPlastic, false)
	local gui = Instance.new("SurfaceGui")
	gui.Name = name .. "Gui"
	gui.Face = Enum.NormalId.Front
	gui.LightInfluence = 0
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 42
	gui.Parent = p
	counts.guis += 1
	local label = Instance.new("TextLabel")
	label.Name = name .. "Text"
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Text = text
	label.Font = Enum.Font.GothamBlack
	label.TextScaled = true
	label.TextColor3 = fg or C.Cyan
	label.TextStrokeColor3 = Color3.new(0,0,0)
	label.TextStrokeTransparency = 0.35
	label.Parent = gui
	return p
end

local function digitalScreen(parent, name, size, cf, title, rows)
	local m = model(parent, name)
	local p = part(m, "ScreenBody", size, cf, C.Black, Enum.Material.SmoothPlastic, false)
	local gui = Instance.new("SurfaceGui")
	gui.Name = "ScreenGui"
	gui.Face = Enum.NormalId.Front
	gui.LightInfluence = 0
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 46
	gui.Parent = p
	counts.guis += 1
	local titleLabel = Instance.new("TextLabel")
	titleLabel.Name = "Title"
	titleLabel.Size = UDim2.fromScale(1, 0.26)
	titleLabel.BackgroundTransparency = 1
	titleLabel.Text = title
	titleLabel.Font = Enum.Font.GothamBlack
	titleLabel.TextScaled = true
	titleLabel.TextColor3 = C.Cyan
	titleLabel.Parent = gui
	for i, row in ipairs(rows or {}) do
		local l = Instance.new("TextLabel")
		l.Name = "Row" .. string.format("%02d", i)
		l.Position = UDim2.fromScale(0.06, 0.28 + (i - 1) * 0.16)
		l.Size = UDim2.fromScale(0.88, 0.14)
		l.BackgroundTransparency = 1
		l.Text = row
		l.Font = Enum.Font.GothamBold
		l.TextScaled = true
		l.TextXAlignment = Enum.TextXAlignment.Left
		l.TextColor3 = i % 2 == 0 and C.Green or C.White
		l.Parent = gui
	end
	neon(m, "ScreenCyanTop", Vector3.new(size.X, 0.2, 0.25), cf * CFrame.new(0, size.Y/2 + 0.08, 0), C.Cyan)
	return m
end

local function bench(parent, name, x, y, z, rot)
	local m = model(parent, name)
	local cf = CFrame.new(x,y,z) * CFrame.Angles(0, rot or 0, 0)
	part(m, "SeatSlab", Vector3.new(10,0.7,2), cf * CFrame.new(0,2,0), C.Grey, Enum.Material.SmoothPlastic, true)
	part(m, "BackSlab", Vector3.new(10,2,0.6), cf * CFrame.new(0,3,1.1), C.Navy, Enum.Material.SmoothPlastic, true)
	part(m, "LeftLeg", Vector3.new(0.7,2,0.7), cf * CFrame.new(-3.8,1,0), C.Black, Enum.Material.Metal, true)
	part(m, "RightLeg", Vector3.new(0.7,2,0.7), cf * CFrame.new(3.8,1,0), C.Black, Enum.Material.Metal, true)
	counts.props += 1
end

local function tableSet(parent, name, x, z)
	local m = model(parent, name)
	cyl(m, "TablePedestal", Vector3.new(1.2, 3, 1.2), CFrame.new(x,1.5,z), C.Black, Enum.Material.Metal, true)
	part(m, "TableTop", Vector3.new(6,0.5,6), CFrame.new(x,3.2,z), C.Grey, Enum.Material.SmoothPlastic, true)
	for i=1,4 do
		local a = math.rad(i*90)
		part(m, "Chair" .. i, Vector3.new(2,2,2), CFrame.new(x + math.cos(a)*5,1,z + math.sin(a)*5), C.Navy, Enum.Material.SmoothPlastic, true)
	end
	counts.props += 1
end

local function planter(parent, name, x, z, sx, sz, y)
	y = y or 0
	local m = model(parent, name)
	part(m, "PlanterBox", Vector3.new(sx,2,sz), CFrame.new(x,y+1,z), C.Concrete, Enum.Material.Concrete, true)
	part(m, "Soil", Vector3.new(sx-1,0.25,sz-1), CFrame.new(x,y+2.15,z), C.Soil, Enum.Material.Ground, false)
	for i=1,math.max(2, math.floor(sx/4)) do
		part(m, "PlantCluster" .. i, Vector3.new(2.3,1.8,2.3), CFrame.new(x - sx/2 + i*(sx/(math.floor(sx/4)+1)), y+3, z), i%2==0 and C.Leaf1 or C.Leaf2, Enum.Material.SmoothPlastic, false)
	end
	neon(m, "PlanterCyanLight", Vector3.new(sx-1,0.15,0.25), CFrame.new(x,y+2.35,z+sz/2-0.35), C.Cyan)
end

local function tree(parent, name, x, z, scale)
	local s = scale or 1
	local m = model(parent, name)
	part(m, "Trunk", Vector3.new(2*s,8*s,2*s), CFrame.new(x,4*s,z), Color3.fromRGB(92,62,36), Enum.Material.Wood, true)
	for i, off in ipairs({Vector3.new(0,9,0),Vector3.new(-2,11,1),Vector3.new(2,11,-1),Vector3.new(0,13,0)}) do
		part(m, "LeafCluster" .. i, Vector3.new((7-i*0.4)*s,4*s,(7-i*0.4)*s), CFrame.new(Vector3.new(x,0,z)+off*s) * CFrame.Angles(0, math.rad(i*17), 0), i%2==0 and C.Leaf2 or C.Leaf1, Enum.Material.SmoothPlastic, false)
	end
	counts.props += 1
end

local function addInteriorRoom(parent, name, x, z, sx, sz, label)
	local m = model(parent, name)
	counts.interiors += 1
	part(m, "Floor", Vector3.new(sx,0.35,sz), CFrame.new(x,0.65,z), Color3.fromRGB(70,78,86), Enum.Material.SmoothPlastic, true)
	part(m, "BackWall", Vector3.new(sx,10,0.5), CFrame.new(x,5.5,z+sz/2), C.Charcoal, Enum.Material.SmoothPlastic, true)
	part(m, "LeftWall", Vector3.new(0.5,10,sz), CFrame.new(x-sx/2,5.5,z), C.Charcoal, Enum.Material.SmoothPlastic, true)
	part(m, "RightWall", Vector3.new(0.5,10,sz), CFrame.new(x+sx/2,5.5,z), C.Charcoal, Enum.Material.SmoothPlastic, true)
	part(m, "CeilingLight", Vector3.new(sx-4,0.25,1.2), CFrame.new(x,10.7,z), C.White, Enum.Material.Neon, false)
	textPanel(m, "RoomLabel", Vector3.new(math.min(sx-4,18),3,0.35), CFrame.new(x,8,z+sz/2+0.35), label, C.Cyan, C.Black)
	return m
end

local function createShopInteriors()
	local shop = addInteriorRoom(F.Commercial, "VoltraShopFullInterior", -300, 60, 38, 22, "VOLTRA SHOP")
	part(shop, "CheckoutCounter", Vector3.new(12,3,3), CFrame.new(-288,2,62), C.Navy, Enum.Material.SmoothPlastic, true)
	for i=1,8 do
		part(shop, "ProductDisplayPedestal" .. i, Vector3.new(3,2,3), CFrame.new(-316+i*4,1.4,52), C.Grey, Enum.Material.SmoothPlastic, true)
		cyl(shop, "DisplayFootball" .. i, Vector3.new(2,2,2), CFrame.new(-316+i*4,3.4,52), i%2==0 and C.Cyan or C.White, Enum.Material.SmoothPlastic, false)
	end
	for i=1,5 do part(shop, "BootShelf" .. i, Vector3.new(1,8,4), CFrame.new(-281,4,50+i*4), C.Navy, Enum.Material.SmoothPlastic, true) end
	digitalScreen(shop, "PackDisplayWall", Vector3.new(16,7,0.4), CFrame.new(-300,6,71.3) * CFrame.Angles(0, math.rad(180), 0), "VTR PACKS", {"BOOTS","KITS","ACCESSORIES","LIMITED"})

	local cafe = addInteriorRoom(F.Commercial, "PulseCafeInterior", -300, 112, 30, 20, "PULSE CAFE")
	part(cafe, "CafeCounter", Vector3.new(14,3,3), CFrame.new(-290,2,116), C.Charcoal, Enum.Material.SmoothPlastic, true)
	for i=1,4 do tableSet(cafe, "CafeTableSet" .. i, -314+i*6, 106) end

	local gear = addInteriorRoom(F.Commercial, "VoltraGearInterior", -246, 60, 30, 20, "VOLTRA GEAR")
	for i=1,5 do part(gear, "GearRack" .. i, Vector3.new(1,7,5), CFrame.new(-258+i*5,3.5,54), C.Grey, Enum.Material.SmoothPlastic, true) end
end

local function createBuildingInteriors()
	local locker = addInteriorRoom(F.Locker, "AccessibleLockerInteriorCompletion", 92, -18, 36, 20, "LOCKER INTERIOR")
	for i=1,14 do part(locker, "LockerUnit" .. i, Vector3.new(2,7,1.2), CFrame.new(75+i*2.4,3.8,-27), i%2==0 and C.Navy or C.Grey, Enum.Material.SmoothPlastic, true) end
	bench(locker, "HomeChangingBench", 86, 0, -17, 0)
	bench(locker, "AwayChangingBench", 102, 0, -17, 0)
	part(locker, "MedicalBed", Vector3.new(8,1,3), CFrame.new(108,2,-24), C.White, Enum.Material.SmoothPlastic, true)
	part(locker, "TacticsBoard", Vector3.new(10,6,0.5), CFrame.new(78,5,-8), C.Black, Enum.Material.SmoothPlastic, false)

	local train = addInteriorRoom(F.Training, "TrainingZoneInteriorCompletion", -255, -170, 48, 28, "TRAINING ZONE")
	for i=1,6 do part(train, "GymMachine" .. i, Vector3.new(4,5,4), CFrame.new(-278+i*7,2.5,-176), C.Grey, Enum.Material.Metal, true) end
	digitalScreen(train, "TacticalClassroomScreen", Vector3.new(18,7,0.4), CFrame.new(-255,6,-155), "TACTICS", {"PRESS","SCAN","TURN","PLAY"})

	local station = addInteriorRoom(F.Transit, "VoltraStationInteriorCompletion", -350, 250, 52, 26, "VOLTRA STATION")
	for i=1,4 do part(station, "TicketMachine" .. i, Vector3.new(4,6,2), CFrame.new(-370+i*8,3,240), C.Navy, Enum.Material.SmoothPlastic, true) end
	digitalScreen(station, "StationRouteInteriorBoard", Vector3.new(20,8,0.5), CFrame.new(-350,7,263), "NEXT SHUTTLE", {"CORE PARK 02","RANKED HALL 05","WATERFRONT 08"})

	local ranked = addInteriorRoom(F.Competitive, "RankedHallInteriorCompletion", 295, 230, 58, 32, "RANKED HALL")
	for i=1,8 do
		part(ranked, "QueueStation" .. i, Vector3.new(4,3,4), CFrame.new(265+i*7,1.5,220), C.Navy, Enum.Material.SmoothPlastic, true)
		cyl(ranked, "Trophy" .. i, Vector3.new(2,3,2), CFrame.new(265+i*7,4,240), C.Green, Enum.Material.Metal, false)
	end
	digitalScreen(ranked, "SeasonStandingsBoard", Vector3.new(24,10,0.5), CFrame.new(295,8,246), "SEASON", {"DYNASTY","TOP PLAYERS","DIVISION I","QUEUE OPEN"})

	local media = addInteriorRoom(F.Media, "MediaCenterInteriorCompletion", 380, 225, 44, 26, "MEDIA CENTER")
	part(media, "InterviewDesk", Vector3.new(16,3,4), CFrame.new(380,2,218), C.Navy, Enum.Material.SmoothPlastic, true)
	part(media, "CameraRig", Vector3.new(3,5,4), CFrame.new(362,3,222), C.Black, Enum.Material.Metal, false)
	digitalScreen(media, "BroadcastControlWall", Vector3.new(20,8,0.5), CFrame.new(380,7,238), "BROADCAST", {"CAM 01","REPLAY","LIVE","ANALYSIS"})

	local apt = addInteriorRoom(F.ResidentialInteriors, "ShowApartmentUnitCompletion", 322, -220, 34, 24, "APARTMENT")
	part(apt, "LivingRoomSofa", Vector3.new(10,2,4), CFrame.new(312,1.6,-224), C.Navy, Enum.Material.SmoothPlastic, true)
	part(apt, "KitchenCounter", Vector3.new(12,3,2), CFrame.new(330,2,-212), C.Grey, Enum.Material.SmoothPlastic, true)
	part(apt, "BedroomBed", Vector3.new(9,1,6), CFrame.new(330,1.4,-230), C.White, Enum.Material.SmoothPlastic, true)

	local lounge = addInteriorRoom(F.Rooftop, "RooftopLoungeInteriorCompletion", -20, -245, 52, 26, "ROOFTOP LOUNGE")
	part(lounge, "BarCounter", Vector3.new(18,3,4), CFrame.new(-8,2,-240), C.Charcoal, Enum.Material.SmoothPlastic, true)
	for i=1,5 do tableSet(lounge, "LoungeTableSet" .. i, -42+i*9, -252) end
end

local function createExtraStreetDetail()
	for i=1,60 do
		local x = -430 + (i%15)*60
		local z = -330 + math.floor(i/15)*210
		bench(F.StreetFurniture, "ExtraCityBench" .. string.format("%02d", i), x, 0, z, i%2==0 and math.rad(90) or 0)
		part(F.StreetFurniture, "RecyclingBin" .. i, Vector3.new(2,3,2), CFrame.new(x+8,1.5,z+4), C.Green, Enum.Material.Metal, false)
		part(F.StreetFurniture, "WasteBin" .. i, Vector3.new(2,3,2), CFrame.new(x+11,1.5,z+4), C.Charcoal, Enum.Material.Metal, false)
		cyl(F.StreetFurniture, "ParkingMeter" .. i, Vector3.new(0.7,4,0.7), CFrame.new(x-8,2,z+6), C.Grey, Enum.Material.Metal, false)
		if i % 3 == 0 then
			digitalScreen(F.StreetFurniture, "InfoKiosk" .. i, Vector3.new(7,7,0.5), CFrame.new(x+16,4,z), "INFO", {"ARENA","SHOP","TRAIN","STATION"})
		end
	end
	for i=1,30 do
		local x = -410 + (i%10)*90
		local z = -295 + math.floor(i/10)*270
		planter(F.Landscaping, "LargeStreetPlanter" .. i, x, z, 14, 7)
		tree(F.Trees, "CompletionTree" .. i, x+18, z+8, 0.8 + (i%4)*0.1)
	end
	for i=1,24 do
		local x = -420 + (i%12)*75
		part(F.Roads, "TurnArrow" .. i, Vector3.new(8,0.08,2), CFrame.new(x,0.38,142 + (i%2)*-284), C.White, Enum.Material.SmoothPlastic, false)
		wedge(F.Roads, "TurnArrowHead" .. i, Vector3.new(5,0.08,5), CFrame.new(x+6,0.39,142 + (i%2)*-284), C.White, Enum.Material.SmoothPlastic, false)
	end
end

local function createMoreBuildingsAndServiceAreas()
	for i=1,18 do
		local x = -420 + (i%6)*72
		local z = -345 + math.floor(i/6)*95
		local m = model(F.CommercialProps, "SecondaryShopfront" .. string.format("%02d", i))
		counts.buildings += 1
		local sx = 30 + (i%3)*8
		local sy = 14 + (i%4)*4
		part(m, "BuildingShell", Vector3.new(sx,sy,24), CFrame.new(x,sy/2,z), C.Charcoal, Enum.Material.Concrete, true)
		part(m, "WindowBand", Vector3.new(sx-5,4,0.4), CFrame.new(x,6,z-12.3), C.Glass, Enum.Material.Glass, false, 0.15)
		textPanel(m, "ShopSign", Vector3.new(sx-6,3,0.4), CFrame.new(x,sy-3,z-12.7), i%2==0 and "VTR SUPPLY" or "CORE MARKET", C.Cyan, C.Black)
		part(m, "RoofUnit", Vector3.new(10,4,8), CFrame.new(x+sx/4,sy+2.5,z+4), C.Grey, Enum.Material.Metal, false)
		neon(m, "RoofTrim", Vector3.new(sx-4,0.25,0.3), CFrame.new(x,sy+0.7,z-12.6), C.Cyan)
	end
	for i=1,28 do
		local x = -430 + (i%8)*115
		local z = -65 + math.floor(i/8)*95
		part(F.ServiceAreas, "LoadingBayDoor" .. i, Vector3.new(8,9,0.5), CFrame.new(x,4.5,z), C.Black, Enum.Material.Metal, false)
		part(F.ServiceAreas, "DeliveryCrate" .. i, Vector3.new(5,4,5), CFrame.new(x+9,2,z+6), C.Concrete, Enum.Material.SmoothPlastic, true)
		part(F.Utilities, "UtilityCabinet" .. i, Vector3.new(4,6,3), CFrame.new(x-8,3,z+6), C.Grey, Enum.Material.Metal, false)
		cyl(F.Utilities, "VentPipe" .. i, Vector3.new(1.2,7,1.2), CFrame.new(x+14,3.5,z-4), C.Grey, Enum.Material.Metal, false)
	end
end

local function createExtraScreensAndBranding()
	local screens = {
		{"MainPlazaEventScreen", -80, 9, 205, "EVENTS", {"CORE PARK LIVE","TRYOUTS TODAY","SHOP SALE","CITY PLAYS"}},
		{"CommercialAdScreen", -210, 10, 134, "VOLTRA", {"OWN THE COURT","FIRST TOUCH","GEAR DROP"}},
		{"TrainingResultScreen", -230, 9, -118, "TRAINING", {"TARGETS READY","SPRINT LANE","COACHING"}},
		{"FreestyleComboScreen", 235, 9, -54, "COMBO", {"TRICK ZONE","JUGGLE ZONE","SCORE 000"}},
		{"ParkingAvailabilityScreen", 300, 7, 286, "PARKING", {"A 12 OPEN","B 08 OPEN","GARAGE OK"}},
		{"WaterfrontScreen", 0, 8, -408, "WATERFRONT", {"PROMENADE","BRIDGE","VIEW DECK"}},
	}
	for _, s in ipairs(screens) do
		digitalScreen(F.DigitalScreens, s[1], Vector3.new(24,9,0.6), CFrame.new(s[2],s[3],s[4]), s[5], {s[6][1],s[6][2],s[6][3]})
	end
	local phrases = {"OWN THE COURT","PLAY WITH INTENT","CREATE THE MOMENT","CONTROL THE GAME","MOVE BEFORE THE PASS","BREAK THE LINE","FIRST TOUCH","WIN THE NEXT ACTION","PRESS TOGETHER","BUILD. BREAK. SCORE.","THE CITY PLAYS","NO FREE SPACE"}
	for i, phrase in ipairs(phrases) do
		textPanel(F.Branding, "WallGraphicPhrase" .. i, Vector3.new(24,5,0.4), CFrame.new(-430 + (i%6)*160, 6, -360 + math.floor(i/6)*720), phrase, i%2==0 and C.Green or C.Cyan, C.Black)
	end
	for i, sign in ipairs({"ARENA","LOCKERS","TRAINING","FREESTYLE","VOLTRA SHOP","RANKED","MEDIA CENTER","VOLTRA STATION","PARKING","APARTMENTS","ROOFTOP LOUNGE","WATERFRONT","EXIT"}) do
		textPanel(F.DirectionSigns, "CompletionDirectionSign" .. i, Vector3.new(15,3.5,0.4), CFrame.new(-390 + (i%7)*120, 5, 185 + math.floor(i/7)*85), sign .. " >", C.Cyan, C.Black)
	end
end

local function createLightingAndTransitProps()
	for i=1,40 do
		local x = -440 + (i%10)*98
		local z = -360 + math.floor(i/10)*240
		part(F.Lighting, "DecorativeLampPost" .. i, Vector3.new(0.8,16,0.8), CFrame.new(x,8,z), C.Black, Enum.Material.Metal, false)
		local lamp = neon(F.Lighting, "DecorativeLampPanel" .. i, Vector3.new(4,0.6,2), CFrame.new(x,16,z), C.White)
		if i % 5 == 0 then
			local light = Instance.new("PointLight")
			light.Name = "SoftCityLight"
			light.Color = C.White
			light.Brightness = 0.45
			light.Range = 24
			light.Parent = lamp
			counts.lights += 1
		end
	end
	for i=1,8 do
		local x = -390 + i*12
		part(F.Transit, "TicketMachineExtra" .. i, Vector3.new(4,6,2), CFrame.new(x,3,288), i%2==0 and C.Navy or C.Charcoal, Enum.Material.SmoothPlastic, true)
	end
	part(F.Transit, "TaxiStandShelter", Vector3.new(34,1,10), CFrame.new(-260,9,318), C.Glass, Enum.Material.Glass, false, 0.35)
	for i=1,6 do
		part(F.Transit, "BikeRack" .. i, Vector3.new(0.4,3,6), CFrame.new(-392+i*5,1.5,278), C.Grey, Enum.Material.Metal, false)
	end
end

local function createCompletionSpawnsAndCameras()
	local neededSpawns = {
		{"Spawn_CompletionCommercial", Vector3.new(-240,1.2,98)},
		{"Spawn_CompletionApartment", Vector3.new(330,1.2,-240)},
		{"Spawn_CompletionWaterfront", Vector3.new(0,1.2,-420)},
		{"Spawn_CompletionParking", Vector3.new(300,1.2,310)},
	}
	for _, s in ipairs(neededSpawns) do
		local existing = F.SpawnPoints:FindFirstChild(s[1])
		if not existing then
			local sp = Instance.new("SpawnLocation")
			sp.Name = s[1]
			sp.Size = Vector3.new(8,0.4,8)
			sp.CFrame = CFrame.new(s[2])
			sp.Color = C.Cyan
			sp.Material = Enum.Material.Neon
			sp.Transparency = 0.6
			sp.Neutral = true
			decor(sp, false)
			sp.Parent = F.SpawnPoints
		end
	end
	local cams = {
		{"Camera_CompletionShopInterior", Vector3.new(-330,22,86), Vector3.new(-300,3,60)},
		{"Camera_CompletionRankedInterior", Vector3.new(255,24,260), Vector3.new(295,3,230)},
		{"Camera_CompletionDenseStreet", Vector3.new(-380,54,180), Vector3.new(-220,5,100)},
		{"Camera_CompletionWaterfrontPromenade", Vector3.new(-80,52,-392), Vector3.new(0,2,-430)},
	}
	for _, c in ipairs(cams) do
		if not F.CameraPoints:FindFirstChild(c[1]) then
			part(F.CameraPoints, c[1], Vector3.new(2,2,2), CFrame.lookAt(c[2], c[3]), C.Green, Enum.Material.Neon, false, 1)
		end
	end
end

local function validateCompletion()
	local required = {
		"VoltraShopFullInterior","PulseCafeInterior","TrainingZoneInteriorCompletion","RankedHallInteriorCompletion",
		"MediaCenterInteriorCompletion","VoltraStationInteriorCompletion","RooftopLoungeInteriorCompletion","ShowApartmentUnitCompletion",
	}
	local folders = {F.Commercial,F.Training,F.Competitive,F.Media,F.Transit,F.Rooftop,F.ResidentialInteriors}
	for _, name in ipairs(required) do
		local found = false
		for _, f in ipairs(folders) do
			if f:FindFirstChild(name) then found = true end
		end
		if not found then table.insert(counts.warnings, "Missing completion object: " .. name) end
	end
	local report = Instance.new("StringValue")
	report.Name = "CompletionPassReport"
	report.Value = "Completed with " .. tostring(#counts.warnings) .. " warnings"
	report.Parent = Completion
end

local function runStep(name, fn)
	print("VoltraCity completion step:", name)
	local ok, err = pcall(fn)
	if not ok then
		warn("VoltraCity completion failed at " .. name .. ": " .. tostring(err))
		error(err)
	end
end

runStep("ShopInteriors", createShopInteriors)
runStep("BuildingInteriors", createBuildingInteriors)
runStep("ExtraStreetDetail", createExtraStreetDetail)
runStep("MoreBuildingsAndServiceAreas", createMoreBuildingsAndServiceAreas)
runStep("ExtraScreensAndBranding", createExtraScreensAndBranding)
runStep("LightingAndTransitProps", createLightingAndTransitProps)
runStep("CompletionSpawnsAndCameras", createCompletionSpawnsAndCameras)
runStep("Validation", validateCompletion)

pcall(function() game:GetService("Selection"):Set({City}) end)
pcall(function()
	local cam = Workspace.CurrentCamera
	if cam then
		cam.CameraType = Enum.CameraType.Scriptable
		cam.CFrame = CFrame.new(Vector3.new(0, 360, 560), Vector3.new(0, 0, 0))
	end
end)

print("VOLTRA CITY COMPLETION PASS REPORT")
print("Added Parts:", counts.parts)
print("Added Models:", counts.models)
print("Added SurfaceGuis:", counts.guis)
print("Added Lights:", counts.lights)
print("Added Buildings:", counts.buildings)
print("Added Props:", counts.props)
print("Added Interiors:", counts.interiors)
if #counts.warnings == 0 then
	print("Completion warnings: none")
else
	for _, w in ipairs(counts.warnings) do warn("Completion warning: " .. w) end
end
print("Completion pass created/updated Workspace.VoltraCity.CompletionPass")

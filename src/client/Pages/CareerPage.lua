--!strict

local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Theme = require(ReplicatedStorage.VTR.Shared.Theme)
local AppearanceTypes = require(ReplicatedStorage.VTR.Shared.AppearanceTypes)
local WorldCupConfig = require(ReplicatedStorage.VTR.Shared.WorldCupConfig)
local PageBase = require(script.Parent.PageBase)
local Button = require(script.Parent.Parent.Components.Button)
local CareerService = require(script.Parent.Parent.Services.PlayerCareerService)
local NetworkClient = require(script.Parent.Parent.Services.NetworkClient)

local Page = {}
local C = Theme.Colors

local SkinTones = {"Porcelain", "Light", "LightWarm", "OliveLight", "Tan", "MediumBrown", "Brown", "DeepBrown", "Ebony"}
local HairStyles = {"CurlyShort", "SlickBack", "Fade", "Textured", "Braids", "Long", "Buzz", "Waves"}
local HairColors = {"Black", "DarkBrown", "Brown", "Blonde", "Red", "Silver"}
local FaceShapes = {"Oval", "Square", "Sharp", "Round", "Heart", "Long"}
local BrowStyles = {"Focused", "Calm", "Intense", "Bright", "Sleepy"}
local BootStyles = {"White Tape", "Neon Green", "Blackout", "Volt Flash", "Silver Control"}
local Celebrations = {"Voltra Point", "Calm Nod", "Heart Hands", "Knee Slide", "Shush", "Arms Wide"}
local Clubs = {"Villarreal CF", "Voltra Academy", "Metro Pulse", "Neon Forge", "Harbor Union"}
local Opponents = {"R. Oviedo", "Aurora City", "Northline FC", "Cobalt Rovers", "Summit Athletic"}
local CreatorSteps = {"Identity", "Nationality", "Appearance", "Body", "Position", "Football Style", "Personality", "Career Origin", "Final Review"}
local RegionFilters = {"All", "Europe", "South America", "North America", "Central America", "Caribbean", "Africa", "Asia", "Oceania", "Other"}
local CountryRegions = {
	England = "Europe", France = "Europe", Spain = "Europe", Germany = "Europe", Italy = "Europe", Portugal = "Europe", Netherlands = "Europe", Belgium = "Europe", Croatia = "Europe", Denmark = "Europe", Sweden = "Europe", Norway = "Europe", Wales = "Europe", Scotland = "Europe", Ireland = "Europe",
	Brazil = "South America", Argentina = "South America", Uruguay = "South America", Chile = "South America", Colombia = "South America", Ecuador = "South America", Paraguay = "South America", Peru = "South America", Venezuela = "South America", Bolivia = "South America",
	["United States"] = "North America", Canada = "North America", Mexico = "North America",
	["Costa Rica"] = "Central America", Panama = "Central America", Honduras = "Central America", Guatemala = "Central America", Nicaragua = "Central America", ["El Salvador"] = "Central America", Belize = "Central America",
	Jamaica = "Caribbean", Haiti = "Caribbean", Cuba = "Caribbean", ["Trinidad and Tobago"] = "Caribbean", Bahamas = "Caribbean",
	Nigeria = "Africa", Ghana = "Africa", Morocco = "Africa", Senegal = "Africa", Cameroon = "Africa", Egypt = "Africa", Algeria = "Africa", Tunisia = "Africa", ["South Africa"] = "Africa", Kenya = "Africa",
	Japan = "Asia", ["South Korea"] = "Asia", China = "Asia", India = "Asia", Iran = "Asia", Qatar = "Asia", ["Saudi Arabia"] = "Asia", Australia = "Oceania", ["New Zealand"] = "Oceania",
}
local NamePools = {
	Spain = {{"Adrian", "Navarro"}, {"Hugo", "Morales"}, {"Daniel", "Serrano"}},
	England = {{"Ethan", "Walker"}, {"Jamie", "Bennett"}, {"Marcus", "Hill"}},
	Brazil = {{"Lucas", "Ribeiro"}, {"Gabriel", "Santos"}, {"Matheus", "Costa"}},
	France = {{"Noah", "Laurent"}, {"Theo", "Moreau"}, {"Malo", "Bernard"}},
	Argentina = {{"Tomas", "Rojas"}, {"Mateo", "Suarez"}, {"Nico", "Acuña"}},
	["United States"] = {{"Tyler", "Brooks"}, {"Jordan", "Reed"}, {"Cameron", "Hayes"}},
}
local PositionSecondary = {
	ST = {"CF", "LW", "RW"}, CF = {"ST", "CAM", "LW", "RW"}, LW = {"RW", "LM", "ST", "CF"}, RW = {"LW", "RM", "ST", "CF"},
	CM = {"CDM", "CAM", "RM", "LM"}, CDM = {"CM", "CB"}, CAM = {"CM", "CF", "RW", "LW"}, RM = {"CM", "RW", "RB"}, LM = {"CM", "LW", "LB"},
	CB = {"RB", "LB", "CDM"}, RB = {"RWB", "CB", "RM"}, LB = {"LWB", "CB", "LM"}, RWB = {"RB", "RM"}, LWB = {"LB", "LM"}, GK = {},
}
local SkinToneColors = {
	Porcelain = Color3.fromHex("F3CDB7"),
	Fair = Color3.fromHex("EFC1A4"),
	Light = Color3.fromHex("E8B893"),
	LightWarm = Color3.fromHex("DFA171"),
	Golden = Color3.fromHex("C98B53"),
	Sand = Color3.fromHex("C79261"),
	OliveLight = Color3.fromHex("B98758"),
	Tan = Color3.fromHex("A96B42"),
	WarmTan = Color3.fromHex("9B623D"),
	MediumBrown = Color3.fromHex("875136"),
	Brown = Color3.fromHex("6F432D"),
	DeepBrown = Color3.fromHex("4C2E20"),
	Ebony = Color3.fromHex("2C1B14"),
}
local HairColorMap = {
	Black = Color3.fromHex("080808"),
	DarkBrown = Color3.fromHex("25130B"),
	Brown = Color3.fromHex("5A3319"),
	LightBrown = Color3.fromHex("936333"),
	Blonde = Color3.fromHex("E6C66B"),
	Red = Color3.fromHex("9C3324"),
	Silver = Color3.fromHex("C9CED6"),
}
local BootColorMap = {
	["White Tape"] = Color3.fromHex("F2F5F2"),
	["Neon Green"] = Color3.fromHex("9BFF00"),
	["Blackout"] = Color3.fromHex("050505"),
	["Volt Flash"] = Color3.fromHex("D7FF36"),
	["Silver Control"] = Color3.fromHex("AEB6BE"),
}

local function operationId(prefix: string): string
	return prefix .. "_" .. HttpService:GenerateGUID(false)
end

local function corner(parent: Instance, radius: number)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, radius)
	c.Parent = parent
end

local function stroke(parent: Instance, color: Color3, transparency: number?, thickness: number?)
	local s = Instance.new("UIStroke")
	s.Color = color
	s.Transparency = transparency or 0.45
	s.Thickness = thickness or 1
	s.Parent = parent
	return s
end

local function gradient(parent: Instance, colors: {Color3}, rotation: number?)
	local g = Instance.new("UIGradient")
	local points = {}
	for index, color in ipairs(colors) do
		table.insert(points, ColorSequenceKeypoint.new((index - 1) / math.max(1, #colors - 1), color))
	end
	g.Color = ColorSequence.new(points)
	g.Rotation = rotation or 0
	g.Parent = parent
	return g
end

local function text(parent: Instance, value: string, pos: UDim2, size: UDim2, textSize: number, color: Color3, font: Enum.Font?): TextLabel
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Position = pos
	label.Size = size
	label.Text = value
	label.TextColor3 = color
	label.TextSize = textSize
	label.Font = font or Theme.Fonts.Body
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.TextYAlignment = Enum.TextYAlignment.Center
	label.TextTruncate = Enum.TextTruncate.AtEnd
	label.Parent = parent
	return label
end

local function fit(label: TextLabel | TextButton, minSize: number, maxSize: number)
	label.TextScaled = true
	local constraint = Instance.new("UITextSizeConstraint")
	constraint.MinTextSize = minSize
	constraint.MaxTextSize = maxSize
	constraint.Parent = label
end

local function panel(parent: Instance, name: string, pos: UDim2, size: UDim2, color: Color3?, transparency: number?): Frame
	local frame = Instance.new("Frame")
	frame.Name = name
	frame.BackgroundColor3 = color or Color3.fromHex("081009")
	frame.BackgroundTransparency = transparency or 0.04
	frame.BorderSizePixel = 0
	frame.Position = pos
	frame.Size = size
	frame.Parent = parent
	corner(frame, 8)
	stroke(frame, C.Electric, 0.72, 1)
	return frame
end

local function cleanName(value: string, fallback: string): string
	local result = string.gsub(tostring(value or fallback), "[^%w%s%-']", "")
	result = string.gsub(result, "^%s+", "")
	result = string.gsub(result, "%s+$", "")
	return result ~= "" and result or fallback
end

local function displayNameFromPlayer(): (string, string, string)
	local player = Players.LocalPlayer
	local displayName = cleanName(tostring(player and player.DisplayName or player and player.Name or "Voltra Player"), "Voltra Player")
	local first = string.match(displayName, "^(%S+)") or "Voltra"
	local last = string.match(displayName, "%s(.+)$") or "Player"
	return first, last, displayName
end

local function prettyDate(value: any): string
	local source = tostring(value or "2026-07-01")
	local y, m, d = string.match(source, "^(%d%d%d%d)%-(%d%d)%-(%d%d)$")
	if not y then return string.upper(source) end
	local stamp = os.time({year = tonumber(y), month = tonumber(m), day = tonumber(d), hour = 12})
	return string.upper(os.date("!%A, %b %d", stamp))
end

local function daysBetween(a: any, b: any): number
	local ay, am, ad = string.match(tostring(a or ""), "^(%d%d%d%d)%-(%d%d)%-(%d%d)$")
	local by, bm, bd = string.match(tostring(b or ""), "^(%d%d%d%d)%-(%d%d)%-(%d%d)$")
	if not ay or not by then return 47 end
	local one = os.time({year = tonumber(ay), month = tonumber(am), day = tonumber(ad), hour = 12})
	local two = os.time({year = tonumber(by), month = tonumber(bm), day = tonumber(bd), hour = 12})
	return math.max(0, math.floor((two - one) / 86400 + 0.5))
end

local function firstEmptySlot(hub: any): number?
	for _, slot in hub and hub.Slots or {} do
		if type(slot) == "table" and slot.Type == "Empty" then return tonumber(slot.Slot) or 1 end
	end
	return nil
end

local function listFromDictionary(source: any): {any}
	local result = {}
	for id, value in source or {} do
		if type(value) == "table" then
			local entry = table.clone(value)
			entry.Id = entry.Id or id
			table.insert(result, entry)
		end
	end
	table.sort(result, function(a, b) return tostring(a.Name or a.Id) < tostring(b.Name or b.Id) end)
	return result
end

local function archetypeEligible(archetype: any, positionValue: string): boolean
	for _, eligible in archetype.Eligible or {} do
		if eligible == positionValue then return true end
	end
	return false
end

local function defaultArchetype(archetypes: any, positionValue: string): string
	for _, archetype in archetypes or {} do
		if archetypeEligible(archetype, positionValue) then return tostring(archetype.Id or "") end
	end
	return "complete_finisher"
end

local function nextFixtureFor(active: any): any
	local calendar = active and active.Calendar or {}
	local fixture = type(calendar) == "table" and calendar.NextFixture or nil
	if type(fixture) == "table" then return fixture end
	local slot = tonumber(active and active.Slot) or 1
	return {
		Date = "2026-08-17",
		Competition = "Voltra League",
		Home = Clubs[((slot - 1) % #Clubs) + 1],
		Away = Opponents[((slot - 1) % #Opponents) + 1],
		Opponent = Opponents[((slot - 1) % #Opponents) + 1],
	}
end

local function newsItems(active: any): {any}
	if type(active and active.World) == "table" and type(active.World.News) == "table" and #active.World.News > 0 then
		local result = {}
		for index, story in ipairs(active.World.News) do
			if index > 6 then break end
			table.insert(result, {
				Source = tostring(story.Source or story.Category or "VOLTRA NOW"),
				Date = tostring(story.Date or "Today"),
				Title = tostring(story.Headline or "Career story develops"),
				Body = tostring(story.Body or ""),
				Accent = story.Category == "Agent" and Color3.fromHex("3EF4FF") or story.Category == "Training" and Color3.fromHex("FFD84A") or C.Electric,
			})
		end
		return result
	end
	local name = tostring(active and active.Name or "Voltra prospect")
	local club = tostring(active and active.Club or "Voltra Academy")
	local pos = tostring(active and active.Position or "ST")
	local ovr = tostring(active and active.Overall or 65)
	return {
		{Source = "VOLTRA NOW", Date = "Today", Title = "Academy staff prepare focused plan for " .. name, Body = "The coaching team believes a clear week can turn training momentum into minutes.", Accent = C.Electric},
		{Source = "GLOBAL FEED", Date = "Today", Title = "Transfer market wakes up across Europe", Body = "Several clubs are scouting young " .. pos .. " profiles with room to grow.", Accent = Color3.fromHex("3EF4FF")},
		{Source = "CLUB ROOM", Date = "Morning", Title = club .. " monitor squad role talks", Body = "Trust, sharpness and match rating will decide the next selection conversation.", Accent = Color3.fromHex("FFD84A")},
		{Source = "PLAYER STATS", Date = "Live", Title = name .. " begins at " .. ovr .. " OVR", Body = "Early reports highlight raw tools, coachability and a strong development ceiling.", Accent = Color3.fromHex("FF5CDA")},
	}
end

function Page.new(_context: any): Frame
	local group, scroll = PageBase.new("Career", 1320)
	scroll.BackgroundColor3 = C.Black
	scroll.BackgroundTransparency = 0

	local root = Instance.new("Frame")
	root.Name = "CareerRoot"
	root.BackgroundTransparency = 1
	root.Size = UDim2.new(1, 0, 0, 1260)
	root.Parent = scroll

	local first, last, displayName = displayNameFromPlayer()
	local draft = {
		FirstName = first,
		LastName = last,
		ShortName = displayName,
		ShirtName = string.upper(last),
		Nationality = "Voltra",
		Age = 18,
		ShirtNumber = 9,
		PrimaryPosition = "ST",
		PreferredFoot = "Right",
		SecondaryFoot = 3,
		HeightCm = 180,
		WeightKg = 75,
		BodyBuild = "Balanced",
		PersonalityTone = "Team First",
		OriginId = "custom_journey",
		ArchetypeId = "complete_finisher",
		CameraPreference = "Pro",
		StartingOverall = 65,
		Appearance = {
			SkinTone = "LightWarm",
			HairStyle = "Textured",
			HairColor = "Black",
			FaceShape = "Oval",
			BrowStyle = "Focused",
			BootStyle = "Neon Green",
		},
		Celebration = "Voltra Point",
	}

	local selectedSlot = 1
	local creatorOpen = false
	local creatorStep = 1
	local countrySearch = ""
	local countryRegion = "All"
	local appearanceCategory = "Skin"
	local previewYaw = 0
	local previewZoom = 7
	local nameEdited = {FirstName = false, LastName = false, ShortName = false, ShirtName = false}
	local standaloneOpen = false
	local activeCareerTab = "Central"
	local activeActivity: any? = nil
	local trainingIntensity = "Normal"
	local selectedTraining = "first_touch_pressure"
	local selectedCalendarFilter = "All"
	local selectedCalendarDate = ""
	local loading = false
	local loadingLabel = "LOADING CAREER"
	local statusText = "READY"
	local confirmDeleteSlot: number? = nil
	local careerOverlay: Frame? = nil

	local function clear()
		for _, child in root:GetChildren() do child:Destroy() end
	end

	local function clearOverlay()
		if careerOverlay then
			careerOverlay:Destroy()
			careerOverlay = nil
		end
	end

	local function appRoot(): Instance
		local playerGui = Players.LocalPlayer and Players.LocalPlayer:FindFirstChild("PlayerGui")
		local gui = playerGui and playerGui:FindFirstChild("VTR25")
		local mainRoot = gui and gui:FindFirstChild("Root")
		return mainRoot or group
	end

	local function lastPlayedText(slot: any): string
		local updated = tonumber(slot and slot.UpdatedAt)
		if not updated then return "NEVER PLAYED" end
		local delta = math.max(0, os.time() - updated)
		if delta < 60 then return "JUST NOW" end
		if delta < 3600 then return tostring(math.floor(delta / 60)) .. "M AGO" end
		if delta < 86400 then return tostring(math.floor(delta / 3600)) .. "H AGO" end
		return tostring(math.floor(delta / 86400)) .. "D AGO"
	end

	local function setStatus(value: string)
		statusText = string.upper(value)
	end

	local function invoke(action: string, payload: any?, after: ((any) -> ())?)
		setStatus("Working")
		task.defer(function()
			local response = CareerService.Action(action, payload)
			setStatus(response.Success and (response.Message or "Done") or (response.Message or "Career action failed"))
			if after then after(response) end
		end)
	end

	local function render(hub: any) end

	local function makeButton(parent: Instance, title: string, variant: string?, pos: UDim2, size: UDim2, callback: () -> ()): TextButton
		local button = Button.new({Text = title, Variant = variant, Size = size, OnActivated = callback})
		button.Position = pos
		button.Parent = parent
		return button
	end

	local function smallMetric(parent: Instance, title: string, value: string, pos: UDim2, color: Color3?)
		local card = panel(parent, title:gsub("%W", "") .. "Metric", pos, UDim2.fromOffset(126, 58), color or Color3.fromHex("101814"), 0.05)
		text(card, string.upper(title), UDim2.fromOffset(12, 8), UDim2.new(1, -24, 0, 14), 8, C.Muted, Theme.Fonts.Strong)
		local valueText = text(card, value, UDim2.fromOffset(12, 22), UDim2.new(1, -24, 0, 26), 20, color == C.Electric and C.Black or C.White, Theme.Fonts.Display)
		fit(valueText, 10, 20)
	end

	local function renderLoading()
		clear()
		clearOverlay()
		careerOverlay = Instance.new("Frame")
		careerOverlay.Name = "PlayerCareerLoading"
		careerOverlay.BackgroundColor3 = Color3.fromHex("030603")
		careerOverlay.BorderSizePixel = 0
		careerOverlay.Position = UDim2.fromOffset(0, 0)
		careerOverlay.Size = UDim2.fromScale(1, 1)
		careerOverlay.ZIndex = 700
		careerOverlay.Active = true
		careerOverlay.Parent = appRoot()
		local overlay = panel(careerOverlay, "CareerLoadingPanel", UDim2.fromOffset(0, 0), UDim2.new(1, 0, 1, 0), Color3.fromHex("030603"), 0)
		overlay.ZIndex = 701
		overlay.ClipsDescendants = true
		gradient(overlay, {Color3.fromHex("020402"), Color3.fromHex("153409"), Color3.fromHex("020402")}, 20)
		for index = 1, 18 do
			local ray = Instance.new("Frame")
			ray.Name = "LoadRay"
			ray.BackgroundColor3 = index % 2 == 0 and C.Electric or Color3.fromHex("3EF4FF")
			ray.BackgroundTransparency = 0.45 + (index % 4) * 0.08
			ray.BorderSizePixel = 0
			ray.Position = UDim2.fromScale((index * 0.071) % 1, -0.1)
			ray.Rotation = -28
			ray.Size = UDim2.fromOffset(4, 420)
			ray.Parent = overlay
		end
		local title = text(overlay, loadingLabel, UDim2.new(0, 48, 0.42, -40), UDim2.new(1, -96, 0, 54), 36, C.White, Theme.Fonts.Display)
		title.TextXAlignment = Enum.TextXAlignment.Center
		text(overlay, "VOLTRA PLAYER CAREER", UDim2.new(0, 48, 0.42, 12), UDim2.new(1, -96, 0, 20), 12, C.Electric, Theme.Fonts.Strong).TextXAlignment = Enum.TextXAlignment.Center
		local bar = panel(overlay, "LoadingBar", UDim2.new(0.5, -170, 0.42, 54), UDim2.fromOffset(340, 8), C.Gunmetal, 0.1)
		local fill = Instance.new("Frame")
		fill.Name = "Fill"
		fill.BackgroundColor3 = C.Electric
		fill.BorderSizePixel = 0
		fill.Size = UDim2.fromScale(0.15, 1)
		fill.Parent = bar
		corner(fill, 100)
		TweenService:Create(fill, TweenInfo.new(0.65, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), {Size = UDim2.fromScale(1, 1)}):Play()
	end

	local function input(parent: Instance, label: string, key: string, pos: UDim2, size: UDim2, numeric: boolean?)
		text(parent, string.upper(label), pos, UDim2.new(size.X.Scale, size.X.Offset, 0, 14), 8, C.Muted, Theme.Fonts.Strong)
		local box = Instance.new("TextBox")
		box.Name = key .. "Input"
		box.BackgroundColor3 = Color3.fromHex("071007")
		box.BackgroundTransparency = 0.05
		box.BorderSizePixel = 0
		box.ClearTextOnFocus = false
		box.Font = Theme.Fonts.Strong
		box.PlaceholderColor3 = C.Muted
		box.Position = pos + UDim2.fromOffset(0, 18)
		box.Size = size
		box.Text = tostring(draft[key] or "")
		box.TextColor3 = C.White
		box.TextSize = 12
		box.TextXAlignment = Enum.TextXAlignment.Left
		box.Parent = parent
		corner(box, 6)
		stroke(box, C.Electric, 0.65, 1)
		box.FocusLost:Connect(function()
			if numeric then
				draft[key] = math.floor(tonumber(box.Text) or tonumber(draft[key]) or 0)
				box.Text = tostring(draft[key])
			else
				draft[key] = cleanName(box.Text, tostring(draft[key] or label))
				box.Text = tostring(draft[key])
				if nameEdited[key] ~= nil then nameEdited[key] = true end
			end
		end)
	end

	local function choice(parent: Instance, label: string, key: string, value: any, pos: UDim2, size: UDim2, callback: (() -> ())?)
		local function selectedValue(): any
			if string.find(key, "Appearance.", 1, true) then
				local child = string.sub(key, 12)
				return draft.Appearance[child]
			end
			return draft[key]
		end
		local selected = tostring(selectedValue()) == tostring(value)
		local button = Instance.new("TextButton")
		button.Name = tostring(value) .. "Choice"
		button.BackgroundColor3 = selected and C.Electric or Color3.fromHex("0B140E")
		button.BackgroundTransparency = selected and 0 or 0.08
		button.BorderSizePixel = 0
		button.Font = Theme.Fonts.Strong
		button.Position = pos
		button.Size = size
		button.Text = string.upper(label)
		button.TextColor3 = selected and C.Black or C.White
		button.TextSize = 10
		button.TextWrapped = true
		button.Parent = parent
		corner(button, 6)
		stroke(button, selected and C.Electric or C.Border, selected and 0.05 or 0.45, 1)
		button.Activated:Connect(function()
			if string.find(key, "Appearance.", 1, true) then
				local child = string.sub(key, 12)
				draft.Appearance[child] = value
			else
				draft[key] = value
			end
			if callback then callback() end
			render(CareerService.GetHub())
		end)
		return button
	end

	local function slider(parent: Instance, label: string, key: string, minValue: number, maxValue: number, pos: UDim2, size: UDim2, notes: (number) -> string)
		local current = math.clamp(math.floor(tonumber(draft[key]) or minValue), minValue, maxValue)
		draft[key] = current
		text(parent, string.upper(label), pos, UDim2.new(size.X.Scale, size.X.Offset, 0, 14), 8, C.Muted, Theme.Fonts.Strong)
		local valueLabel = text(parent, tostring(current), pos + UDim2.new(size.X.Scale, size.X.Offset - 56, 0, 0), UDim2.fromOffset(56, 14), 12, C.White, Theme.Fonts.Display)
		valueLabel.TextXAlignment = Enum.TextXAlignment.Right
		local track = Instance.new("TextButton")
		track.Name = key .. "Slider"
		track.AutoButtonColor = false
		track.BackgroundColor3 = Color3.fromHex("0A1410")
		track.BackgroundTransparency = 0.02
		track.BorderSizePixel = 0
		track.Position = pos + UDim2.fromOffset(0, 22)
		track.Size = UDim2.new(size.X.Scale, size.X.Offset, 0, 20)
		track.Text = ""
		track.Parent = parent
		corner(track, 100)
		stroke(track, C.Border, 0.42, 1)
		local fill = Instance.new("Frame")
		fill.Name = "Fill"
		fill.BackgroundColor3 = C.Electric
		fill.BorderSizePixel = 0
		fill.Size = UDim2.fromScale((current - minValue) / math.max(1, maxValue - minValue), 1)
		fill.Parent = track
		corner(fill, 100)
		local knob = Instance.new("Frame")
		knob.Name = "Knob"
		knob.AnchorPoint = Vector2.new(0.5, 0.5)
		knob.BackgroundColor3 = C.White
		knob.BorderSizePixel = 0
		knob.Position = UDim2.fromScale((current - minValue) / math.max(1, maxValue - minValue), 0.5)
		knob.Size = UDim2.fromOffset(18, 18)
		knob.Parent = track
		corner(knob, 100)
		local note = text(parent, notes(current), pos + UDim2.fromOffset(0, 50), UDim2.new(size.X.Scale, size.X.Offset, 0, 36), 10, C.Silver, Theme.Fonts.Body)
		note.TextWrapped = true
		local dragging = false
		local changed = false
		local function syncVisual(value: number)
			local alpha = (value - minValue) / math.max(1, maxValue - minValue)
			fill.Size = UDim2.fromScale(alpha, 1)
			knob.Position = UDim2.fromScale(alpha, 0.5)
			valueLabel.Text = tostring(value)
			note.Text = notes(value)
		end
		local function setFromX(x: number)
			local width = math.max(1, track.AbsoluteSize.X)
			local alpha = math.clamp((x - track.AbsolutePosition.X) / width, 0, 1)
			local nextValue = math.floor(minValue + (maxValue - minValue) * alpha + 0.5)
			if nextValue == draft[key] then return end
			draft[key] = nextValue
			changed = true
			syncVisual(nextValue)
		end
		track.InputBegan:Connect(function(inputObject)
			if inputObject.UserInputType == Enum.UserInputType.MouseButton1 or inputObject.UserInputType == Enum.UserInputType.Touch then
				dragging = true
				setFromX(inputObject.Position.X)
			end
		end)
		track.InputChanged:Connect(function(inputObject)
			if dragging and (inputObject.UserInputType == Enum.UserInputType.MouseMovement or inputObject.UserInputType == Enum.UserInputType.Touch) then
				setFromX(inputObject.Position.X)
			end
		end)
		local stop = UserInputService.InputEnded:Connect(function(inputObject)
			if inputObject.UserInputType == Enum.UserInputType.MouseButton1 or inputObject.UserInputType == Enum.UserInputType.Touch then
				dragging = false
				if changed then
					changed = false
					render(CareerService.GetHub())
				end
			end
		end)
		track.Destroying:Connect(function() stop:Disconnect() end)
	end

	local function creatorSection(parent: Instance, title: string, pos: UDim2, size: UDim2): Frame
		local frame = panel(parent, title:gsub("%W", "") .. "Section", pos, size, Color3.fromHex("071007"), 0.03)
		text(frame, "MANUAL SETUP", UDim2.fromOffset(18, 12), UDim2.new(1, -36, 0, 16), 8, C.Electric, Theme.Fonts.Strong)
		text(frame, title, UDim2.fromOffset(18, 30), UDim2.new(1, -36, 0, 28), 18, C.White, Theme.Fonts.Display)
		return frame
	end

	local function sortedAppearanceValues(key: string): {string}
		local result = {}
		for value in AppearanceTypes.Allowed[key] or {} do table.insert(result, value) end
		table.sort(result)
		return result
	end

	local function countryRegionFor(country: string): string
		return CountryRegions[country] or "Other"
	end

	local function applyNationalityDefaults(country: string)
		local pool = NamePools[country] or NamePools.England
		local pair = pool[((#country + (tonumber(draft.ShirtNumber) or 9)) % #pool) + 1]
		if not nameEdited.FirstName then draft.FirstName = pair[1] end
		if not nameEdited.LastName then draft.LastName = pair[2] end
		if not nameEdited.ShortName then draft.ShortName = tostring(draft.FirstName) .. " " .. tostring(draft.LastName) end
		if not nameEdited.ShirtName then draft.ShirtName = string.upper(tostring(draft.LastName)) end
	end

	local function creatorValid(): (boolean, string)
		if cleanName(tostring(draft.FirstName or ""), "") == "" then return false, "Enter a first name." end
		if cleanName(tostring(draft.LastName or ""), "") == "" then return false, "Enter a last name." end
		if tostring(draft.Nationality or "") == "" then return false, "Choose a nationality." end
		if not draft.PrimaryPosition or tostring(draft.PrimaryPosition) == "" then return false, "Choose a main position." end
		if not draft.ArchetypeId or tostring(draft.ArchetypeId) == "" then return false, "Choose a football style." end
		return true, "Ready."
	end

	local function ageNotes(value: number): string
		if value <= 18 then return "+ acceleration, + agility, + potential / - strength, - composure" end
		if value <= 23 then return "+ speed, + acceleration, + sharpness / balanced strength" end
		if value <= 28 then return "+ composure, + strength / balanced pace" end
		return "+ strength, + composure, + positioning / - speed, - acceleration"
	end

	local function heightNotes(value: number): string
		if value <= 174 then return "+ speed, + acceleration, + balance / - strength, - aerial reach" end
		if value <= 186 then return "+ balance, + control / neutral physical profile" end
		if value <= 194 then return "+ strength, + aerial reach / - acceleration, - turning" end
		return "+ aerial reach, + strength / - speed, - acceleration, - agility"
	end

	local function weightNotes(value: number): string
		if value <= 68 then return "+ speed, + acceleration, + stamina / - strength, - hold-up play" end
		if value <= 82 then return "+ balance, + agility / neutral strength" end
		if value <= 92 then return "+ strength, + shot power / - acceleration" end
		return "+ strength, + shielding / - speed, - acceleration, - stamina"
	end

	local function drawPreview(parent: Instance, pos: UDim2, size: UDim2)
		local wrap = panel(parent, "LivePlayerPreview", pos, size, Color3.fromHex("050A0D"), 0)
		wrap.ClipsDescendants = true
		gradient(wrap, {Color3.fromHex("050A0D"), Color3.fromHex("0E2D22"), Color3.fromHex("071016")}, 90)
		text(wrap, "LIVE PREVIEW", UDim2.fromOffset(16, 12), UDim2.new(1, -32, 0, 14), 8, C.Electric, Theme.Fonts.Strong)
		local viewport = Instance.new("ViewportFrame")
		viewport.Name = "CreatorViewport"
		viewport.BackgroundTransparency = 1
		viewport.Position = UDim2.fromOffset(12, 36)
		viewport.Size = UDim2.new(1, -24, 1, -112)
		viewport.Ambient = Color3.fromHex("3EF4FF")
		viewport.LightColor = C.Electric
		viewport.LightDirection = Vector3.new(-0.4, -1, -0.2)
		viewport.Parent = wrap
		local camera = Instance.new("Camera")
		camera.CFrame = CFrame.new(Vector3.new(math.sin(math.rad(previewYaw)) * previewZoom, 2.1, math.cos(math.rad(previewYaw)) * previewZoom), Vector3.new(0, 1.8, 0))
		camera.Parent = viewport
		viewport.CurrentCamera = camera
		local dragging = false
		local lastX = 0
		local function updateCamera()
			camera.CFrame = CFrame.new(Vector3.new(math.sin(math.rad(previewYaw)) * previewZoom, 2.1, math.cos(math.rad(previewYaw)) * previewZoom), Vector3.new(0, 1.8, 0))
		end
		viewport.InputBegan:Connect(function(inputObject)
			if inputObject.UserInputType == Enum.UserInputType.MouseButton1 or inputObject.UserInputType == Enum.UserInputType.Touch then
				dragging = true
				lastX = inputObject.Position.X
			end
		end)
		viewport.InputChanged:Connect(function(inputObject)
			if dragging and (inputObject.UserInputType == Enum.UserInputType.MouseMovement or inputObject.UserInputType == Enum.UserInputType.Touch) then
				local delta = inputObject.Position.X - lastX
				lastX = inputObject.Position.X
				previewYaw += delta * 0.45
				updateCamera()
			end
		end)
		local endConnection = UserInputService.InputEnded:Connect(function(inputObject)
			if inputObject.UserInputType == Enum.UserInputType.MouseButton1 or inputObject.UserInputType == Enum.UserInputType.Touch then dragging = false end
		end)
		viewport.Destroying:Connect(function()
			endConnection:Disconnect()
		end)
		local world = Instance.new("WorldModel")
		world.Parent = viewport
		local floor = Instance.new("Part")
		floor.Name = "PreviewFloor"
		floor.Anchored = true
		floor.Material = Enum.Material.SmoothPlastic
		floor.Color = Color3.fromHex("06100B")
		floor.Size = Vector3.new(7, 0.08, 7)
		floor.Position = Vector3.new(0, -0.05, 0)
		floor.Parent = world
		local function part(name: string, color: Color3, cf: CFrame, partSize: Vector3)
			local p = Instance.new("Part")
			p.Name = name
			p.Anchored = true
			p.Material = Enum.Material.SmoothPlastic
			p.Color = color
			p.CFrame = cf
			p.Size = partSize
			p.Parent = world
			return p
		end
		local skin = SkinToneColors[tostring(draft.Appearance.SkinTone)] or SkinToneColors.LightWarm
		local hair = HairColorMap[tostring(draft.Appearance.HairColor)] or HairColorMap.Black
		local boots = BootColorMap[tostring(draft.Appearance.BootStyle)] or C.Electric
		local heightAlpha = math.clamp(((tonumber(draft.HeightCm) or 180) - 165) / 35, 0, 1)
		local weightAlpha = math.clamp(((tonumber(draft.WeightKg) or 75) - 58) / 42, 0, 1)
		local rigHeight = 0.92 + heightAlpha * 0.22
		local rigWidth = 0.92 + weightAlpha * 0.26
		local torso = part("Torso", C.Electric, CFrame.new(0, 1.55 * rigHeight, 0), Vector3.new(1.25 * rigWidth, 1.55 * rigHeight, 0.62))
		torso.Material = Enum.Material.Neon
		part("Head", skin, CFrame.new(0, 2.55 * rigHeight, 0), Vector3.new(0.78, 0.78, 0.78))
		part("Hair", hair, CFrame.new(0, 2.93 * rigHeight, -0.02), Vector3.new(0.86, tostring(draft.Appearance.HairStyle) == "Afro" and 0.42 or 0.25, 0.82))
		part("Left Arm", skin, CFrame.new(-0.92 * rigWidth, 1.55 * rigHeight, 0), Vector3.new(0.42, 1.55 * rigHeight, 0.42))
		part("Right Arm", skin, CFrame.new(0.92 * rigWidth, 1.55 * rigHeight, 0), Vector3.new(0.42, 1.55 * rigHeight, 0.42))
		part("Left Leg", Color3.fromHex("101820"), CFrame.new(-0.34 * rigWidth, 0.52 * rigHeight, 0), Vector3.new(0.46, 1.04 * rigHeight, 0.46))
		part("Right Leg", Color3.fromHex("101820"), CFrame.new(0.34 * rigWidth, 0.52 * rigHeight, 0), Vector3.new(0.46, 1.04 * rigHeight, 0.46))
		part("Left Boot", boots, CFrame.new(-0.34 * rigWidth, 0.02, -0.12), Vector3.new(0.54, 0.16, 0.72))
		part("Right Boot", boots, CFrame.new(0.34 * rigWidth, 0.02, -0.12), Vector3.new(0.54, 0.16, 0.72))
		part("Left Eye", Color3.fromHex("050505"), CFrame.new(-0.16, 2.58 * rigHeight, -0.39), Vector3.new(0.08, 0.08, 0.03))
		part("Right Eye", Color3.fromHex("050505"), CFrame.new(0.16, 2.58 * rigHeight, -0.39), Vector3.new(0.08, 0.08, 0.03))
		local number = text(wrap, tostring(draft.ShirtNumber or 9), UDim2.new(0.5, -24, 0.54, -18), UDim2.fromOffset(48, 36), 22, C.Black, Theme.Fonts.Display)
		number.TextXAlignment = Enum.TextXAlignment.Center
		local meta = text(wrap, string.upper(tostring(draft.ShortName or "Career Pro")) .. "  /  " .. tostring(draft.PrimaryPosition or "ST") .. "  /  65 OVR", UDim2.fromOffset(14, 330), UDim2.new(1, -28, 0, 22), 12, C.White, Theme.Fonts.Strong)
		fit(meta, 7, 12)
		makeButton(wrap, "<", nil, UDim2.fromOffset(16, 364), UDim2.fromOffset(42, 34), function() previewYaw -= 35; render(CareerService.GetHub()) end)
		makeButton(wrap, ">", nil, UDim2.fromOffset(64, 364), UDim2.fromOffset(42, 34), function() previewYaw += 35; render(CareerService.GetHub()) end)
		makeButton(wrap, "-", nil, UDim2.new(1, -108, 0, 364), UDim2.fromOffset(42, 34), function() previewZoom = math.clamp(previewZoom + 0.7, 5, 10); render(CareerService.GetHub()) end)
		makeButton(wrap, "+", nil, UDim2.new(1, -58, 0, 364), UDim2.fromOffset(42, 34), function() previewZoom = math.clamp(previewZoom - 0.7, 5, 10); render(CareerService.GetHub()) end)
	end

	local function renderCreator(hub: any)
		clearOverlay()
		clear()
		local config = hub and hub.Config or {}
		local positions = config.Positions or {"GK", "RB", "CB", "LB", "CDM", "CM", "CAM", "RW", "LW", "ST"}
		local origins = listFromDictionary(config.Origins)
		local archetypes = config.Archetypes or {}
		local slotNumber = selectedSlot
		local slot = hub and hub.Slots and hub.Slots[slotNumber]
		if not slot or slot.Type ~= "Empty" then slotNumber = firstEmptySlot(hub) or selectedSlot end
		local valid, validation = creatorValid()
		creatorStep = math.clamp(math.floor(creatorStep or 1), 1, #CreatorSteps)

		local hero = panel(root, "CreatorHero", UDim2.fromOffset(0, 0), UDim2.new(1, 0, 0, 150), Color3.fromHex("030703"), 0.01)
		gradient(hero, {Color3.fromHex("020402"), Color3.fromHex("164408"), Color3.fromHex("071007")}, 16)
		text(hero, "NEW PLAYER CAREER  /  SLOT " .. tostring(slotNumber), UDim2.fromOffset(26, 24), UDim2.new(1, -52, 0, 18), 10, C.Electric, Theme.Fonts.Strong)
		text(hero, "CREATE YOUR FOOTBALLER", UDim2.fromOffset(24, 48), UDim2.new(0.48, 0, 0, 42), 32, C.White, Theme.Fonts.Display)
		text(hero, "Step " .. tostring(creatorStep) .. " of " .. tostring(#CreatorSteps) .. "  /  " .. CreatorSteps[creatorStep], UDim2.fromOffset(28, 94), UDim2.new(1, -360, 0, 22), 12, C.Silver, Theme.Fonts.Strong)
		makeButton(hero, "Exit", nil, UDim2.new(1, -310, 0, 54), UDim2.fromOffset(118, 40), function() creatorOpen = false; creatorStep = 1; render(CareerService.GetHub()) end)
		makeButton(hero, creatorStep == #CreatorSteps and "Create Career" or "Next", "Primary", UDim2.new(1, -178, 0, 54), UDim2.fromOffset(150, 40), function()
			if creatorStep < #CreatorSteps then
				if creatorStep == 1 and not valid then setStatus(validation); render(hub); return end
				creatorStep += 1
				render(hub)
				return
			end
			if not valid then setStatus(validation); render(hub); return end
			local payload = table.clone(draft)
			payload.Appearance = table.clone(draft.Appearance)
			payload.Slot = slotNumber
			payload.StartingOverall = 65
			payload.OperationId = operationId("create")
			loading = true
			loadingLabel = "CREATING CAREER"
			renderLoading()
			invoke("CreatePlayerCareer", payload, function()
				task.delay(0.45, function()
					loading = false
					creatorOpen = false
					standaloneOpen = true
					render(CareerService.GetHub())
				end)
			end)
		end)
		makeButton(hero, "Back", nil, UDim2.new(1, -442, 0, 54), UDim2.fromOffset(118, 40), function()
			if creatorStep > 1 then creatorStep -= 1 else creatorOpen = false end
			render(CareerService.GetHub())
		end)
		for index, stepName in ipairs(CreatorSteps) do
			local step = Instance.new("Frame")
			step.Name = "Step" .. tostring(index)
			step.BackgroundColor3 = index < creatorStep and C.Electric or index == creatorStep and Color3.fromHex("16391D") or Color3.fromHex("101820")
			step.BackgroundTransparency = index == creatorStep and 0.04 or index < creatorStep and 0 or 0.35
			step.BorderSizePixel = 0
			step.Position = UDim2.new((index - 1) / #CreatorSteps, 8 + (index - 1) * 2, 1, -30)
			step.Size = UDim2.new(1 / #CreatorSteps, -10, 0, 18)
			step.Parent = hero
			corner(step, 5)
			local stepLabel = text(step, string.format("%02d %s", index, stepName), UDim2.fromOffset(5, 0), UDim2.new(1, -10, 1, 0), 7, index < creatorStep and C.Black or C.White, Theme.Fonts.Strong)
			fit(stepLabel, 5, 7)
		end

		local content = panel(root, "CreatorStepContent", UDim2.fromOffset(0, 174), UDim2.new(0.62, -12, 0, 620), Color3.fromHex("071007"), 0.03)
		local preview = drawPreview(root, UDim2.new(0.62, 8, 0, 174), UDim2.new(0.38, -8, 0, 620))
		text(content, string.upper(CreatorSteps[creatorStep]), UDim2.fromOffset(22, 18), UDim2.new(1, -44, 0, 32), 23, C.White, Theme.Fonts.Display)
		text(content, validation, UDim2.fromOffset(24, 52), UDim2.new(1, -48, 0, 20), 10, valid and C.Electric or Color3.fromHex("FFD84A"), Theme.Fonts.Strong)

		if creatorStep == 1 then
			input(content, "First name", "FirstName", UDim2.fromOffset(24, 92), UDim2.new(0.42, -24, 0, 38))
			input(content, "Last name", "LastName", UDim2.new(0.48, 0, 0, 92), UDim2.new(0.42, -24, 0, 38))
			input(content, "Display name", "ShortName", UDim2.fromOffset(24, 160), UDim2.new(0.42, -24, 0, 38))
			input(content, "Shirt name", "ShirtName", UDim2.new(0.48, 0, 0, 160), UDim2.new(0.42, -24, 0, 38))
			input(content, "Commentary name", "CommentaryName", UDim2.fromOffset(24, 228), UDim2.new(0.42, -24, 0, 38))
			input(content, "Preferred number", "ShirtNumber", UDim2.new(0.48, 0, 0, 228), UDim2.new(0.22, -24, 0, 38), true)
			text(content, "Names are saved with the career and should be safe for public display after Roblox filtering is wired server-side.", UDim2.fromOffset(26, 318), UDim2.new(1, -52, 0, 48), 12, C.Silver, Theme.Fonts.Body).TextWrapped = true
		elseif creatorStep == 2 then
			local search = Instance.new("TextBox")
			search.Name = "CountrySearch"
			search.BackgroundColor3 = Color3.fromHex("081116")
			search.BorderSizePixel = 0
			search.ClearTextOnFocus = false
			search.Font = Theme.Fonts.Strong
			search.PlaceholderText = "SEARCH COUNTRY"
			search.PlaceholderColor3 = C.Muted
			search.Position = UDim2.fromOffset(24, 88)
			search.Size = UDim2.new(0.42, -24, 0, 38)
			search.Text = countrySearch
			search.TextColor3 = C.White
			search.TextSize = 12
			search.TextXAlignment = Enum.TextXAlignment.Left
			search.Parent = content
			corner(search, 6); stroke(search, C.Electric, 0.55, 1)
			search.FocusLost:Connect(function() countrySearch = search.Text; render(CareerService.GetHub()) end)
			for index, region in ipairs(RegionFilters) do
				if index <= 10 then choice(content, region, "CountryRegion", region, UDim2.new(0, 24 + ((index - 1) % 5) * 96, 0, 142 + math.floor((index - 1) / 5) * 36), UDim2.fromOffset(86, 28), function() countryRegion = region end) end
			end
			local list = Instance.new("ScrollingFrame")
			list.Name = "CountryBrowser"
			list.BackgroundTransparency = 1
			list.BorderSizePixel = 0
			list.Position = UDim2.fromOffset(24, 224)
			list.Size = UDim2.new(1, -48, 0, 330)
			list.AutomaticCanvasSize = Enum.AutomaticSize.Y
			list.CanvasSize = UDim2.new()
			list.ScrollBarThickness = 4
			list.ScrollBarImageColor3 = C.Electric
			list.Parent = content
			local grid = Instance.new("UIGridLayout")
			grid.CellPadding = UDim2.fromOffset(8, 8)
			grid.CellSize = UDim2.fromOffset(160, 62)
			grid.SortOrder = Enum.SortOrder.LayoutOrder
			grid.Parent = list
			local query = string.lower(countrySearch)
			local shown = 0
			for _, country in ipairs(WorldCupConfig.Countries) do
				local region = countryRegionFor(country)
				if (countryRegion == "All" or countryRegion == region) and (query == "" or string.find(string.lower(country), query, 1, true)) then
					shown += 1
					if shown <= 80 then
						local tile = Instance.new("TextButton")
						tile.Name = "Country_" .. country:gsub("%W", "")
						tile.BackgroundColor3 = draft.Nationality == country and C.Electric or Color3.fromHex("0A1014")
						tile.BackgroundTransparency = draft.Nationality == country and 0 or 0.08
						tile.BorderSizePixel = 0
						tile.Text = ""
						tile.Parent = list
						corner(tile, 7); stroke(tile, draft.Nationality == country and C.Electric or C.Border, 0.35, 1)
						local flag = Instance.new("ImageLabel")
						flag.BackgroundTransparency = 1
						flag.Image = WorldCupConfig.Flag(country)
						flag.Position = UDim2.fromOffset(8, 9)
						flag.Size = UDim2.fromOffset(42, 28)
						flag.Parent = tile
						text(tile, country, UDim2.fromOffset(58, 6), UDim2.new(1, -66, 0, 20), 10, draft.Nationality == country and C.Black or C.White, Theme.Fonts.Strong)
						text(tile, region .. " / Intl eligible", UDim2.fromOffset(58, 30), UDim2.new(1, -66, 0, 16), 8, draft.Nationality == country and C.Black or C.Silver, Theme.Fonts.Body)
						tile.Activated:Connect(function()
							draft.Nationality = country
							applyNationalityDefaults(country)
							render(CareerService.GetHub())
						end)
					end
				end
			end
		elseif creatorStep == 3 then
			local cats = {{"Skin", "skinTone", "Appearance.SkinTone"}, {"Face", "faceShape", "Appearance.FaceShape"}, {"Hair", "hairStyle", "Appearance.HairStyle"}, {"Hair Color", "hairColor", "Appearance.HairColor"}, {"Facial Hair", "facialHair", "Appearance.FacialHair"}, {"Eyebrows", "eyebrowType", "Appearance.BrowStyle"}, {"Boots", nil, "Appearance.BootStyle"}}
			for index, cat in ipairs(cats) do choice(content, cat[1], "AppearanceCategory", cat[1], UDim2.new(0, 24 + (index - 1) * 92, 0, 88), UDim2.fromOffset(82, 30), function() appearanceCategory = cat[1] end) end
			local selectedCat = cats[1]
			for _, cat in ipairs(cats) do if cat[1] == appearanceCategory then selectedCat = cat end end
			local values = selectedCat[2] and sortedAppearanceValues(selectedCat[2]) or BootStyles
			for index, value in ipairs(values) do
				if index <= 24 then choice(content, tostring(value), selectedCat[3], value, UDim2.new(0, 24 + ((index - 1) % 4) * 136, 0, 150 + math.floor((index - 1) / 4) * 42), UDim2.fromOffset(124, 32)) end
			end
		elseif creatorStep == 4 then
			slider(content, "Age", "Age", 16, 34, UDim2.fromOffset(24, 96), UDim2.new(1, -64, 0, 86), ageNotes)
			slider(content, "Height cm", "HeightCm", 165, 200, UDim2.fromOffset(24, 202), UDim2.new(1, -64, 0, 86), heightNotes)
			slider(content, "Weight kg", "WeightKg", 58, 100, UDim2.fromOffset(24, 308), UDim2.new(1, -64, 0, 86), weightNotes)
			for index, build in ipairs(config.Builds or {"Lean","Balanced","Powerful","Compact","Tall"}) do choice(content, build, "BodyBuild", build, UDim2.new(0, 24 + (index - 1) * 112, 0, 444), UDim2.fromOffset(100, 34)) end
			local bodyNote = text(content, "The creator keeps you at 65 OVR, but body choices reshape the attribute spread: age, height and weight push pace, acceleration, strength, stamina, aerial reach, control and composure in different directions.", UDim2.fromOffset(26, 500), UDim2.new(1, -52, 0, 74), 13, C.Silver, Theme.Fonts.Body)
			bodyNote.TextWrapped = true
		elseif creatorStep == 5 then
			local pitch = panel(content, "PositionPitch", UDim2.fromOffset(28, 96), UDim2.fromOffset(420, 430), Color3.fromHex("072411"), 0.02)
			stroke(pitch, C.White, 0.65, 1)
			local spots = {GK={0.5,0.9}, CB={0.5,0.72}, RB={0.78,0.7}, LB={0.22,0.7}, RWB={0.84,0.56}, LWB={0.16,0.56}, CDM={0.5,0.55}, CM={0.5,0.43}, CAM={0.5,0.31}, RM={0.78,0.39}, LM={0.22,0.39}, RW={0.8,0.18}, LW={0.2,0.18}, CF={0.5,0.2}, ST={0.5,0.1}}
			for _, positionValue in ipairs(positions) do
				local spot = spots[positionValue] or {0.5,0.5}
				choice(pitch, positionValue, "PrimaryPosition", positionValue, UDim2.fromScale(spot[1] - 0.055, spot[2] - 0.035), UDim2.fromOffset(46, 28), function()
					draft.ArchetypeId = defaultArchetype(archetypes, draft.PrimaryPosition)
					draft.SecondaryPosition = (PositionSecondary[draft.PrimaryPosition] or {})[1]
					draft.ShirtNumber = draft.PrimaryPosition == "GK" and 1 or draft.PrimaryPosition == "ST" and 9 or draft.PrimaryPosition == "CM" and 8 or tonumber(draft.ShirtNumber) or 9
				end)
			end
			text(content, "SECONDARY POSITION", UDim2.fromOffset(486, 96), UDim2.fromOffset(260, 18), 9, C.Electric, Theme.Fonts.Strong)
			for index, secondary in ipairs(PositionSecondary[draft.PrimaryPosition] or {}) do choice(content, secondary, "SecondaryPosition", secondary, UDim2.fromOffset(486, 126 + (index - 1) * 42), UDim2.fromOffset(92, 32)) end
			text(content, "65 OVR stays locked. Position changes reshape the starting attribute distribution and manager expectations.", UDim2.fromOffset(486, 310), UDim2.new(1, -510, 0, 70), 12, C.Silver, Theme.Fonts.Body).TextWrapped = true
		elseif creatorStep == 6 then
			local visibleIndex = 0
			for _, archetype in archetypes do
				if archetypeEligible(archetype, draft.PrimaryPosition) then
					visibleIndex += 1
					local card = panel(content, "Style" .. tostring(visibleIndex), UDim2.new(((visibleIndex - 1) % 2) * 0.5, 24 + ((visibleIndex - 1) % 2) * 8, 0, 92 + math.floor((visibleIndex - 1) / 2) * 120), UDim2.new(0.5, -40, 0, 104), draft.ArchetypeId == archetype.Id and Color3.fromHex("16391D") or Color3.fromHex("0A1014"), 0.05)
					text(card, tostring(archetype.Name or archetype.Id), UDim2.fromOffset(14, 10), UDim2.new(1, -28, 0, 20), 13, C.White, Theme.Fonts.Display)
					text(card, table.concat(archetype.Strengths or {}, " / "), UDim2.fromOffset(14, 36), UDim2.new(1, -28, 0, 18), 9, C.Electric, Theme.Fonts.Strong)
					text(card, "Training: " .. tostring(archetype.Branches and archetype.Branches[1] or "Role mastery"), UDim2.fromOffset(14, 58), UDim2.new(1, -28, 0, 16), 9, C.Silver, Theme.Fonts.Body)
					makeButton(card, draft.ArchetypeId == archetype.Id and "Selected" or "Select", draft.ArchetypeId == archetype.Id and "Primary" or nil, UDim2.new(1, -104, 1, -36), UDim2.fromOffset(88, 28), function() draft.ArchetypeId = archetype.Id; render(CareerService.GetHub()) end)
				end
			end
		elseif creatorStep == 7 then
			for index, tone in ipairs(config.PersonalityTones or {"Team First","Calm","Ambitious","Honest","Defiant"}) do
				choice(content, tone, "PersonalityTone", tone, UDim2.new(0, 24 + ((index - 1) % 3) * 170, 0, 100 + math.floor((index - 1) / 3) * 56), UDim2.fromOffset(154, 40))
			end
			text(content, "A journalist asks what you expect from your first season. Your answer seeds professionalism, confidence, ambition and media style.", UDim2.fromOffset(26, 240), UDim2.new(1, -52, 0, 56), 13, C.Silver, Theme.Fonts.Body).TextWrapped = true
			for index, celebration in ipairs(Celebrations) do if index <= 6 then choice(content, celebration, "Celebration", celebration, UDim2.new(0, 24 + ((index - 1) % 3) * 170, 0, 326 + math.floor((index - 1) / 3) * 48), UDim2.fromOffset(154, 34)) end end
		elseif creatorStep == 8 then
			for index, origin in ipairs(origins) do
				if index <= 7 then
					local card = panel(content, "Origin" .. tostring(index), UDim2.new(((index - 1) % 2) * 0.5, 24 + ((index - 1) % 2) * 8, 0, 94 + math.floor((index - 1) / 2) * 92), UDim2.new(0.5, -40, 0, 76), draft.OriginId == origin.Id and Color3.fromHex("16391D") or Color3.fromHex("0A1014"), 0.05)
					text(card, tostring(origin.Name or origin.Id), UDim2.fromOffset(14, 8), UDim2.new(1, -120, 0, 20), 13, C.White, Theme.Fonts.Display)
					text(card, tostring(origin.Role or "Prospect") .. " / Trust " .. tostring(origin.Trust or 34) .. " / Pressure story", UDim2.fromOffset(14, 34), UDim2.new(1, -28, 0, 16), 9, C.Silver, Theme.Fonts.Body)
					makeButton(card, draft.OriginId == origin.Id and "Selected" or "Select", draft.OriginId == origin.Id and "Primary" or nil, UDim2.new(1, -100, 0, 20), UDim2.fromOffset(84, 30), function()
						draft.OriginId = origin.Id
						if tostring(origin.Id) == "keepers_road" then draft.PrimaryPosition = "GK"; draft.ArchetypeId = defaultArchetype(archetypes, "GK"); draft.CameraPreference = "Goalkeeper Pro" end
						render(CareerService.GetHub())
					end)
				end
			end
		else
			local flag = Instance.new("ImageLabel")
			flag.BackgroundTransparency = 1
			flag.Image = WorldCupConfig.Flag(tostring(draft.Nationality))
			flag.Position = UDim2.fromOffset(26, 96)
			flag.Size = UDim2.fromOffset(86, 58)
			flag.Parent = content
			text(content, string.upper(tostring(draft.ShortName)), UDim2.fromOffset(132, 92), UDim2.new(1, -156, 0, 36), 28, C.White, Theme.Fonts.Display)
			local summary = {
				"Shirt: " .. tostring(draft.ShirtName) .. "  #" .. tostring(draft.ShirtNumber),
				"Nationality: " .. tostring(draft.Nationality),
				"Age/Body: " .. tostring(draft.Age) .. " / " .. tostring(draft.HeightCm) .. "cm / " .. tostring(draft.WeightKg) .. "kg / " .. tostring(draft.BodyBuild),
				"Position: " .. tostring(draft.PrimaryPosition) .. " / Secondary: " .. tostring(draft.SecondaryPosition or "None"),
				"Style: " .. tostring(draft.ArchetypeId) .. " / Personality: " .. tostring(draft.PersonalityTone),
				"Origin: " .. tostring(draft.OriginId) .. " / Overall: 65",
			}
			for index, line in ipairs(summary) do text(content, line, UDim2.fromOffset(28, 180 + (index - 1) * 34), UDim2.new(1, -56, 0, 22), 13, C.Silver, Theme.Fonts.Strong) end
		end
	end

	local function renderLauncher(hub: any)
		clearOverlay()
		clear()
		local hero = panel(root, "LauncherHero", UDim2.fromOffset(0, 0), UDim2.new(1, 0, 0, 238), Color3.fromHex("030703"), 0.01)
		gradient(hero, {Color3.fromHex("020402"), Color3.fromHex("174A08"), Color3.fromHex("071007")}, 10)
		text(hero, "PLAYER CAREER", UDim2.fromOffset(28, 32), UDim2.new(1, -56, 0, 18), 10, C.Electric, Theme.Fonts.Strong)
		text(hero, "CHOOSE A CAREER SLOT", UDim2.fromOffset(26, 58), UDim2.new(1, -56, 0, 58), 42, C.White, Theme.Fonts.Display)
		text(hero, "Start a new footballer or load one of your three saved careers. Once loaded, Career opens as its own complete Voltra interface.", UDim2.fromOffset(28, 126), UDim2.new(1, -340, 0, 48), 13, C.Silver, Theme.Fonts.Body).TextWrapped = true
		makeButton(hero, "Start New", "Primary", UDim2.new(1, -340, 0, 74), UDim2.fromOffset(146, 42), function()
			selectedSlot = firstEmptySlot(hub) or selectedSlot
			creatorOpen = true
			render(hub)
		end)
		makeButton(hero, "Refresh", nil, UDim2.new(1, -180, 0, 74), UDim2.fromOffset(132, 42), function()
			invoke("GetCareerHub", {}, function(response) render(response.Data or CareerService.GetHub()) end)
		end)
		text(hero, statusText, UDim2.new(1, -340, 0, 130), UDim2.fromOffset(300, 18), 9, C.Muted, Theme.Fonts.Strong)

		local slots = hub and hub.Slots or {{Slot = 1, Type = "Empty"}, {Slot = 2, Type = "Empty"}, {Slot = 3, Type = "Empty"}}
		for index = 1, 3 do
			local slot = slots[index] or {Slot = index, Type = "Empty"}
			local selected = selectedSlot == index
			local card = panel(root, "Slot" .. tostring(index), UDim2.new((index - 1) / 3, (index - 1) * 10, 0, 270), UDim2.new(1 / 3, -14, 0, 250), selected and Color3.fromHex("102006") or Color3.fromHex("071007"), selected and 0.01 or 0.04)
			stroke(card, selected and C.Electric or C.Border, selected and 0.08 or 0.44, selected and 2 or 1)
			text(card, "SLOT " .. tostring(index), UDim2.fromOffset(18, 16), UDim2.new(1, -36, 0, 18), 9, selected and C.Electric or C.Muted, Theme.Fonts.Strong)
			if slot.Type == "Player" then
				text(card, string.upper(tostring(slot.Name or "PLAYER CAREER")), UDim2.fromOffset(18, 48), UDim2.new(1, -36, 0, 34), 22, C.White, Theme.Fonts.Display)
				text(card, tostring(slot.Club or "Voltra Academy") .. " / " .. tostring(slot.Position or "ST") .. " / " .. tostring(slot.Season or "2026/27"), UDim2.fromOffset(20, 88), UDim2.new(1, -40, 0, 20), 11, C.Silver, Theme.Fonts.Strong)
				smallMetric(card, "OVR", tostring(slot.Overall or 65), UDim2.fromOffset(18, 124), C.Electric)
				smallMetric(card, "ROLE", tostring(slot.ClubState and slot.ClubState.SquadRole or "Prospect"), UDim2.fromOffset(154, 124), nil)
				local fixture = nextFixtureFor(slot)
				text(card, "DATE  " .. prettyDate(slot.Calendar and slot.Calendar.CurrentDate or "2026-07-01"), UDim2.fromOffset(292, 126), UDim2.new(1, -312, 0, 18), 9, C.Muted, Theme.Fonts.Strong)
				text(card, "NEXT  " .. tostring(fixture.Opponent or fixture.Away or "TBD"), UDim2.fromOffset(292, 148), UDim2.new(1, -312, 0, 18), 9, C.Silver, Theme.Fonts.Strong)
				text(card, "FORM  " .. tostring(math.floor(tonumber(slot.Condition and slot.Condition.Form) or 50)) .. " / " .. lastPlayedText(slot), UDim2.fromOffset(292, 170), UDim2.new(1, -312, 0, 18), 9, C.Electric, Theme.Fonts.Strong)
			else
				text(card, "EMPTY SAVE", UDim2.fromOffset(18, 52), UDim2.new(1, -36, 0, 34), 24, C.White, Theme.Fonts.Display)
				text(card, "Create a 65 OVR player career.", UDim2.fromOffset(20, 96), UDim2.new(1, -40, 0, 22), 12, C.Silver, Theme.Fonts.Body)
				smallMetric(card, "TYPE", "NEW", UDim2.fromOffset(18, 124), C.Electric)
			end
			makeButton(card, selected and "Selected" or "Select", selected and "Primary" or nil, UDim2.fromOffset(18, 196), UDim2.fromOffset(100, 36), function()
				selectedSlot = index
				render(hub)
			end)
		end

		local actions = panel(root, "SlotActions", UDim2.fromOffset(0, 548), UDim2.new(1, 0, 0, 108), Color3.fromHex("071007"), 0.03)
		local selected = slots[selectedSlot] or {Slot = selectedSlot, Type = "Empty"}
		text(actions, "SELECTED SLOT " .. tostring(selectedSlot), UDim2.fromOffset(18, 16), UDim2.new(1, -36, 0, 18), 9, C.Electric, Theme.Fonts.Strong)
		text(actions, selected.Type == "Player" and "Load or delete this career save." or "This slot is empty. Start a new player career here.", UDim2.fromOffset(18, 42), UDim2.new(1, -360, 0, 24), 14, C.White, Theme.Fonts.Display)
		makeButton(actions, selected.Type == "Player" and "Load" or "Start New", "Primary", UDim2.new(1, -322, 0, 32), UDim2.fromOffset(138, 40), function()
			if selected.Type == "Player" then
				loading = true
				loadingLabel = "LOADING SLOT " .. tostring(selectedSlot)
				renderLoading()
				invoke("SelectCareer", {Slot = selectedSlot}, function()
					task.delay(0.45, function()
						loading = false
						standaloneOpen = true
						render(CareerService.GetHub())
					end)
				end)
			else
				creatorOpen = true
				render(hub)
			end
		end)
		makeButton(actions, "Delete", nil, UDim2.new(1, -174, 0, 32), UDim2.fromOffset(132, 40), function()
			if selected.Type ~= "Player" then setStatus("Slot is already empty"); render(hub); return end
			confirmDeleteSlot = selectedSlot
			render(hub)
		end)
		makeButton(actions, "Slot Details", nil, UDim2.new(1, -470, 0, 32), UDim2.fromOffset(138, 40), function()
			setStatus(selected.Type == "Player" and ("Slot " .. tostring(selectedSlot) .. " details selected") or "Empty slot")
			render(hub)
		end)
		if confirmDeleteSlot ~= nil then
			local selectedDelete = slots[confirmDeleteSlot] or selected
			local modalShade = Instance.new("Frame")
			modalShade.Name = "DeleteShade"
			modalShade.BackgroundColor3 = C.Black
			modalShade.BackgroundTransparency = 0.22
			modalShade.BorderSizePixel = 0
			modalShade.Position = UDim2.fromOffset(0, 0)
			modalShade.Size = UDim2.new(1, 0, 0, 760)
			modalShade.ZIndex = 40
			modalShade.Parent = root
			local modal = panel(modalShade, "DeleteConfirm", UDim2.new(0.5, -230, 0, 250), UDim2.fromOffset(460, 210), Color3.fromHex("090E12"), 0)
			modal.ZIndex = 41
			text(modal, "DELETE CAREER", UDim2.fromOffset(22, 22), UDim2.new(1, -44, 0, 28), 22, C.White, Theme.Fonts.Display)
			local warning = text(modal, "Delete " .. tostring(selectedDelete.Name or "this player career") .. "? This career cannot be recovered.", UDim2.fromOffset(24, 66), UDim2.new(1, -48, 0, 54), 13, C.Silver, Theme.Fonts.Body)
			warning.TextWrapped = true
			makeButton(modal, "Cancel", nil, UDim2.fromOffset(24, 144), UDim2.fromOffset(128, 40), function() confirmDeleteSlot = nil; render(hub) end)
			makeButton(modal, "Delete Forever", "Primary", UDim2.new(1, -190, 0, 144), UDim2.fromOffset(166, 40), function()
				loading = true
				loadingLabel = "DELETING SLOT " .. tostring(confirmDeleteSlot)
				local deleteSlot = confirmDeleteSlot
				confirmDeleteSlot = nil
				renderLoading()
				invoke("DeleteCareer", {Slot = deleteSlot}, function()
					task.delay(0.25, function()
						loading = false
						standaloneOpen = false
						render(CareerService.GetHub())
					end)
				end)
			end)
		end
	end

	local function activity(parent: Instance, order: number, title: string, meta: string, done: boolean?)
		local row = panel(parent, "Activity" .. tostring(order), UDim2.fromOffset(0, 0), UDim2.new(1, 0, 0, 54), done and Color3.fromHex("102407") or Color3.fromHex("0A0F14"), done and 0.02 or 0.06)
		row.LayoutOrder = order
		text(row, done and "DONE" or "TASK", UDim2.fromOffset(14, 8), UDim2.fromOffset(58, 14), 8, done and C.Electric or C.Muted, Theme.Fonts.Strong)
		text(row, title, UDim2.fromOffset(78, 8), UDim2.new(1, -96, 0, 20), 13, C.White, Theme.Fonts.Strong)
		text(row, meta, UDim2.fromOffset(78, 30), UDim2.new(1, -96, 0, 16), 10, C.Silver, Theme.Fonts.Body)
	end

	local function renderStandalone(hub: any, active: any)
		clear()
		clearOverlay()
		scroll.CanvasPosition = Vector2.new(0, 0)
		careerOverlay = Instance.new("Frame")
		careerOverlay.Name = "PlayerCareerExperience"
		careerOverlay.BackgroundColor3 = Color3.fromHex("05090C")
		careerOverlay.BorderSizePixel = 0
		careerOverlay.Position = UDim2.fromOffset(0, 0)
		careerOverlay.Size = UDim2.fromScale(1, 1)
		careerOverlay.ZIndex = 600
		careerOverlay.Active = true
		careerOverlay.Parent = appRoot()
		local app = panel(careerOverlay, "StandaloneCareer", UDim2.fromOffset(0, 0), UDim2.new(1, 0, 1, 0), Color3.fromHex("071016"), 0)
		app.ZIndex = 601
		app.ClipsDescendants = true
		gradient(app, {Color3.fromHex("08151A"), Color3.fromHex("103828"), Color3.fromHex("1B1714")}, 0)
		for index = 1, 16 do
			local ray = Instance.new("Frame")
			ray.Name = "CareerRay"
			ray.BackgroundColor3 = index % 3 == 0 and Color3.fromHex("3EF4FF") or C.Electric
			ray.BackgroundTransparency = 0.78
			ray.BorderSizePixel = 0
			ray.Position = UDim2.fromScale((index * 0.087) % 1, 0.08 + (index % 4) * 0.14)
			ray.Rotation = -28
			ray.Size = UDim2.fromOffset(3, 360)
			ray.Parent = app
		end

		local fixture = nextFixtureFor(active)
		local currentDate = active.Calendar and active.Calendar.CurrentDate or "2026-07-01"
		local days = daysBetween(currentDate, fixture.Date)
		local top = Instance.new("Frame")
		top.Name = "CareerTopNav"
		top.BackgroundTransparency = 1
		top.Position = UDim2.fromOffset(24, 18)
		top.Size = UDim2.new(1, -48, 0, 58)
		top.Parent = app
		local logo = panel(top, "Logo", UDim2.fromOffset(0, 0), UDim2.fromOffset(54, 54), C.Black, 0.02)
		stroke(logo, C.White, 0.08, 2)
		text(logo, "PC", UDim2.fromScale(0, 0), UDim2.fromScale(1, 1), 18, C.White, Theme.Fonts.Display).TextXAlignment = Enum.TextXAlignment.Center
		text(top, "Home", UDim2.fromOffset(78, 0), UDim2.fromOffset(92, 52), 21, C.White, Theme.Fonts.Display)
		local nav = {"Central", "Agent", "My Pro", "Season"}
		for index, label in ipairs(nav) do
			local tab = Instance.new("TextButton")
			tab.Name = label:gsub("%W", "") .. "Tab"
			tab.BackgroundColor3 = activeCareerTab == label and C.Electric or Color3.fromHex("0A1014")
			tab.BackgroundTransparency = activeCareerTab == label and 0 or 0.22
			tab.BorderSizePixel = 0
			tab.Font = Theme.Fonts.Strong
			tab.Position = UDim2.fromOffset(188 + (index - 1) * 108, 8)
			tab.Size = UDim2.fromOffset(96, 36)
			tab.Text = string.upper(label)
			tab.TextColor3 = activeCareerTab == label and C.Black or C.White
			tab.TextSize = 11
			tab.Parent = top
			corner(tab, 8)
			stroke(tab, activeCareerTab == label and C.Electric or C.Border, activeCareerTab == label and 0.04 or 0.42, 1)
			tab.Activated:Connect(function()
				activeCareerTab = label
				render(CareerService.GetHub())
			end)
		end
		local role = panel(top, "Role", UDim2.new(1, -260, 0, 4), UDim2.fromOffset(176, 44), Color3.fromHex("111111"), 0.04)
		text(role, tostring(active.ClubState and active.ClubState.SquadRole or "Substitute"), UDim2.fromOffset(14, 0), UDim2.new(1, -56, 1, 0), 12, C.White, Theme.Fonts.Strong)
		local ovr = panel(top, "Ovr", UDim2.new(1, -70, 0, 0), UDim2.fromOffset(54, 54), C.Black, 0.02)
		text(ovr, tostring(active.Overall or 65), UDim2.fromScale(0, 0), UDim2.fromScale(1, 1), 18, C.White, Theme.Fonts.Display).TextXAlignment = Enum.TextXAlignment.Center
		makeButton(top, "Exit", nil, UDim2.new(1, -336, 0, 8), UDim2.fromOffset(62, 34), function()
			standaloneOpen = false
			activeCareerTab = "Central"
			clearOverlay()
			render(CareerService.GetHub())
		end)

		local function metric(parent: Instance, labelText: string, valueText: string, x: number)
			local metricCard = panel(parent, labelText .. "Metric", UDim2.fromOffset(x, 0), UDim2.fromOffset(116, 46), Color3.fromHex("0A1014"), 0.08)
			text(metricCard, string.upper(labelText), UDim2.fromOffset(12, 7), UDim2.new(1, -24, 0, 12), 7, C.Muted, Theme.Fonts.Strong)
			text(metricCard, valueText, UDim2.fromOffset(12, 21), UDim2.new(1, -24, 0, 18), 14, C.White, Theme.Fonts.Display)
		end
		metric(top, "Club", tostring(active.Club or "Voltra Academy"), 720)
		metric(top, "Status", tostring(active.ClubState and active.ClubState.SquadRole or "Prospect"), 842)

		if activeCareerTab ~= "Central" then
			local content = panel(app, activeCareerTab:gsub("%W", "") .. "Content", UDim2.fromOffset(72, 116), UDim2.new(1, -144, 1, -160), Color3.fromHex("071016"), 0.03)
			text(content, string.upper(activeCareerTab), UDim2.fromOffset(26, 24), UDim2.new(1, -52, 0, 36), 28, C.White, Theme.Fonts.Display)
			if activeCareerTab == "Agent" then
				local agent = active.Agent or {}
				text(content, "AGENT TRUST  " .. tostring(math.floor(tonumber(active.Relationships and active.Relationships.Agent) or 50)) .. "%", UDim2.fromOffset(28, 78), UDim2.new(1, -56, 0, 22), 13, Color3.fromHex("3EF4FF"), Theme.Fonts.Strong)
				local topics = {"Discuss playing time", "Explore loan path", "Stay and fight for position", "Reduce transfer noise", "Build market exposure"}
				for index, topic in ipairs(topics) do
					local row = panel(content, "AgentTopic" .. tostring(index), UDim2.fromOffset(28, 118 + (index - 1) * 58), UDim2.new(0.48, -40, 0, 48), Color3.fromHex("0A1014"), 0.05)
					text(row, topic, UDim2.fromOffset(16, 6), UDim2.new(1, -32, 0, 18), 13, C.White, Theme.Fonts.Strong)
					text(row, index <= 2 and "Depends on form, age, role and club needs." or "Changes public strategy without instant offers.", UDim2.fromOffset(16, 26), UDim2.new(1, -32, 0, 14), 9, C.Silver, Theme.Fonts.Body)
				end
				local interest = panel(content, "MarketInterest", UDim2.new(0.54, 0, 0, 118), UDim2.new(0.42, 0, 0, 240), Color3.fromHex("081116"), 0.02)
				text(interest, "MARKET WATCH", UDim2.fromOffset(18, 16), UDim2.new(1, -36, 0, 18), 10, C.Electric, Theme.Fonts.Strong)
				text(interest, "No perfect offer appears instantly. Clubs are monitoring minutes, role fit, reputation and current form.", UDim2.fromOffset(18, 48), UDim2.new(1, -36, 0, 74), 14, C.White, Theme.Fonts.Body).TextWrapped = true
				makeButton(interest, "Request Loan", nil, UDim2.fromOffset(18, 150), UDim2.fromOffset(140, 38), function()
					invoke("RequestLoan", {CareerId = active.CareerId, Slot = active.Slot, OperationId = operationId("loan")}, function() render(CareerService.GetHub()) end)
				end)
				makeButton(interest, "Explore Transfer", "Primary", UDim2.fromOffset(176, 150), UDim2.fromOffset(154, 38), function()
					invoke("RequestTransfer", {CareerId = active.CareerId, Slot = active.Slot, OperationId = operationId("transfer")}, function() render(CareerService.GetHub()) end)
				end)
			elseif activeCareerTab == "My Pro" then
				local dev = active.Development or {}
				local attrs = dev.Attributes or {}
				local identity = active.Identity or {}
				local condition = active.Condition or {}
				local relationships = active.Relationships or {}
				text(content, tostring(active.Name or "Player") .. "  /  #" .. tostring(identity.ShirtNumber or 9) .. "  /  " .. tostring(active.Position or "ST"), UDim2.fromOffset(28, 78), UDim2.new(1, -56, 0, 24), 15, C.Silver, Theme.Fonts.Strong)
				local overview = panel(content, "ProOverview", UDim2.fromOffset(28, 112), UDim2.new(0.34, -20, 0, 154), Color3.fromHex("081116"), 0.02)
				text(overview, "OVERVIEW", UDim2.fromOffset(14, 12), UDim2.new(1, -28, 0, 16), 9, C.Electric, Theme.Fonts.Strong)
				text(overview, tostring(identity.Nationality or "England") .. " / " .. tostring(identity.HeightCm or 180) .. "cm / " .. tostring(identity.WeightKg or 75) .. "kg", UDim2.fromOffset(14, 36), UDim2.new(1, -28, 0, 18), 11, C.White, Theme.Fonts.Strong)
				text(overview, "Form " .. tostring(math.floor(tonumber(condition.Form) or 50)) .. "  Confidence " .. tostring(math.floor(tonumber(condition.Confidence or condition.Morale) or 60)), UDim2.fromOffset(14, 62), UDim2.new(1, -28, 0, 18), 10, C.Silver, Theme.Fonts.Body)
				text(overview, "Fitness " .. tostring(math.floor(tonumber(condition.Fitness) or 90)) .. "  Sharpness " .. tostring(math.floor(tonumber(condition.Sharpness) or 58)), UDim2.fromOffset(14, 86), UDim2.new(1, -28, 0, 18), 10, C.Silver, Theme.Fonts.Body)
				text(overview, "Manager Trust " .. tostring(math.floor(tonumber(relationships.Manager) or 40)), UDim2.fromOffset(14, 110), UDim2.new(1, -28, 0, 18), 10, C.Electric, Theme.Fonts.Strong)
				local training = active.World and active.World.Training or {}
				local trainingCard = panel(content, "TrainingHub", UDim2.new(0.36, 8, 0, 112), UDim2.new(0.60, -24, 0, 154), Color3.fromHex("081116"), 0.02)
				text(trainingCard, "TRAINING HUB", UDim2.fromOffset(14, 12), UDim2.new(1, -28, 0, 16), 9, Color3.fromHex("3EF4FF"), Theme.Fonts.Strong)
				local sessions = training.Sessions or {}
				for index, session in ipairs(sessions) do
					if index > 3 then break end
					makeButton(trainingCard, tostring(session.Title or session.Id), selectedTraining == session.Id and "Primary" or nil, UDim2.fromOffset(14 + (index - 1) * 172, 42), UDim2.fromOffset(160, 34), function()
						selectedTraining = tostring(session.Id)
						render(CareerService.GetHub())
					end)
				end
				for index, intensity in ipairs({"Recovery", "Light", "Normal", "Intense"}) do
					makeButton(trainingCard, intensity, trainingIntensity == intensity and "Primary" or nil, UDim2.fromOffset(14 + (index - 1) * 92, 92), UDim2.fromOffset(82, 32), function()
						trainingIntensity = intensity
						render(CareerService.GetHub())
					end)
				end
				makeButton(trainingCard, "Run Session", "Primary", UDim2.new(1, -136, 0, 92), UDim2.fromOffset(118, 34), function()
					invoke("SimulateCareerTraining", {CareerId = active.CareerId, Slot = active.Slot, SessionId = selectedTraining, Intensity = trainingIntensity, OperationId = operationId("training")}, function()
						render(CareerService.GetHub())
					end)
				end)
				local groups = {{"Running", "Pace", "Acceleration", "Stamina"}, {"Shooting", "Finishing", "ShotPower", "Composure"}, {"Passing", "ShortPassing", "LongPassing", "Vision"}, {"Defending", "DefensiveAwareness", "Tackling", "Positioning"}, {"Physical", "Strength", "Aerial", "Balance"}}
				for index, groupInfo in ipairs(groups) do
					local card = panel(content, "AttributeGroup" .. tostring(index), UDim2.new(((index - 1) % 3) / 3, 28 + ((index - 1) % 3) * 8, 0, 292 + math.floor((index - 1) / 3) * 148), UDim2.new(1 / 3, -40, 0, 124), Color3.fromHex("0A1014"), 0.05)
					text(card, string.upper(groupInfo[1]), UDim2.fromOffset(14, 12), UDim2.new(1, -28, 0, 18), 11, C.Electric, Theme.Fonts.Strong)
					for rowIndex = 2, #groupInfo do
						local key = groupInfo[rowIndex]
						text(card, key, UDim2.fromOffset(14, 18 + rowIndex * 22), UDim2.new(1, -72, 0, 16), 10, C.Silver, Theme.Fonts.Body)
						text(card, tostring(math.floor(tonumber(attrs[key]) or 65)), UDim2.new(1, -50, 0, 18 + rowIndex * 22), UDim2.fromOffset(36, 16), 12, C.White, Theme.Fonts.Display).TextXAlignment = Enum.TextXAlignment.Right
					end
				end
				local relationshipCard = panel(content, "Relationships", UDim2.new(0.68, 8, 0, 440), UDim2.new(0.28, -24, 0, 132), Color3.fromHex("081116"), 0.02)
				text(relationshipCard, "RELATIONSHIPS", UDim2.fromOffset(14, 12), UDim2.new(1, -28, 0, 16), 9, C.Electric, Theme.Fonts.Strong)
				text(relationshipCard, "Manager  " .. tostring(math.floor(tonumber(relationships.Manager) or 40)), UDim2.fromOffset(14, 38), UDim2.new(1, -28, 0, 18), 10, C.White, Theme.Fonts.Strong)
				text(relationshipCard, "Teammates  " .. tostring(math.floor(tonumber(relationships.CloseTeammate) or 45)), UDim2.fromOffset(14, 62), UDim2.new(1, -28, 0, 18), 10, C.White, Theme.Fonts.Strong)
				text(relationshipCard, "Agent  " .. tostring(math.floor(tonumber(relationships.Agent) or 50)), UDim2.fromOffset(14, 86), UDim2.new(1, -28, 0, 18), 10, C.White, Theme.Fonts.Strong)
			elseif activeCareerTab == "Season" then
				local fixtures = active.Calendar and active.Calendar.Fixtures or {}
				local current = tostring(active.Calendar and active.Calendar.CurrentDate or "2026-07-01")
				local cy, cm = string.match(current, "^(%d%d%d%d)%-(%d%d)")
				local year, month = tonumber(cy) or 2026, tonumber(cm) or 7
				local firstStamp = os.time({year = year, month = month, day = 1, hour = 12})
				local firstWeekday = tonumber(os.date("!%w", firstStamp)) or 0
				local daysInMonth = tonumber(os.date("!%d", os.time({year = year, month = month + 1, day = 0, hour = 12}))) or 30
				selectedCalendarDate = selectedCalendarDate ~= "" and selectedCalendarDate or current
				local detailFixture = nil
				for _, fixtureItem in ipairs(fixtures) do if tostring(fixtureItem.Date) == selectedCalendarDate then detailFixture = fixtureItem break end end
				local detail = panel(content, "CalendarDetail", UDim2.fromOffset(28, 84), UDim2.new(0.28, -20, 0, 420), Color3.fromHex("081116"), 0.02)
				text(detail, "SELECTED DAY", UDim2.fromOffset(16, 14), UDim2.new(1, -32, 0, 16), 9, C.Electric, Theme.Fonts.Strong)
				text(detail, prettyDate(selectedCalendarDate), UDim2.fromOffset(16, 38), UDim2.new(1, -32, 0, 30), 20, C.White, Theme.Fonts.Display)
				local dayType = detailFixture and "MATCH DAY" or selectedCalendarDate == current and "CURRENT DAY" or "TRAINING / RECOVERY"
				text(detail, dayType, UDim2.fromOffset(18, 82), UDim2.new(1, -36, 0, 20), 12, Color3.fromHex("3EF4FF"), Theme.Fonts.Strong)
				local detailBody = detailFixture and (tostring(detailFixture.Competition or "League") .. "\n" .. tostring(detailFixture.Home or "Home") .. " vs " .. tostring(detailFixture.Away or "Away") .. "\nKickoff " .. tostring(detailFixture.Kickoff or "7:00 PM")) or "Planned training, recovery and career activities. Future story outcomes stay hidden until they trigger."
				local detailText = text(detail, detailBody, UDim2.fromOffset(18, 118), UDim2.new(1, -36, 0, 100), 12, C.Silver, Theme.Fonts.Body)
				detailText.TextWrapped = true
				makeButton(detail, "Current Date", nil, UDim2.fromOffset(18, 250), UDim2.fromOffset(132, 34), function() selectedCalendarDate = current; render(CareerService.GetHub()) end)
				makeButton(detail, "Next Event", "Primary", UDim2.fromOffset(18, 296), UDim2.fromOffset(132, 34), function()
					invoke("AdvanceToImportantEvent", {CareerId = active.CareerId, Slot = active.Slot, OperationId = operationId("event")}, function() render(CareerService.GetHub()) end)
				end)
				for index, filterName in ipairs({"All", "Matches", "Training", "Activities", "Agent", "Story"}) do
					makeButton(content, filterName, selectedCalendarFilter == filterName and "Primary" or nil, UDim2.new(0.32, 16 + (index - 1) * 84, 0, 88), UDim2.fromOffset(76, 30), function()
						selectedCalendarFilter = filterName
						render(CareerService.GetHub())
					end)
				end
				local gridFrame = panel(content, "CalendarGrid", UDim2.new(0.32, 12, 0, 128), UDim2.new(0.39, 0, 0, 376), Color3.fromHex("071016"), 0.02)
				text(gridFrame, string.upper(os.date("!%B %Y", firstStamp)), UDim2.fromOffset(16, 10), UDim2.new(1, -32, 0, 22), 16, C.White, Theme.Fonts.Display)
				local weekDays = {"S", "M", "T", "W", "T", "F", "S"}
				for index, wd in ipairs(weekDays) do text(gridFrame, wd, UDim2.new((index - 1) / 7, 6, 0, 42), UDim2.new(1 / 7, -8, 0, 16), 9, C.Muted, Theme.Fonts.Strong).TextXAlignment = Enum.TextXAlignment.Center end
				for cell = 1, 42 do
					local day = cell - firstWeekday
					local inMonth = day >= 1 and day <= daysInMonth
					local dateText = string.format("%04d-%02d-%02d", year, month, math.clamp(day, 1, 31))
					local hasFixture = false
					for _, fixtureItem in ipairs(fixtures) do if tostring(fixtureItem.Date) == dateText then hasFixture = true break end end
					local cellButton = Instance.new("TextButton")
					cellButton.Name = "Day" .. tostring(cell)
					cellButton.BackgroundColor3 = dateText == selectedCalendarDate and C.Electric or hasFixture and Color3.fromHex("115BFF") or dateText == current and Color3.fromHex("FFFFFF") or Color3.fromHex("0A1014")
					cellButton.BackgroundTransparency = inMonth and (dateText == selectedCalendarDate and 0 or 0.14) or 0.72
					cellButton.BorderSizePixel = 0
					cellButton.Font = Theme.Fonts.Strong
					cellButton.Position = UDim2.new(((cell - 1) % 7) / 7, 6 + ((cell - 1) % 7) * 1, 0, 64 + math.floor((cell - 1) / 7) * 48)
					cellButton.Size = UDim2.new(1 / 7, -8, 0, 40)
					cellButton.Text = inMonth and tostring(day) .. (hasFixture and "  M" or dateText == current and "  NOW" or "") or ""
					cellButton.TextColor3 = dateText == selectedCalendarDate and C.Black or C.White
					cellButton.TextSize = 10
					cellButton.Parent = gridFrame
					corner(cellButton, 5)
					cellButton.Activated:Connect(function()
						if inMonth then selectedCalendarDate = dateText; render(CareerService.GetHub()) end
					end)
				end
				local tableCard = panel(content, "LeagueTable", UDim2.new(0.73, 0, 0, 84), UDim2.new(0.23, 0, 0, 420), Color3.fromHex("081116"), 0.02)
				text(tableCard, "LEAGUE TABLE", UDim2.fromOffset(18, 16), UDim2.new(1, -36, 0, 18), 10, C.Electric, Theme.Fonts.Strong)
				for index, club in ipairs(active.World and active.World.LeagueTable or {}) do
					if index > 8 then break end
					text(tableCard, tostring(club.Position or index) .. ". " .. tostring(club.Club or "Club"), UDim2.fromOffset(18, 44 + (index - 1) * 34), UDim2.new(1, -86, 0, 20), 11, C.White, Theme.Fonts.Strong)
					text(tableCard, tostring(club.Points or 0) .. " PTS", UDim2.new(1, -64, 0, 44 + (index - 1) * 34), UDim2.fromOffset(46, 20), 10, C.Silver, Theme.Fonts.Strong)
				end
			end
			return
		end

		local left = Instance.new("Frame")
		left.Name = "Central"
		left.BackgroundTransparency = 1
		left.Position = UDim2.fromOffset(86, 116)
		left.Size = UDim2.new(0.5, -96, 0, 650)
		left.Parent = app
		text(left, prettyDate(currentDate), UDim2.fromOffset(0, 0), UDim2.new(1, 0, 0, 54), 34, C.White, Theme.Fonts.Display)
		text(left, "Next fixture in " .. tostring(days) .. " days", UDim2.fromOffset(2, 60), UDim2.new(1, 0, 0, 22), 13, C.Silver, Theme.Fonts.Body)
		local line = Instance.new("Frame")
		line.BackgroundColor3 = C.White
		line.BackgroundTransparency = 0.65
		line.BorderSizePixel = 0
		line.Position = UDim2.fromOffset(0, 90)
		line.Size = UDim2.new(0.9, 0, 0, 1)
		line.Parent = left
		text(left, string.upper(tostring(fixture.Competition or "Voltra League")) .. "    " .. tostring(fixture.Date or "2026-08-17") .. "  7:00 PM", UDim2.fromOffset(0, 112), UDim2.new(1, 0, 0, 22), 13, C.White, Theme.Fonts.Display)
		local home = tostring(fixture.Home or active.Club or "Voltra Academy")
		local away = tostring(fixture.Away or fixture.Opponent or "R. Oviedo")
		local badgeA = panel(left, "HomeBadge", UDim2.fromOffset(2, 154), UDim2.fromOffset(64, 64), C.Electric, 0.02)
		text(badgeA, string.sub(home, 1, 2), UDim2.fromScale(0, 0), UDim2.fromScale(1, 1), 18, C.Black, Theme.Fonts.Display).TextXAlignment = Enum.TextXAlignment.Center
		local badgeB = panel(left, "AwayBadge", UDim2.fromOffset(92, 154), UDim2.fromOffset(64, 64), Color3.fromHex("FFD84A"), 0.02)
		text(badgeB, string.sub(away, 1, 2), UDim2.fromScale(0, 0), UDim2.fromScale(1, 1), 18, C.Black, Theme.Fonts.Display).TextXAlignment = Enum.TextXAlignment.Center
		text(left, string.upper(home) .. "  20TH", UDim2.fromOffset(186, 154), UDim2.new(1, -186, 0, 30), 22, C.White, Theme.Fonts.Display)
		text(left, string.upper(away) .. "  11TH", UDim2.fromOffset(186, 188), UDim2.new(1, -186, 0, 30), 22, C.White, Theme.Fonts.Display)
		makeButton(left, "Advance", "Primary", UDim2.fromOffset(4, 246), UDim2.fromOffset(130, 40), function()
			loading = true
			loadingLabel = "ADVANCING DAY"
			renderLoading()
			invoke("AdvanceCareerDay", {CareerId = active.CareerId, Slot = active.Slot, OperationId = operationId("day")}, function()
				task.delay(0.28, function()
					loading = false
					standaloneOpen = true
					render(CareerService.GetHub())
				end)
			end)
		end)
		makeButton(left, "Next Event", nil, UDim2.fromOffset(146, 246), UDim2.fromOffset(130, 40), function()
			loading = true
			loadingLabel = "SIMULATING CAREER"
			renderLoading()
			invoke("AdvanceToImportantEvent", {CareerId = active.CareerId, Slot = active.Slot, OperationId = operationId("event")}, function()
				task.delay(0.28, function()
					loading = false
					standaloneOpen = true
					render(CareerService.GetHub())
				end)
			end)
		end)
		makeButton(left, "Matchday", nil, UDim2.fromOffset(288, 246), UDim2.fromOffset(130, 40), function()
			invoke("AdvanceMatchday", {CareerId = active.CareerId, Slot = active.Slot, OperationId = operationId("matchday")}, function()
				render(CareerService.GetHub())
			end)
		end)
		local tasks = Instance.new("Frame")
		tasks.BackgroundTransparency = 1
		tasks.Position = UDim2.fromOffset(0, 334)
		tasks.Size = UDim2.new(0.92, 0, 0, 250)
		tasks.Parent = left
		local layout = Instance.new("UIListLayout")
		layout.Padding = UDim.new(0, 8)
		layout.SortOrder = Enum.SortOrder.LayoutOrder
		layout.Parent = tasks
		local activities = active.World and active.World.Activities or {}
		if #activities == 0 then
			activity(tasks, 1, "Review objectives", "Coach expects sharpness and clean possession", false)
		end
		for index, item in ipairs(activities) do
			if index > 4 then break end
			local row = panel(tasks, "Activity" .. tostring(index), UDim2.fromOffset(0, 0), UDim2.new(1, 0, 0, 54), Color3.fromHex("0A0F14"), 0.06)
			row.LayoutOrder = index
			text(row, tostring(item.Category or "TASK"), UDim2.fromOffset(14, 8), UDim2.fromOffset(82, 14), 8, C.Electric, Theme.Fonts.Strong)
			text(row, tostring(item.Title or "Career activity"), UDim2.fromOffset(100, 8), UDim2.new(1, -206, 0, 20), 13, C.White, Theme.Fonts.Strong)
			local meta = text(row, tostring(item.Summary or "Creates a small career tradeoff."), UDim2.fromOffset(100, 30), UDim2.new(1, -206, 0, 16), 9, C.Silver, Theme.Fonts.Body)
			fit(meta, 6, 9)
			makeButton(row, "Do", "Primary", UDim2.new(1, -72, 0, 11), UDim2.fromOffset(54, 32), function()
				activeActivity = item
				render(CareerService.GetHub())
			end)
		end
		text(left, tostring(math.max(1, #activities)) .. " ACTIVITIES", UDim2.fromOffset(20, 600), UDim2.fromOffset(200, 20), 11, C.Silver, Theme.Fonts.Strong)
		if active.World and active.World.Matchday and tonumber(active.World.Matchday.PhaseIndex) and tonumber(active.World.Matchday.PhaseIndex) > 0 then
			local matchday = panel(left, "MatchdayState", UDim2.fromOffset(20, 624), UDim2.new(0.9, 0, 0, 74), Color3.fromHex("081116"), 0.02)
			text(matchday, "MATCHDAY FLOW", UDim2.fromOffset(14, 8), UDim2.new(1, -28, 0, 14), 8, Color3.fromHex("3EF4FF"), Theme.Fonts.Strong)
			text(matchday, tostring(active.World.Matchday.Role or "Squad") .. " / " .. tostring(active.World.Matchday.Instruction or "Await the next instruction."), UDim2.fromOffset(14, 26), UDim2.new(1, -124, 0, 32), 11, C.White, Theme.Fonts.Body).TextWrapped = true
			makeButton(matchday, "Next", "Primary", UDim2.new(1, -92, 0, 20), UDim2.fromOffset(74, 34), function()
				invoke("AdvanceMatchday", {CareerId = active.CareerId, Slot = active.Slot, OperationId = operationId("matchday")}, function() render(CareerService.GetHub()) end)
			end)
		end

		local right = panel(app, "NewsBoard", UDim2.new(0.58, 0, 0, 116), UDim2.new(0.34, 0, 0, 610), Color3.fromHex("071016"), 0.02)
		stroke(right, Color3.fromHex("3EF4FF"), 0.36, 1)
		text(right, "AROUND THE WORLD", UDim2.fromOffset(18, 16), UDim2.new(1, -36, 0, 18), 10, Color3.fromHex("3EF4FF"), Theme.Fonts.Strong)
		text(right, "NEWS BOARD", UDim2.fromOffset(18, 38), UDim2.new(1, -36, 0, 34), 24, C.White, Theme.Fonts.Display)
		local imagePanel = panel(right, "NewsImage", UDim2.fromOffset(18, 86), UDim2.new(1, -36, 0, 214), Color3.fromHex("143A29"), 0)
		gradient(imagePanel, {Color3.fromHex("071016"), Color3.fromHex("317A6B"), Color3.fromHex("8FE857")}, 90)
		text(imagePanel, "VOLTRA STADIUM", UDim2.fromOffset(18, 160), UDim2.new(1, -36, 0, 28), 20, C.White, Theme.Fonts.Display)
		local newsList = Instance.new("Frame")
		newsList.BackgroundTransparency = 1
		newsList.Position = UDim2.fromOffset(18, 318)
		newsList.Size = UDim2.new(1, -36, 0, 254)
		newsList.Parent = right
		local newsLayout = Instance.new("UIListLayout")
		newsLayout.Padding = UDim.new(0, 8)
		newsLayout.Parent = newsList
		for index, item in ipairs(newsItems(active)) do
			local row = panel(newsList, "News" .. tostring(index), UDim2.new(), UDim2.new(1, 0, 0, 56), Color3.fromHex("0A1016"), 0.04)
			row.LayoutOrder = index
			stroke(row, item.Accent, 0.5, 1)
			text(row, item.Source .. " / " .. item.Date, UDim2.fromOffset(12, 6), UDim2.new(1, -24, 0, 12), 7, item.Accent, Theme.Fonts.Strong)
			local headline = text(row, item.Title, UDim2.fromOffset(12, 18), UDim2.new(1, -24, 0, 18), 11, C.White, Theme.Fonts.Strong)
			fit(headline, 8, 11)
			local body = text(row, item.Body, UDim2.fromOffset(12, 36), UDim2.new(1, -24, 0, 14), 8, C.Silver, Theme.Fonts.Body)
			fit(body, 6, 8)
		end
		if activeActivity then
			local shade = Instance.new("Frame")
			shade.Name = "ActivityPreviewShade"
			shade.BackgroundColor3 = C.Black
			shade.BackgroundTransparency = 0.18
			shade.BorderSizePixel = 0
			shade.Size = UDim2.fromScale(1, 1)
			shade.ZIndex = 740
			shade.Parent = app
			local modal = panel(shade, "ActivityPreview", UDim2.new(0.5, -260, 0.5, -190), UDim2.fromOffset(520, 380), Color3.fromHex("071016"), 0)
			modal.ZIndex = 741
			text(modal, tostring(activeActivity.Category or "ACTIVITY"), UDim2.fromOffset(24, 22), UDim2.new(1, -48, 0, 16), 9, C.Electric, Theme.Fonts.Strong)
			text(modal, tostring(activeActivity.Title or "Career Activity"), UDim2.fromOffset(24, 46), UDim2.new(1, -48, 0, 32), 24, C.White, Theme.Fonts.Display)
			local desc = text(modal, tostring(activeActivity.Summary or "This activity affects your career relationships, condition and story state."), UDim2.fromOffset(26, 92), UDim2.new(1, -52, 0, 62), 13, C.Silver, Theme.Fonts.Body)
			desc.TextWrapped = true
			text(modal, "TIME  " .. tostring(activeActivity.TimeCost or "Half day") .. "    ENERGY  " .. tostring(activeActivity.EnergyCost or "Low"), UDim2.fromOffset(26, 166), UDim2.new(1, -52, 0, 20), 11, Color3.fromHex("3EF4FF"), Theme.Fonts.Strong)
			local choices = {"Respectful", "Team First", "Confident", "Focused"}
			for index, option in ipairs(choices) do
				makeButton(modal, option, index == 2 and "Primary" or nil, UDim2.fromOffset(26 + ((index - 1) % 2) * 236, 214 + math.floor((index - 1) / 2) * 52), UDim2.fromOffset(216, 38), function()
					local activityId = activeActivity and activeActivity.Id
					activeActivity = nil
					invoke("CompleteCareerActivity", {CareerId = active.CareerId, Slot = active.Slot, ActivityId = activityId, Choice = option, OperationId = operationId("act")}, function()
						render(CareerService.GetHub())
					end)
				end)
			end
			makeButton(modal, "Cancel", nil, UDim2.fromOffset(26, 326), UDim2.fromOffset(128, 36), function()
				activeActivity = nil
				render(CareerService.GetHub())
			end)
		end
	end

	function render(hub: any)
		if loading then renderLoading(); return end
		if not hub then hub = CareerService.GetHub() end
		selectedSlot = math.clamp(selectedSlot or tonumber(hub and hub.SelectedSlot) or 1, 1, 3)
		local active = hub and hub.ActiveCareer
		if creatorOpen then
			renderCreator(hub)
		elseif standaloneOpen and type(active) == "table" and active.Type == "Player" then
			renderStandalone(hub, active)
		else
			renderLauncher(hub)
		end
	end

	task.defer(function()
		local hub = CareerService.GetHub()
		selectedSlot = tonumber(hub and hub.SelectedSlot) or 1
		render(hub)
	end)

	local disconnect = NetworkClient:Observe("Career", function(payload)
		if loading then return end
		render(payload)
	end)
	group.Destroying:Connect(function()
		clearOverlay()
		disconnect()
	end)

	return group
end

return Page

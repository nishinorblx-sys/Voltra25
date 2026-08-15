--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local LocalizationService = game:GetService("LocalizationService")

local Theme = require(ReplicatedStorage.VTR.Shared.Theme)
local PageBase = require(script.Parent.PageBase)
local Button = require(script.Parent.Parent.Components.Button)
local PlayQueuePresentation = require(script.Parent.Parent.Components.PlayQueuePresentation)
local MatchSetupService = require(script.Parent.Parent.Services.MatchSetupService)
local PlayWeeklyObjectiveConfig = require(ReplicatedStorage.VTR.Shared.PlayWeeklyObjectiveConfig)
local PlayParkConfig = require(ReplicatedStorage.VTR.Shared.PlayParkConfig)

local Page = {}

local SIZE_OPTIONS = {1, 2, 3, 4, 5}
local QUICK_QUEUE_BACKGROUND = "rbxassetid://83372382116142"
local PLAYLISTS = {}
for _, park in PlayParkConfig.Parks do
	table.insert(PLAYLISTS, {Name = park.Name, Size = "1v1, 2v2, 3v3, 4v4, 5v5", Color = Theme.Colors.Electric, Background = park.Image})
end
local FEATURED_ARENA = PLAYLISTS[1]
local REGION_OPTIONS = {"AUTO", "US_EAST", "US_WEST", "EUROPE", "SOUTH_AMERICA", "ASIA", "OCEANIA"}
local REGION_LABELS = {
	AUTO = "Auto",
	US_EAST = "US East",
	US_WEST = "US West",
	EUROPE = "Europe",
	SOUTH_AMERICA = "South America",
	ASIA = "Asia",
	OCEANIA = "Oceania",
}

local function corner(parent: Instance, radius: number)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, radius)
	c.Parent = parent
	return c
end

local function stroke(parent: Instance, color: Color3?, transparency: number?, thickness: number?)
	local s = Instance.new("UIStroke")
	s.Color = color or Theme.Colors.Border
	s.Transparency = transparency or .18
	s.Thickness = thickness or 1
	s.Parent = parent
	return s
end

local function label(parent: Instance, value: string, pos: UDim2, size: UDim2, textSize: number, color: Color3?, font: Enum.Font?): TextLabel
	local text = Instance.new("TextLabel")
	text.BackgroundTransparency = 1
	text.Position = pos
	text.Size = size
	text.Text = value
	text.TextColor3 = color or Theme.Colors.White
	text.TextSize = textSize
	text.Font = font or Theme.Fonts.Body
	text.TextWrapped = true
	text.TextTruncate = Enum.TextTruncate.AtEnd
	text.TextXAlignment = Enum.TextXAlignment.Left
	text.TextYAlignment = Enum.TextYAlignment.Center
	text.Parent = parent
	return text
end

local function panel(parent: Instance, name: string, pos: UDim2, size: UDim2, accent: boolean?): Frame
	local frame = Instance.new("Frame")
	frame.Name = name
	frame.BackgroundColor3 = Color3.fromHex("080A08")
	frame.BackgroundTransparency = .04
	frame.BorderSizePixel = 0
	frame.Position = pos
	frame.Size = size
	frame.ClipsDescendants = true
	frame.Parent = parent
	corner(frame, 8)
	stroke(frame, accent and Theme.Colors.Electric or Color3.fromHex("333832"), accent and .1 or .2, accent and 2 or 1)
	local gradient = Instance.new("UIGradient")
	gradient.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromHex("171A17")),
		ColorSequenceKeypoint.new(.58, Color3.fromHex("0A0D0A")),
		ColorSequenceKeypoint.new(1, Color3.fromHex("050605")),
	})
	gradient.Rotation = 16
	gradient.Parent = frame
	return frame
end

local function inputBox(parent: Instance, value: string, placeholder: string, pos: UDim2, size: UDim2): TextBox
	local item = Instance.new("TextBox")
	item.BackgroundColor3 = Color3.fromHex("121512")
	item.BackgroundTransparency = .04
	item.BorderSizePixel = 0
	item.ClearTextOnFocus = false
	item.Position = pos
	item.Size = size
	item.Font = Theme.Fonts.Strong
	item.Text = value
	item.PlaceholderText = placeholder
	item.TextColor3 = Theme.Colors.White
	item.PlaceholderColor3 = Theme.Colors.Muted
	item.TextSize = 12
	item.TextXAlignment = Enum.TextXAlignment.Left
	item.Parent = parent
	corner(item, 6)
	stroke(item, Color3.fromHex("474D45"), .28)
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft = UDim.new(0, 14)
	pad.PaddingRight = UDim.new(0, 12)
	pad.Parent = item
	return item
end

local function pill(parent: Instance, value: string, pos: UDim2, size: UDim2, color: Color3?): Frame
	local frame = Instance.new("Frame")
	frame.BackgroundColor3 = Color3.fromHex("111511")
	frame.BackgroundTransparency = .08
	frame.BorderSizePixel = 0
	frame.Position = pos
	frame.Size = size
	frame.Parent = parent
	corner(frame, 7)
	stroke(frame, Color3.fromHex("353B33"), .25)
	label(frame, value, UDim2.fromOffset(12, 0), UDim2.new(1, -24, 1, 0), 10, color or Theme.Colors.White, Theme.Fonts.Strong)
	return frame
end

local function bestRegionForCountry(countryCode: string?): string
	local code = string.upper(tostring(countryCode or ""))
	if code == "US" or code == "CA" or code == "MX" then return "US_EAST" end
	if code == "BR" or code == "AR" or code == "CL" or code == "CO" or code == "PE" or code == "UY" then return "SOUTH_AMERICA" end
	if code == "AU" or code == "NZ" then return "OCEANIA" end
	if code == "JP" or code == "KR" or code == "CN" or code == "SG" or code == "PH" or code == "TH" or code == "IN" then return "ASIA" end
	return "EUROPE"
end

local function resolveBestRegion(): string
	local player = Players.LocalPlayer
	if not player then return "US_EAST" end
	local ok, country = pcall(function()
		return LocalizationService:GetCountryRegionForPlayerAsync(player)
	end)
	return bestRegionForCountry(ok and country or nil)
end

local function toast(context: any, message: string, kind: string?)
	if context and context.Toast then
		context.Toast({Title = "PLAY", Message = message, Kind = kind or "Info"})
	end
end

local function displayName(entry: any): string
	return tostring(type(entry) == "table" and (entry.DisplayName or entry.Name) or entry or "Player")
end

local function assignedTeam(lobby: any, userId: any): string?
	local id = tonumber(userId)
	if not id then return nil end
	local home = type(lobby and lobby.Home) == "table" and lobby.Home or {}
	local away = type(lobby and lobby.Away) == "table" and lobby.Away or {}
	if home[id] or home[tostring(id)] then return "Home" end
	if away[id] or away[tostring(id)] then return "Away" end
	return nil
end

local function teamCount(lobby: any, team: string): number
	local assigned = type(lobby and lobby[team]) == "table" and lobby[team] or {}
	local players = type(lobby and lobby.Players) == "table" and lobby.Players or {}
	local count = 0
	for _, player in players do
		local userId = tonumber(player.UserId)
		if userId and (assigned[userId] or assigned[tostring(userId)]) then count += 1 end
	end
	return count
end

local function teamNames(lobby: any, team: string): string
	local assigned = type(lobby and lobby[team]) == "table" and lobby[team] or {}
	local players = type(lobby and lobby.Players) == "table" and lobby.Players or {}
	local names = {}
	for _, player in players do
		local userId = tonumber(player.UserId)
		if userId and (assigned[userId] or assigned[tostring(userId)]) then table.insert(names, displayName(player)) end
	end
	return #names > 0 and table.concat(names, ", ") or "None"
end

local function currentLobbyId(current: any): string
	local status = tostring(current and current.Status or "")
	if status ~= "Hosting" and status ~= "InLobby" then return "" end
	return tostring(current.LobbyId or "")
end

local function canStartLobby(lobby: any): boolean
	local teamSize = tonumber(lobby and lobby.TeamSize) or 5
	return teamCount(lobby, "Home") == teamSize and teamCount(lobby, "Away") == teamSize
end

local function setSelected(buttons: {[string]: TextButton}, selected: string)
	for key, button in buttons do
		Button.setPrimary(button, key == selected)
	end
end

local function addStat(parent: Instance, xScale: number, title: string, value: string)
	local box = panel(parent, "QueueStat", UDim2.new(xScale, 0, 0, 0), UDim2.new(.48, -6, 1, 0), false)
	box.BackgroundTransparency = .12
	label(box, title, UDim2.fromOffset(14, 8), UDim2.new(1, -28, 0, 14), 8, Theme.Colors.Muted, Theme.Fonts.Strong)
	label(box, value, UDim2.fromOffset(14, 24), UDim2.new(1, -28, 0, 24), 15, Theme.Colors.White, Theme.Fonts.Display)
	return box
end

local function resetText(seconds: number): string
	seconds = math.max(0, math.floor(tonumber(seconds) or 0))
	local days = math.floor(seconds / 86400)
	local hours = math.floor((seconds % 86400) / 3600)
	if days > 0 then return string.format("Resets in %dd %dh", days, hours) end
	local minutes = math.floor((seconds % 3600) / 60)
	if hours > 0 then return string.format("Resets in %dh %dm", hours, minutes) end
	return string.format("Resets in %dm", minutes)
end

function Page.new(context: any): Frame
	local group, scroll = PageBase.new("Play", 1030)

	local busy = false
	local selectedSize = 3
	local selectedMode = "CASUAL"
	local selectedAccess = "PUBLIC"
	local selectedRegion = "AUTO"
	local bestRegion = resolveBestRegion()
	local openJoin = true
	local autofill = true
	local current: any = {}
	local lobbyList: {any} = {}
	local refresh: (() -> ())? = nil
	local syncModeSummary: (() -> ())? = nil
	local queuedPresentationActive = false
	local queuedMatchRevealShown = false

	local quick = panel(scroll, "QuickQueue", UDim2.fromOffset(0, 0), UDim2.new(.67, -8, 0, 354), true)
	quick.BackgroundColor3 = Color3.fromHex("050706")
	quick.BackgroundTransparency = 0
	local quickArt = Instance.new("ImageLabel")
	quickArt.Name = "QuickQueueBackground"
	quickArt.BackgroundTransparency = 1
	quickArt.Image = QUICK_QUEUE_BACKGROUND
	quickArt.ImageTransparency = .08
	quickArt.ScaleType = Enum.ScaleType.Crop
	quickArt.Size = UDim2.new(1, 0, 0, 132)
	quickArt.ZIndex = quick.ZIndex + 1
	quickArt.Parent = quick
	local heroShade = Instance.new("Frame")
	heroShade.Name = "HeroShade"
	heroShade.BackgroundColor3 = Theme.Colors.Black
	heroShade.BackgroundTransparency = .12
	heroShade.BorderSizePixel = 0
	heroShade.Size = UDim2.new(1, 0, 0, 132)
	heroShade.ZIndex = quick.ZIndex + 2
	heroShade.Parent = quick
	local shadeGradient = Instance.new("UIGradient")
	shadeGradient.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromHex("000000")),
		ColorSequenceKeypoint.new(.48, Color3.fromHex("111513")),
		ColorSequenceKeypoint.new(1, Color3.fromHex("050605")),
	})
	shadeGradient.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, .02),
		NumberSequenceKeypoint.new(.55, .28),
		NumberSequenceKeypoint.new(1, .36),
	})
	shadeGradient.Parent = heroShade
	local quickContent = Instance.new("Frame")
	quickContent.BackgroundTransparency = 1
	quickContent.Size = UDim2.fromScale(1, 1)
	quickContent.ZIndex = quick.ZIndex + 3
	quickContent.Parent = quick
	label(quickContent, "PLAY NOW", UDim2.fromOffset(22, 14), UDim2.new(.2, 0, 0, 18), 11, Theme.Colors.Electric, Theme.Fonts.Strong)
	label(quickContent, "QUICK QUEUE", UDim2.fromOffset(22, 40), UDim2.new(.56, 0, 0, 44), 34, Theme.Colors.White, Theme.Fonts.Display)
	label(quickContent, "Jump into the pitch and compete in fast,\nskill-based street matches.", UDim2.fromOffset(22, 86), UDim2.new(.42, 0, 0, 38), 12, Theme.Colors.Silver, Theme.Fonts.Body)

	local modeButtons: {[string]: TextButton} = {}
	local function styleSegment(button: TextButton, active: boolean)
		button.BackgroundColor3 = active and Theme.Colors.Electric or Color3.fromHex("1A1D1A")
		button.BackgroundTransparency = active and 0 or .04
		button.TextColor3 = active and Theme.Colors.Black or Theme.Colors.Silver
		button.TextStrokeTransparency = active and .72 or 1
		local border = button:FindFirstChildOfClass("UIStroke")
		if border then
			border.Color = active and Theme.Colors.Electric or Color3.fromHex("2C312C")
			border.Transparency = active and 0 or .34
			border.Thickness = active and 2 or 1
		end
		local gradient = button:FindFirstChild("ActiveGradient")
		if gradient and gradient:IsA("UIGradient") then
			gradient.Enabled = active
		end
		local underline = button:FindFirstChild("ActiveUnderline")
		if underline and underline:IsA("GuiObject") then
			underline.Visible = active
		end
	end
	local function modeButton(id: string, text: string, pos: UDim2): TextButton
		local button = Instance.new("TextButton")
		button.AutoButtonColor = true
		button.BorderSizePixel = 0
		button.Font = Theme.Fonts.Strong
		button.Text = text
		button.TextSize = 11
		button.Position = pos
		button.Size = UDim2.new(.205, -4, 0, 34)
		button.ZIndex = quickContent.ZIndex + 1
		button.Parent = quickContent
		corner(button, 6)
		stroke(button, Theme.Colors.Electric, .2, 1)
		local activeGradient = Instance.new("UIGradient")
		activeGradient.Name = "ActiveGradient"
		activeGradient.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.fromHex("D8FF31")),
			ColorSequenceKeypoint.new(.55, Theme.Colors.Electric),
			ColorSequenceKeypoint.new(1, Color3.fromHex("7DCC00")),
		})
		activeGradient.Rotation = 0
		activeGradient.Enabled = false
		activeGradient.Parent = button
		local underline = Instance.new("Frame")
		underline.Name = "ActiveUnderline"
		underline.AnchorPoint = Vector2.new(.5, 1)
		underline.BackgroundColor3 = Theme.Colors.Black
		underline.BackgroundTransparency = .1
		underline.BorderSizePixel = 0
		underline.Position = UDim2.new(.5, 0, 1, -4)
		underline.Size = UDim2.new(.72, 0, 0, 3)
		underline.Visible = false
		underline.ZIndex = button.ZIndex + 1
		underline.Parent = button
		corner(underline, 4)
		button.Activated:Connect(function()
			selectedMode = id
			for key, item in modeButtons do styleSegment(item, key == selectedMode) end
			if syncModeSummary then syncModeSummary() end
		end)
		modeButtons[id] = button
		styleSegment(button, id == selectedMode)
		return button
	end
	modeButton("CASUAL", "CASUAL", UDim2.fromOffset(22, 126))
	modeButton("RANKED", "RANKED", UDim2.new(.205, 26, 0, 126))

	local sizeButtons: {[number]: TextButton} = {}
	local customSizeButtons: {[number]: TextButton} = {}
	local function styleSize(button: TextButton, active: boolean)
		button.BackgroundColor3 = active and Color3.fromHex("1D2B10") or Color3.fromHex("151815")
		button.BackgroundTransparency = active and .02 or 0
		local border = button:FindFirstChildOfClass("UIStroke")
		if border then
			border.Color = active and Theme.Colors.Electric or Color3.fromHex("303630")
			border.Transparency = active and 0 or .28
			border.Thickness = active and 3 or 1
		end
		local selectedGlow = button:FindFirstChild("SelectedGlow")
		if selectedGlow and selectedGlow:IsA("Frame") then
			selectedGlow.Visible = active
		end
		local scale = button:FindFirstChildOfClass("UIScale")
		if scale then
			scale.Scale = active and 1.035 or 1
		end
		for _, child in button:GetChildren() do
			if child:IsA("TextLabel") then
				if child.Name == "ModeBadge" then
					child.TextColor3 = Theme.Colors.Black
				else
					child.TextColor3 = active and (child.Name == "PlayersLabel" and Theme.Colors.Black or Theme.Colors.White) or Theme.Colors.Silver
				end
			end
		end
	end
	local function syncSizeButtons()
		for size, button in sizeButtons do
			styleSize(button, size == selectedSize)
		end
		for size, button in customSizeButtons do
			Button.setPrimary(button, size == selectedSize)
		end
	end
	for index, size in SIZE_OPTIONS do
		local button = Instance.new("TextButton")
		button.AutoButtonColor = true
		button.BorderSizePixel = 0
		button.Text = ""
		button.Position = UDim2.new((index - 1) * .2, 22 - ((index - 1) * 3), 0, 174)
		button.Size = UDim2.new(.2, -10, 0, 64)
		button.ZIndex = quickContent.ZIndex + 1
		button.Parent = quickContent
		corner(button, 7)
		stroke(button, Color3.fromHex("303630"), .28, 1)
		local scale = Instance.new("UIScale")
		scale.Parent = button
		local glow = Instance.new("Frame")
		glow.Name = "SelectedGlow"
		glow.BackgroundColor3 = Theme.Colors.Electric
		glow.BackgroundTransparency = .08
		glow.BorderSizePixel = 0
		glow.Size = UDim2.fromScale(1, 1)
		glow.Visible = false
		glow.ZIndex = button.ZIndex
		glow.Parent = button
		corner(glow, 7)
		local glowGradient = Instance.new("UIGradient")
		glowGradient.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Theme.Colors.Electric),
			ColorSequenceKeypoint.new(.6, Color3.fromHex("8FDB00")),
			ColorSequenceKeypoint.new(1, Color3.fromHex("172111")),
		})
		glowGradient.Rotation = 90
		glowGradient.Parent = glow
		local sizeText = label(button, tostring(size) .. "v" .. tostring(size), UDim2.fromOffset(0, 12), UDim2.new(1, 0, 0, 24), 19, Theme.Colors.White, Theme.Fonts.Display)
		sizeText.TextXAlignment = Enum.TextXAlignment.Center
		sizeText.ZIndex = button.ZIndex + 1
		local players = label(button, "PLAYERS", UDim2.fromOffset(0, 38), UDim2.new(1, 0, 0, 14), 7, Theme.Colors.Muted, Theme.Fonts.Strong)
		players.Name = "PlayersLabel"
		players.TextXAlignment = Enum.TextXAlignment.Center
		players.ZIndex = button.ZIndex + 1
		if size == 3 or size == 5 then
			local badge = label(button, size == 3 and "RECOMMENDED" or "COMPETITIVE", UDim2.new(.14, 0, 0, -8), UDim2.new(.72, 0, 0, 17), 9, Theme.Colors.Black, Theme.Fonts.Strong)
			badge.Name = "ModeBadge"
			badge.BackgroundColor3 = Theme.Colors.Electric
			badge.BackgroundTransparency = 0
			badge.TextXAlignment = Enum.TextXAlignment.Center
			badge.TextWrapped = false
			badge.TextTruncate = Enum.TextTruncate.None
			badge.ZIndex = button.ZIndex + 3
			corner(badge, 3)
		end
		button.Activated:Connect(function()
			selectedSize = size
			syncSizeButtons()
			if syncModeSummary then syncModeSummary() end
		end)
		sizeButtons[size] = button
	end
	syncSizeButtons()

	local autofillButton = Button.new({Text = "AUTOFILL ON", Variant = "Secondary", Size = UDim2.new(.29, -4, 0, 40)})
	autofillButton.Activated:Connect(function()
		autofill = not autofill
		autofillButton.Text = autofill and "AUTOFILL ON" or "AUTOFILL OFF"
	end)
	autofillButton.Position = UDim2.fromOffset(22, 254)
	autofillButton.ZIndex = quickContent.ZIndex + 1
	autofillButton.Parent = quickContent
	local regionButton = Instance.new("TextButton")
	regionButton.AutoButtonColor = true
	regionButton.BackgroundColor3 = Color3.fromHex("111511")
	regionButton.BackgroundTransparency = .08
	regionButton.BorderSizePixel = 0
	regionButton.Font = Theme.Fonts.Strong
	regionButton.TextColor3 = Theme.Colors.White
	regionButton.TextSize = 10
	regionButton.TextXAlignment = Enum.TextXAlignment.Left
	regionButton.Position = UDim2.new(.3, 22, 0, 254)
	regionButton.Size = UDim2.new(.33, -8, 0, 40)
	regionButton.ZIndex = quickContent.ZIndex + 1
	regionButton.Parent = quickContent
	corner(regionButton, 7)
	stroke(regionButton, Color3.fromHex("353B33"), .25)
	local regionPad = Instance.new("UIPadding")
	regionPad.PaddingLeft = UDim.new(0, 18)
	regionPad.PaddingRight = UDim.new(0, 12)
	regionPad.Parent = regionButton
	local function selectedRegionForQueue(): string
		return selectedRegion == "AUTO" and bestRegion or selectedRegion
	end
	local function syncRegionButton()
		local labelText = selectedRegion == "AUTO" and ("Best: " .. tostring(REGION_LABELS[bestRegion] or bestRegion)) or tostring(REGION_LABELS[selectedRegion] or selectedRegion)
		regionButton.Text = "REGION    " .. labelText
	end
	regionButton.Activated:Connect(function()
		for index, region in REGION_OPTIONS do
			if region == selectedRegion then
				selectedRegion = REGION_OPTIONS[(index % #REGION_OPTIONS) + 1]
				break
			end
		end
		syncRegionButton()
	end)
	syncRegionButton()
	pill(quickContent, "EST. WAIT    00:30 - 01:00", UDim2.new(.64, 22, 0, 254), UDim2.new(.34, -44, 0, 40), Theme.Colors.White)
	local startQueue = Button.new({Text = "START QUEUE", Variant = "Primary", Size = UDim2.new(1, -36, 0, 42), OnActivated = function()
		local modeLabel = tostring(selectedSize) .. "v" .. tostring(selectedSize)
		queuedPresentationActive = true
		queuedMatchRevealShown = false
		PlayQueuePresentation.StartSearching(context.Root or group, modeLabel, function()
			local left = MatchSetupService:LeaveFiveVFiveQueue()
			queuedPresentationActive = false
			queuedMatchRevealShown = false
			PlayQueuePresentation.Cancel(context.Root or group)
			if type(left) == "table" then
				toast(context, left.Message or "Search cancelled.", left.Success and "Info" or "Error")
				current = left.Data or current
				if refresh then refresh() end
			end
		end)
		local result = MatchSetupService:JoinFiveVFiveQueue({TeamSize = selectedSize, Region = selectedRegionForQueue(), RegionMode = selectedRegion})
		if type(result) == "table" then
			toast(context, result.Message or "Queue updated.", result.Success and "Info" or "Error")
			current = result.Data or current
			if not result.Success then
				queuedPresentationActive = false
				queuedMatchRevealShown = false
				PlayQueuePresentation.Cancel(context.Root or group)
			end
			if refresh then refresh() end
		end
	end})
	startQueue.Position = UDim2.fromOffset(18, 304)
	startQueue.ZIndex = quickContent.ZIndex + 1
	startQueue.Parent = quickContent
	for _, ui in quickContent:GetDescendants() do
		if ui:IsA("GuiObject") and ui.ZIndex <= quickContent.ZIndex then
			ui.ZIndex = quickContent.ZIndex + 1
		end
	end

	local party = panel(scroll, "YourParty", UDim2.new(.67, 10, 0, 0), UDim2.new(.33, -10, 0, 212), false)
	label(party, "YOUR PARTY", UDim2.fromOffset(16, 12), UDim2.new(.58, 0, 0, 20), 11, Theme.Colors.White, Theme.Fonts.Strong)
	local partyCount = label(party, "1 / 3", UDim2.new(1, -70, 0, 12), UDim2.fromOffset(54, 20), 10, Theme.Colors.Silver, Theme.Fonts.Strong)
	partyCount.TextXAlignment = Enum.TextXAlignment.Right
	local partyRows = Instance.new("Frame")
	partyRows.BackgroundTransparency = 1
	partyRows.Position = UDim2.fromOffset(14, 42)
	partyRows.Size = UDim2.new(1, -28, 0, 122)
	partyRows.Parent = party

	local summary = panel(scroll, "QueueSummary", UDim2.new(.67, 10, 0, 226), UDim2.new(.33, -10, 0, 134), false)
	label(summary, "QUEUE SUMMARY", UDim2.fromOffset(16, 12), UDim2.new(1, -32, 0, 20), 11, Theme.Colors.White, Theme.Fonts.Strong)
	local summaryStats = Instance.new("Frame")
	summaryStats.BackgroundTransparency = 1
	summaryStats.Position = UDim2.fromOffset(14, 46)
	summaryStats.Size = UDim2.new(1, -28, 0, 56)
	summaryStats.Parent = summary
	local modeStat = addStat(summaryStats, 0, "MODE", "3v3 Casual")
	addStat(summaryStats, .52, "EST. WAIT TIME", "00:30 - 01:00")
	label(summary, "Play fast-paced matches with balanced teams.", UDim2.fromOffset(16, 106), UDim2.new(1, -32, 0, 18), 10, Theme.Colors.Silver, Theme.Fonts.Body)

	local weekly = panel(scroll, "WeeklyObjectives", UDim2.new(.67, 10, 0, 374), UDim2.new(.33, -10, 0, 184), false)
	label(weekly, "WEEKLY OBJECTIVES", UDim2.fromOffset(16, 12), UDim2.new(.58, 0, 0, 20), 11, Theme.Colors.White, Theme.Fonts.Strong)
	local weeklyReset = label(weekly, resetText(PlayWeeklyObjectiveConfig.WeekSeconds), UDim2.new(1, -132, 0, 12), UDim2.fromOffset(116, 20), 8, Theme.Colors.Electric, Theme.Fonts.Strong)
	weeklyReset.TextXAlignment = Enum.TextXAlignment.Right
	local weeklyRows = Instance.new("Frame")
	weeklyRows.Name = "ObjectiveRows"
	weeklyRows.BackgroundTransparency = 1
	weeklyRows.Position = UDim2.fromOffset(16, 42)
	weeklyRows.Size = UDim2.new(1, -32, 0, 132)
	weeklyRows.Parent = weekly
	local function renderWeeklyObjectives(summary: any?)
		for _, child in weeklyRows:GetChildren() do child:Destroy() end
		summary = type(summary) == "table" and summary or PlayWeeklyObjectiveConfig.Summary(nil, PlayWeeklyObjectiveConfig.WeekSeconds)
		weeklyReset.Text = resetText(tonumber(summary.SecondsUntilReset) or PlayWeeklyObjectiveConfig.WeekSeconds)
		local objectives = type(summary.Objectives) == "table" and summary.Objectives or {}
		for index = 1, math.min(3, math.max(3, #objectives)) do
			local item = objectives[index] or PlayWeeklyObjectiveConfig.Summary(nil, PlayWeeklyObjectiveConfig.WeekSeconds).Objectives[index]
			local progress = math.max(0, math.floor(tonumber(item and item.Progress) or 0))
			local target = math.max(1, math.floor(tonumber(item and item.Target) or 1))
			local ratio = math.clamp(tonumber(item and item.Ratio) or (progress / target), 0, 1)
		local row = Instance.new("Frame")
		row.BackgroundTransparency = 1
			row.Position = UDim2.fromOffset(0, (index - 1) * 42)
			row.Size = UDim2.new(1, 0, 0, 34)
			row.Parent = weeklyRows
			label(row, tostring(item and item.Title or "PLAY OBJECTIVE"), UDim2.fromOffset(0, 0), UDim2.new(.55, 0, 0, 16), 9, Theme.Colors.White, Theme.Fonts.Strong)
		local track = Instance.new("Frame")
		track.BackgroundColor3 = Color3.fromHex("2A3027")
		track.BorderSizePixel = 0
		track.Position = UDim2.fromOffset(0, 22)
		track.Size = UDim2.new(.72, 0, 0, 6)
		track.Parent = row
		corner(track, 8)
		local fill = Instance.new("Frame")
			fill.BackgroundColor3 = ratio >= 1 and Color3.fromHex("FFD84A") or Theme.Colors.Electric
		fill.BorderSizePixel = 0
			fill.Size = UDim2.fromScale(ratio, 1)
		fill.Parent = track
		corner(fill, 8)
			label(row, tostring(progress) .. " / " .. tostring(target), UDim2.new(.74, 0, 0, 0), UDim2.new(.12, 0, 1, 0), 8, Theme.Colors.Electric, Theme.Fonts.Strong)
			label(row, tostring(item and item.RewardText or ""), UDim2.new(.86, 0, 0, 0), UDim2.new(.14, 0, 1, 0), 8, Theme.Colors.Warning, Theme.Fonts.Strong).TextXAlignment = Enum.TextXAlignment.Right
		end
	end
	renderWeeklyObjectives(nil)

	local custom = panel(scroll, "CustomMatch", UDim2.fromOffset(0, 372), UDim2.new(.67, -8, 0, 164), false)
	label(custom, "CUSTOM MATCH", UDim2.fromOffset(18, 14), UDim2.new(.42, 0, 0, 24), 16, Theme.Colors.White, Theme.Fonts.Display)
	label(custom, "Create your own match or join with a code.", UDim2.fromOffset(18, 38), UDim2.new(.48, 0, 0, 18), 10, Theme.Colors.Silver, Theme.Fonts.Body)
	local accessPanel = panel(custom, "AccessOptions", UDim2.fromOffset(18, 74), UDim2.new(.32, -8, 0, 74), false)
	accessPanel.BackgroundTransparency = .12
	label(accessPanel, "ACCESS", UDim2.fromOffset(10, 6), UDim2.new(1, -20, 0, 16), 8, Theme.Colors.Muted, Theme.Fonts.Strong)
	local matchPanel = panel(custom, "MatchSizeOptions", UDim2.new(.34, 6, 0, 74), UDim2.new(.34, -10, 0, 74), false)
	matchPanel.BackgroundTransparency = .12
	label(matchPanel, "MATCH SIZE", UDim2.fromOffset(10, 6), UDim2.new(1, -20, 0, 16), 8, Theme.Colors.Muted, Theme.Fonts.Strong)
	local codePanel = panel(custom, "JoinCodeOptions", UDim2.new(.69, 8, 0, 74), UDim2.new(.31, -26, 0, 74), false)
	codePanel.BackgroundTransparency = .12
	label(codePanel, "JOIN CODE", UDim2.fromOffset(10, 6), UDim2.new(1, -20, 0, 16), 8, Theme.Colors.Muted, Theme.Fonts.Strong)
	local nameBox = inputBox(custom, "My PLAY Lobby", "LOBBY NAME", UDim2.fromOffset(18, 88), UDim2.new(.28, -8, 0, 38))
	nameBox.Visible = false
	local passBox = inputBox(codePanel, "", "Enter code...", UDim2.fromOffset(10, 28), UDim2.new(1, -84, 0, 34))
	local joinButton = Button.new({Text = "JOIN", Variant = "Secondary", Size = UDim2.fromOffset(66, 34), OnActivated = function()
		toast(context, "Pick a code lobby below, then enter its code here.", "Info")
	end})
	joinButton.Position = UDim2.new(1, -74, 0, 28)
	joinButton.Parent = codePanel
	local createButton = Button.new({Text = "CREATE MATCH", Variant = "Primary", Size = UDim2.new(.21, -16, 0, 46), OnActivated = function()
		if busy then return end
		busy = true
		openJoin = selectedAccess == "PUBLIC"
		local result = MatchSetupService:CreateFiveVFiveLobby({Name = nameBox.Text, TeamSize = selectedSize, OpenJoin = openJoin, AccessType = selectedAccess, Password = selectedAccess == "CODE" and passBox.Text or "", Region = selectedRegionForQueue(), RegionMode = selectedRegion})
		busy = false
		if type(result) == "table" then
			toast(context, result.Message or "Lobby created.", result.Success and "Info" or "Error")
			current = result.Data or current
			if refresh then refresh() end
		end
	end})
	createButton.Position = UDim2.new(.79, 0, 0, 18)
	createButton.Parent = custom
	local accessButtons: {[string]: TextButton} = {}
	local function syncAccessPanels()
		setSelected(accessButtons, selectedAccess)
		codePanel.Visible = selectedAccess == "CODE"
	end
	for index, access in {"PUBLIC", "FRIENDS", "CODE"} do
		local button = Button.new({Text = access, Variant = access == selectedAccess and "Primary" or "Secondary", Size = UDim2.new(.11, -6, 0, 32), OnActivated = function()
			selectedAccess = access
			syncAccessPanels()
		end})
		button.Size = UDim2.new(.333, -8, 0, 34)
		button.Position = UDim2.new((index - 1) * .333, 10 + ((index - 1) * 2), 0, 28)
		button.Parent = accessPanel
		accessButtons[access] = button
	end
	for index, size in SIZE_OPTIONS do
		local button = Button.new({Text = tostring(size) .. "v" .. tostring(size), Variant = size == selectedSize and "Primary" or "Secondary", Size = UDim2.new(.075, -4, 0, 32), OnActivated = function()
			selectedSize = size
			syncSizeButtons()
			if syncModeSummary then syncModeSummary() end
		end})
		button.Size = UDim2.new(.2, -8, 0, 34)
		button.Position = UDim2.new((index - 1) * .2, 10 - ((index - 1) * 1), 0, 28)
		button.Parent = matchPanel
		customSizeButtons[size] = button
	end
	syncSizeButtons()
	syncAccessPanels()

	local playlists = panel(scroll, "Playlists", UDim2.fromOffset(0, 554), UDim2.new(.67, -8, 0, 114), false)
	label(playlists, "PLAYLISTS", UDim2.fromOffset(18, 12), UDim2.new(.4, 0, 0, 20), 11, Theme.Colors.White, Theme.Fonts.Strong)
	label(playlists, "VIEW ALL  >", UDim2.new(1, -98, 0, 12), UDim2.fromOffset(82, 20), 9, Theme.Colors.Silver, Theme.Fonts.Strong).TextXAlignment = Enum.TextXAlignment.Right
	for index, item in PLAYLISTS do
		local card = panel(playlists, "PlaylistCard", UDim2.new((index - 1) * .2, 18 - (index - 1) * 3, 0, 42), UDim2.new(.2, -12, 0, 56), false)
		card.BackgroundTransparency = .12
		card.BackgroundColor3 = item.Color:Lerp(Color3.new(0, 0, 0), .62)
		if item.Background then
			local bg = Instance.new("ImageLabel")
			bg.Name = "PlaylistBackground"
			bg.BackgroundTransparency = 1
			bg.Image = item.Background
			bg.ImageTransparency = .18
			bg.ScaleType = Enum.ScaleType.Crop
			bg.Size = UDim2.fromScale(1, 1)
			bg.ZIndex = card.ZIndex + 1
			bg.Parent = card
			local shade = Instance.new("Frame")
			shade.Name = "PlaylistShade"
			shade.BackgroundColor3 = Theme.Colors.Black
			shade.BackgroundTransparency = .34
			shade.BorderSizePixel = 0
			shade.Size = UDim2.fromScale(1, 1)
			shade.ZIndex = card.ZIndex + 2
			shade.Parent = card
		end
		stroke(card, item.Color, index == 1 and .08 or .45, index == 1 and 2 or 1)
		local name = label(card, item.Name, UDim2.fromOffset(16, 8), UDim2.new(1, -32, 0, 20), 13, Theme.Colors.White, Theme.Fonts.Display)
		name.ZIndex = card.ZIndex + 3
		local sizeLabel = label(card, item.Size, UDim2.fromOffset(16, 31), UDim2.new(1, -32, 0, 18), 10, Theme.Colors.Electric, Theme.Fonts.Strong)
		sizeLabel.ZIndex = card.ZIndex + 3
	end

	local featured = panel(scroll, "FeaturedArena", UDim2.new(.67, 10, 0, 574), UDim2.new(.33, -10, 0, 200), false)
	local arenaArt = Instance.new("Frame")
	arenaArt.BackgroundColor3 = Color3.fromHex("091108")
	arenaArt.BorderSizePixel = 0
	arenaArt.Position = UDim2.fromOffset(14, 14)
	arenaArt.Size = UDim2.new(1, -28, 0, 96)
	arenaArt.ClipsDescendants = true
	arenaArt.Parent = featured
	corner(arenaArt, 8)
	local arenaImage = Instance.new("ImageLabel")
	arenaImage.Name = "VoltraParkImage"
	arenaImage.BackgroundTransparency = 1
	arenaImage.Image = FEATURED_ARENA.Background
	arenaImage.ImageTransparency = .08
	arenaImage.ScaleType = Enum.ScaleType.Crop
	arenaImage.Size = UDim2.fromScale(1, 1)
	arenaImage.Parent = arenaArt
	local arenaShade = Instance.new("Frame")
	arenaShade.BackgroundColor3 = Theme.Colors.Black
	arenaShade.BackgroundTransparency = .32
	arenaShade.BorderSizePixel = 0
	arenaShade.Size = UDim2.fromScale(1, 1)
	arenaShade.Parent = arenaArt
	stroke(arenaArt, Theme.Colors.Electric, .18, 1)
	label(featured, "FEATURED ARENA", UDim2.fromOffset(16, 122), UDim2.new(1, -32, 0, 18), 10, Theme.Colors.White, Theme.Fonts.Strong)
	label(featured, FEATURED_ARENA.Name, UDim2.fromOffset(16, 142), UDim2.new(1, -32, 0, 22), 16, Theme.Colors.White, Theme.Fonts.Display)
	label(featured, FEATURED_ARENA.Size, UDim2.fromOffset(16, 166), UDim2.new(1, -32, 0, 18), 10, Theme.Colors.Silver, Theme.Fonts.Body)

	local football = panel(scroll, "ImmediateFootball", UDim2.fromOffset(0, 884), UDim2.new(1, 0, 0, 118), false)
	label(football, "IMMEDIATE FOOTBALL", UDim2.fromOffset(18, 14), UDim2.new(.32, 0, 0, 22), 14, Theme.Colors.White, Theme.Fonts.Display)
	label(football, "Configure an AI match or work on your finishing.", UDim2.fromOffset(18, 42), UDim2.new(.4, 0, 0, 20), 9, Theme.Colors.Silver, Theme.Fonts.Body)
	local quickMatch = Button.new({Text = "QUICK MATCH", Variant = "Primary", Size = UDim2.fromOffset(176, 42), OnActivated = function() context.Navigate("MatchSetup") end})
	quickMatch.Position = UDim2.new(1, -568, 0, 38)
	quickMatch.Parent = football
	local training = Button.new({Text = "TRAINING", Variant = "Secondary", Size = UDim2.fromOffset(166, 42), OnActivated = function() context.Navigate("Shooting") end})
	training.Position = UDim2.new(1, -374, 0, 38)
	training.Parent = football
	local shooting = Button.new({Text = "SHOOTING PRACTICE", Variant = "Secondary", Size = UDim2.fromOffset(176, 42), OnActivated = function() context.Navigate("Shooting") end})
	shooting.Position = UDim2.new(1, -190, 0, 38)
	shooting.Parent = football

	local servers = panel(scroll, "AvailableServers", UDim2.fromOffset(0, 718), UDim2.new(1, 0, 0, 150), false)
	label(servers, "OPEN LOBBIES", UDim2.fromOffset(18, 14), UDim2.new(.4, 0, 0, 22), 14, Theme.Colors.White, Theme.Fonts.Display)
	local searchBox = inputBox(servers, "", "Search server name...", UDim2.new(.36, 0, 0, 14), UDim2.new(.28, -8, 0, 36))
	local searchButton = Button.new({Text = "SEARCH", Variant = "Secondary", Size = UDim2.new(.1, -8, 0, 36), OnActivated = function()
		if refresh then refresh() end
	end})
	searchButton.Position = UDim2.new(.64, 4, 0, 14)
	searchButton.Parent = servers
	local serverFooter = label(servers, "0 SERVERS", UDim2.new(.76, 0, 0, 14), UDim2.new(.22, 0, 0, 36), 10, Theme.Colors.Muted, Theme.Fonts.Strong)
	serverFooter.TextXAlignment = Enum.TextXAlignment.Right
	local listFrame = Instance.new("Frame")
	listFrame.BackgroundTransparency = 1
	listFrame.Position = UDim2.fromOffset(18, 62)
	listFrame.Size = UDim2.new(1, -36, 0, 72)
	listFrame.Parent = servers

	local lobbyStatus = label(summary, "NO ACTIVE LOBBY", UDim2.fromOffset(16, 104), UDim2.new(1, -32, 0, 18), 10, Theme.Colors.Muted, Theme.Fonts.Strong)
	local startMatch = Button.new({Text = "START MATCH", Variant = "Secondary", Size = UDim2.new(.46, -8, 0, 34), OnActivated = function()
		if not canStartLobby(current) then toast(context, "Fill both teams evenly before starting.", "Error"); return end
		local result = MatchSetupService:StartFiveVFiveLobby()
		if type(result) == "table" then
			toast(context, result.Message or "Start requested.", result.Success and "Reward" or "Error")
			current = result.Data or current
		end
	end})
	startMatch.Position = UDim2.new(.04, 0, 1, -44)
	startMatch.Parent = party
	local leaveLobby = Button.new({Text = "LEAVE", Variant = "Secondary", Size = UDim2.new(.46, -8, 0, 34), OnActivated = function()
		local result = MatchSetupService:LeaveFiveVFiveQueue()
		if type(result) == "table" then
			toast(context, result.Message or "Left lobby.", result.Success and "Info" or "Error")
			current = result.Data or current
			if refresh then refresh() end
		end
	end})
	leaveLobby.Position = UDim2.new(.5, 8, 1, -44)
	leaveLobby.Parent = party

	syncModeSummary = function()
		local statText = tostring(selectedSize) .. "v" .. tostring(selectedSize) .. " " .. (selectedMode == "RANKED" and "Ranked" or "Casual")
		local value = modeStat:FindFirstChildWhichIsA("TextLabel", true)
		local labels = {}
		for _, child in modeStat:GetDescendants() do
			if child:IsA("TextLabel") then table.insert(labels, child) end
		end
		if labels[2] then labels[2].Text = statText elseif value then value.Text = statText end
	end

	local function syncAllSizeButtons()
		syncSizeButtons()
		for size, button in customSizeButtons do
			Button.setPrimary(button, size == selectedSize)
		end
		if syncModeSummary then syncModeSummary() end
	end
	for size, button in sizeButtons do
		button.Activated:Connect(function()
			selectedSize = size
			syncAllSizeButtons()
		end)
	end
	syncAllSizeButtons()

	local function renderParty()
		for _, child in partyRows:GetChildren() do child:Destroy() end
		local players = type(current.Players) == "table" and current.Players or {}
		if #players <= 0 then
			players = {
				{UserId = Players.LocalPlayer.UserId, DisplayName = Players.LocalPlayer.DisplayName, Name = Players.LocalPlayer.Name},
			}
		end
		partyCount.Text = tostring(math.min(#players, 3)) .. " / 3"
		for index = 1, math.min(3, #players) do
			local player = players[index]
			local team = assignedTeam(current, player.UserId)
			local row = Instance.new("Frame")
			row.BackgroundColor3 = team == "Home" and Color3.fromHex("161F0E") or team == "Away" and Color3.fromHex("0E1424") or Color3.fromHex("111411")
			row.BackgroundTransparency = .05
			row.BorderSizePixel = 0
			row.Position = UDim2.fromOffset(0, (index - 1) * 34)
			row.Size = UDim2.new(1, 0, 0, 29)
			row.Parent = partyRows
			corner(row, 6)
			local avatar = Instance.new("Frame")
			avatar.BackgroundColor3 = team == "Away" and Color3.fromHex("4B86FF") or Theme.Colors.Electric
			avatar.BorderSizePixel = 0
			avatar.Position = UDim2.fromOffset(8, 5)
			avatar.Size = UDim2.fromOffset(22, 22)
			avatar.Parent = row
			corner(avatar, 11)
			label(row, displayName(player), UDim2.fromOffset(40, 0), UDim2.new(1, -142, 1, 0), 10, Theme.Colors.White, Theme.Fonts.Strong)
			label(row, team and string.upper(team) or "READY", UDim2.new(1, -94, 0, 0), UDim2.fromOffset(42, 29), 8, team == "Away" and Color3.fromHex("7EB1FF") or Theme.Colors.Electric, Theme.Fonts.Strong)
			if current.IsHost == true and type(current.Players) == "table" then
				local home = Button.new({Text = "H", Variant = team == "Home" and "Primary" or "Secondary", Size = UDim2.fromOffset(24, 22), OnActivated = function()
					local result = MatchSetupService:AssignFiveVFiveLobbyPlayer({UserId = player.UserId, Team = "Home"})
					if type(result) == "table" then current = result.Data or current; renderParty() end
				end})
				home.Position = UDim2.new(1, -58, 0, 4)
				home.Parent = row
				local away = Button.new({Text = "A", Variant = team == "Away" and "Primary" or "Secondary", Size = UDim2.fromOffset(24, 22), OnActivated = function()
					local result = MatchSetupService:AssignFiveVFiveLobbyPlayer({UserId = player.UserId, Team = "Away"})
					if type(result) == "table" then current = result.Data or current; renderParty() end
				end})
				away.Position = UDim2.new(1, -30, 0, 4)
				away.Parent = row
			end
		end
	end

	local function renderCurrent(data: any?)
		current = data or current or {}
		renderWeeklyObjectives(current.WeeklyObjectives)
		local status = tostring(current.Status or "Idle")
		local teamSize = tonumber(current.TeamSize) or selectedSize
		local homeCount = teamCount(current, "Home")
		local awayCount = teamCount(current, "Away")
		local inLobby = status == "Hosting" or status == "InLobby"
		if inLobby then
			lobbyStatus.Text = string.format("%s  /  HOME %d-%d AWAY  /  %dv%d", tostring(current.Name or "PLAY Lobby"), homeCount, awayCount, teamSize, teamSize)
		elseif status == "Rejoin" then
			lobbyStatus.Text = "PLAY MATCH IN PROGRESS"
		else
			lobbyStatus.Text = "NO ACTIVE LOBBY"
		end
		if status == "Matched" then
			queuedPresentationActive = true
			if not queuedMatchRevealShown then
				queuedMatchRevealShown = true
				PlayQueuePresentation.ShowMatchFound(context.Root or group, current.Match or current, function() end)
			end
		elseif queuedPresentationActive and status == "Searching" then
			PlayQueuePresentation.UpdateSearching(context.Root or group, current)
		elseif queuedPresentationActive and inLobby then
			PlayQueuePresentation.UpdateSearching(context.Root or group, current)
			local playerCount = tonumber(current.PlayerCount) or #(type(current.Players) == "table" and current.Players or {})
			if playerCount >= 2 and not queuedMatchRevealShown then
				queuedMatchRevealShown = true
				PlayQueuePresentation.ShowMatchFound(context.Root or group, current, function() end)
			end
		end
		local canStart = current.IsHost == true and canStartLobby(current)
		party.Visible = inLobby
		startMatch.Visible = inLobby and current.IsHost == true
		startMatch.Active = canStart
		startMatch.Text = canStart and "START MATCH" or ("NEED " .. tostring(teamSize) .. "V" .. tostring(teamSize))
		Button.setPrimary(startMatch, canStart)
		leaveLobby.Visible = inLobby
		renderParty()
	end

	local function renderList()
		for _, child in listFrame:GetChildren() do child:Destroy() end
		serverFooter.Text = tostring(#lobbyList) .. (#lobbyList == 1 and " SERVER" or " SERVERS")
		if #lobbyList <= 0 then
			label(listFrame, "No open servers found.", UDim2.fromOffset(0, 8), UDim2.new(1, 0, 0, 28), 11, Theme.Colors.Muted, Theme.Fonts.Strong)
			return
		end
		for index = 1, math.min(3, #lobbyList) do
			local lobby = lobbyList[index]
			local row = panel(listFrame, "ServerRow", UDim2.new((index - 1) * .333, (index - 1) * 8, 0, 0), UDim2.new(.333, -8, 0, 64), false)
			row.BackgroundTransparency = .12
			local teamSize = tonumber(lobby.TeamSize) or 5
			label(row, tostring(lobby.Name or "PLAY Lobby"), UDim2.fromOffset(12, 6), UDim2.new(1, -102, 0, 22), 11, Theme.Colors.White, Theme.Fonts.Strong)
			label(row, string.format("%d/%d  /  %dv%d%s", tonumber(lobby.PlayerCount) or 0, tonumber(lobby.RequiredPlayers) or teamSize * 2, teamSize, teamSize, lobby.HasPassword and "  /  LOCKED" or ""), UDim2.fromOffset(12, 30), UDim2.new(1, -102, 0, 18), 9, Theme.Colors.Silver, Theme.Fonts.Body)
			local alreadyInLobby = currentLobbyId(current) == tostring(lobby.LobbyId or "")
			local inOtherLobby = currentLobbyId(current) ~= "" and not alreadyInLobby
			local join = Button.new({Text = alreadyInLobby and "HERE" or inOtherLobby and "BUSY" or "JOIN", Variant = (alreadyInLobby or inOtherLobby) and "Secondary" or "Primary", Size = UDim2.fromOffset(72, 34), OnActivated = function()
				if alreadyInLobby then return end
				if inOtherLobby then toast(context, "Leave your current PLAY lobby before joining another.", "Info"); return end
				local result = MatchSetupService:JoinFiveVFiveLobby({LobbyId = lobby.LobbyId, JobId = lobby.JobId, Password = passBox.Text})
				if type(result) == "table" then
					toast(context, result.Message or "Join requested.", result.Success and "Info" or "Error")
					current = result.Data or current
					renderCurrent(current)
					if refresh then refresh() end
				end
			end})
			join.Position = UDim2.new(1, -84, 0, 15)
			join.Parent = row
		end
	end

	refresh = function()
		local status = MatchSetupService:GetFiveVFiveQueue()
		if type(status) == "table" and status.Success then renderCurrent(status.Data) end
		local listed = MatchSetupService:ListFiveVFiveLobbies(searchBox.Text)
		if type(listed) == "table" and listed.Success and type(listed.Data) == "table" then
			lobbyList = listed.Data.Lobbies or {}
			renderList()
		end
	end

	local alive = true
	group.Destroying:Connect(function() alive = false end)
	task.spawn(function()
		while alive do
			if group.Visible and (not context.IsCurrentPage or context.IsCurrentPage("Play") or context.IsCurrentPage("FiveVFive")) and refresh then refresh() end
			task.wait(3)
		end
	end)

	renderCurrent(nil)
	if refresh then refresh() end
	return group
end

return Page

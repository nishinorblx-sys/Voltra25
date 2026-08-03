--!strict

local Players = game:GetService("Players")
local TeleportService = game:GetService("TeleportService")
local TweenService = game:GetService("TweenService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Theme = require(ReplicatedStorage.VTR.Shared.Theme)
local Button = require(script.Parent.Button)
local UIMotionService = require(script.Parent.Parent.Services.UIMotionService)

local Presentation = {}
local OVERLAY_NAME = "VTRPlayQueuePresentation"
local SCREEN_NAME = "VTRPlayQueueScreen"

local function overlayParent(_root: Instance): ScreenGui
	local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")
	local gui = playerGui:FindFirstChild(SCREEN_NAME)
	if gui and gui:IsA("ScreenGui") then
		return gui
	end
	if gui then gui:Destroy() end
	gui = Instance.new("ScreenGui")
	gui.Name = SCREEN_NAME
	gui.IgnoreGuiInset = true
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 2500
	gui.Parent = playerGui
	return gui
end

local function corner(parent: Instance, radius: number)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, radius)
	c.Parent = parent
	return c
end

local function stroke(parent: Instance, color: Color3, transparency: number?, thickness: number?)
	local s = Instance.new("UIStroke")
	s.Color = color
	s.Transparency = transparency or .2
	s.Thickness = thickness or 1
	s.Parent = parent
	return s
end

local function text(parent: Instance, value: string, position: UDim2, size: UDim2, font: Enum.Font, textSize: number, color: Color3, z: number): TextLabel
	local item = Instance.new("TextLabel")
	item.BackgroundTransparency = 1
	item.Position = position
	item.Size = size
	item.Text = value
	item.TextColor3 = color
	item.TextSize = textSize
	item.Font = font
	item.TextWrapped = true
	item.TextTruncate = Enum.TextTruncate.AtEnd
	item.TextXAlignment = Enum.TextXAlignment.Center
	item.TextYAlignment = Enum.TextYAlignment.Center
	item.ZIndex = z
	item.Parent = parent
	return item
end

local function playerLabel(entry: any): string
	local display = tostring(type(entry) == "table" and (entry.DisplayName or entry.Name) or "PLAYER")
	if display == "" then display = "PLAYER" end
	return string.upper(display)
end

local function archetype(entry: any): string
	local value = tostring(type(entry) == "table" and (entry.PlayArchetype or (entry.PlayBuilder and entry.PlayBuilder.Archetype)) or "AllRounder")
	if value == "" then value = "AllRounder" end
	return string.upper(value:gsub("(%l)(%u)", "%1 %2"))
end

local function overall(entry: any): number
	return math.clamp(math.floor(tonumber(type(entry) == "table" and entry.PlayOverall) or 65), 1, 99)
end

local function derivedStats(entry: any): (number, number, number)
	local ovr = overall(entry)
	local kind = tostring(type(entry) == "table" and (entry.PlayArchetype or (entry.PlayBuilder and entry.PlayBuilder.Archetype)) or "")
	if kind == "Finisher" then return math.min(99, ovr + 6), ovr, math.max(1, ovr - 8) end
	if kind == "Playmaker" then return math.max(1, ovr - 2), math.min(99, ovr + 7), math.max(1, ovr - 5) end
	if kind == "Defender" then return math.max(1, ovr - 9), math.max(1, ovr - 1), math.min(99, ovr + 8) end
	if kind == "Speedster" then return math.min(99, ovr + 4), math.max(1, ovr - 3), math.max(1, ovr - 7) end
	return ovr, ovr, ovr
end

local function destroyExisting(root: Instance)
	local old = overlayParent(root):FindFirstChild(OVERLAY_NAME)
	if old then old:Destroy() end
end

local function base(root: Instance, modeLabel: string): Frame
	destroyExisting(root)
	local parent = overlayParent(root)
	local overlay = Instance.new("Frame")
	overlay.Name = OVERLAY_NAME
	overlay.BackgroundColor3 = Theme.Colors.Black
	overlay.BackgroundTransparency = 0
	overlay.BorderSizePixel = 0
	overlay.Size = UDim2.fromScale(1, 1)
	overlay.ZIndex = 250
	overlay.Parent = parent

	local wash = Instance.new("Frame")
	wash.BackgroundColor3 = Color3.fromHex("081006")
	wash.BackgroundTransparency = .04
	wash.BorderSizePixel = 0
	wash.Position = UDim2.fromScale(.055, .075)
	wash.Size = UDim2.fromScale(.89, .85)
	wash.ZIndex = 251
	wash.Parent = overlay
	corner(wash, 10)
	stroke(wash, Theme.Colors.Electric, .55, 1)

	for index = 1, 5 do
		local slash = Instance.new("Frame")
		slash.BackgroundColor3 = index % 2 == 0 and Theme.Colors.Electric or Color3.fromHex("222A20")
		slash.BackgroundTransparency = index % 2 == 0 and .62 or .2
		slash.BorderSizePixel = 0
		slash.AnchorPoint = Vector2.new(.5, .5)
		slash.Position = UDim2.fromScale(.08 + index * .2, .5)
		slash.Rotation = 25
		slash.Size = UDim2.fromScale(.045, 1.35)
		slash.ZIndex = 252
		slash.Parent = overlay
	end

	text(overlay, "VTR X  /  PLAY QUEUE  /  " .. string.upper(modeLabel), UDim2.fromScale(.08, .095), UDim2.fromScale(.84, .035), Theme.Fonts.Strong, 10, Theme.Colors.Electric, 254)
	return overlay
end

function Presentation.Cancel(root: Instance)
	pcall(function() TeleportService:SetTeleportGui(nil) end)
	local parent = overlayParent(root)
	local overlay = parent:FindFirstChild(OVERLAY_NAME)
	if overlay and overlay:IsA("Frame") then
		UIMotionService.CancelAll(overlay)
		UIMotionService.Tween(overlay, "exit", {BackgroundTransparency = 1}, "Micro", function()
			if overlay.Parent then overlay:Destroy() end
			if parent.Parent and not parent:FindFirstChild(OVERLAY_NAME) then parent:Destroy() end
		end)
	end
end

function Presentation.StartSearching(root: Instance, modeLabel: string, onCancel: (() -> ())?): Frame
	local overlay = base(root, modeLabel)
	overlay:SetAttribute("VTRPlayQueueState", "Searching")
	local title = text(overlay, "FINDING YOUR MATCH", UDim2.fromScale(.15, .23), UDim2.fromScale(.7, .075), Theme.Fonts.Display, 32, Theme.Colors.White, 255)
	local detail = text(overlay, "SCANNING OPEN STREET COURTS", UDim2.fromScale(.2, .31), UDim2.fromScale(.6, .04), Theme.Fonts.Strong, 9, Theme.Colors.Muted, 255)
	local count = text(overlay, "PLAYERS FOUND  1 / " .. tostring((tonumber(modeLabel:match("^(%d+)")) or 5) * 2), UDim2.fromScale(.25, .58), UDim2.fromScale(.5, .05), Theme.Fonts.Display, 18, Theme.Colors.White, 255)
	count.Name = "QueueCount"
	local scanner = Instance.new("Frame")
	scanner.AnchorPoint = Vector2.new(.5, .5)
	scanner.BackgroundColor3 = Theme.Colors.Electric
	scanner.BorderSizePixel = 0
	scanner.Position = UDim2.fromScale(.5, .47)
	scanner.Size = UDim2.fromOffset(190, 3)
	scanner.ZIndex = 255
	scanner.Parent = overlay
	local glow = stroke(scanner, Theme.Colors.White, .58, 6)
	glow.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	local core = Instance.new("Frame")
	core.AnchorPoint = Vector2.new(.5, .5)
	core.BackgroundColor3 = Theme.Colors.Black
	core.BorderSizePixel = 0
	core.Position = UDim2.fromScale(.5, .47)
	core.Rotation = 45
	core.Size = UDim2.fromOffset(78, 78)
	core.ZIndex = 256
	core.Parent = overlay
	stroke(core, Theme.Colors.Electric, .05, 2)
	local mark = text(core, "V", UDim2.fromScale(0, 0), UDim2.fromScale(1, 1), Theme.Fonts.Display, 34, Theme.Colors.Electric, 257)
	mark.Rotation = -45
	local cancel = Button.new({Text = "CANCEL SEARCH", Variant = "Secondary", Size = UDim2.fromOffset(190, 42), OnActivated = function()
		if onCancel then onCancel() end
	end})
	cancel.AnchorPoint = Vector2.new(.5, .5)
	cancel.Position = UDim2.fromScale(.5, .74)
	cancel.ZIndex = 256
	cancel.Parent = overlay

	UIMotionService.StartAmbient(overlay, "playScanner", function()
		local tween = TweenService:Create(scanner, TweenInfo.new(.75, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), {Size = UDim2.fromOffset(560, 3), BackgroundTransparency = .2})
		tween:Play()
		return function() tween:Cancel() end
	end)
	UIMotionService.StartAmbient(overlay, "playCore", function()
		local tween = TweenService:Create(core, TweenInfo.new(1.1, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), {Rotation = 225})
		tween:Play()
		return function() tween:Cancel() end
	end)
	UIMotionService.StartAmbient(overlay, "playTitle", function()
		local tween = TweenService:Create(title, TweenInfo.new(.8, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), {TextColor3 = Theme.Colors.Electric})
		tween:Play()
		return function() tween:Cancel() end
	end)
	local started = os.clock()
	task.spawn(function()
		while overlay.Parent do
			local seconds = math.floor(os.clock() - started)
			detail.Text = "SCANNING OPEN STREET COURTS  " .. string.rep(".", seconds % 4 + 1)
			task.wait(.25)
		end
	end)
	return overlay
end

function Presentation.UpdateSearching(root: Instance, lobby: any)
	local overlay = overlayParent(root):FindFirstChild(OVERLAY_NAME)
	if not overlay or not overlay:IsA("Frame") then return end
	if overlay:GetAttribute("VTRPlayQueueState") ~= "Searching" then return end
	local countLabel = overlay:FindFirstChild("QueueCount", true)
	if countLabel and countLabel:IsA("TextLabel") then
		local playerCount = tonumber(lobby and lobby.PlayerCount) or #(type(lobby and lobby.Players) == "table" and lobby.Players or {})
		local required = tonumber(lobby and lobby.RequiredPlayers) or ((tonumber(lobby and lobby.TeamSize) or 5) * 2)
		countLabel.Text = "PLAYERS FOUND  " .. tostring(playerCount) .. " / " .. tostring(required)
	end
end

local function card(parent: Instance, entry: any, side: string, x: number, accent: Color3)
	local panel = Instance.new("Frame")
	panel.BackgroundColor3 = Color3.fromHex("101410")
	panel.BackgroundTransparency = .03
	panel.BorderSizePixel = 0
	panel.Position = UDim2.fromScale(x, .31)
	panel.Size = UDim2.fromScale(.28, .36)
	panel.ZIndex = 256
	panel.Parent = parent
	corner(panel, 9)
	stroke(panel, accent, .12, 2)
	text(panel, side, UDim2.fromScale(.08, .04), UDim2.fromScale(.84, .06), Theme.Fonts.Strong, 9, accent, 257)
	text(panel, playerLabel(entry), UDim2.fromScale(.08, .15), UDim2.fromScale(.84, .1), Theme.Fonts.Display, 20, Theme.Colors.White, 257)
	text(panel, archetype(entry), UDim2.fromScale(.08, .255), UDim2.fromScale(.84, .06), Theme.Fonts.Strong, 8, Theme.Colors.Muted, 257)
	local ovr = text(panel, tostring(overall(entry)), UDim2.fromScale(.28, .36), UDim2.fromScale(.44, .2), Theme.Fonts.Display, 44, Theme.Colors.Electric, 257)
	ovr:SetAttribute("VTRKeepLineupNumberStack", true)
	text(panel, "OVERALL", UDim2.fromScale(.3, .55), UDim2.fromScale(.4, .05), Theme.Fonts.Strong, 8, Theme.Colors.Muted, 257)
	local att, mid, def = derivedStats(entry)
	for index, stat in {{ "ATT", att }, { "MID", mid }, { "DEF", def }} do
		local sx = .11 + (index - 1) * .28
		text(panel, stat[1], UDim2.fromScale(sx, .72), UDim2.fromScale(.22, .05), Theme.Fonts.Strong, 8, Theme.Colors.Muted, 257)
		local value = text(panel, tostring(stat[2]), UDim2.fromScale(sx, .78), UDim2.fromScale(.22, .08), Theme.Fonts.Display, 18, Theme.Colors.Silver, 257)
		value:SetAttribute("VTRKeepLineupNumberStack", true)
	end
	return panel
end

local function findLocalAndOpponent(lobby: any): (any, any)
	local players = type(lobby and lobby.Players) == "table" and lobby.Players or {}
	local localUserId = Players.LocalPlayer.UserId
	local mine = players[1]
	local opponent = players[2] or players[1]
	for _, entry in players do
		if tonumber(entry.UserId) == localUserId then mine = entry else opponent = entry end
	end
	return mine or {DisplayName = Players.LocalPlayer.DisplayName, Name = Players.LocalPlayer.Name, PlayOverall = 65}, opponent or {DisplayName = "OPPONENT", PlayOverall = 65}
end

function Presentation.ShowMatchFound(root: Instance, lobby: any, onComplete: (() -> ())?)
	local overlay = overlayParent(root):FindFirstChild(OVERLAY_NAME)
	if overlay and overlay:IsA("Frame") and overlay:GetAttribute("VTRPlayQueueState") == "Matched" then return end
	local teamSize = tonumber(lobby and lobby.TeamSize) or 5
	local modeLabel = tostring(teamSize) .. "v" .. tostring(teamSize)
	overlay = overlay and overlay:IsA("Frame") and overlay or base(root, modeLabel)
	overlay:SetAttribute("VTRPlayQueueState", "Matched")
	for _, child in overlay:GetChildren() do
		if child:IsA("GuiObject") then child:Destroy() end
	end
	overlay.BackgroundTransparency = 0
	overlay.BackgroundColor3 = Theme.Colors.Black
	text(overlay, "MATCH FOUND", UDim2.fromScale(.15, .09), UDim2.fromScale(.7, .07), Theme.Fonts.Display, 34, Theme.Colors.Electric, 255)
	text(overlay, "PLAY " .. string.upper(modeLabel) .. "  /  STREET COURT LOCKED", UDim2.fromScale(.2, .16), UDim2.fromScale(.6, .035), Theme.Fonts.Strong, 9, Theme.Colors.Muted, 255)
	local mine, opponent = findLocalAndOpponent(lobby)
	card(overlay, mine, "YOUR PLAYER", .13, Theme.Colors.Electric)
	card(overlay, opponent, "MATCHUP", .59, Color3.fromHex("4B86FF"))
	local vs = text(overlay, "VS", UDim2.fromScale(.43, .42), UDim2.fromScale(.14, .12), Theme.Fonts.Display, 34, Theme.Colors.White, 258)
	vs.TextTransparency = 1
	task.delay(.15, function()
		if vs.Parent then TweenService:Create(vs, TweenInfo.new(.22), {TextTransparency = 0, TextColor3 = Theme.Colors.Electric}):Play() end
	end)
	local required = tonumber(lobby and lobby.RequiredPlayers) or teamSize * 2
	local playerCount = tonumber(lobby and lobby.PlayerCount) or #(type(lobby and lobby.Players) == "table" and lobby.Players or {})
	local status = text(overlay, playerCount >= required and "FULL LOBBY  /  READY TO LAUNCH" or ("PLAYERS FOUND  " .. tostring(playerCount) .. " / " .. tostring(required)), UDim2.fromScale(.22, .76), UDim2.fromScale(.56, .05), Theme.Fonts.Display, 16, Theme.Colors.White, 257)
	status.TextTransparency = 1
	task.delay(.65, function()
		if status.Parent then TweenService:Create(status, TweenInfo.new(.25), {TextTransparency = 0}):Play() end
	end)
	task.delay(3.2, function()
		if overlay and overlay.Parent then
			if onComplete then
				onComplete()
			end
			Presentation.Cancel(root)
		end
	end)
end

return Presentation

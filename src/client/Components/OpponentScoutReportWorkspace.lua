--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Theme = require(ReplicatedStorage.VTR.Shared.Theme)
local FormationConfig = require(ReplicatedStorage.VTR.Shared.FormationConfig)
local BadgePreview = require(script.Parent.BadgePreview)
local Button = require(script.Parent.Button)
local PlayerPortrait = require(script.Parent.PlayerPortrait)
local Visual = require(script.Parent.ClubVisualComponents)

local Workspace = {}

local DEFAULT_BADGE = { PrimaryColor = "B7FF1A", SecondaryColor = "050505", AccentColor = "D9D9D9", BadgePreset = "Modern", BadgeShape = "Shield", BadgeSymbol = "Football", BadgeColorBehavior = "Tri Color" }

local function playerFace(parent: Instance, player: any, size: number): GuiObject
	if type(player.PortraitSeed) == "number" and type(player.Appearance) == "table" then
		return PlayerPortrait.new({ Parent = parent, Player = { Name = player.Name, displayName = player.Name, portraitSeed = player.PortraitSeed, appearance = player.Appearance }, Size = UDim2.fromOffset(size, size), Circular = true })
	end
	local fallback = Instance.new("Frame") fallback.BackgroundColor3 = Color3.fromRGB(32, 49, 41) fallback.BorderSizePixel = 0 fallback.Size = UDim2.fromOffset(size, size) fallback.Parent = parent
	local corner = Instance.new("UICorner") corner.CornerRadius = UDim.new(1, 0) corner.Parent = fallback
	local initials = Visual.Label(fallback, string.upper(string.sub(tostring(player.Name or "?"), 1, 1)), UDim2.new(), UDim2.fromScale(1, 1), math.floor(size * .35), Theme.Colors.Electric, Theme.Fonts.Display)
	initials.TextXAlignment = Enum.TextXAlignment.Center initials.TextYAlignment = Enum.TextYAlignment.Center
	return fallback
end

local function formationPitch(parent: Instance, fixture: any, position: UDim2, size: UDim2): Frame
	local pitch = Instance.new("Frame") pitch.Name = "OpponentFormationField" pitch.BackgroundColor3 = Color3.fromRGB(17, 52, 33) pitch.BorderSizePixel = 0 pitch.Position = position pitch.Size = size pitch.Parent = parent
	local corner = Instance.new("UICorner") corner.CornerRadius = UDim.new(0, 8) corner.Parent = pitch
	local stroke = Instance.new("UIStroke") stroke.Color = Color3.fromRGB(79, 132, 96) stroke.Thickness = 1 stroke.Parent = pitch
	local halfway = Instance.new("Frame") halfway.BackgroundColor3 = stroke.Color halfway.BorderSizePixel = 0 halfway.Position = UDim2.new(0, 7, .5, 0) halfway.Size = UDim2.new(1, -14, 0, 1) halfway.Parent = pitch
	for index, slot in FormationConfig.IterSlots(tostring(fixture.Formation or "4-3-3")) do
		local dot = Instance.new("Frame") dot.Name = "OpponentFormationDot" dot.AnchorPoint = Vector2.new(.5, .5) dot.BackgroundColor3 = index == 1 and Theme.Colors.Warning or Color3.fromRGB(84, 216, 255) dot.BorderSizePixel = 0 dot.Position = UDim2.fromScale(slot.X, slot.Y) dot.Size = UDim2.fromOffset(10, 10) dot.Parent = pitch
		local round = Instance.new("UICorner") round.CornerRadius = UDim.new(1, 0) round.Parent = dot
	end
	return pitch
end

local function reportList(parent: Instance, title: string, items: any, position: UDim2, size: UDim2, dotColor: Color3, prefix: string)
	local panel = Visual.CutCornerSurface(parent, size, dotColor, false) panel.Name = prefix .. "Panel" panel.Position = position
	Visual.Label(panel, title, UDim2.fromOffset(14, 10), UDim2.new(1, -28, 0, 18), 9, dotColor, Theme.Fonts.Display)
	for index = 1, 3 do
		local dot = Instance.new("Frame") dot.Name = prefix .. "Dot" dot.BackgroundColor3 = dotColor dot.BorderSizePixel = 0 dot.Position = UDim2.fromOffset(14, 38 + (index - 1) * 31) dot.Size = UDim2.fromOffset(9, 9) dot.Parent = panel
		dot:SetAttribute("VTRScoutReportIndex", index)
		local round = Instance.new("UICorner") round.CornerRadius = UDim.new(1, 0) round.Parent = dot
		local label = Visual.Label(panel, string.upper(tostring(items and items[index] or "REPORT PENDING")), UDim2.fromOffset(31, 32 + (index - 1) * 31), UDim2.new(1, -43, 0, 22), 7, Theme.Colors.Silver, Theme.Fonts.Strong)
		label.TextWrapped = true
	end
end

function Workspace.new(parent: Instance, props: any): Frame
	local fixture = props.Fixture or {}
	local mobile = props.Mobile == true
	local active = props.MatchdayActive == true
	local height = mobile and 662 or active and 386 or 342
	local root = Visual.TicketSurface(parent, UDim2.new(1, 0, 0, height), props.TaskFocused and Theme.Colors.Electric or Theme.Colors.Warning)
	root.Name = "RivalRevealSection"
	root:SetAttribute("VTRCompetitionTask", props.TaskFocused and "analyse_opponent" or "")
	Visual.Label(root, props.TaskFocused and "TASK DESTINATION  •  OPPONENT SCOUT REPORT" or "OPPONENT SCOUT REPORT", UDim2.fromOffset(20, 10), UDim2.new(1, -40, 0, 18), 8, Theme.Colors.Electric, Theme.Fonts.Strong)
	local opponent = string.upper(tostring(fixture.OpponentTeamName or fixture.Opponent or props.EmptyTitle or "OPPONENT PENDING"))
	local badge = BadgePreview.new(root, type(fixture.OpponentBadgeIdentity) == "table" and fixture.OpponentBadgeIdentity or DEFAULT_BADGE, UDim2.fromOffset(94, 94))
	badge.Name = "OpponentTeamLogo" badge.Position = UDim2.fromOffset(20, 39)
	Visual.Label(root, opponent, UDim2.fromOffset(126, 41), mobile and UDim2.new(1, -146, 0, 45) or UDim2.new(.28, -10, 0, 45), mobile and 17 or 19, Theme.Colors.White, Theme.Fonts.Display).TextWrapped = true
	Visual.Label(root, tostring(fixture.OpponentOverall or "--") .. " TEAM OVR  •  " .. string.upper(tostring(fixture.TacticLabel or "SCOUTING")) .. "\n" .. string.upper(tostring(fixture.Formation or "4-3-3")) .. " EXPECTED SHAPE", UDim2.fromOffset(126, 88), mobile and UDim2.new(1, -146, 0, 45) or UDim2.new(.28, -10, 0, 45), 8, Theme.Colors.Electric, Theme.Fonts.Strong).TextWrapped = true
	local key = fixture.KeyPlayer or { Name = fixture.StarPlayerName or "KEY PLAYER PENDING", Position = "--", Overall = fixture.OpponentOverall }
	local keyTop = mobile and 145 or 150
	local keyPanel = Visual.CutCornerSurface(root, mobile and UDim2.new(1, -40, 0, 94) or UDim2.new(.31, -24, 0, 130), Color3.fromRGB(84, 216, 255), false)
	keyPanel.Name = "OpponentKeyPlayer" keyPanel.Position = mobile and UDim2.fromOffset(20, keyTop) or UDim2.fromOffset(20, keyTop)
	local portrait = playerFace(keyPanel, key, mobile and 66 or 76)
	portrait.Name = "OpponentKeyPlayerFace" portrait.Position = UDim2.fromOffset(12, mobile and 14 or 30)
	Visual.Label(keyPanel, "KEY PLAYER", UDim2.fromOffset(mobile and 90 or 100, 14), UDim2.new(1, mobile and -102 or -112, 0, 17), 7, Color3.fromRGB(84, 216, 255), Theme.Fonts.Strong)
	Visual.Label(keyPanel, string.upper(tostring(key.Name or "UNKNOWN")), UDim2.fromOffset(mobile and 90 or 100, 35), UDim2.new(1, mobile and -102 or -112, 0, 28), 11, Theme.Colors.White, Theme.Fonts.Display).TextWrapped = true
	Visual.Label(keyPanel, tostring(key.Position or "--") .. "  •  " .. tostring(key.Overall or "--") .. " OVR", UDim2.fromOffset(mobile and 90 or 100, mobile and 67 or 88), UDim2.new(1, mobile and -102 or -112, 0, 18), 7, Theme.Colors.Electric, Theme.Fonts.Strong)
	local pitchTop = mobile and 251 or 40
	formationPitch(root, fixture, mobile and UDim2.fromOffset(20, pitchTop) or UDim2.new(.33, 0, 0, pitchTop), mobile and UDim2.new(1, -40, 0, 166) or UDim2.new(.27, -10, 0, 238))
	local reportsTop = mobile and 429 or 40
	if mobile then
		reportList(root, "STRENGTHS", fixture.Strengths or { fixture.Strength }, UDim2.fromOffset(20, reportsTop), UDim2.new(.5, -25, 0, 132), Color3.fromRGB(74, 220, 172), "OpponentStrength")
		reportList(root, "WEAKNESSES", fixture.Weaknesses or { fixture.Weakness }, UDim2.new(.5, 5, 0, reportsTop), UDim2.new(.5, -25, 0, 132), Theme.Colors.Danger, "OpponentWeakness")
	else
		reportList(root, "STRENGTHS", fixture.Strengths or { fixture.Strength }, UDim2.new(.61, 0, 0, reportsTop), UDim2.new(.19, -10, 0, 238), Color3.fromRGB(74, 220, 172), "OpponentStrength")
		reportList(root, "WEAKNESSES", fixture.Weaknesses or { fixture.Weakness }, UDim2.new(.80, 0, 0, reportsTop), UDim2.new(.20, -20, 0, 238), Theme.Colors.Danger, "OpponentWeakness")
	end
	if active then
		local labels = { { "PLAY", "Manual" }, { "MANAGE", "Manage" }, { "SPECTATE", "Spectate" }, { "QUICK SIM", "QuickSim" } }
		for index, option in labels do
			local button = Button.new({ Text = option[1], Variant = index == 1 and "Primary" or "Secondary", Size = mobile and UDim2.new(.25, -14, 0, 36) or UDim2.fromOffset(126, 36), OnActivated = function() if props.OnStartMode then props.OnStartMode(option[2]) end end })
			button.Position = mobile and UDim2.new((index - 1) / 4, 10 + (index - 1) * 2, 0, 608) or UDim2.fromOffset(20 + (index - 1) * 136, 333)
			button.Parent = root
		end
	end
	return root
end

return Workspace

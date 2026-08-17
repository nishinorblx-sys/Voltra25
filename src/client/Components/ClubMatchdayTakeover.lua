--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Theme = require(ReplicatedStorage.VTR.Shared.Theme)
local BadgePreview = require(script.Parent.BadgePreview)
local Button = require(script.Parent.Button)
local UIMotionService = require(script.Parent.Parent.Services.UIMotionService)

local Component = {}

local function corner(parent: Instance, radius: number)
	local value = Instance.new("UICorner")
	value.CornerRadius = UDim.new(0, radius)
	value.Parent = parent
end

local function stroke(parent: Instance, color: Color3, transparency: number?)
	local value = Instance.new("UIStroke")
	value.Color = color
	value.Thickness = 1
	value.Transparency = transparency or 0
	value.Parent = parent
end

local function label(parent: Instance, text: string, position: UDim2, size: UDim2, textSize: number, color: Color3, font: Enum.Font, alignment: Enum.TextXAlignment?): TextLabel
	local value = Instance.new("TextLabel")
	value.BackgroundTransparency = 1
	value.Position = position
	value.Size = size
	value.Text = text
	value.TextColor3 = color
	value.TextSize = textSize
	value.Font = font
	value.TextXAlignment = alignment or Enum.TextXAlignment.Left
	value.TextTruncate = Enum.TextTruncate.AtEnd
	value.Parent = parent
	return value
end

local function rosterList(parent: Instance, team: any, side: string, position: UDim2, size: UDim2): Frame
	local panel = Instance.new("Frame")
	panel.Name = side .. "StartingXI"
	panel.BackgroundColor3 = Theme.Colors.Carbon
	panel.BorderSizePixel = 0
	panel.Position = position
	panel.Size = size
	panel:SetAttribute("VTRTeamSide", side)
	panel:SetAttribute("VTRPlayerCount", #(team.StartingXI or {}))
	panel.Parent = parent
	corner(panel, Theme.Radius.Large)
	stroke(panel, Theme.Colors.Border)

	label(panel, side == "HOME" and "YOUR STARTING XI" or "OPPONENT STARTING XI", UDim2.fromOffset(14, 10), UDim2.new(1, -28, 0, 18), 9, side == "HOME" and Theme.Colors.Electric or Theme.Colors.Warning, Theme.Fonts.Strong)
	label(panel, string.upper(tostring(team.Formation or "4-3-3")) .. "  •  " .. tostring(team.Overall or 0) .. " OVR", UDim2.fromOffset(14, 29), UDim2.new(1, -28, 0, 16), 7, Theme.Colors.Muted, Theme.Fonts.Strong)

	local rows = Instance.new("Frame")
	rows.Name = "StartingXIRows"
	rows.BackgroundTransparency = 1
	rows.Position = UDim2.fromOffset(10, 52)
	rows.Size = UDim2.new(1, -20, 1, -60)
	rows.Parent = panel
	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0, 2)
	layout.Parent = rows
	for index, player in team.StartingXI or {} do
		if index > 11 then break end
		local row = Instance.new("Frame")
		row.Name = side .. "StartingXIPlayer"
		row.BackgroundColor3 = index % 2 == 0 and Theme.Colors.Graphite or Theme.Colors.Gunmetal
		row.BackgroundTransparency = index % 2 == 0 and .12 or .28
		row.BorderSizePixel = 0
		row.Size = UDim2.new(1, 0, 0, 20)
		row.LayoutOrder = index
		row:SetAttribute("VTRPlayerId", tostring(player.PlayerId or ""))
		row.Parent = rows
		corner(row, Theme.Radius.Small)
		label(row, string.format("%02d", tonumber(player.Number) or index), UDim2.fromOffset(7, 0), UDim2.fromOffset(24, 20), 7, Theme.Colors.Muted, Theme.Fonts.Strong)
		label(row, string.upper(tostring(player.ShortName or player.Name or "UNKNOWN")), UDim2.fromOffset(34, 0), UDim2.new(1, -112, 1, 0), 8, Theme.Colors.White, Theme.Fonts.Strong)
		label(row, string.upper(tostring(player.Position or "--")), UDim2.new(1, -76, 0, 0), UDim2.fromOffset(28, 20), 7, Theme.Colors.Electric, Theme.Fonts.Strong, Enum.TextXAlignment.Center)
		label(row, tostring(player.Overall or 0), UDim2.new(1, -42, 0, 0), UDim2.fromOffset(32, 20), 8, Theme.Colors.White, Theme.Fonts.Display, Enum.TextXAlignment.Right)
	end
	return panel
end

local function addHeroTeam(hero: Instance, team: any, side: string, xScale: number, mobile: boolean)
	local badgeSize = mobile and 76 or 104
	local badge = BadgePreview.new(hero, team.BadgeIdentity or {}, UDim2.fromOffset(badgeSize, badgeSize))
	badge.Name = side .. "MatchdayBadge"
	badge.AnchorPoint = Vector2.new(.5, 0)
	badge.Position = UDim2.new(xScale, 0, 0, mobile and 30 or 22)
	badge.ZIndex = 4
	local nameWidth = mobile and .39 or .34
	local nameX = math.max(0, xScale - nameWidth / 2)
	local teamName = label(hero, string.upper(tostring(team.Name or "TEAM")), UDim2.new(nameX, 0, 0, mobile and 112 or 129), UDim2.new(nameWidth, 0, 0, 31), mobile and 12 or 16, Theme.Colors.White, Theme.Fonts.Display, Enum.TextXAlignment.Center)
	teamName.TextWrapped = true
	teamName.TextTruncate = Enum.TextTruncate.None
	label(hero, tostring(team.Formation or "4-3-3") .. "  •  " .. tostring(team.Overall or 0) .. " OVR", UDim2.new(nameX, 0, 0, mobile and 147 or 163), UDim2.new(nameWidth, 0, 0, 18), 8, Theme.Colors.Silver, Theme.Fonts.Strong, Enum.TextXAlignment.Center)
end

function Component.new(parent: Instance, props: any): Frame
	local matchday = props.Matchday or {}
	local mobile = props.Mobile == true
	local height = mobile and 1014 or 648
	local root = Instance.new("Frame")
	root.Name = "ClubMatchdayTakeover"
	root.BackgroundColor3 = Color3.fromRGB(12, 16, 13)
	root.BorderSizePixel = 0
	root.Size = UDim2.new(1, 0, 0, height)
	root:SetAttribute("VTRFixtureId", tostring(matchday.FixtureId or ""))
	root:SetAttribute("VTRCalendarReplaced", true)
	root.Parent = parent
	corner(root, Theme.Radius.Large)
	stroke(root, Theme.Colors.Warning, .05)

	label(root, "MATCHDAY TAKEOVER  //  " .. string.upper(tostring(matchday.Competition or "CLUB LEAGUE")), UDim2.fromOffset(20, 12), UDim2.new(1, -40, 0, 20), 10, Theme.Colors.Warning, Theme.Fonts.Strong)
	local matchup = Instance.new("TextButton")
	matchup.Name = "MatchdayMatchupButton"
	matchup.AutoButtonColor = false
	matchup.BackgroundColor3 = Theme.Colors.Graphite
	matchup.BorderSizePixel = 0
	matchup.Position = UDim2.fromOffset(18, 42)
	matchup.Size = UDim2.new(1, -36, 0, mobile and 194 or 198)
	matchup.Text = ""
	matchup:SetAttribute("VTRMatchAction", "Manual")
	matchup.Parent = root
	corner(matchup, Theme.Radius.Large)
	stroke(matchup, Theme.Colors.Electric, .3)
	matchup.Activated:Connect(function() if props.OnPlay then props.OnPlay() end end)
	matchup.MouseEnter:Connect(function() UIMotionService.Tween(matchup, "hover", {BackgroundColor3 = Theme.Colors.Gunmetal}, "Hover") end)
	matchup.MouseLeave:Connect(function() UIMotionService.Tween(matchup, "hover", {BackgroundColor3 = Theme.Colors.Graphite}, "Hover") end)
	label(matchup, "VS", UDim2.new(.44, 0, 0, mobile and 70 or 69), UDim2.new(.12, 0, 0, 44), mobile and 22 or 28, Theme.Colors.Electric, Theme.Fonts.Display, Enum.TextXAlignment.Center)
	addHeroTeam(matchup, matchday.Home or {}, "HOME", .23, mobile)
	addHeroTeam(matchup, matchday.Away or {}, "AWAY", .77, mobile)
	label(matchup, "SELECT MATCHUP  •  PLAY", UDim2.new(.34, 0, 1, -25), UDim2.new(.32, 0, 0, 16), 7, Theme.Colors.Muted, Theme.Fonts.Strong, Enum.TextXAlignment.Center)

	if mobile then
		rosterList(root, matchday.Home or {}, "HOME", UDim2.fromOffset(18, 250), UDim2.new(1, -36, 0, 304))
		rosterList(root, matchday.Away or {}, "AWAY", UDim2.fromOffset(18, 568), UDim2.new(1, -36, 0, 304))
	else
		rosterList(root, matchday.Home or {}, "HOME", UDim2.fromOffset(18, 254), UDim2.new(.5, -25, 0, 304))
		rosterList(root, matchday.Away or {}, "AWAY", UDim2.new(.5, 7, 0, 254), UDim2.new(.5, -25, 0, 304))
	end

	local actionY = mobile and 890 or 576
	local play = Button.new({Text = "PLAY MATCH", Variant = "Primary", Size = mobile and UDim2.new(1, -36, 0, 48) or UDim2.new(.5, -25, 0, 50), OnActivated = props.OnPlay})
	play.Name = "PlayMatchButton"
	play.Position = UDim2.fromOffset(18, actionY)
	play:SetAttribute("VTRMatchAction", "Manual")
	play.Parent = root
	local coach = Button.new({Text = "COACH MATCH", Variant = "Secondary", Size = mobile and UDim2.new(1, -36, 0, 48) or UDim2.new(.5, -25, 0, 50), OnActivated = props.OnCoach})
	coach.Name = "CoachMatchButton"
	coach.Position = mobile and UDim2.fromOffset(18, actionY + 60) or UDim2.new(.5, 7, 0, actionY)
	coach:SetAttribute("VTRMatchAction", "Manage")
	coach.Parent = root
	return root
end

function Component.Reveal(parent: Instance, matchday: any): CanvasGroup
	local away = matchday.Away or {}
	local overlay = Instance.new("CanvasGroup")
	overlay.Name = "MatchdayOpponentReveal"
	overlay.BackgroundColor3 = Theme.Colors.Black
	overlay.BackgroundTransparency = .04
	overlay.BorderSizePixel = 0
	overlay.Size = UDim2.fromScale(1, 1)
	overlay.GroupTransparency = 1
	overlay.ZIndex = 240
	overlay.Active = true
	overlay.Parent = parent

	local shield = Instance.new("TextButton")
	shield.Name = "MatchdayRevealInputShield"
	shield.BackgroundTransparency = 1
	shield.Size = UDim2.fromScale(1, 1)
	shield.Text = ""
	shield.ZIndex = 240
	shield.Parent = overlay

	local card = Instance.new("Frame")
	card.Name = "OpponentRevealCard"
	card.AnchorPoint = Vector2.new(.5, .5)
	card.BackgroundColor3 = Theme.Colors.Graphite
	card.BorderSizePixel = 0
	card.Position = UDim2.fromScale(.5, .52)
	card.Size = UDim2.fromOffset(390, 390)
	card.ZIndex = 241
	card.Parent = overlay
	corner(card, 24)
	stroke(card, Theme.Colors.Warning)
	local scale = Instance.new("UIScale")
	scale.Scale = UIMotionService.IsReduced() and 1 or .58
	scale.Parent = card

	label(card, "MATCHDAY  //  OPPONENT REVEAL", UDim2.fromOffset(20, 20), UDim2.new(1, -40, 0, 20), 9, Theme.Colors.Warning, Theme.Fonts.Strong, Enum.TextXAlignment.Center).ZIndex = 242
	local badge = BadgePreview.new(card, away.BadgeIdentity or {}, UDim2.fromOffset(158, 158))
	badge.Name = "RevealedOpponentBadge"
	badge.AnchorPoint = Vector2.new(.5, 0)
	badge.Position = UDim2.new(.5, 0, 0, 65)
	badge.Rotation = UIMotionService.IsReduced() and 0 or -16
	badge.ZIndex = 242
	local name = label(card, string.upper(tostring(away.Name or "OPPONENT")), UDim2.fromOffset(25, 244), UDim2.new(1, -50, 0, 58), 23, Theme.Colors.White, Theme.Fonts.Display, Enum.TextXAlignment.Center)
	name.TextWrapped = true
	name.TextTruncate = Enum.TextTruncate.None
	name.ZIndex = 242
	label(card, tostring(away.Formation or "4-3-3") .. "  •  " .. tostring(away.Overall or 0) .. " OVR", UDim2.fromOffset(25, 310), UDim2.new(1, -50, 0, 20), 9, Theme.Colors.Electric, Theme.Fonts.Strong, Enum.TextXAlignment.Center).ZIndex = 242
	label(card, "STARTING ELEVENS CONFIRMED", UDim2.fromOffset(25, 344), UDim2.new(1, -50, 0, 18), 8, Theme.Colors.Silver, Theme.Fonts.Strong, Enum.TextXAlignment.Center).ZIndex = 242

	UIMotionService.Tween(overlay, "reveal", {GroupTransparency = 0}, "Modal")
	UIMotionService.Tween(scale, "scale", {Scale = 1}, "Emphasis")
	UIMotionService.Tween(badge, "rotation", {Rotation = 0}, "Emphasis")
	local hold = UIMotionService.IsReduced() and .35 or 1.55
	task.delay(hold, function()
		if not overlay.Parent then return end
		UIMotionService.Tween(overlay, "exit", {GroupTransparency = 1}, "Exit", function()
			if overlay.Parent then overlay:Destroy() end
		end)
	end)
	return overlay
end

return Component

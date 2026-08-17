--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Theme = require(ReplicatedStorage.VTR.Shared.Theme)
local BadgePreview = require(script.Parent.BadgePreview)
local PlayerViewport = require(script.Parent.NewsPreviewViewport)

local Preview = {}
local C = Theme.Colors
local SCOPE_COLORS = { Club = C.Electric, Nation = C.Warning, Global = C.DiagnosticCyan }

local function round(parent: Instance, radius: number)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, radius)
	corner.Parent = parent
end

local function label(parent: Instance, name: string, text: string, position: UDim2, size: UDim2, textSize: number, color: Color3, font: Enum.Font, alignment: Enum.TextXAlignment?): TextLabel
	local value = Instance.new("TextLabel")
	value.Name = name
	value.BackgroundTransparency = 1
	value.Position = position
	value.Size = size
	value.Font = font
	value.Text = text
	value.TextColor3 = color
	value.TextSize = textSize
	value.TextWrapped = true
	value.TextXAlignment = alignment or Enum.TextXAlignment.Left
	value.TextYAlignment = Enum.TextYAlignment.Center
	value.Parent = parent
	return value
end

local function teamName(team: any, fallback: string): string return string.upper(tostring(type(team) == "table" and (team.Name or team.TeamName) or fallback)) end
local function teamIdentity(team: any): any return type(team) == "table" and (team.BadgeIdentity or team.Identity) or {} end

local function background(root: Frame, accent: Color3)
	local gradient = Instance.new("UIGradient")
	gradient.Color = ColorSequence.new({ColorSequenceKeypoint.new(0, C.Graphite), ColorSequenceKeypoint.new(.66, C.Carbon), ColorSequenceKeypoint.new(1, accent:Lerp(C.Black, .7))})
	gradient.Rotation = -24
	gradient.Parent = root
	for index = 1, 4 do
		local slash = Instance.new("Frame")
		slash.Name = "EditorialSlash"
		slash.AnchorPoint = Vector2.new(.5, .5)
		slash.BackgroundColor3 = accent
		slash.BackgroundTransparency = .82 + index * .03
		slash.BorderSizePixel = 0
		slash.Position = UDim2.new(.72 + index * .08, 0, .38, 0)
		slash.Rotation = -18
		slash.Size = UDim2.new(.035, 0, 1.5, 0)
		slash.Parent = root
	end
end

local function badge(parent: Instance, team: any, position: UDim2, size: UDim2): Frame
	local value = BadgePreview.new(parent, teamIdentity(team), size)
	value.Name = "NewsTeamBadge"
	value.AnchorPoint = Vector2.new(.5, .5)
	value.Position = position
	return value
end

local function fixture(root: Frame, story: any, compact: boolean, accent: Color3)
	local data = type(story.GraphicData) == "table" and story.GraphicData or {}
	local home, away = data.Home or story.Team or {}, data.Away or story.Opponent or {}
	label(root, "FixtureCompetition", string.upper(tostring(data.Competition or story.Category or "MATCHDAY")), UDim2.fromScale(.05, .04), UDim2.fromScale(.9, .12), compact and 8 or 10, accent, Theme.Fonts.Strong, Enum.TextXAlignment.Center)
	badge(root, home, UDim2.fromScale(.2, .44), compact and UDim2.fromScale(.25, .5) or UDim2.fromScale(.22, .48))
	badge(root, away, UDim2.fromScale(.8, .44), compact and UDim2.fromScale(.25, .5) or UDim2.fromScale(.22, .48))
	local played = data.HomeScore ~= nil and data.AwayScore ~= nil
	local score = played and (tostring(data.HomeScore) .. "  –  " .. tostring(data.AwayScore)) or "VS"
	label(root, "FixtureScore", score, UDim2.fromScale(.35, .25), UDim2.fromScale(.3, .28), compact and 17 or 25, C.White, Theme.Fonts.Display, Enum.TextXAlignment.Center)
	label(root, "FixtureHome", teamName(home, data.HomeName or "HOME"), UDim2.fromScale(.02, .68), UDim2.fromScale(.37, .17), compact and 8 or 10, C.White, Theme.Fonts.Display, Enum.TextXAlignment.Center)
	label(root, "FixtureAway", teamName(away, data.AwayName or "AWAY"), UDim2.fromScale(.61, .68), UDim2.fromScale(.37, .17), compact and 8 or 10, C.White, Theme.Fonts.Display, Enum.TextXAlignment.Center)
	label(root, "FixtureMetadata", string.upper(tostring(data.Status or (played and "FULL TIME" or "UPCOMING"))) .. "  •  " .. string.upper(tostring(data.DateLabel or ("DAY " .. tostring(story.Day or "–")))), UDim2.fromScale(.08, .86), UDim2.fromScale(.84, .1), compact and 7 or 8, C.Silver, Theme.Fonts.Strong, Enum.TextXAlignment.Center)
end

local function transfer(root: Frame, story: any, compact: boolean, accent: Color3)
	local data = type(story.GraphicData) == "table" and story.GraphicData or {}
	local from, to = data.From or story.Team or {}, data.To or story.Opponent or {}
	label(root, "TransferLabel", "TRANSFER  /  " .. string.upper(tostring(data.Status or "UPDATE")), UDim2.fromScale(.05, .04), UDim2.fromScale(.9, .12), compact and 8 or 10, accent, Theme.Fonts.Strong, Enum.TextXAlignment.Center)
	badge(root, from, UDim2.fromScale(.2, .45), compact and UDim2.fromScale(.24, .48) or UDim2.fromScale(.2, .44))
	badge(root, to, UDim2.fromScale(.8, .45), compact and UDim2.fromScale(.24, .48) or UDim2.fromScale(.2, .44))
	label(root, "TransferArrow", "→", UDim2.fromScale(.4, .28), UDim2.fromScale(.2, .24), compact and 21 or 30, accent, Theme.Fonts.Display, Enum.TextXAlignment.Center)
	label(root, "TransferPlayer", string.upper(tostring(data.PlayerName or (story.Player and story.Player.displayName) or "PLAYER MOVE")), UDim2.fromScale(.25, .57), UDim2.fromScale(.5, .17), compact and 9 or 13, C.White, Theme.Fonts.Display, Enum.TextXAlignment.Center)
	label(root, "TransferTeams", teamName(from, data.FromName or "FROM") .. "  →  " .. teamName(to, data.ToName or "TO"), UDim2.fromScale(.07, .74), UDim2.fromScale(.86, .11), compact and 7 or 9, C.Silver, Theme.Fonts.Strong, Enum.TextXAlignment.Center)
	label(root, "TransferFee", string.upper(tostring(data.FeeLabel or data.Fee or "VALUATION PENDING")), UDim2.fromScale(.12, .86), UDim2.fromScale(.76, .1), compact and 7 or 9, accent, Theme.Fonts.Strong, Enum.TextXAlignment.Center)
end

local function tableGraphic(root: Frame, story: any, compact: boolean, accent: Color3)
	local data = type(story.GraphicData) == "table" and story.GraphicData or {}
	local rows = type(data.Rows) == "table" and data.Rows or {}
	label(root, "TableHeading", string.upper(tostring(data.Competition or story.Category or "LEAGUE TABLE")), UDim2.fromScale(.06, .05), UDim2.fromScale(.88, .13), compact and 8 or 10, accent, Theme.Fonts.Strong)
	for index = 1, math.min(4, #rows) do
		local row = rows[index]
		local y = .2 + (index - 1) * .16
		local band = Instance.new("Frame")
		band.Name = "TableRow"
		band.BackgroundColor3 = index == 1 and accent or C.Gunmetal
		band.BackgroundTransparency = index == 1 and .1 or .16
		band.BorderSizePixel = 0
		band.Position = UDim2.fromScale(.06, y)
		band.Size = UDim2.fromScale(.88, .13)
		band.Parent = root
		round(band, 4)
		label(band, "Position", tostring(index), UDim2.fromScale(.03, 0), UDim2.fromScale(.1, 1), compact and 8 or 10, index == 1 and C.Black or C.White, Theme.Fonts.Display, Enum.TextXAlignment.Center)
		label(band, "Team", string.upper(tostring(row.Name or row.Team or "CLUB")), UDim2.fromScale(.15, 0), UDim2.fromScale(.56, 1), compact and 7 or 9, index == 1 and C.Black or C.White, Theme.Fonts.Strong)
		label(band, "Points", tostring(row.Points or 0) .. " PTS", UDim2.fromScale(.72, 0), UDim2.fromScale(.25, 1), compact and 7 or 9, index == 1 and C.Black or C.Silver, Theme.Fonts.Strong, Enum.TextXAlignment.Right)
	end
	if #rows == 0 then label(root, "TableLeader", string.upper(tostring(data.Leader or story.CardTitle or "TABLE UPDATE")), UDim2.fromScale(.08, .32), UDim2.fromScale(.84, .3), compact and 14 or 22, C.White, Theme.Fonts.Display, Enum.TextXAlignment.Center) end
end

local function trophy(root: Frame, story: any, compact: boolean, accent: Color3)
	local data = type(story.GraphicData) == "table" and story.GraphicData or {}
	local cup = Instance.new("Frame")
	cup.Name = "TrophyCupGraphic"
	cup.AnchorPoint = Vector2.new(.5, .5)
	cup.BackgroundColor3 = accent
	cup.BorderSizePixel = 0
	cup.Position = UDim2.fromScale(.5, .35)
	cup.Size = UDim2.fromScale(compact and .22 or .18, .28)
	cup.Parent = root
	round(cup, 18)
	local stem = Instance.new("Frame");stem.BackgroundColor3=accent;stem.BorderSizePixel=0;stem.Position=UDim2.fromScale(.47,.48);stem.Size=UDim2.fromScale(.06,.17);stem.Parent=root
	local base = Instance.new("Frame");base.BackgroundColor3=accent;base.BorderSizePixel=0;base.Position=UDim2.fromScale(.39,.63);base.Size=UDim2.fromScale(.22,.05);base.Parent=root;round(base,4)
	label(root, "Champion", string.upper(tostring(data.Winner or story.CardTitle or "CHAMPIONS")), UDim2.fromScale(.08, .71), UDim2.fromScale(.84, .16), compact and 11 or 17, C.White, Theme.Fonts.Display, Enum.TextXAlignment.Center)
	label(root, "TrophyCompetition", string.upper(tostring(data.Competition or story.Category or "TROPHY WINNER")), UDim2.fromScale(.12, .87), UDim2.fromScale(.76, .09), compact and 7 or 9, accent, Theme.Fonts.Strong, Enum.TextXAlignment.Center)
end

local GLYPHS = { Training = "SESSION PLAN", Academy = "DEVELOPMENT", Scouting = "SCOUT REPORT", Squad = "OFFICIAL XI", Club = "CLUB DESK", Tactics = "TACTICAL MAP", Contract = "CONTRACT DESK", Finance = "BUDGET REPORT", Governance = "OFFICIAL NOTICE", Broadcast = "NATION LIVE", Data = "FORM INDEX", Award = "PLAYER AWARD" }

local function information(root: Frame, story: any, compact: boolean, accent: Color3)
	local data = type(story.GraphicData) == "table" and story.GraphicData or {}
	local kind = tostring(story.PreviewKind or "Data")
	label(root, "InformationType", GLYPHS[kind] or string.upper(kind), UDim2.fromScale(.07, .08), UDim2.fromScale(.86, .13), compact and 8 or 10, accent, Theme.Fonts.Strong)
	label(root, "InformationValue", string.upper(tostring(data.Value or data.Focus or data.Status or story.CardTitle or "FOOTBALL UPDATE")), UDim2.fromScale(.07, .26), UDim2.fromScale(.75, .27), compact and 14 or 21, C.White, Theme.Fonts.Display)
	for index = 1, 3 do
		local bar = Instance.new("Frame")
		bar.Name = "InformationBar"
		bar.BackgroundColor3 = index == 1 and accent or C.Raised
		bar.BackgroundTransparency = index == 1 and .05 or .18
		bar.BorderSizePixel = 0
		bar.Position = UDim2.fromScale(.07, .6 + (index - 1) * .1)
		bar.Size = UDim2.fromScale((.68 - index * .1) + ((#tostring(story.StableId or "x") + index) % 3) * .07, .055)
		bar.Parent = root
		round(bar, 4)
	end
	label(root, "InformationMeta", string.upper(tostring(data.Meta or story.Reporter or "VOLTRA NEWSROOM")), UDim2.fromScale(.07, .88), UDim2.fromScale(.84, .08), compact and 7 or 8, C.Silver, Theme.Fonts.Strong)
end

local function playerPreview(parent: Instance, story: any, size: UDim2?): Frame
	local root = Instance.new("Frame")
	root.Name = "NewsPlayerPreview"
	root.BackgroundColor3 = C.Carbon
	root.BorderSizePixel = 0
	root.ClipsDescendants = true
	root.Size = size or UDim2.fromScale(1, 1)
	root.Parent = parent
	local viewport = PlayerViewport.new(root, story)
	viewport.Size = UDim2.fromScale(1, 1)
	if story.PreviewKind == "PlayerShowcase" then
		local stats = type(story.PlayerStats) == "table" and story.PlayerStats or {}
		local strip = Instance.new("Frame")
		strip.Name = "PlayerSeasonStats"
		strip.BackgroundColor3 = C.Black
		strip.BackgroundTransparency = .16
		strip.BorderSizePixel = 0
		strip.Position = UDim2.fromScale(.04, .06)
		strip.Size = UDim2.fromScale(.92, .2)
		strip.Parent = root
		round(strip, 6)
		local values = {{"APP",stats.Appearances or 0},{"G",stats.Goals or 0},{"A",stats.Assists or 0},{"AVG",string.format("%.1f",tonumber(stats.AverageRating)or 0)},{"FORM",stats.CurrentStreak or 0}}
		for index, entry in values do
			local x = (index - 1) / #values
			label(strip, "SeasonStat", tostring(entry[2]) .. "\n" .. tostring(entry[1]), UDim2.fromScale(x, 0), UDim2.fromScale(1 / #values, 1), 9, index == 5 and C.Electric or C.White, Theme.Fonts.Strong, Enum.TextXAlignment.Center)
		end
	end
	return root
end

function Preview.new(parent: Instance, story: any, size: UDim2?): GuiObject
	if PlayerViewport.Supports(story) then return playerPreview(parent, story, size) end
	local root = Instance.new("Frame")
	root.Name = "NewsGraphicPreview"
	root:SetAttribute("VTRDesignedNewsGraphic", true)
	root:SetAttribute("VTRPreviewKind", tostring(story.PreviewKind or "Data"))
	root.BackgroundColor3 = C.Graphite
	root.BorderSizePixel = 0
	root.ClipsDescendants = true
	root.Size = size or UDim2.fromScale(1, 1)
	root.Parent = parent
	local accent = SCOPE_COLORS[tostring(story.Scope or "Global")] or C.Electric
	background(root, accent)
	local compact = size ~= nil and size.Y.Offset > 0 and size.Y.Offset <= 150
	local kind = tostring(story.PreviewKind or "Data")
	if kind == "Match" or kind == "Stadium" then fixture(root, story, compact, accent)
	elseif kind == "Transfer" then transfer(root, story, compact, accent)
	elseif kind == "Table" then tableGraphic(root, story, compact, accent)
	elseif kind == "Trophy" then trophy(root, story, compact, accent)
	else information(root, story, compact, accent) end
	return root
end

return Preview

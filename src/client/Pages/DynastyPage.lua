--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Theme = require(ReplicatedStorage.VTR.Shared.Theme)
local PageBase = require(script.Parent.PageBase)
local Button = require(script.Parent.Parent.Components.Button)
local BadgePreview = require(script.Parent.Parent.Components.BadgePreview)
local ProgressBar = require(script.Parent.Parent.Components.ProgressBar)
local CompactPlayerCard = require(script.Parent.Parent.Components.CompactPlayerCard)
local RankedQueuePresentation = require(script.Parent.Parent.Components.RankedQueuePresentation)
local MatchSetupService = require(script.Parent.Parent.Services.MatchSetupService)
local ProgressionService = require(script.Parent.Parent.Services.ProgressionService)

local DynastyPage = {}

local HERO_BACKGROUND = "rbxassetid://117325246778907"
local COINS_ICON = "rbxassetid://93869095461582"
local POWER_ICON = "rbxassetid://136932491275794"

local SEASON_OBJECTIVES = {
	{"Win 25 Matches", "18 / 25", .72, "1,000", COINS_ICON},
	{"Earn 150 Ascension Points", "98 / 150", .65, "750 VP", "rbxassetid://106068354237205"},
	{"Score 100 Goals", "62 / 100", .62, "1,250", COINS_ICON},
	{"Reach Gold II", "Gold III", .34, "Rare Pack", "rbxassetid://123833572779913"},
	{"Complete Division 4", "62 / 100", .62, "Elite Pack", "rbxassetid://89868641605557"},
}

local WEEKLY_OBJECTIVES = {
	{"MAKE IT YOURS", "0 / 2", 0, "STANDARD PACK", "rbxassetid://88541515078602"},
	{"VOLTAGE FINISHER", "0 / 10", 0, "GOLD PACK", "rbxassetid://76563872695537"},
	{"WIN 10 MATCHES", "0 / 10", 0, "500 COINS", COINS_ICON},
	{"EARN 15 ASCENSION POINTS", "0 / 15", 0, "750 VP", "rbxassetid://106068354237205"},
	{"SCORE 20 GOALS", "0 / 20", 0, "1,000 COINS", COINS_ICON},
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
	s.Transparency = transparency or .25
	s.Thickness = thickness or 1
	s.Parent = parent
	return s
end

local function text(parent: Instance, value: string, pos: UDim2, size: UDim2, textSize: number, color: Color3?, font: Enum.Font?): TextLabel
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Position = pos
	label.Size = size
	label.Text = value
	label.TextColor3 = color or Theme.Colors.White
	label.TextSize = textSize
	label.Font = font or Theme.Fonts.Body
	label.TextWrapped = true
	label.TextTruncate = Enum.TextTruncate.AtEnd
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.TextYAlignment = Enum.TextYAlignment.Center
	label.Parent = parent
	return label
end

local function image(parent: Instance, id: string, pos: UDim2, size: UDim2, z: number?): ImageLabel
	local item = Instance.new("ImageLabel")
	item.BackgroundTransparency = 1
	item.Image = id
	item.Position = pos
	item.Size = size
	item.ScaleType = Enum.ScaleType.Fit
	item.ZIndex = z or (parent:IsA("GuiObject") and parent.ZIndex + 1 or 1)
	item.Parent = parent
	return item
end

local function panel(parent: Instance, name: string, pos: UDim2, size: UDim2, accent: boolean?): Frame
	local frame = Instance.new("Frame")
	frame.Name = name
	frame.BackgroundColor3 = Color3.fromHex("080B09")
	frame.BackgroundTransparency = .03
	frame.BorderSizePixel = 0
	frame.ClipsDescendants = true
	frame.Position = pos
	frame.Size = size
	frame.Parent = parent
	corner(frame, 8)
	stroke(frame, accent and Theme.Colors.Electric or Color3.fromHex("353A35"), accent and .08 or .28, accent and 2 or 1)
	local grad = Instance.new("UIGradient")
	grad.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromHex("151A15")),
		ColorSequenceKeypoint.new(.55, Color3.fromHex("080B09")),
		ColorSequenceKeypoint.new(1, Color3.fromHex("030504")),
	})
	grad.Rotation = 18
	grad.Parent = frame
	return frame
end

local function progress(parent: Instance, value: number, pos: UDim2, size: UDim2)
	local bar = ProgressBar.new(math.clamp(value, 0, 1), Theme.Colors.Electric)
	bar.Position = pos
	bar.Size = size
	bar.Parent = parent
	return bar
end

local function formatNumber(value: number): string
	local formatted = tostring(math.floor(value))
	repeat
		local nextValue, substitutions = formatted:gsub("^(-?%d+)(%d%d%d)", "%1,%2")
		formatted = nextValue
	until substitutions == 0
	return formatted
end

local function ordinal(value: number): string
	local number = math.max(1, math.floor(value))
	local suffix = "TH"
	local mod100 = number % 100
	if mod100 < 11 or mod100 > 13 then
		local mod10 = number % 10
		if mod10 == 1 then suffix = "ST" elseif mod10 == 2 then suffix = "ND" elseif mod10 == 3 then suffix = "RD" end
	end
	return tostring(number) .. suffix
end

local function rankInfo(rp: number): (string, string, string, number, number)
	local tiers = {
		{"Bronze", 0, 499},
		{"Silver", 500, 999},
		{"Gold", 1000, 1499},
		{"Platinum", 1500, 1999},
		{"Diamond", 2000, 2499},
		{"Elite", 2500, 2999},
		{"Champion", 3000, 999999},
	}
	for _, tier in tiers do
		local name = tier[1]
		local min = tier[2]
		local max = tier[3]
		if rp >= min and rp <= max then
			local span = math.max(1, max - min + 1)
			local step = math.clamp(math.floor(((rp - min) / span) * 3) + 1, 1, 3)
			local roman = step == 1 and "III" or step == 2 and "II" or "I"
			return name, roman, string.upper(name .. " " .. roman), min, max
		end
	end
	return "Champion", "I", "CHAMPION I", 3000, 999999
end

local function rankAccent(name: string): Color3
	if name == "Silver" then return Color3.fromHex("C9CED6") end
	if name == "Gold" then return Color3.fromHex("E8B84A") end
	if name == "Platinum" then return Color3.fromHex("65F6D2") end
	if name == "Diamond" then return Color3.fromHex("59C8FF") end
	if name == "Elite" then return Color3.fromHex("B27DFF") end
	if name == "Champion" then return Color3.fromHex("FFD84A") end
	return Color3.fromHex("B66A3C")
end

local function framedStatusBadge(parent: Instance, name: string, position: UDim2, size: UDim2, title: string, value: string, accent: Color3): Frame
	local holder = Instance.new("Frame")
	holder.Name = name
	holder.BackgroundColor3 = Color3.fromHex("080D08")
	holder.BackgroundTransparency = .02
	holder.BorderSizePixel = 0
	holder.Position = position
	holder.Size = size
	holder.ZIndex = 4
	holder.Parent = parent
	corner(holder, 8)
	stroke(holder, accent, .08, 2)
	local grad = Instance.new("UIGradient")
	grad.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromHex("132010")),
		ColorSequenceKeypoint.new(.52, Color3.fromHex("070A08")),
		ColorSequenceKeypoint.new(1, Color3.fromHex("101610")),
	})
	grad.Rotation = 18
	grad.Parent = holder
	local edge = Instance.new("Frame")
	edge.BackgroundColor3 = accent
	edge.BackgroundTransparency = .04
	edge.BorderSizePixel = 0
	edge.Position = UDim2.fromScale(.08, .86)
	edge.Size = UDim2.fromScale(.84, .035)
	edge.ZIndex = holder.ZIndex + 1
	edge.Parent = holder
	corner(edge, 8)
	local titleLabel = text(holder, title, UDim2.fromScale(.1, .12), UDim2.fromScale(.8, .18), 9, Theme.Colors.Silver, Theme.Fonts.Strong)
	titleLabel.TextXAlignment = Enum.TextXAlignment.Center
	titleLabel.TextTruncate = Enum.TextTruncate.None
	titleLabel.ZIndex = holder.ZIndex + 1
	local valueLabel = text(holder, value, UDim2.fromScale(.08, .31), UDim2.fromScale(.84, .48), 30, accent, Theme.Fonts.Display)
	valueLabel.TextXAlignment = Enum.TextXAlignment.Center
	valueLabel.TextWrapped = true
	valueLabel.TextScaled = true
	valueLabel.TextTruncate = Enum.TextTruncate.None
	valueLabel.ZIndex = holder.ZIndex + 1
	local valueConstraint = Instance.new("UITextSizeConstraint")
	valueConstraint.MinTextSize = 16
	valueConstraint.MaxTextSize = 30
	valueConstraint.Parent = valueLabel
	return holder
end

local function rankedBadge(parent: Instance, rankName: string, roman: string): Frame
	local accent = rankAccent(rankName)
	local holder = framedStatusBadge(parent, "CurrentRankBadge", UDim2.fromScale(.065, .34), UDim2.fromScale(.42, .42), "CURRENT BADGE", string.upper(rankName) .. "\n" .. roman, accent)
	local constraint = Instance.new("UISizeConstraint")
	constraint.MinSize = Vector2.new(112, 86)
	constraint.MaxSize = Vector2.new(210, 132)
	constraint.Parent = holder
	return holder
end

local function ascensionDivisionBadge(parent: Instance, divisionNumber: number): Frame
	local holder = framedStatusBadge(parent, "CurrentDivisionBadge", UDim2.fromScale(.16, .43), UDim2.fromScale(.25, .27), "CURRENT DIVISION", tostring(divisionNumber), Theme.Colors.Electric)
	local constraint = Instance.new("UISizeConstraint")
	constraint.MinSize = Vector2.new(82, 66)
	constraint.MaxSize = Vector2.new(140, 88)
	constraint.Parent = holder
	return holder
end

local function rewardText(reward: any, fallback: any): string
	if type(reward) ~= "table" then return tostring(reward or fallback or "") end
	local rewardType = tostring(reward.Type or reward.type or "")
	local amount = tonumber(reward.Amount or reward.amount) or 1
	local itemId = tostring(reward.ItemId or reward.itemId or "")
	if rewardType == "Coins" then return formatNumber(amount) .. " COINS" end
	if rewardType == "VoltraPoints" or rewardType == "VP" then return formatNumber(amount) .. " VP" end
	if rewardType == "Bolts" then return formatNumber(amount) .. " BOLTS" end
	if rewardType == "XP" then return formatNumber(amount) .. " XP" end
	if rewardType == "Pack" then
		local name = itemId:gsub("_", " "):upper()
		if name == "" then name = "PACK" end
		return name
	end
	return tostring(fallback or rewardType)
end

local function rewardIcon(reward: any, fallback: any): string
	if type(reward) ~= "table" then return tostring(fallback or COINS_ICON) end
	local rewardType = tostring(reward.Type or reward.type or "")
	local itemId = tostring(reward.ItemId or reward.itemId or "")
	if rewardType == "Coins" then return COINS_ICON end
	if rewardType == "VoltraPoints" or rewardType == "VP" then return "rbxassetid://106068354237205" end
	if rewardType == "Pack" then
		local packIcons = {
			voltage_standard = "rbxassetid://88541515078602",
			gold_pack = "rbxassetid://76563872695537",
			rare_pack = "rbxassetid://123833572779913",
			elite_pack = "rbxassetid://89868641605557",
		}
		return packIcons[itemId] or tostring(fallback or COINS_ICON)
	end
	return tostring(fallback or COINS_ICON)
end

local function formatObjective(source: any, fallback: {any}): {any}
	if type(source) ~= "table" then return fallback end
	local title = tostring(source.Title or source.title or source.Name or source.name or source.Description or source.description or fallback[1])
	local progressValue = tonumber(source.Progress or source.progress or source.Current or source.current or source.Count or source.count) or 0
	local target = tonumber(source.Target or source.target or source.Required or source.required or source.Goal or source.goal) or 1
	local ratio = math.clamp(target > 0 and progressValue / target or 0, 0, 1)
	local label = tostring(source.ProgressText or source.progressText or string.format("%d / %d", progressValue, target))
	local rawReward = source.Reward or source.reward
	local reward = tostring(source.RewardText or source.rewardText or rewardText(rawReward, fallback[4]))
	local iconId = tostring(source.Icon or source.icon or rewardIcon(rawReward, fallback[5] or COINS_ICON))
	local result = {title, label, ratio, reward, iconId}
	result.ObjectiveId = tostring(source.objectiveId or source.ObjectiveId or source.Id or source.id or "")
	result.Status = tostring(source.status or source.Status or "")
	result.Claimed = source.Claimed == true or result.Status == "claimed"
	result.Claimable = source.Claimable == true or result.Status == "claimable" or result.Status == "completed"
	return result
end

local function resolveObjectives(data: any, fallback: {{any}}, limit: number, groupId: string?, cadence: string?, excludeGroups: {[string]: boolean}?): {{any}}
	local result = {}
	local progression = type(data.Progression) == "table" and data.Progression or {}
	local pools = {}
	if type(data.Objectives) == "table" then table.insert(pools, data.Objectives) end
	if type(progression.Objectives) == "table" then table.insert(pools, progression.Objectives) end
	for _, pool in pools do
		if type(pool) == "table" then
			for _, source in pool do
				local matchesGroup = groupId == nil or tostring(source.groupId or source.GroupId or "") == groupId
				local matchesCadence = cadence == nil or string.lower(tostring(source.Cadence or source.cadence or "")) == string.lower(cadence)
				local sourceGroup = tostring(source.groupId or source.GroupId or "")
				local excluded = excludeGroups and excludeGroups[sourceGroup] == true
				if not excluded and (matchesGroup or matchesCadence) then
					table.insert(result, formatObjective(source, fallback[math.clamp(#result + 1, 1, #fallback)]))
					if #result >= limit then return result end
				end
			end
		end
	end
	for index = #result + 1, limit do
		table.insert(result, fallback[math.clamp(index, 1, #fallback)])
	end
	return result
end

local function resolveSeasonObjectives(data: any): {{any}}
	local progression = type(data.Progression) == "table" and data.Progression or {}
	local ranked = type(data.Ranked) == "table" and data.Ranked or type(progression.Ranked) == "table" and progression.Ranked or {}
	local season = type(data.Season) == "table" and data.Season or type(progression.Season) == "table" and progression.Season or {}
	local ascension = type(progression.Ascension) == "table" and progression.Ascension or {}
	local playerStats = type(ranked.PlayerStats) == "table" and ranked.PlayerStats or {}
	local wins = math.max(0, math.floor(tonumber(ranked.Wins) or 0))
	local goals = math.max(0, math.floor(tonumber(playerStats.Goals) or 0))
	local ascensionPoints = math.max(0, math.floor(tonumber(ascension.Points) or 0))
	local rp = math.max(0, math.floor(tonumber(ranked.VoltraRating or ranked.RP) or 0))
	local level = math.max(1, math.floor(tonumber(season.Level or progression.Level) or 1))
	local dynamic = {
		{"WIN 25 MATCHES", string.format("%d / 25", math.min(wins, 25)), math.clamp(wins / 25, 0, 1), "1,000 COINS", COINS_ICON},
		{"EARN 150 ASCENSION POINTS", string.format("%d / 150", math.min(ascensionPoints, 150)), math.clamp(ascensionPoints / 150, 0, 1), "750 VP", "rbxassetid://106068354237205"},
		{"SCORE 100 GOALS", string.format("%d / 100", math.min(goals, 100)), math.clamp(goals / 100, 0, 1), "1,250 COINS", COINS_ICON},
		{"REACH GOLD II", string.format("%d / 1,250 RP", math.min(rp, 1250)), math.clamp(rp / 1250, 0, 1), "RARE PACK", "rbxassetid://123833572779913"},
		{"REACH SEASON LEVEL 30", string.format("%d / 30", math.min(level, 30)), math.clamp(level / 30, 0, 1), "ELITE PACK", "rbxassetid://89868641605557"},
	}
	local result = resolveObjectives(data, dynamic, 5, nil, "Season", {starter_journey = true, daily = true, weekly = true})
	for index = 1, 5 do
		if result[index] == nil or result[index] == SEASON_OBJECTIVES[index] then
			result[index] = dynamic[index]
		end
	end
	return result
end

local function cardId(card: any): string
	return tostring(card and (card.cardInstanceId or card.CardInstanceId or card.Id or card.id) or "")
end

local function cardRating(card: any): number
	return tonumber(card and (card.Rating or card.rating or card.Overall or card.overall or card.OVR or card.ovr)) or 0
end

local function cardName(card: any): string
	return tostring(card and (card.DisplayName or card.displayName or card.Name or card.name or "Player") or "Player")
end

local function firstName(card: any): string
	local full = cardName(card)
	local first = string.match(full, "^%s*([^%s]+)") or full
	return first
end

local function cardPosition(card: any): string
	return tostring(card and (card.Position or card.position or card.PrimaryPosition or card.primaryPosition or "") or "")
end

local function cardStat(card: any, keys: {string}, fallback: number): number
	for _, key in keys do
		local direct = tonumber(card and card[key])
		if direct then return direct end
	end
	local stats = type(card and (card.MainStats or card.mainStats)) == "table" and (card.MainStats or card.mainStats) or {}
	for _, key in keys do
		local value = tonumber(stats[key])
		if value then return value end
	end
	return fallback
end

local function bestLineupPlayers(progression: any): {{any}}
	local inventory = type(progression.PlayerCardInventory) == "table" and progression.PlayerCardInventory or {}
	local byId = {}
	for _, card in inventory do byId[cardId(card)] = card end
	local ordered = {}
	local placed = {}
	local state = type(progression.SquadState) == "table" and progression.SquadState or {}
	local lineups = {
		type(progression.Squad) == "table" and progression.Squad or nil,
		type(state.startingXI) == "table" and state.startingXI or nil,
		type(state.StartingXI) == "table" and state.StartingXI or nil,
	}
	for _, lineup in lineups do
		if type(lineup) == "table" then
			for _, id in lineup do
				local key = tostring(id)
				local card = byId[key]
				if card and not placed[key] then
					table.insert(ordered, card)
					placed[key] = true
				end
			end
		end
	end
	if #ordered < 3 then
		for _, card in inventory do
			local key = cardId(card)
			if key ~= "" and not placed[key] then table.insert(ordered, card) end
		end
	end
	table.sort(ordered, function(a, b) return cardRating(a) > cardRating(b) end)
	local result = {}
	for index = 1, math.min(3, #ordered) do table.insert(result, ordered[index]) end
	while #result < 3 do
		table.insert(result, {DisplayName = ({"Voltinho", "Luminox", "Titan"})[#result + 1], Rating = 87 - #result, Position = ({"ST", "CM", "CB"})[#result + 1]})
	end
	return result
end

local function squadOverall(players: {{any}}): number
	local total = 0
	for _, card in players do total += cardRating(card) end
	return math.floor(total / math.max(1, #players) + .5)
end

local function squadRadarValues(players: {{any}}): {[string]: number}
	local count = math.max(1, #players)
	local totals = {ATT = 0, MID = 0, DEF = 0, PHY = 0, GK = 0}
	for _, card in players do
		local rating = cardRating(card)
		totals.ATT += cardStat(card, {"ATT", "Attack", "SHO", "shooting", "Shooting"}, rating)
		totals.MID += cardStat(card, {"MID", "Midfield", "PAS", "passing", "Passing", "DRI", "dribbling"}, rating)
		totals.DEF += cardStat(card, {"DEF", "Defense", "defending", "Defending"}, rating)
		totals.PHY += cardStat(card, {"PHY", "Physical", "physical"}, rating)
		totals.GK += cardStat(card, {"GK", "Goalkeeping", "GKDiving", "gkDiving"}, rating)
	end
	return {
		ATT = math.floor(totals.ATT / count + .5),
		MID = math.floor(totals.MID / count + .5),
		DEF = math.floor(totals.DEF / count + .5),
		PHY = math.floor(totals.PHY / count + .5),
		GK = math.floor(totals.GK / count + .5),
	}
end

local function leaderboardRows(ranked: any, limit: number?): {{any}}
	local boards = type(ranked.Leaderboards) == "table" and ranked.Leaderboards or {}
	local rpBoard = type(boards.RP) == "table" and boards.RP or type(boards.Global) == "table" and boards.Global or nil
	local rows = rpBoard and type(rpBoard.Rows) == "table" and rpBoard.Rows or nil
	local result = {}
	local maxRows = math.max(1, math.floor(tonumber(limit) or 100))
	if rows then
		for _, row in rows do
			local value = math.max(0, math.floor(tonumber(row.Value or row.RP or row.VoltraRating) or 0))
			if value > 0 then
				table.insert(result, {
					Rank = tostring(row.Rank or #result + 1),
					Name = tostring(row.Name or row.Username or "Player"),
					Points = formatNumber(value) .. " RP",
				})
				if #result >= maxRows then return result end
			end
		end
	end
	return result
end

local function fetchLeaderboard(context: any, ranked: any): {{any}}
	local freshRanked = ranked
	if context and context.Persist then
		local ok, result = pcall(function()
			return context.Persist("Ranked", {Operation = "GetRankedLeaderboards"}, {})
		end)
		if ok and type(result) == "table" and result.Success ~= false then
			local payload = result.Data or result[3]
			if type(payload) == "table" then
				freshRanked = {Leaderboards = payload.Boards or payload}
			end
		end
	end
	return leaderboardRows(freshRanked, 100)
end

local function resetText(progression: any): string
	local windows = type(progression.ObjectiveWindows) == "table" and progression.ObjectiveWindows or {}
	local weekly = type(windows.Weekly) == "table" and windows.Weekly or {}
	local seconds = math.max(0, math.floor(tonumber(weekly.SecondsUntilReset) or 7 * 24 * 60 * 60))
	local days = math.floor(seconds / 86400)
	local hours = math.floor((seconds % 86400) / 3600)
	local minutes = math.floor((seconds % 3600) / 60)
	if days > 0 then return string.format("Resets in %dd %dh", days, hours) end
	if hours > 0 then return string.format("Resets in %dh %dm", hours, minutes) end
	return string.format("Resets in %dm", minutes)
end

local function seasonEndsText(progression: any): string
	local windows = type(progression.ObjectiveWindows) == "table" and progression.ObjectiveWindows or {}
	local season = type(windows.Season) == "table" and windows.Season or {}
	local seconds = math.max(0, math.floor(tonumber(season.SecondsUntilReset) or 30 * 24 * 60 * 60))
	local days = math.floor(seconds / 86400)
	local hours = math.floor((seconds % 86400) / 3600)
	local minutes = math.floor((seconds % 3600) / 60)
	if days > 0 then return string.format("Ends in %dd %dh", days, hours) end
	if hours > 0 then return string.format("Ends in %dh %dm", hours, minutes) end
	return string.format("Ends in %dm", minutes)
end

local function formRow(parent: Instance, form: {string})
	local holder = Instance.new("Frame")
	holder.BackgroundTransparency = 1
	holder.Position = UDim2.new(.54, 0, 0, 0)
	holder.Size = UDim2.new(.46, -12, 1, 0)
	holder.Parent = parent
	local layout = Instance.new("UIListLayout")
	layout.FillDirection = Enum.FillDirection.Horizontal
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Right
	layout.VerticalAlignment = Enum.VerticalAlignment.Center
	layout.Padding = UDim.new(0, 8)
	layout.Parent = holder
	for _, value in form do
		local color = value == "W" and Theme.Colors.Electric or value == "D" and Color3.fromHex("FFD84A") or Color3.fromHex("FF4C5E")
		local item = text(holder, value, UDim2.new(), UDim2.fromOffset(14, 24), 11, color, Theme.Fonts.Display)
		item.TextXAlignment = Enum.TextXAlignment.Center
	end
end

local function snapshotLine(parent: Instance, y: number, title: string, value: string, iconId: string?, valueColor: Color3?)
	local row = Instance.new("Frame")
	row.BackgroundColor3 = Color3.fromHex("111611")
	row.BackgroundTransparency = .1
	row.BorderSizePixel = 0
	row.Position = UDim2.fromOffset(142, y)
	row.Size = UDim2.new(1, -156, 0, 34)
	row.Parent = parent
	corner(row, 5)
	local titleLabel = text(row, title, UDim2.fromOffset(10, 0), UDim2.new(.58, -10, 1, 0), 8, Theme.Colors.Silver, Theme.Fonts.Body)
	titleLabel.TextWrapped = false
	if iconId then image(row, iconId, UDim2.new(.58, 2, .5, -8), UDim2.fromOffset(16, 16)) end
	local label = text(row, value, UDim2.new(.64, 0, 0, 0), UDim2.new(.36, -10, 1, 0), 10, valueColor or Theme.Colors.Electric, Theme.Fonts.Strong)
	label.TextWrapped = false
	label.TextXAlignment = Enum.TextXAlignment.Right
	return row
end

local function compactSnapshotLine(parent: Instance, y: number, title: string, value: string, iconId: string?, valueColor: Color3?)
	local row = Instance.new("Frame")
	row.BackgroundColor3 = Color3.fromHex("111611")
	row.BackgroundTransparency = .08
	row.BorderSizePixel = 0
	row.Position = UDim2.fromOffset(106, y)
	row.Size = UDim2.new(1, -118, 0, 31)
	row.Parent = parent
	corner(row, 4)
	local titleLabel = text(row, title, UDim2.fromOffset(9, 0), UDim2.new(1, -96, 1, 0), 7, Theme.Colors.Silver, Theme.Fonts.Body)
	titleLabel.TextWrapped = false
	titleLabel.TextTruncate = Enum.TextTruncate.AtEnd
	if iconId then image(row, iconId, UDim2.new(1, -68, .5, -7), UDim2.fromOffset(14, 14)) end
	local label = text(row, value, UDim2.new(1, -52, 0, 0), UDim2.fromOffset(42, 31), 8, valueColor or Theme.Colors.Electric, Theme.Fonts.Strong)
	label.TextWrapped = false
	label.TextXAlignment = Enum.TextXAlignment.Right
	return row
end

local function compactFormLine(parent: Instance, y: number, form: {string})
	local row = compactSnapshotLine(parent, y, "CURRENT FORM", "", nil, Theme.Colors.Electric)
	local holder = Instance.new("Frame")
	holder.BackgroundTransparency = 1
	holder.Position = UDim2.new(1, -84, 0, 0)
	holder.Size = UDim2.fromOffset(74, 31)
	holder.Parent = row
	local layout = Instance.new("UIListLayout")
	layout.FillDirection = Enum.FillDirection.Horizontal
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Right
	layout.VerticalAlignment = Enum.VerticalAlignment.Center
	layout.Padding = UDim.new(0, 5)
	layout.Parent = holder
	for _, value in form do
		local color = value == "W" and Theme.Colors.Electric or value == "D" and Color3.fromHex("FFD84A") or Color3.fromHex("FF4C5E")
		local item = text(holder, value, UDim2.new(), UDim2.fromOffset(10, 20), 8, color, Theme.Fonts.Display)
		item.TextWrapped = false
		item.TextXAlignment = Enum.TextXAlignment.Center
	end
	return row
end

local function toast(context: any, message: string, kind: string?)
	if context and context.Toast then
		context.Toast({Title = kind or "OBJECTIVES", Message = message, Kind = kind or "Info"})
	end
end

local function addObjectiveClaimOverlay(row: Frame, item: any, context: any?, compact: boolean?)
	local ratio = tonumber(item[3]) or 0
	local status = tostring(item.Status or "")
	local claimed = item.Claimed == true or status == "claimed"
	local claimable = item.Claimable == true or status == "claimable" or status == "completed"
	local complete = claimed or claimable or (ratio >= 1 and status ~= "locked")
	if not complete then return end
	local id = tostring(item.ObjectiveId or "")
	local height = compact and 36 or 43
	local overlay = Instance.new(claimed and "TextLabel" or "TextButton")
	overlay.Name = claimed and "ObjectiveClaimedOverlay" or "ObjectiveClaimOverlay"
	overlay.BackgroundColor3 = Theme.Colors.Electric
	overlay.BackgroundTransparency = claimed and .18 or .04
	overlay.BorderSizePixel = 0
	overlay.Position = UDim2.fromOffset(0, 0)
	overlay.Size = UDim2.new(1, 0, 0, height)
	overlay.ZIndex = row.ZIndex + 10
	overlay.Parent = row
	corner(overlay, 6)
	if overlay:IsA("TextButton") then
		overlay.AutoButtonColor = false
		overlay.Selectable = id ~= ""
		overlay.Text = id ~= "" and "CLAIM REWARD  /  " .. tostring(item[4]) or "COMPLETE  /  " .. tostring(item[4])
		overlay.Activated:Connect(function()
			if id == "" then
				toast(context, "This display objective has no server reward id.", "Info")
				return
			end
			overlay.Active = false
			overlay.Text = "CLAIMING..."
			local result = ProgressionService:Claim("Objective", id)
			if type(result) == "table" and result.Success then
				local claimedId = tostring(result.Data and result.Data.claimedObjectiveId or id)
				if claimedId ~= id then
					overlay.Active = true
					overlay.Text = "CLAIM REWARD  /  " .. tostring(item[4])
					toast(context, "Claim response did not match this objective.", "Error")
					return
				end
				item.Status = "claimed"
				item.Claimed = true
				item.Claimable = false
				overlay.Text = "CLAIMED"
				overlay.BackgroundTransparency = .18
				toast(context, result.Message or "Objective reward claimed.", "Reward")
				ProgressionService:Revalidate()
			else
				overlay.Active = true
				overlay.Text = "CLAIM REWARD  /  " .. tostring(item[4])
				toast(context, type(result) == "table" and result.Message or "Claim failed.", "Error")
			end
		end)
	else
		overlay.Text = "CLAIMED"
	end
	overlay.Font = Theme.Fonts.Display
	overlay.TextColor3 = Theme.Colors.Black
	overlay.TextSize = compact and 10 or 12
	overlay.TextXAlignment = Enum.TextXAlignment.Center
	overlay.TextYAlignment = Enum.TextYAlignment.Center
	local shine = Instance.new("Frame")
	shine.BackgroundColor3 = Theme.Colors.White
	shine.BackgroundTransparency = .72
	shine.BorderSizePixel = 0
	shine.Position = UDim2.fromScale(.04, .16)
	shine.Size = UDim2.fromScale(.92, .05)
	shine.ZIndex = overlay.ZIndex + 1
	shine.Parent = overlay
	corner(shine, 6)
end

local function objectiveRow(parent: Instance, y: number, item: {any}, context: any?)
	local row = panel(parent, "ObjectiveRow", UDim2.fromOffset(12, y), UDim2.new(1, -24, 0, 43), false)
	row.BackgroundTransparency = .12
	local iconId = tostring(item[5] or "")
	if iconId ~= "" then image(row, iconId, UDim2.fromOffset(12, 9), UDim2.fromOffset(24, 24)) end
	text(row, tostring(item[1]), UDim2.fromOffset(46, 4), UDim2.new(1, -160, 0, 16), 9, Theme.Colors.White, Theme.Fonts.Strong)
	progress(row, tonumber(item[3]) or 0, UDim2.fromOffset(46, 27), UDim2.new(.5, 0, 0, 7))
	local pct = text(row, tostring(item[2]), UDim2.new(1, -108, 0, 3), UDim2.fromOffset(48, 18), 8, Theme.Colors.Electric, Theme.Fonts.Strong)
	pct.TextXAlignment = Enum.TextXAlignment.Right
	local reward = text(row, tostring(item[4]), UDim2.new(1, -58, 0, 13), UDim2.fromOffset(48, 24), 8, Theme.Colors.Warning, Theme.Fonts.Strong)
	reward.TextXAlignment = Enum.TextXAlignment.Right
	addObjectiveClaimOverlay(row, item, context, false)
end

local function weeklyObjectiveRow(parent: Instance, y: number, item: {any}, context: any?)
	local row = panel(parent, "WeeklyObjectiveRow", UDim2.fromOffset(12, y), UDim2.new(1, -24, 0, 36), false)
	row.BackgroundTransparency = .12
	local iconId = tostring(item[5] or COINS_ICON)
	image(row, iconId, UDim2.fromOffset(10, 9), UDim2.fromOffset(18, 18))
	local titleLabel = text(row, tostring(item[1]), UDim2.fromOffset(42, 3), UDim2.new(1, -122, 0, 14), 8, Theme.Colors.White, Theme.Fonts.Strong)
	titleLabel.TextWrapped = false
	titleLabel.TextTruncate = Enum.TextTruncate.AtEnd
	progress(row, tonumber(item[3]) or 0, UDim2.fromOffset(42, 23), UDim2.new(1, -144, 0, 6))
	local pct = text(row, tostring(item[2]), UDim2.new(1, -78, 0, 3), UDim2.fromOffset(66, 14), 8, Theme.Colors.Electric, Theme.Fonts.Strong)
	pct.TextWrapped = false
	pct.TextXAlignment = Enum.TextXAlignment.Right
	local reward = text(row, tostring(item[4]), UDim2.new(1, -78, 0, 17), UDim2.fromOffset(66, 15), 7, Theme.Colors.Warning, Theme.Fonts.Strong)
	reward.TextWrapped = false
	reward.TextXAlignment = Enum.TextXAlignment.Right
	addObjectiveClaimOverlay(row, item, context, true)
end

local function topPlayer(parent: Instance, y: number, rank: string, name: string, points: string, color: Color3)
	local row = Instance.new("Frame")
	row.BackgroundColor3 = Color3.fromHex("101410")
	row.BackgroundTransparency = .05
	row.BorderSizePixel = 0
	row.Position = UDim2.fromOffset(12, y)
	row.Size = UDim2.new(1, -24, 0, 38)
	row.Parent = parent
	corner(row, 5)
	text(row, rank, UDim2.fromOffset(10, 0), UDim2.fromOffset(24, 38), 11, color, Theme.Fonts.Display).TextXAlignment = Enum.TextXAlignment.Center
	local avatar = Instance.new("Frame")
	avatar.BackgroundColor3 = color
	avatar.BorderSizePixel = 0
	avatar.Position = UDim2.fromOffset(44, 7)
	avatar.Size = UDim2.fromOffset(24, 24)
	avatar.Parent = row
	corner(avatar, 12)
	text(row, name, UDim2.fromOffset(78, 0), UDim2.new(1, -174, 1, 0), 9, Theme.Colors.White, Theme.Fonts.Strong)
	local rp = text(row, points, UDim2.new(1, -92, 0, 0), UDim2.fromOffset(80, 38), 9, color == Theme.Colors.Electric and Theme.Colors.Electric or Theme.Colors.Silver, Theme.Fonts.Strong)
	rp.TextXAlignment = Enum.TextXAlignment.Right
end

local function lineBetween(parent: Instance, a: Vector2, b: Vector2, color: Color3, transparency: number, thicknessScale: number)
	local line = Instance.new("Frame")
	line.AnchorPoint = Vector2.new(.5, .5)
	line.BackgroundColor3 = color
	line.BackgroundTransparency = transparency
	line.BorderSizePixel = 0
	local dx = b.X - a.X
	local dy = b.Y - a.Y
	local length = math.sqrt(dx * dx + dy * dy)
	line.Position = UDim2.fromScale((a.X + b.X) / 2, (a.Y + b.Y) / 2)
	line.Size = UDim2.fromScale(thicknessScale, length)
	line.Rotation = math.deg(math.atan2(dy, dx)) - 90
	line.Parent = parent
	return line
end

local function drawRadar(parent: Instance, values: {[string]: number}?)
	local center = Vector2.new(.5, .53)
	local axis = {
		ATT = Vector2.new(.5, .08),
		MID = Vector2.new(.9, .36),
		PHY = Vector2.new(.75, .87),
		GK = Vector2.new(.25, .87),
		DEF = Vector2.new(.1, .36),
	}
	local order = {"ATT", "MID", "PHY", "GK", "DEF"}
	for _, scaleValue in {.35, .68, 1} do
		for index, key in order do
			local nextKey = order[index % #order + 1]
			local a = center:Lerp(axis[key], scaleValue)
			local b = center:Lerp(axis[nextKey], scaleValue)
			lineBetween(parent, a, b, Color3.fromHex("647A46"), scaleValue == 1 and .42 or .66, .006)
		end
	end
	for _, key in order do
		lineBetween(parent, center, axis[key], Color3.fromHex("647A46"), .78, .004)
	end
	local statPoints = {}
	for _, key in order do
		local value = math.clamp(tonumber(values and values[key]) or 84, 1, 99)
		local scaleValue = math.clamp(value / 99, .22, 1)
		statPoints[key] = center:Lerp(axis[key], scaleValue)
	end
	for index, key in order do
		local nextKey = order[index % #order + 1]
		lineBetween(parent, statPoints[key], statPoints[nextKey], Theme.Colors.Electric, .16, .012)
		lineBetween(parent, center, statPoints[key], Theme.Colors.Electric, .78, .006)
	end
	for _, key in order do
		local value = math.clamp(tonumber(values and values[key]) or 84, 1, 99)
		local pos = axis[key]
		local statPos = statPoints[key]
		local dot = Instance.new("Frame")
		dot.AnchorPoint = Vector2.new(.5, .5)
		dot.BackgroundColor3 = Theme.Colors.Electric
		dot.BorderSizePixel = 0
		dot.Position = UDim2.fromScale(statPos.X, statPos.Y)
		dot.Size = UDim2.fromOffset(8, 8)
		dot.Parent = parent
		corner(dot, 4)
		local label = text(parent, key .. "\n" .. tostring(value), UDim2.fromScale(pos.X - .11, pos.Y - .075), UDim2.fromScale(.22, .15), 7, Theme.Colors.White, Theme.Fonts.Strong)
		label.TextXAlignment = Enum.TextXAlignment.Center
		label.TextWrapped = false
	end
end

local function formationDots(parent: Instance, formationName: string)
	text(parent, "FORMATION", UDim2.new(.61, 0, .16, 0), UDim2.new(.35, -10, 0, 14), 8, Theme.Colors.Silver, Theme.Fonts.Body)
	local formationLabel = text(parent, formationName, UDim2.new(.61, 0, .235, 0), UDim2.new(.35, -10, 0, 20), 17, Theme.Colors.White, Theme.Fonts.Display)
	formationLabel.TextWrapped = false
	formationLabel.TextXAlignment = Enum.TextXAlignment.Center
	local pitch = Instance.new("Frame")
	pitch.BackgroundColor3 = Color3.fromHex("121B10")
	pitch.BackgroundTransparency = .05
	pitch.BorderSizePixel = 0
	pitch.Position = UDim2.new(.68, 0, .34, 0)
	pitch.Size = UDim2.new(.22, 0, .42, 0)
	pitch.Parent = parent
	corner(pitch, 6)
	stroke(pitch, Color3.fromHex("323C2F"), .25)
	local boundary = Instance.new("Frame")
	boundary.BackgroundTransparency = 1
	boundary.Position = UDim2.fromOffset(8, 7)
	boundary.Size = UDim2.new(1, -16, 1, -14)
	boundary.Parent = pitch
	stroke(boundary, Color3.fromHex("A6B598"), .48, 1)
	local mid = Instance.new("Frame")
	mid.AnchorPoint = Vector2.new(0, .5)
	mid.BackgroundColor3 = Color3.fromHex("8FA181")
	mid.BackgroundTransparency = .55
	mid.BorderSizePixel = 0
	mid.Position = UDim2.fromScale(.08, .5)
	mid.Size = UDim2.new(.84, 0, 0, 1)
	mid.Parent = pitch
	local circle = Instance.new("Frame")
	circle.AnchorPoint = Vector2.new(.5, .5)
	circle.BackgroundTransparency = 1
	circle.Position = UDim2.fromScale(.5, .5)
	circle.Size = UDim2.fromOffset(28, 28)
	circle.Parent = pitch
	corner(circle, 12)
	stroke(circle, Color3.fromHex("8FA181"), .55)
	for _, y in {.16, .84} do
		local box = Instance.new("Frame")
		box.AnchorPoint = Vector2.new(.5, .5)
		box.BackgroundTransparency = 1
		box.Position = UDim2.fromScale(.5, y)
		box.Size = UDim2.fromScale(.48, .16)
		box.Parent = pitch
		stroke(box, Color3.fromHex("8FA181"), .65, 1)
	end
	local dots = {
		{.5, .9},
		{.24, .72}, {.5, .72}, {.76, .72},
		{.24, .5}, {.5, .5}, {.76, .5},
		{.24, .28}, {.5, .28}, {.76, .28},
		{.5, .1},
	}
	for _, point in dots do
		local dot = Instance.new("Frame")
		dot.AnchorPoint = Vector2.new(.5, .5)
		dot.BackgroundColor3 = Theme.Colors.Electric
		dot.BorderSizePixel = 0
		dot.Position = UDim2.fromScale(point[1], point[2])
		dot.Size = UDim2.fromOffset(6, 6)
		dot.Parent = pitch
		corner(dot, 3)
	end
end

local function bestCards(parent: Instance, players: {{any}})
	for index, cardData in players do
		local card = CompactPlayerCard.new({
			Parent = parent,
			Card = cardData,
			Size = UDim2.new(.2, -5, .24, 0),
			ZIndex = parent:IsA("GuiObject") and parent.ZIndex + 2 or 3,
		})
		card.Position = UDim2.new(.29 + (index - 1) * .22, 0, .72, 0)
		card.Selectable = false
		for _, descendant in card:GetDescendants() do
			if descendant:IsA("TextLabel") then
				if descendant.Text == cardName(cardData) or string.find(descendant.Text, cardName(cardData), 1, true) then
					descendant.Text = firstName(cardData)
				end
			end
		end
	end
end

local function openObjectivePanel(root: Instance, objectives: {{any}}, context: any?)
	local old = root:FindFirstChild("DynastySeasonObjectivesOverlay")
	if old then old:Destroy() end
	local overlay = Instance.new("TextButton")
	overlay.Name = "DynastySeasonObjectivesOverlay"
	overlay.AutoButtonColor = false
	overlay.BackgroundColor3 = Theme.Colors.Black
	overlay.BackgroundTransparency = .14
	overlay.BorderSizePixel = 0
	overlay.Size = UDim2.fromScale(1, 1)
	overlay.Text = ""
	overlay.ZIndex = 90
	overlay.Parent = root
	local hub = panel(overlay, "SeasonObjectivesHub", UDim2.new(.5, -300, .5, -185), UDim2.fromOffset(600, 370), true)
	hub.ZIndex = 91
	text(hub, "SEASON OBJECTIVES", UDim2.fromOffset(22, 16), UDim2.new(1, -150, 0, 34), 24, Theme.Colors.White, Theme.Fonts.Display).ZIndex = 92
	text(hub, "5 LONG-TERM OBJECTIVES ACTIVE THIS SEASON", UDim2.fromOffset(24, 50), UDim2.new(1, -48, 0, 18), 9, Theme.Colors.Electric, Theme.Fonts.Strong).ZIndex = 92
	for index, item in objectives do
		objectiveRow(hub, 82 + (index - 1) * 48, item, context)
		if index >= 5 then break end
	end
	local close = Button.new({Text = "BACK", Variant = "Secondary", Size = UDim2.fromOffset(130, 36), OnActivated = function() overlay:Destroy() end})
	close.Position = UDim2.new(.5, -65, 1, -48)
	close.ZIndex = 93
	close.Parent = hub
end

local function openWeeklyPanel(root: Instance, objectives: {{any}}, resetLabel: string, context: any?)
	local old = root:FindFirstChild("DynastyWeeklyObjectivesOverlay")
	if old then old:Destroy() end
	local overlay = Instance.new("TextButton")
	overlay.Name = "DynastyWeeklyObjectivesOverlay"
	overlay.AutoButtonColor = false
	overlay.BackgroundColor3 = Theme.Colors.Black
	overlay.BackgroundTransparency = .14
	overlay.BorderSizePixel = 0
	overlay.Size = UDim2.fromScale(1, 1)
	overlay.Text = ""
	overlay.ZIndex = 90
	overlay.Parent = root
	local hub = panel(overlay, "WeeklyObjectivesHub", UDim2.new(.5, -300, .5, -190), UDim2.fromOffset(600, 380), true)
	hub.ZIndex = 91
	text(hub, "WEEKLY OBJECTIVES", UDim2.fromOffset(22, 16), UDim2.new(1, -150, 0, 34), 24, Theme.Colors.White, Theme.Fonts.Display).ZIndex = 92
	local reset = text(hub, resetLabel, UDim2.new(1, -168, 0, 24), UDim2.fromOffset(144, 18), 10, Theme.Colors.Electric, Theme.Fonts.Strong)
	reset.TextXAlignment = Enum.TextXAlignment.Right
	reset.ZIndex = 92
	for index, item in objectives do
		weeklyObjectiveRow(hub, 76 + (index - 1) * 42, item, context)
		if index >= 5 then break end
	end
	local close = Button.new({Text = "BACK", Variant = "Secondary", Size = UDim2.fromOffset(130, 36), OnActivated = function() overlay:Destroy() end})
	close.Position = UDim2.new(.5, -65, 1, -48)
	close.ZIndex = 93
	close.Parent = hub
end

local function openLeaderboardPanel(root: Instance, context: any, ranked: any, rp: number)
	local old = root:FindFirstChild("DynastyLeaderboardOverlay")
	if old then old:Destroy() end
	local rows = fetchLeaderboard(context, ranked)
	local overlay = Instance.new("TextButton")
	overlay.Name = "DynastyLeaderboardOverlay"
	overlay.AutoButtonColor = false
	overlay.BackgroundColor3 = Theme.Colors.Black
	overlay.BackgroundTransparency = .14
	overlay.BorderSizePixel = 0
	overlay.Size = UDim2.fromScale(1, 1)
	overlay.Text = ""
	overlay.ZIndex = 90
	overlay.Parent = root
	local hub = panel(overlay, "RPLeaderboardHub", UDim2.new(.5, -330, .5, -245), UDim2.fromOffset(660, 490), true)
	hub.ZIndex = 91
	text(hub, "RP LEADERBOARD", UDim2.fromOffset(22, 16), UDim2.new(1, -150, 0, 34), 25, Theme.Colors.White, Theme.Fonts.Display).ZIndex = 92
	text(hub, "SEASON 1 - TOP 100 BY RP", UDim2.fromOffset(24, 50), UDim2.new(1, -48, 0, 18), 9, Theme.Colors.Electric, Theme.Fonts.Strong).ZIndex = 92
	local list = Instance.new("ScrollingFrame")
	list.Name = "Top100List"
	list.BackgroundTransparency = 1
	list.BorderSizePixel = 0
	list.Position = UDim2.fromOffset(22, 78)
	list.Size = UDim2.new(1, -44, 1, -140)
	list.CanvasSize = UDim2.fromOffset(0, math.max(1, #rows) * 38)
	list.ScrollBarThickness = 4
	list.ZIndex = 92
	list.Parent = hub
	if #rows == 0 then
		local empty = text(list, "No players have earned RP yet.", UDim2.fromOffset(0, 24), UDim2.new(1, 0, 0, 28), 13, Theme.Colors.Silver, Theme.Fonts.Strong)
		empty.TextXAlignment = Enum.TextXAlignment.Center
		empty.ZIndex = 93
	end
	for index, rowData in rows do
		local row = panel(hub, "LeaderboardRow", UDim2.fromOffset(22, 82 + (index - 1) * 38), UDim2.new(1, -44, 0, 32), false)
		row.Parent = list
		row.Position = UDim2.fromOffset(0, (index - 1) * 38)
		row.Size = UDim2.new(1, -6, 0, 32)
		row.ZIndex = 92
		local rankColor = index == 1 and Theme.Colors.Warning or index == 2 and Color3.fromHex("C9CED6") or index == 3 and Color3.fromHex("D17A35") or Theme.Colors.Electric
		text(row, tostring(rowData.Rank or index), UDim2.fromOffset(10, 0), UDim2.fromOffset(34, 32), 10, rankColor, Theme.Fonts.Display).TextXAlignment = Enum.TextXAlignment.Center
		text(row, tostring(rowData.Name or "Player"), UDim2.fromOffset(56, 0), UDim2.new(1, -190, 1, 0), 11, Theme.Colors.White, Theme.Fonts.Strong).ZIndex = 93
		local points = text(row, tostring(rowData.Points or "0 RP"), UDim2.new(1, -132, 0, 0), UDim2.fromOffset(118, 32), 11, rankColor, Theme.Fonts.Strong)
		points.TextXAlignment = Enum.TextXAlignment.Right
	end
	local close = Button.new({Text = "BACK", Variant = "Secondary", Size = UDim2.fromOffset(130, 36), OnActivated = function() overlay:Destroy() end})
	close.Position = UDim2.new(.5, -65, 1, -48)
	close.ZIndex = 93
	close.Parent = hub
end

local function resultColor(result: string?): Color3
	if result == "Win" then return Theme.Colors.Electric end
	if result == "Loss" then return Color3.fromHex("FF4C5E") end
	if result == "Draw" then return Color3.fromHex("FFD84A") end
	return Theme.Colors.Silver
end

local function historyOpponent(entry: any): string
	local opponent = tostring(entry and entry.Opponent or "OPPONENT")
	local team = tostring(entry and (entry.OpponentTeamName or entry.TeamName) or "")
	local tag = tostring(entry and (entry.OpponentTag or entry.TeamTag) or "")
	if team ~= "" and tag ~= "" then return opponent .. "  /  " .. team .. " (" .. string.upper(tag) .. ")" end
	if team ~= "" then return opponent .. "  /  " .. team end
	if tag ~= "" then return opponent .. "  /  " .. string.upper(tag) end
	return opponent
end

local function openRankedHistoryPanel(root: Instance, ranked: any)
	local old = root:FindFirstChild("DynastyRankedHistoryOverlay")
	if old then old:Destroy() end
	local overlay = Instance.new("TextButton")
	overlay.Name = "DynastyRankedHistoryOverlay"
	overlay.AutoButtonColor = false
	overlay.BackgroundColor3 = Theme.Colors.Black
	overlay.BackgroundTransparency = .14
	overlay.BorderSizePixel = 0
	overlay.Size = UDim2.fromScale(1, 1)
	overlay.Text = ""
	overlay.ZIndex = 90
	overlay.Parent = root
	local hub = panel(overlay, "RankedHistoryHub", UDim2.new(.5, -390, .5, -245), UDim2.fromOffset(780, 490), true)
	hub.ZIndex = 91
	text(hub, "MATCH HISTORY", UDim2.fromOffset(22, 16), UDim2.new(1, -170, 0, 34), 25, Theme.Colors.White, Theme.Fonts.Display).ZIndex = 92
	text(hub, "SEASON RECORD  /  " .. tostring(ranked.Wins or 0) .. "W - " .. tostring(ranked.Draws or 0) .. "D - " .. tostring(ranked.Losses or 0) .. "L", UDim2.fromOffset(24, 50), UDim2.new(1, -48, 0, 18), 9, Theme.Colors.Electric, Theme.Fonts.Strong).ZIndex = 92
	local list = Instance.new("ScrollingFrame")
	list.Name = "HistoryRows"
	list.BackgroundTransparency = 1
	list.BorderSizePixel = 0
	list.Position = UDim2.fromOffset(22, 80)
	list.Size = UDim2.new(1, -44, 1, -146)
	list.CanvasSize = UDim2.fromOffset(0, math.max(1, #(ranked.History or {})) * 54)
	list.ScrollBarThickness = 4
	list.ZIndex = 92
	list.Parent = hub
	local rows = type(ranked.History) == "table" and ranked.History or {}
	if #rows == 0 then
		local empty = text(list, "No ranked matches yet.", UDim2.fromOffset(0, 120), UDim2.new(1, 0, 0, 32), 15, Theme.Colors.Silver, Theme.Fonts.Display)
		empty.TextXAlignment = Enum.TextXAlignment.Center
		empty.ZIndex = 93
	end
	for index, entry in rows do
		if index > 50 then break end
		local row = panel(list, "HistoryRow", UDim2.fromOffset(0, (index - 1) * 54), UDim2.new(1, -6, 0, 46), false)
		row.ZIndex = 92
		local result = tostring(entry.Result or "")
		text(row, string.upper(result), UDim2.fromOffset(12, 6), UDim2.fromOffset(70, 18), 9, resultColor(result), Theme.Fonts.Display).ZIndex = 93
		text(row, tostring(entry.Score or "0-0") .. "  VS  " .. historyOpponent(entry), UDim2.fromOffset(92, 6), UDim2.new(1, -260, 0, 18), 9, Theme.Colors.White, Theme.Fonts.Strong).ZIndex = 93
		local delta = tonumber(entry.RPDelta) or 0
		local deltaText = (delta >= 0 and "+" or "") .. tostring(delta) .. " RP"
		local rpLabel = text(row, deltaText, UDim2.new(1, -132, 0, 6), UDim2.fromOffset(116, 18), 9, delta >= 0 and Theme.Colors.Electric or Color3.fromHex("FF4C5E"), Theme.Fonts.Strong)
		rpLabel.TextXAlignment = Enum.TextXAlignment.Right
		local dateText = tonumber(entry.At) and os.date("%Y-%m-%d", tonumber(entry.At)) or ""
		text(row, dateText, UDim2.fromOffset(92, 25), UDim2.new(1, -112, 0, 16), 8, Theme.Colors.Silver, Theme.Fonts.Body).ZIndex = 93
	end
	local close = Button.new({Text = "BACK", Variant = "Secondary", Size = UDim2.fromOffset(130, 36), OnActivated = function() overlay:Destroy() end})
	close.Position = UDim2.new(.5, -65, 1, -48)
	close.ZIndex = 93
	close.Parent = hub
end

function DynastyPage.new(context: any): Frame
	local group, scroll = PageBase.new("Dynasty", 820)
	scroll.BackgroundColor3 = Color3.fromHex("020302")
	scroll.BackgroundTransparency = 0
	local data = context and context.Data or {}
	local serviceRanked = type(data.Ranked) == "table" and data.Ranked or {}
	local currency = type(data.Currency) == "table" and data.Currency or {}
	local progression = type(data.Progression) == "table" and data.Progression or {}
	local profileRanked = type(progression.Ranked) == "table" and progression.Ranked or {}
	local hasServiceRanked = serviceRanked.VoltraRating ~= nil
		or serviceRanked.RP ~= nil
		or type(serviceRanked.History) == "table"
	local ranked = hasServiceRanked and serviceRanked or profileRanked
	local matchStats = type(progression.MatchStats) == "table" and progression.MatchStats or {}
	local rankedMatchStats = type(matchStats.Ranked) == "table" and matchStats.Ranked or {}
	local coins = tonumber(currency.Coins) or 26602
	local rawRP = tonumber(ranked.VoltraRating)
	if rawRP == nil then rawRP = tonumber(ranked.RP) end
	if rawRP == nil then rawRP = tonumber(ranked.Rating) end
	local rp = math.max(0, math.floor(rawRP or 0))
	local wins = math.max(0, math.floor(tonumber(ranked.Wins) or tonumber(rankedMatchStats.Wins) or 0))
	local draws = math.max(0, math.floor(tonumber(ranked.Draws) or tonumber(rankedMatchStats.Draws) or 0))
	local losses = math.max(0, math.floor(tonumber(ranked.Losses) or tonumber(rankedMatchStats.Losses) or 0))
	local rankName, rankRoman, rankLabel, rankMin, rankMax = rankInfo(rp)
	local divisionNumber = math.clamp(math.floor(tonumber(progression.CurrentDivision and progression.CurrentDivision.Index or progression.HighestUnlockedDivision) or 4), 1, 10)
	local seasonObjectives = resolveSeasonObjectives(data)
	local weeklyObjectives = resolveObjectives(data, WEEKLY_OBJECTIVES, 5, "weekly", "Weekly")
	local weeklyResetLabel = resetText(progression)
	local seasonEndLabel = seasonEndsText(progression)
	local ascensionData = type(progression.Ascension) == "table" and progression.Ascension or {}
	local nextOpponent = type(ascensionData.NextOpponent) == "table" and ascensionData.NextOpponent or {}
	local leaguePosition = math.max(1, math.floor(tonumber(ascensionData.LeaguePosition) or 8))
	local opponentName = tostring(nextOpponent.Name or "NEXT OPPONENT")
	local opponentOVR = math.max(0, math.floor(tonumber(nextOpponent.OVR) or 0))
	local opponentPlaystyle = tostring(nextOpponent.Playstyle or "Balanced")
	local bestPlayers = bestLineupPlayers(progression)
	local teamOvr = math.max(65, squadOverall(bestPlayers))
	local radarValues = squadRadarValues(bestPlayers)
	local squadState = type(progression.SquadState) == "table" and progression.SquadState or {}
	local formationName = tostring(progression.Formation or squadState.formation or squadState.Formation or "4-3-3")
	local leaderboard = leaderboardRows(ranked, 5)
	local clubIdentity = type(progression.ClubMembership) == "table" and progression.ClubMembership or {}
	local clubName = tostring(clubIdentity.Name or clubIdentity.ClubName or "Voltra FC")
	local mainW = .735
	local gap = 12

	local hero = panel(scroll, "DynastyHero", UDim2.fromOffset(0, 0), UDim2.new(mainW, -gap, 0, 150), true)
	local heroBackground = image(hero, HERO_BACKGROUND, UDim2.fromScale(0, 0), UDim2.fromScale(1, 1), 1)
	heroBackground.ImageTransparency = .08
	heroBackground.ScaleType = Enum.ScaleType.Crop
	local shade = Instance.new("Frame")
	shade.BackgroundColor3 = Color3.fromHex("020302")
	shade.BackgroundTransparency = .34
	shade.BorderSizePixel = 0
	shade.Size = UDim2.fromScale(1, 1)
	shade.ZIndex = 2
	shade.Parent = hero
	local shadeGrad = Instance.new("UIGradient")
	shadeGrad.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, .04),
		NumberSequenceKeypoint.new(.45, .2),
		NumberSequenceKeypoint.new(1, .65),
	})
	shadeGrad.Parent = shade
	text(hero, "BUILD YOUR CLUB", UDim2.fromOffset(22, 18), UDim2.new(.45, 0, 0, 22), 15, Theme.Colors.Electric, Theme.Fonts.Strong).ZIndex = 3
	text(hero, "DYNASTY", UDim2.fromOffset(22, 40), UDim2.new(.5, 0, 0, 56), 43, Theme.Colors.White, Theme.Fonts.Display).ZIndex = 3
	text(hero, "Grow your squad, rise through Ascension,\nand compete in global Ranked.", UDim2.fromOffset(24, 98), UDim2.new(.44, 0, 0, 42), 12, Theme.Colors.White, Theme.Fonts.Body).ZIndex = 3

	local club = panel(scroll, "ClubSnapshot", UDim2.new(mainW, gap, 0, 0), UDim2.new(1 - mainW, -gap, 0, 224), false)
	text(club, "CLUB SNAPSHOT", UDim2.fromOffset(12, 8), UDim2.new(1, -24, 0, 18), 9, Theme.Colors.White, Theme.Fonts.Strong)
	local badge = BadgePreview.new(club, {
		BadgeShape = clubIdentity.BadgeShape or "Shield",
		BadgePreset = clubIdentity.BadgePreset or "Elite",
		BadgeSymbol = clubIdentity.BadgeSymbol or "Lightning Bolt",
		PrimaryColor = clubIdentity.PrimaryColor or "neon_lime",
		SecondaryColor = clubIdentity.SecondaryColor or "pure_black",
		AccentColor = clubIdentity.AccentColor or "electric_green",
	}, UDim2.fromOffset(86, 86))
	badge.Position = UDim2.fromOffset(12, 42)
	local clubTitle = text(club, clubName, UDim2.fromOffset(106, 32), UDim2.new(1, -118, 0, 25), 15, Theme.Colors.White, Theme.Fonts.Display)
	clubTitle.TextWrapped = false
	clubTitle.TextTruncate = Enum.TextTruncate.AtEnd
	local established = text(club, "Established 2024", UDim2.fromOffset(108, 56), UDim2.new(1, -120, 0, 16), 8, Theme.Colors.Silver, Theme.Fonts.Body)
	established.TextWrapped = false
	compactSnapshotLine(club, 84, "TOTAL POWER", "84,250", POWER_ICON, Theme.Colors.Electric)
	compactSnapshotLine(club, 119, "COINS EARNED", formatNumber(coins), COINS_ICON, Theme.Colors.Warning)
	compactFormLine(club, 154, {"W", "W", "D", "W", "L"})

	local ascension = panel(scroll, "AscensionCard", UDim2.fromOffset(0, 166), UDim2.new(mainW * .505, -gap, 0, 250), true)
	text(ascension, "ASCENSION", UDim2.fromScale(.04, .045), UDim2.fromScale(.44, .15), 28, Theme.Colors.White, Theme.Fonts.Display)
	text(ascension, "Rise through divisions, improve your\nsquad, and unlock rewards.", UDim2.fromScale(.045, .18), UDim2.fromScale(.36, .17), 10, Theme.Colors.Silver, Theme.Fonts.Body)
	local ascGlow = Instance.new("Frame")
	ascGlow.BackgroundColor3 = Theme.Colors.Electric
	ascGlow.BackgroundTransparency = .84
	ascGlow.BorderSizePixel = 0
	ascGlow.Position = UDim2.fromScale(.28, .14)
	ascGlow.Size = UDim2.fromScale(.23, .68)
	ascGlow.Rotation = 24
	ascGlow.Parent = ascension
	for index = 1, 6 do
		local slot = Instance.new("Frame")
		slot.BackgroundColor3 = index == divisionNumber and Theme.Colors.Electric or Color3.fromHex("151A12")
		slot.BackgroundTransparency = index == divisionNumber and .05 or .28
		slot.BorderSizePixel = 0
		slot.Position = UDim2.fromScale(.045, .355 + (index - 1) * .083)
		slot.Size = UDim2.fromScale(.065, .072)
		slot.Parent = ascension
		corner(slot, 3)
		text(slot, tostring(index), UDim2.fromScale(0, 0), UDim2.fromScale(1, 1), 8, index == divisionNumber and Theme.Colors.Black or Theme.Colors.White, Theme.Fonts.Strong).TextXAlignment = Enum.TextXAlignment.Center
	end
	ascensionDivisionBadge(ascension, divisionNumber)
	local ascInfo = panel(ascension, "AscensionInfo", UDim2.fromScale(.48, .125), UDim2.fromScale(.47, .56), false)
	text(ascInfo, "LEAGUE POSITION", UDim2.fromScale(.08, .055), UDim2.fromScale(.84, .1), 8, Theme.Colors.Silver, Theme.Fonts.Body)
	text(ascInfo, ordinal(leaguePosition), UDim2.fromScale(.08, .18), UDim2.fromScale(.84, .18), 22, Theme.Colors.Electric, Theme.Fonts.Display).TextWrapped = false
	text(ascInfo, "NEXT OPPONENT", UDim2.fromScale(.08, .46), UDim2.fromScale(.84, .1), 8, Theme.Colors.Silver, Theme.Fonts.Body)
	local opponentLabel = text(ascInfo, opponentName, UDim2.fromScale(.08, .58), UDim2.fromScale(.84, .15), 11, Theme.Colors.White, Theme.Fonts.Strong)
	opponentLabel.TextWrapped = false
	opponentLabel.TextTruncate = Enum.TextTruncate.AtEnd
	text(ascInfo, string.format("%d OVR  /  %s", opponentOVR, string.upper(opponentPlaystyle)), UDim2.fromScale(.08, .77), UDim2.fromScale(.84, .15), 10, Theme.Colors.Warning, Theme.Fonts.Strong).TextWrapped = false
	local ascButton = Button.new({Text = "CONTINUE ASCENSION", Variant = "Primary", Size = UDim2.fromScale(.92, .16), OnActivated = function()
		if context and context.Navigate then context.Navigate("Campaign") end
	end})
	ascButton.Position = UDim2.fromScale(.04, .80)
	ascButton.Parent = ascension

	local rankedPanel = panel(scroll, "GlobalRanked", UDim2.new(mainW * .505, gap, 0, 166), UDim2.new(mainW * .495, -gap, 0, 250), false)
	local rankedTitle = text(rankedPanel, "GLOBAL RANKED", UDim2.fromOffset(22, 14), UDim2.new(1, -44, 0, 36), 26, Theme.Colors.White, Theme.Fonts.Display)
	rankedTitle.TextWrapped = false
	rankedTitle.TextTruncate = Enum.TextTruncate.None
	text(rankedPanel, "Face other players online and climb the\nworldwide leaderboard.", UDim2.fromOffset(24, 48), UDim2.new(.47, 0, 0, 42), 9, Theme.Colors.Silver, Theme.Fonts.Body)
	rankedBadge(rankedPanel, rankName, rankRoman)
	text(rankedPanel, "CURRENT RANK", UDim2.new(.62, 0, .25, 0), UDim2.new(.36, 0, 0, 16), 8, Theme.Colors.Silver, Theme.Fonts.Body)
	text(rankedPanel, rankLabel, UDim2.new(.62, 0, .32, 0), UDim2.new(.36, 0, 0, 24), 16, Theme.Colors.Warning, Theme.Fonts.Display)
	text(rankedPanel, "RANK POINTS", UDim2.new(.62, 0, .43, 0), UDim2.new(.36, 0, 0, 16), 8, Theme.Colors.Silver, Theme.Fonts.Body)
	text(rankedPanel, formatNumber(rp) .. " RP", UDim2.new(.62, 0, .50, 0), UDim2.new(.36, 0, 0, 28), 22, Theme.Colors.White, Theme.Fonts.Display)
	text(rankedPanel, "SEASON RECORD", UDim2.new(.62, 0, .64, 0), UDim2.new(.36, 0, 0, 16), 8, Theme.Colors.Silver, Theme.Fonts.Body)
	text(rankedPanel, string.format("%dW - %dD - %dL", wins, draws, losses), UDim2.new(.62, 0, .71, 0), UDim2.new(.36, 0, 0, 24), 14, Theme.Colors.White, Theme.Fonts.Display)
	progress(rankedPanel, rankMax > 9000 and 1 or (rp - rankMin) / math.max(1, rankMax - rankMin), UDim2.new(.62, 0, .84, 0), UDim2.new(.31, 0, 0, 7))
	local rankedStart = Button.new({Text = "START RANKED", Variant = "Primary", Size = UDim2.new(.48, -18, 0, 38), OnActivated = function()
		local root = context and context.Root or group
		local result = MatchSetupService:JoinRankedQueue()
		if type(result) == "table" and result.Success then
			if type(result.Data) == "table" and result.Data.Status == "Matched" then
				RankedQueuePresentation.ShowMatchFound(root, result.Data, function() end)
			else
				RankedQueuePresentation.StartSearching(root)
			end
			if context.Toast then context.Toast({Title = "RANKED", Message = result and result.Message or "Searching for a ranked opponent.", Kind = "Info"}) end
		elseif context and context.Toast then
			context.Toast({Title = "RANKED", Message = type(result) == "table" and result.Message or "Unable to start ranked queue.", Kind = "Error"})
		end
	end})
	rankedStart.Position = UDim2.fromOffset(16, 204)
	rankedStart.Parent = rankedPanel
	local boardButton = Button.new({Text = "VIEW HISTORY", Variant = "Secondary", Size = UDim2.new(.48, -18, 0, 38), OnActivated = function()
		openRankedHistoryPanel(group, ranked)
	end})
	boardButton.Position = UDim2.new(.52, 0, 0, 204)
	boardButton.Parent = rankedPanel

	local weekly = panel(scroll, "WeeklyObjectives", UDim2.new(mainW, gap, 0, 238), UDim2.new(1 - mainW, -gap, 0, 282), false)
	text(weekly, "WEEKLY OBJECTIVES", UDim2.fromOffset(16, 12), UDim2.new(.62, 0, 0, 22), 12, Theme.Colors.White, Theme.Fonts.Strong)
	text(weekly, weeklyResetLabel, UDim2.new(1, -122, 0, 12), UDim2.fromOffset(106, 22), 9, Theme.Colors.Electric, Theme.Fonts.Strong).TextXAlignment = Enum.TextXAlignment.Right
	for index, item in weeklyObjectives do
		weeklyObjectiveRow(weekly, 42 + (index - 1) * 39, item, context)
		if index >= 5 then break end
	end
	local allWeekly = Button.new({Text = "View Weekly", Variant = "Secondary", Size = UDim2.new(1, -24, 0, 28), OnActivated = function() openWeeklyPanel(group, weeklyObjectives, weeklyResetLabel, context) end})
	allWeekly.Position = UDim2.new(0, 12, 1, -36)
	allWeekly.Parent = weekly

	local squad = panel(scroll, "SquadStatus", UDim2.fromOffset(0, 432), UDim2.new(mainW * .35, -gap, 0, 202), false)
	text(squad, "SQUAD STATUS", UDim2.fromOffset(14, 10), UDim2.new(1, -28, 0, 20), 12, Theme.Colors.White, Theme.Fonts.Strong)
	text(squad, "OVR", UDim2.fromOffset(16, 46), UDim2.fromOffset(60, 16), 8, Theme.Colors.Silver, Theme.Fonts.Body)
	text(squad, tostring(teamOvr), UDim2.fromOffset(16, 62), UDim2.fromOffset(70, 46), 36, Theme.Colors.Electric, Theme.Fonts.Display)
	local radar = Instance.new("Frame")
	radar.BackgroundTransparency = 1
	radar.Position = UDim2.new(.27, 0, .16, 0)
	radar.Size = UDim2.new(.29, 0, .48, 0)
	radar.Parent = squad
	drawRadar(radar, radarValues)
	formationDots(squad, formationName)
	text(squad, "BEST PLAYERS", UDim2.fromOffset(16, 142), UDim2.new(.28, 0, 0, 16), 8, Theme.Colors.Silver, Theme.Fonts.Body)
	bestCards(squad, bestPlayers)

	local season = panel(scroll, "SeasonObjectives", UDim2.new(mainW * .35, gap, 0, 432), UDim2.new(mainW * .65, -gap, 0, 202), false)
	text(season, "SEASON OBJECTIVES", UDim2.fromOffset(14, 10), UDim2.new(.6, 0, 0, 20), 12, Theme.Colors.White, Theme.Fonts.Strong)
	text(season, seasonEndLabel, UDim2.new(1, -116, 0, 11), UDim2.fromOffset(102, 20), 9, Theme.Colors.Silver, Theme.Fonts.Body).TextXAlignment = Enum.TextXAlignment.Right
	for index = 1, 3 do
		objectiveRow(season, 40 + (index - 1) * 46, seasonObjectives[index], context)
	end
	local allObjectives = Button.new({Text = "View All Objectives", Variant = "Secondary", Size = UDim2.new(1, -24, 0, 30), OnActivated = function() openObjectivePanel(group, seasonObjectives, context) end})
	allObjectives.Position = UDim2.new(0, 12, 1, -38)
	allObjectives.Parent = season

	local players = panel(scroll, "TopPlayers", UDim2.new(mainW, gap, 0, 536), UDim2.new(1 - mainW, -gap, 0, 292), false)
	text(players, "TOP PLAYERS", UDim2.fromOffset(16, 12), UDim2.new(.6, 0, 0, 22), 12, Theme.Colors.White, Theme.Fonts.Strong)
	text(players, "Season 1", UDim2.new(1, -92, 0, 12), UDim2.fromOffset(76, 22), 9, Theme.Colors.Electric, Theme.Fonts.Strong).TextXAlignment = Enum.TextXAlignment.Right
	if #leaderboard == 0 then
		local empty = text(players, "No players have earned RP yet.", UDim2.fromOffset(18, 78), UDim2.new(1, -36, 0, 34), 12, Theme.Colors.Silver, Theme.Fonts.Strong)
		empty.TextXAlignment = Enum.TextXAlignment.Center
	end
	for index = 1, math.min(5, #leaderboard) do
		local rowData = leaderboard[index]
		local color = index == 1 and Theme.Colors.Warning or index == 2 and Color3.fromHex("C9CED6") or index == 3 and Color3.fromHex("D17A35") or index == 4 and Theme.Colors.Electric or Theme.Colors.Silver
		topPlayer(players, 44 + (index - 1) * 39, tostring(rowData.Rank or index), tostring(rowData.Name or "Player"), tostring(rowData.Points or "0 RP"), color)
	end
	local fullBoard = Button.new({Text = "View Full Leaderboard", Variant = "Secondary", Size = UDim2.new(1, -24, 0, 34), OnActivated = function() openLeaderboardPanel(group, context, ranked, rp) end})
	fullBoard.Position = UDim2.new(0, 12, 1, -46)
	fullBoard.Parent = players

	return group
end

return DynastyPage

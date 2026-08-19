--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Theme = require(ReplicatedStorage.VTR.Shared.Theme)
local Visual = require(script.Parent.ClubVisualComponents)

local Component = {}

local function formText(form: any): string
	local values = {}
	for _, value in type(form) == "table" and form or {} do table.insert(values, tostring(value)) end
	return #values > 0 and table.concat(values, " ") or "—"
end

function Component.new(parent: Instance, props: any): Frame
	local season = props.Season or {}
	local league = props.League or {}
	local rows = season.LeagueTable or {}
	local mobile = props.Mobile == true
	local height = 116 + math.max(1, #rows) * (mobile and 37 or 40)
	local root = Visual.TicketSurface(parent, UDim2.new(1, 0, 0, height), Theme.Colors.Electric)
	root.Name = "LeagueStandingsWorkspace"
	root:SetAttribute("VTRLeagueStandings", true)
	Visual.Label(root, "NATIONAL LEAGUE  //  CURRENT STANDINGS", UDim2.fromOffset(20, 12), UDim2.new(1, -40, 0, 16), 8, Theme.Colors.Electric, Theme.Fonts.Strong)
	Visual.Label(root, string.upper(tostring(league.Name or "NATIONAL LEAGUE")), UDim2.fromOffset(20, 31), UDim2.new(1, -40, 0, 26), mobile and 16 or 20, Theme.Colors.White, Theme.Fonts.Display)
	local phase = tostring(season.Status or "Preseason")
	local round = math.max(0, math.floor(tonumber(season.LeagueFixturesCompleted) or 0))
	Visual.Label(root, string.upper(phase) .. "  •  MATCHDAY " .. tostring(round + 1) .. " NEXT", UDim2.fromOffset(20, 61), UDim2.new(1, -40, 0, 16), 7, Theme.Colors.Silver, Theme.Fonts.Strong)

	local tableTop = 88
	local headings = Visual.Label(root, "#     CLUB                                      P     GD     PTS     FORM", UDim2.fromOffset(20, tableTop), UDim2.new(1, -40, 0, 14), 7, Theme.Colors.Muted, Theme.Fonts.Strong)
	headings.TextTruncate = Enum.TextTruncate.AtEnd
	for index, row in rows do
		local y = tableTop + 18 + (index - 1) * (mobile and 37 or 40)
		local user = row.IsUser == true
		local line = Instance.new("Frame")
		line.Name = "LeagueStandingRow"
		line.BackgroundColor3 = user and Color3.fromRGB(43, 64, 28) or Color3.fromRGB(25, 30, 28)
		line.BackgroundTransparency = user and 0 or .15
		line.BorderSizePixel = 0
		line.Position = UDim2.fromOffset(16, y)
		line.Size = UDim2.new(1, -32, 0, mobile and 33 or 36)
		line.Parent = root
		local corner = Instance.new("UICorner") corner.CornerRadius = UDim.new(0, 6) corner.Parent = line
		Visual.Label(line, tostring(row.Position or index), UDim2.fromOffset(8, 0), UDim2.fromOffset(20, 33), 9, user and Theme.Colors.Electric or Theme.Colors.Silver, Theme.Fonts.Display).TextXAlignment = Enum.TextXAlignment.Center
		local club = Visual.Label(line, string.upper(tostring(row.ClubName or "CLUB")), UDim2.fromOffset(36, 0), UDim2.new(.54, -36, 0, 33), mobile and 7 or 8, Theme.Colors.White, Theme.Fonts.Strong)
		club.TextTruncate = Enum.TextTruncate.AtEnd
		local played = Visual.Label(line, tostring(row.Played or 0), UDim2.new(.56, 0, 0, 0), UDim2.new(.08, 0, 1, 0), 8, Theme.Colors.Silver, Theme.Fonts.Strong) played.TextXAlignment = Enum.TextXAlignment.Center
		local gd = tonumber(row.GoalDifference) or 0
		local goalDifference = Visual.Label(line, string.format("%+d", gd), UDim2.new(.66, 0, 0, 0), UDim2.new(.10, 0, 1, 0), 8, gd >= 0 and Theme.Colors.Electric or Theme.Colors.Warning, Theme.Fonts.Strong) goalDifference.TextXAlignment = Enum.TextXAlignment.Center
		local points = Visual.Label(line, tostring(row.Points or 0), UDim2.new(.78, 0, 0, 0), UDim2.new(.09, 0, 1, 0), 9, Theme.Colors.White, Theme.Fonts.Display) points.TextXAlignment = Enum.TextXAlignment.Center
		local form = Visual.Label(line, formText(row.Form), UDim2.new(.87, 0, 0, 0), UDim2.new(.13, -4, 1, 0), mobile and 6 or 7, Theme.Colors.Silver, Theme.Fonts.Strong) form.TextXAlignment = Enum.TextXAlignment.Center form.TextTruncate = Enum.TextTruncate.AtEnd
	end
	return root
end

return Component

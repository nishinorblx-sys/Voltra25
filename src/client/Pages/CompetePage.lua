--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Theme = require(ReplicatedStorage.VTR.Shared.Theme)
local PageBase = require(script.Parent.PageBase)
local Panel = require(script.Parent.Parent.Components.Panel)
local Button = require(script.Parent.Parent.Components.Button)
local ClubDynastyService = require(script.Parent.Parent.Services.ClubDynastyService)

local Page = {}
local order = { "continental_crown", "global_ranked", "club_cup", "global_club_finals", "global_nations_cup" }

local function label(parent: Instance, value: string, position: UDim2, size: UDim2, textSize: number, color: Color3?, font: Enum.Font?): TextLabel
	local result = PageBase.label(value, textSize, color or Theme.Colors.White, font or Theme.Fonts.Body)
	result.Position = position
	result.Size = size
	result.TextWrapped = true
	result.Parent = parent
	return result
end

local function statusText(item: any): string
	local active = item.Active
	if type(active) == "table" then
		if active.Status == "Active" then return string.upper(tostring(active.Stage or "IN PROGRESS")) end
		return string.upper(tostring(active.Status or "COMPLETE"))
	end
	return item.Available and "QUALIFIED" or string.upper(tostring(item.Reason or "LOCKED"))
end

function Page.new(context: any): Frame
	local group, scroll = PageBase.new("Compete", 1370)
	group:SetAttribute("VTRPageCleanup", true)
	local state: any? = nil
	local loading = false

	local function clear()
		for _, child in scroll:GetChildren() do if child:IsA("GuiObject") then child:Destroy() end end
	end

	local render: () -> ()
	local function refresh()
		loading = true
		local response = ClubDynastyService:GetState()
		loading = false
		if response.Success then state = response.Data else context.Toast({ Title = "COMPETE", Message = response.Message, Kind = "Error" }) end
		render()
	end

	local function act(callback: () -> any)
		if loading then return end
		loading = true
		local response = callback()
		loading = false
		if not response.Success then context.Toast({ Title = "COMPETE", Message = response.Message, Kind = "Error" }) return end
		if response.Data and response.Data.Navigate then context.Navigate(response.Data.Navigate) return end
		if response.Data and response.Data.Competitions then state = response.Data end
		render()
	end

	render = function()
		clear()
		local heading = label(scroll, "COMPETE", UDim2.fromOffset(0, 0), UDim2.new(1, 0, 0, 44), 32, Theme.Colors.White, Theme.Fonts.Display)
		heading.Name = "Heading"
		heading:SetAttribute("VTRHeadingEntrance", true)
		label(scroll, "THE GLOBAL CLUB PATH", UDim2.fromOffset(0, 44), UDim2.new(1, 0, 0, 24), 10, Theme.Colors.Electric, Theme.Fonts.Strong)
		label(scroll, "Qualify through club football, compete on the continental stage, and earn a place in the Global Club Finals.", UDim2.fromOffset(0, 70), UDim2.new(1, 0, 0, 38), 11, Theme.Colors.Muted)
		if not state then
			local retry = Button.new({ Text = loading and "LOADING" or "RETRY", Variant = "Primary", OnActivated = refresh, Disabled = loading })
			retry.Position = UDim2.fromOffset(0, 128)
			retry.Parent = scroll
			return
		end
		for index, id in order do
			local item = state.Competitions[id]
			local definition = item.Definition
			local panel = Panel.new({ Name = id, Position = UDim2.fromOffset(0, 120 + (index - 1) * 218), Size = UDim2.new(1, 0, 0, 202), Hoverable = true, Accent = item.Available and Theme.Colors.Electric or Theme.Colors.Border })
			panel.Parent = scroll
			label(panel, definition.DisplayName, UDim2.fromOffset(20, 15), UDim2.new(1, -220, 0, 32), 20, Theme.Colors.White, Theme.Fonts.Display)
			local format = string.upper(tostring(definition.Format)) .. "  /  " .. tostring(definition.ParticipantCount) .. " TEAMS"
			label(panel, format, UDim2.fromOffset(20, 49), UDim2.new(1, -220, 0, 20), 9, Theme.Colors.Silver, Theme.Fonts.Strong)
			local active = item.Active
			label(panel, statusText(item), UDim2.fromOffset(20, 76), UDim2.new(1, -240, 0, 28), 11, item.Available and Theme.Colors.Electric or Theme.Colors.Muted, Theme.Fonts.Strong)
			local fixture = type(active) == "table" and active.Fixtures and active.Fixtures[active.CurrentFixtureIndex] or nil
			local nextText = fixture and "NEXT  " .. string.upper(tostring(fixture.OpponentTeamName or "OPPONENT")) .. "  /  OVR " .. tostring(fixture.OpponentOverall or "--") or "NEXT  --"
			label(panel, nextText, UDim2.fromOffset(20, 107), UDim2.new(1, -238, 0, 22), 9, Theme.Colors.White, Theme.Fonts.Strong)
			local wins, draws, losses = 0, 0, 0
			if type(active) == "table" and type(active.Record) == "table" then wins = tonumber(active.Record.Wins) or 0;draws = tonumber(active.Record.Draws) or 0;losses = tonumber(active.Record.Losses) or 0
			else for _, played in type(active) == "table" and active.Fixtures or {} do if played.Played then if played.Result == "Win" then wins += 1 elseif played.Result == "Draw" then draws += 1 else losses += 1 end end end end
			local matchReward = definition.RewardTable.Match or {}
			local championReward = definition.RewardTable.Champion or {}
			local detail = tostring(wins) .. "W " .. tostring(draws) .. "D " .. tostring(losses) .. "L  /  MATCH " .. tostring(matchReward.Coins or 0) .. " COINS  /  TITLE " .. tostring(championReward.Coins or 0) .. " COINS"
			label(panel, detail, UDim2.fromOffset(20, 136), UDim2.new(1, -238, 0, 22), 8, Theme.Colors.Silver, Theme.Fonts.Strong)
			if type(active) == "table" and active.Position then label(panel, "TABLE POSITION  " .. tostring(active.Position), UDim2.fromOffset(20, 163), UDim2.new(1, -238, 0, 18), 8, Theme.Colors.Electric, Theme.Fonts.Strong) end
			local actionText = id == "global_ranked" and "OPEN RANKED" or id == "global_nations_cup" and "VIEW EVENT" or type(active) == "table" and active.Status == "Active" and "PLAY NEXT" or "ENTER"
			local action = Button.new({ Text = actionText, Variant = "Primary", Size = UDim2.fromOffset(174, 42), Disabled = not item.Available and not (type(active) == "table" and active.Status == "Active"), OnActivated = function()
				if id == "global_ranked" or id == "global_nations_cup" then act(function() return ClubDynastyService:StartCompetition(id) end) return end
				if type(active) == "table" and active.Status == "Active" then act(function() return ClubDynastyService:StartFixture(id) end) else act(function() return ClubDynastyService:StartCompetition(id) end) end
			end })
			action.Position = UDim2.new(1, -194, 0, 38)
			action.Parent = panel
			if type(active) == "table" and active.Status == "Active" and definition.SimulationAllowedByStage[active.Stage] then
				local simulate = Button.new({ Text = "SIMULATE", Variant = "Secondary", Size = UDim2.fromOffset(174, 38), OnActivated = function() act(function() return ClubDynastyService:SimulateFixture(id) end) end })
				simulate.Position = UDim2.new(1, -194, 0, 96)
				simulate.Parent = panel
			end
		end
		local historyPanel = Panel.new({ Name = "CompetitionHistory", Position = UDim2.fromOffset(0, 1230), Size = UDim2.new(1, 0, 0, 112) })
		historyPanel.Parent = scroll
		label(historyPanel, "RECENT CLUB COMPETITION HISTORY", UDim2.fromOffset(18, 10), UDim2.new(1, -36, 0, 24), 14, Theme.Colors.White, Theme.Fonts.Display)
		if #state.History == 0 then label(historyPanel, "NO COMPLETED CLUB COMPETITION RUNS", UDim2.fromOffset(18, 45), UDim2.new(1, -36, 0, 34), 10, Theme.Colors.Muted, Theme.Fonts.Strong)
		else
			for index = 1, math.min(3, #state.History) do
				local entry = state.History[index]
				local definition = state.Competitions[entry.CompetitionId] and state.Competitions[entry.CompetitionId].Definition
				local value = string.upper(tostring(definition and definition.DisplayName or entry.CompetitionId or "COMPETITION")) .. "  /  " .. string.upper(tostring(entry.Status or "COMPLETE"))
				label(historyPanel, value, UDim2.new((index - 1) / 3, 18, 0, 45), UDim2.new(1 / 3, -24, 0, 42), 9, entry.Champion and Theme.Colors.Electric or Theme.Colors.Silver, Theme.Fonts.Strong)
			end
		end
	end

	task.defer(refresh)
	local refreshed = group:FindFirstChild("Refreshed")
	if refreshed and refreshed:IsA("BindableEvent") then refreshed.Event:Connect(refresh) end
	return group
end

return Page

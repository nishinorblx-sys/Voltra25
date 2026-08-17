--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Theme = require(ReplicatedStorage.VTR.Shared.Theme)
local Visual = require(script.Parent.ClubVisualComponents)
local Button = require(script.Parent.Button)
local View = {}

function View.new(parent: Instance, props: any): Frame
	local month = props.Month or {}
	local mobile = props.Mobile == true
	local columns = mobile and 4 or 7
	local cells = month.Cells or {}
	local startOffset = 0
	if not mobile and cells[1] then startOffset = ((cells[1].Weekday or 1) + 5) % 7 end
	local rowCount = math.max(1, math.ceil(((mobile and 0 or startOffset) + #cells) / columns))
	local gridTop = 112
	local rowStride = mobile and 76 or 82
	local cellHeight = mobile and 68 or 72
	local selectedGap = mobile and 14 or 18
	local selectedHeight = mobile and 126 or 112
	local selectedTop = gridTop + rowCount * rowStride + selectedGap
	local root = Instance.new("Frame") root.Name = "ClubCalendarView" root.BackgroundTransparency = 1 root.Size = UDim2.new(1, 0, 0, selectedTop + selectedHeight) root.Parent = parent
	local header = Visual.CutCornerSurface(root, UDim2.new(1, 0, 0, 76), Theme.Colors.Electric)
	Visual.Label(header, os.date("!%B", tonumber(month.CurrentTimestamp) or os.time()):upper() .. "  " .. tostring(month.Year or ""), UDim2.fromOffset(18, 12), UDim2.new(1, -210, 0, 28), 20, Theme.Colors.White, Theme.Fonts.Display)
	local canAdvance = month.CanAdvance ~= false
	local completedTasks = tonumber(month.CompletedTaskCount) or 0
	local requiredTasks = tonumber(month.RequiredTaskCount) or 0
	local window = month.TransferWindow or {}
	local windowOpen = window.Open
	if windowOpen == nil then windowOpen = month.TransferWindowOpen == true end
	local windowStatus = windowOpen and ("TRANSFER WINDOW OPEN  •  CLOSES " .. tostring(window.BoundaryDateLabel or "SOON")) or ("TRANSFER WINDOW CLOSED  •  OPENS " .. tostring(window.NextOpenDateLabel or "SOON"))
	local status = canAdvance and windowStatus or requiredTasks > 0 and ("TODAY'S CHECKLIST  •  " .. tostring(completedTasks) .. "/" .. tostring(requiredTasks) .. " COMPLETE  •  " .. windowStatus) or tostring(month.AdvanceBlockReason or "COMPLETE TODAY'S CLUB EVENT") .. "  •  " .. windowStatus
	Visual.Label(header, status, UDim2.fromOffset(18, 43), UDim2.new(1, -210, 0, 18), 8, canAdvance and Theme.Colors.Electric or Theme.Colors.Warning, Theme.Fonts.Strong)
	local advanceText = canAdvance and "ADVANCE DAY" or requiredTasks > 0 and ("TASKS " .. tostring(completedTasks) .. "/" .. tostring(requiredTasks)) or "DAY LOCKED"
	local advance = Button.new({ Text = advanceText, Variant = "Primary", Disabled = not canAdvance, Size = UDim2.fromOffset(160, 40), OnActivated = props.OnAdvance }) advance.Name = "AdvanceDayButton" advance.Position = UDim2.new(1, -178, 0, 18) advance.Parent = header
	local weekdays = { "MON", "TUE", "WED", "THU", "FRI", "SAT", "SUN" }
	if not mobile then for index, name in weekdays do local title = Visual.Label(root, name, UDim2.new((index - 1) / 7, 4, 0, 88), UDim2.new(1 / 7, -8, 0, 18), 7, Theme.Colors.Muted, Theme.Fonts.Strong) title.TextXAlignment = Enum.TextXAlignment.Center end end
	local cellGap = mobile and 8 or 12
	for index, cell in cells do
		local visualIndex = mobile and index - 1 or startOffset + index - 1
		local column = visualIndex % columns
		local row = math.floor(visualIndex / columns)
		Visual.CalendarCell(root, cell, UDim2.new(column / columns, cellGap / 2, 0, gridTop + row * rowStride), UDim2.new(1 / columns, -cellGap, 0, cellHeight), function() props.OnSelectDay(cell.Day) end)
	end
	local events = Visual.TicketSurface(root, UDim2.new(1, 0, 0, selectedHeight), Theme.Colors.Warning) events.Position = UDim2.fromOffset(0, selectedTop)
	local currentDay = tonumber(month.CurrentDay) or 1
	local selectedDay = tonumber(month.SelectedDay) or currentDay
	local selectedTimestamp = (tonumber(month.CurrentTimestamp) or os.time()) + (selectedDay - currentDay) * 86400
	Visual.Label(events, "SELECTED DATE  •  " .. os.date("!%A  %d  %B", selectedTimestamp):upper(), UDim2.fromOffset(18, 12), UDim2.new(1, -36, 0, 18), 8, Theme.Colors.Electric, Theme.Fonts.Strong)
	local strip = Instance.new("ScrollingFrame") strip.Name = "SelectedDateEvents" strip.BackgroundTransparency = 1 strip.BorderSizePixel = 0 strip.Position = UDim2.fromOffset(18, 43) strip.Size = UDim2.new(1, -36, 0, mobile and 64 or 50) strip.AutomaticCanvasSize = Enum.AutomaticSize.X strip.CanvasSize = UDim2.new() strip.ScrollBarThickness = 0 strip.ScrollingDirection = Enum.ScrollingDirection.X strip.Parent = events
	local list = Instance.new("UIListLayout") list.FillDirection = Enum.FillDirection.Horizontal list.Padding = UDim.new(0, 10) list.VerticalAlignment = Enum.VerticalAlignment.Top list.Parent = strip
	local selectedEvents = month.SelectedEvents or {}
	if #selectedEvents == 0 then
		local empty = Visual.Label(strip, "NO CLUB EVENTS SCHEDULED", UDim2.new(), UDim2.fromOffset(mobile and 190 or 230, 42), 8, Theme.Colors.Silver, Theme.Fonts.Strong) empty.BackgroundColor3 = Color3.fromRGB(29, 34, 31) empty.BackgroundTransparency = .08 empty.TextXAlignment = Enum.TextXAlignment.Center local rounded = Instance.new("UICorner") rounded.CornerRadius = UDim.new(0, 8) rounded.Parent = empty
	else
		for index, event in selectedEvents do if index <= 6 then
			local prefix = event.IsTask and (event.Completed and "✓  " or "○  ") or ""
			local progress = event.IsTask and event.TaskKind ~= "Acknowledge" and tonumber(event.ProgressRequired) and ("  " .. tostring(event.ProgressCurrent or 0) .. "/" .. tostring(event.ProgressRequired)) or ""
			local chip = Button.new({ Text = prefix .. tostring(event.Title) .. progress, Variant = event.Completed and "Primary" or "Secondary", Selected = event.IsTask == true, Size = UDim2.fromOffset(mobile and 170 or 225, 42), OnActivated = function() if props.OnEvent then props.OnEvent(event) end end })
			chip.Name = event.IsTask and "ClubCalendarTaskButton" or "ClubCalendarEventButton" chip.LayoutOrder = index chip:SetAttribute("VTRTaskId", event.TaskId) chip:SetAttribute("VTRTaskDay", event.Day) chip:SetAttribute("VTRTaskKind", event.TaskKind) chip:SetAttribute("VTRTaskCompleted", event.Completed == true) chip:SetAttribute("VTRProgressCurrent", event.ProgressCurrent) chip:SetAttribute("VTRProgressRequired", event.ProgressRequired) chip.Parent = strip
		end end
	end
	return root
end

return View

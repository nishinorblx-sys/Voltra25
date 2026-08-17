--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Theme = require(ReplicatedStorage.VTR.Shared.Theme)
local Visual = require(script.Parent.ClubVisualComponents)
local Button = require(script.Parent.Button)
local Workspace = {}

local ROLE_OPTIONS = { "Backup", "Prospect", "Role Player", "Important Player", "Key Player", "Club Star" }

local function candidateHeight(candidate: any, mobile: boolean): number
	if candidate.Status == "Negotiating" then return mobile and 260 or 176 end
	return mobile and 140 or 118
end

local function money(value: any): string
	local amount = math.max(0, math.floor(tonumber(value) or 0))
	local formatted = tostring(amount)
	repeat formatted, amount = string.gsub(formatted, "^(-?%d+)(%d%d%d)", "%1,%2") until amount == 0
	return formatted
end

local function cycleButton(parent: Instance, label: string, options: any, initial: number, position: UDim2, width: number): (TextButton, () -> any)
	local index = math.clamp(initial, 1, math.max(1, #options))
	Visual.Label(parent, label, position, UDim2.fromOffset(width, 15), 6, Theme.Colors.Muted, Theme.Fonts.Strong)
	local button = Button.new({ Text = tostring(options[index]), Variant = "Secondary", Size = UDim2.fromOffset(width, 36), OnActivated = function() end })
	button.Name = "Scouting" .. label:gsub("%W", "") .. "Selector"
	button.Position = position + UDim2.fromOffset(0, 19)
	button.Parent = parent
	button.Activated:Connect(function() index = index % #options + 1 button:SetAttribute("VTRIdleText", string.upper(tostring(options[index]))) end)
	return button, function() return options[index] end
end

local function candidateCard(parent: Instance, candidate: any, window: any, props: any, order: number, mobile: boolean)
	local card = Visual.DossierCard(parent, UDim2.new(1, 0, 0, candidateHeight(candidate, mobile)), candidate.Status == "Agreement" and Theme.Colors.Electric or Theme.Colors.Warning)
	card.Name = "ScoutedCandidateCard" card.LayoutOrder = order card:SetAttribute("VTRCandidateId", candidate.CandidateId)
	Visual.Label(card, tostring(candidate.Name), UDim2.fromOffset(14, 10), UDim2.new(1, -190, 0, 24), 13, Theme.Colors.White, Theme.Fonts.Display)
	local rating = candidate.Overall and tostring(candidate.Overall) or tostring(candidate.OverallRange and candidate.OverallRange.Minimum or "?") .. "–" .. tostring(candidate.OverallRange and candidate.OverallRange.Maximum or "?")
	Visual.Label(card, tostring(candidate.Position) .. "  •  AGE " .. tostring(candidate.Age) .. "  •  " .. rating .. " OVR  •  JOINING " .. tostring(candidate.JoiningLikelihood) .. "%", UDim2.fromOffset(14, 38), UDim2.new(1, -28, 0, 18), 7, Theme.Colors.Silver, Theme.Fonts.Strong)
	local negotiation = candidate.Negotiation
	if candidate.Status == "Scouted" or not negotiation then
		Visual.Label(card, "SCOUTED  •  MEET THE PLAYER BEFORE DISCUSSING A CONTRACT", UDim2.fromOffset(14, 69), UDim2.new(1, -180, 0, 18), 7, Theme.Colors.Warning, Theme.Fonts.Strong)
		local meet = Button.new({ Text = "MEET PLAYER", Variant = "Primary", Size = UDim2.fromOffset(148, 38), OnActivated = function() props.OnMeet(candidate.CandidateId) end }) meet.Name = "MeetScoutedCandidateButton" meet.Position = UDim2.new(1, -164, 0, 62) meet.Parent = card
	elseif candidate.Status == "Negotiating" then
		local source = negotiation.CounterOffer or negotiation.Desired or { WeeklyWage = 0, LengthMatches = 24, PromisedRole = "Role Player", SigningBonus = 0, TransferFee = 0, AgentFee = 0 }
		local offer = table.clone(source)
		local demand = Visual.Label(card, tostring(negotiation.AgentMessage or "DISCUSS CONTRACT TERMS"), UDim2.fromOffset(14, 66), UDim2.new(1, -28, 0, 18), 7, negotiation.AgentMessage == "Agent has revised the contract." and Theme.Colors.Warning or Theme.Colors.Electric, Theme.Fonts.Strong) demand.TextTruncate = Enum.TextTruncate.AtEnd
		local wageText = Visual.Label(card, "WAGE  " .. money(offer.WeeklyWage), UDim2.fromOffset(14, 96), UDim2.fromOffset(118, 24), 8, Theme.Colors.White, Theme.Fonts.Display)
		local minus = Button.new({ Text = "−", Variant = "Secondary", Size = UDim2.fromOffset(28, 28), OnActivated = function() offer.WeeklyWage = math.max(0, math.floor((tonumber(offer.WeeklyWage) or 0) * .9 / 10) * 10) wageText.Text = "WAGE  " .. money(offer.WeeklyWage) end }) minus.Name = "DecreaseScoutWage" minus.Position = UDim2.fromOffset(136, 92) minus.Parent = card
		local plus = Button.new({ Text = "+", Variant = "Secondary", Size = UDim2.fromOffset(28, 28), OnActivated = function() offer.WeeklyWage = math.floor((tonumber(offer.WeeklyWage) or 0) * 1.1 / 10 + .5) * 10 wageText.Text = "WAGE  " .. money(offer.WeeklyWage) end }) plus.Name = "IncreaseScoutWage" plus.Position = UDim2.fromOffset(168, 92) plus.Parent = card
		local length: TextButton
		length = Button.new({ Text = tostring(offer.LengthMatches) .. " MATCHES", Variant = "Secondary", Size = UDim2.fromOffset(mobile and 132 or 122, 32), OnActivated = function() offer.LengthMatches = (tonumber(offer.LengthMatches) or 24) + 6 if offer.LengthMatches > 48 then offer.LengthMatches = 18 end length:SetAttribute("VTRIdleText", tostring(offer.LengthMatches) .. " MATCHES") end }) length.Name = "ScoutContractLength" length.Position = mobile and UDim2.fromOffset(14, 128) or UDim2.fromOffset(206, 90) length.Parent = card
		local role: TextButton
		role = Button.new({ Text = string.upper(tostring(offer.PromisedRole)), Variant = "Secondary", Size = UDim2.fromOffset(154, 32), OnActivated = function() local index = table.find(ROLE_OPTIONS, offer.PromisedRole) or 1 offer.PromisedRole = ROLE_OPTIONS[index % #ROLE_OPTIONS + 1] role:SetAttribute("VTRIdleText", string.upper(offer.PromisedRole)) end }) role.Name = "ScoutContractRole" role.Position = mobile and UDim2.new(1, -168, 0, 128) or UDim2.fromOffset(336, 90) role.Parent = card
		Visual.Label(card, "SIGNING " .. money(offer.SigningBonus) .. "  •  TRANSFER " .. money(offer.TransferFee) .. "  •  AGENT " .. money(offer.AgentFee), UDim2.fromOffset(14, mobile and 174 or 136), UDim2.new(1, mobile and -28 or -190, 0, mobile and 30 or 20), 7, Theme.Colors.Silver, Theme.Fonts.Strong).TextWrapped = mobile
		local submit = Button.new({ Text = "SUBMIT CONTRACT", Variant = "Primary", Size = mobile and UDim2.new(1, -28, 0, 40) or UDim2.fromOffset(160, 40), OnActivated = function() props.OnOffer(candidate.CandidateId, table.clone(offer)) end }) submit.Name = "SubmitScoutedContractButton" submit.Position = mobile and UDim2.fromOffset(14, 210) or UDim2.new(1, -176, 0, 126) submit.Parent = card
	elseif candidate.Status == "Agreement" then
		local offer = negotiation.AgreedOffer or negotiation.CounterOffer or negotiation.Desired or { WeeklyWage = 0, LengthMatches = 24, PromisedRole = "Role Player", SigningBonus = 0, TransferFee = 0, AgentFee = 0 }
		Visual.Label(card, "AGREEMENT  •  " .. string.upper(tostring(offer.PromisedRole)) .. "  •  WAGE " .. money(offer.WeeklyWage) .. "  •  TOTAL COST " .. money(offer.TransferFee + offer.SigningBonus + offer.AgentFee), UDim2.fromOffset(14, 69), UDim2.new(1, -190, 0, 22), 7, window.Open and Theme.Colors.Electric or Theme.Colors.Warning, Theme.Fonts.Strong)
		local signText = window.Open and "SIGN PLAYER" or "WINDOW CLOSED"
		local sign = Button.new({ Text = signText, Variant = "Primary", Disabled = window.Open ~= true, Size = UDim2.fromOffset(160, 40), OnActivated = function() props.OnSign(candidate.CandidateId) end }) sign.Name = "SignScoutedCandidateButton" sign.Position = UDim2.new(1, -176, 0, 61) sign.Parent = card
		if not window.Open then Visual.Label(card, "CAN JOIN ON DAY " .. tostring(window.NextOpenDay or "–"), UDim2.new(1, -176, 0, 100), UDim2.fromOffset(160, 14), 6, Theme.Colors.Warning, Theme.Fonts.Strong).TextXAlignment = Enum.TextXAlignment.Center end
	else
		Visual.Label(card, "✓ SIGNED  •  JOINED THE CLUB ON DAY " .. tostring(candidate.SignedDay or "–"), UDim2.fromOffset(14, 72), UDim2.new(1, -28, 0, 20), 8, Theme.Colors.Electric, Theme.Fonts.Strong)
	end
end

function Workspace.new(parent: Instance, props: any): Frame
	local network = props.Network or {}
	local mobile = props.Mobile == true
	local window = network.TransferWindow or {}
	local reports = network.Reports or {}
	local active = {}
	for _, assignment in network.Assignments or {} do if assignment.Status == "Travelling" then table.insert(active, assignment) end end
	local activeScouts = {}
	for _, assignment in active do activeScouts[tostring(assignment.ScoutId)] = true end
	local reportHeight = 0
	for index = 1, #reports do
		local report = reports[index]
		local candidatesHeight = 0
		for _, candidate in report.Candidates or {} do candidatesHeight += candidateHeight(candidate, mobile) + 12 end
		reportHeight += 64 + candidatesHeight
	end
	local boardHeight = (mobile and 596 or 364) + #active * 60
	local root = Instance.new("Frame") root.Name = "ScoutingBoardWorkspace" root.BackgroundTransparency = 1 root.Size = UDim2.new(1, 0, 0, boardHeight + reportHeight + (#reports > 0 and 12 or 0)) root.Parent = parent
	local board = Visual.CutCornerSurface(root, UDim2.new(1, 0, 0, boardHeight), Color3.fromRGB(48, 164, 220)) board.Name = "ScoutingNetworkSection"
	Visual.Label(board, "SCOUTING ASSIGNMENT BOARD", UDim2.fromOffset(18, 14), UDim2.new(1, -36, 0, 30), 20, Theme.Colors.White, Theme.Fonts.Display)
	local windowText = window.Open and ("TRANSFER WINDOW OPEN  •  CLOSES DAY " .. tostring(window.CloseDay or "–")) or ("TRANSFER WINDOW CLOSED  •  NEXT OPENS DAY " .. tostring(window.NextOpenDay or "–"))
	Visual.Label(board, windowText .. "  •  MEETINGS MAY CONTINUE WHILE CLOSED; SIGNINGS MAY NOT", UDim2.fromOffset(18, 49), UDim2.new(1, -36, 0, 18), 8, window.Open and Theme.Colors.Electric or Theme.Colors.Warning, Theme.Fonts.Strong)
	local scouts = network.Scouts or {}
	local defaultScout: any = nil
	local defaultScoutIndex = 0
	for index, scout in scouts do if not activeScouts[tostring(scout.ScoutId)] then defaultScout = scout defaultScoutIndex = index break end end
	local selectedScout: string? = defaultScout and defaultScout.ScoutId or nil
	local selectedText = Visual.Label(board, defaultScout and ("1  /  SELECTED SCOUT  •  " .. tostring(defaultScout.Name)) or "1  /  ALL SCOUTS ARE ON ASSIGNMENT", UDim2.fromOffset(18, 76), UDim2.new(1, -36, 0, 18), 7, Theme.Colors.Electric, Theme.Fonts.Strong)
	local scoutButtons: {TextButton} = {}
	for index, scout in scouts do
		local occupied = activeScouts[tostring(scout.ScoutId)] == true
		local choose = Button.new({ Text = tostring(scout.Name) .. "\n" .. tostring(scout.Region) .. "  •  " .. (occupied and "ON ASSIGNMENT" or "QUALITY " .. tostring(scout.Quality)), Variant = "Secondary", Disabled = occupied, Selected = index == defaultScoutIndex, Size = mobile and UDim2.new(1, -36, 0, 58) or UDim2.new(1 / 3, -10, 0, 58), OnActivated = function() selectedScout = scout.ScoutId selectedText.Text = "1  /  SELECTED SCOUT  •  " .. tostring(scout.Name) for buttonIndex, button in scoutButtons do button:SetAttribute("VTRSelected", buttonIndex == index) end end })
		choose.Name = "ScoutOption" .. tostring(index) choose:SetAttribute("VTRScoutId", scout.ScoutId) choose.Position = mobile and UDim2.fromOffset(18, 98 + (index - 1) * 68) or UDim2.new((index - 1) / 3, 18 + (index - 1) * 2, 0, 98) choose.Parent = board
		table.insert(scoutButtons, choose)
	end
	Visual.Label(board, "2  /  BUILD THE ASSIGNMENT", UDim2.fromOffset(18, mobile and 306 or 167), UDim2.new(1, -36, 0, 18), 7, Theme.Colors.Electric, Theme.Fonts.Strong)
	local regions = network.Regions or { "Europe" }
	local durations = network.Durations or { 7 }
	local ageRanges = network.AgeRanges or { "18-21" }
	local positions = network.Positions or { "Any" }
	local _, getRegion = cycleButton(board, "REGION", regions, 1, UDim2.fromOffset(18, mobile and 329 or 190), mobile and 154 or 184)
	local _, getDuration = cycleButton(board, "DURATION", durations, math.min(2, #durations), UDim2.fromOffset(mobile and 182 or 212, mobile and 329 or 190), 154)
	local _, getAge = cycleButton(board, "AGE RANGE", ageRanges, math.min(2, #ageRanges), UDim2.fromOffset(mobile and 18 or 376, mobile and 394 or 190), mobile and 154 or 168)
	local _, getPosition = cycleButton(board, "POSITION (OPTIONAL)", positions, 1, UDim2.fromOffset(mobile and 182 or 554, mobile and 394 or 190), mobile and 154 or 194)
	local assignmentsFull = #active >= (tonumber(network.MaximumAssignments) or 3)
	local dispatch = Button.new({ Text = assignmentsFull and "ASSIGNMENTS FULL" or "DISPATCH SCOUT", Variant = "Primary", Disabled = assignmentsFull or selectedScout == nil, Size = UDim2.fromOffset(174, 42), OnActivated = function() if selectedScout then props.OnAssign({ ScoutId = selectedScout, Region = getRegion(), Duration = getDuration(), AgeRange = getAge(), Position = getPosition() }) end end }) dispatch.Name = "DispatchScoutButton" dispatch.Parent = board
	dispatch.Position = mobile and UDim2.new(1, -192, 0, 465) or UDim2.new(1, -192, 0, 278)
	Visual.Label(board, "3  /  ACTIVE ASSIGNMENTS  •  " .. tostring(#active) .. "/" .. tostring(network.MaximumAssignments or 3), UDim2.fromOffset(18, mobile and 522 or 286), UDim2.new(1, -220, 0, 18), 7, Theme.Colors.Electric, Theme.Fonts.Strong)
	local y = mobile and 550 or 318
	for _, assignment in active do
		local row = Visual.DossierCard(board, UDim2.new(1, -36, 0, 48), Color3.fromRGB(48, 164, 220)) row.Position = UDim2.fromOffset(18, y)
		Visual.Label(row, tostring(assignment.ScoutName) .. "  →  " .. string.upper(tostring(assignment.Region)), UDim2.fromOffset(12, 7), UDim2.new(.48, -12, 0, 18), 8, Theme.Colors.White, Theme.Fonts.Display)
		Visual.Label(row, tostring(assignment.AgeRange) .. "  •  " .. tostring(assignment.Position) .. "  •  RETURNS DAY " .. tostring(assignment.ReturnDay), UDim2.new(.48, 0, 0, 8), UDim2.new(.52, -12, 0, 18), 7, Theme.Colors.Warning, Theme.Fonts.Strong)
		y += 60
	end
	local reportY = boardHeight + 12
	for index = 1, #reports do
		local report = reports[index]
		local height = 52
		for _, candidate in report.Candidates or {} do height += candidateHeight(candidate, mobile) + 12 end
		local reportPanel = Visual.TicketSurface(root, UDim2.new(1, 0, 0, height), Theme.Colors.Warning) reportPanel.Name = "ReturnedScoutReport" reportPanel.Position = UDim2.fromOffset(0, reportY)
		Visual.Label(reportPanel, "RETURNED PLAYER LIST  •  " .. string.upper(tostring(report.Assignment.Region)) .. "  •  " .. tostring(report.Assignment.AgeRange) .. "  •  " .. tostring(report.Assignment.Position), UDim2.fromOffset(18, 12), UDim2.new(1, -36, 0, 24), 13, Theme.Colors.White, Theme.Fonts.Display)
		local list = Instance.new("Frame") list.BackgroundTransparency = 1 list.Position = UDim2.fromOffset(18, 45) list.Size = UDim2.new(1, -36, 1, -53) list.Parent = reportPanel
		local layout = Instance.new("UIListLayout") layout.Padding = UDim.new(0, 12) layout.Parent = list
		for candidateIndex, candidate in report.Candidates or {} do candidateCard(list, candidate, window, props, candidateIndex, mobile) end
		reportY += height + 12
	end
	return root
end

return Workspace

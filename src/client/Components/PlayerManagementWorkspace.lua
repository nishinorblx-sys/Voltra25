--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Theme = require(ReplicatedStorage.VTR.Shared.Theme)
local Visual = require(script.Parent.ClubVisualComponents)
local PlayerPortrait = require(script.Parent.PlayerPortrait)
local Button = require(script.Parent.Button)
local ResponsiveLayoutService = require(script.Parent.Parent.Services.ResponsiveLayoutService)
local Workspace = {}

local function action(parent: Instance, text: string, x: number, y: number, callback: () -> (), primary: boolean?): TextButton
	local item = Button.new({ Text = text, Variant = primary and "Primary" or "Secondary", Size = UDim2.fromOffset(142, 36), OnActivated = callback }) item.Position = UDim2.fromOffset(x, y) item.Parent = parent return item
end

local ROLE_OPTIONS = { "Backup", "Prospect", "Role Player", "Important Player", "Key Player", "Club Star" }
local TERM_LIMITS = {
	LengthMatches = { 6, 60 }, WeeklyWage = { 0, 10000000 }, SigningBonus = { 0, 100000000 },
	AppearanceBonus = { 0, 10000000 }, ReleaseClause = { 0, 1000000000 }, PerformanceBonus = { 0, 10000000 }, AgentFee = { 0, 100000000 },
}

local function money(value: any): string
	local amount = math.max(0, math.floor(tonumber(value) or 0))
	local formatted = tostring(amount)
	repeat formatted, amount = string.gsub(formatted, "^(-?%d+)(%d%d%d)", "%1,%2") until amount == 0
	return formatted
end

function Workspace.new(parent: Instance, props: any): ScrollingFrame
	local player = props.Player
	local profile = ResponsiveLayoutService.GetProfile(parent)
	local narrow = profile.IsNarrow or profile.UsableSize.X < 760
	local root = Instance.new("ScrollingFrame") root.Name = "PlayerManagementWorkspace" root.BackgroundTransparency = 1 root.BorderSizePixel = 0 root.Size = UDim2.new(1, 0, 0, narrow and 1980 or 1344) root.AutomaticCanvasSize = Enum.AutomaticSize.Y root.CanvasSize = UDim2.new() root.ScrollBarThickness = 3 root.Parent = parent
	local hero = Visual.CutCornerSurface(root, UDim2.new(1, -6, 0, 250), Theme.Colors.Electric)
	local portrait = PlayerPortrait.new({ Parent = hero, Player = { Name = player.Name, displayName = player.Name, appearance = player.Appearance, portraitSeed = player.PortraitSeed }, Size = UDim2.fromOffset(190, 210), Circular = false }) portrait.Position = UDim2.fromOffset(18, 20)
	Visual.Label(hero, string.upper(player.Name), UDim2.fromOffset(230, 24), UDim2.new(1, -250, 0, 38), 28, Theme.Colors.White, Theme.Fonts.Display)
	Visual.Label(hero, tostring(player.Overall) .. " OVR  •  " .. tostring(player.Position) .. "  •  " .. string.upper(tostring(player.Rarity)), UDim2.fromOffset(230, 66), UDim2.new(1, -250, 0, 20), 9, Theme.Colors.Electric, Theme.Fonts.Strong)
	Visual.MoodIndicator(hero, player.Relationship and player.Relationship.Mood, UDim2.fromOffset(230, 100), UDim2.fromOffset(190, 42))
	Visual.CircularStatusMeter(hero, player.Fitness or 0, "FITNESS", UDim2.fromOffset(440, 96), 92, Theme.Colors.Electric)
	Visual.CircularStatusMeter(hero, player.Sharpness or 0, "SHARP", UDim2.fromOffset(546, 96), 92, Theme.Colors.Warning)
	Visual.CircularStatusMeter(hero, player.ContractMatches or 0, "CONTRACT", UDim2.fromOffset(652, 96), 92, Theme.Colors.Silver)
	Visual.Label(hero, "FORM", UDim2.fromOffset(230, 163), UDim2.fromOffset(70, 16), 7, Theme.Colors.Muted, Theme.Fonts.Strong)
	for index = 1, 5 do local dot = Instance.new("Frame") dot.BackgroundColor3 = index <= 3 and Theme.Colors.Electric or Color3.fromRGB(57, 63, 59) dot.BorderSizePixel = 0 dot.Position = UDim2.fromOffset(230 + (index - 1) * 24, 188) dot.Size = UDim2.fromOffset(14, 14) dot.Parent = hero local corner = Instance.new("UICorner") corner.CornerRadius = UDim.new(1, 0) corner.Parent = dot end
	local captainAction = Button.new({ Text = player.IsCaptain and "TEAM CAPTAIN" or "MAKE CAPTAIN", Variant = player.IsCaptain and "Secondary" or "Primary", Disabled = player.IsCaptain == true, Size = UDim2.fromOffset(150, 28), OnActivated = props.OnCaptain })
	captainAction.Name = "SetCaptainButton"
	captainAction:SetAttribute("VTRCaptainSelected", player.IsCaptain == true)
	captainAction.Position = UDim2.fromOffset(230, 211)
	captainAction.Parent = hero
	local role = Visual.AgentCard(root, UDim2.new(.48, -6, 0, 166), Theme.Colors.Electric) role.Position = UDim2.fromOffset(0, 264)
	Visual.Label(role, "SQUAD ROLE & PROMISE", UDim2.fromOffset(18, 14), UDim2.new(1, -36, 0, 20), 11, Theme.Colors.White, Theme.Fonts.Display)
	local promise = player.RolePromise or {}
	Visual.Label(role, string.upper(tostring(promise.Role or "PROSPECT")), UDim2.fromOffset(18, 49), UDim2.new(1, -36, 0, 24), 14, Theme.Colors.Electric, Theme.Fonts.Display)
	Visual.Label(role, "EXPECTED  " .. string.upper(tostring(promise.ExpectedRole or promise.Role or "PROSPECT")) .. "  •  START RATE  " .. tostring(math.floor((promise.ExpectedStartRate or 0) * 100)) .. "%", UDim2.fromOffset(18, 82), UDim2.new(1, -36, 0, 18), 8, Theme.Colors.Silver, Theme.Fonts.Strong)
	Visual.Label(role, promise.Broken and "PROMISE BROKEN" or promise.Warning and "PROMISE AT RISK" or "PROMISE ON TRACK", UDim2.fromOffset(18, 111), UDim2.new(1, -36, 0, 20), 9, promise.Broken and Theme.Colors.Danger or promise.Warning and Theme.Colors.Warning or Theme.Colors.Electric, Theme.Fonts.Strong)
	local roleAction = action(role, "CHANGE ROLE", 18, 132, function() props.OnRole(promise.Role == "Role Player" and "Important Player" or "Role Player") end) roleAction.Size = UDim2.fromOffset(126, 28)
	local agentPanel = Visual.AgentCard(root, UDim2.new(.52, -6, 0, 166), Theme.Colors.Warning) agentPanel.Position = UDim2.new(.48, 6, 0, 264)
	local contractData = player.ContractNegotiation or {}
	local agentData = contractData.Agent or {}
	Visual.Label(agentPanel, "AGENT PROFILE", UDim2.fromOffset(18, 14), UDim2.new(1, -36, 0, 20), 11, Theme.Colors.White, Theme.Fonts.Display)
	Visual.Label(agentPanel, string.upper(tostring(agentData.Archetype or "COOPERATIVE PROFESSIONAL")), UDim2.fromOffset(18, 48), UDim2.new(1, -36, 0, 23), 13, Theme.Colors.Warning, Theme.Fonts.Display)
	Visual.Label(agentPanel, "DIFFICULTY  " .. tostring(agentData.Difficulty or 1) .. "/5", UDim2.fromOffset(18, 82), UDim2.new(1, -36, 0, 18), 8, Theme.Colors.Silver, Theme.Fonts.Strong)
	Visual.Label(agentPanel, "Predictable priorities shown during negotiation", UDim2.fromOffset(18, 111), UDim2.new(1, -36, 0, 30), 8, Theme.Colors.Muted, Theme.Fonts.Body).TextWrapped = true
	local messages = Visual.MessageThread(root, narrow and UDim2.new(1, -6, 0, 552) or UDim2.new(.56, -6, 0, 552), Color3.fromRGB(62, 178, 94)) messages.Name = "PlayerMessagesPanel" messages.Position = UDim2.fromOffset(0, 444)
	Visual.Label(messages, "PLAYER MESSAGES", UDim2.fromOffset(18, 10), UDim2.new(1, -36, 0, 18), 9, Theme.Colors.Electric, Theme.Fonts.Strong)
	local chatPortrait = PlayerPortrait.new({ Parent = messages, Player = { Name = player.Name, displayName = player.Name, appearance = player.Appearance, portraitSeed = player.PortraitSeed }, Size = UDim2.fromOffset(44, 44), Circular = true }) chatPortrait.Position = UDim2.fromOffset(18, 35)
	Visual.Label(messages, string.upper(tostring(player.Name)), UDim2.fromOffset(72, 34), UDim2.new(1, -230, 0, 24), 13, Theme.Colors.White, Theme.Fonts.Display).TextTruncate = Enum.TextTruncate.AtEnd
	local statusDot = Instance.new("Frame") statusDot.BackgroundColor3 = Theme.Colors.Electric statusDot.BorderSizePixel = 0 statusDot.Position = UDim2.fromOffset(73, 64) statusDot.Size = UDim2.fromOffset(7, 7) statusDot.Parent = messages local statusCorner = Instance.new("UICorner") statusCorner.CornerRadius = UDim.new(1, 0) statusCorner.Parent = statusDot
	Visual.Label(messages, "FIRST TEAM  •  AVAILABLE", UDim2.fromOffset(86, 58), UDim2.new(1, -244, 0, 18), 7, Theme.Colors.Muted, Theme.Fonts.Strong)
	local relationship = player.Relationship and player.Relationship.Relationship or {}
	local usedSessions = math.max(0, math.floor(tonumber(relationship.ManagerSessionsThisWeek) or 0))
	local remainingSessions = math.max(0, 2 - usedSessions)
	local allowance = Visual.Label(messages, tostring(remainingSessions) .. " REPLIES LEFT", UDim2.new(1, -148, 0, 43), UDim2.fromOffset(124, 28), 7, remainingSessions > 0 and Theme.Colors.Electric or Theme.Colors.Warning, Theme.Fonts.Strong) allowance.BackgroundColor3 = Color3.fromRGB(27, 34, 30) allowance.BackgroundTransparency = .05 allowance.TextXAlignment = Enum.TextXAlignment.Center local allowanceCorner = Instance.new("UICorner") allowanceCorner.CornerRadius = UDim.new(1, 0) allowanceCorner.Parent = allowance
	local thread = Instance.new("ScrollingFrame") thread.Name = "PlayerChatThread" thread.BackgroundColor3 = Color3.fromRGB(10, 14, 12) thread.BackgroundTransparency = .18 thread.BorderSizePixel = 0 thread.Position = UDim2.fromOffset(18, 92) thread.Size = UDim2.new(1, -36, 0, 250) thread.AutomaticCanvasSize = Enum.AutomaticSize.Y thread.CanvasSize = UDim2.new() thread.ScrollBarThickness = 2 thread.ScrollBarImageColor3 = Theme.Colors.Electric thread.Parent = messages local threadCorner = Instance.new("UICorner") threadCorner.CornerRadius = UDim.new(0, 10) threadCorner.Parent = thread
	local threadPadding = Instance.new("UIPadding") threadPadding.PaddingTop = UDim.new(0, 8) threadPadding.PaddingBottom = UDim.new(0, 8) threadPadding.PaddingLeft = UDim.new(0, 8) threadPadding.PaddingRight = UDim.new(0, 8) threadPadding.Parent = thread
	local threadLayout = Instance.new("UIListLayout") threadLayout.Padding = UDim.new(0, 4) threadLayout.Parent = thread
	local history = player.Relationship and player.Relationship.History or {}
	local start = math.max(1, #history - 2)
	if #history == 0 then
		Visual.ChatMessage(thread, {Text = "No conversation yet. Choose a quick reply below to start one.", FromPlayer = true, Player = player, Sender = player.Name, Meta = "AVAILABLE", Order = 1})
	else
		for index = start, #history do local entry = history[index] if entry then local day = "DAY " .. tostring(entry.Day or "–") Visual.ChatMessage(thread, {Text = entry.Manager, FromPlayer = false, Sender = "YOU • MANAGER", Meta = day .. "  •  DELIVERED", Order = index * 2}) Visual.ChatMessage(thread, {Text = entry.Player, FromPlayer = true, Player = player, Sender = player.Name, Meta = day .. "  •  READ", Order = index * 2 + 1}) end end
	end
	task.defer(function() if thread.Parent then thread.CanvasPosition = Vector2.new(0, math.max(0, thread.AbsoluteCanvasSize.Y - thread.AbsoluteSize.Y)) end end)
	local divider = Instance.new("Frame") divider.BackgroundColor3 = Color3.fromRGB(53, 63, 57) divider.BorderSizePixel = 0 divider.Position = UDim2.fromOffset(18, 354) divider.Size = UDim2.new(1, -36, 0, 1) divider.Parent = messages
	Visual.Label(messages, "QUICK REPLIES", UDim2.fromOffset(18, 366), UDim2.new(1, -36, 0, 18), 8, Theme.Colors.Silver, Theme.Fonts.Strong)
	local replyGrid = Instance.new("Frame") replyGrid.Name = "QuickReplyGrid" replyGrid.BackgroundTransparency = 1 replyGrid.Position = UDim2.fromOffset(18, 392) replyGrid.Size = UDim2.new(1, -36, 0, 148) replyGrid.Parent = messages
	local replyLayout = Instance.new("UIGridLayout") replyLayout.CellSize = UDim2.new(.5, -5, 0, 42) replyLayout.CellPadding = UDim2.fromOffset(10, 10) replyLayout.FillDirectionMaxCells = 2 replyLayout.Parent = replyGrid
	local topics = { { "PRAISE FORM", "praise_form" }, { "ENCOURAGE", "encourage" }, { "PROMISE MINUTES", "promise_minutes" }, { "DISCUSS ROLE", "discuss_role" }, { "DISCUSS CONTRACT", "discuss_contract" }, { "REASSURE", "reassure_injury" } }
	for index, topic in topics do local button = Button.new({Text = topic[1], Variant = index == 1 and "Primary" or "Secondary", Disabled = remainingSessions <= 0, Size = UDim2.new(1, 0, 1, 0), OnActivated = function() props.OnConversation(topic[2]) end}) button.Name = "QuickReply" .. topic[2]:gsub("%W", "") button.LayoutOrder = index button.Parent = replyGrid end
	local contract = Visual.ContractDocument(root, narrow and UDim2.new(1, -6, 0, 612) or UDim2.new(.44, -6, 0, 612), Color3.fromRGB(225, 229, 214)) contract.Name = "ContractNegotiationSection" contract.Position = narrow and UDim2.fromOffset(0, 1010) or UDim2.new(.56, 6, 0, 444)
	Visual.Label(contract, "CONTRACT NEGOTIATION", UDim2.fromOffset(18, 14), UDim2.new(1, -36, 0, 22), 12, Theme.Colors.White, Theme.Fonts.Display)
	local negotiation = contractData.Negotiation
	local stage = negotiation and negotiation.Status or "NotStarted"
	Visual.Label(contract, "STAGE  " .. string.upper(stage), UDim2.fromOffset(18, 45), UDim2.new(1, -36, 0, 18), 8, Theme.Colors.Electric, Theme.Fonts.Strong)
	local playerMeter = negotiation and negotiation.PlayerAcceptance or 0
	local agentMeter = negotiation and negotiation.AgentAcceptance or 0
	Visual.CircularStatusMeter(contract, playerMeter, "PLAYER", UDim2.fromOffset(18, 73), 80, Theme.Colors.Electric)
	Visual.CircularStatusMeter(contract, agentMeter, "AGENT", UDim2.fromOffset(110, 73), 80, Theme.Colors.Warning)
	local desired = negotiation and negotiation.Desired or contractData.Contract or {}
	local source = negotiation and (negotiation.CounterOffer or negotiation.Offer) or desired
	local offer = table.clone(source)
	offer.PromisedRole = tostring(offer.PromisedRole or promise.Role or "Prospect")
	offer.LengthMatches = tonumber(offer.LengthMatches or offer.MatchesRemaining) or 24
	for _, key in { "WeeklyWage", "SigningBonus", "AppearanceBonus", "ReleaseClause", "PerformanceBonus", "AgentFee", "QualificationBonus" } do offer[key] = tonumber(offer[key]) or 0 end
	Visual.Label(contract, "NEGOTIABLE TERMS\nROUND  " .. tostring(negotiation and negotiation.Round or 0) .. "/" .. tostring(contractData.MaximumRounds or 4) .. "\nADJUST THE OFFER BEFORE SUBMITTING", UDim2.fromOffset(207, 77), UDim2.new(1, -225, 0, 76), 7, Theme.Colors.Silver, Theme.Fonts.Strong).TextWrapped = true
	local editable = stage == "AgentNegotiation"
	local counterPanel = Instance.new("Frame") counterPanel.Name = "AgentCounterPanel" counterPanel.BackgroundColor3 = Color3.fromRGB(45, 39, 16) counterPanel.BorderSizePixel = 0 counterPanel.Position = UDim2.fromOffset(18, 160) counterPanel.Size = UDim2.new(1, -36, 0, 76) counterPanel.Visible = negotiation ~= nil and (stage == "PlayerConversation" or stage == "AgentNegotiation") counterPanel.Parent = contract
	local counterCorner = Instance.new("UICorner") counterCorner.CornerRadius = UDim.new(0, 8) counterCorner.Parent = counterPanel
	local counterStroke = Instance.new("UIStroke") counterStroke.Color = Theme.Colors.Warning counterStroke.Transparency = .25 counterStroke.Thickness = 1 counterStroke.Parent = counterPanel
	local revised = negotiation and negotiation.AgentMessage == "Agent has revised the contract."
	Visual.Label(counterPanel, revised and "Agent has revised the contract." or "Agent's opening terms", UDim2.fromOffset(10, 6), UDim2.new(1, -20, 0, 18), 8, Theme.Colors.Warning, Theme.Fonts.Display)
	local changeLines = {}
	for _, change in negotiation and negotiation.CounterChanges or {} do
		local sign = tostring(change.Direction or "+")
		if change.Kind == "Role" then table.insert(changeLines, sign .. " " .. tostring(change.Label) .. " → " .. string.upper(tostring(change.To)))
		elseif change.Kind == "Length" then table.insert(changeLines, sign .. " " .. tostring(math.floor(tonumber(change.Delta) or 0)) .. " MATCHES  " .. tostring(change.Label))
		else table.insert(changeLines, sign .. " " .. money(change.Delta) .. "  " .. tostring(change.Label)) end
	end
	local counterText = #changeLines > 0 and table.concat(changeLines, "   •   ") or "NO FURTHER CHANGES REQUESTED"
	local counterChanges = Visual.Label(counterPanel, counterText, UDim2.fromOffset(10, 27), UDim2.new(1, -20, 0, 41), 7, Theme.Colors.Warning, Theme.Fonts.Strong) counterChanges.Name = "AgentCounterChanges" counterChanges.TextWrapped = true
	local terms = {
		{ Key = "PromisedRole", Label = "ROLE PROMISE", Kind = "Role" }, { Key = "WeeklyWage", Label = "WAGE", Kind = "Money" },
		{ Key = "LengthMatches", Label = "CONTRACT LENGTH", Kind = "Length" }, { Key = "SigningBonus", Label = "SIGNING BONUS", Kind = "Money" },
		{ Key = "AppearanceBonus", Label = "APPEARANCE BONUS", Kind = "Money" }, { Key = "ReleaseClause", Label = "RELEASE CLAUSE", Kind = "Money" },
		{ Key = "PerformanceBonus", Label = "PERFORMANCE BONUS", Kind = "Money" }, { Key = "AgentFee", Label = "AGENT FEE", Kind = "Money" },
	}
	local termGrid = Instance.new("Frame") termGrid.Name = "ContractTermGrid" termGrid.BackgroundTransparency = 1 termGrid.Position = UDim2.fromOffset(18, 250) termGrid.Size = UDim2.new(1, -36, 0, 248) termGrid.Parent = contract
	local termLayout = Instance.new("UIGridLayout") termLayout.CellSize = UDim2.new(.5, -5, 0, 56) termLayout.CellPadding = UDim2.fromOffset(10, 8) termLayout.FillDirectionMaxCells = 2 termLayout.Parent = termGrid
	local function stepFor(key: string): number
		if key == "LengthMatches" then return 6 end
		local basis = math.max(tonumber(offer[key]) or 0, tonumber(desired[key]) or 0)
		if key == "ReleaseClause" then return math.max(1000, math.floor(basis * .1 / 100) * 100) end
		return math.max(10, math.floor(basis * .1 / 10) * 10)
	end
	for index, term in terms do
		local cell = Instance.new("Frame") cell.Name = "ContractTermCard" cell:SetAttribute("VTRContractTerm", term.Key) cell.LayoutOrder = index cell.BackgroundColor3 = Color3.fromRGB(20, 27, 23) cell.BorderSizePixel = 0 cell.Parent = termGrid
		local cellCorner = Instance.new("UICorner") cellCorner.CornerRadius = UDim.new(0, 8) cellCorner.Parent = cell
		Visual.Label(cell, term.Label, UDim2.fromOffset(9, 5), UDim2.new(1, -70, 0, 16), 6, Theme.Colors.Muted, Theme.Fonts.Strong)
		local value = Visual.Label(cell, "", UDim2.fromOffset(9, 24), UDim2.new(1, -70, 0, 23), 8, Theme.Colors.White, Theme.Fonts.Display) value.TextTruncate = Enum.TextTruncate.AtEnd
		local function updateValue() cell:SetAttribute("VTRContractValue", offer[term.Key]) value.Text = term.Kind == "Role" and string.upper(tostring(offer[term.Key])) or term.Kind == "Length" and (tostring(math.floor(offer[term.Key])) .. " MATCHES") or money(offer[term.Key]) end
		local function adjust(direction: number)
			if not editable then return end
			if term.Kind == "Role" then
				local roleIndex = table.find(ROLE_OPTIONS, offer.PromisedRole) or 1
				offer.PromisedRole = ROLE_OPTIONS[(roleIndex - 1 + direction) % #ROLE_OPTIONS + 1]
			else
				local limits = TERM_LIMITS[term.Key]
				offer[term.Key] = math.clamp(math.floor((tonumber(offer[term.Key]) or 0) + stepFor(term.Key) * direction), limits[1], limits[2])
			end
			updateValue()
		end
		local minus = Button.new({ Text = "−", Variant = "Secondary", Disabled = not editable, Size = UDim2.fromOffset(24, 24), OnActivated = function() adjust(-1) end }) minus.Name = "Decrease" .. term.Key minus.Position = UDim2.new(1, -56, 0, 16) minus.Parent = cell
		local plus = Button.new({ Text = "+", Variant = "Secondary", Disabled = not editable, Size = UDim2.fromOffset(24, 24), OnActivated = function() adjust(1) end }) plus.Name = "Increase" .. term.Key plus.Position = UDim2.new(1, -28, 0, 16) plus.Parent = cell
		updateValue()
	end
	if stage == "NotStarted" or stage == "Signed" or stage == "CoolingOff" or stage == "Cancelled" then action(contract, "MEET PLAYER", 18, 518, props.OnStartNegotiation, true)
	elseif stage == "PlayerConversation" then action(contract, "COMMIT ROLE", 18, 518, function() props.OnContractConversation("CommitRole") end, true) action(contract, "EXPLAIN AMBITION", 170, 518, function() props.OnContractConversation("ExplainAmbition") end)
	elseif stage == "AgentNegotiation" then action(contract, "SUBMIT OFFER", 18, 518, function() props.OnContractOffer(table.clone(offer)) end, true) local cancel = action(contract, "CANCEL", 170, 518, props.OnCancelNegotiation or function() end) cancel.Name = "CancelContractNegotiationButton"
	elseif stage == "FinalApproval" then action(contract, "SIGN CONTRACT", 18, 518, props.OnSignContract, true) local cancel = action(contract, "CANCEL", 170, 518, props.OnCancelNegotiation or function() end) cancel.Name = "CancelContractNegotiationButton" end
	Visual.Label(contract, editable and "EDIT THE AGENT'S REVISION OR CANCEL TALKS" or "TERMS UNLOCK DURING THE AGENT NEGOTIATION STAGE", UDim2.fromOffset(18, 566), UDim2.new(1, -36, 0, 18), 6, editable and Theme.Colors.Electric or Theme.Colors.Muted, Theme.Fonts.Strong)
	local boosters = player.Boosters or {}
	local developmentHeight = narrow and 330 or 260
	local development = Visual.CutCornerSurface(root, UDim2.new(1, -6, 0, developmentHeight), Theme.Colors.Electric) development.Name = "PlayerDevelopmentSection" development.Position = narrow and UDim2.fromOffset(0, 1636) or UDim2.fromOffset(0, 1070)
	Visual.Label(development, "PLAYER DEVELOPMENT & TRAINING", UDim2.fromOffset(18, 13), UDim2.new(1, -36, 0, 24), 14, Theme.Colors.White, Theme.Fonts.Display)
	local activeBoosters = boosters.PlayerState and boosters.PlayerState.Active or {}
	Visual.Label(development, "TEMPORARY INDIVIDUAL PROGRAMMES  •  " .. tostring(#activeBoosters) .. "/2 ACTIVE", UDim2.fromOffset(18, 40), UDim2.new(1, -36, 0, 18), 7, Theme.Colors.Electric, Theme.Fonts.Strong)
	local boosterGrid = Instance.new("Frame") boosterGrid.Name = "DevelopmentBoosterGrid" boosterGrid.BackgroundTransparency = 1 boosterGrid.Position = UDim2.fromOffset(18, 70) boosterGrid.Size = UDim2.new(1, -36, 1, -86) boosterGrid.Parent = development
	local boosterLayout = Instance.new("UIGridLayout") boosterLayout.CellSize = UDim2.new(narrow and .5 or .25, narrow and -5 or -8, 0, 48) boosterLayout.CellPadding = UDim2.fromOffset(10, 10) boosterLayout.FillDirectionMaxCells = narrow and 2 or 4 boosterLayout.Parent = boosterGrid
	local boosterOrder = { "pace", "shooting", "passing", "dribbling", "defending", "physical", "confidence", "fitness_protection" }
	for index, id in boosterOrder do
		local definition = boosters.Definitions and boosters.Definitions[id]
		if definition then
			local quantity = tonumber(boosters.Inventory and boosters.Inventory[id]) or 0
			local button = Button.new({ Text = tostring(definition.Name) .. "  ×" .. tostring(quantity), Variant = "Secondary", Disabled = quantity <= 0 or #activeBoosters >= 2, Size = UDim2.new(1, 0, 1, 0), OnActivated = function() props.OnBooster(id) end })
			button.Name = "DevelopmentBoosterButton" button:SetAttribute("VTRBoosterId", id) button.LayoutOrder = index button.Parent = boosterGrid
		end
	end
	return root
end

return Workspace

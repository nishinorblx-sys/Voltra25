--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Theme = require(ReplicatedStorage.VTR.Shared.Theme)
local Visual = require(script.Parent.ClubVisualComponents)
local PlayerPortrait = require(script.Parent.PlayerPortrait)
local Button = require(script.Parent.Button)
local Workspace = {}

local function action(parent: Instance, text: string, x: number, y: number, callback: () -> (), primary: boolean?): TextButton
	local item = Button.new({ Text = text, Variant = primary and "Primary" or "Secondary", Size = UDim2.fromOffset(142, 36), OnActivated = callback }) item.Position = UDim2.fromOffset(x, y) item.Parent = parent return item
end

function Workspace.new(parent: Instance, props: any): ScrollingFrame
	local player = props.Player
	local root = Instance.new("ScrollingFrame") root.Name = "PlayerManagementWorkspace" root.BackgroundTransparency = 1 root.BorderSizePixel = 0 root.Size = UDim2.new(1, 0, 0, 760) root.AutomaticCanvasSize = Enum.AutomaticSize.Y root.CanvasSize = UDim2.new() root.ScrollBarThickness = 3 root.Parent = parent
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
	local role = Visual.AgentCard(root, UDim2.new(.48, -6, 0, 166), Theme.Colors.Electric) role.Position = UDim2.fromOffset(0, 264)
	Visual.Label(role, "SQUAD ROLE & PROMISE", UDim2.fromOffset(18, 14), UDim2.new(1, -36, 0, 20), 11, Theme.Colors.White, Theme.Fonts.Display)
	local promise = player.RolePromise or {}
	Visual.Label(role, string.upper(tostring(promise.Role or "PROSPECT")), UDim2.fromOffset(18, 49), UDim2.new(1, -36, 0, 24), 14, Theme.Colors.Electric, Theme.Fonts.Display)
	Visual.Label(role, "EXPECTED START RATE  " .. tostring(math.floor((promise.ExpectedStartRate or 0) * 100)) .. "%", UDim2.fromOffset(18, 82), UDim2.new(1, -36, 0, 18), 8, Theme.Colors.Silver, Theme.Fonts.Strong)
	Visual.Label(role, promise.Broken and "PROMISE BROKEN" or promise.Warning and "PROMISE AT RISK" or "PROMISE ON TRACK", UDim2.fromOffset(18, 111), UDim2.new(1, -36, 0, 20), 9, promise.Broken and Theme.Colors.Danger or promise.Warning and Theme.Colors.Warning or Theme.Colors.Electric, Theme.Fonts.Strong)
	local roleAction = action(role, "CHANGE ROLE", 18, 132, function() props.OnRole(promise.Role == "Role Player" and "Important Player" or "Role Player") end) roleAction.Size = UDim2.fromOffset(126, 28)
	local agentPanel = Visual.AgentCard(root, UDim2.new(.52, -6, 0, 166), Theme.Colors.Warning) agentPanel.Position = UDim2.new(.48, 6, 0, 264)
	local contractData = player.ContractNegotiation or {}
	local agentData = contractData.Agent or {}
	Visual.Label(agentPanel, "AGENT PROFILE", UDim2.fromOffset(18, 14), UDim2.new(1, -36, 0, 20), 11, Theme.Colors.White, Theme.Fonts.Display)
	Visual.Label(agentPanel, string.upper(tostring(agentData.Archetype or "COOPERATIVE PROFESSIONAL")), UDim2.fromOffset(18, 48), UDim2.new(1, -36, 0, 23), 13, Theme.Colors.Warning, Theme.Fonts.Display)
	Visual.Label(agentPanel, "DIFFICULTY  " .. tostring(agentData.Difficulty or 1) .. "/5", UDim2.fromOffset(18, 82), UDim2.new(1, -36, 0, 18), 8, Theme.Colors.Silver, Theme.Fonts.Strong)
	Visual.Label(agentPanel, "Predictable priorities shown during negotiation", UDim2.fromOffset(18, 111), UDim2.new(1, -36, 0, 30), 8, Theme.Colors.Muted, Theme.Fonts.Body).TextWrapped = true
	local messages = Visual.MessageThread(root, UDim2.new(.48, -6, 0, 310), Color3.fromRGB(62, 178, 94)) messages.Position = UDim2.fromOffset(0, 444)
	Visual.Label(messages, "PLAYER MESSAGES", UDim2.fromOffset(18, 14), UDim2.new(1, -36, 0, 22), 12, Theme.Colors.White, Theme.Fonts.Display)
	local thread = Instance.new("Frame") thread.BackgroundTransparency = 1 thread.Position = UDim2.fromOffset(18, 45) thread.Size = UDim2.new(1, -36, 0, 150) thread.Parent = messages
	local threadLayout = Instance.new("UIListLayout") threadLayout.Padding = UDim.new(0, 5) threadLayout.Parent = thread
	local history = player.Relationship and player.Relationship.History or {}
	local start = math.max(1, #history - 1)
	for index = start, #history do local entry = history[index] if entry then Visual.SpeechBubble(thread, entry.Manager, false, index * 2) Visual.SpeechBubble(thread, entry.Player, true, index * 2 + 1) end end
	local topics = { { "PRAISE FORM", "praise_form" }, { "ENCOURAGE", "encourage" }, { "PROMISE MINUTES", "promise_minutes" }, { "DISCUSS ROLE", "discuss_role" }, { "DISCUSS CONTRACT", "discuss_contract" }, { "REASSURE", "reassure_injury" } }
	for index, topic in topics do local button = action(messages, topic[1], 18 + ((index - 1) % 2) * 152, 208 + math.floor((index - 1) / 2) * 42, function() props.OnConversation(topic[2]) end, index == 1) button.Size = UDim2.fromOffset(142, 34) end
	local contract = Visual.ContractDocument(root, UDim2.new(.52, -6, 0, 310), Color3.fromRGB(225, 229, 214)) contract.Position = UDim2.new(.48, 6, 0, 444)
	Visual.Label(contract, "CONTRACT NEGOTIATION", UDim2.fromOffset(18, 14), UDim2.new(1, -36, 0, 22), 12, Theme.Colors.White, Theme.Fonts.Display)
	local negotiation = contractData.Negotiation
	local stage = negotiation and negotiation.Status or "NotStarted"
	Visual.Label(contract, "STAGE  " .. string.upper(stage), UDim2.fromOffset(18, 45), UDim2.new(1, -36, 0, 18), 8, Theme.Colors.Electric, Theme.Fonts.Strong)
	local playerMeter = negotiation and negotiation.PlayerAcceptance or 0
	local agentMeter = negotiation and negotiation.AgentAcceptance or 0
	Visual.CircularStatusMeter(contract, playerMeter, "PLAYER", UDim2.fromOffset(18, 73), 80, Theme.Colors.Electric)
	Visual.CircularStatusMeter(contract, agentMeter, "AGENT", UDim2.fromOffset(110, 73), 80, Theme.Colors.Warning)
	local desired = negotiation and negotiation.Desired or contractData.Contract or {}
	Visual.Label(contract, "LENGTH  " .. tostring(desired.LengthMatches or desired.MatchesRemaining or "--") .. "  •  WAGE  " .. tostring(desired.WeeklyWage or "--") .. "\nSIGNING  " .. tostring(desired.SigningBonus or "--") .. "  •  AGENT FEE  " .. tostring(desired.AgentFee or "--") .. "\nROLE  " .. string.upper(tostring(desired.PromisedRole or promise.Role or "--")), UDim2.fromOffset(207, 73), UDim2.new(1, -225, 0, 88), 8, Theme.Colors.Silver, Theme.Fonts.Strong).TextWrapped = true
	if stage == "NotStarted" or stage == "Signed" or stage == "CoolingOff" then action(contract, "MEET PLAYER", 18, 174, props.OnStartNegotiation, true)
	elseif stage == "PlayerConversation" then action(contract, "COMMIT ROLE", 18, 174, function() props.OnContractConversation("CommitRole") end, true) action(contract, "EXPLAIN AMBITION", 170, 174, function() props.OnContractConversation("ExplainAmbition") end)
	elseif stage == "AgentNegotiation" then action(contract, "SUBMIT TERMS", 18, 174, function() props.OnContractOffer(desired) end, true)
	elseif stage == "FinalApproval" then action(contract, "SIGN CONTRACT", 18, 174, props.OnSignContract, true) end
	local boosters = player.Boosters or {}
	local bx = 18
	for id, definition in boosters.Definitions or {} do if (boosters.Inventory and boosters.Inventory[id] or 0) > 0 then local button = action(contract, definition.Name, bx, 224, function() props.OnBooster(id) end) button.Size = UDim2.fromOffset(118, 34) bx += 126 if bx > 280 then break end end end
	return root
end

return Workspace

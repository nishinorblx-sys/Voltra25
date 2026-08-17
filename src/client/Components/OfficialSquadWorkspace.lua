--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Theme = require(ReplicatedStorage.VTR.Shared.Theme)
local Visual = require(script.Parent.ClubVisualComponents)
local Button = require(script.Parent.Button)
local Workspace = {}

local function initials(name: string): string
	local result = ""
	for word in string.gmatch(name, "%S+") do result ..= string.sub(word, 1, 1) if #result >= 2 then break end end
	return result ~= "" and result or "PL"
end

local function portraitChip(parent: Instance, player: any)
	local ok = pcall(function() Visual.PortraitChip(parent, player, UDim2.fromOffset(10, 10), UDim2.new(.34, 0, 0, 72)) end)
	if ok then return end
	local partial = parent:FindFirstChild("PortraitChip")
	if partial then partial:Destroy() end
	local chip = Instance.new("Frame") chip.Name = "OfficialSquadPortraitFallback" chip.BackgroundTransparency = 1 chip.Position = UDim2.fromOffset(10, 10) chip.Size = UDim2.new(.34, 0, 0, 72) chip.Parent = parent
	local avatar = Instance.new("Frame") avatar.BackgroundColor3 = Color3.fromRGB(31, 38, 35) avatar.BorderSizePixel = 0 avatar.Size = UDim2.fromOffset(72, 72) avatar.Parent = chip
	local corner = Instance.new("UICorner") corner.CornerRadius = UDim.new(1, 0) corner.Parent = avatar
	local monogram = Visual.Label(avatar, initials(tostring(player.Name or "PLAYER")), UDim2.new(), UDim2.fromScale(1, 1), 18, Theme.Colors.Electric, Theme.Fonts.Display) monogram.TextXAlignment = Enum.TextXAlignment.Center monogram.TextYAlignment = Enum.TextYAlignment.Center
	Visual.Label(chip, string.upper(tostring(player.Name or "PLAYER")), UDim2.fromOffset(80, 5), UDim2.new(1, -82, 0, 18), 9, Theme.Colors.White, Theme.Fonts.Strong).TextTruncate = Enum.TextTruncate.AtEnd
	Visual.Label(chip, tostring(player.Position or "--") .. "  •  " .. tostring(player.Overall or "--") .. " OVR", UDim2.fromOffset(80, 26), UDim2.new(1, -82, 0, 16), 7, Theme.Colors.Electric, Theme.Fonts.Strong)
end

local function group(position: string): string
	position = string.upper(position)
	if position == "GK" then return "GOALKEEPERS" end
	if table.find({ "LB", "LWB", "CB", "RB", "RWB" }, position) then return "DEFENDERS" end
	if table.find({ "CDM", "CM", "CAM", "LM", "RM" }, position) then return "MIDFIELDERS" end
	return "ATTACKERS"
end

local function playerRow(parent: Instance, player: any, callback: () -> ()): TextButton
	local row = Instance.new("TextButton") row.Name = "OfficialSquadPlayerCard" row.AutoButtonColor = false row.Text = "" row.BackgroundColor3 = Color3.fromRGB(18, 22, 20) row.BorderSizePixel = 0 row.Size = UDim2.new(1, -6, 0, 92) row.Parent = parent
	row:SetAttribute("VTRCardInstanceId", tostring(player.CardInstanceId or ""))
	row:SetAttribute("VTRPlayerAction", "OpenDossier")
	local corner = Instance.new("UICorner") corner.CornerRadius = UDim.new(0, 11) corner.Parent = row
	portraitChip(row, player)
	local mood = player.Mood or {}
	local moodData = mood.Score and (mood.Score >= 60 and { Emoji = "🤩", State = "Inspired", Modifier = 2 } or mood.Score >= 20 and { Emoji = "🙂", State = "Happy", Modifier = 1 } or mood.Score > -20 and { Emoji = "😐", State = "Stable", Modifier = 0 } or mood.Score > -60 and { Emoji = "😟", State = "Unhappy", Modifier = -1 } or { Emoji = "😡", State = "Furious", Modifier = -2 }) or { Emoji = "😐", State = "Stable", Modifier = 0 }
	Visual.MoodIndicator(row, moodData, UDim2.new(.35, 0, 0, 12), UDim2.fromOffset(154, 34))
	Visual.Label(row, string.upper(tostring(player.Promise and player.Promise.Role or "PROSPECT")), UDim2.new(.35, 0, 0, 53), UDim2.fromOffset(160, 18), 7, Theme.Colors.Electric, Theme.Fonts.Strong)
	if player.IsCaptain then Visual.Label(row, "★ CAPTAIN", UDim2.new(.35, 0, 0, 72), UDim2.fromOffset(100, 16), 7, Theme.Colors.Warning, Theme.Fonts.Strong) end
	local contract = player.Contract or {}
	Visual.Label(row, tostring(contract.MatchesRemaining or 0) .. " MATCH CONTRACT", UDim2.new(.53, 0, 0, 15), UDim2.fromOffset(130, 18), 7, (contract.MatchesRemaining or 0) <= 3 and Theme.Colors.Danger or Theme.Colors.Silver, Theme.Fonts.Strong)
	Visual.Label(row, "SHARP " .. tostring(player.Sharpness or 0) .. "  •  " .. string.upper(tostring(player.Form or "AVERAGE")), UDim2.new(.53, 0, 0, 43), UDim2.fromOffset(150, 18), 7, Theme.Colors.White, Theme.Fonts.Strong)
	Visual.CircularStatusMeter(row, tonumber(player.Fitness) or 0, "FIT", UDim2.new(1, -76, 0, 11), 66, (player.Fitness or 0) < 70 and Theme.Colors.Warning or Theme.Colors.Electric)
	if player.UnreadMessage then Visual.Label(row, "● MESSAGE", UDim2.new(1, -170, 0, 67), UDim2.fromOffset(84, 16), 7, Theme.Colors.Warning, Theme.Fonts.Strong) end
	local open = Instance.new("BindableEvent") open.Name = "OpenPlayerDossier" open.Parent = row
	open.Event:Connect(callback)
	row.Activated:Connect(function() open:Fire() end)
	return row
end

function Workspace.new(parent: Instance, props: any): Frame
	local squad = props.Squad or {}
	local owned = math.max(0, math.floor(tonumber(squad.OwnedPlayerCount) or tonumber(squad.Count) or 0))
	local needed = math.max(0, math.floor(tonumber(squad.NeededFor22) or (22 - owned)))
	local canUseAcademy = squad.CanCompleteWithAcademy == true and needed > 0
	local requiresPack = squad.RequiresPack == true
	local assignedRoles = math.max(0, math.floor(tonumber(squad.RoleAssignmentCount) or 0))
	local requiredRoles = math.max(1, math.floor(tonumber(squad.RoleAssignmentRequired) or 3))
	local root = Instance.new("Frame") root.Name = "OfficialSquadWorkspace" root.BackgroundTransparency = 1 root.Size = UDim2.new(1, 0, 0, 680) root.Parent = parent
	root:SetAttribute("VTRRosterRevision", tonumber(squad.RosterRevision) or 0)
	root:SetAttribute("VTRPlayerCount", #(squad.Players or {}))
	local ribbon = Visual.CutCornerSurface(root, UDim2.new(1, 0, 0, 84), Theme.Colors.Electric)
	Visual.Label(ribbon, "OFFICIAL FIRST TEAM", UDim2.fromOffset(18, 12), UDim2.new(1, -210, 0, 30), 22, Theme.Colors.White, Theme.Fonts.Display)
	local summary = if squad.RegistrationComplete then tostring(squad.Count or 0) .. "/22 REGISTERED  •  ROLES " .. tostring(assignedRoles) .. "/" .. tostring(requiredRoles) .. "  •  " .. (tostring(squad.CaptainId or "") ~= "" and "CAPTAIN SET" or "CAPTAIN REQUIRED")
		elseif canUseAcademy then tostring(owned) .. " OWNED  •  " .. tostring(needed) .. " ACADEMY SIGNINGS READY"
		elseif requiresPack then tostring(owned) .. " OWNED  •  " .. tostring(needed) .. " MORE PLAYERS REQUIRED"
		else tostring(squad.Count or 0) .. "/22 REGISTERED"
	Visual.Label(ribbon, summary, UDim2.fromOffset(18, 48), UDim2.new(1, -286, 0, 18), 8, squad.RegistrationComplete and Theme.Colors.Electric or Theme.Colors.Warning, Theme.Fonts.Strong)
	if not squad.RegistrationComplete then
		local actionText = requiresPack and "OPEN PLAYER PACKS" or canUseAcademy and ("SIGN " .. tostring(needed) .. " ACADEMY & REGISTER") or "AUTO REGISTER 22"
		local action = Button.new({ Text = actionText, Variant = "Primary", Size = UDim2.fromOffset(250, 40), OnActivated = requiresPack and props.OnGetPacks or props.OnAutoRegister })
		action.Name = "OfficialSquadRegistrationAction"
		action:SetAttribute("VTRRegistrationAction", requiresPack and "Packs" or canUseAcademy and "Academy" or "Register")
		action.Position = UDim2.new(1, -268, 0, 22)
		action.Parent = ribbon
	end
	local list = Instance.new("ScrollingFrame") list.BackgroundTransparency = 1 list.BorderSizePixel = 0 list.Position = UDim2.fromOffset(0, 98) list.Size = UDim2.new(1, 0, 1, -98) list.AutomaticCanvasSize = Enum.AutomaticSize.Y list.CanvasSize = UDim2.new() list.ScrollBarThickness = 3 list.Parent = root
	local layout = Instance.new("UIListLayout") layout.Padding = UDim.new(0, 8) layout.Parent = list
	local grouped = { GOALKEEPERS = {}, DEFENDERS = {}, MIDFIELDERS = {}, ATTACKERS = {} }
	for _, player in squad.Players or {} do table.insert(grouped[group(player.Position)], player) end
	local order = 0
	for _, groupName in { "GOALKEEPERS", "DEFENDERS", "MIDFIELDERS", "ATTACKERS" } do
		order += 1
		local heading = Visual.Label(list, groupName .. "  " .. tostring(#grouped[groupName]), UDim2.new(), UDim2.new(1, -6, 0, 28), 10, Theme.Colors.Electric, Theme.Fonts.Display) heading.LayoutOrder = order
		for _, player in grouped[groupName] do order += 1 local row = playerRow(list, player, function() props.OnPlayer(player.CardInstanceId) end) row.LayoutOrder = order end
	end
	return root
end

return Workspace

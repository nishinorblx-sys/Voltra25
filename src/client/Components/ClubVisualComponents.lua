--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Theme = require(ReplicatedStorage.VTR.Shared.Theme)
local PlayerPortrait = require(script.Parent.PlayerPortrait)
local BadgePreview = require(script.Parent.BadgePreview)
local Components = {}

local function corner(parent: Instance, radius: number)
	local value = Instance.new("UICorner") value.CornerRadius = UDim.new(0, radius) value.Parent = parent
end

function Components.Label(parent: Instance, text: string, position: UDim2, size: UDim2, textSize: number, color: Color3?, font: Enum.Font?): TextLabel
	local item = Instance.new("TextLabel") item.BackgroundTransparency = 1 item.Position = position item.Size = size item.Text = text item.TextColor3 = color or Theme.Colors.White item.TextSize = textSize item.Font = font or Theme.Fonts.Body item.TextXAlignment = Enum.TextXAlignment.Left item.Parent = parent return item
end

function Components.CutCornerSurface(parent: Instance, size: UDim2, accent: Color3?, showAccentSlash: boolean?): Frame
	local root = Instance.new("Frame") root.Name = "CutCornerSurface" root.BackgroundColor3 = Color3.fromRGB(14, 17, 16) root.BorderSizePixel = 0 root.Size = size root.ClipsDescendants = true root.Parent = parent corner(root, 10)
	if showAccentSlash ~= false then
		local slash = Instance.new("Frame") slash.Name = "CutCornerAccent" slash.BackgroundColor3 = accent or Theme.Colors.Electric slash.BorderSizePixel = 0 slash.Position = UDim2.new(1, -54, 0, -18) slash.Size = UDim2.fromOffset(74, 32) slash.Rotation = 28 slash.Parent = root
	end
	local stroke = Instance.new("UIStroke") stroke.Color = Color3.fromRGB(52, 59, 55) stroke.Thickness = 1 stroke.Parent = root
	return root
end

function Components.CoachCard(parent: Instance, size: UDim2, accent: Color3?): Frame
	return Components.CutCornerSurface(parent, size, accent, false)
end

function Components.TicketSurface(parent: Instance, size: UDim2, accent: Color3?): Frame
	local root = Instance.new("Frame") root.Name = "TicketSurface" root.BackgroundColor3 = Color3.fromRGB(20, 24, 22) root.BorderSizePixel = 0 root.Size = size root.Parent = parent corner(root, 8)
	local rail = Instance.new("Frame") rail.BackgroundColor3 = accent or Theme.Colors.Electric rail.BorderSizePixel = 0 rail.Size = UDim2.fromOffset(8, size.Y.Offset) rail.Parent = root
	local divider = Instance.new("Frame") divider.BackgroundColor3 = Color3.fromRGB(70, 77, 72) divider.BorderSizePixel = 0 divider.Position = UDim2.new(.72, 0, 0, 14) divider.Size = UDim2.new(0, 1, 1, -28) divider.Parent = root
	return root
end

function Components.CircularStatusMeter(parent: Instance, value: number, title: string, position: UDim2, diameter: number, color: Color3?): Frame
	local root = Instance.new("Frame") root.Name = "CircularStatusMeter" root.BackgroundColor3 = Color3.fromRGB(25, 30, 28) root.BorderSizePixel = 0 root.Position = position root.Size = UDim2.fromOffset(diameter, diameter) root.Parent = parent corner(root, 999)
	local stroke = Instance.new("UIStroke") stroke.Color = color or Theme.Colors.Electric stroke.Thickness = math.max(3, math.floor(diameter / 14)) stroke.Transparency = math.clamp(1 - value / 125, .08, .65) stroke.Parent = root
	local number = Components.Label(root, tostring(math.floor(value)), UDim2.new(), UDim2.fromScale(1, .7), math.max(12, math.floor(diameter / 3.4)), Theme.Colors.White, Theme.Fonts.Display) number.TextXAlignment = Enum.TextXAlignment.Center number.TextYAlignment = Enum.TextYAlignment.Bottom
	local caption = Components.Label(root, title, UDim2.new(0, 5, .68, 0), UDim2.new(1, -10, .25, 0), math.max(6, math.floor(diameter / 10)), Theme.Colors.Muted, Theme.Fonts.Strong) caption.TextXAlignment = Enum.TextXAlignment.Center
	return root
end

function Components.MoodIndicator(parent: Instance, mood: any, position: UDim2, size: UDim2): Frame
	local root = Instance.new("Frame") root.Name = "MoodIndicator" root.BackgroundColor3 = Color3.fromRGB(27, 31, 29) root.BorderSizePixel = 0 root.Position = position root.Size = size root.Parent = parent corner(root, 999)
	Components.Label(root, tostring(mood and mood.Emoji or "😐"), UDim2.fromOffset(8, 2), UDim2.fromOffset(size.Y.Offset - 4, size.Y.Offset - 4), math.max(14, size.Y.Offset - 16), Theme.Colors.White, Theme.Fonts.Body)
	Components.Label(root, string.upper(tostring(mood and mood.State or "STABLE")) .. "  " .. string.format("%+d", tonumber(mood and mood.Modifier) or 0), UDim2.fromOffset(size.Y.Offset + 4, 0), UDim2.new(1, -size.Y.Offset - 10, 1, 0), 8, Theme.Colors.White, Theme.Fonts.Strong)
	return root
end

function Components.PortraitChip(parent: Instance, player: any, position: UDim2, size: UDim2): Frame
	local root = Instance.new("Frame") root.Name = "PortraitChip" root.BackgroundTransparency = 1 root.Position = position root.Size = size root.Parent = parent
	local portrait = PlayerPortrait.new({ Parent = root, Player = { Name = player.Name, displayName = player.Name, appearance = player.Appearance, portraitSeed = player.PortraitSeed }, Size = UDim2.fromOffset(size.Y.Offset, size.Y.Offset), Circular = true }) portrait.Position = UDim2.new()
	Components.Label(root, string.upper(tostring(player.Name)), UDim2.fromOffset(size.Y.Offset + 8, 5), UDim2.new(1, -size.Y.Offset - 10, 0, 18), 9, Theme.Colors.White, Theme.Fonts.Strong).TextTruncate = Enum.TextTruncate.AtEnd
	Components.Label(root, tostring(player.Position) .. "  •  " .. tostring(player.Overall) .. " OVR", UDim2.fromOffset(size.Y.Offset + 8, 24), UDim2.new(1, -size.Y.Offset - 10, 0, 16), 7, Theme.Colors.Electric, Theme.Fonts.Strong)
	return root
end

function Components.ChatMessage(parent: Instance, props: any): Frame
	local fromPlayer = props.FromPlayer == true
	local root = Instance.new("Frame") root.Name = "ChatMessageRow" root.BackgroundTransparency = 1 root.Size = UDim2.new(1, -4, 0, 78) root.LayoutOrder = tonumber(props.Order) or 0 root.Parent = parent
	local avatar = Instance.new("Frame") avatar.Name = "ChatAvatar" avatar.AnchorPoint = fromPlayer and Vector2.new(0, .5) or Vector2.new(1, .5) avatar.BackgroundColor3 = fromPlayer and Color3.fromRGB(33, 45, 38) or Theme.Colors.Electric avatar.BorderSizePixel = 0 avatar.Position = fromPlayer and UDim2.new(0, 2, .5, 0) or UDim2.new(1, -2, .5, 0) avatar.Size = UDim2.fromOffset(40, 40) avatar.ClipsDescendants = true avatar.Parent = root corner(avatar, 999)
	if fromPlayer and props.Player then
		local portrait = PlayerPortrait.new({ Parent = avatar, Player = { Name = props.Player.Name, displayName = props.Player.Name, appearance = props.Player.Appearance, portraitSeed = props.Player.PortraitSeed }, Size = UDim2.fromScale(1, 1), Circular = true }) portrait.Position = UDim2.new()
	else
		local initials = Components.Label(avatar, "M", UDim2.new(), UDim2.fromScale(1, 1), 13, Theme.Colors.Black, Theme.Fonts.Display) initials.TextXAlignment = Enum.TextXAlignment.Center initials.TextYAlignment = Enum.TextYAlignment.Center
	end
	local bubble = Instance.new("Frame") bubble.Name = "ChatBubble" bubble.AnchorPoint = fromPlayer and Vector2.new(0, 0) or Vector2.new(1, 0) bubble.BackgroundColor3 = fromPlayer and Color3.fromRGB(31, 38, 35) or Color3.fromRGB(47, 78, 31) bubble.BorderSizePixel = 0 bubble.Position = fromPlayer and UDim2.fromOffset(50, 5) or UDim2.new(1, -50, 0, 5) bubble.Size = UDim2.new(.78, 0, 0, 68) bubble.Parent = root corner(bubble, 12)
	local tail = Instance.new("Frame") tail.Name = "BubbleTail" tail.AnchorPoint = Vector2.new(.5, .5) tail.BackgroundColor3 = bubble.BackgroundColor3 tail.BorderSizePixel = 0 tail.Position = fromPlayer and UDim2.fromOffset(1, 17) or UDim2.new(1, -1, 0, 17) tail.Rotation = 45 tail.Size = UDim2.fromOffset(11, 11) tail.ZIndex = 0 tail.Parent = bubble
	local sender = Components.Label(bubble, string.upper(tostring(props.Sender or (fromPlayer and "PLAYER" or "YOU • MANAGER"))), UDim2.fromOffset(12, 6), UDim2.new(1, -24, 0, 13), 7, fromPlayer and Theme.Colors.Electric or Color3.fromRGB(204, 245, 174), Theme.Fonts.Strong) sender.TextTruncate = Enum.TextTruncate.AtEnd
	local message = Components.Label(bubble, tostring(props.Text or ""), UDim2.fromOffset(12, 20), UDim2.new(1, -24, 0, 30), 9, Theme.Colors.White, Theme.Fonts.Body) message.TextWrapped = true message.TextYAlignment = Enum.TextYAlignment.Top
	local meta = Components.Label(bubble, tostring(props.Meta or "DELIVERED"), UDim2.new(0, 12, 1, -16), UDim2.new(1, -24, 0, 11), 6, Theme.Colors.Muted, Theme.Fonts.Strong) meta.TextXAlignment = Enum.TextXAlignment.Right
	return root
end

function Components.SpeechBubble(parent: Instance, text: string, fromPlayer: boolean, order: number): Frame
	return Components.ChatMessage(parent, {Text = text, FromPlayer = fromPlayer, Order = order})
end

function Components.CalendarCell(parent: Instance, cell: any, position: UDim2, size: UDim2, callback: () -> ()): TextButton
	local button = Instance.new("TextButton") button.Name = "CalendarCell" button.AutoButtonColor = false button.Active = cell.Selectable ~= false button.Text = "" button.BackgroundColor3 = cell.Current and Theme.Colors.Electric or cell.Future and Color3.fromRGB(14, 17, 16) or cell.TransferWindow and Color3.fromRGB(31, 46, 20) or Color3.fromRGB(22, 26, 24) button.BackgroundTransparency = cell.Future and .22 or 0 button.BorderSizePixel = 0 button.Position = position button.Size = size button.Parent = parent corner(button, 7)
	button:SetAttribute("VTRTransferWindowOpen", cell.TransferWindow == true) button:SetAttribute("VTRTransferWindowBoundary", cell.TransferWindowBoundary == true)
	button:SetAttribute("VTRCalendarLocked", cell.Future == true or cell.Selectable == false)
	if cell.TransferWindowBoundary then local stroke = Instance.new("UIStroke") stroke.Color = Theme.Colors.Warning stroke.Thickness = 2 stroke.Transparency = 0 stroke.Parent = button end
	Components.Label(button, tostring(cell.Date), UDim2.fromOffset(7, 4), UDim2.fromOffset(28, 18), 10, cell.Current and Theme.Colors.Black or Theme.Colors.White, Theme.Fonts.Display)
	local y = 24
	local fixtureRendered = false
	for _, event in cell.Events or {} do
		if not fixtureRendered and event.Kind == "Fixture" and type(event.HomeBadgeIdentity) == "table" and type(event.OpponentBadgeIdentity) == "table" then
			fixtureRendered = true
			local matchday = tonumber(event.Matchday) or tonumber(string.match(tostring(event.Title or ""), "MATCHDAY%s+(%d+)"))
			if matchday then
				local matchdayLabel = Components.Label(button, "MATCHDAY " .. tostring(matchday), UDim2.fromOffset(34, 20), UDim2.new(1, -68, 0, 10), 5, cell.Current and Theme.Colors.Black or Theme.Colors.Electric, Theme.Fonts.Strong)
				matchdayLabel.TextXAlignment = Enum.TextXAlignment.Center
			end
			local home = BadgePreview.new(button, event.HomeBadgeIdentity, UDim2.fromOffset(22, 22)) home.Name = "CalendarHomeLogo" home.Position = UDim2.fromOffset(7, 31)
			local away = BadgePreview.new(button, event.OpponentBadgeIdentity, UDim2.fromOffset(22, 22)) away.Name = "CalendarOpponentLogo" away.Position = UDim2.new(1, -29, 0, 31)
			local score = event.Played and (tostring(event.HomeScore or 0) .. "  VS  " .. tostring(event.AwayScore or 0)) or "VS"
			local result = Components.Label(button, score, UDim2.fromOffset(31, 32), UDim2.new(1, -62, 0, 18), 8, cell.Current and Theme.Colors.Black or Theme.Colors.White, Theme.Fonts.Display) result.TextXAlignment = Enum.TextXAlignment.Center
			local fixtureTitle = Components.Label(button, string.upper(tostring(event.Opponent or event.Title)), UDim2.fromOffset(5, 55), UDim2.new(1, -10, 0, 12), 5, cell.Current and Theme.Colors.Black or Theme.Colors.Silver, Theme.Fonts.Strong) fixtureTitle.TextXAlignment = Enum.TextXAlignment.Center fixtureTitle.TextTruncate = Enum.TextTruncate.AtEnd
			y = 64
		end
	end
	for _, event in cell.Events or {} do
		if y <= 50 and (event.Kind ~= "Fixture" or not fixtureRendered) then local chip = Components.Label(button, string.upper(tostring(event.Title)), UDim2.fromOffset(6, y), UDim2.new(1, -12, 0, 15), 6, cell.Current and Theme.Colors.Black or (event.Kind == "Fixture" or event.Kind == "TransferDeadline") and Theme.Colors.Warning or event.Kind == "TransferWindow" and Theme.Colors.Electric or Theme.Colors.Silver, Theme.Fonts.Strong) chip.TextTruncate = Enum.TextTruncate.AtEnd y += 16 end
	end
	if cell.Selectable ~= false and cell.Future ~= true then button.Activated:Connect(callback) end
	return button
end

function Components.NewsHeadlineCard(parent: Instance, story: any, order: number): Frame
	local root = Components.CutCornerSurface(parent, UDim2.new(1, -6, 0, story.Quote and 112 or 88), story.Category == "BREAKING NEWS" and Theme.Colors.Danger or Theme.Colors.Electric) root.LayoutOrder = order
	Components.Label(root, string.upper(story.Category) .. "  /  " .. string.upper(story.Reporter), UDim2.fromOffset(16, 10), UDim2.new(1, -32, 0, 15), 7, Theme.Colors.Electric, Theme.Fonts.Strong)
	Components.Label(root, story.Headline, UDim2.fromOffset(16, 29), UDim2.new(1, -32, 0, 23), 11, Theme.Colors.White, Theme.Fonts.Display).TextTruncate = Enum.TextTruncate.AtEnd
	local summary = Components.Label(root, story.Quote and "“" .. story.Quote .. "”" or story.Summary, UDim2.fromOffset(16, 55), UDim2.new(1, -32, 0, story.Quote and 42 or 20), 8, Theme.Colors.Silver, Theme.Fonts.Body) summary.TextWrapped = true
	return root
end

Components.ContractDocument = Components.CutCornerSurface
Components.AgentCard = Components.TicketSurface
Components.TimelineNode = Components.CutCornerSurface
Components.DossierCard = Components.TicketSurface
Components.MapPin = Components.MoodIndicator
Components.EventChip = Components.TicketSurface
Components.InterviewQuoteCard = Components.NewsHeadlineCard
Components.TransferTicker = Components.NewsHeadlineCard
Components.TrophyPlinth = Components.CutCornerSurface
Components.AcademyReportPage = Components.CutCornerSurface
Components.StatIcon = Components.CircularStatusMeter
Components.FormDots = Components.MoodIndicator
Components.ProgressArrow = Components.MoodIndicator
Components.MessageThread = Components.CutCornerSurface

return Components

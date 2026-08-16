--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Theme = require(ReplicatedStorage.VTR.Shared.Theme)
local PlayerPortrait = require(script.Parent.PlayerPortrait)
local Components = {}

local function corner(parent: Instance, radius: number)
	local value = Instance.new("UICorner") value.CornerRadius = UDim.new(0, radius) value.Parent = parent
end

function Components.Label(parent: Instance, text: string, position: UDim2, size: UDim2, textSize: number, color: Color3?, font: Enum.Font?): TextLabel
	local item = Instance.new("TextLabel") item.BackgroundTransparency = 1 item.Position = position item.Size = size item.Text = text item.TextColor3 = color or Theme.Colors.White item.TextSize = textSize item.Font = font or Theme.Fonts.Body item.TextXAlignment = Enum.TextXAlignment.Left item.Parent = parent return item
end

function Components.CutCornerSurface(parent: Instance, size: UDim2, accent: Color3?): Frame
	local root = Instance.new("Frame") root.Name = "CutCornerSurface" root.BackgroundColor3 = Color3.fromRGB(14, 17, 16) root.BorderSizePixel = 0 root.Size = size root.ClipsDescendants = true root.Parent = parent corner(root, 10)
	local slash = Instance.new("Frame") slash.BackgroundColor3 = accent or Theme.Colors.Electric slash.BorderSizePixel = 0 slash.Position = UDim2.new(1, -54, 0, -18) slash.Size = UDim2.fromOffset(74, 32) slash.Rotation = 28 slash.Parent = root
	local stroke = Instance.new("UIStroke") stroke.Color = Color3.fromRGB(52, 59, 55) stroke.Thickness = 1 stroke.Parent = root
	return root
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

function Components.SpeechBubble(parent: Instance, text: string, fromPlayer: boolean, order: number): Frame
	local root = Instance.new("Frame") root.Name = "SpeechBubble" root.BackgroundColor3 = fromPlayer and Color3.fromRGB(35, 42, 38) or Color3.fromRGB(82, 124, 18) root.BorderSizePixel = 0 root.Size = UDim2.new(.82, 0, 0, 52) root.LayoutOrder = order root.Parent = parent corner(root, 12)
	if fromPlayer then root.AnchorPoint = Vector2.new(0, 0) else root.AnchorPoint = Vector2.new(1, 0) root.Position = UDim2.new(1, 0, 0, 0) end
	local label = Components.Label(root, text, UDim2.fromOffset(12, 7), UDim2.new(1, -24, 1, -14), 9, Theme.Colors.White, Theme.Fonts.Body) label.TextWrapped = true
	return root
end

function Components.CalendarCell(parent: Instance, cell: any, position: UDim2, size: UDim2, callback: () -> ()): TextButton
	local button = Instance.new("TextButton") button.Name = "CalendarCell" button.AutoButtonColor = false button.Text = "" button.BackgroundColor3 = cell.Current and Theme.Colors.Electric or cell.TransferWindow and Color3.fromRGB(31, 46, 20) or Color3.fromRGB(22, 26, 24) button.BorderSizePixel = 0 button.Position = position button.Size = size button.Parent = parent corner(button, 7)
	Components.Label(button, tostring(cell.Date), UDim2.fromOffset(7, 4), UDim2.fromOffset(28, 18), 10, cell.Current and Theme.Colors.Black or Theme.Colors.White, Theme.Fonts.Display)
	local y = 24
	for index, event in cell.Events or {} do if index <= 2 then local chip = Components.Label(button, string.upper(tostring(event.Title)), UDim2.fromOffset(6, y), UDim2.new(1, -12, 0, 15), 6, cell.Current and Theme.Colors.Black or event.Kind == "Fixture" and Theme.Colors.Warning or Theme.Colors.Silver, Theme.Fonts.Strong) chip.TextTruncate = Enum.TextTruncate.AtEnd y += 16 end end
	button.Activated:Connect(callback)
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
Components.CoachCard = Components.CutCornerSurface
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

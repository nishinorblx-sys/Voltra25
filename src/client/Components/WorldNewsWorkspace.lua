--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Theme = require(ReplicatedStorage.VTR.Shared.Theme)
local Button = require(script.Parent.Button)
local Preview = require(script.Parent.NewsStoryPreview)
local UIMotionService = require(script.Parent.Parent.Services.UIMotionService)

local Workspace = {}
local C = Theme.Colors

local SCOPE_COLORS = {
	Club = C.Electric,
	Nation = C.Warning,
	Global = C.DiagnosticCyan,
}

local function label(parent: Instance, name: string, text: string, position: UDim2, size: UDim2, textSize: number, color: Color3, font: Enum.Font): TextLabel
	local value = Instance.new("TextLabel")
	value.Name = name
	value.BackgroundTransparency = 1
	value.Position = position
	value.Size = size
	value.Font = font
	value.Text = text
	value.TextColor3 = color
	value.TextSize = textSize
	value.TextXAlignment = Enum.TextXAlignment.Left
	value.TextYAlignment = Enum.TextYAlignment.Top
	value.Parent = parent
	return value
end

local function round(parent: Instance, radius: number)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, radius)
	corner.Parent = parent
end

local function stroke(parent: Instance, color: Color3, transparency: number)
	local value = Instance.new("UIStroke")
	value.Color = color
	value.Transparency = transparency
	value.Thickness = 1
	value.Parent = parent
end

local function normalize(input: any): (any, boolean, any)
	if type(input) == "table" and type(input.Stories) == "table" then return input.Stories, input.Mobile == true, input.OnUpvote end
	return type(input) == "table" and input or {}, false, nil
end

local function scopeOf(story: any): string
	local scope = tostring(story.Scope or "Global")
	return SCOPE_COLORS[scope] and scope or "Global"
end

local function storyId(story: any, index: number): string
	return tostring(story.StableId or story.Id or (scopeOf(story) .. ":legacy:" .. tostring(index)))
end

local function titleOf(story: any): string
	return string.upper(tostring(story.CardTitle or story.Headline or "FOOTBALL UPDATE"))
end

local function filteredStories(stories: any, activeScope: string): any
	local result = {}
	for _, story in stories do
		if activeScope == "All" or scopeOf(story) == activeScope then table.insert(result, story) end
	end
	table.sort(result, function(a: any, b: any)
		local aDay, bDay = tonumber(a.Day) or 0, tonumber(b.Day) or 0
		if aDay ~= bDay then return aDay > bDay end
		local aPriority, bPriority = tonumber(a.Priority) or 0, tonumber(b.Priority) or 0
		if aPriority ~= bPriority then return aPriority > bPriority end
		return tostring(a.StableId or a.Headline) < tostring(b.StableId or b.Headline)
	end)
	return result
end

local function countScope(stories: any, scope: string): number
	local count = 0
	for _, story in stories do if scopeOf(story) == scope then count += 1 end end
	return count
end

local function openArticle(root: Frame, story: any, onUpvote: any)
	local previous = root:FindFirstChild("NewsStoryDetail")
	if previous then previous:Destroy() end

	local overlay = Instance.new("Frame")
	overlay.Name = "NewsStoryDetail"
	overlay.BackgroundColor3 = C.Black
	overlay.BackgroundTransparency = .08
	overlay.BorderSizePixel = 0
	overlay.Size = UDim2.fromScale(1, 1)
	overlay.ZIndex = 80
	overlay.Parent = root
	round(overlay, Theme.Radius.Large)

	local panel = Instance.new("Frame")
	panel.Name = "ArticlePanel"
	panel.AnchorPoint = Vector2.new(.5, .5)
	panel.BackgroundColor3 = C.Carbon
	panel.BorderSizePixel = 0
	panel.Position = UDim2.fromScale(.5, .5)
	panel.Size = UDim2.new(1, -36, 1, -36)
	panel.ZIndex = 81
	panel.Parent = overlay
	round(panel, Theme.Radius.Large)
	stroke(panel, SCOPE_COLORS[scopeOf(story)], .12)

	local preview = Preview.new(panel, story, UDim2.new(1, 0, 0, 300))
	preview.Name = "ArticlePreview"
	preview.ZIndex = 82
	round(preview, Theme.Radius.Large)

	local shade = Instance.new("Frame")
	shade.BackgroundColor3 = C.Black
	shade.BackgroundTransparency = .3
	shade.BorderSizePixel = 0
	shade.Position = UDim2.new(0, 0, 0, 236)
	shade.Size = UDim2.new(1, 0, 0, 64)
	shade.ZIndex = 83
	shade.Parent = panel
	local gradient = Instance.new("UIGradient")
	gradient.Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(1, 0)})
	gradient.Rotation = 90
	gradient.Parent = shade

	local scope = scopeOf(story)
	local article = Instance.new("ScrollingFrame")
	article.Name = "ArticleBody"
	article.BackgroundColor3 = C.Carbon
	article.BorderSizePixel = 0
	article.Position = UDim2.fromOffset(0, 300)
	article.Size = UDim2.new(1, 0, 1, -300)
	article.AutomaticCanvasSize = Enum.AutomaticSize.Y
	article.CanvasSize = UDim2.new()
	article.ScrollBarThickness = 4
	article.ScrollBarImageColor3 = SCOPE_COLORS[scope]
	article.ZIndex = 83
	article.Parent = panel
	local body = Instance.new("Frame")
	body.Name = "ArticleComposition"
	body.BackgroundTransparency = 1
	body.Size = UDim2.new(1, -16, 0, 0)
	body.AutomaticSize = Enum.AutomaticSize.Y
	body.Parent = article
	local layout = Instance.new("UIListLayout") layout.Padding = UDim.new(0, 12) layout.Parent = body
	local padding = Instance.new("UIPadding") padding.PaddingLeft = UDim.new(0, 22) padding.PaddingRight = UDim.new(0, 22) padding.PaddingTop = UDim.new(0, 18) padding.PaddingBottom = UDim.new(0, 28) padding.Parent = body
	local function block(name: string, value: string, height: number, size: number, color: Color3, font: Enum.Font): TextLabel
		local item=label(body,name,value,UDim2.new(),UDim2.new(1,0,0,height),size,color,font);item.TextWrapped=true;item.AutomaticSize=Enum.AutomaticSize.Y;item.ZIndex=84;return item
	end
	block("ArticleCategory",scope:upper() .. "  /  " .. string.upper(tostring(story.Category or "NEWS")),18,10,SCOPE_COLORS[scope],Theme.Fonts.Strong)
	block("ArticleHeadline",string.upper(tostring(story.Headline or titleOf(story))),58,22,C.White,Theme.Fonts.Display)
	block("ArticleMetadata",string.upper(tostring(story.Reporter or "VOLTRA NEWSROOM")) .. "  •  " .. string.upper(tostring(story.Format or "BULLETIN")) .. "  •  DAY " .. tostring(story.Day or "–") .. "  •  " .. tostring(story.Reliability or 100) .. "% VERIFIED",18,9,C.Muted,Theme.Fonts.Strong)
	block("ArticleSummary",tostring(story.Summary or ""),42,14,C.White,Theme.Fonts.Strong)
	if story.Quote then block("ArticleQuote","“" .. tostring(story.Quote) .. "”",46,15,SCOPE_COLORS[scope],Theme.Fonts.Strong) end
	local sections=type(story.ArticleSections)=="table"and story.ArticleSections or{{Heading="FULL REPORT",Body=tostring(story.Detail or story.Summary or "No further detail is available.")}}
	for index,section in sections do
		local sectionFrame=Instance.new("Frame");sectionFrame.Name="ArticleSection"..tostring(index);sectionFrame.BackgroundColor3=index%2==0 and C.Graphite or C.Black;sectionFrame.BackgroundTransparency=.28;sectionFrame.BorderSizePixel=0;sectionFrame.Size=UDim2.new(1,0,0,118);sectionFrame.AutomaticSize=Enum.AutomaticSize.Y;sectionFrame.ZIndex=84;sectionFrame.Parent=body;round(sectionFrame,10);stroke(sectionFrame,SCOPE_COLORS[scope],.74)
		local sectionLayout=Instance.new("UIListLayout");sectionLayout.Padding=UDim.new(0,8);sectionLayout.Parent=sectionFrame
		local sectionPadding=Instance.new("UIPadding");sectionPadding.PaddingLeft=UDim.new(0,16);sectionPadding.PaddingRight=UDim.new(0,16);sectionPadding.PaddingTop=UDim.new(0,13);sectionPadding.PaddingBottom=UDim.new(0,14);sectionPadding.Parent=sectionFrame
		local heading=label(sectionFrame,"SectionHeading",string.upper(tostring(section.Heading or "ANALYSIS")),UDim2.new(),UDim2.new(1,0,0,20),10,SCOPE_COLORS[scope],Theme.Fonts.Strong);heading.ZIndex=85
		local paragraph=label(sectionFrame,index==1 and "ArticleDetail" or "SectionBody",tostring(section.Body or ""),UDim2.new(),UDim2.new(1,0,0,70),12,C.Silver,Theme.Fonts.Body);paragraph.TextWrapped=true;paragraph.AutomaticSize=Enum.AutomaticSize.Y;paragraph.ZIndex=85
	end

	local close = Button.new({Text = "CLOSE ARTICLE", Variant = "Secondary", Size = UDim2.fromOffset(150, 38), RunImmediately = true, OnActivated = function() overlay:Destroy() end})
	close.Name = "CloseNewsArticleButton"
	close.Position = UDim2.new(1, -170, 0, 18)
	close.ZIndex = 90
	close.Parent = panel
	local upvote = Button.new({Text = story.HasUpvoted and ("UPVOTED  •  " .. tostring(story.Upvotes or 0)) or ("▲  UPVOTE  •  " .. tostring(story.Upvotes or 0)), Variant = story.HasUpvoted and "Secondary" or "Primary", Size = UDim2.fromOffset(150, 38), RunImmediately = true, OnActivated = function() if not story.HasUpvoted and onUpvote then onUpvote(story) end end})
	upvote.Name = "UpvoteNewsArticleButton"
	upvote.Position = UDim2.new(1, -330, 0, 18)
	upvote.ZIndex = 90
	upvote.Parent = panel

	local scale = Instance.new("UIScale")
	scale.Scale = UIMotionService.IsReduced() and 1 or .97
	scale.Parent = panel
	UIMotionService.Tween(scale, "open", {Scale = 1}, "Modal")
end

local function storyCard(parent: Instance, story: any, index: number, position: UDim2, size: UDim2, featured: boolean, onOpen: (any) -> ()): TextButton
	local scope = scopeOf(story)
	local card = Instance.new("TextButton")
	card.Name = "NewsStoryCard"
	card.AutoButtonColor = false
	card.BackgroundColor3 = C.Graphite
	card.BorderSizePixel = 0
	card.ClipsDescendants = true
	card.Position = position
	card.Size = size
	card.Text = ""
	card:SetAttribute("VTRStoryId", storyId(story, index))
	card:SetAttribute("VTRNewsScope", scope)
	card:SetAttribute("VTRNewsType", tostring(story.TypeId or "legacy"))
	card:SetAttribute("VTRPreviewKind", tostring(story.PreviewKind or "Data"))
	card.Parent = parent
	round(card, Theme.Radius.Large)
	local outline = Instance.new("UIStroke")
	outline.Name = "NewsCardStroke"
	outline.Color = SCOPE_COLORS[scope]
	outline.Transparency = .64
	outline.Parent = card
	local scale = Instance.new("UIScale")
	scale.Name = "NewsCardScale"
	scale.Parent = card

	local preview = Preview.new(card, story, size)
	preview.Size = UDim2.fromScale(1, 1)
	preview.ZIndex = 1
	local playerVisual = story.PreviewKind == "Interview" or story.PreviewKind == "PlayerShowcase"
	local overlay = Instance.new("Frame")
	overlay.Name = "EditorialOverlay"
	overlay.BackgroundColor3 = C.Black
	overlay.BorderSizePixel = 0
	overlay.Position = UDim2.fromScale(0, featured and .56 or .48)
	overlay.Size = UDim2.fromScale(1, featured and .44 or .52)
	overlay.ZIndex = 2
	overlay.Parent = card
	local gradient = Instance.new("UIGradient")
	gradient.Color = ColorSequence.new(C.Black)
	gradient.Transparency = playerVisual and NumberSequence.new({NumberSequenceKeypoint.new(0, .92), NumberSequenceKeypoint.new(.28, .32), NumberSequenceKeypoint.new(1, .02)}) or NumberSequence.new({NumberSequenceKeypoint.new(0, .96), NumberSequenceKeypoint.new(.35, .5), NumberSequenceKeypoint.new(1, .08)})
	gradient.Rotation = 90
	gradient.Parent = overlay

	local category = label(card, "StoryCategory", scope:upper() .. "  /  " .. string.upper(tostring(story.Category or "NEWS")), UDim2.new(0, 16, 1, featured and -112 or -72), UDim2.new(1, -32, 0, 16), 9, SCOPE_COLORS[scope], Theme.Fonts.Strong)
	category.ZIndex = 3
	local title = label(card, "StoryTitle", titleOf(story), UDim2.new(0, 16, 1, featured and -86 or -50), UDim2.new(1, -32, 0, featured and 54 or 43), featured and 20 or 13, C.White, Theme.Fonts.Display)
	title.TextWrapped = true
	title.TextTruncate = Enum.TextTruncate.AtEnd
	title.ZIndex = 3
	if featured then
		local metadata = label(card, "StoryMetadata", string.upper(tostring(story.Reporter or "VOLTRA NEWS")) .. "  •  DAY " .. tostring(story.Day or "–"), UDim2.new(0, 16, 1, -26), UDim2.new(1, -32, 0, 14), 8, C.Silver, Theme.Fonts.Strong)
		metadata.ZIndex = 3
	end

	card.MouseEnter:Connect(function()
		UIMotionService.Tween(scale, "hover", {Scale = Theme.Animation.HoverScale}, "Hover")
		UIMotionService.Tween(outline, "hover", {Transparency = .08}, "Hover")
	end)
	card.MouseLeave:Connect(function()
		UIMotionService.Tween(scale, "hover", {Scale = 1}, "Hover")
		UIMotionService.Tween(outline, "hover", {Transparency = .64}, "Hover")
	end)
	local openEvent = Instance.new("BindableEvent")
	openEvent.Name = "OpenArticle"
	openEvent.Parent = card
	openEvent.Event:Connect(function() onOpen(story) end)
	card.Activated:Connect(function() openEvent:Fire() end)
	return card
end

function Workspace.new(parent: Instance, input: any): Frame
	local stories, mobile, onUpvote = normalize(input)
	local root = Instance.new("Frame")
	root.Name = "WorldNewsWorkspace"
	root.BackgroundColor3 = C.Carbon
	root.BorderSizePixel = 0
	root.Size = UDim2.new(1, 0, 0, mobile and 950 or 890)
	root.Parent = parent
	round(root, Theme.Radius.Large)
	stroke(root, C.Border, .18)

	label(root, "NewsroomKicker", "VOLTRA FOOTBALL NETWORK  /  LIVE WORLD SIMULATION", UDim2.fromOffset(20, 16), UDim2.new(1, -40, 0, 16), 9, C.Electric, Theme.Fonts.Strong)
	label(root, "NewsroomTitle", "THE NEWSROOM", UDim2.fromOffset(20, 36), UDim2.new(1, -40, 0, 34), 26, C.White, Theme.Fonts.Display)
	label(root, "NewsroomSummary", tostring(#stories) .. " PERSISTED REPORTS  •  CLUB, NATION AND GLOBAL DESKS", UDim2.fromOffset(20, 70), UDim2.new(1, -40, 0, 16), 8, C.Muted, Theme.Fonts.Strong)

	local tabs = Instance.new("ScrollingFrame")
	tabs.Name = "NewsScopeTabs"
	tabs.BackgroundTransparency = 1
	tabs.BorderSizePixel = 0
	tabs.Position = UDim2.fromOffset(20, 100)
	tabs.Size = UDim2.new(1, -40, 0, 38)
	tabs.AutomaticCanvasSize = Enum.AutomaticSize.X
	tabs.CanvasSize = UDim2.new()
	tabs.ScrollBarThickness = 0
	tabs.Parent = root
	local tabLayout = Instance.new("UIListLayout")
	tabLayout.FillDirection = Enum.FillDirection.Horizontal
	tabLayout.Padding = UDim.new(0, 8)
	tabLayout.Parent = tabs

	local board = Instance.new("ScrollingFrame")
	board.Name = "NewsBoard"
	board.BackgroundTransparency = 1
	board.BorderSizePixel = 0
	board.Position = UDim2.fromOffset(20, 152)
	board.Size = UDim2.new(1, -40, 1, -172)
	board.CanvasSize = UDim2.new()
	board.ScrollBarThickness = 3
	board.ScrollBarImageColor3 = C.Electric
	board.Parent = root

	local activeScope = "All"
	local tabButtons: {[string]: TextButton} = {}
	local function renderBoard()
		for _, child in board:GetChildren() do child:Destroy() end
		for scope, tab in tabButtons do
			Button.setPrimary(tab, scope == activeScope)
			Button.setSelected(tab, scope == activeScope)
		end
		local visible = filteredStories(stories, activeScope)
		if #visible == 0 then
			local empty = label(board, "NewsEmptyState", "NO " .. string.upper(activeScope) .. " REPORTS HAVE BEEN FILED YET.", UDim2.fromOffset(8, 40), UDim2.new(1, -16, 0, 40), 14, C.Muted, Theme.Fonts.Strong)
			empty.TextXAlignment = Enum.TextXAlignment.Center
			board.CanvasSize = UDim2.fromOffset(0, 120)
			return
		end
		if mobile then
			local y = 0
			for index, story in visible do
				storyCard(board, story, index, UDim2.fromOffset(0, y), UDim2.new(1, -8, 0, index == 1 and 260 or 190), index == 1, function(value) openArticle(root, value, onUpvote) end)
				y += index == 1 and 272 or 202
			end
			board.CanvasSize = UDim2.fromOffset(0, y)
		else
			local gap = 12
			storyCard(board, visible[1], 1, UDim2.fromOffset(0, 0), UDim2.new(.64, -gap / 2, 0, 286), true, function(value) openArticle(root, value, onUpvote) end)
			if visible[2] then storyCard(board, visible[2], 2, UDim2.new(.64, gap / 2, 0, 0), UDim2.new(.36, -gap / 2 - 5, 0, 137), false, function(value) openArticle(root, value, onUpvote) end) end
			if visible[3] then storyCard(board, visible[3], 3, UDim2.new(.64, gap / 2, 0, 149), UDim2.new(.36, -gap / 2 - 5, 0, 137), false, function(value) openArticle(root, value, onUpvote) end) end
			local remaining = math.max(0, #visible - 3)
			for offset = 1, remaining do
				local index = offset + 3
				local column = (offset - 1) % 3
				local row = math.floor((offset - 1) / 3)
				storyCard(board, visible[index], index, UDim2.new(column / 3, column * gap / 3, 0, 300 + row * 202), UDim2.new(1 / 3, -8, 0, 190), false, function(value) openArticle(root, value, onUpvote) end)
			end
			local rows = math.ceil(remaining / 3)
			board.CanvasSize = UDim2.fromOffset(0, 300 + math.max(1, rows) * 202)
		end
	end

	for _, scope in {"All", "Club", "Nation", "Global"} do
		local count = scope == "All" and #stories or countScope(stories, scope)
		local tab = Button.new({Text = string.upper(scope) .. "  " .. tostring(count), Variant = scope == activeScope and "Primary" or "Secondary", Selected = scope == activeScope, Size = UDim2.fromOffset(mobile and 118 or 146, 38), RunImmediately = true, OnActivated = function()
			activeScope = scope
			board.CanvasPosition = Vector2.zero
			renderBoard()
		end})
		tab.Name = "News" .. scope .. "Tab"
		tab:SetAttribute("VTRNewsScope", scope)
		tab.Parent = tabs
		tabButtons[scope] = tab
	end
	renderBoard()
	return root
end

return Workspace

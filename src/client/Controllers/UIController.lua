--!strict
local DeviceScaleService = require(script:FindFirstAncestor("VTRClient").Services.DeviceScaleService)
local ResponsiveLayoutService = require(script:FindFirstAncestor("VTRClient").Services.ResponsiveLayoutService)

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local GuiService = game:GetService("GuiService")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")

local Theme = require(ReplicatedStorage.VTR.Shared.Theme)
local Config = require(ReplicatedStorage.VTR.Shared.UIConfig)
local DeveloperConfig = require(ReplicatedStorage.VTR.Shared.DeveloperConfig)
local NavigationController = require(script.Parent.NavigationController)
local SidebarItem = require(script.Parent.Parent.Components.SidebarItem)
local ProgressBar = require(script.Parent.Parent.Components.ProgressBar)
local CurrencyBar = require(script.Parent.Parent.Components.CurrencyBar)
local PlayerProfileService = require(script.Parent.Parent.Services.PlayerProfileService)
local CurrencyService = require(script.Parent.Parent.Services.CurrencyService)
local SeasonProgressService = require(script.Parent.Parent.Services.SeasonProgressService)
local RankedService = require(script.Parent.Parent.Services.RankedService)
local ObjectiveService = require(script.Parent.Parent.Services.ObjectiveService)
local FixtureService = require(script.Parent.Parent.Services.FixtureService)
local NotificationService = require(script.Parent.Parent.Services.NotificationService)
local UIStateService = require(script.Parent.Parent.Services.UIStateService)
local ProgressionService = require(script.Parent.Parent.Services.ProgressionService)
local LaunchService = require(script.Parent.Parent.Services.LaunchService)
local PlayerDatabaseService = require(script.Parent.Parent.Services.PlayerDatabaseService)
local MatchSetupService = require(script.Parent.Parent.Services.MatchSetupService)
local SettingsRuntimeService = require(script.Parent.Parent.Services.SettingsRuntimeService)
local UISoundService = require(script.Parent.Parent.Services.UISoundService)
local UIMotionService = require(script.Parent.Parent.Services.UIMotionService)
local MenuMusicService = require(script.Parent.Parent.Services.MenuMusicService)
local PlayerDetailsModal = require(script.Parent.Parent.Components.PlayerDetailsModal)
local FlowController = require(script.Parent.FlowController)
local LoadingScreen = require(script.Parent.Parent.Components.LoadingScreen)
local ErrorState = require(script.Parent.Parent.Components.ErrorState)
local BackgroundEffects = require(script.Parent.Parent.Components.BackgroundEffects)
local LiveTicker = require(script.Parent.Parent.Components.LiveTicker)
local NexusSurface = require(script.Parent.Parent.Components.NexusSurface)
local AnimatedNumber = require(script.Parent.Parent.Components.AnimatedNumber)
local OnboardingController = require(script.Parent.OnboardingController)
local NewcomerTutorialOverlay = require(script.Parent.Parent.Components.NewcomerTutorialOverlay)
local PlayabilityUnlockConfig = require(ReplicatedStorage.VTR.Shared.PlayabilityUnlockConfig)
local ClubDynastyConfig = require(ReplicatedStorage.VTR.Shared.ClubDynastyConfig)
local COINS_ICON = "rbxassetid://93869095461582"

local PageModules = {
	Home = require(script.Parent.Parent.Pages.HomePage),
	UltimateTeam = require(script.Parent.Parent.Pages.UltimateTeamPage),
	AILab = require(script.Parent.Parent.Pages.AILabPage),
	WorldCup = require(script.Parent.Parent.Pages.WorldCupPage),
	Inventory = require(script.Parent.Parent.Pages.InventoryPage),
	Campaign = require(script.Parent.Parent.Pages.CampaignPage),
	Dynasty = require(script.Parent.Parent.Pages.DynastyPage),
	Club = require(script.Parent.Parent.Pages.ClubPage),
	Compete = require(script.Parent.Parent.Pages.CompetePage),
	Play = require(script.Parent.Parent.Pages.FiveVFivePage),
	MatchSetup = require(script.Parent.Parent.Pages.PlayPage),
	Shooting = require(script.Parent.Parent.Pages.ShootingPage),
	MyPlayer = require(script.Parent.Parent.Pages.MyPlayerPage),
	FiveVFive = require(script.Parent.Parent.Pages.FiveVFivePage),
	Ranked = require(script.Parent.Parent.Pages.RankedPage),
	Clubs = require(script.Parent.Parent.Pages.ClubsPage),
	Career = require(script.Parent.Parent.Pages.CareerPage),
	Store = require(script.Parent.Parent.Pages.StorePage),
	Settings = require(script.Parent.Parent.Pages.SettingsPage),
}

local UIController = {}
UIController.__index = UIController

local HiddenNavigation = {
	FiveVFive = true,
	Home = true,
	WorldCup = true,
	Campaign = true,
	Dynasty = true,
	Ranked = true,
	Inventory = true,
	MyPlayer = true,
	Clubs = true,
	Career = true,
	AILab = true,
	MatchSetup = true,
	Shooting = true,
}

local function normalizeRoute(id: string): string
	return ClubDynastyConfig.NormalizeRoute(id)
end

local function progressionRouteUnlocked(progression: any, id: string): boolean
	return PlayabilityUnlockConfig.RouteUnlocked(progression, id)
end

local function aiLabRouteVisible(player: Player): boolean
	if RunService:IsStudio() then return true end
	if game.PrivateServerOwnerId ~= 0 and player.UserId == game.PrivateServerOwnerId then return true end
	if game.CreatorType == Enum.CreatorType.User and player.UserId == game.CreatorId then return true end
	if game.CreatorType == Enum.CreatorType.Group then
		local ok, rank = pcall(player.GetRankInGroup, player, game.CreatorId)
		if ok and rank >= 200 then return true end
	end
	return table.find(DeveloperConfig.UserIds, player.UserId) ~= nil
end

local function ownerRouteVisible(player: Player): boolean
	if RunService:IsStudio() then return true end
	if game.PrivateServerOwnerId ~= 0 and player.UserId == game.PrivateServerOwnerId then return true end
	if game.CreatorType == Enum.CreatorType.User and player.UserId == game.CreatorId then return true end
	if game.CreatorType == Enum.CreatorType.Group then
		local ok, rank = pcall(player.GetRankInGroup, player, game.CreatorId)
		if ok and rank >= 255 then return true end
	end
	return table.find(DeveloperConfig.UserIds, player.UserId) ~= nil
end

local function label(text: string, size: number, color: Color3, font: Enum.Font): TextLabel
	local result = Instance.new("TextLabel")
	result.BackgroundTransparency = 1
	result.Size = UDim2.fromScale(1, 1)
	result.Text = text
	result.TextColor3 = color
	result.TextSize = size
	result.Font = font
	result.TextXAlignment = Enum.TextXAlignment.Left
	return result
end

local function formatNumber(value: number): string
	local formatted = tostring(math.floor(value))
	repeat
		local nextValue, substitutions = formatted:gsub("^(-?%d+)(%d%d%d)", "%1,%2")
		formatted = nextValue
	until substitutions == 0
	return formatted
end

function UIController.new()
	return setmetatable({}, UIController)
end

function UIController:Start()
	local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")
	local previous = playerGui:FindFirstChild("VTR25")
	if previous then previous:Destroy() end

	local gui = Instance.new("ScreenGui")
	gui.Name = "VTR25"
	gui.IgnoreGuiInset = true
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 20
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.Parent = playerGui

	local root = Instance.new("Frame")
	root.Name = "Root"
	root.BackgroundColor3 = Theme.Colors.Black
	root.BorderSizePixel = 0
	root.Size = UDim2.fromScale(1, 1)
	root.Active = true
	root.Selectable = false
	root:SetAttribute("VTRDesignSystem", "VOLTRA NEXUS")
	root.Parent = gui
	UISoundService.Bind(root)
	self.Root = root
	-- Keep the full-screen loader outside the scaled menu root. Scaling a
	-- viewport-sized overlay moves its visual center on ultrawide displays.
	local loading = LoadingScreen.new(gui)
	local notificationStack = Instance.new("Frame")
	notificationStack.Name = "NotificationStack"
	notificationStack.AnchorPoint = Vector2.new(1, 0)
	notificationStack.BackgroundTransparency = 1
	notificationStack.Position = UDim2.new(1, -20, 0, 92)
	notificationStack.Size = UDim2.fromOffset(340, 460)
	notificationStack.ZIndex = 900
	notificationStack.Parent = root
	local notificationLayout = Instance.new("UIListLayout")
	notificationLayout.Padding = UDim.new(0, 10)
	notificationLayout.HorizontalAlignment = Enum.HorizontalAlignment.Right
	notificationLayout.SortOrder = Enum.SortOrder.LayoutOrder
	notificationLayout.Parent = notificationStack
	self.NotificationStack = notificationStack
	self.Flow = FlowController.new(root, function(payload: any) self:_showNotification(payload) end)

	local startupServices = {
		Profile = PlayerProfileService,
		Currency = CurrencyService,
		Season = SeasonProgressService,
		Ranked = RankedService,
		Objectives = ObjectiveService,
		Fixtures = FixtureService,
		UIState = UIStateService,
		Progression = ProgressionService,
	}
	local data = {}
	local pending = 0
	local startupComplete = Instance.new("BindableEvent")
	for key, service in startupServices do
		pending += 1
		task.spawn(function()
			data[key] = service:Get()
			pending -= 1
			if pending == 0 then startupComplete:Fire() end
		end)
	end
	if pending > 0 then startupComplete.Event:Wait() end
	startupComplete:Destroy()
	if not (data.Profile and data.Currency and data.Season and data.Ranked and data.Objectives and data.Fixtures and data.UIState and data.Progression) then
		loading:Destroy()
		ErrorState.new(root, "We couldn't load your Voltra profile. Check your connection and try again.", function()
			if gui.Parent then gui:Destroy() end
			self:Start()
		end)
		return
	end
	self.Data = data
	local needsWorldCupOnboarding = data.Progression and data.Progression.Onboarding and data.Progression.Onboarding.Complete ~= true
	if needsWorldCupOnboarding then
		root.BackgroundTransparency = 1
		Players.LocalPlayer:SetAttribute("VTRDailyLoginSuppressed", true)
		Players.LocalPlayer:SetAttribute("VTRClubFoundationActive", true)
	end
	SettingsRuntimeService.Apply(data.UIState.Settings)
	if needsWorldCupOnboarding then
		MenuMusicService.Stop()
	else
		MenuMusicService.Start()
	end

	self.Scale = DeviceScaleService.Apply(root, "VTRRootScale", false)

	local backgroundEnergy = BackgroundEffects.new(root)
	backgroundEnergy.Visible = not needsWorldCupOnboarding

	local sidebar = Instance.new("Frame")
	sidebar.Name = "Sidebar"
	sidebar.BackgroundColor3 = Theme.Colors.Carbon
	sidebar.BorderSizePixel = 0
	sidebar.Size = UDim2.new(0, Theme.Layout.SidebarWidth, 1, 0)
	sidebar:SetAttribute("VTRCommandDock", true)
	sidebar.Parent = root
	local dockEdge = Instance.new("Frame")
	dockEdge.Name = "DockEdge"
	dockEdge.AnchorPoint = Vector2.new(1, 0)
	dockEdge.BackgroundColor3 = Theme.Colors.Electric
	dockEdge.BackgroundTransparency = .64
	dockEdge.BorderSizePixel = 0
	dockEdge.Position = UDim2.fromScale(1, 0)
	dockEdge.Size = UDim2.new(0, 1, 1, 0)
	dockEdge.Parent = sidebar
	self.Sidebar = sidebar

	local logo = Instance.new("Frame")
	logo.Name = "Logo"
	logo.BackgroundTransparency = 1
	logo.Position = UDim2.fromOffset(15, 14)
	logo.Size = UDim2.fromOffset(42, 48)
	logo.Parent = sidebar
	self.Logo = logo
	local mark = label("V", 27, Theme.Colors.Black, Theme.Fonts.Display)
	mark.Name = "LogoMark"
	mark.BackgroundColor3 = Theme.Colors.Electric
	mark.BackgroundTransparency = 0
	mark.Size = UDim2.fromOffset(42, 42)
	mark.TextXAlignment = Enum.TextXAlignment.Center
	mark.Rotation = -4
	mark.Parent = logo
	local markCorner = Instance.new("UICorner")
	markCorner.CornerRadius = UDim.new(0, Theme.Radius.Medium)
	markCorner.Parent = mark
	local markGlow = Instance.new("UIStroke")
	markGlow.Color = Theme.Colors.Electric
	markGlow.Thickness = 2
	markGlow.Transparency = 0.8
	markGlow.Parent = mark
	UIMotionService.Tween(markGlow, "launch", {Transparency = 0.34, Thickness = 3}, "Emphasis", function()
		if markGlow.Parent then UIMotionService.Tween(markGlow, "launch", {Transparency = 0.8, Thickness = 2}, "Standard") end
	end)
	local logoTitle = label("VTR X", 21, Theme.Colors.White, Theme.Fonts.Display)
	logoTitle.Name = "LogoTitle"
	logoTitle.Position = UDim2.fromOffset(54, 0)
	logoTitle.Size = UDim2.new(1, -54, 0, 29)
	logoTitle.Parent = logo
	local logoSub = label("VOLTRA FOOTBALL", 8, Theme.Colors.Electric, Theme.Fonts.Strong)
	logoSub.Name = "LogoSubtitle"
	logoSub.Position = UDim2.fromOffset(55, 28)
	logoSub.Size = UDim2.new(1, -55, 0, 17)
	logoSub.Parent = logo

	local navHolder = Instance.new("ScrollingFrame")
	navHolder.Name = "Navigation"
	navHolder.BackgroundTransparency = 1
	navHolder.BorderSizePixel = 0
	navHolder.Position = UDim2.fromOffset(8, 78)
	navHolder.Size = UDim2.new(1, -16, 1, -94)
	navHolder.AutomaticCanvasSize = Enum.AutomaticSize.Y
	navHolder.CanvasSize = UDim2.new()
	navHolder.CanvasPosition = Vector2.zero
	navHolder.ScrollBarThickness = 0
	navHolder.ScrollingDirection = Enum.ScrollingDirection.Y
	navHolder.ElasticBehavior = Enum.ElasticBehavior.Never
	navHolder.VerticalScrollBarInset = Enum.ScrollBarInset.None
	navHolder.Active = true
	navHolder.Selectable = false
	navHolder.ScrollingEnabled = true
	navHolder.Parent = sidebar
	self.NavHolder = navHolder
	local navLayout = Instance.new("UIListLayout")
	navLayout.Padding = UDim.new(0, 5)
	navLayout.SortOrder = Enum.SortOrder.LayoutOrder
	navLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	navLayout.VerticalAlignment = Enum.VerticalAlignment.Top
	navLayout.Parent = navHolder
	self.NavLayout = navLayout

	local topbar = Instance.new("Frame")
	topbar.Name = "Topbar"
	topbar.BackgroundColor3 = Theme.Colors.Carbon
	topbar.BackgroundTransparency = 0.04
	topbar.BorderSizePixel = 0
	topbar.Position = UDim2.fromOffset(Theme.Layout.SidebarWidth, 0)
	topbar.Size = UDim2.new(1, -Theme.Layout.SidebarWidth, 0, Theme.Layout.TopbarHeight)
	topbar.Parent = root
	self.Topbar = topbar
	local topbarSurface = NexusSurface.GlassTelemetrySurface({Name = "TopbarTelemetry", Size = UDim2.fromScale(1, 1), Accent = Theme.Colors.DiagnosticCyan, Transparency = .82})
	topbarSurface.Active = false
	topbarSurface.ZIndex = 0
	topbarSurface.Parent = topbar
	local breadcrumb = label("VTR X  /  HOME", 10, Theme.Colors.Muted, Theme.Fonts.Strong)
	breadcrumb.Position = UDim2.fromOffset(30, 0)
	breadcrumb.Size = UDim2.new(0.5, 0, 1, 0)
	breadcrumb.Parent = topbar
	self.Breadcrumb = breadcrumb
	local ticker = LiveTicker.new({"VOLTRA NEXUS ONLINE", "CLUB NETWORK SYNCHRONISED", "MATCH SYSTEM READY"})
	ticker.Name = "CommandTicker"
	ticker.AnchorPoint = Vector2.new(.5, .5)
	ticker.Position = UDim2.fromScale(.52, .5)
	ticker.Size = UDim2.new(.34, 0, 0, 28)
	ticker.Parent = topbar
	self.CommandTicker = ticker
	local currency = CurrencyBar.new({
		{ Icon = "C", IconImage = COINS_ICON, Value = data.Currency.Coins },
		{ Icon = "VP", Value = data.Currency.VoltraPoints or 0 },
	})
	currency.AnchorPoint = Vector2.new(1, 0.5)
	currency.Position = UDim2.new(1, -132, 0.5, 0)
	currency.Parent = topbar
	self.Currency = currency
	local profile = Instance.new("Frame")
	profile.BackgroundColor3 = Theme.Colors.Gunmetal
	profile.BorderSizePixel = 0
	profile.Position = UDim2.new(1, -116, 0, 17)
	profile.Size = UDim2.fromOffset(96, 44)
	profile.Parent = topbar
	self.Profile = profile
	local profileCorner = Instance.new("UICorner")
	profileCorner.CornerRadius = UDim.new(0, Theme.Radius.Medium)
	profileCorner.Parent = profile
	local avatar = Instance.new("ImageLabel")
	avatar.Name = "Avatar"
	avatar.BackgroundTransparency = 0
	avatar.BackgroundColor3 = Theme.Colors.Electric
	avatar.Position = UDim2.fromOffset(6, 6)
	avatar.Size = UDim2.fromOffset(32, 32)
	avatar.Parent = profile
	local avatarCorner = Instance.new("UICorner")
	avatarCorner.CornerRadius = UDim.new(1, 0)
	avatarCorner.Parent = avatar
	local profileName = label(string.upper(data.Profile.Username), 9, Theme.Colors.White, Theme.Fonts.Strong)
	profileName.Position = UDim2.fromOffset(44, 4)
	profileName.Size = UDim2.fromOffset(48, 21)
	profileName.Parent = profile
	self.ProfileName = profileName
	self.Avatar = avatar
	local status = label("● ONLINE", 7, Theme.Colors.Electric, Theme.Fonts.Strong)
	status.Position = UDim2.fromOffset(44, 22)
	status.Size = UDim2.fromOffset(50, 16)
	status.Parent = profile
	local settingsButton = Instance.new("ImageButton")
	settingsButton.Name = "SettingsIcon"
	settingsButton.AnchorPoint = Vector2.new(1, 0.5)
	settingsButton.BackgroundColor3 = Theme.Colors.Gunmetal
	settingsButton.BorderSizePixel = 0
	settingsButton.Image = ""
	settingsButton.Position = UDim2.new(1, -238, 0.5, 0)
	settingsButton.Size = UDim2.fromOffset(38, 38)
	settingsButton.Parent = topbar
	self.SettingsButton = settingsButton
	local settingsGear = Instance.new("ImageLabel")
	settingsGear.Name = "Gear"
	settingsGear.AnchorPoint = Vector2.new(.5, .5)
	settingsGear.BackgroundTransparency = 1
	settingsGear.Image = "rbxassetid://83473210181192"
	settingsGear.ImageColor3 = Theme.Colors.Silver
	settingsGear.Position = UDim2.fromScale(.5, .5)
	settingsGear.ScaleType = Enum.ScaleType.Fit
	settingsGear.Size = UDim2.fromOffset(24, 24)
	settingsGear.Parent = settingsButton
	local settingsCorner = Instance.new("UICorner")
	settingsCorner.CornerRadius = UDim.new(0, Theme.Radius.Medium)
	settingsCorner.Parent = settingsButton
	settingsButton.Activated:Connect(function()
		if not self.Navigation then return end
		if self.Navigation.Current == "Settings" then return end
		if self.EnsurePage and not self.EnsurePage("Settings") then return end
		self.Navigation:Navigate("Settings")
		UIStateService:SetLastPage("Settings")
	end)

	local content = Instance.new("Frame")
	content.Name = "Content"
	content.BackgroundTransparency = 1
	content.ClipsDescendants = true
	content.Position = UDim2.fromOffset(Theme.Layout.SidebarWidth, Theme.Layout.TopbarHeight)
	content.Size = UDim2.new(1, -Theme.Layout.SidebarWidth, 1, -Theme.Layout.TopbarHeight)
	content.Parent = root
	content:SetAttribute("VTRWorkspaceHost", true)
	self.Content = content
	local bottomNav = Instance.new("Frame")
	bottomNav.Name = "BottomNavigation"
	bottomNav.BackgroundColor3 = Theme.Colors.Graphite
	bottomNav.BackgroundTransparency = 0.18
	bottomNav.BorderSizePixel = 0
	bottomNav.Visible = false
	bottomNav.ZIndex = 50
	bottomNav.Parent = root
	local bottomStroke = Instance.new("UIStroke")
	bottomStroke.Name = "BottomNavigationStroke"
	bottomStroke.Color = Theme.Colors.Electric
	bottomStroke.Transparency = .62
	bottomStroke.Thickness = 1
	bottomStroke.Parent = bottomNav
	self.BottomNavigation = bottomNav
	local onboardingChrome = { sidebar, topbar, content, bottomNav }
	local function setOnboardingChromeVisible(visible: boolean)
		root.BackgroundTransparency = visible and 0 or 1
		if backgroundEnergy and backgroundEnergy.Parent then
			backgroundEnergy.Visible = visible
		end
		if visible then
			MenuMusicService.Start()
		else
			MenuMusicService.Stop()
		end
		for _, object in ipairs(onboardingChrome) do
			if object and object.Parent then
				object.Visible = visible and (object ~= bottomNav or self.NavigationMode == "Bottom") and (object ~= sidebar or self.NavigationMode ~= "Bottom")
				object:SetAttribute("VTRHiddenForWorldCupOnboarding", visible and nil or true)
			end
		end
	end
	if needsWorldCupOnboarding then
		setOnboardingChromeVisible(false)
	end

	task.spawn(function()
		local ok, image = pcall(function()
			return Players:GetUserThumbnailAsync(data.Profile.Avatar.UserId, Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size100x100)
		end)
		if ok and avatar.Parent then avatar.Image = image end
	end)

	local season = self:_createSeasonCard(data.Season)
	season.Position = UDim2.new(0, 14, 1, -238)
	season.Size = UDim2.new(1, -28, 0, 106)
	season.Parent = sidebar
	self.SeasonCard = season

	local navigation = NavigationController.new(breadcrumb)
	self.Navigation = navigation
	local ensurePage: (string) -> GuiObject? = function(id: string)
		return navigation.Pages[id]
	end
	local order = {}
	local localPlayer = Players.LocalPlayer
	for _, navData in Config.Navigation do
		local item = SidebarItem.new(navData, function(id)
			if HiddenNavigation[id] then
				return
			end
			if id == "AILab" and not aiLabRouteVisible(localPlayer) then
				self:_showNotification({Title = "AI LAB", Message = "Developer access required.", Kind = "Info"})
				return
			end
			if id == "Career" and not ownerRouteVisible(localPlayer) then
				return
			end
			if not progressionRouteUnlocked(self.Data and self.Data.Progression, id) then
				self:_showNotification({Title = "KEEP PLAYING", Message = PlayabilityUnlockConfig.RouteRequirement(id), Kind = "Info"})
				return
			end
			if not ensurePage(id) then return end
			navigation:Navigate(id)
			UIStateService:SetLastPage(id)
		end)
		item.Instance.Parent = navHolder
		item.Instance:SetAttribute("VTRFullText", tostring(navData.Icon) .. "    " .. tostring(navData.Label))
		item.Instance:SetAttribute("VTRIconText", tostring(navData.Icon))
		navigation:RegisterItem(navData.Id, item)
		local visible = not HiddenNavigation[navData.Id] and (navData.Id ~= "AILab" or aiLabRouteVisible(localPlayer)) and (navData.Id ~= "Career" or ownerRouteVisible(localPlayer))
		item.Instance.Visible = visible
		item.Instance.Selectable = visible
		if visible then table.insert(order, navData.Id) end
	end

	local context = {
		Root = root,
		Theme = Theme,
		Config = Config,
		Data = data,
		Navigate = function(id: string)
			local route = normalizeRoute(id)
			if route == "AILab" and not aiLabRouteVisible(localPlayer) then
				self:_showNotification({Title = "AI LAB", Message = "Developer access required.", Kind = "Info"})
				return
			end
			if route == "Career" and not ownerRouteVisible(localPlayer) then
				route = "Play"
			end
			if not progressionRouteUnlocked(self.Data and self.Data.Progression, route) then
				self:_showNotification({Title = "KEEP PLAYING", Message = PlayabilityUnlockConfig.RouteRequirement(route), Kind = "Info"})
				return
			end
			if not ensurePage(route) then return end
			navigation:Navigate(route)
			UIStateService:SetLastPage(route)
		end,
		IsCurrentPage = function(id: string) return navigation.Current == id end,
		HidePage = function(id: string) navigation:HidePage(id) end,
		SetSquadIncomplete = function(incomplete:boolean) self:_setSquadIncomplete(incomplete) end,
		Toast = function(payload: any) self:_showNotification(payload) end,
		Flow = self.Flow,
		RevealOnboardingMenu = function()
			setOnboardingChromeVisible(true)
		end,
		HideMenuForMatch = function()
			MenuMusicService.Stop()
			if gui.Parent then
				gui.Enabled = false
			end
		end,
		OpenPlayerDetails = function(cardInstanceId: string)
			local result = PlayerDatabaseService:GetDetails(cardInstanceId)
			if not result.Success then self:_showNotification({ Title = "PLAYER DATABASE", Message = result.Message or "Player details unavailable.", Kind = "Error" }); return end
			PlayerDetailsModal.open(root, result.Data)
		end,
		StateService = UIStateService,
		Persist = function(mode: string, action: any, state: any)
			if mode=="Ranked"and action.Operation=="RankedQueue"then return MatchSetupService:JoinRankedQueue()
			elseif mode=="Ranked"and action.Operation=="RankedQueueCancel"then return MatchSetupService:LeaveRankedQueue()
			elseif mode=="Ranked"and action.Operation=="GetRankedLeaderboards"then return MatchSetupService:GetRankedLeaderboards()
			elseif action.ServerAction == "DeveloperGrantCoins" or action.ServerAction == "DeveloperResetProfile" then return LaunchService:Request(action.ServerAction,{})
			elseif action.ServerAction == "BuyCoins" and action.ServerId then return LaunchService:Request("BuyCoins",{Id=action.ServerId})
			elseif action.Operation == "Claim" and action.ServerId then return ProgressionService:Claim(action.ServerKind, action.ServerId)
			elseif action.ServerAction == "OpenPack" and action.ServerId then return LaunchService:Request("OpenPack",{PackInstanceId=action.ServerId})
			elseif action.Operation == "Purchase" and action.ServerId then return LaunchService:Request("Purchase",{ItemType=action.ItemType,Id=action.ServerId,Quantity=action.Quantity or 1})
			elseif mode == "Career" and action.Operation == "Create" and (action.Key == "PlayerCareer" or action.Key == "ManagerCareer") then return LaunchService:Request("CreateCareer",{Type=action.Key == "PlayerCareer" and "Player" or "Manager"})
			elseif mode == "Clubs" and action.Operation == "Create" and action.Key == "ClubCreated" then return LaunchService:Request("CreateClub",action.FormValues or {})
			elseif action.Operation == "EquipToggle" then UIStateService:SetSquad(action.Slot, state.Equipped[action.Slot])
			elseif mode == "Settings" and action.Operation == "Toggle" then UIStateService:SetSetting(action.Key, state.Values[action.Key])
			elseif mode == "Settings" and action.Operation == "Select" then UIStateService:SetSetting(action.Key, state.Selections[action.Key])
			elseif mode == "Settings" and action.Operation == "ShowTutorial" then self:_showNewcomerTutorialIfNeeded(true)
			elseif (mode == "Store" or mode == "UltimateTeam") and action.Operation == "Select" then UIStateService:SetCosmetic(action.Key, action.Item)
			elseif mode == "Career" and action.Key == "SaveSlot" then UIStateService:SelectCareerSave(tonumber(string.match(action.Item, "%d+")) or 1) end
			return nil
		end,
	}
	self.Flow:SetPlayerDetailsHandler(context.OpenPlayerDetails)
	self.Flow:SetNavigator(context.Navigate)
	self.Flow:SetInventoryNavigator(function()
		local tab = PlayabilityUnlockConfig.FeatureUnlocked(context.Data.Progression, "Packs") and "Packs" or "Players"
		context.Data.UIState.SelectedTabs.Inventory=tab;UIStateService:SetTab("Inventory",tab);context.Navigate("Inventory")
	end)
	self.Context = context
	ensurePage = function(id: string): GuiObject?
		local existing = navigation.Pages[id]
		if existing then return existing end
		local pageModule = PageModules[id]
		if not pageModule then return nil end
		local page = pageModule.new(context)
		page.Parent = content
		navigation:RegisterPage(id, page)
		return page
	end
	self.EnsurePage = ensurePage
	navigation:FinalizeSelectionOrder(order)
	local lastPage = tostring(data.UIState.LastPage or "Play")
	lastPage = normalizeRoute(lastPage)
	if lastPage == "Home" then lastPage = "Play" end
	if HiddenNavigation[lastPage] and lastPage ~= "Ranked" and lastPage ~= "WorldCup" then lastPage = "Play" end
	if lastPage == "Career" and not ownerRouteVisible(localPlayer) then lastPage = "Play" end
	if lastPage == "Shooting" or not PageModules[lastPage] then lastPage = "Play" end
	if not progressionRouteUnlocked(data.Progression, lastPage) then lastPage = "Play" end
	if needsWorldCupOnboarding then
		lastPage="Club"
	end
	ensurePage(lastPage)
	navigation:Navigate(lastPage)
	self:_bindDataUpdates()
	NotificationService.Start(function(payload) self:_showNotification(payload) end)

	self:_bindResponsive()
	local function maybeShowTutorial()
		self:_showNewcomerTutorialIfNeeded()
	end
	if needsWorldCupOnboarding then
		LoadingScreen.complete(loading, function()
			task.spawn(function()MatchSetupService:ReportPlayability("FirstMenuVisible",{route="ClubFoundation"})end)
			local onboarding = OnboardingController.new(root, self.Flow, data.Progression)
			self.Onboarding = onboarding
			onboarding:Start(function()
				Players.LocalPlayer:SetAttribute("VTRClubFoundationActive", nil)
				Players.LocalPlayer:SetAttribute("VTRDailyLoginSuppressed", nil)
				setOnboardingChromeVisible(true)
				-- The Club page is created behind the onboarding overlay and therefore
				-- still contains the empty, pre-foundation campaign snapshot. Rebuild it
				-- after completion so its initial state request sees the saved club.
				if navigation.Pages.Club then
					self:_replacePage("Club")
				else
					ensurePage("Club")
				end
				navigation:Navigate("Club")
				UIStateService:SetLastPage("Club")
			end)
		end)
	else
		LoadingScreen.complete(loading, function()
			task.spawn(function()MatchSetupService:GetWorldCup()end)
			task.spawn(function()
				MatchSetupService:ReportPlayability("FirstMenuVisible",{route=tostring(navigation.Current or"Play")})
				local joinData=Players.LocalPlayer:GetJoinData()
				if type(joinData.TeleportData)=="table"then MatchSetupService:ReportPlayability("DestinationJoined",{route=tostring(navigation.Current or"Play")})end
			end)
			task.delay(0.35, maybeShowTutorial)
		end)
	end
end

function UIController:_showNewcomerTutorialIfNeeded(force: boolean?)
	if self.TutorialShowing then return end
	local settings = self.Data and self.Data.UIState and self.Data.UIState.Settings or {}
	local initialStep = math.max(1, math.floor(tonumber(settings.TutorialStep) or 1))
	if force == true and settings.TutorialComplete == true then
		initialStep = 1
		if self.Data and self.Data.UIState and self.Data.UIState.Settings then
			self.Data.UIState.Settings.TutorialComplete = false
			self.Data.UIState.Settings.TutorialStep = 1
			self.Data.UIState.Settings.TutorialDevice = ""
		end
		UIStateService:SetTutorialProgress(1, "", false)
	end
	if force ~= true then
		local isNew = Players.LocalPlayer:GetAttribute("VTRNewProfile") == true
		local onboardingComplete = self.Data and self.Data.Progression and self.Data.Progression.Onboarding and self.Data.Progression.Onboarding.Complete == true
		local tutorialStarted = initialStep > 1 or tostring(settings.TutorialDevice or "") ~= ""
		if settings.TutorialComplete == true or not onboardingComplete or (not isNew and not tutorialStarted) then
			return
		end
	end
	local function persistTutorial(step: number, device: string, complete: boolean)
		local savedStep = complete and 1 or math.max(1, math.floor(tonumber(step) or 1))
		if self.Data and self.Data.UIState and self.Data.UIState.Settings then
			self.Data.UIState.Settings.TutorialComplete = complete
			self.Data.UIState.Settings.TutorialStep = savedStep
			self.Data.UIState.Settings.TutorialDevice = tostring(device or "")
		end
		UIStateService:SetTutorialProgress(savedStep, tostring(device or ""), complete)
	end
	self.TutorialShowing = true
	NewcomerTutorialOverlay.show(self.Root, {
		InitialStep = initialStep,
		GetCurrentPage = function()
			return self.Navigation and self.Navigation.Current or nil
		end,
		GetTarget = function(id: string)
			local item = self.Navigation and self.Navigation.Items and self.Navigation.Items[id]
			return item and item.Instance or nil
		end,
		Navigate = function(id: string)
			if self.Context and self.Context.Navigate then
				self.Context.Navigate(id)
			end
		end,
		OnStep = function(step: number, device: string)
			persistTutorial(step, device, false)
		end,
		OnClose = function(step: number, device: string)
			self.TutorialShowing = false
			persistTutorial(step, device, false)
		end,
		OnComplete = function()
			self.TutorialShowing = false
			persistTutorial(1, "", true)
		end,
	})
end

function UIController:_replacePage(id: string)
	if not self.Navigation or not self.Navigation.Pages[id] then return end
	self.PageReplaceTokens = self.PageReplaceTokens or {}
	self.PageReplaceTokens[id] = (self.PageReplaceTokens[id] or 0) + 1
	local token = self.PageReplaceTokens[id]
	local oldPage = self.Navigation.Pages[id]
	if oldPage then
		local scroll = oldPage:FindFirstChildWhichIsA("ScrollingFrame", true)
		if scroll then self.Navigation.ScrollPositions[id] = scroll.CanvasPosition end
		local cleanup = oldPage:FindFirstChild("Cleanup")
		if cleanup and cleanup:IsA("BindableEvent") then cleanup:Fire() end
		oldPage.Visible = false
		oldPage.Active = false
		oldPage:Destroy()
	end
	self.Navigation.Pages[id] = nil
	self.Navigation.RestingPositions[id] = nil
	for _, child in self.Content:GetChildren() do
		if child:IsA("GuiObject") and child.Name == id then
			local cleanup = child:FindFirstChild("Cleanup")
			if cleanup and cleanup:IsA("BindableEvent") then cleanup:Fire() end
			child.Visible = false
			child.Active = false
			child:Destroy()
		end
	end
	local newPage = PageModules[id].new(self.Context)
	if self.PageReplaceTokens[id] ~= token then
		newPage:Destroy()
		return
	end
	newPage.Parent = self.Content
	self.Navigation:RegisterPage(id, newPage)
	if self.Navigation.Current == id then
		newPage.Visible = true
		newPage.Active = true
		local scroll = newPage:FindFirstChildWhichIsA("ScrollingFrame", true)
		local saved = self.Navigation.ScrollPositions[id]
		if scroll and saved then scroll.CanvasPosition = saved end
		local refreshed = newPage:FindFirstChild("Refreshed")
		if refreshed and refreshed:IsA("BindableEvent") then refreshed:Fire() end
	end
	if self.Navigation and self.Navigation.SyncPageVisibility then
		self.Navigation:SyncPageVisibility()
	end
end

function UIController:_syncProgressionNavigation()
	if not self.Navigation then return end
	local order = {}
	local localPlayer = Players.LocalPlayer
	local careerVisible = ownerRouteVisible(localPlayer)
	local keepCareerVisible = self.Navigation.Current == "Career" and careerVisible
	for _, navData in Config.Navigation do
		local item = self.Navigation.Items[navData.Id]
		local unlocked = not HiddenNavigation[navData.Id] and (navData.Id ~= "Career" or careerVisible)
		if item and item.Instance then
			item.Instance.Visible = unlocked
			item.Instance.Selectable = unlocked
		end
		if unlocked then table.insert(order, navData.Id) end
	end
	self.Navigation:FinalizeSelectionOrder(order)
	if keepCareerVisible then return end
	if self.Navigation.Current == "Career" and not careerVisible then
		if self.EnsurePage then self.EnsurePage("Play") end
		self.Navigation:Navigate("Play")
		UIStateService:SetLastPage("Play")
	elseif self.Navigation.Current and not progressionRouteUnlocked(self.Data and self.Data.Progression, self.Navigation.Current) then
		if self.EnsurePage then self.EnsurePage("Play") end
		self.Navigation:Navigate("Play")
		UIStateService:SetLastPage("Play")
	end
end

function UIController:_setSquadIncomplete(incomplete:boolean)
	local item=self.Navigation and self.Navigation.Items and self.Navigation.Items.UltimateTeam
	if item and item.SetWarning then item:SetWarning(incomplete==true)end
end

function UIController:_publishPageUpdate(id: string, serviceName: string, previous: any, value: any)
	local page = self.Navigation and self.Navigation.Pages and self.Navigation.Pages[id]
	if not page then return end
	local updated = page:FindFirstChild("Updated")
	if updated and updated:IsA("BindableEvent") then
		updated:Fire({ServiceName = serviceName, PreviousValue = previous, NewValue = value})
	end
	local refreshed = page:FindFirstChild("Refreshed")
	if page.Visible and refreshed and refreshed:IsA("BindableEvent") then refreshed:Fire() end
end

function UIController:_bindDataUpdates()
	PlayerProfileService:Observe(function(value)
		local previous = self.Data.Profile
		self.Data.Profile = value
		self.ProfileName.Text = string.upper(value.Username)
		self:_publishPageUpdate("Dynasty", "Profile", previous, value)
	end)
	CurrencyService:Observe(function(value)
		local previous = self.Data.Currency
		self.Data.Currency = value
		CurrencyBar.update(self.Currency, {
			{ Icon = "C", IconImage = COINS_ICON, Value = value.Coins },
			{ Icon = "VP", Value = value.VoltraPoints or 0 },
		})
		self:_publishPageUpdate("Store", "Currency", previous, value)
	end)
	SeasonProgressService:Observe(function(value)
		local previous = self.Data.Season
		self.Data.Season = value
		self:_updateSeasonCard(value)
		self:_publishPageUpdate("Dynasty", "Season", previous, value)
	end)
	RankedService:Observe(function(value)
		local previous = self.Data.Ranked
		self.Data.Ranked = value
		self:_publishPageUpdate("Dynasty", "Ranked", previous, value)
		self:_publishPageUpdate("Ranked", "Ranked", previous, value)
	end)
	ObjectiveService:Observe(function(value)
		local previous = self.Data.Objectives
		self.Data.Objectives = value
		self:_publishPageUpdate("Dynasty", "Objectives", previous, value)
	end)
	FixtureService:Observe(function(value)
		local previous = self.Data.Fixtures
		self.Data.Fixtures = value
		self:_publishPageUpdate("Dynasty", "Fixtures", previous, value)
	end)
	UIStateService:Observe(function(value)
		local previous = self.Data.UIState
		self.Data.UIState = value
		SettingsRuntimeService.Apply(value.Settings)
		self:_publishPageUpdate("Inventory", "UIState", previous, value)
		self:_publishPageUpdate("Settings", "UIState", previous, value)
		self:_publishPageUpdate("Store", "UIState", previous, value)
	end)
	ProgressionService:Observe(function(value)
		local previous = self.Data.Progression
		self.Data.Progression = value
		self:_syncProgressionNavigation()
		for _, id in {"UltimateTeam","Dynasty","Campaign","Ranked","Store","Settings","Play"} do self:_publishPageUpdate(id, "Progression", previous, value) end
	end)
end

function UIController:_createSeasonCard(seasonData: any): Frame
	local panel = Instance.new("Frame")
	panel.Name = "SeasonProgress"
	panel.BackgroundColor3 = Theme.Colors.Graphite
	panel.BorderSizePixel = 0
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, Theme.Radius.Large)
	corner.Parent = panel
	local stroke = Instance.new("UIStroke")
	stroke.Color = Theme.Colors.Border
	stroke.Parent = panel
	local tag = label(seasonData.Name, 9, Theme.Colors.Electric, Theme.Fonts.Strong)
	tag.Name = "SeasonName"
	tag.Position = UDim2.fromOffset(14, 10)
	tag.Size = UDim2.new(1, -28, 0, 20)
	tag.Parent = panel
	local level = label("LVL " .. seasonData.Level, 19, Theme.Colors.White, Theme.Fonts.Display)
	level.Name = "SeasonLevel"
	level.Position = UDim2.fromOffset(14, 31)
	level.Size = UDim2.new(1, -28, 0, 25)
	level.Parent = panel
	task.defer(function() if level.Parent then AnimatedNumber.play(level, seasonData.Level, { Prefix = "LVL " }) end end)
	local progress = ProgressBar.new(seasonData.XP / seasonData.RequiredXP)
	progress.Name = "SeasonXPProgress"
	progress.Position = UDim2.fromOffset(14, 67)
	progress.Size = UDim2.new(1, -28, 0, 5)
	progress.Parent = panel
	local xp = label(formatNumber(seasonData.XP) .. " / " .. formatNumber(seasonData.RequiredXP) .. " XP", 8, Theme.Colors.Muted, Theme.Fonts.Body)
	xp.Name = "SeasonXP"
	xp.Position = UDim2.fromOffset(14, 77)
	xp.Size = UDim2.new(1, -28, 0, 18)
	xp.Parent = panel
	task.defer(function()
		if xp.Parent then AnimatedNumber.play(xp, seasonData.XP, { Suffix = " / " .. formatNumber(seasonData.RequiredXP) .. " XP" }) end
	end)
	return panel
end

function UIController:_updateSeasonCard(seasonData: any)
	local panel = self.SeasonCard
	if not panel then return end
	local name = panel:FindFirstChild("SeasonName")
	if name and name:IsA("TextLabel") then name.Text = tostring(seasonData.Name) end
	local level = panel:FindFirstChild("SeasonLevel")
	if level and level:IsA("TextLabel") then AnimatedNumber.play(level, seasonData.Level, {Prefix = "LVL ", Duration = Theme.Animation.Standard}) end
	local progress = panel:FindFirstChild("SeasonXPProgress")
	if progress and progress:IsA("Frame") then ProgressBar.set(progress, seasonData.XP / seasonData.RequiredXP, true) end
	local xp = panel:FindFirstChild("SeasonXP")
	if xp and xp:IsA("TextLabel") then
		AnimatedNumber.play(xp, seasonData.XP, {Suffix = " / " .. formatNumber(seasonData.RequiredXP) .. " XP", Duration = Theme.Animation.Standard})
	end
end

function UIController:_showNotification(payload: any)
	local visible={};for _,child in self.NotificationStack:GetChildren()do if child:IsA("GuiObject")and child.Name=="Notification"then table.insert(visible,child)end end;table.sort(visible,function(a,b)return a.LayoutOrder<b.LayoutOrder end);while#visible>=3 do local oldest=table.remove(visible,1);local dismiss=oldest:FindFirstChild("Dismiss");if dismiss and dismiss:IsA("BindableEvent")then dismiss:Fire()else oldest:Destroy()end end
	local kind = tostring(payload.Kind or "Info")
	local accent = (kind == "Error" and Theme.Colors.Danger) or (kind == "Warning" and Theme.Colors.Warning) or Theme.Colors.Electric
	local baseZ = 900
	local toast = Instance.new("Frame")
	toast.Name = "Notification"
	toast.BackgroundColor3 = Color3.fromRGB(4, 6, 8)
	toast.BackgroundTransparency = 0.03
	toast.BorderSizePixel = 0
	toast.Size = UDim2.fromOffset(332, 92)
	toast.ZIndex = baseZ
	self.ToastSerial=(self.ToastSerial or 0)+1;toast.LayoutOrder=self.ToastSerial
	toast.Parent = self.NotificationStack
	local toastScale = Instance.new("UIScale")
	toastScale.Scale = UIMotionService.IsReduced() and 1 or 0.97
	toastScale.Parent = toast
	local dismissEvent = Instance.new("BindableEvent")
	dismissEvent.Name = "Dismiss"
	dismissEvent.Parent = toast
	local closing = false
	local timer: Frame? = nil
	local function dismissToast()
		if closing or not toast.Parent then return end
		closing = true
		if timer then UIMotionService.Cancel(timer, "lifetime") end
		UIMotionService.Tween(toastScale, "exit", {Scale = UIMotionService.IsReduced() and 1 or 0.97}, "Exit")
		UIMotionService.Tween(toast, "exit", {BackgroundTransparency = 1}, "Exit", function()
			if toast.Parent then toast:Destroy() end
		end)
	end
	dismissEvent.Event:Connect(dismissToast)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, Theme.Radius.Large)
	corner.Parent = toast
	local gradient = Instance.new("UIGradient")
	gradient.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(20, 26, 20)),
		ColorSequenceKeypoint.new(0.66, Color3.fromRGB(8, 11, 12)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(2, 3, 4)),
	})
	gradient.Rotation = 18
	gradient.Parent = toast
	local stroke = Instance.new("UIStroke")
	stroke.Color = accent
	stroke.Transparency = 0.08
	stroke.Thickness = 1.25
	stroke.Parent = toast
	local rail = Instance.new("Frame")
	rail.Name = "AccentRail"
	rail.BackgroundColor3 = accent
	rail.BorderSizePixel = 0
	rail.Position = UDim2.fromOffset(0, 0)
	rail.Size = UDim2.new(0, 5, 1, 0)
	rail.ZIndex = baseZ + 1
	rail.Parent = toast
	local railCorner = Instance.new("UICorner")
	railCorner.CornerRadius = UDim.new(0, Theme.Radius.Large)
	railCorner.Parent = rail
	local icon = label(kind == "Error" and "!" or kind == "Warning" and "!" or kind == "Reward" and "+" or "i", 15, kind == "Reward" and Theme.Colors.Black or Theme.Colors.White, Theme.Fonts.Strong)
	icon.BackgroundColor3 = accent
	icon.BackgroundTransparency = kind == "Reward" and 0 or 0.12
	icon.Position = UDim2.fromOffset(17, 15)
	icon.Size = UDim2.fromOffset(28, 28)
	icon.TextXAlignment = Enum.TextXAlignment.Center
	icon.TextYAlignment = Enum.TextYAlignment.Center
	icon.ZIndex = baseZ + 4
	icon.Parent = toast
	local iconCorner = Instance.new("UICorner")
	iconCorner.CornerRadius = UDim.new(0, 8)
	iconCorner.Parent = icon
	local textPlate = Instance.new("Frame")
	textPlate.Name = "TextPlate"
	textPlate.BackgroundColor3 = Color3.fromHex("05070D")
	textPlate.BackgroundTransparency = 0
	textPlate.BorderSizePixel = 0
	textPlate.Position = UDim2.fromOffset(52, 10)
	textPlate.Size = UDim2.new(1, -62, 0, 66)
	textPlate.ZIndex = baseZ + 2
	textPlate.Parent = toast
	local textPlateCorner = Instance.new("UICorner")
	textPlateCorner.CornerRadius = UDim.new(0, 9)
	textPlateCorner.Parent = textPlate
	local title = label(string.upper(payload.Title), 13, Color3.new(1, 1, 1), Theme.Fonts.Display)
	title.Position = UDim2.fromOffset(60, 14)
	title.Size = UDim2.new(1, -78, 0, 24)
	title.TextTransparency = 0
	title.TextStrokeColor3 = Color3.new(0, 0, 0)
	title.TextStrokeTransparency = 0
	title.ZIndex = baseZ + 20
	title.Parent = toast
	local message = label(payload.Message, 12, Color3.new(1, 1, 1), Theme.Fonts.Strong)
	message.Position = UDim2.fromOffset(60, 41)
	message.Size = UDim2.new(1, -78, 0, 30)
	message.TextWrapped = true
	message.TextTransparency = 0
	message.TextStrokeColor3 = Color3.new(0, 0, 0)
	message.TextStrokeTransparency = 0.08
	message.ZIndex = baseZ + 20
	message.Parent = toast
	timer = Instance.new("Frame")
	timer.Name = "LifeBar"
	timer.BackgroundColor3 = accent
	timer.BorderSizePixel = 0
	timer.Position = UDim2.new(0, 56, 1, -10)
	timer.Size = UDim2.new(1, -74, 0, 2)
	timer.ZIndex = baseZ + 4
	timer.Parent = toast
	UIMotionService.Tween(toastScale, "entrance", {Scale = 1}, "Page")
	UIMotionService.Tween(timer, "lifetime", {Size = UDim2.new(0, 0, 0, 2)}, TweenInfo.new(4, Enum.EasingStyle.Linear))
	task.delay(4, function()
		dismissToast()
	end)
end

function UIController:_bindResponsive()
	ResponsiveLayoutService.Bind(self.Root, function(profile)
		local scaleValue = DeviceScaleService.GetScale()
		self.Scale.Scale = scaleValue
		self.Root.Size = UDim2.fromScale(1 / scaleValue, 1 / scaleValue)
		self.Root:SetAttribute("VTRScale", scaleValue)
		self.Root:SetAttribute("VTRCompact", profile.NavigationMode ~= "Sidebar")
		self.Root:SetAttribute("VTRLogicalWidth", profile.Viewport.X / scaleValue)
		self.Root:SetAttribute("VTRLogicalHeight", profile.Viewport.Y / scaleValue)
		local sidebarWidth = profile.SidebarWidth
		local topbarHeight = profile.TopbarHeight
		local bottomHeight = profile.BottomNavigationHeight
		local mode = profile.NavigationMode
		local compactDock = mode == "Dock" or mode == "Rail"
		self.NavigationMode = mode
		local navigationHidden = self.Sidebar:GetAttribute("VTRHiddenForMatch") == true or Players.LocalPlayer:GetAttribute("VTRInMatch") == true
		self.BottomNavigation.Visible = not navigationHidden and self.BottomNavigation:GetAttribute("VTRHiddenForWorldCupOnboarding") ~= true and mode == "Bottom"
		self.Sidebar.Visible = not navigationHidden and self.Sidebar:GetAttribute("VTRHiddenForWorldCupOnboarding") ~= true and mode ~= "Bottom"
		self.Sidebar.Size = UDim2.new(0, sidebarWidth, 1, 0)
		self.Topbar.Position = UDim2.fromOffset(sidebarWidth, 0)
		self.Topbar.Size = UDim2.new(1, -sidebarWidth, 0, topbarHeight)
		self.Content.Position = UDim2.fromOffset(sidebarWidth, topbarHeight)
		self.Content.Size = UDim2.new(1, -sidebarWidth, 1, -(topbarHeight + bottomHeight))
		self.BottomNavigation.Position = UDim2.new(0, 0, 1, -bottomHeight)
		self.BottomNavigation.Size = UDim2.new(1, 0, 0, bottomHeight)
		local navParent = mode == "Bottom" and self.BottomNavigation or self.Sidebar
		if self.NavHolder.Parent ~= navParent then self.NavHolder.Parent = navParent end
		if self.NavLayout then
			self.NavLayout.FillDirection = mode == "Bottom" and Enum.FillDirection.Horizontal or Enum.FillDirection.Vertical
			self.NavLayout.HorizontalAlignment = mode == "Bottom" and Enum.HorizontalAlignment.Center or Enum.HorizontalAlignment.Center
			self.NavLayout.VerticalAlignment = mode == "Bottom" and Enum.VerticalAlignment.Center or Enum.VerticalAlignment.Top
			self.NavLayout.Padding = UDim.new(0, mode == "Bottom" and 4 or 5)
		end
		if mode == "Bottom" then
			if self.Logo.Parent ~= self.Topbar then self.Logo.Parent = self.Topbar end
			self.Logo.Position = UDim2.fromOffset(28, math.max(8, (topbarHeight - 50) * .5))
			self.Logo.Size = UDim2.fromOffset(190, 50)
			if self.Breadcrumb then self.Breadcrumb.Visible = false end
			self.BottomNavigation.BackgroundTransparency = .18
			local musicReserve = profile.UsableSize.X >= 980 and 220 or 74
			self.NavHolder.Position = UDim2.fromOffset(profile.SafeLeft, 7)
			self.NavHolder.Size = UDim2.new(1, -(profile.SafeLeft + profile.SafeRight + musicReserve), 1, -(12 + profile.SafeBottom))
			self.NavHolder.ScrollingDirection = Enum.ScrollingDirection.X
			self.NavHolder.AutomaticCanvasSize = Enum.AutomaticSize.X
			self.NavHolder.CanvasSize = UDim2.new()
			self.NavHolder.ScrollBarThickness = 0
		else
			if self.Logo.Parent ~= self.Sidebar then self.Logo.Parent = self.Sidebar end
			if self.Breadcrumb then self.Breadcrumb.Visible = true end
			local logoTop = 14 + profile.SafeTop / scaleValue
			local navTop = compactDock and logoTop + 58 or logoTop + 68
			self.Logo.Position = UDim2.fromOffset(compactDock and math.max(12, (sidebarWidth - 42) * .5) or 24, logoTop)
			self.Logo.Size = compactDock and UDim2.fromOffset(42, 48) or UDim2.new(1, -48, 0, 60)
			self.NavHolder.Position = UDim2.fromOffset(compactDock and 8 or 14, navTop)
			self.NavHolder.Size = UDim2.new(1, compactDock and -16 or -28, 1, -(navTop + (compactDock and 26 or 250)))
			self.NavHolder.ScrollingDirection = Enum.ScrollingDirection.Y
			self.NavHolder.AutomaticCanvasSize = Enum.AutomaticSize.Y
			self.NavHolder.ScrollBarThickness = 0
		end
		for _, child in ipairs(self.Logo:GetChildren()) do
			if child:IsA("TextLabel") then child.Visible = mode == "Sidebar" or mode == "Bottom" end
		end
		if self.SeasonCard then
			self.SeasonCard.Visible = mode == "Sidebar"
			self.SeasonCard.Position = UDim2.new(0, 14, 1, -238)
			self.SeasonCard.Size = UDim2.new(1, -28, 0, 106)
		end
		if self.NotificationStack then
			local toastWidth = math.min(340, math.max(260, profile.UsableSize.X - 28))
			self.NotificationStack.Position = UDim2.new(1, -(14 + profile.SafeRight), 0, topbarHeight + 12)
			self.NotificationStack.Size = UDim2.fromOffset(toastWidth, math.min(460, math.max(240, profile.UsableSize.Y - topbarHeight - bottomHeight - 24)))
		end
		if self.CommandTicker then
			self.CommandTicker.Visible = not profile.IsNarrow
			self.CommandTicker.Size = profile.UsableSize.X >= 1500 and UDim2.new(.38, 0, 0, 28) or UDim2.new(.29, 0, 0, 28)
		end
		self.Currency.Visible = true
		if self.Currency then
			self.Currency.AnchorPoint = mode == "Bottom" and Vector2.new(.5, .5) or Vector2.new(1, .5)
			self.Currency.Position = mode == "Bottom" and UDim2.new(.5, 0, 0.5, 0) or compactDock and UDim2.new(1, -118, 0.5, 0) or UDim2.new(1, -132, 0.5, 0)
		end
		if self.Profile then
			self.Profile.Visible = true
			self.Profile.Position = UDim2.new(1, -116, 0, math.max(10, (topbarHeight - 44) * .5))
		end
		if self.SettingsButton then
			self.SettingsButton.Position = mode == "Bottom" and UDim2.new(1, -136, 0.5, 0) or compactDock and UDim2.new(1, -232, 0.5, 0) or UDim2.new(1, -238, 0.5, 0)
		end
		if self.ProfileName then self.ProfileName.Visible = mode == "Sidebar" or mode == "Bottom" end
		for _, item in pairs(self.Navigation and self.Navigation.Items or {}) do
			if item.SetMode then item:SetMode(mode) end
			local button = item.Instance
			if button and mode == "Bottom" then
				local musicReserve = profile.UsableSize.X >= 980 and 220 or 74
				button.Size = UDim2.fromOffset(math.clamp(math.floor((profile.UsableSize.X - (64 + musicReserve)) / 5), 102, 184), math.max(50, bottomHeight - 18 - profile.SafeBottom))
			end
		end
	end)
end

return UIController

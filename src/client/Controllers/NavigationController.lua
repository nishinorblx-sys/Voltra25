--!strict

local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Theme = require(ReplicatedStorage.VTR.Shared.Theme)
local UIMotionService = require(script.Parent.Parent.Services.UIMotionService)
local WorkspaceTransition = require(script.Parent.Parent.Components.WorkspaceTransition)

local NavigationController = {}
NavigationController.__index = NavigationController

local DISPLAY_NAMES = {
	UltimateTeam = "SQUAD",
	WorldCup = "GLOBAL NATIONS CUP",
	Dynasty = "CLUB",
	Campaign = "CLUB LEAGUE",
	Club = "CLUB",
	Compete = "COMPETE",
}

local function event(page: Instance, name: string): BindableEvent
	local current = page:FindFirstChild(name)
	if current and current:IsA("BindableEvent") then return current end
	local created = Instance.new("BindableEvent")
	created.Name = name
	created.Parent = page
	return created
end

local function setInteractive(page: GuiObject, enabled: boolean)
	page.Active = enabled
	pcall(function() page.Interactable = enabled end)
end

local function scrollFor(page: GuiObject): ScrollingFrame?
	local direct = page:FindFirstChild("Scroll")
	if direct and direct:IsA("ScrollingFrame") then return direct end
	return page:FindFirstChildWhichIsA("ScrollingFrame", true)
end

function NavigationController.new(breadcrumb: TextLabel)
	local self = setmetatable({}, NavigationController)
	self.Breadcrumb = breadcrumb
	self.Pages = {}
	self.Items = {}
	self.Current = nil
	self.TransitionId = 0
	self.ScrollPositions = {}
	self.RestingPositions = {}
	self.FirstShown = {}
	self.BusyUntil = 0
	self.PendingTarget = nil
	return self
end

function NavigationController:RegisterPage(id: string, page: GuiObject)
	local old = self.Pages[id]
	if old and old ~= page then
		event(old, "Cleanup"):Fire()
		old:SetAttribute("VTRDestroyedEventFired", true)
		event(old, "Destroyed"):Fire()
		old:Destroy()
	end
	for _, name in {"Mounted", "FirstShown", "Shown", "Hidden", "Refreshed", "Updated", "Cleanup", "Destroyed"} do event(page, name) end
	page.Visible = false
	setInteractive(page, false)
	self.Pages[id] = page
	self.RestingPositions[id] = page.Position
	page.Destroying:Once(function()
		if page:GetAttribute("VTRDestroyedEventFired") == true then return end
		page:SetAttribute("VTRDestroyedEventFired", true)
		local destroyed = page:FindFirstChild("Destroyed")
		if destroyed and destroyed:IsA("BindableEvent") then destroyed:Fire() end
	end)
	event(page, "Mounted"):Fire()
end

function NavigationController:RegisterItem(id: string, item: any)
	self.Items[id] = item
end

function NavigationController:HidePage(id: string)
	local page = self.Pages[id]
	if not page then return end
	local scroll = scrollFor(page)
	if scroll then self.ScrollPositions[id] = scroll.CanvasPosition end
	UIMotionService.CancelTree(page)
	local wasVisible = page.Visible
	page.Visible = false
	setInteractive(page, false)
	if wasVisible then event(page, "Hidden"):Fire() end
	if page:GetAttribute("VTRPageCleanup") == true then event(page, "Cleanup"):Fire() end
end

function NavigationController:EnforceCurrent()
	for pageId, page in self.Pages do
		local active = pageId == self.Current
		page.Visible = active
		setInteractive(page, active)
	end
end

function NavigationController:FinalizeSelectionOrder(order: {string})
	for index, id in order do
		local current = self.Items[id]
		local previous = self.Items[order[index - 1] or order[#order]]
		local following = self.Items[order[index + 1] or order[1]]
		if current and previous and following then
			current.Instance.NextSelectionUp = previous.Instance
			current.Instance.NextSelectionDown = following.Instance
			current.Instance.NextSelectionLeft = previous.Instance
			current.Instance.NextSelectionRight = following.Instance
		end
	end
	GuiService.AutoSelectGuiEnabled = true
end

function NavigationController:_direction(fromId: string?, toId: string): number
	local from = fromId and self.Items[fromId]
	local destination = self.Items[toId]
	local fromOrder = from and tonumber(from.Instance.LayoutOrder) or 0
	local toOrder = destination and tonumber(destination.Instance.LayoutOrder) or fromOrder
	return toOrder >= fromOrder and 1 or -1
end

function NavigationController:_breadcrumb(id: string, direction: number)
	local displayName = DISPLAY_NAMES[id] or string.upper(id:gsub("(%l)(%u)", "%1 %2"))
	self.Breadcrumb.Text = "VTR X  /  " .. displayName
	if UIMotionService.IsReduced() then return end
	local resting = self.Breadcrumb.Position
	self.Breadcrumb.Position = resting + UDim2.fromOffset(direction * 8, 0)
	UIMotionService.Tween(self.Breadcrumb, "breadcrumb", {Position = resting}, "Micro")
end

function NavigationController:Navigate(id: string)
	local incoming = self.Pages[id]
	if not incoming then return end
	if id == self.Current then
		self:EnforceCurrent()
		return
	end
	if os.clock() < (tonumber(self.BusyUntil) or 0) and id == self.PendingTarget then return end
	self.TransitionId += 1
	local transitionId = self.TransitionId
	local outgoingId = self.Current
	local outgoing = outgoingId and self.Pages[outgoingId] or nil
	local direction = self:_direction(outgoingId, id)
	self.Current = id
	local routeRoot: Instance = incoming
	while routeRoot.Parent and routeRoot.Name ~= "Root" do routeRoot = routeRoot.Parent end
	routeRoot:SetAttribute("VTRActiveRoute", id)
	self.PendingTarget = id
	self.BusyUntil = os.clock() + math.max(Theme.Animation.Page, 0.28)
	for itemId, item in self.Items do item:SetActive(itemId == id) end
	self:_breadcrumb(id, direction)
	GuiService.SelectedObject = nil

	for pageId, page in self.Pages do
		if page ~= incoming and page ~= outgoing then self:HidePage(pageId) end
	end

	if outgoing then
		local scroll = scrollFor(outgoing)
		if scroll then self.ScrollPositions[outgoingId] = scroll.CanvasPosition end
		setInteractive(outgoing, false)
		local resting = self.RestingPositions[outgoingId] or outgoing.Position
		local target = WorkspaceTransition.Outgoing(outgoing, resting, direction)
		UIMotionService.Tween(outgoing, "workspace", {Position = target}, "Page", function()
			if transitionId ~= self.TransitionId or outgoing == self.Pages[self.Current] then return end
			outgoing.Position = resting
			self:HidePage(outgoingId)
		end)
	end

	local resting = self.RestingPositions[id] or incoming.Position
	WorkspaceTransition.Incoming(incoming, resting, direction)
	setInteractive(incoming, true)
	local saved = self.ScrollPositions[id]
	local incomingScroll = scrollFor(incoming)
	if incomingScroll and saved then incomingScroll.CanvasPosition = saved end
	WorkspaceTransition.Play(incoming, resting, function(completed)
		if not completed or transitionId ~= self.TransitionId or self.Current ~= id then return end
		self.BusyUntil = 0
		self.PendingTarget = nil
		setInteractive(incoming, true)
		if UserInputService.PreferredInput == Enum.PreferredInput.Gamepad then
			for _, descendant in incoming:GetDescendants() do
				if descendant:IsA("GuiButton") and descendant.Visible and descendant.Selectable and descendant.Active then
					GuiService.SelectedObject = descendant
					break
				end
			end
		end
		if not self.FirstShown[id] then
			self.FirstShown[id] = true
			local heading = incoming:FindFirstChild("Heading", true)
			if heading and heading:IsA("GuiObject") and heading:GetAttribute("VTRHeadingEntrance") == true then
				UIMotionService.Enter(heading, "Content", direction)
			end
			event(incoming, "FirstShown"):Fire()
		end
		event(incoming, "Shown"):Fire()
		for pageId, page in self.Pages do
			if page ~= incoming and page.Visible then self:HidePage(pageId) end
		end
	end)
end

function NavigationController:RefreshPage(id: string)
	local page = self.Pages[id]
	if page then event(page, "Refreshed"):Fire() end
end

function NavigationController:SyncPageVisibility()
	self:EnforceCurrent()
end

return NavigationController

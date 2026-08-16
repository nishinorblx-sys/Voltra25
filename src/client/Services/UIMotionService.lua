--!strict

local TweenService = game:GetService("TweenService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Theme = require(ReplicatedStorage.VTR.Shared.Theme)

local Service = {}

local registry = setmetatable({}, {__mode = "k"})
local cleanupConnections = setmetatable({}, {__mode = "k"})
local ancestryConnections = setmetatable({}, {__mode = "k"})
local tokens = setmetatable({}, {__mode = "k"})
local ambientStops = setmetatable({}, {__mode = "k"})
local activeTweens = setmetatable({}, {__mode = "k"})
local activeTweenCount = 0

local function publishActiveCount()
	workspace:SetAttribute("VTRActiveUITweens", activeTweenCount)
end

local presets = {
	Instant = {Duration = Theme.Animation.Instant, Style = Enum.EasingStyle.Linear, Direction = Enum.EasingDirection.Out},
	Reduced = {Duration = Theme.Animation.Reduced, Style = Enum.EasingStyle.Quad, Direction = Enum.EasingDirection.Out},
	Press = {Duration = Theme.Animation.Press, Style = Enum.EasingStyle.Quad, Direction = Enum.EasingDirection.Out},
	Hover = {Duration = Theme.Animation.Hover, Style = Enum.EasingStyle.Quart, Direction = Enum.EasingDirection.Out},
	Micro = {Duration = Theme.Animation.Micro, Style = Enum.EasingStyle.Quart, Direction = Enum.EasingDirection.Out},
	Standard = {Duration = Theme.Animation.Standard, Style = Enum.EasingStyle.Quart, Direction = Enum.EasingDirection.Out},
	Content = {Duration = Theme.Animation.Content, Style = Enum.EasingStyle.Quart, Direction = Enum.EasingDirection.Out},
	Page = {Duration = Theme.Animation.Page, Style = Enum.EasingStyle.Quart, Direction = Enum.EasingDirection.Out},
	Modal = {Duration = Theme.Animation.Modal, Style = Enum.EasingStyle.Quart, Direction = Enum.EasingDirection.Out},
	Exit = {Duration = Theme.Animation.Standard, Style = Enum.EasingStyle.Quad, Direction = Enum.EasingDirection.In},
	Emphasis = {Duration = Theme.Animation.Emphasis, Style = Enum.EasingStyle.Quart, Direction = Enum.EasingDirection.Out},
	Ambient = {Duration = Theme.Animation.Ambient, Style = Enum.EasingStyle.Sine, Direction = Enum.EasingDirection.InOut},
}

local function reduced(): boolean
	return workspace:GetAttribute("VTRReducedMotion") == true
end

local function visible(instance: Instance): boolean
	local current: Instance? = instance
	while current do
		if current:IsA("GuiObject") and not current.Visible then return false end
		if current:IsA("LayerCollector") and not current.Enabled then return false end
		current = current.Parent
	end
	return instance.Parent ~= nil
end

local function cancelEntry(instance: Instance, channel: string)
	local channels = registry[instance]
	local tween = channels and channels[channel]
	if tween then
		tween:Cancel()
		if activeTweens[tween] then
			activeTweens[tween] = nil
			activeTweenCount = math.max(0, activeTweenCount - 1)
			publishActiveCount()
		end
		channels[channel] = nil
	end
end

local function bindCleanup(instance: Instance)
	if cleanupConnections[instance] then return end
	cleanupConnections[instance] = instance.Destroying:Connect(function()
		Service.CancelAll(instance)
		local stops = ambientStops[instance]
		if stops then
			for _, stop in stops do stop() end
			ambientStops[instance] = nil
		end
		local connection = cleanupConnections[instance]
		if connection then connection:Disconnect() end
		cleanupConnections[instance] = nil
		local ancestryConnection = ancestryConnections[instance]
		if ancestryConnection then ancestryConnection:Disconnect() end
		ancestryConnections[instance] = nil
	end)
	ancestryConnections[instance] = instance.AncestryChanged:Connect(function(_, parent)
		if parent then return end
		Service.CancelAll(instance)
		local stops = ambientStops[instance]
		if stops then
			for _, stop in stops do stop() end
			ambientStops[instance] = nil
		end
	end)
end

local function tweenInfo(preset: any, overrideDuration: number?): TweenInfo
	if typeof(preset) == "TweenInfo" then return preset end
	local data = presets[tostring(preset or "Standard")] or presets.Standard
	local duration = overrideDuration or data.Duration
	if reduced() then duration = math.min(duration, Theme.Animation.Reduced) end
	return TweenInfo.new(duration, data.Style, data.Direction)
end

function Service.IsReduced(): boolean
	return reduced()
end

function Service.IsVisible(instance: Instance): boolean
	return visible(instance)
end

function Service.Cancel(instance: Instance, channel: string)
	cancelEntry(instance, channel)
end

function Service.CancelAll(instance: Instance)
	local channels = registry[instance]
	if channels then
		for channel in channels do cancelEntry(instance, channel) end
		registry[instance] = nil
	end
end

function Service.CancelTree(instance: Instance)
	Service.CancelAll(instance)
	local rootStops = ambientStops[instance]
	if rootStops then
		for _, stop in rootStops do stop() end
		ambientStops[instance] = nil
	end
	for _, descendant in instance:GetDescendants() do
		Service.CancelAll(descendant)
		local stops = ambientStops[descendant]
		if stops then
			for _, stop in stops do stop() end
			ambientStops[descendant] = nil
		end
	end
end

function Service.Tween(instance: Instance, channel: string, goals: {[string]: any}, preset: any?, callback: ((boolean) -> ())?, duration: number?): Tween?
	if not instance.Parent then
		if callback then callback(false) end
		return nil
	end
	bindCleanup(instance)
	cancelEntry(instance, channel)
	local info = tweenInfo(preset, duration)
	if info.Time <= 0 then
		for property, value in goals do pcall(function() (instance :: any)[property] = value end) end
		if callback then task.defer(callback, true) end
		return nil
	end
	if activeTweenCount >= Theme.Nexus.MaxConcurrentTweens then
		for property, value in goals do pcall(function() (instance :: any)[property] = value end) end
		if callback then task.defer(callback, true) end
		return nil
	end
	local channels = registry[instance]
	if not channels then
		channels = {}
		registry[instance] = channels
	end
	local tween = TweenService:Create(instance, info, goals)
	channels[channel] = tween
	activeTweens[tween] = true
	activeTweenCount += 1
	publishActiveCount()
	tween.Completed:Once(function(state)
		if activeTweens[tween] then
			activeTweens[tween] = nil
			activeTweenCount = math.max(0, activeTweenCount - 1)
			publishActiveCount()
		end
		local current = registry[instance]
		if current and current[channel] == tween then current[channel] = nil end
		if callback and instance.Parent then callback(state == Enum.PlaybackState.Completed) end
	end)
	tween:Play()
	return tween
end

function Service.NextToken(scope: Instance): number
	local nextValue = (tokens[scope] or 0) + 1
	tokens[scope] = nextValue
	return nextValue
end

function Service.IsLatest(scope: Instance, token: number): boolean
	return scope.Parent ~= nil and tokens[scope] == token
end

function Service.Enter(object: GuiObject, kind: string?, direction: number?, callback: ((boolean) -> ())?)
	local preset = kind or "Content"
	local offset = preset == "Page" and Theme.Animation.PageOffset or preset == "Modal" and Theme.Animation.ModalOffset or Theme.Animation.ContentOffset
	local resting = object.Position
	if not reduced() then object.Position = resting + UDim2.fromOffset((direction or 1) * offset, 0) end
	Service.Tween(object, "position", {Position = resting}, preset, callback)
end

function Service.Exit(object: GuiObject, direction: number?, callback: ((boolean) -> ())?)
	local target = object.Position
	if not reduced() then target += UDim2.fromOffset((direction or -1) * Theme.Animation.ContentOffset, 0) end
	Service.Tween(object, "position", {Position = target}, "Exit", callback)
end

function Service.SmoothScroll(scroll: ScrollingFrame, position: Vector2)
	Service.Tween(scroll, "scroll", {CanvasPosition = position}, "Content")
end

function Service.Stagger(objects: {GuiObject}, callback: (GuiObject, number) -> (), spacing: number?, cap: number?): number
	local token = Service.NextToken(objects[1] or workspace)
	local delayStep = spacing or 0.03
	local delayCap = cap or 0.21
	for index, object in objects do
		local delayTime = math.min((index - 1) * delayStep, delayCap)
		task.delay(reduced() and 0 or delayTime, function()
			if object.Parent then callback(object, token) end
		end)
	end
	return token
end

function Service.StartAmbient(instance: Instance, channel: string, run: ((() -> boolean) -> (() -> ())?)): () -> ()
	if reduced() or not visible(instance) then return function() end end
	bindCleanup(instance)
	local alive = true
	local cleanup: (() -> ())? = nil
	local stops = ambientStops[instance]
	if not stops then
		stops = {}
		ambientStops[instance] = stops
	end
	local function stop()
		if not alive then return end
		alive = false
		Service.Cancel(instance, channel)
		if cleanup then cleanup() end
	end
	table.insert(stops, stop)
	task.spawn(function()
		cleanup = run(function()
			return alive and instance.Parent ~= nil and visible(instance) and not reduced()
		end)
		if not alive and cleanup then cleanup() end
	end)
	return stop
end

workspace:GetAttributeChangedSignal("VTRReducedMotion"):Connect(function()
	if not reduced() then return end
	for instance, stops in ambientStops do
		if instance.Parent then
			for _, stop in stops do stop() end
		end
	end
end)

return Service

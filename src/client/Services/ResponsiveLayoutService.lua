--!strict
local GuiService = game:GetService("GuiService")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Service = {}

export type Profile = {
	Name: string,
	Viewport: Vector2,
	UsableSize: Vector2,
	SafeTop: number,
	SafeBottom: number,
	SafeLeft: number,
	SafeRight: number,
	Orientation: string,
	IsTouch: boolean,
	IsGamepad: boolean,
	IsNarrow: boolean,
	IsPortrait: boolean,
	NavigationMode: string,
	ContentPadding: number,
	TopbarHeight: number,
	BottomNavigationHeight: number,
	SidebarWidth: number,
	DensityScale: number,
	ColumnCount: number,
	MinTouchTarget: number,
}

local listeners: {[Instance]: {RBXScriptConnection}} = {}

local function viewport(): Vector2
	local camera = Workspace.CurrentCamera
	return camera and camera.ViewportSize or Vector2.new(1280, 720)
end

local function insetValues(): (number, number, number, number)
	local topLeft, bottomRight = GuiService:GetGuiInset()
	local top = math.max(0, topLeft.Y)
	local left = math.max(0, topLeft.X)
	local right = math.max(0, bottomRight.X)
	local bottom = math.max(0, bottomRight.Y)
	top = math.max(top, GuiService.TopbarInset.Height)
	return top, bottom, left, right
end

local function resolveProfile(size: Vector2, safeTop: number, safeBottom: number, safeLeft: number, safeRight: number, isTouch: boolean, isGamepad: boolean): Profile
	local usable = Vector2.new(math.max(1, size.X - safeLeft - safeRight), math.max(1, size.Y - safeTop - safeBottom))
	local portrait = usable.Y >= usable.X
	local phonePortrait = usable.X < 600 and portrait
	local phoneLandscape = usable.Y < 600 and usable.X > usable.Y
	local tablet = not phonePortrait and not phoneLandscape and usable.X < 1100
	local wide = usable.X >= 1440
	local name = if phonePortrait then "PhonePortrait" elseif phoneLandscape then "PhoneLandscape" elseif tablet and portrait then "TabletPortrait" elseif tablet then "TabletLandscape" elseif wide then "WideDesktop" else "Desktop"
	local navigationMode = if phonePortrait or phoneLandscape then "Bottom" elseif tablet then "Rail" else "Dock"
	local padding = if phonePortrait then 14 elseif phoneLandscape then 16 elseif tablet then 20 elseif wide then 34 else 28
	local topbar = if phonePortrait then 62 elseif phoneLandscape then 58 else 68
	local bottomNav = if navigationMode == "Bottom" then 76 + safeBottom else 0
	local sidebar = if navigationMode == "Dock" then 72 elseif navigationMode == "Rail" then 68 else 0
	local density = if phonePortrait then 0.9 elseif phoneLandscape then 0.92 elseif tablet then 0.96 elseif wide then 1.08 else 1
	local columns = if usable.X < 420 then 1 elseif usable.X < 760 then 2 elseif usable.X < 1100 then 3 elseif usable.X < 1500 then 4 else 5
	return {
		Name = name,
		Viewport = size,
		UsableSize = usable,
		SafeTop = safeTop,
		SafeBottom = safeBottom,
		SafeLeft = safeLeft,
		SafeRight = safeRight,
		Orientation = portrait and "Portrait" or "Landscape",
		IsTouch = isTouch,
		IsGamepad = isGamepad,
		IsNarrow = usable.X < 980,
		IsPortrait = portrait,
		NavigationMode = navigationMode,
		ContentPadding = padding,
		TopbarHeight = topbar,
		BottomNavigationHeight = bottomNav,
		SidebarWidth = sidebar,
		DensityScale = density,
		ColumnCount = columns,
		MinTouchTarget = phonePortrait and 44 or phoneLandscape and 42 or 36,
	}
end

function Service.ResolveProfile(size: Vector2, isTouch: boolean?, isGamepad: boolean?, safeInsets: any?): Profile
	local safe = type(safeInsets) == "table" and safeInsets or {}
	return resolveProfile(size, tonumber(safe.Top) or 0, tonumber(safe.Bottom) or 0, tonumber(safe.Left) or 0, tonumber(safe.Right) or 0, isTouch == true, isGamepad == true)
end

function Service.GetProfile(root: Instance?): Profile
	local size = viewport()
	local safeTop, safeBottom, safeLeft, safeRight = insetValues()
	return resolveProfile(size, safeTop, safeBottom, safeLeft, safeRight, UserInputService.TouchEnabled, UserInputService.GamepadEnabled)
end

function Service.ApplyAttributes(root: Instance, profile: Profile?)
	local p = profile or Service.GetProfile(root)
	root:SetAttribute("VTRResponsiveProfile", p.Name)
	root:SetAttribute("VTRNavigationMode", p.NavigationMode)
	root:SetAttribute("VTROrientation", p.Orientation)
	root:SetAttribute("VTRUsableWidth", p.UsableSize.X)
	root:SetAttribute("VTRUsableHeight", p.UsableSize.Y)
	root:SetAttribute("VTRContentPadding", p.ContentPadding)
	root:SetAttribute("VTRTopbarHeight", p.TopbarHeight)
	root:SetAttribute("VTRBottomNavigationHeight", p.BottomNavigationHeight)
	root:SetAttribute("VTRSidebarWidth", p.SidebarWidth)
	root:SetAttribute("VTRDensityScale", p.DensityScale)
	root:SetAttribute("VTRColumnCount", p.ColumnCount)
	root:SetAttribute("VTRMinTouchTarget", p.MinTouchTarget)
	root:SetAttribute("VTRSafeTop", p.SafeTop)
	root:SetAttribute("VTRSafeBottom", p.SafeBottom)
	root:SetAttribute("VTRSafeLeft", p.SafeLeft)
	root:SetAttribute("VTRSafeRight", p.SafeRight)
	root:SetAttribute("VTRNarrow", p.IsNarrow)
	root:SetAttribute("VTRPhonePortrait", p.Name == "PhonePortrait")
end

function Service.Bind(root: Instance, callback: (Profile) -> ()): () -> ()
	if listeners[root] then
		for _, connection in listeners[root] do connection:Disconnect() end
	end
	local connections: {RBXScriptConnection} = {}
	listeners[root] = connections
	local pending = false
	local function fire()
		if pending then return end
		pending = true
		task.defer(function()
			pending = false
			if not root.Parent then return end
			local profile = Service.GetProfile(root)
			Service.ApplyAttributes(root, profile)
			callback(profile)
		end)
	end
	local function bindCamera()
		local camera = Workspace.CurrentCamera
		if camera then table.insert(connections, camera:GetPropertyChangedSignal("ViewportSize"):Connect(fire)) end
		fire()
	end
	table.insert(connections, Workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(bindCamera))
	table.insert(connections, GuiService:GetPropertyChangedSignal("TopbarInset"):Connect(fire))
	root.Destroying:Connect(function()
		if listeners[root] == connections then listeners[root] = nil end
		for _, connection in connections do connection:Disconnect() end
	end)
	bindCamera()
	return function()
		if listeners[root] == connections then listeners[root] = nil end
		for _, connection in connections do connection:Disconnect() end
	end
end

function Service.BindToRootAttributes(instance: Instance, callback: (Profile) -> ()): () -> ()
	local root = instance
	while root.Parent and root.Name ~= "Root" do
		root = root.Parent
	end
	local dead = false
	local function profileFromAttributes(): Profile
		return Service.GetProfile(root)
	end
	local attrs = {"VTRResponsiveProfile", "VTRContentPadding", "VTRBottomNavigationHeight", "VTRUsableWidth", "VTRUsableHeight", "VTRNavigationMode"}
	local connections = {}
	for _, attr in attrs do
		table.insert(connections, root:GetAttributeChangedSignal(attr):Connect(function()
			if not dead then callback(profileFromAttributes()) end
		end))
	end
	task.defer(function()
		if not dead and instance.Parent then callback(profileFromAttributes()) end
	end)
	instance.Destroying:Connect(function()
		dead = true
		for _, connection in connections do connection:Disconnect() end
	end)
	return function()
		dead = true
		for _, connection in connections do connection:Disconnect() end
	end
end

function Service.Columns(width: number, minimum: number, maximum: number?): number
	local maxColumns = maximum or 6
	return math.clamp(math.floor((math.max(1, width) + 14) / math.max(1, minimum + 14)), 1, maxColumns)
end

function Service.ModalSize(root: Instance?, preferredWidth: number, preferredHeight: number): UDim2
	local p = Service.GetProfile(root)
	local width = math.min(preferredWidth, math.floor(p.UsableSize.X * .92))
	local height = math.min(preferredHeight, math.floor(p.UsableSize.Y * .9))
	return UDim2.fromOffset(math.max(280, width), math.max(220, height))
end

function Service.Audit(root: Instance?): {string}
	local issues = {}
	if not RunService:IsStudio() or not root or root:GetAttribute("VTRResponsiveAuditEnabled") ~= true then return issues end
	local p = Service.GetProfile(root)
	local safeMin = Vector2.new(p.SafeLeft, p.SafeTop)
	local safeMax = Vector2.new(p.Viewport.X - p.SafeRight, p.Viewport.Y - p.SafeBottom)
	for _, item in root:GetDescendants() do
		if item:IsA("GuiObject") and item.Visible and item.AbsoluteSize.X > 0 and item.AbsoluteSize.Y > 0 then
			local pos = item.AbsolutePosition
			local size = item.AbsoluteSize
			if item.Active or item.Selectable then
				if pos.X < safeMin.X - 1 or pos.Y < safeMin.Y - 1 or pos.X + size.X > safeMax.X + 1 or pos.Y + size.Y > safeMax.Y + 1 then
					table.insert(issues, string.format("%s %s outside safe area %dx%d", p.Name, item:GetFullName(), p.Viewport.X, p.Viewport.Y))
				end
				if size.X < 24 or size.Y < 24 then
					table.insert(issues, string.format("%s %s tiny interactive %dx%d", p.Name, item:GetFullName(), size.X, size.Y))
				end
			end
			if item:IsA("TextLabel") or item:IsA("TextButton") or item:IsA("TextBox") then
				local textObject = item :: TextLabel
				if textObject.TextWrapped ~= true and textObject.TextTruncate == Enum.TextTruncate.None and textObject.TextBounds.X > size.X + 2 then
					table.insert(issues, string.format("%s %s text overflow %.1f > %.1f", p.Name, item:GetFullName(), textObject.TextBounds.X, size.X))
				end
			end
		end
	end
	return issues
end

return Service

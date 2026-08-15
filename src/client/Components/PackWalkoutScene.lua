--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")

local Theme = require(ReplicatedStorage.VTR.Shared.Theme)
local CardVisualConfig = require(ReplicatedStorage.VTR.Shared.CardVisualConfig)
local PackOpeningConfig = require(ReplicatedStorage.VTR.Shared.PackOpeningConfig)
local WalkoutPresentationConfig = require(ReplicatedStorage.VTR.Shared.WalkoutPresentationConfig)
local WorldCupConfig = require(ReplicatedStorage.VTR.Shared.WorldCupConfig)
local Catalog = require(ReplicatedStorage.VTR.Shared.Catalog)
local CardSurface = require(script.Parent.CardSurface)
local WidePlayerCard = require(script.Parent.WidePlayerCard)
local Button = require(script.Parent.Button)
local AvatarPortraitGenerator = require(script.Parent.Parent.Services.AvatarPortraitGenerator)
local WalkoutMotionController = require(script.Parent.Parent.Gameplay.WalkoutMotionController)

local Scene = {}
Scene.__index = Scene
local CAMERA_BIND_PREFIX = "VTRPackWalkoutCamera_"

local function corner(parent: Instance, radius: number)
	local item = Instance.new("UICorner")
	item.CornerRadius = UDim.new(0, radius)
	item.Parent = parent
end

local function text(parent: Instance, name: string, value: string, position: UDim2, size: UDim2, textSize: number, color: Color3, font: Enum.Font, z: number): TextLabel
	local item = Instance.new("TextLabel")
	item.Name = name
	item.BackgroundTransparency = 1
	item.Position = position
	item.Size = size
	item.Text = value
	item.TextColor3 = color
	item.TextSize = textSize
	item.Font = font
	item.TextXAlignment = Enum.TextXAlignment.Left
	item.TextYAlignment = Enum.TextYAlignment.Center
	item.TextWrapped = true
	item.ZIndex = z
	item.Parent = parent
	return item
end

local function part(parent: Instance, name: string, size: Vector3, cframe: CFrame, color: Color3, material: Enum.Material, role: string?): Part
	local item = Instance.new("Part")
	item.Name = name
	item.Anchored = true
	item.CanCollide = false
	item.CastShadow = role == "Structural" or role == "Floor"
	item.Size = size
	item.CFrame = cframe
	item.Color = color
	item.Material = material
	item.TopSurface = Enum.SurfaceType.Smooth
	item.BottomSurface = Enum.SurfaceType.Smooth
	item.Parent = parent
	return item
end

local function structuralPart(parent: Instance, name: string, size: Vector3, cframe: CFrame, color: Color3, material: Enum.Material): Part
	return part(parent, name, size, cframe, color, material, "Structural")
end

local function floorPart(parent: Instance, name: string, size: Vector3, cframe: CFrame, color: Color3, material: Enum.Material): Part
	return part(parent, name, size, cframe, color, material, "Floor")
end

local function trimPart(parent: Instance, name: string, size: Vector3, cframe: CFrame, color: Color3, material: Enum.Material): Part
	return part(parent, name, size, cframe, color, material, "Trim")
end

local function rating(card: any): number
	return math.floor(tonumber(card and (card.Rating or card.overall or card.Overall)) or 0)
end

local function playerName(card: any): string
	return tostring(card and (card.Name or card.displayName or card.DisplayName) or "VTR PLAYER")
end

local function playerRarity(card: any): string
	return tostring(card and (card.Rarity or card.rarity) or "Starter")
end

local function playerType(card: any): string
	return tostring(card and (card.CardType or card.cardType or "Base") or "Base")
end

local function bright(color: Color3, alpha: number): Color3
	return color:Lerp(Color3.new(1, 1, 1), math.clamp(alpha, 0, 1))
end

local function luminance(color: Color3): number
	return color.R * 0.2126 + color.G * 0.7152 + color.B * 0.0722
end

local function constrainText(label: TextLabel, minimum: number, maximum: number)
	label.TextScaled = true
	local constraint = Instance.new("UITextSizeConstraint")
	constraint.MinTextSize = minimum
	constraint.MaxTextSize = maximum
	constraint.Parent = label
end

local function paletteColor(palette: any, key: string, fallback: Color3): Color3
	local value = palette and palette[key]
	if typeof(value) == "Color3" then return value end
	return fallback
end

local function cardColor(card: any, key: string, fallback: Color3): Color3
	local raw = card and (card[key] or card[string.lower(key)] or card["Club" .. key])
	if typeof(raw) == "Color3" then return raw end
	if type(raw) == "string" and #raw >= 6 then
		local ok, color = pcall(function() return Color3.fromHex(raw:gsub("#", "")) end)
		if ok then return color end
	end
	return fallback
end

local function currentCamera(): Camera
	local camera = workspace.CurrentCamera
	if not camera then
		camera = Instance.new("Camera")
		camera.Parent = workspace
		workspace.CurrentCamera = camera
	end
	return camera
end

local function lightingGet(property: string, fallback: any): any
	local ok, value = pcall(function() return (Lighting :: any)[property] end)
	return ok and value or fallback
end

local function lightingSet(property: string, value: any)
	pcall(function() (Lighting :: any)[property] = value end)
end

local function hideCharacter(character: Model?, hidden: { any }, tracked: { [Instance]: boolean })
	if not character then return end
	for _, descendant in character:GetDescendants() do
		if tracked[descendant] then continue end
		if descendant:IsA("BasePart") then
			tracked[descendant] = true
			table.insert(hidden, { Object = descendant, LocalTransparencyModifier = descendant.LocalTransparencyModifier })
			descendant.LocalTransparencyModifier = 1
		elseif descendant:IsA("Decal") or descendant:IsA("Texture") then
			tracked[descendant] = true
			table.insert(hidden, { Object = descendant, Transparency = descendant.Transparency })
			descendant.Transparency = 1
		end
	end
end

local function hideLobbyCharacters(): any
	local state = {
		Items = {},
		Connections = {},
		Tracked = {},
		Active = true,
	}
	local function hidePlayer(player: Player)
		hideCharacter(player.Character, state.Items, state.Tracked)
		table.insert(state.Connections, player.CharacterAdded:Connect(function(character)
			task.defer(function()
				if state.Active ~= true then return end
				hideCharacter(character, state.Items, state.Tracked)
			end)
		end))
	end
	for _, player in Players:GetPlayers() do
		hidePlayer(player)
	end
	table.insert(state.Connections, Players.PlayerAdded:Connect(hidePlayer))
	return state
end

local function restoreLobbyCharacters(state: any?)
	if not state then return end
	state.Active = false
	for _, connection in state.Connections or {} do
		if typeof(connection) == "RBXScriptConnection" then
			connection:Disconnect()
		end
	end
	for _, item in state.Items or {} do
		local object = item.Object
		if typeof(object) == "Instance" and object.Parent then
			if object:IsA("BasePart") then
				object.LocalTransparencyModifier = tonumber(item.LocalTransparencyModifier) or 0
			elseif object:IsA("Decal") or object:IsA("Texture") then
				object.Transparency = tonumber(item.Transparency) or 0
			end
		end
	end
end

local function hideUnderlyingGui(parent: Instance, overlay: Instance): { any }
	local hidden = {}
	if parent:IsA("GuiObject") then
		table.insert(hidden, { Object = parent, Visible = parent.Visible })
		parent.Visible = false
	end
	local overlayParent = overlay.Parent
	if overlayParent then
		for _, child in overlayParent:GetChildren() do
			if child ~= overlay and child:IsA("GuiObject") then
				local alreadyHidden = false
				for _, item in hidden do
					if item.Object == child then alreadyHidden = true;break end
				end
				if alreadyHidden then continue end
				table.insert(hidden, { Object = child, Visible = child.Visible })
				child.Visible = false
			end
		end
	end
	for _, child in parent:GetChildren() do
		if child ~= overlay and child:IsA("GuiObject") and child.Visible then
			table.insert(hidden, { Object = child, Visible = child.Visible })
			child.Visible = false
		end
	end
	return hidden
end

local function normalizeWalkoutRig(model: Model)
	local root = model.PrimaryPart or model:FindFirstChild("HumanoidRootPart")
	if not root or not root:IsA("BasePart") then return end
	local rigParts = { [root] = true }
	for _, descendant in model:GetDescendants() do
		if descendant:IsA("Motor6D") then
			if descendant.Part0 then rigParts[descendant.Part0] = true end
			if descendant.Part1 then rigParts[descendant.Part1] = true end
		end
	end
	for _, descendant in model:GetDescendants() do
		if descendant:IsA("BasePart") then
			descendant.CanCollide = false
			descendant.CastShadow = descendant.Name ~= "HumanoidRootPart"
			if descendant.Name == "HumanoidRootPart" then
				descendant.Transparency = WalkoutPresentationConfig.Scene.HumanoidRootTransparency
			end
		end
	end
	for _ = 1, 4 do
		for _, descendant in model:GetDescendants() do
			if descendant:IsA("Motor6D") and descendant.Part0 and descendant.Part1 then
				descendant.Transform = CFrame.identity
				descendant.Part1.CFrame = descendant.Part0.CFrame * descendant.C0 * descendant.C1:Inverse()
			end
		end
	end
	for _, descendant in model:GetDescendants() do
		if descendant:IsA("BasePart") then
			descendant.Anchored = descendant == root
			if not rigParts[descendant] then
				local closest: BasePart? = nil
				local closestDistance = math.huge
				for rigPart in rigParts do
					if typeof(rigPart) == "Instance" and rigPart:IsA("BasePart") and rigPart ~= descendant then
						local distance = (rigPart.Position - descendant.Position).Magnitude
						if distance < closestDistance then
							closest = rigPart
							closestDistance = distance
						end
					end
				end
				if closest then
					local weld = Instance.new("WeldConstraint")
					weld.Name = "WalkoutAttachmentWeld"
					weld.Part0 = closest
					weld.Part1 = descendant
					weld.Parent = descendant
				end
			end
		end
	end
end

function Scene.new(parent: Instance, props: any, selection: any)
	local best = selection.BestCard
	local rarity = playerRarity(best)
	local cardType = playerType(best)
	local visual = CardVisualConfig.Get(rarity, cardType)
	local environmentProfile = WalkoutPresentationConfig.ResolveEnvironment(best)
	local tierProfile = WalkoutPresentationConfig.ResolveTier(selection.Tier)
	local qualityProfile = WalkoutPresentationConfig.ResolveQuality(selection.Quality, selection.ReducedMotion)
	local overlayParent = parent:FindFirstAncestorOfClass("ScreenGui") or parent
	local overlay = Instance.new("CanvasGroup")
	overlay.Name = "PremiumPackOpening"
	overlay.BackgroundColor3 = Theme.Colors.Black
	overlay.BackgroundTransparency = 1
	overlay.BorderSizePixel = 0
	overlay.GroupTransparency = 1
	overlay.Size = UDim2.fromScale(1, 1)
	overlay.ZIndex = 100
	overlay.Active = true
	overlay.Selectable = false
	overlay.Parent = overlayParent
	local shield = Instance.new("TextButton")
	shield.Name = "ModalShield"
	shield.BackgroundTransparency = 1
	shield.BorderSizePixel = 0
	shield.Text = ""
	shield.Modal = true
	shield.AutoButtonColor = false
	shield.Size = UDim2.fromScale(1, 1)
	shield.ZIndex = 101
	shield.Parent = overlay
	local stage = Instance.new("Frame")
	stage.Name = "VoltagePresentationArea"
	stage.AnchorPoint = Vector2.new(0.5, 0.5)
	stage.BackgroundColor3 = Theme.Colors.Black
	stage.BackgroundTransparency = 1
	stage.BorderSizePixel = 0
	stage.ClipsDescendants = true
	stage.Position = UDim2.fromScale(0.5, 0.5)
	stage.Size = UDim2.fromScale(1, 1)
	stage.ZIndex = 102
	stage.Parent = overlay
	local world = Instance.new("Folder")
	world.Name = "VTRPackWalkoutWorld"
	world.Parent = workspace
	local camera = currentCamera()
	local previousCamera = {
		CameraType = camera.CameraType,
		CameraSubject = camera.CameraSubject,
		CFrame = camera.CFrame,
		FieldOfView = camera.FieldOfView,
	}
	local previousLighting = {
		Technology = lightingGet("Technology", nil),
		Ambient = lightingGet("Ambient", Color3.fromRGB(0, 0, 0)),
		OutdoorAmbient = lightingGet("OutdoorAmbient", Color3.fromRGB(0, 0, 0)),
		Brightness = lightingGet("Brightness", 2),
		ColorShift_Top = lightingGet("ColorShift_Top", Color3.fromRGB(0, 0, 0)),
		ColorShift_Bottom = lightingGet("ColorShift_Bottom", Color3.fromRGB(0, 0, 0)),
		ClockTime = lightingGet("ClockTime", 14),
		ExposureCompensation = lightingGet("ExposureCompensation", 0),
		EnvironmentDiffuseScale = lightingGet("EnvironmentDiffuseScale", 0),
		EnvironmentSpecularScale = lightingGet("EnvironmentSpecularScale", 0),
		FogEnd = lightingGet("FogEnd", 100000),
		FogStart = lightingGet("FogStart", 0),
		FogColor = lightingGet("FogColor", Color3.fromRGB(192, 192, 192)),
	}
	local globalLighting = WalkoutPresentationConfig.GlobalLighting
	lightingSet("Technology", Enum.Technology.Future)
	lightingSet("Brightness", globalLighting.Brightness)
	lightingSet("Ambient", globalLighting.Ambient)
	lightingSet("OutdoorAmbient", globalLighting.OutdoorAmbient)
	lightingSet("EnvironmentDiffuseScale", globalLighting.EnvironmentDiffuseScale)
	lightingSet("EnvironmentSpecularScale", globalLighting.EnvironmentSpecularScale)
	lightingSet("ExposureCompensation", globalLighting.ExposureCompensation)
	lightingSet("FogStart", WalkoutPresentationConfig.Visibility.FogStart)
	lightingSet("FogEnd", WalkoutPresentationConfig.Visibility.FogEnd)
	lightingSet("FogColor", environmentProfile.AtmosphereColor:Lerp(environmentProfile.WallColor, 0.55))
	local bloom = Instance.new("BloomEffect")
	bloom.Name = "VTRWalkoutBloom"
	bloom.Intensity = globalLighting.BloomIntensity
	bloom.Size = globalLighting.BloomSize
	bloom.Threshold = globalLighting.BloomThreshold
	bloom.Parent = Lighting
	local colorCorrection = Instance.new("ColorCorrectionEffect")
	colorCorrection.Name = "VTRWalkoutColorCorrection"
	colorCorrection.Brightness = globalLighting.ColorCorrectionBrightness
	colorCorrection.Contrast = globalLighting.ColorCorrectionContrast
	colorCorrection.Saturation = globalLighting.ColorCorrectionSaturation
	colorCorrection.TintColor = environmentProfile.FillLightColor:Lerp(Color3.new(1, 1, 1), 0.62)
	colorCorrection.Parent = Lighting
	local atmosphere = Instance.new("Atmosphere")
	atmosphere.Name = "VTRWalkoutAtmosphere"
	atmosphere.Density = globalLighting.AtmosphereDensity
	atmosphere.Offset = 0.08
	atmosphere.Color = environmentProfile.AtmosphereColor
	atmosphere.Decay = environmentProfile.WallColor:Lerp(Color3.new(0, 0, 0), 0.45)
	atmosphere.Glare = 0.05
	atmosphere.Haze = globalLighting.AtmosphereHaze
	atmosphere.Parent = Lighting
	local cameraBindName = CAMERA_BIND_PREFIX .. tostring(os.clock()):gsub("%.", "_")
	local cameraCFrameValue = Instance.new("CFrameValue")
	cameraCFrameValue.Name = "WalkoutCameraCFrame"
	local startShot = WalkoutPresentationConfig.Shots.Start
	cameraCFrameValue.Value = CFrame.lookAt(startShot.Position, startShot.Target)
	cameraCFrameValue.Parent = world
	local cameraFOVValue = Instance.new("NumberValue")
	cameraFOVValue.Name = "WalkoutCameraFOV"
	cameraFOVValue.Value = startShot.FOV
	cameraFOVValue.Parent = world
	camera.CameraType = Enum.CameraType.Scriptable
	camera.CFrame = cameraCFrameValue.Value
	camera.FieldOfView = cameraFOVValue.Value
	local self = setmetatable({
		Overlay = overlay,
		Stage = stage,
		World = world,
		Camera = camera,
		CameraBindName = cameraBindName,
		CameraCFrameValue = cameraCFrameValue,
		CameraFOVValue = cameraFOVValue,
		PreviousCamera = previousCamera,
		PreviousLighting = previousLighting,
		WalkoutPostEffects = { bloom, colorCorrection, atmosphere },
		BloomEffect = bloom,
		ColorCorrectionEffect = colorCorrection,
		AtmosphereEffect = atmosphere,
		HiddenGui = nil,
		HiddenCharacter = nil,
		WorldSceneActive = true,
		Props = props,
		Selection = selection,
		Best = best,
		Visual = visual,
		Palette = PackOpeningConfig.PaletteForCard(best),
		Environment = environmentProfile,
		TierProfile = tierProfile,
		QualityProfile = qualityProfile,
		PremiumEffects = selection.Profile and selection.Profile.Walkout == true and rating(best) >= PackOpeningConfig.PremiumWalkoutMinimumRating,
		SuperEffects = rating(best) >= PackOpeningConfig.SuperWalkoutMinimumRating or tostring(cardType) == "Mythic" or tostring(cardType) == "Storm",
		Nodes = {},
		ResultsLayer = nil,
		SurfaceGroups = { Walls = {}, Panels = {}, Floor = {}, Portal = {}, Accents = {}, Halo = {} },
		ArenaClues = {},
		RoomLights = {},
		PortalNodes = {},
		HaloNodes = {},
		PhaseToken = 0,
		ActivePhase = "Preparing",
		RunwayNodes = {},
		OverheadNodes = {},
		LightningNodes = {},
		SparkNodes = {},
		ConfettiNodes = {},
		SmokeNodes = {},
		PyroNodes = {},
		Tweens = {},
		Connections = {},
		Motion = nil,
		OnResultsContinue = nil,
		Destroyed = false,
	}, Scene)
	local ok, message = pcall(function()
		RunService:BindToRenderStep(cameraBindName, Enum.RenderPriority.Camera.Value + 100, function()
			if self.Destroyed or self.WorldSceneActive ~= true then return end
			local activeCamera = currentCamera()
			activeCamera.CameraType = Enum.CameraType.Scriptable
			activeCamera.CFrame = cameraCFrameValue.Value
			activeCamera.FieldOfView = cameraFOVValue.Value
			self.Camera = activeCamera
		end)
		self:_buildTunnel()
		self:_buildOverlays()
		self:_buildPack()
		if selection.Profile and selection.Profile.AvatarPhase == true then self:_buildAvatar() end
		self.HiddenGui = hideUnderlyingGui(parent, overlay)
		self.HiddenCharacter = hideLobbyCharacters()
		TweenService:Create(overlay, TweenInfo.new(0.22, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { GroupTransparency = 0 }):Play()
	end)
	if not ok then
		self:Destroy()
		error(message, 0)
	end
	return self
end

function Scene:_trackTween(tween: Tween)
	table.insert(self.Tweens, tween)
	tween:Play()
	return tween
end

function Scene:_trackConnection(connection: RBXScriptConnection)
	table.insert(self.Connections, connection)
	return connection
end

function Scene:IsActive(expectedPhase: string?): boolean
	if self.Destroyed or self.WorldSceneActive ~= true or not self.Overlay or not self.Overlay.Parent then return false end
	return expectedPhase == nil or self.ActivePhase == expectedPhase
end

function Scene:Schedule(seconds: number, expectedPhase: string?, callback: () -> ())
	local token = self.PhaseToken
	task.delay(math.max(0, seconds), function()
		if not self:IsActive(expectedPhase) or token ~= self.PhaseToken then return end
		callback()
	end)
end

function Scene:_cameraTo(position: Vector3, target: Vector3, fov: number, duration: number)
	if self.CameraCFrameValue and self.CameraFOVValue then
		self:_trackTween(TweenService:Create(self.CameraCFrameValue, TweenInfo.new(duration, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), { Value = CFrame.lookAt(position, target) }))
		self:_trackTween(TweenService:Create(self.CameraFOVValue, TweenInfo.new(duration, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), { Value = fov }))
	else
		self:_trackTween(TweenService:Create(self.Camera, TweenInfo.new(duration, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), { CFrame = CFrame.lookAt(position, target), FieldOfView = fov }))
	end
end

function Scene:_cameraShot(name: string, durationOverride: number?)
	local shot = WalkoutPresentationConfig.Shots[name]
	if not shot then return end
	self:_cameraTo(shot.Position, shot.Target, shot.FOV, durationOverride or shot.Duration or 0.45)
end

function Scene:_cameraImpulse(strength: number, expectedPhase: string)
	if self.Selection.ReducedMotion or not self.CameraCFrameValue then return end
	local base = self.CameraCFrameValue.Value
	local scale = tonumber(self.Environment.CameraImpactScale) or 0.4
	self.CameraCFrameValue.Value = base * CFrame.new(strength * scale * 0.16, strength * scale * 0.08, -strength * scale * 0.18) * CFrame.Angles(0, 0, math.rad(strength * scale * 0.7))
	self:Schedule(0.085, expectedPhase, function()
		if self.CameraCFrameValue then self.CameraCFrameValue.Value = base end
	end)
end

function Scene:_tweenModelPivot(model: Model, target: CFrame, info: TweenInfo)
	local value = Instance.new("CFrameValue")
	value.Value = model:GetPivot()
	value.Parent = model
	self:_trackConnection(value.Changed:Connect(function(nextPivot)
		if model.Parent then model:PivotTo(nextPivot) end
	end))
	local tween = self:_trackTween(TweenService:Create(value, info, { Value = target }))
	tween.Completed:Once(function()
		if value.Parent then value:Destroy() end
	end)
	return tween
end

function Scene:_setGuiBolt(segment: Frame, a: Vector2, b: Vector2, color: Color3, thickness: number)
	local mid = (a + b) * 0.5
	local delta = b - a
	segment.Position = UDim2.fromScale(mid.X, mid.Y)
	segment.Size = UDim2.fromOffset(thickness, math.max(12, delta.Magnitude * math.min(self.Stage.AbsoluteSize.X, self.Stage.AbsoluteSize.Y)))
	segment.Rotation = math.deg(math.atan2(delta.Y, delta.X)) - 90
	segment.BackgroundColor3 = color
	segment.BackgroundTransparency = 0
end

function Scene:_pulseLightning(points: {Vector2}, strength: number, hold: number?)
	if self.Selection.ReducedMotion and strength < 0.95 then return end
	local count = math.min(#self.LightningNodes, math.max(0, #points - 1))
	for index = 1, count do
		local segment = self.LightningNodes[index]
		local accent = paletteColor(self.Palette, "Accent", self.Visual.glowColor)
		local secondary = paletteColor(self.Palette, "Secondary", WalkoutPresentationConfig.Colors.Voltra)
		self:_setGuiBolt(segment, points[index], points[index + 1], index % 2 == 0 and accent or bright(secondary, 0.2), 2 + strength * 4)
		self:_trackTween(TweenService:Create(segment, TweenInfo.new(hold or 0.22), { BackgroundTransparency = 1 }))
	end
end

function Scene:_burstSparks(center: Vector2, radius: number, strength: number)
	local limit = self.Selection.ReducedMotion and 8 or #self.SparkNodes
	for index = 1, limit do
		local spark = self.SparkNodes[index]
		local angle = index * 2.399
		local distance = radius * (0.35 + (index % 7) / 7) * strength
		spark.Position = UDim2.fromScale(center.X, center.Y)
		spark.BackgroundTransparency = 0
		self:_trackTween(TweenService:Create(spark, TweenInfo.new(0.28 + (index % 5) * 0.035, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			Position = UDim2.fromScale(center.X + math.cos(angle) * distance, center.Y + math.sin(angle) * distance),
			BackgroundTransparency = 1,
		}))
	end
end

function Scene:PulseLightning(strength: number, origin: Vector2?, target: Vector2?)
	local a = origin or Vector2.new(0.34, 0.3)
	local b = target or Vector2.new(0.52, 0.48)
	local points = { a }
	for index = 1, 4 do
		local t = index / 5
		local p = a:Lerp(b, t)
		table.insert(points, p + Vector2.new(((index % 2) * 2 - 1) * 0.025 * strength, (index % 3 - 1) * 0.025 * strength))
	end
	table.insert(points, b)
	self:_pulseLightning(points, strength)
end

function Scene:BurstAroundPack(strength: number)
	self:PulseLightning(strength, Vector2.new(0.38, 0.32), Vector2.new(0.55, 0.55))
	self:PulseLightning(strength, Vector2.new(0.62, 0.33), Vector2.new(0.46, 0.58))
	self:_burstSparks(Vector2.new(0.5, 0.49), 0.18, strength)
end

function Scene:BurstBehindPlayer(strength: number)
	self:PulseLightning(strength, Vector2.new(0.41, 0.18), Vector2.new(0.55, 0.62))
	self:PulseLightning(strength, Vector2.new(0.58, 0.2), Vector2.new(0.45, 0.62))
	self:_burstSparks(Vector2.new(0.5, 0.42), 0.12, strength)
end

function Scene:PulseRunway(strength: number)
	self:PulseLightning(strength, Vector2.new(0.42, 0.72), Vector2.new(0.58, 0.7))
	self:_burstSparks(Vector2.new(0.5, 0.72), 0.1, strength)
end

function Scene:FirePyro(strength: number)
	if not self.PremiumEffects or PackOpeningConfig.PremiumPyroEnabled ~= true then return end
	local accent = paletteColor(self.Palette, "Accent", self.Visual.glowColor)
	local secondary = paletteColor(self.Palette, "Secondary", Color3.new(1, 1, 1))
	for index, node in self.PyroNodes do
		if node.Parent then
			node.Color = index % 2 == 0 and accent or secondary
			node.Size = Vector3.new(0.18, 0.2, 0.18)
			node.Transparency = 0.1
			self:_trackTween(TweenService:Create(node, TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = Vector3.new(0.28, 4.6 + strength * 2.4, 0.28), Transparency = 0.28 }))
			self:Schedule(0.2, self.ActivePhase, function()
				if node.Parent then self:_trackTween(TweenService:Create(node, TweenInfo.new(0.34, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), { Size = Vector3.new(0.16, 0.35, 0.16), Transparency = 1 })) end
			end)
		end
	end
end

function Scene:DriftSmoke(strength: number)
	if not self.PremiumEffects or PackOpeningConfig.PremiumSmokeEnabled ~= true then return end
	for index, haze in self.SmokeNodes do
		if haze.Parent then
			haze.Transparency = 0.86
			self:_trackTween(TweenService:Create(haze, TweenInfo.new(1.6 + index * 0.08, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut), {
				CFrame = haze.CFrame * CFrame.new((index % 2 == 0 and 1 or -1) * strength * 0.9, 0, strength * 1.6),
				Transparency = 0.94,
			}))
		end
	end
end

function Scene:ReleaseConfetti(strength: number)
	if not self.PremiumEffects or PackOpeningConfig.PremiumConfettiEnabled ~= true then return end
	local count = self.SuperEffects and #self.ConfettiNodes or math.min(#self.ConfettiNodes, 18)
	for index = 1, count do
		local confetti = self.ConfettiNodes[index]
		local x = 0.22 + ((index * 37) % 58) / 100
		local drift = ((index % 5) - 2) * 0.028 * strength
		confetti.Position = UDim2.fromScale(x, -0.03)
		confetti.BackgroundTransparency = 0
		confetti.Rotation = index * 27
		self:_trackTween(TweenService:Create(confetti, TweenInfo.new(1.15 + (index % 6) * 0.08, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			Position = UDim2.fromScale(x + drift, 0.58 + ((index * 19) % 32) / 100),
			Rotation = confetti.Rotation + 180 + index * 9,
			BackgroundTransparency = 1,
		}))
	end
end

function Scene:RatingImpact(strength: number)
	self:PulseLightning(strength, Vector2.new(0.48, 0.22), Vector2.new(0.82, 0.5))
	self:_burstSparks(Vector2.new(0.78, 0.5), 0.16, strength)
	local limit = tonumber(self.Selection.Profile.FlashLimit) or 0.2
	self.Flash.BackgroundColor3 = bright(paletteColor(self.Palette, "Accent", self.Visual.glowColor), 0.35)
	self.Flash.BackgroundTransparency = 1 - math.min(limit, 0.18 + strength * 0.08)
	self:_trackTween(TweenService:Create(self.Flash, TweenInfo.new(0.26), { BackgroundTransparency = 1 }))
	if self.Shockwave and self.Shockwave.Parent then
		self.Shockwave.Size = UDim2.fromScale(0.04, 0.04)
		self.Shockwave.Position = self.HeroCard and self.HeroCard.Position or UDim2.fromScale(0.5, 0.52)
		self.ShockwaveStroke.Transparency = 0.08
		self:_trackTween(TweenService:Create(self.Shockwave, TweenInfo.new(0.44, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), { Size = UDim2.fromScale(0.44, 0.78) }))
		self:_trackTween(TweenService:Create(self.ShockwaveStroke, TweenInfo.new(0.44), { Transparency = 1 }))
	end
	self:_cameraImpulse(strength, self.ActivePhase)
	if self.HeroCardStroke then
		self.HeroCardStroke.Color = paletteColor(self.Palette, "Accent", self.Visual.glowColor)
		self:_trackTween(TweenService:Create(self.HeroCardStroke, TweenInfo.new(0.22, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), { Transparency = 0.04 }))
		self:Schedule(0.24, self.ActivePhase, function()
			if self.HeroCardStroke and self.HeroCardStroke.Parent then self:_trackTween(TweenService:Create(self.HeroCardStroke, TweenInfo.new(0.32), { Transparency = 0.42 })) end
		end)
	end
end

function Scene:SetLightingPhase(name: string)
	local phase = WalkoutPresentationConfig.LightingPhases[name] or WalkoutPresentationConfig.LightingPhases.RoomWake
	local environment = self.Environment
	local intensity = tonumber(self.TierProfile.RoomIntensity) or 1
	self:_trackTween(TweenService:Create(Lighting, TweenInfo.new(0.28, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), {
		Ambient = environment.Ambient:Lerp(phase.Ambient, 0.42),
		OutdoorAmbient = environment.OutdoorAmbient,
		Brightness = math.clamp((tonumber(phase.Brightness) or 2.35) * math.clamp(intensity, 0.85, 1.08), 2.05, 2.7),
		ColorShift_Top = environment.AccentPrimary:Lerp(phase.LightColor, 0.74),
		ColorShift_Bottom = environment.FloorColor:Lerp(environment.AccentSecondary, 0.14),
		ExposureCompensation = math.clamp(math.max(tonumber(phase.Exposure) or 0.08, tonumber(environment.Exposure) or 0.08), 0.02, 0.22),
		FogColor = environment.AtmosphereColor:Lerp(environment.WallColor, 0.55),
		FogStart = WalkoutPresentationConfig.Visibility.FogStart,
		FogEnd = WalkoutPresentationConfig.Visibility.FogEnd,
	}))
	if self.BloomEffect then
		self:_trackTween(TweenService:Create(self.BloomEffect, TweenInfo.new(0.28), { Intensity = math.clamp(environment.BloomIntensity * (0.7 + phase.Light * 0.35), 0.12, 0.46) }))
	end
	for _, bank in self.OverheadNodes do
		if bank.Parent then self:_trackTween(TweenService:Create(bank, TweenInfo.new(0.28), { Transparency = 0.5 - math.clamp(phase.Light, 0, 1) * 0.34, Color = environment.AccentSecondary })) end
	end
	for _, light in self.RoomLights do
		if light.Parent then
			local base = tonumber(light:GetAttribute("VTRBaseBrightness")) or 1
			self:_trackTween(TweenService:Create(light, TweenInfo.new(0.28), { Brightness = base * math.clamp(phase.Light, 0.34, 1) }))
		end
	end
end

function Scene:Blackout()
	self:SetLightingPhase("Blackout")
	for _, node in self.RunwayNodes do if node.Parent then node.Transparency = 0.46 end end
end

function Scene:EnterPack()
	if not self.Pack then return end
	self:SetLightingPhase("PackEntrance")
	local entrance = WalkoutPresentationConfig.PackEntrance()
	self:_tweenModelPivot(self.Pack, CFrame.new(entrance.Finish), TweenInfo.new(0.52, Enum.EasingStyle.Sine, Enum.EasingDirection.Out))
	if self.PackPedestal then
		self:_trackTween(TweenService:Create(self.PackPedestal, TweenInfo.new(0.42), { Transparency = 0.24 }))
	end
	self:_cameraShot("PackEntrance")
	self:PulseRunway(0.7)
end

function Scene:RoomWake()
	self:SetLightingPhase("RoomWake")
	self:_cameraShot("RoomWake")
	for index, node in self.RunwayNodes do
		node.Transparency = 0.5
		self:Schedule((index - 1) * 0.015, "RoomWake", function()
			if node.Parent then self:_trackTween(TweenService:Create(node, TweenInfo.new(0.18), { Transparency = 0.08 })) end
		end)
	end
	for _, node in self.SurfaceGroups.Panels do
		if node.Parent then self:_trackTween(TweenService:Create(node, TweenInfo.new(0.24), { Transparency = 0.04 })) end
	end
end

function Scene:ApplyEnvironment(profile: any, duration: number?)
	local time = duration or 0.3
	local targets = {
		Walls = profile.WallColor,
		Panels = profile.PanelColor,
		Floor = profile.FloorColor,
		Portal = profile.PortalEdge,
		Accents = profile.AccentPrimary,
		Halo = profile.AccentSecondary,
	}
	for groupName, color in targets do
		for _, node in self.SurfaceGroups[groupName] or {} do
			if node.Parent then self:_trackTween(TweenService:Create(node, TweenInfo.new(time, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), { Color = color })) end
		end
	end
	for _, light in self.RoomLights do
		if light.Parent then
			local role = tostring(light:GetAttribute("VTRLightRole") or "Accent")
			local color = role == "Key" and profile.KeyLightColor or role == "Fill" and profile.FillLightColor or role == "Rim" and profile.RimLightColor or role == "Portal" and profile.PortalEdge or profile.AccentPrimary
			self:_trackTween(TweenService:Create(light, TweenInfo.new(time), { Color = color }))
		end
	end
end

function Scene:RarityTakeover()
	self:SetLightingPhase("RarityTakeover")
	self:ApplyEnvironment(self.Environment, 0.3)
	self:_cameraShot("RarityTakeover")
	if self.ArenaRarity then self.ArenaRarity.Text = string.upper(self.Environment.Name) end
	for index, node in self.RunwayNodes do
		self:Schedule((index - 1) * 0.018, "RarityTakeover", function()
			if node.Parent then
				node.Color = self.Environment.AccentPrimary
				node.Transparency = 0.02
				self:_trackTween(TweenService:Create(node, TweenInfo.new(0.28), { Transparency = 0.24 }))
			end
		end)
	end
	for _, node in self.HaloNodes do
		if node.Parent then self:_trackTween(TweenService:Create(node, TweenInfo.new(0.32), { Color = self.Environment.AccentSecondary, Transparency = self.SuperEffects and 0.04 or 0.2 })) end
	end
	self:PulseRunway(0.65)
end

function Scene:PortalCharge(intensity: number)
	self:SetLightingPhase("PortalCharge")
	self:ChargePack(intensity)
	if self.PortalGlow and self.PortalGlow.Parent then
		self:_trackTween(TweenService:Create(self.PortalGlow, TweenInfo.new(0.34, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Transparency = 0.58, Size = self.PortalGlow.Size * (tonumber(self.TierProfile.PortalScale) or 1) }))
	end
end

function Scene:HideCluePanel()
	for _, label in self.ArenaClues do
		if label.Parent then self:_trackTween(TweenService:Create(label, TweenInfo.new(0.18), { TextTransparency = 0.34 })) end
	end
end

function Scene:SetHeroLighting()
	self:SetLightingPhase("HeroHold")
	self:RatingImpact(0.8)
	self:DriftSmoke(0.65)
	self:ReleaseConfetti(self.SuperEffects and 1.15 or 0.85)
	if self.HeroCard and not self.Selection.ReducedMotion then
		local base = self.HeroCard.Position
		self:_trackTween(TweenService:Create(self.HeroCard, TweenInfo.new(1.6, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { Position = base + UDim2.fromScale(0, -0.008) }))
	end
end

function Scene:_buildTunnel()
	local neutral = WalkoutPresentationConfig.NeutralEnvironment
	local sceneConfig = WalkoutPresentationConfig.Scene
	local quality = self.QualityProfile
	local portalX = tonumber(sceneConfig.PortalX) or 0
	local partCount = 0
	local lightCount = 0
	local shadowCount = 0
	local function folder(parent: Instance, name: string): Folder
		local item = Instance.new("Folder")
		item.Name = name
		item.Parent = parent
		return item
	end
	local room = folder(self.World, "VoltraRevealArena")
	local architecture = folder(room, "Architecture")
	local floorFolder = folder(architecture, "Floor")
	local leftWall = folder(architecture, "LeftWall")
	local rightWall = folder(architecture, "RightWall")
	local ceiling = folder(architecture, "Ceiling")
	local revealDoor = folder(architecture, "RevealDoor")
	local podiumFolder = folder(room, "Podium")
	local branding = folder(room, "Branding")
	local lightingFolder = folder(room, "Lighting")
	local staticLights = folder(lightingFolder, "VisibilityRig")
	local revealLights = folder(lightingFolder, "TransformationRig")
	local effects = folder(room, "Effects")
	local smokeFolder = folder(effects, "Atmosphere")
	local beamFolder = folder(effects, "StadiumSpots")
	local particleFolder = folder(effects, "ImpactSources")
	local animationGroups = folder(room, "AnimationGroups")
	folder(animationGroups, "FloorSequence")
	folder(animationGroups, "WallSequence")
	folder(animationGroups, "DoorSequence")
	folder(animationGroups, "PodiumSequence")
	local function make(parent: Instance, groupName: string?, name: string, size: Vector3, cframe: CFrame, color: Color3, material: Enum.Material, transparency: number?, reflectance: number?): Part
		local isNeon = material == Enum.Material.Neon
		local isEffect = name:find("Particle") ~= nil or name:find("Atmosphere") ~= nil or name:find("Pyro") ~= nil or name:find("Beam") ~= nil
		local isFloor = parent == floorFolder or name:find("Floor") ~= nil or name:find("Walkway") ~= nil or name:find("Platform") ~= nil
		local item = isFloor and floorPart(parent, name, size, cframe, color, material)
			or isNeon and trimPart(parent, name, size, cframe, color, material)
			or isEffect and trimPart(parent, name, size, cframe, color, material)
			or structuralPart(parent, name, size, cframe, color, material)
		item.Transparency = transparency or 0
		item.Reflectance = reflectance or 0
		partCount += 1
		if groupName and self.SurfaceGroups[groupName] then table.insert(self.SurfaceGroups[groupName], item) end
		return item
	end
	local function addLight(className: string, parent: BasePart, role: string, color: Color3, brightness: number, range: number, face: Enum.NormalId?, angle: number?, wantsShadow: boolean?): Light?
		if lightCount >= (tonumber(quality.MaxLights) or 12) then return nil end
		local light = Instance.new(className) :: any
		light.Name = role .. "Light"
		light.Color = color
		light.Brightness = brightness
		light.Range = range
		if face then light.Face = face end
		if angle then light.Angle = angle end
		if wantsShadow and shadowCount < (tonumber(quality.ShadowLights) or 1) then
			light.Shadows = true
			shadowCount += 1
		else
			light.Shadows = false
		end
		light:SetAttribute("VTRBaseBrightness", brightness)
		light:SetAttribute("VTRLightRole", role)
		light.Parent = parent
		lightCount += 1
		table.insert(self.RoomLights, light)
		return light
	end
	local function displayPanel(panelPart: BasePart, face: Enum.NormalId, slot: string): TextLabel
		local surface = Instance.new("SurfaceGui")
		surface.Name = slot .. "Display"
		surface.Adornee = panelPart
		surface.Face = face
		surface.CanvasSize = Vector2.new(720, 360)
		surface.LightInfluence = 0
		surface.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
		surface.Parent = panelPart
		local kicker = text(surface, "Kicker", "VOLTRA ARENA", UDim2.fromScale(0.08, 0.1), UDim2.fromScale(0.84, 0.16), 34, neutral.AccentPrimary, Theme.Fonts.Strong, 2)
		kicker.TextXAlignment = Enum.TextXAlignment.Center
		local value = text(surface, "Value", "SIGNAL READY", UDim2.fromScale(0.06, 0.28), UDim2.fromScale(0.88, 0.46), 58, neutral.TextColor, Theme.Fonts.Display, 2)
		value.TextXAlignment = Enum.TextXAlignment.Center
		constrainText(value, 22, 58)
		self.ArenaClues[slot] = value
		return value
	end
	local runwayY = sceneConfig.RunwayY
	local surfaceY = WalkoutPresentationConfig.SurfaceY("Runway")
	local arenaFloor = make(floorFolder, "Floor", "ArenaFloor", Vector3.new(sceneConfig.RoomWidth, sceneConfig.RunwayHeight, sceneConfig.RoomDepth), CFrame.new(0, runwayY, 4), neutral.FloorColor, Enum.Material.SmoothPlastic, 0, 0.1)
	local runway = make(floorFolder, "Floor", "BroadRunway", Vector3.new(sceneConfig.RunwayWidth, 0.06, 72), CFrame.new(0, surfaceY + 0.04, 1), neutral.WallSecondary, Enum.Material.Metal, 0.02, 0.22)
	for _, side in {-1, 1} do
		local edge = make(floorFolder, "Accents", "RunwayEdge" .. (side < 0 and "L" or "R"), Vector3.new(0.26, 0.09, 72), CFrame.new(side * sceneConfig.RunwayWidth * 0.5, surfaceY + 0.08, 1), neutral.AccentPrimary, Enum.Material.Neon, 0.2)
		table.insert(self.RunwayNodes, edge)
	end
	for index = 1, tonumber(quality.FloorPulseSegments) or 4 do
		local count = tonumber(quality.FloorPulseSegments) or 4
		local z = -24 + (index - 1) * (52 / math.max(1, count - 1))
		local pulse = make(floorFolder, "Accents", "EnergyFlow" .. index, Vector3.new(sceneConfig.RunwayWidth - 2.5, 0.075, 0.32), CFrame.new(0, surfaceY + 0.09, z), neutral.AccentPrimary, Enum.Material.Neon, 0.48)
		table.insert(self.RunwayNodes, pulse)
	end
	local stageBase = make(floorFolder, "Floor", "HeroPlatform", Vector3.new(23, sceneConfig.StageHeight, 12), CFrame.new(0, sceneConfig.StageY, sceneConfig.HeroZ + 1.5), neutral.WallSecondary, Enum.Material.Metal, 0, 0.16)
	local dais = make(podiumFolder, "Panels", "EnergyDais", Vector3.new(0.38, 18, 18), CFrame.new(0, WalkoutPresentationConfig.SurfaceY("Stage") + 0.04, sceneConfig.HeroZ) * CFrame.Angles(0, 0, math.rad(90)), neutral.PanelColor, Enum.Material.Metal, 0.02, 0.18)
	dais.Shape = Enum.PartType.Cylinder
	local ringRadius = 9.6
	for index = 1, 6 do
		local angle = (index - 1) / 6 * math.pi * 2
		local position = Vector3.new(math.cos(angle) * ringRadius, WalkoutPresentationConfig.SurfaceY("Stage") + 0.13, sceneConfig.HeroZ + math.sin(angle) * 5.2)
		local ring = make(podiumFolder, "Accents", "DaisRing" .. index, Vector3.new(3.8, 0.12, 0.3), CFrame.lookAt(position, Vector3.new(0, position.Y, sceneConfig.HeroZ)) * CFrame.Angles(0, math.rad(90), 0), neutral.AccentPrimary, Enum.Material.Neon, 0.24)
		table.insert(self.Nodes, ring)
	end
	for _, side in {-1, 1} do
		local wallFolder = side < 0 and leftWall or rightWall
		local wingCFrame = CFrame.new(side * (sceneConfig.WallX - 0.4), 7.6, 4) * CFrame.Angles(0, math.rad(side * -5), 0)
		make(wallFolder, "Walls", "AngledStadiumWing", Vector3.new(0.8, 19.5, 72), wingCFrame, neutral.WallColor, Enum.Material.SmoothPlastic, 0, 0.04)
		for section = 1, tonumber(quality.DecorativeWallPanels) or 2 do
			local count = tonumber(quality.DecorativeWallPanels) or 2
			local z = -12 + (section - 1) * (38 / math.max(1, count - 1))
			local panelPart = make(wallFolder, "Panels", "ArenaDisplay" .. section, Vector3.new(0.18, 7.6, 9.2), CFrame.new(side * (sceneConfig.WallX - 0.92), 7.3, z) * CFrame.Angles(0, math.rad(side * -5), 0), neutral.PanelColor, Enum.Material.Metal, 0.04, 0.08)
			if section <= 2 then
				local slot = side < 0 and (section == 1 and "Nationality" or "Club") or (section == 1 and "Position" or "Rarity")
				displayPanel(panelPart, side < 0 and Enum.NormalId.Right or Enum.NormalId.Left, slot)
			end
		end
		local trim = make(wallFolder, "Accents", "BroadWallLight", Vector3.new(0.28, 14, 0.5), CFrame.new(side * (sceneConfig.WallX - 1.05), 7.7, 7), neutral.AccentPrimary, Enum.Material.Neon, 0.28)
		table.insert(self.Nodes, trim)
	end
	make(ceiling, "Walls", "VisibleCeiling", Vector3.new(sceneConfig.RoomWidth, 0.5, 70), CFrame.new(0, sceneConfig.CeilingY, 4), neutral.WallSecondary, Enum.Material.SmoothPlastic, 0.04)
	local haloCount = tonumber(quality.HaloSegments) or 4
	for index = 1, haloCount do
		local angle = (index - 1) / haloCount * math.pi * 2
		local position = Vector3.new(math.cos(angle) * 9.2, sceneConfig.CeilingY - 0.72, sceneConfig.HeroZ + math.sin(angle) * 7)
		local halo = make(ceiling, "Halo", "EnergyHalo" .. index, Vector3.new(3.2, 0.24, 0.5), CFrame.lookAt(position, Vector3.new(0, position.Y, sceneConfig.HeroZ)) * CFrame.Angles(0, math.rad(90), 0), neutral.AccentSecondary, Enum.Material.Neon, 0.42)
		table.insert(self.HaloNodes, halo)
	end
	local ceilingBars = {}
	for index, z in {-10, 5, 20} do
		local bar = make(ceiling, "Halo", "SuspendedLightBar" .. index, Vector3.new(12, 0.28, 0.9), CFrame.new(0, sceneConfig.CeilingY - 1.15, z), neutral.AccentSecondary, Enum.Material.Neon, 0.3)
		table.insert(ceilingBars, bar)
		table.insert(self.OverheadNodes, bar)
	end
	make(revealDoor, "Walls", "IlluminatedBackdrop", Vector3.new(sceneConfig.RoomWidth, 20, 0.8), CFrame.new(0, 7.6, sceneConfig.PortalZ + 9), neutral.WallSecondary, Enum.Material.SmoothPlastic, 0.02)
	local doorCore = make(revealDoor, "Panels", "ApertureDepth", Vector3.new(21.5, 17.5, 0.5), CFrame.new(portalX, 7.4, sceneConfig.PortalZ + 0.2), neutral.PanelColor, Enum.Material.Metal, 0.02, 0.12)
	local portalGlow = make(revealDoor, "Portal", "EnergyGateBacklight", Vector3.new(18.8, 15.2, 0.18), CFrame.new(portalX, 7.4, sceneConfig.PortalZ - 0.12), neutral.PortalEdge, Enum.Material.Neon, 0.72)
	self.PortalGlow = portalGlow
	local portalCore = make(revealDoor, "Portal", "EnergyGateCore", Vector3.new(12.8, 11.8, 0.2), CFrame.new(portalX, 7.1, sceneConfig.PortalZ - 0.34), neutral.PortalCore, Enum.Material.Glass, 0.5, 0.12)
	local portalTop = make(revealDoor, "Accents", "GateEdgeTop", Vector3.new(21.8, 0.45, 0.5), CFrame.new(portalX, 16.25, sceneConfig.PortalZ - 0.48), neutral.PortalEdge, Enum.Material.Neon, 0.12)
	local portalBottom = make(revealDoor, "Accents", "GateEdgeBottom", Vector3.new(21.8, 0.45, 0.5), CFrame.new(portalX, -1.1, sceneConfig.PortalZ - 0.48), neutral.PortalEdge, Enum.Material.Neon, 0.12)
	local portalLeft = make(revealDoor, "Accents", "GateEdgeLeft", Vector3.new(0.45, 17.8, 0.5), CFrame.new(portalX - 10.9, 7.55, sceneConfig.PortalZ - 0.48), neutral.PortalEdge, Enum.Material.Neon, 0.12)
	local portalRight = make(revealDoor, "Accents", "GateEdgeRight", Vector3.new(0.45, 17.8, 0.5), CFrame.new(portalX + 10.9, 7.55, sceneConfig.PortalZ - 0.48), neutral.PortalEdge, Enum.Material.Neon, 0.12)
	for _, side in {-1, 1} do
		make(revealDoor, "Panels", "MechanicalFin" .. (side < 0 and "L" or "R"), Vector3.new(3.2, 14.5, 0.75), CFrame.new(portalX + side * 13.4, 7.4, sceneConfig.PortalZ - 0.15) * CFrame.Angles(0, 0, math.rad(side * -8)), neutral.PanelColor, Enum.Material.Metal, 0.02, 0.18)
	end
	self.PortalNodes = { portalGlow, portalCore, portalTop, portalBottom, portalLeft, portalRight }
	local headerPanel = make(branding, "Panels", "ArenaHeader", Vector3.new(23.5, 3, 0.42), CFrame.new(portalX, 18.15, sceneConfig.PortalZ - 0.55), neutral.WallSecondary, Enum.Material.Metal, 0.02)
	local surfaceGui = Instance.new("SurfaceGui")
	surfaceGui.Name = "ArenaHeaderGui"
	surfaceGui.Adornee = headerPanel
	surfaceGui.Face = Enum.NormalId.Front
	surfaceGui.CanvasSize = Vector2.new(1000, 240)
	surfaceGui.LightInfluence = 0
	surfaceGui.Parent = headerPanel
	local logo = text(surfaceGui, "VTRLogo", "VTR", UDim2.fromScale(0.05, 0.1), UDim2.fromScale(0.2, 0.8), 68, neutral.AccentPrimary, Theme.Fonts.Display, 1)
	logo.TextXAlignment = Enum.TextXAlignment.Center
	local hero = text(surfaceGui, "RevealTitle", "VOLTRA PLAYER REVEAL", UDim2.fromScale(0.26, 0.08), UDim2.fromScale(0.69, 0.5), 48, neutral.TextColor, Theme.Fonts.Display, 1)
	hero.TextXAlignment = Enum.TextXAlignment.Left
	self.ArenaRarity = text(surfaceGui, "RarityTitle", "SIGNAL READY", UDim2.fromScale(0.26, 0.55), UDim2.fromScale(0.69, 0.26), 28, neutral.AccentPrimary, Theme.Fonts.Strong, 1)
	self.ArenaRarity.TextXAlignment = Enum.TextXAlignment.Left
	addLight("PointLight", ceilingBars[1], "Key", neutral.KeyLightColor, 2.3, 34, nil, nil, true)
	addLight("PointLight", ceilingBars[2], "Fill", neutral.FillLightColor, 1.25, 31, nil, nil, false)
	addLight("SurfaceLight", portalGlow, "Portal", neutral.PortalEdge, 0.55, 24, Enum.NormalId.Front, 110, false)
	addLight("PointLight", portalCore, "Rim", neutral.RimLightColor, 1.65, 27, nil, nil, true)
	addLight("PointLight", dais, "Floor", neutral.AccentPrimary, 0.85, 16, nil, nil, false)
	for index = 1, math.min(tonumber(quality.MovingSpots) or 0, #self.HaloNodes) do
		addLight("SpotLight", self.HaloNodes[index], "Accent", neutral.AccentSecondary, 0.85, 32, Enum.NormalId.Bottom, 32, false)
	end
	for _, side in {-1, 1} do
		local pyro = make(particleFolder, nil, "PyroFountain" .. (side < 0 and "L" or "R"), Vector3.new(0.18, 0.2, 0.18), CFrame.new(side * 8.4, WalkoutPresentationConfig.SurfaceY("Stage") + 0.15, 14), neutral.AccentPrimary, Enum.Material.Neon, 1)
		table.insert(self.PyroNodes, pyro)
	end
	for index = 1, 2 do
		local haze = make(smokeFolder, nil, "ControlledAtmosphere" .. index, Vector3.new(5.8, 0.05, 1.6), CFrame.new((index == 1 and -3.2 or 3.2) + portalX, WalkoutPresentationConfig.SurfaceY("Runway") + 0.08, 27.5), neutral.AccentPrimary, Enum.Material.Neon, 0.97)
		table.insert(self.SmokeNodes, haze)
	end
	staticLights:SetAttribute("LightCount", lightCount)
	revealLights:SetAttribute("ShadowLightCount", shadowCount)
	self.RoomLightCount = lightCount
	self.ShadowLightCount = shadowCount
	beamFolder:SetAttribute("MovingSpotCount", tonumber(quality.MovingSpots) or 0)
	arenaFloor:SetAttribute("FloorPattern", neutral.FloorPattern)
	runway:SetAttribute("VisibilityIntensity", WalkoutPresentationConfig.Visibility.InitialRoomIntensity)
	if RunService:IsStudio() then
		if partCount > (tonumber(quality.Max3DParts) or math.huge) then warn(("[PackWalkout] %s room part budget exceeded: %d"):format(tostring(quality.Name), partCount)) end
		if lightCount > (tonumber(quality.MaxLights) or math.huge) then warn(("[PackWalkout] %s light budget exceeded: %d"):format(tostring(quality.Name), lightCount)) end
		if shadowCount > (tonumber(quality.ShadowLights) or math.huge) then warn(("[PackWalkout] %s shadow budget exceeded: %d"):format(tostring(quality.Name), shadowCount)) end
	end
end

function Scene:_buildOverlays()
	local visual = self.Visual
	local environment = self.Environment
	local quality = self.QualityProfile
	local vignette = Instance.new("Frame")
	vignette.BackgroundColor3 = Color3.fromHex("000000")
	vignette.BackgroundTransparency = 1
	vignette.BorderSizePixel = 0
	vignette.Size = UDim2.fromScale(1, 1)
	vignette.ZIndex = 112
	vignette.Parent = self.Stage
	local gradient = Instance.new("UIGradient")
	gradient.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, WalkoutPresentationConfig.Visibility.VignetteEdgeTransparency),
		NumberSequenceKeypoint.new(0.5, WalkoutPresentationConfig.Scene.VignetteCenterTransparency),
		NumberSequenceKeypoint.new(1, WalkoutPresentationConfig.Visibility.VignetteEdgeTransparency),
	})
	gradient.Parent = vignette
	self.LightningLayer = Instance.new("Frame")
	self.LightningLayer.Name = "LightningLayer"
	self.LightningLayer.BackgroundTransparency = 1
	self.LightningLayer.Size = UDim2.fromScale(1, 1)
	self.LightningLayer.ZIndex = 118
	self.LightningLayer.Parent = self.Stage
	for index = 1, self.PremiumEffects and 18 or 10 do
		local bolt = Instance.new("Frame")
		bolt.Name = "LightningSegment" .. index
		bolt.AnchorPoint = Vector2.new(0.5, 0.5)
		bolt.BackgroundColor3 = index % 3 == 0 and paletteColor(self.Palette, "Main", WalkoutPresentationConfig.Colors.Voltra) or paletteColor(self.Palette, "Accent", visual.glowColor)
		bolt.BackgroundTransparency = 1
		bolt.BorderSizePixel = 0
		bolt.Size = UDim2.fromOffset(4, 24)
		bolt.ZIndex = 119
		bolt.Parent = self.LightningLayer
		table.insert(self.LightningNodes, bolt)
	end
	for index = 1, tonumber(quality.SparkNodes) or 12 do
		local spark = Instance.new("Frame")
		spark.Name = "Spark" .. index
		spark.AnchorPoint = Vector2.new(0.5, 0.5)
		spark.BackgroundColor3 = index % 3 == 0 and paletteColor(self.Palette, "Secondary", Color3.new(1, 1, 1)) or index % 2 == 0 and paletteColor(self.Palette, "Main", WalkoutPresentationConfig.Colors.Voltra) or bright(paletteColor(self.Palette, "Accent", visual.glowColor), 0.25)
		spark.BackgroundTransparency = 1
		spark.BorderSizePixel = 0
		spark.Size = UDim2.fromOffset(3, 3)
		spark.ZIndex = 121
		spark.Parent = self.LightningLayer
		corner(spark, 3)
		table.insert(self.SparkNodes, spark)
	end
	if self.PremiumEffects and PackOpeningConfig.PremiumConfettiEnabled then
		for index = 1, tonumber(quality.ConfettiNodes) or 12 do
			local confetti = Instance.new("Frame")
			confetti.Name = "PremiumConfetti" .. index
			confetti.AnchorPoint = Vector2.new(0.5, 0.5)
			confetti.BackgroundColor3 = index % 4 == 0 and paletteColor(self.Palette, "Secondary", Color3.new(1, 1, 1)) or index % 3 == 0 and paletteColor(self.Palette, "Accent", visual.glowColor) or paletteColor(self.Palette, "Main", WalkoutPresentationConfig.Colors.Voltra)
			confetti.BackgroundTransparency = 1
			confetti.BorderSizePixel = 0
			confetti.Position = UDim2.fromScale(0.5, -0.04)
			confetti.Rotation = index * 21
			confetti.Size = UDim2.fromOffset(index % 2 == 0 and 9 or 5, index % 2 == 0 and 4 or 8)
			confetti.ZIndex = 122
			confetti.Parent = self.LightningLayer
			table.insert(self.ConfettiNodes, confetti)
		end
	end
	local title = text(self.Stage, "PackTitle", string.upper(tostring(self.Props.Title or "PLAYER PACK")), UDim2.fromScale(0.035, 0.086), UDim2.fromScale(0.56, 0.038), 16, Theme.Colors.White, Theme.Fonts.Display, 124)
	title.TextStrokeColor3 = Color3.fromHex("101315")
	title.TextStrokeTransparency = 0.35
	constrainText(title, 10, 17)
	self.PresentationLabel = text(self.Stage, "PresentationLabel", "VOLTRA PLAYER REVEAL  /  " .. string.upper(playerRarity(self.Best)), UDim2.fromScale(0.035, 0.127), UDim2.fromScale(0.56, 0.024), 10, environment.AccentSecondary, Theme.Fonts.Strong, 124)
	constrainText(self.PresentationLabel, 8, 11)
	self.Flash = Instance.new("Frame")
	self.Flash.BackgroundColor3 = visual.glowColor
	self.Flash.BackgroundTransparency = 1
	self.Flash.BorderSizePixel = 0
	self.Flash.Size = UDim2.fromScale(1, 1)
	self.Flash.ZIndex = 180
	self.Flash.Parent = self.Stage
	self.Shockwave = Instance.new("Frame")
	self.Shockwave.Name = "ImpactShockwave"
	self.Shockwave.AnchorPoint = Vector2.new(0.5, 0.5)
	self.Shockwave.BackgroundTransparency = 1
	self.Shockwave.Position = UDim2.fromScale(0.5, 0.54)
	self.Shockwave.Size = UDim2.fromScale(0.04, 0.04)
	self.Shockwave.ZIndex = 128
	self.Shockwave.Parent = self.Stage
	corner(self.Shockwave, 1000)
	self.ShockwaveStroke = Instance.new("UIStroke")
	self.ShockwaveStroke.Color = environment.AccentPrimary
	self.ShockwaveStroke.Thickness = self.SuperEffects and 7 or 4
	self.ShockwaveStroke.Transparency = 1
	self.ShockwaveStroke.Parent = self.Shockwave
	local skipBack = Instance.new("Frame")
	skipBack.Name = "SkipControl"
	skipBack.AnchorPoint = Vector2.new(1, 1)
	skipBack.BackgroundColor3 = environment.WallColor
	skipBack.BackgroundTransparency = 0.2
	skipBack.BorderSizePixel = 0
	skipBack.Position = UDim2.fromScale(0.965, 0.955)
	skipBack.Size = UDim2.fromScale(0.28, 0.052)
	skipBack.ZIndex = 149
	skipBack.Parent = self.Stage
	corner(skipBack, 7)
	self.SkipProgress = Instance.new("Frame")
	self.SkipProgress.Name = "Progress"
	self.SkipProgress.BackgroundColor3 = environment.AccentPrimary
	self.SkipProgress.BackgroundTransparency = 0.28
	self.SkipProgress.BorderSizePixel = 0
	self.SkipProgress.Size = UDim2.fromScale(0, 1)
	self.SkipProgress.ZIndex = 150
	self.SkipProgress.Parent = skipBack
	corner(self.SkipProgress, 7)
	self.Skip = text(skipBack, "SkipPrompt", "HOLD TO SKIP  ·  SPACE / A / TAP", UDim2.fromScale(0.04, 0), UDim2.fromScale(0.92, 1), 11, Theme.Colors.White, Theme.Fonts.Strong, 151)
	self.Skip.TextXAlignment = Enum.TextXAlignment.Right
	self.Skip.TextTransparency = 0.18
	constrainText(self.Skip, 8, 11)
	local vip = false
	for _, card in self.Selection.Reveals do if card.VTRVipPackBoost == true then vip = true;break end end
	if vip then
		self.VipBadge = text(self.Stage, "VipBoost", "VIP BOOST ACTIVE", UDim2.fromScale(0.035, 0.11), UDim2.fromScale(0.22, 0.035), 11, Color3.fromHex("FFD43B"), Theme.Fonts.Display, 126)
	end
end

function Scene:_buildPack()
	local visual = self.Visual
	local definition = self.Props.PackDefinition or (self.Props.PackId and Catalog.Packs[self.Props.PackId]) or nil
	local name = tostring(definition and definition.Name or self.Props.Title or "VTR PLAYER PACK")
	local pack = Instance.new("Model")
	pack.Name = "VoltageCapsule"
	pack.Parent = self.World
	local entrance = WalkoutPresentationConfig.PackEntrance()
	local base = CFrame.new(entrance.Start)
	local body = structuralPart(pack, "CapsuleBody", Vector3.new(4.3, 6.2, 0.55), base, self.Environment.WallColor, Enum.Material.Metal)
	body.Reflectance = 0.18
	local left = structuralPart(pack, "CapsuleLeftHalf", Vector3.new(2.1, 6.25, 0.62), base * CFrame.new(-1.08, 0, 0.08), self.Environment.WallSecondary, Enum.Material.Metal)
	left.Reflectance = 0.14
	local right = structuralPart(pack, "CapsuleRightHalf", Vector3.new(2.1, 6.25, 0.62), base * CFrame.new(1.08, 0, 0.08), self.Environment.WallSecondary, Enum.Material.Metal)
	right.Reflectance = 0.14
	local core = trimPart(pack, "CapsuleCore", Vector3.new(2.1, 4.45, 0.16), base * CFrame.new(0, 0, -0.34), self.Environment.PortalCore, Enum.Material.Glass)
	core.Transparency = 0.58
	core.Reflectance = 0.22
	local trim = trimPart(pack, "CapsuleTrim", Vector3.new(4.8, 0.18, 0.42), base * CFrame.new(0, 1.72, -0.28), self.Environment.AccentPrimary, Enum.Material.Neon)
	trim.Transparency = 0.35
	local lowerTrim = trimPart(pack, "CapsuleLowerTrim", Vector3.new(4.8, 0.16, 0.42), base * CFrame.new(0, -1.72, -0.28), self.Environment.AccentSecondary, Enum.Material.Neon)
	lowerTrim.Transparency = 0.42
	local mark = trimPart(pack, "V25Mark", Vector3.new(1.25, 1.25, 0.18), base * CFrame.new(0, 0.1, -0.48), self.Environment.AccentPrimary, Enum.Material.Neon)
	mark.Transparency = 0.24
	local pedestal = structuralPart(self.World, "PackPedestal", Vector3.new(5.8, 0.55, 3.2), CFrame.new(0, -1.5, entrance.Finish.Z), self.Environment.PanelColor, Enum.Material.Metal)
	pedestal.Reflectance = 0.2
	pack.PrimaryPart = body
	self.Pack = pack
	self.PackBody = body
	self.PackLeft = left
	self.PackRight = right
	self.PackTrim = trim
	self.PackCore = core
	self.PackLowerTrim = lowerTrim
	self.PackMark = mark
	self.PackPedestal = pedestal
	self.PackName = name
end

function Scene:_applyWalkoutPalette(model: Model)
	local shirt = cardColor(self.Best, "PrimaryColor", Color3.fromHex("252B27"))
	local trim = cardColor(self.Best, "AccentColor", self.Visual.glowColor)
	local shorts = cardColor(self.Best, "SecondaryColor", Color3.fromHex("DDE6D8"))
	for _, descendant in model:GetDescendants() do
		if descendant:IsA("BasePart") then
			local lower = string.lower(descendant.Name)
			if descendant.Name == "HumanoidRootPart" then
				descendant.Transparency = WalkoutPresentationConfig.Scene.HumanoidRootTransparency
			elseif lower:find("torso") then
				descendant.Color = shirt:Lerp(Color3.fromHex("303832"), 0.35)
			elseif lower:find("leg") then
				descendant.Color = shorts:Lerp(Color3.fromHex("101410"), 0.18)
			elseif lower:find("arm") then
				descendant.Color = descendant.Color:Lerp(trim, 0.08)
			elseif lower:find("foot") or lower:find("boot") then
				descendant.Color = trim
			end
		end
	end
end

function Scene:_alignedAvatarCFrame(position: Vector3, lookAt: Vector3, surface: string): CFrame
	if not self.Avatar then return CFrame.lookAt(position, lookAt) end
	local desired = CFrame.lookAt(position, lookAt)
	self.Avatar:PivotTo(desired)
	local box, size = self.Avatar:GetBoundingBox()
	local bottom = box.Position.Y - size.Y * 0.5
	local lift = WalkoutPresentationConfig.SurfaceY(surface) - bottom
	return desired + Vector3.new(0, lift, 0)
end

function Scene:_setAvatarVisualState(state: string)
	if not self.Avatar then return end
	for _, descendant in self.Avatar:GetDescendants() do
		if descendant:IsA("BasePart") then
			descendant.Anchored = descendant.Name == "HumanoidRootPart"
			descendant.CanCollide = false
			descendant.LocalTransparencyModifier = 0
			descendant.CastShadow = descendant.Name ~= "HumanoidRootPart"
			if descendant.Name == "HumanoidRootPart" then
				descendant.Transparency = WalkoutPresentationConfig.Scene.HumanoidRootTransparency
			elseif state == "Hidden" then
				descendant.Transparency = WalkoutPresentationConfig.Scene.HiddenTransparency
			elseif state == "Silhouette" then
				descendant.Transparency = WalkoutPresentationConfig.Scene.SilhouetteTransparency
			else
				descendant.Transparency = WalkoutPresentationConfig.Scene.NormalVisibleTransparency
			end
		end
	end
end

function Scene:_attachAvatarLighting(model: Model)
	if self.AvatarLightRig then return end
	local rig = Instance.new("Folder")
	rig.Name = "WalkoutAvatarLightRig"
	rig.Parent = self.World
	self.AvatarLightRig = rig
	local function spot(name: string, position: Vector3, target: Vector3, color: Color3, brightness: number, range: number, angle: number, wantsShadow: boolean)
		local mount = trimPart(rig, name .. "Mount", Vector3.new(0.35, 0.35, 0.35), CFrame.lookAt(position, target), color, Enum.Material.SmoothPlastic)
		mount.Transparency = 1
		local light = Instance.new("SpotLight")
		light.Name = name
		light.Face = Enum.NormalId.Front
		light.Color = color
		light.Brightness = brightness
		light.Range = range
		light.Angle = angle
		local maximum = tonumber(self.QualityProfile.ShadowLights) or 1
		light.Shadows = wantsShadow and (tonumber(self.ShadowLightCount) or 0) < maximum
		if light.Shadows then self.ShadowLightCount = (tonumber(self.ShadowLightCount) or 0) + 1 end
		light.Parent = mount
	end
	local accent = self.Environment.RimLightColor
	spot("WarmKeySpot", Vector3.new(-7.5, 9.2, 0.5), Vector3.new(0, 2.6, WalkoutPresentationConfig.Scene.HeroZ), self.Environment.KeyLightColor, 2.1, 26, 36, true)
	spot("NeutralFillSpot", Vector3.new(8.5, 7.2, -5.5), Vector3.new(0, 2.5, WalkoutPresentationConfig.Scene.HeroZ), self.Environment.FillLightColor, 0.9, 24, 44, false)
	spot("RarityRimSpot", Vector3.new(5.4, 8.3, 19), Vector3.new(0, 2.65, WalkoutPresentationConfig.Scene.HeroZ), accent, 1.3, 28, 30, true)
	spot("PortalBacklight", Vector3.new(0, 9.5, 31.4), Vector3.new(0, 2.6, 12), self.Environment.PortalCore, 1.25, 32, 38, false)
	local highlight = Instance.new("Highlight")
	highlight.Name = "WalkoutAvatarReadability"
	highlight.Adornee = model
	highlight.DepthMode = Enum.HighlightDepthMode.Occluded
	highlight.FillColor = self.Environment.KeyLightColor
	highlight.FillTransparency = 0.9
	highlight.OutlineColor = self.Environment.RimLightColor
	highlight.OutlineTransparency = 0.86
	highlight.Parent = model
end

function Scene:_buildAvatar()
	local ok, model = pcall(function() return AvatarPortraitGenerator.CloneModel(self.Best) end)
	if not ok or not model then
		self.AvatarFailed = true
		return
	end
	model.Parent = self.World
	self.Avatar = model
	normalizeWalkoutRig(model)
	self:_applyWalkoutPalette(model)
	self:_attachAvatarLighting(model)
	local portalX = tonumber(WalkoutPresentationConfig.Scene.PortalX) or 0
	local start = self:_alignedAvatarCFrame(Vector3.new(portalX, 0, WalkoutPresentationConfig.Scene.PortalZ - 0.6), Vector3.new(-1, 0, 8), "Runway")
	self.AvatarStart = start
	self.AvatarEnd = self:_alignedAvatarCFrame(Vector3.new(WalkoutPresentationConfig.Scene.HeroPlayerX, 0, WalkoutPresentationConfig.Scene.HeroZ), Vector3.new(8, 1.4, -8), "Stage")
	model:PivotTo(start)
	self:_setAvatarVisualState("Hidden")
	self.Motion = WalkoutMotionController.new(model)
end

function Scene:SetPhase(name: string)
	self.ActivePhase = name
	self.PhaseToken += 1
	if self.Overlay then self.Overlay:SetAttribute("VTRPresentationPhase", name) end
end

function Scene:IgniteTunnel()
	self:RoomWake()
end

function Scene:ChargePack(intensity: number)
	self:SetLightingPhase(self.ActivePhase == "PortalCharge" and "PortalCharge" or "EnergyCharge")
	if self.Pack then
		local base = self.Pack:GetPivot()
		local started = os.clock()
		if self.ChargeConnection then self.ChargeConnection:Disconnect() end
		local connection = RunService.RenderStepped:Connect(function()
			if not self.Pack or not self.Pack.Parent then return end
			local t = os.clock() - started
			local lift = math.sin(t * 5.4) * (0.28 + intensity * 0.16)
			local yaw = math.sin(t * 3.6) * math.rad(4 + intensity * 2)
			self.Pack:PivotTo(base * CFrame.new(0, lift, 0) * CFrame.Angles(0, yaw, 0))
		end)
		self.ChargeConnection = connection
		self:_trackConnection(connection)
	end
	self:BurstAroundPack(0.45 + intensity * 0.35)
	if self.PremiumEffects then
		self:PulseLightning(0.62 + intensity * 0.2, Vector2.new(0.34, 0.16), Vector2.new(0.68, 0.58))
		self:DriftSmoke(0.45 + intensity * 0.2)
	end
end

function Scene:ShowClue(kind: string)
	local card = self.Best
	local value = playerRarity(card)
	if kind == "Nationality" then value = tostring(card.Nation or card.nationality or card.Country or card.country or "VTR REGION")
	elseif kind == "Position" then value = tostring(card.Position or card.bestPosition or "--")
	elseif kind == "Club" then value = tostring(card.Club or card.fictionalClub or "VTR FREE AGENT") end
	local label = self.ArenaClues[kind]
	if label and label.Parent then
		label.Text = string.upper(value)
		label.TextColor3 = self.Environment.AccentSecondary
		label.TextTransparency = 1
		self:_trackTween(TweenService:Create(label, TweenInfo.new(0.2, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { TextTransparency = 0 }))
	end
	if self.PresentationLabel then self.PresentationLabel.Text = string.upper(kind .. "  /  " .. value) end
	local sparkCenter = (kind == "Nationality" or kind == "Club") and Vector2.new(0.18, 0.52) or Vector2.new(0.82, 0.52)
	self:_burstSparks(sparkCenter, 0.05, 0.45)
end

function Scene:Rupture()
	self:HideCluePanel()
	if self.ChargeConnection then self.ChargeConnection:Disconnect();self.ChargeConnection = nil end
	local limit = tonumber(self.Selection.Profile.FlashLimit) or 0.2
	if self.PackLeft then self:_trackTween(TweenService:Create(self.PackLeft, TweenInfo.new(0.28, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { CFrame = self.PackLeft.CFrame * CFrame.new(-4, 1.1, 0) * CFrame.Angles(0, 0, math.rad(-16)), Transparency = 1 })) end
	if self.PackRight then self:_trackTween(TweenService:Create(self.PackRight, TweenInfo.new(0.28, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { CFrame = self.PackRight.CFrame * CFrame.new(4, 1.1, 0) * CFrame.Angles(0, 0, math.rad(16)), Transparency = 1 })) end
	if self.PackBody then self:_trackTween(TweenService:Create(self.PackBody, TweenInfo.new(0.18), { Transparency = 1 })) end
	if self.PackTrim then self:_trackTween(TweenService:Create(self.PackTrim, TweenInfo.new(0.2), { Transparency = 1 })) end
	if self.PackCore then self:_trackTween(TweenService:Create(self.PackCore, TweenInfo.new(0.18), { Transparency = 1 })) end
	if self.PackLowerTrim then self:_trackTween(TweenService:Create(self.PackLowerTrim, TweenInfo.new(0.18), { Transparency = 1 })) end
	if self.PackMark then self:_trackTween(TweenService:Create(self.PackMark, TweenInfo.new(0.18), { Transparency = 1 })) end
	self:_cameraShot("Rupture")
	self.Flash.BackgroundTransparency = 1 - limit
	self:_trackTween(TweenService:Create(self.Flash, TweenInfo.new(0.32), { BackgroundTransparency = 1 }))
	self:BurstAroundPack(1)
	self:FirePyro(self.SuperEffects and 1.2 or 0.85)
	self:_cameraImpulse(1, "Rupture")
	if self.Shockwave and self.Shockwave.Parent then
		self.Shockwave.Position = UDim2.fromScale(0.5, 0.58)
		self.Shockwave.Size = UDim2.fromScale(0.03, 0.03)
		self.ShockwaveStroke.Color = self.Environment.AccentPrimary
		self.ShockwaveStroke.Transparency = 0
		self:_trackTween(TweenService:Create(self.Shockwave, TweenInfo.new(0.38, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), { Size = UDim2.fromScale(0.38, 0.68) }))
		self:_trackTween(TweenService:Create(self.ShockwaveStroke, TweenInfo.new(0.38), { Transparency = 1 }))
	end
	if self.PortalGlow and self.PortalGlow.Parent then
		self:_trackTween(TweenService:Create(self.PortalGlow, TweenInfo.new(0.24, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Size = self.PortalGlow.Size * 1.12, Transparency = 0.52 }))
	end
end

function Scene:RevealSilhouette()
	if not self.Avatar then return end
	self:SetLightingPhase("Silhouette")
	self:_setAvatarVisualState("Silhouette")
	local portalX = tonumber(WalkoutPresentationConfig.Scene.PortalX) or 0
	local shot = WalkoutPresentationConfig.Shots.Silhouette
	self:_cameraTo(shot.Position, Vector3.new(portalX, 2.5, WalkoutPresentationConfig.Scene.PortalZ), shot.FOV, shot.Duration)
	self:BurstBehindPlayer(0.72)
end

function Scene:StartWalkout(onComplete: (() -> ())?)
	if not self.Avatar or not self.Motion then
		if onComplete then task.defer(onComplete) end
		return
	end
	self:SetLightingPhase("Walkout")
	self:_applyWalkoutPalette(self.Avatar)
	self:_setAvatarVisualState("Walkout")
	local portalX = tonumber(WalkoutPresentationConfig.Scene.PortalX) or 0
	local from = self.AvatarStart or self:_alignedAvatarCFrame(Vector3.new(portalX, 0, WalkoutPresentationConfig.Scene.PortalZ), Vector3.new(-1, 0, 8), "Runway")
	local to = self.AvatarEnd or self:_alignedAvatarCFrame(Vector3.new(WalkoutPresentationConfig.Scene.HeroPlayerX, 0, WalkoutPresentationConfig.Scene.HeroZ), Vector3.new(8, 1.4, -8), "Stage")
	self:_cameraShot("WalkStart", 0.18)
	self.Motion:Walk(from, to, tonumber(self.Selection.Profile.WalkDuration) or 1.7, tostring(self.Best.WalkStyle or self.Best.walkStyle or ""), function(alpha: number, pivot: CFrame)
		local chest = pivot.Position + Vector3.new(0, 2.55, 0)
		local cameraPos = chest + Vector3.new(3.2 - alpha * 1.4, 1.15, -13.2 + alpha * 2.4)
		local cameraCFrame = CFrame.lookAt(cameraPos, chest)
		local fieldOfView = 36 - alpha * 4
		if self.CameraCFrameValue and self.CameraFOVValue then
			self.CameraCFrameValue.Value = cameraCFrame
			self.CameraFOVValue.Value = fieldOfView
		else
			self.Camera.CFrame = cameraCFrame
			self.Camera.FieldOfView = fieldOfView
		end
		if not self.LastWalkPulse or alpha - self.LastWalkPulse >= 0.2 then
			self.LastWalkPulse = alpha
			self:PulseRunway(0.28)
		end
		if self.OnWalkoutStep then self.OnWalkoutStep(alpha, pivot) end
	end, onComplete)
end

function Scene:OrbitPlayer(turns: number, duration: number, onComplete: (() -> ())?)
	if not self.Avatar then
		if onComplete then task.defer(onComplete) end
		return
	end
	self:SetLightingPhase("Celebration")
	self:_setAvatarVisualState("Walkout")
	local totalDuration = math.max(0.8, tonumber(duration) or 3.1)
	if self.OrbitConnection then self.OrbitConnection:Disconnect();self.OrbitConnection = nil end
	if self.Selection.ReducedMotion then
		self:_cameraShot("Hero", math.min(totalDuration, 0.9))
		self:Schedule(math.min(totalDuration, 0.95), "Celebration", function()
			if onComplete then onComplete() end
		end)
		return
	end
	local low = WalkoutPresentationConfig.Shots.CelebrationLow
	local side = WalkoutPresentationConfig.Shots.CelebrationSide
	local hero = WalkoutPresentationConfig.Shots.Hero
	local shotOne = math.max(0.55, totalDuration * 0.34)
	local shotTwo = math.max(0.55, totalDuration * 0.38)
	local shotThree = math.max(0.45, totalDuration - shotOne - shotTwo)
	self:_cameraTo(low.Position, low.Target, low.FOV, shotOne)
	self:Schedule(shotOne, "Celebration", function()
		self:_cameraTo(side.Position, side.Target, side.FOV, shotTwo)
	end)
	self:Schedule(shotOne + shotTwo, "Celebration", function()
		self:_cameraTo(hero.Position, hero.Target, hero.FOV, shotThree)
	end)
	self:Schedule(totalDuration, "Celebration", function()
		if onComplete then onComplete() end
	end)
end

function Scene:Celebrate()
	if self.Motion then
		self.Motion:Celebrate(tostring(self.Best.CelebrationStyle or self.Best.celebrationStyle or "PowerStance"), 0.8)
	end
	self:SetLightingPhase("Celebration")
	self:PulseRunway(0.8)
	self:FirePyro(self.SuperEffects and 1.1 or 0.75)
	self:ReleaseConfetti(self.SuperEffects and 1.25 or 0.9)
end

function Scene:_ensureHeroCard()
	if self.HeroCard then return end
	local shell = Instance.new("CanvasGroup")
	shell.Name = "HeroCard"
	shell.AnchorPoint = Vector2.new(0.5, 0.5)
	shell.BackgroundTransparency = 1
	shell.GroupTransparency = 1
	shell.Position = UDim2.fromScale(0.5, 0.51)
	shell.Rotation = 0
	local stageSize = self.Stage.AbsoluteSize
	local stageAspect = stageSize.X / math.max(1, stageSize.Y)
	local centerHeight = stageAspect < 1.5 and 0.64 or stageAspect < 1.7 and 0.72 or 0.8
	local sideHeight = stageAspect < 1.5 and 0.54 or stageAspect < 1.7 and 0.61 or 0.67
	shell.Size = UDim2.fromScale(0.38, centerHeight)
	shell.ZIndex = 128
	shell.Parent = self.Stage
	local ratio = Instance.new("UIAspectRatioConstraint")
	ratio.AspectRatio = 0.75
	ratio.DominantAxis = Enum.DominantAxis.Height
	ratio.AspectType = Enum.AspectType.ScaleWithParentSize
	ratio.Parent = shell
	self.HeroCardCenterPosition = shell.Position
	self.HeroCardCenterSize = shell.Size
	self.HeroCardSidePosition = UDim2.fromScale(WalkoutPresentationConfig.Scene.CardScreenCenterX, 0.52)
	self.HeroCardSideSize = UDim2.fromScale(0.29, sideHeight)
	local shadow = Instance.new("Frame")
	shadow.Name = "HeroCardShadow"
	shadow.AnchorPoint = Vector2.new(0.5, 0.5)
	shadow.BackgroundColor3 = Color3.fromHex("050608")
	shadow.BackgroundTransparency = 0.28
	shadow.BorderSizePixel = 0
	shadow.Position = UDim2.fromScale(0.52, 0.53)
	shadow.Size = UDim2.fromScale(1.03, 1.03)
	shadow.ZIndex = 128
	shadow.Parent = shell
	corner(shadow, 16)
	local aura = Instance.new("Frame")
	aura.Name = "HeroCardAura"
	aura.AnchorPoint = Vector2.new(0.5, 0.5)
	aura.BackgroundColor3 = self.Environment.AccentPrimary
	aura.BackgroundTransparency = 0.83
	aura.BorderSizePixel = 0
	aura.Position = UDim2.fromScale(0.5, 0.5)
	aura.Size = UDim2.fromScale(1.12, 1.08)
	aura.ZIndex = 129
	aura.Parent = shell
	corner(aura, 18)
	if not self.Selection.ReducedMotion then
		self:_trackTween(TweenService:Create(aura, TweenInfo.new(1.5, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { BackgroundTransparency = 0.91, Size = UDim2.fromScale(1.18, 1.12) }))
	end
	local backplate = Instance.new("Frame")
	backplate.Name = "RarityBackplate"
	backplate.AnchorPoint = Vector2.new(0.5, 0.5)
	backplate.BackgroundColor3 = self.Environment.AccentPrimary
	backplate.BackgroundTransparency = 0.18
	backplate.BorderSizePixel = 0
	backplate.Position = UDim2.fromScale(0.5, 0.5)
	backplate.Size = UDim2.fromScale(1.035, 1.025)
	backplate.ZIndex = 130
	backplate.Parent = shell
	corner(backplate, 14)
	local backplateGradient = Instance.new("UIGradient")
	backplateGradient.Color = ColorSequence.new(self.Environment.AccentPrimary, self.Environment.AccentSecondary)
	backplateGradient.Rotation = 35
	backplateGradient.Parent = backplate
	local face = Instance.new("Frame")
	face.Name = "CardFace"
	face.BackgroundColor3 = self.Visual.primaryColor
	face.BorderSizePixel = 0
	face.Position = UDim2.fromScale(0.012, 0.009)
	face.Size = UDim2.fromScale(0.976, 0.982)
	face.ZIndex = 132
	face.ClipsDescendants = true
	face.Parent = shell
	corner(face, 12)
	CardSurface.apply(face, playerRarity(self.Best), playerType(self.Best), 132)
	for _, child in face:GetChildren() do
		if child:IsA("GuiObject") then
			if child.Name:find("CardTypeEffect") or child.Name == "CardShine" or child.Name:find("EnergySlash") or child.Name:find("StarRay") or child.Name == "GoldFloodlightBeam" then
				child.ZIndex = 134
				child.BackgroundTransparency = math.max(child.BackgroundTransparency, 0.78)
			elseif child.Name == "CardPattern_Lightning" or child.Name:find("CardPattern") then
				child.ZIndex = 133
				child.BackgroundTransparency = math.max(child.BackgroundTransparency, 0.84)
			end
		end
	end
	local heroStroke = Instance.new("UIStroke")
	heroStroke.Name = "HeroCardRevealPulse"
	heroStroke.Color = self.Environment.AccentSecondary
	heroStroke.Thickness = self.SuperEffects and 6 or 4
	heroStroke.Transparency = 0.32
	heroStroke.Parent = face
	self.HeroCardStroke = heroStroke
	local faceTextColor = luminance(self.Visual.primaryColor) > 0.58 and Color3.fromHex("121516") or Theme.Colors.White
	local faceTextShadow = faceTextColor == Theme.Colors.White and Color3.fromHex("080A0C") or Color3.fromHex("FFFFFF")
	local ovr = text(face, "OVRLabel", "OVR", UDim2.fromScale(0.07, 0.055), UDim2.fromScale(0.3, 0.07), 16, faceTextColor, Theme.Fonts.Display, 150)
	constrainText(ovr, 10, 18)
	self.RatingLabel = text(face, "Rating", "--", UDim2.fromScale(0.055, 0.105), UDim2.fromScale(0.43, 0.19), 62, faceTextColor, Theme.Fonts.Display, 150)
	self.RatingLabel.TextXAlignment = Enum.TextXAlignment.Center
	self.RatingLabel.TextStrokeColor3 = faceTextShadow
	self.RatingLabel.TextStrokeTransparency = 0.72
	constrainText(self.RatingLabel, 30, 68)
	self.RatingScale = Instance.new("UIScale")
	self.RatingScale.Parent = self.RatingLabel
	local positionLabel = text(face, "Position", tostring(self.Best.Position or self.Best.bestPosition or "--"), UDim2.fromScale(0.53, 0.14), UDim2.fromScale(0.34, 0.1), 24, faceTextColor, Theme.Fonts.Display, 150)
	positionLabel.TextXAlignment = Enum.TextXAlignment.Center
	constrainText(positionLabel, 14, 26)
	local country = tostring(self.Best.Nation or self.Best.nationality or self.Best.Country or "")
	local flagAsset = WorldCupConfig.Flag(country)
	if flagAsset ~= "" then
		local flagFrame = Instance.new("Frame")
		flagFrame.Name = "NationFrame"
		flagFrame.BackgroundColor3 = faceTextColor
		flagFrame.BackgroundTransparency = 0.78
		flagFrame.BorderSizePixel = 0
		flagFrame.Position = UDim2.fromScale(0.13, 0.275)
		flagFrame.Size = UDim2.fromScale(0.25, 0.085)
		flagFrame.ZIndex = 149
		flagFrame.Parent = face
		corner(flagFrame, 5)
		local flag = Instance.new("ImageLabel")
		flag.Name = "NationFlag"
		flag.BackgroundTransparency = 1
		flag.Image = flagAsset
		flag.Position = UDim2.fromScale(0.08, 0.1)
		flag.Size = UDim2.fromScale(0.84, 0.8)
		flag.ScaleType = Enum.ScaleType.Fit
		flag.ZIndex = 151
		flag.Parent = flagFrame
	end
	local portraitSlot = Instance.new("Frame")
	portraitSlot.Name = "PortraitSlot"
	portraitSlot.BackgroundColor3 = self.Environment.PortalCore
	portraitSlot.BackgroundTransparency = 0.78
	portraitSlot.BorderSizePixel = 0
	portraitSlot.Position = UDim2.fromScale(0.075, 0.34)
	portraitSlot.Size = UDim2.fromScale(0.85, 0.345)
	portraitSlot.ZIndex = 148
	portraitSlot.Parent = face
	corner(portraitSlot, 10)
	local portraitGradient = Instance.new("UIGradient")
	portraitGradient.Color = ColorSequence.new(self.Environment.PortalCore, self.Environment.AccentPrimary)
	portraitGradient.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.28), NumberSequenceKeypoint.new(0.5, 0.7), NumberSequenceKeypoint.new(1, 0.36) })
	portraitGradient.Rotation = 90
	portraitGradient.Parent = portraitSlot
	local ok = pcall(function()
		local portrait = AvatarPortraitGenerator.new(portraitSlot, self.Best, UDim2.fromScale(1, 1), false)
		portrait.ZIndex = 149
		portrait.BackgroundTransparency = 1
	end)
	if not ok then
		text(portraitSlot, "PortraitFallback", "PLAYER", UDim2.fromScale(0, 0), UDim2.fromScale(1, 1), 20, Theme.Colors.White, Theme.Fonts.Display, 149).TextXAlignment = Enum.TextXAlignment.Center
	end
	self.NameLabel = text(face, "PlayerName", playerName(self.Best), UDim2.fromScale(0.065, 0.71), UDim2.fromScale(0.87, 0.13), 24, faceTextColor, Theme.Fonts.Display, 150)
	self.NameLabel.TextXAlignment = Enum.TextXAlignment.Center
	self.NameLabel.TextTransparency = 1
	self.NameLabel.TextStrokeColor3 = faceTextShadow
	self.NameLabel.TextStrokeTransparency = 0.72
	constrainText(self.NameLabel, 13, 28)
	local ribbon = Instance.new("Frame")
	ribbon.Name = "RarityRibbon"
	ribbon.BackgroundColor3 = self.Environment.AccentPrimary
	ribbon.BackgroundTransparency = 0.08
	ribbon.BorderSizePixel = 0
	ribbon.Position = UDim2.fromScale(0.08, 0.855)
	ribbon.Size = UDim2.fromScale(0.84, 0.075)
	ribbon.ZIndex = 149
	ribbon.Parent = face
	corner(ribbon, 5)
	local meta = text(ribbon, "Meta", string.upper(playerRarity(self.Best) .. "  ·  " .. playerType(self.Best)), UDim2.fromScale(0.04, 0), UDim2.fromScale(0.92, 1), 11, luminance(self.Environment.AccentPrimary) > 0.58 and Color3.fromHex("111315") or Theme.Colors.White, Theme.Fonts.Strong, 150)
	meta.TextXAlignment = Enum.TextXAlignment.Center
	constrainText(meta, 8, 13)
	self.HeroCardFace = face
	self.HeroCard = shell
end

function Scene:MaterializeCard()
	self:_ensureHeroCard()
	self:SetLightingPhase("CardMaterialize")
	self.HeroCard.Position = self.HeroCardCenterPosition or UDim2.fromScale(0.5, 0.51)
	self.HeroCard.Size = self.HeroCardCenterSize or self.HeroCard.Size
	self.HeroCard.Rotation = 0
	local scale = self.HeroCard:FindFirstChild("RevealScale") :: UIScale?
	if not scale then
		scale = Instance.new("UIScale")
		scale.Name = "RevealScale"
		scale.Parent = self.HeroCard
	end
	scale.Scale = self.Selection.ReducedMotion and 1 or 0.76
	self.HeroCard.GroupTransparency = 1
	self:_trackTween(TweenService:Create(self.HeroCard, TweenInfo.new(0.32, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), { GroupTransparency = 0 }))
	self:_trackTween(TweenService:Create(scale, TweenInfo.new(0.38, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }))
	self:_cameraShot("Card")
	self:_burstSparks(Vector2.new(0.5, 0.52), 0.12, 0.72)
end

function Scene:RevealRating()
	self:_ensureHeroCard()
	self:SetLightingPhase("RatingReveal")
	self.HeroCard.Position = self.HeroCardCenterPosition or UDim2.fromScale(0.5, 0.52)
	self.HeroCard.Size = self.HeroCardCenterSize or self.HeroCard.Size
	self.HeroCard.Rotation = 0
	if self.HeroCard.GroupTransparency > 0 then
		self:_trackTween(TweenService:Create(self.HeroCard, TweenInfo.new(0.28, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { GroupTransparency = 0 }))
	end
	local final = rating(self.Best)
	local start = math.max(1, final - math.clamp(final >= 90 and 8 or 6, 4, 8))
	local steps = math.max(1, final - start)
	for index = 0, steps do
		local earlySteps = math.max(0, steps - 3)
		local delay = index <= earlySteps and index * 0.028 or earlySteps * 0.028 + (index - earlySteps) * 0.072
		self:Schedule(delay, "RatingReveal", function()
			if self.RatingLabel and self.RatingLabel.Parent then
				self.RatingLabel.Text = tostring(start + index)
				if index == steps then
					if self.RatingScale then
						self.RatingScale.Scale = 1.22
						self:_trackTween(TweenService:Create(self.RatingScale, TweenInfo.new(0.2, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }))
					end
					self:RatingImpact(1)
				end
			end
		end)
	end
end

function Scene:RevealName()
	self:_ensureHeroCard()
	if self.NameLabel then
		self.NameLabel.TextTransparency = 1
		local scale = self.NameLabel:FindFirstChild("NameScale") :: UIScale?
		if not scale then
			scale = Instance.new("UIScale")
			scale.Name = "NameScale"
			scale.Parent = self.NameLabel
		end
		scale.Scale = self.Selection.ReducedMotion and 1 or 0.78
		self:_trackTween(TweenService:Create(self.NameLabel, TweenInfo.new(0.32, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { TextTransparency = 0 }))
		self:_trackTween(TweenService:Create(scale, TweenInfo.new(0.34, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }))
	end
	self:RatingImpact(0.72)
	if self.Selection.Profile.Walkout == true then
		self:Schedule(0.06, "NameReveal", function()
			if self.HeroCard and self.HeroCard.Parent then
			self:_trackTween(TweenService:Create(self.HeroCard, TweenInfo.new(0.78, Enum.EasingStyle.Quart, Enum.EasingDirection.InOut), {
				Position = self.HeroCardSidePosition or UDim2.fromScale(0.75, 0.52),
				Size = self.HeroCardSideSize or self.HeroCard.Size,
				Rotation = -0.5,
			}))
		end
		end)
	end
end

function Scene:ShowRemaining()
	local remaining = math.max(0, #self.Selection.Reveals - 1)
	if remaining <= 0 then return end
	local label = text(self.Stage, "RemainingCards", "+" .. tostring(remaining) .. " MORE SECURED IN CLUB", UDim2.fromScale(0.36, 0.86), UDim2.fromScale(0.32, 0.04), 12, Theme.Colors.Electric, Theme.Fonts.Strong, 145)
	label.TextXAlignment = Enum.TextXAlignment.Center
	label.TextTransparency = 1
	self:_trackTween(TweenService:Create(label, TweenInfo.new(0.18), { TextTransparency = 0 }))
end

function Scene:ShowResults(onContinue: () -> ())
	for _, child in self.Stage:GetChildren() do
		if child:IsA("GuiObject") then child:Destroy() end
	end
	self:_restoreWorldScene()
	self:_restoreUnderlyingGui()
	self:_restoreCharacter()
	self.Overlay.Visible = false
	if self.ResultsLayer and self.ResultsLayer.Parent then self.ResultsLayer:Destroy() end
	local resultsLayer = Instance.new("Frame")
	resultsLayer.Name = "PremiumPackResults"
	resultsLayer.BackgroundColor3 = self.Environment.WallColor
	resultsLayer.BackgroundTransparency = 0
	resultsLayer.BorderSizePixel = 0
	resultsLayer.Size = UDim2.fromScale(1, 1)
	resultsLayer.ZIndex = 125
	resultsLayer.Active = true
	resultsLayer.Parent = self.Overlay.Parent
	self.ResultsLayer = resultsLayer
	local resultsGradient = Instance.new("UIGradient")
	resultsGradient.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, self.Environment.WallColor),
		ColorSequenceKeypoint.new(0.5, self.Environment.FloorColor),
		ColorSequenceKeypoint.new(1, self.Environment.WallSecondary),
	})
	resultsGradient.Rotation = 24
	resultsGradient.Parent = resultsLayer
	for _, side in {-1, 1} do
		local energyBand = Instance.new("Frame")
		energyBand.Name = side < 0 and "LeftEnergyBand" or "RightEnergyBand"
		energyBand.AnchorPoint = Vector2.new(0.5, 0.5)
		energyBand.BackgroundColor3 = side < 0 and self.Environment.AccentPrimary or self.Environment.AccentSecondary
		energyBand.BackgroundTransparency = 0.72
		energyBand.BorderSizePixel = 0
		energyBand.Position = UDim2.fromScale(side < 0 and 0.06 or 0.94, 0.5)
		energyBand.Rotation = side * -7
		energyBand.Size = UDim2.fromScale(0.11, 1.2)
		energyBand.ZIndex = 125
		energyBand.Parent = resultsLayer
	end
	local resultsShield = Instance.new("TextButton")
	resultsShield.Name = "ModalShield"
	resultsShield.BackgroundTransparency = 1
	resultsShield.BorderSizePixel = 0
	resultsShield.Text = ""
	resultsShield.Modal = true
	resultsShield.AutoButtonColor = false
	resultsShield.Size = UDim2.fromScale(1, 1)
	resultsShield.ZIndex = 126
	resultsShield.Parent = resultsLayer
	local resultsStage = Instance.new("Frame")
	resultsStage.Name = "PackResultsPresentationArea"
	resultsStage.AnchorPoint = Vector2.new(0.5, 0.5)
	resultsStage.BackgroundTransparency = 1
	resultsStage.BorderSizePixel = 0
	resultsStage.ClipsDescendants = true
	resultsStage.Position = UDim2.fromScale(0.5, 0.5)
	resultsStage.Size = UDim2.fromScale(1, 1)
	resultsStage.ZIndex = 127
	resultsStage.Parent = resultsLayer
	local panel = Instance.new("Frame")
	panel.Name = "PackContents"
	panel.AnchorPoint = Vector2.new(0.5, 0.5)
	panel.BackgroundColor3 = self.Environment.FloorColor:Lerp(Color3.fromHex("101416"), 0.58)
	panel.BackgroundTransparency = 0.02
	panel.BorderSizePixel = 0
	panel.Position = UDim2.fromScale(0.5, 0.5)
	panel.Size = UDim2.fromScale(0.9, 0.84)
	panel.ZIndex = 130
	panel.Parent = resultsStage
	corner(panel, 8)
	local panelSize = Instance.new("UISizeConstraint")
	panelSize.MaxSize = Vector2.new(1580, 920)
	panelSize.Parent = panel
	local stroke = Instance.new("UIStroke")
	stroke.Color = self.Environment.AccentPrimary
	stroke.Thickness = 2
	stroke.Transparency = 0.16
	stroke.Parent = panel
	local title = text(panel, "Title", string.upper(tostring(self.Props.Title or "PACK")), UDim2.fromScale(0.035, 0.02), UDim2.fromScale(0.59, 0.065), 24, Theme.Colors.White, Theme.Fonts.Display, 132)
	constrainText(title, 14, 26)
	local secured = text(panel, "Secured", "PACK CONTENTS  ·  HIGHEST RATED FIRST", UDim2.fromScale(0.035, 0.082), UDim2.fromScale(0.59, 0.034), 10, self.Environment.AccentSecondary, Theme.Fonts.Strong, 132)
	constrainText(secured, 8, 11)
	local bestBanner = Instance.new("Frame")
	bestBanner.Name = "BestPull"
	bestBanner.AnchorPoint = Vector2.new(1, 0)
	bestBanner.BackgroundColor3 = self.Environment.AccentPrimary
	bestBanner.BackgroundTransparency = 0.1
	bestBanner.BorderSizePixel = 0
	bestBanner.Position = UDim2.fromScale(0.965, 0.025)
	bestBanner.Size = UDim2.fromScale(0.34, 0.09)
	bestBanner.ZIndex = 132
	bestBanner.Parent = panel
	corner(bestBanner, 6)
	local bestTextColor = luminance(self.Environment.AccentPrimary) > 0.58 and Color3.fromHex("111315") or Theme.Colors.White
	local bestTitle = text(bestBanner, "Label", "BEST PULL", UDim2.fromScale(0.05, 0.08), UDim2.fromScale(0.9, 0.28), 9, bestTextColor, Theme.Fonts.Strong, 133)
	constrainText(bestTitle, 7, 10)
	local bestValue = text(bestBanner, "Value", tostring(rating(self.Best)) .. "  " .. string.upper(playerName(self.Best)), UDim2.fromScale(0.05, 0.34), UDim2.fromScale(0.9, 0.56), 17, bestTextColor, Theme.Fonts.Display, 133)
	constrainText(bestValue, 10, 19)
	local list = Instance.new("ScrollingFrame")
	list.BackgroundTransparency = 1
	list.BorderSizePixel = 0
	list.Position = UDim2.fromScale(0.035, 0.145)
	list.Size = UDim2.fromScale(0.93, 0.69)
	list.AutomaticCanvasSize = Enum.AutomaticSize.Y
	list.CanvasSize = UDim2.new()
	list.ScrollingDirection = Enum.ScrollingDirection.Y
	list.Active = true
	list.Selectable = false
	list.ElasticBehavior = Enum.ElasticBehavior.WhenScrollable
	list.ScrollBarThickness = 4
	list.ScrollBarImageColor3 = self.Environment.AccentSecondary
	list.ZIndex = 132
	list.Parent = panel
	local grid = Instance.new("UIGridLayout")
	grid.CellSize = UDim2.new(0.5, -8, 0, 112)
	grid.CellPadding = UDim2.fromOffset(12, 10)
	grid.Parent = list
	local function updateGrid()
		local width = list.AbsoluteSize.X
		if width < 680 then
			grid.CellSize = UDim2.new(1, -4, 0, 104)
		elseif width >= 1180 then
			grid.CellSize = UDim2.new(1 / 3, -9, 0, 112)
		else
			grid.CellSize = UDim2.new(0.5, -8, 0, 112)
		end
	end
	updateGrid()
	self:_trackConnection(list:GetPropertyChangedSignal("AbsoluteSize"):Connect(updateGrid))
	local renderLimit = math.min(#self.Selection.Reveals, 120)
	for index = 1, renderLimit do
		local card = self.Selection.Reveals[index]
		local wrapper = Instance.new("Frame")
		wrapper.BackgroundTransparency = 1
		wrapper.LayoutOrder = index
		wrapper.ZIndex = 133
		wrapper.Parent = list
		local cardButton = WidePlayerCard.new({ Parent = wrapper, Card = card, Size = UDim2.fromScale(1, 1), ZIndex = 133, OnActivated = function()
			if self.Props.OnViewPlayer then self.Props.OnViewPlayer(card.cardInstanceId or card.Id) end
		end })
		cardButton.LayoutOrder = index
		cardButton.Selectable = true
	end
	if #self.Selection.Reveals > renderLimit then
		text(panel, "More", "+" .. tostring(#self.Selection.Reveals - renderLimit) .. " MORE CARDS SECURED", UDim2.fromScale(0.35, 0.845), UDim2.fromScale(0.3, 0.035), 10, self.Environment.AccentSecondary, Theme.Fonts.Strong, 132).TextXAlignment = Enum.TextXAlignment.Center
	end
	local view = Button.new({ Text = "VIEW BEST PLAYER", Variant = "Secondary", Size = UDim2.fromScale(0.27, 0.055), OnActivated = function()
		if self.Props.OnViewPlayer and self.Best then self.Props.OnViewPlayer(self.Best.cardInstanceId or self.Best.Id) end
	end })
	view.AnchorPoint = Vector2.new(0, 1)
	view.Position = UDim2.fromScale(0.41, 0.972)
	view.ZIndex = 134
	view.Selectable = true
	view.Parent = panel
	local continue = Button.new({ Text = "CONTINUE", Variant = "Primary", Size = UDim2.fromScale(0.27, 0.055), OnActivated = onContinue })
	continue.AnchorPoint = Vector2.new(1, 1)
	continue.Position = UDim2.fromScale(0.965, 0.972)
	continue.ZIndex = 134
	continue.Selectable = true
	continue.Parent = panel
	pcall(function() panel.SelectionGroup = true end)
end

function Scene:SetSkipProgress(alpha: number)
	if self.Skip then
		self.Skip.TextTransparency = 0.1
		self.Skip.Text = alpha > 0 and ("SKIPPING  " .. tostring(math.floor(alpha * 100)) .. "%") or "HOLD TO SKIP  ·  SPACE / A / TAP"
	end
	if self.SkipProgress then self.SkipProgress.Size = UDim2.fromScale(math.clamp(alpha, 0, 1), 1) end
end

function Scene:_restoreWorldScene()
	if self.WorldSceneActive ~= true then return end
	self.WorldSceneActive = false
	if self.CameraBindName then
		pcall(function() RunService:UnbindFromRenderStep(self.CameraBindName) end)
		self.CameraBindName = nil
	end
	if self.Motion then self.Motion:Destroy();self.Motion = nil end
	if self.ChargeConnection then self.ChargeConnection:Disconnect();self.ChargeConnection = nil end
	if self.World and self.World.Parent then self.World:Destroy() end
	local camera = currentCamera()
	local previousCamera = self.PreviousCamera
	if camera and previousCamera then
		camera.CameraType = previousCamera.CameraType or Enum.CameraType.Custom
		camera.CameraSubject = previousCamera.CameraSubject
		camera.CFrame = previousCamera.CFrame or camera.CFrame
		camera.FieldOfView = previousCamera.FieldOfView or camera.FieldOfView
	end
	local previousLighting = self.PreviousLighting
	if previousLighting then
		if previousLighting.Technology ~= nil then lightingSet("Technology", previousLighting.Technology) end
		lightingSet("Ambient", previousLighting.Ambient)
		lightingSet("OutdoorAmbient", previousLighting.OutdoorAmbient)
		lightingSet("Brightness", previousLighting.Brightness)
		lightingSet("ColorShift_Top", previousLighting.ColorShift_Top)
		lightingSet("ColorShift_Bottom", previousLighting.ColorShift_Bottom)
		lightingSet("ClockTime", previousLighting.ClockTime)
		lightingSet("ExposureCompensation", previousLighting.ExposureCompensation)
		lightingSet("EnvironmentDiffuseScale", previousLighting.EnvironmentDiffuseScale)
		lightingSet("EnvironmentSpecularScale", previousLighting.EnvironmentSpecularScale)
		lightingSet("FogEnd", previousLighting.FogEnd)
		lightingSet("FogStart", previousLighting.FogStart)
		lightingSet("FogColor", previousLighting.FogColor)
	end
	for _, effect in self.WalkoutPostEffects or {} do
		if typeof(effect) == "Instance" and effect.Parent then effect:Destroy() end
	end
	self.WalkoutPostEffects = nil
end

function Scene:_restoreUnderlyingGui()
	if not self.HiddenGui then return end
	for _, item in self.HiddenGui do
		local object = item.Object
		if typeof(object) == "Instance" and object.Parent and object:IsA("GuiObject") then
			object.Visible = item.Visible ~= false
		end
	end
	self.HiddenGui = nil
end

function Scene:_restoreCharacter()
	if not self.HiddenCharacter then return end
	restoreLobbyCharacters(self.HiddenCharacter)
	self.HiddenCharacter = nil
end

function Scene:Destroy()
	if self.Destroyed then return end
	self.Destroyed = true
	self.PhaseToken += 1
	for _, tween in self.Tweens do pcall(function() tween:Cancel() end) end
	self.Tweens = {}
	for _, connection in self.Connections do pcall(function() connection:Disconnect() end) end
	self.Connections = {}
	if self.ChargeConnection then self.ChargeConnection:Disconnect();self.ChargeConnection = nil end
	self:_restoreWorldScene()
	self:_restoreUnderlyingGui()
	self:_restoreCharacter()
	if self.ResultsLayer and self.ResultsLayer.Parent then self.ResultsLayer:Destroy() end
	if self.Overlay and self.Overlay.Parent then self.Overlay:Destroy() end
end

return Scene

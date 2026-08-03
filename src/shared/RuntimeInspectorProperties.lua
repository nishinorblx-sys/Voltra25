--!strict

local CollectionService = game:GetService("CollectionService")
local RunService = game:GetService("RunService")

local InspectorProperties = {}

export type PropertyRow = {
	Category: string,
	Name: string,
	Value: string,
}

local MAX_STRING_LENGTH = 800

local function cleanString(value: string): string
	local clean = value:gsub("\r", ""):gsub("\n", " "):gsub("\t", " ")
	if #clean > MAX_STRING_LENGTH then
		return string.sub(clean, 1, MAX_STRING_LENGTH - 3) .. "..."
	end
	return clean
end

local function number(value: number): string
	if value ~= value then return "nan" end
	if value == math.huge then return "inf" end
	if value == -math.huge then return "-inf" end
	if math.abs(value - math.round(value)) < 0.0005 then return tostring(math.round(value)) end
	return string.format("%.3f", value):gsub("0+$", ""):gsub("%.$", "")
end

local function rgb(value: Color3): string
	local red = math.clamp(math.round(value.R * 255), 0, 255)
	local green = math.clamp(math.round(value.G * 255), 0, 255)
	local blue = math.clamp(math.round(value.B * 255), 0, 255)
	return string.format("RGB(%d, %d, %d)  #%02X%02X%02X", red, green, blue, red, green, blue)
end

local function formatValue(value: any): string
	local kind = typeof(value)
	if value == nil then return "nil" end
	if kind == "string" then return cleanString(value) end
	if kind == "number" then return number(value) end
	if kind == "boolean" then return value and "true" or "false" end
	if kind == "Color3" then return rgb(value) end
	if kind == "Vector2" then return string.format("%s, %s", number(value.X), number(value.Y)) end
	if kind == "Vector3" then return string.format("%s, %s, %s", number(value.X), number(value.Y), number(value.Z)) end
	if kind == "CFrame" then
		local x, y, z = value:ToOrientation()
		return string.format(
			"P(%s, %s, %s)  R(%s, %s, %s)",
			number(value.X), number(value.Y), number(value.Z),
			number(math.deg(x)), number(math.deg(y)), number(math.deg(z))
		)
	end
	if kind == "UDim" then return string.format("{%s, %s}", number(value.Scale), number(value.Offset)) end
	if kind == "UDim2" then
		return string.format("{%s, %s}, {%s, %s}", number(value.X.Scale), number(value.X.Offset), number(value.Y.Scale), number(value.Y.Offset))
	end
	if kind == "BrickColor" then return value.Name .. " (" .. tostring(value.Number) .. ")" end
	if kind == "EnumItem" then return tostring(value) end
	if kind == "Instance" then
		local ok, fullName = pcall(value.GetFullName, value)
		return ok and fullName or value.Name
	end
	if kind == "NumberRange" then return string.format("%s - %s", number(value.Min), number(value.Max)) end
	if kind == "Rect" then return string.format("Min(%s)  Max(%s)", formatValue(value.Min), formatValue(value.Max)) end
	if kind == "Ray" then return string.format("Origin(%s)  Direction(%s)", formatValue(value.Origin), formatValue(value.Direction)) end
	return cleanString(tostring(value))
end

local function read(instance: any, property: string): (boolean, any)
	return pcall(function() return instance[property] end)
end

local function addValue(rows: {PropertyRow}, category: string, name: string, value: any)
	table.insert(rows, {Category = category, Name = name, Value = formatValue(value)})
end

local function addProperty(rows: {PropertyRow}, category: string, name: string, instance: Instance, property: string?)
	local ok, value = read(instance, property or name)
	if ok then addValue(rows, category, name, value) end
end

local function addCommon(rows: {PropertyRow}, instance: Instance)
	addValue(rows, "Identity", "Name", instance.Name)
	addValue(rows, "Identity", "ClassName", instance.ClassName)
	local ok, fullName = pcall(instance.GetFullName, instance)
	addValue(rows, "Identity", "Path", ok and fullName or instance.Name)
	addValue(rows, "Identity", "Parent", instance.Parent)
	addProperty(rows, "Identity", "Archivable", instance)
	local children = instance:GetChildren()
	addValue(rows, "Identity", "Children", #children)

	local tags = CollectionService:GetTags(instance)
	table.sort(tags)
	if #tags > 0 then addValue(rows, "Identity", "Tags", table.concat(tags, ", ")) end
end

local function addTransform(rows: {PropertyRow}, instance: BasePart)
	addProperty(rows, "Transform", "CFrame", instance)
	addProperty(rows, "Transform", "Position", instance)
	addProperty(rows, "Transform", "Orientation", instance)
	addProperty(rows, "Transform", "Size", instance)
	addProperty(rows, "Appearance", "Color", instance)
	addProperty(rows, "Appearance", "Material", instance)
	addProperty(rows, "Appearance", "Transparency", instance)
	addProperty(rows, "Appearance", "Reflectance", instance)
	addProperty(rows, "Appearance", "CastShadow", instance)
	addProperty(rows, "Physics", "Anchored", instance)
	addProperty(rows, "Physics", "CanCollide", instance)
	addProperty(rows, "Physics", "CanTouch", instance)
	addProperty(rows, "Physics", "CanQuery", instance)
	addProperty(rows, "Physics", "CollisionGroup", instance)
	addProperty(rows, "Physics", "Massless", instance)
	addProperty(rows, "Physics", "AssemblyMass", instance)
	addProperty(rows, "Physics", "AssemblyLinearVelocity", instance)
	addProperty(rows, "Physics", "AssemblyAngularVelocity", instance)
	if RunService:IsServer() then
		local ok, owner = pcall(instance.GetNetworkOwner, instance)
		if ok then addValue(rows, "Physics", "NetworkOwner", owner and owner.Name or "Server") end
	end
end

local function addClassProperties(rows: {PropertyRow}, instance: Instance)
	if instance:IsA("Workspace") then
		for _, property in {"CurrentCamera", "DistributedGameTime", "Gravity", "FallenPartsDestroyHeight", "StreamingEnabled", "StreamingMinRadius", "StreamingTargetRadius", "PhysicsSteppingMethod"} do
			addProperty(rows, "Workspace", property, instance)
		end
	end
	if instance:IsA("BasePart") then addTransform(rows, instance) end
	if instance:IsA("Model") then
		addProperty(rows, "Model", "PrimaryPart", instance)
		local ok, pivot = pcall(instance.GetPivot, instance)
		if ok then addValue(rows, "Model", "WorldPivot", pivot) end
		local boundsOk, boundsCFrame, boundsSize = pcall(instance.GetBoundingBox, instance)
		if boundsOk then
			addValue(rows, "Model", "BoundingBox", boundsCFrame)
			addValue(rows, "Model", "BoundingSize", boundsSize)
		end
	end
	if instance:IsA("Humanoid") then
		for _, property in {"Health", "MaxHealth", "WalkSpeed", "JumpPower", "HipHeight", "AutoRotate", "PlatformStand", "Sit", "MoveDirection", "FloorMaterial", "RigType"} do
			addProperty(rows, "Humanoid", property, instance)
		end
		local ok, state = pcall(instance.GetState, instance)
		if ok then addValue(rows, "Humanoid", "State", state) end
	end
	if instance:IsA("Player") then
		for _, property in {"UserId", "DisplayName", "AccountAge", "Team", "TeamColor", "Neutral", "Character"} do
			addProperty(rows, "Player", property, instance)
		end
	end
	if instance:IsA("Camera") then
		for _, property in {"CameraType", "CameraSubject", "CFrame", "Focus", "FieldOfView", "ViewportSize"} do
			addProperty(rows, "Camera", property, instance)
		end
	end
	if instance:IsA("Lighting") then
		for _, property in {"Technology", "ClockTime", "Brightness", "ExposureCompensation", "Ambient", "OutdoorAmbient", "GlobalShadows", "ShadowSoftness", "FogColor", "FogStart", "FogEnd"} do
			addProperty(rows, "Lighting", property, instance)
		end
	end
	if instance:IsA("Atmosphere") then
		for _, property in {"Density", "Offset", "Color", "Decay", "Glare", "Haze"} do addProperty(rows, "Atmosphere", property, instance) end
	end
	if instance:IsA("BloomEffect") then
		for _, property in {"Enabled", "Intensity", "Size", "Threshold"} do addProperty(rows, "Bloom", property, instance) end
	end
	if instance:IsA("ColorCorrectionEffect") then
		for _, property in {"Enabled", "Brightness", "Contrast", "Saturation", "TintColor"} do addProperty(rows, "Color Correction", property, instance) end
	end
	if instance:IsA("SunRaysEffect") then
		for _, property in {"Enabled", "Intensity", "Spread"} do addProperty(rows, "Sun Rays", property, instance) end
	end
	if instance:IsA("Sound") then
		for _, property in {"SoundId", "Playing", "TimePosition", "TimeLength", "Volume", "PlaybackSpeed", "Looped", "RollOffMode", "RollOffMinDistance", "RollOffMaxDistance"} do
			addProperty(rows, "Sound", property, instance)
		end
	end
	if instance:IsA("GuiObject") then
		for _, property in {"Visible", "Active", "Position", "Size", "AnchorPoint", "AbsolutePosition", "AbsoluteSize", "Rotation", "ZIndex", "LayoutOrder", "BackgroundColor3", "BackgroundTransparency"} do
			addProperty(rows, "GUI", property, instance)
		end
	end
	if instance:IsA("LayerCollector") then
		for _, property in {"Enabled", "DisplayOrder", "ResetOnSpawn", "IgnoreGuiInset"} do addProperty(rows, "GUI", property, instance) end
	end
	if instance:IsA("TextLabel") or instance:IsA("TextButton") or instance:IsA("TextBox") then
		for _, property in {"Text", "TextColor3", "TextTransparency", "TextSize", "TextScaled", "TextWrapped", "TextTruncate", "Font"} do
			addProperty(rows, "Text", property, instance)
		end
	end
	if instance:IsA("ImageLabel") or instance:IsA("ImageButton") then
		for _, property in {"Image", "ImageColor3", "ImageTransparency", "ScaleType"} do addProperty(rows, "Image", property, instance) end
	end
	if instance:IsA("BaseScript") then
		addProperty(rows, "Script", "Enabled", instance)
		addProperty(rows, "Script", "Disabled", instance)
		addProperty(rows, "Script", "RunContext", instance)
	end
	if instance:IsA("ValueBase") then addProperty(rows, "Value", "Value", instance) end
	if instance:IsA("ProximityPrompt") then
		for _, property in {"Enabled", "ActionText", "ObjectText", "HoldDuration", "MaxActivationDistance", "RequiresLineOfSight"} do addProperty(rows, "Prompt", property, instance) end
	end
	if instance:IsA("ParticleEmitter") then
		for _, property in {"Enabled", "Rate", "Lifetime", "Speed", "LightEmission", "LightInfluence", "Texture"} do addProperty(rows, "Particles", property, instance) end
	end
	if instance:IsA("RemoteEvent") or instance:IsA("RemoteFunction") then
		addValue(rows, "Network", "RemoteType", instance.ClassName)
	end
end

local function addAttributes(rows: {PropertyRow}, instance: Instance)
	local attributes = instance:GetAttributes()
	local names = {}
	for name in attributes do table.insert(names, name) end
	table.sort(names)
	for _, name in names do addValue(rows, "Attributes", name, attributes[name]) end
end

function InspectorProperties.Snapshot(instance: Instance): any
	local rows: {PropertyRow} = {}
	addCommon(rows, instance)
	addClassProperties(rows, instance)
	addAttributes(rows, instance)
	local ok, fullName = pcall(instance.GetFullName, instance)
	return {
		Name = instance.Name,
		ClassName = instance.ClassName,
		FullName = ok and fullName or instance.Name,
		Properties = rows,
	}
end

function InspectorProperties.FormatValue(value: any): string
	return formatValue(value)
end

return table.freeze(InspectorProperties)

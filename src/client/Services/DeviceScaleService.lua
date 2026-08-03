--!strict
local GuiService = game:GetService("GuiService")
local Workspace = game:GetService("Workspace")

local Service = {}
local BASE = Vector2.new(1280, 720)
local MIN_SCALE = 0.5
local MAX_SCALE = 2.25

local function crispScale(value: number): number
	local step = 0.125
	return math.max(MIN_SCALE, math.floor(value / step + 1e-6) * step)
end

function Service.GetScale(): number
	local camera = Workspace.CurrentCamera
	local viewport = camera and camera.ViewportSize or BASE
	local topLeft = GuiService:GetGuiInset()
	local usable = Vector2.new(math.max(1, viewport.X), math.max(1, viewport.Y - topLeft.Y))
	local scale = math.min(usable.X / BASE.X, usable.Y / BASE.Y)
	return crispScale(math.clamp(scale, MIN_SCALE, MAX_SCALE))
end

function Service.Apply(root: Instance, name: string?, autoBind: boolean?): UIScale
	local scaleName = name or "VTRDeviceScale"
	local scale = root:FindFirstChild(scaleName)
	if not scale or not scale:IsA("UIScale") then
		scale = Instance.new("UIScale")
		scale.Name = scaleName
		scale.Parent = root
	end
	scale.Scale = Service.GetScale()
	local camera = Workspace.CurrentCamera
	if autoBind ~= false and camera and root:GetAttribute("VTRDeviceScaleBound") ~= true then
		root:SetAttribute("VTRDeviceScaleBound", true)
		local connection = camera:GetPropertyChangedSignal("ViewportSize"):Connect(function()
			if scale.Parent then
				scale.Scale = Service.GetScale()
			end
		end)
		root.Destroying:Connect(function()
			connection:Disconnect()
		end)
	end
	return scale
end

return Service

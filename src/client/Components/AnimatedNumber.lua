--!strict

local TweenService = game:GetService("TweenService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Theme = require(ReplicatedStorage.VTR.Shared.Theme)
local UIMotionService = require(script.Parent.Parent.Services.UIMotionService)

local AnimatedNumber = {}
local active = setmetatable({}, {__mode = "k"})

local function commas(value: number): string
	local formatted = tostring(math.floor(value + 0.5))
	repeat
		local nextValue, substitutions = formatted:gsub("^(-?%d+)(%d%d%d)", "%1,%2")
		formatted = nextValue
	until substitutions == 0
	return formatted
end

local function format(value: number, prefix: string, suffix: string, decimals: number): string
	local text = if decimals > 0 then string.format("%." .. decimals .. "f", value) else commas(value)
	return prefix .. text .. suffix
end

function AnimatedNumber.play(label: TextLabel, target: number, options: any?)
	options = options or {}
	local previous = tonumber(label:GetAttribute("VTRAnimatedValue"))
	local from = tonumber(options.From)
	if from == nil then from = previous or target end
	label:SetAttribute("VTRAnimatedValue", target)
	local prefix = options.Prefix or ""
	local suffix = options.Suffix or ""
	local decimals = options.Decimals or 0
	local running = active[label]
	if running then
		running.Tween:Cancel()
		running.Connection:Disconnect()
		running.Driver:Destroy()
		active[label] = nil
	end
	if UIMotionService.IsReduced() or from == target then
		label.Text = format(target, prefix, suffix, decimals)
		return nil
	end
	local driver = Instance.new("NumberValue")
	driver.Value = from
	local function render()
		if label.Parent then label.Text = format(driver.Value, prefix, suffix, decimals) end
	end
	local connection = driver.Changed:Connect(render)
	render()
	local tween = TweenService:Create(driver, TweenInfo.new(options.Duration or Theme.Animation.Emphasis, Theme.Animation.EasingStyle, Theme.Animation.EasingDirection), {Value = target})
	active[label] = {Tween = tween, Driver = driver, Connection = connection}
	tween.Completed:Once(function()
		if active[label] and active[label].Tween == tween then active[label] = nil end
		connection:Disconnect()
		driver:Destroy()
	end)
	tween:Play()
	return tween
end

AnimatedNumber.format = commas
return AnimatedNumber

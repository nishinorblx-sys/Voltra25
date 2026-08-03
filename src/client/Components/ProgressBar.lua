--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Theme = require(ReplicatedStorage.VTR.Shared.Theme)
local UIMotionService = require(script.Parent.Parent.Services.UIMotionService)

local ProgressBar = {}

function ProgressBar.new(value: number, color: Color3?): Frame
	value = math.clamp(value, 0, 1)
	local track = Instance.new("Frame")
	track.Name = "ProgressBar"
	track.BackgroundColor3 = Color3.fromHex("2B2E29")
	track.BorderSizePixel = 0
	track.Size = UDim2.new(1, 0, 0, 6)
	track:SetAttribute("Value", value)
	local trackCorner = Instance.new("UICorner")
	trackCorner.CornerRadius = UDim.new(1, 0)
	trackCorner.Parent = track
	local fill = Instance.new("Frame")
	fill.Name = "Fill"
	fill.BackgroundColor3 = color or Theme.Colors.Electric
	fill.BorderSizePixel = 0
	fill.Size = UDim2.fromScale(value, 1)
	fill.Parent = track
	local fillCorner = trackCorner:Clone()
	fillCorner.Parent = fill
	return track
end

function ProgressBar.set(track: Frame, value: number, animate: boolean?)
	value = math.clamp(value, 0, 1)
	track:SetAttribute("Value", value)
	local fill = track:FindFirstChild("Fill") :: Frame?
	if not fill then return end
	if animate == false or UIMotionService.IsReduced() then
		UIMotionService.Cancel(fill, "value")
		fill.Size = UDim2.fromScale(value, 1)
	else
		UIMotionService.Tween(fill, "value", {Size = UDim2.fromScale(value, 1)}, "Standard")
	end
end

return ProgressBar

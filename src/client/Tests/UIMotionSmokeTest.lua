--!strict

local RunService = game:GetService("RunService")

local UIMotionService = require(script.Parent.Parent.Services.UIMotionService)

local SmokeTest = {}

function SmokeTest.Run(parent: Instance)
	assert(RunService:IsStudio(), "UIMotionSmokeTest is Studio-only")
	local frame = Instance.new("Frame")
	frame.Name = "UIMotionSmokeTarget"
	frame.BackgroundTransparency = 0
	frame.Parent = parent

	local firstCompleted = false
	local secondCompleted = false
	UIMotionService.Tween(frame, "sameChannel", {BackgroundTransparency = .4}, "Standard", function(completed)
		firstCompleted = completed
	end)
	UIMotionService.Tween(frame, "sameChannel", {BackgroundTransparency = .8}, "Instant", function(completed)
		secondCompleted = completed
	end)

	local firstToken = UIMotionService.NextToken(frame)
	local secondToken = UIMotionService.NextToken(frame)
	assert(not UIMotionService.IsLatest(frame, firstToken), "stale token remained current")
	assert(UIMotionService.IsLatest(frame, secondToken), "latest token was not current")

	task.wait()
	assert(not firstCompleted, "cancelled tween reported completion")
	assert(secondCompleted, "replacement tween did not complete")
	UIMotionService.CancelAll(frame)
	frame:Destroy()
	return true
end

return SmokeTest

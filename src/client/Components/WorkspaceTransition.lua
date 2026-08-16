--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Theme = require(ReplicatedStorage.VTR.Shared.Theme)
local UIMotionService = require(script.Parent.Parent.Services.UIMotionService)

local WorkspaceTransition = {}

function WorkspaceTransition.Incoming(page: GuiObject, resting: UDim2, direction: number)
	UIMotionService.CancelAll(page)
	page.Visible = true
	if UIMotionService.IsReduced() then
		page.Position = resting
	else
		page.Position = resting + UDim2.fromOffset(direction * Theme.Animation.PageOffset, 0)
	end
end

function WorkspaceTransition.Outgoing(page: GuiObject, resting: UDim2, direction: number): UDim2
	UIMotionService.CancelAll(page)
	if UIMotionService.IsReduced() then return resting end
	return resting - UDim2.fromOffset(direction * Theme.Animation.ContentOffset, 0)
end

function WorkspaceTransition.Play(page: GuiObject, resting: UDim2, callback: ((boolean) -> ())?)
	UIMotionService.Tween(page, "workspace", {Position = resting}, "Page", callback)
end

return WorkspaceTransition

--!strict

local AmbientVisualController = require(script.Parent.Parent.Services.AmbientVisualController)

local BackgroundEffects = {}

function BackgroundEffects.new(parent: Instance): Frame
	return AmbientVisualController.new(parent).Root
end

return BackgroundEffects

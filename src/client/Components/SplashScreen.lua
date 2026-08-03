--!strict

local LoadingScreen = require(script.Parent.LoadingScreen)

local SplashScreen = {}

function SplashScreen.new(parent: Instance): Frame
	return LoadingScreen.new(parent, "CONNECTING TO VOLTRA SERVICES")
end

function SplashScreen.complete(group: Frame)
	LoadingScreen.complete(group)
end

return SplashScreen

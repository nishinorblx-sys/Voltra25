--!strict

local Config = {}

Config.SampleMatchSeconds = 6
Config.RollingWindowSeconds = 90
Config.SmoothingPrevious = 0.48
Config.SmoothingIncoming = 0.52
Config.BigEventSmoothingPrevious = 0.08
Config.BigEventSmoothingIncoming = 0.92
Config.MaxPressure = 1
Config.MaxSamples = 96

Config.EventWeights = table.freeze({
	DefensiveThirdPossession = 0.08,
	MidfieldPossession = 0.17,
	OpponentHalfPossession = 0.2,
	FinalThirdPossession = 0.23,
	BoxEntry = 0.25,
	ProgressivePass = 0.22,
	SuccessfulDribble = 0.2,
	PassIntoBox = 0.28,
	CrossAttempt = 0.24,
	CrossCompleted = 0.32,
	Shot = 0.42,
	ShotInsideBox = 0.48,
	ShotOnTarget = 0.52,
	SavedShotClose = 0.8,
	SavedShotFar = 0.5,
	BigChanceCreated = 0.72,
	Goal = 1,
	Corner = 0.26,
	FreeKickNearBox = 0.28,
	HighBallWin = 0.18,
})

Config.MajorEvents = table.freeze({
	Goal = true,
	SavedShotClose = true,
	BigChanceCreated = true,
	Penalty = true,
})

Config.MarkerEvents = table.freeze({
	Goal = "Goal",
	YellowCard = "YellowCard",
	RedCard = "RedCard",
	Penalty = "Penalty",
	Substitution = "Substitution",
})

return table.freeze(Config)

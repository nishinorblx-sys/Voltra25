--!strict

local Config = {}

local function frozen(values: any): any
	return table.freeze(values)
end

local function environment(values: any): any
	return frozen({
		Name = values.Name,
		WallColor = Color3.fromHex(values.WallColor),
		WallSecondary = Color3.fromHex(values.WallSecondary),
		PanelColor = Color3.fromHex(values.PanelColor),
		FloorColor = Color3.fromHex(values.FloorColor),
		PortalCore = Color3.fromHex(values.PortalCore),
		PortalEdge = Color3.fromHex(values.PortalEdge),
		KeyLightColor = Color3.fromHex(values.KeyLightColor or "FFF4E2"),
		FillLightColor = Color3.fromHex(values.FillLightColor or "E8F4FF"),
		RimLightColor = Color3.fromHex(values.RimLightColor or values.AccentPrimary),
		AccentPrimary = Color3.fromHex(values.AccentPrimary),
		AccentSecondary = Color3.fromHex(values.AccentSecondary),
		TextColor = Color3.fromHex(values.TextColor or "FFFFFF"),
		Ambient = Color3.fromHex(values.Ambient),
		OutdoorAmbient = Color3.fromHex(values.OutdoorAmbient),
		Exposure = values.Exposure,
		BloomIntensity = values.BloomIntensity,
		AtmosphereColor = Color3.fromHex(values.AtmosphereColor),
		FloorPattern = values.FloorPattern,
		PortalPattern = values.PortalPattern,
		ParticleStyle = values.ParticleStyle,
		BeamStyle = values.BeamStyle,
		ShockwaveStyle = values.ShockwaveStyle,
		ConfettiStyle = values.ConfettiStyle,
		CameraImpactScale = values.CameraImpactScale,
	})
end

Config.Colors = frozen({
	ViewportBackground = Color3.fromHex("151A1D"),
	Runway = Color3.fromHex("252D31"),
	TunnelWall = Color3.fromHex("343E43"),
	BackWall = Color3.fromHex("293238"),
	WarmKey = Color3.fromHex("FFF2D8"),
	Voltra = Color3.fromHex("A8FF2E"),
})

Config.EnvironmentProfiles = frozen({
	Starter = environment({ Name = "STARTER SIGNAL", WallColor = "30383A", WallSecondary = "465155", PanelColor = "596469", FloorColor = "252D30", PortalCore = "F6FFF2", PortalEdge = "9FEA62", AccentPrimary = "A8FF2E", AccentSecondary = "FFFFFF", Ambient = "273032", OutdoorAmbient = "182022", Exposure = 0.08, BloomIntensity = 0.16, AtmosphereColor = "AFC4B5", FloorPattern = "Guides", PortalPattern = "Pulse", ParticleStyle = "Clean", BeamStyle = "Soft", ShockwaveStyle = "Line", ConfettiStyle = "None", CameraImpactScale = 0.25 }),
	Common = environment({ Name = "COMMON SIGNAL", WallColor = "363C3E", WallSecondary = "50585B", PanelColor = "687174", FloorColor = "2A3032", PortalCore = "FFFFFF", PortalEdge = "B8C4C8", AccentPrimary = "DCE5E7", AccentSecondary = "A8FF2E", Ambient = "2A3032", OutdoorAmbient = "1B2022", Exposure = 0.09, BloomIntensity = 0.14, AtmosphereColor = "C5D0D2", FloorPattern = "Guides", PortalPattern = "Pulse", ParticleStyle = "Clean", BeamStyle = "Soft", ShockwaveStyle = "Line", ConfettiStyle = "None", CameraImpactScale = 0.24 }),
	Bronze = environment({ Name = "BRONZE CURRENT", WallColor = "4B3328", WallSecondary = "67452F", PanelColor = "8A5B36", FloorColor = "38271F", PortalCore = "FFF1DA", PortalEdge = "D98946", AccentPrimary = "D98946", AccentSecondary = "FFC779", Ambient = "392B25", OutdoorAmbient = "241A16", Exposure = 0.12, BloomIntensity = 0.2, AtmosphereColor = "E0A26A", FloorPattern = "CopperWave", PortalPattern = "Aperture", ParticleStyle = "Embers", BeamStyle = "Warm", ShockwaveStyle = "CopperRing", ConfettiStyle = "Fragments", CameraImpactScale = 0.38 }),
	Silver = environment({ Name = "SILVER CURRENT", WallColor = "48555D", WallSecondary = "63717A", PanelColor = "82919A", FloorColor = "303A40", PortalCore = "FFFFFF", PortalEdge = "BDEFFF", AccentPrimary = "DCE9EE", AccentSecondary = "85DEFF", Ambient = "303B41", OutdoorAmbient = "1D282E", Exposure = 0.14, BloomIntensity = 0.2, AtmosphereColor = "BCE9F8", FloorPattern = "FrostLines", PortalPattern = "MetalPulse", ParticleStyle = "FrostSparks", BeamStyle = "Crisp", ShockwaveStyle = "SilverRing", ConfettiStyle = "Fragments", CameraImpactScale = 0.4 }),
	Gold = environment({ Name = "GOLD CURRENT", WallColor = "5C4927", WallSecondary = "7A622C", PanelColor = "A58432", FloorColor = "3B321F", PortalCore = "FFF7D6", PortalEdge = "FFD75B", AccentPrimary = "F2C94C", AccentSecondary = "FFF2B0", Ambient = "403724", OutdoorAmbient = "282117", Exposure = 0.15, BloomIntensity = 0.24, AtmosphereColor = "F3D77B", FloorPattern = "GoldWave", PortalPattern = "Radiant", ParticleStyle = "GoldDust", BeamStyle = "Flood", ShockwaveStyle = "GoldRing", ConfettiStyle = "GoldFragments", CameraImpactScale = 0.5 }),
	Rare = environment({ Name = "RARE CURRENT", WallColor = "244A6B", WallSecondary = "286A8C", PanelColor = "2588B5", FloorColor = "19384E", PortalCore = "E9FDFF", PortalEdge = "31D8FF", AccentPrimary = "2F8DFF", AccentSecondary = "54F2FF", Ambient = "233E53", OutdoorAmbient = "142B3B", Exposure = 0.14, BloomIntensity = 0.28, AtmosphereColor = "56C6E8", FloorPattern = "BlueCircuit", PortalPattern = "Angular", ParticleStyle = "IonSparks", BeamStyle = "CyanPrism", ShockwaveStyle = "BlueRing", ConfettiStyle = "BlueFragments", CameraImpactScale = 0.58 }),
	Elite = environment({ Name = "ELITE CURRENT", WallColor = "4C2B64", WallSecondary = "67337D", PanelColor = "8844A7", FloorColor = "32203F", PortalCore = "FFF2FF", PortalEdge = "D455FF", AccentPrimary = "9D52FF", AccentSecondary = "FF5BC8", Ambient = "3A2948", OutdoorAmbient = "25192F", Exposure = 0.14, BloomIntensity = 0.31, AtmosphereColor = "C184E1", FloorPattern = "Prism", PortalPattern = "DualRing", ParticleStyle = "PrismSparks", BeamStyle = "Prism", ShockwaveStyle = "PurpleDualRing", ConfettiStyle = "PrismFragments", CameraImpactScale = 0.66 }),
	Legendary = environment({ Name = "LEGENDARY CURRENT", WallColor = "625A47", WallSecondary = "82765A", PanelColor = "B8A77D", FloorColor = "3B382F", PortalCore = "FFFFFF", PortalEdge = "FFE59A", AccentPrimary = "EBCB74", AccentSecondary = "FFF7D6", Ambient = "49443A", OutdoorAmbient = "2C2922", Exposure = 0.18, BloomIntensity = 0.34, AtmosphereColor = "F3E5B7", FloorPattern = "LightRays", PortalPattern = "BroadRays", ParticleStyle = "GoldFragments", BeamStyle = "Heavenly", ShockwaveStyle = "IvoryRing", ConfettiStyle = "SlowGold", CameraImpactScale = 0.72 }),
	Icon = environment({ Name = "ICON CURRENT", WallColor = "3C3A34", WallSecondary = "625A48", PanelColor = "9A875D", FloorColor = "292A27", PortalCore = "FFFDF2", PortalEdge = "DDBD66", AccentPrimary = "D6B65E", AccentSecondary = "FFF4C9", Ambient = "3E3B33", OutdoorAmbient = "26241F", Exposure = 0.2, BloomIntensity = 0.36, AtmosphereColor = "E7D39B", FloorPattern = "Prestige", PortalPattern = "Columns", ParticleStyle = "CameraFlashes", BeamStyle = "Prestige", ShockwaveStyle = "GoldCrest", ConfettiStyle = "LuxuryGold", CameraImpactScale = 0.82 }),
	Mythic = environment({ Name = "MYTHIC CURRENT", WallColor = "552039", WallSecondary = "76284D", PanelColor = "A82D62", FloorColor = "351629", PortalCore = "FFF4FA", PortalEdge = "FF3B83", AccentPrimary = "FF315F", AccentSecondary = "FF62D0", Ambient = "47243A", OutdoorAmbient = "2C1524", Exposure = 0.18, BloomIntensity = 0.4, AtmosphereColor = "D34D86", FloorPattern = "StormGrid", PortalPattern = "StormAperture", ParticleStyle = "CrimsonStorm", BeamStyle = "MagentaStorm", ShockwaveStyle = "LayeredStorm", ConfettiStyle = "MythicFragments", CameraImpactScale = 1 }),
})

Config.SpecialEnvironmentProfiles = frozen({
	["Team of the Week"] = environment({ Name = "WEEKLY CURRENT", WallColor = "3D3820", WallSecondary = "5D5226", PanelColor = "85712D", FloorColor = "27271D", PortalCore = "FFFFE9", PortalEdge = "E9C84A", AccentPrimary = "E9C84A", AccentSecondary = "A8FF2E", Ambient = "393727", OutdoorAmbient = "202018", Exposure = 0.14, BloomIntensity = 0.28, AtmosphereColor = "C9BE69", FloorPattern = "Chevron", PortalPattern = "WeeklyBars", ParticleStyle = "GoldDust", BeamStyle = "Crisp", ShockwaveStyle = "GoldRing", ConfettiStyle = "GoldFragments", CameraImpactScale = 0.6 }),
	["Rising Star"] = environment({ Name = "RISING CURRENT", WallColor = "2E4560", WallSecondary = "493A69", PanelColor = "4D78A0", FloorColor = "223243", PortalCore = "FFFFFF", PortalEdge = "80E5FF", AccentPrimary = "78D8FF", AccentSecondary = "E875FF", Ambient = "2E3B51", OutdoorAmbient = "1C2635", Exposure = 0.15, BloomIntensity = 0.3, AtmosphereColor = "8DC5EF", FloorPattern = "StarRays", PortalPattern = "Rising", ParticleStyle = "StarSparks", BeamStyle = "CyanPrism", ShockwaveStyle = "StarRing", ConfettiStyle = "PrismFragments", CameraImpactScale = 0.64 }),
	["Voltra Hero"] = environment({ Name = "VOLTRA HERO", WallColor = "4D3523", WallSecondary = "704529", PanelColor = "9A5A33", FloorColor = "30261D", PortalCore = "F8FFE9", PortalEdge = "A8FF2E", AccentPrimary = "FF7B4F", AccentSecondary = "A8FF2E", Ambient = "3D3426", OutdoorAmbient = "242016", Exposure = 0.16, BloomIntensity = 0.32, AtmosphereColor = "C4A56A", FloorPattern = "HeroBolt", PortalPattern = "HeroGate", ParticleStyle = "EmberVolt", BeamStyle = "Warm", ShockwaveStyle = "HeroRing", ConfettiStyle = "Fragments", CameraImpactScale = 0.72 }),
	Hero = environment({ Name = "VOLTRA HERO", WallColor = "4D3523", WallSecondary = "704529", PanelColor = "9A5A33", FloorColor = "30261D", PortalCore = "F8FFE9", PortalEdge = "A8FF2E", AccentPrimary = "FF7B4F", AccentSecondary = "A8FF2E", Ambient = "3D3426", OutdoorAmbient = "242016", Exposure = 0.16, BloomIntensity = 0.32, AtmosphereColor = "C4A56A", FloorPattern = "HeroBolt", PortalPattern = "HeroGate", ParticleStyle = "EmberVolt", BeamStyle = "Warm", ShockwaveStyle = "HeroRing", ConfettiStyle = "Fragments", CameraImpactScale = 0.72 }),
	Champion = environment({ Name = "CHAMPION CURRENT", WallColor = "57451F", WallSecondary = "806225", PanelColor = "AA8131", FloorColor = "332B1A", PortalCore = "FFFFFF", PortalEdge = "FFD95A", AccentPrimary = "FFD24A", AccentSecondary = "FFFFFF", Ambient = "413822", OutdoorAmbient = "272116", Exposure = 0.17, BloomIntensity = 0.32, AtmosphereColor = "E3C05E", FloorPattern = "CrownLines", PortalPattern = "FloodGate", ParticleStyle = "GoldDust", BeamStyle = "Flood", ShockwaveStyle = "GoldRing", ConfettiStyle = "GoldFragments", CameraImpactScale = 0.7 }),
	Event = environment({ Name = "EVENT CURRENT", WallColor = "244C50", WallSecondary = "334C72", PanelColor = "397E82", FloorColor = "1B353B", PortalCore = "F4FFFF", PortalEdge = "55F2D2", AccentPrimary = "55F2D2", AccentSecondary = "839DFF", Ambient = "294149", OutdoorAmbient = "182832", Exposure = 0.15, BloomIntensity = 0.3, AtmosphereColor = "76BFD0", FloorPattern = "Prism", PortalPattern = "EventGate", ParticleStyle = "PrismSparks", BeamStyle = "Prism", ShockwaveStyle = "PrismRing", ConfettiStyle = "PrismFragments", CameraImpactScale = 0.65 }),
	Spark = environment({ Name = "SPARK CURRENT", WallColor = "244C50", WallSecondary = "334C72", PanelColor = "397E82", FloorColor = "1B353B", PortalCore = "F4FFFF", PortalEdge = "55F2D2", AccentPrimary = "55F2D2", AccentSecondary = "A8FF2E", Ambient = "294149", OutdoorAmbient = "182832", Exposure = 0.15, BloomIntensity = 0.3, AtmosphereColor = "76BFD0", FloorPattern = "SparkGrid", PortalPattern = "SparkGate", ParticleStyle = "PrismSparks", BeamStyle = "CyanPrism", ShockwaveStyle = "PrismRing", ConfettiStyle = "PrismFragments", CameraImpactScale = 0.65 }),
	Electrum = environment({ Name = "ELECTRUM CURRENT", WallColor = "4C4658", WallSecondary = "5D6870", PanelColor = "77888E", FloorColor = "2E303C", PortalCore = "FFFFFF", PortalEdge = "E8D27A", AccentPrimary = "E8D27A", AccentSecondary = "80F7FF", Ambient = "3A3D49", OutdoorAmbient = "232631", Exposure = 0.16, BloomIntensity = 0.31, AtmosphereColor = "B8C5C8", FloorPattern = "Circuit", PortalPattern = "Electrum", ParticleStyle = "IonSparks", BeamStyle = "CyanPrism", ShockwaveStyle = "DualMetal", ConfettiStyle = "Fragments", CameraImpactScale = 0.68 }),
	Limited = environment({ Name = "LIMITED CURRENT", WallColor = "542039", WallSecondary = "722A4C", PanelColor = "94385C", FloorColor = "321823", PortalCore = "FFF6DB", PortalEdge = "FF5C91", AccentPrimary = "FF5C91", AccentSecondary = "FFE45C", Ambient = "432537", OutdoorAmbient = "291724", Exposure = 0.17, BloomIntensity = 0.36, AtmosphereColor = "CE668A", FloorPattern = "Facet", PortalPattern = "LimitedGate", ParticleStyle = "MagentaLightning", BeamStyle = "MagentaStorm", ShockwaveStyle = "LayeredStorm", ConfettiStyle = "LuxuryGold", CameraImpactScale = 0.86 }),
	Storm = environment({ Name = "STORM CURRENT", WallColor = "4C203B", WallSecondary = "6E294E", PanelColor = "94305F", FloorColor = "2D1729", PortalCore = "FFF8FC", PortalEdge = "FF3B83", AccentPrimary = "FF315F", AccentSecondary = "6FE8FF", Ambient = "40253A", OutdoorAmbient = "281725", Exposure = 0.18, BloomIntensity = 0.4, AtmosphereColor = "C85389", FloorPattern = "StormGrid", PortalPattern = "StormAperture", ParticleStyle = "CrimsonStorm", BeamStyle = "MagentaStorm", ShockwaveStyle = "LayeredStorm", ConfettiStyle = "MythicFragments", CameraImpactScale = 1 }),
	Mythic = environment({ Name = "MYTHIC CURRENT", WallColor = "552039", WallSecondary = "76284D", PanelColor = "A82D62", FloorColor = "351629", PortalCore = "FFF4FA", PortalEdge = "FF3B83", AccentPrimary = "FF315F", AccentSecondary = "FF62D0", Ambient = "47243A", OutdoorAmbient = "2C1524", Exposure = 0.18, BloomIntensity = 0.4, AtmosphereColor = "D34D86", FloorPattern = "StormGrid", PortalPattern = "StormAperture", ParticleStyle = "CrimsonStorm", BeamStyle = "MagentaStorm", ShockwaveStyle = "LayeredStorm", ConfettiStyle = "MythicFragments", CameraImpactScale = 1 }),
})

Config.NeutralEnvironment = environment({ Name = "VOLTRA PLAYER REVEAL", WallColor = "343E43", WallSecondary = "4A575D", PanelColor = "5C6A70", FloorColor = "293236", PortalCore = "EFFFF2", PortalEdge = "9FEA62", AccentPrimary = "A8FF2E", AccentSecondary = "FFFFFF", Ambient = "2B3438", OutdoorAmbient = "192226", Exposure = 0.08, BloomIntensity = 0.16, AtmosphereColor = "A9BBB0", FloorPattern = "Guides", PortalPattern = "Standby", ParticleStyle = "Clean", BeamStyle = "Soft", ShockwaveStyle = "Line", ConfettiStyle = "None", CameraImpactScale = 0.2 })

Config.TierProfiles = frozen({
	QuickReveal = frozen({ RoomIntensity = 0.76, PortalScale = 1, HaloScale = 0.7, SideDisplayCount = 2, MajorTransformations = 1, FinalCardX = 0.5, FinalHoldMinimum = 0.58 }),
	Spotlight = frozen({ RoomIntensity = 0.9, PortalScale = 1.08, HaloScale = 0.9, SideDisplayCount = 3, MajorTransformations = 1, FinalCardX = 0.5, FinalHoldMinimum = 0.9 }),
	Walkout = frozen({ RoomIntensity = 1, PortalScale = 1.14, HaloScale = 1, SideDisplayCount = 3, MajorTransformations = 2, FinalCardX = 0.75, FinalHoldMinimum = 1.35 }),
	SuperWalkout = frozen({ RoomIntensity = 1.12, PortalScale = 1.24, HaloScale = 1.12, SideDisplayCount = 3, MajorTransformations = 3, FinalCardX = 0.75, FinalHoldMinimum = 1.75 }),
})

Config.Visibility = frozen({
	DarkTransitionMaximum = 0.1,
	InitialRoomIntensity = 0.42,
	MinimumSurfaceChannel = 24,
	FogStart = 88,
	FogEnd = 250,
	VignetteEdgeTransparency = 0.82,
	VignetteCenterTransparency = 1,
	CardSafeTop = 0.09,
	CardSafeBottom = 0.91,
})

Config.QualityProfiles = frozen({
	Low = frozen({ Name = "Low", DecorativeWallPanels = 2, FloorPulseSegments = 4, HaloSegments = 4, SparkNodes = 12, ConfettiNodes = 12, MovingSpots = 0, ShadowLights = 1, ParticleScale = 0.35, Max3DParts = 48, MaxLights = 7 }),
	Medium = frozen({ Name = "Medium", DecorativeWallPanels = 3, FloorPulseSegments = 6, HaloSegments = 6, SparkNodes = 24, ConfettiNodes = 24, MovingSpots = 1, ShadowLights = 2, ParticleScale = 0.65, Max3DParts = 55, MaxLights = 9 }),
	High = frozen({ Name = "High", DecorativeWallPanels = 4, FloorPulseSegments = 8, HaloSegments = 8, SparkNodes = 36, ConfettiNodes = 42, MovingSpots = 2, ShadowLights = 4, ParticleScale = 1, Max3DParts = 60, MaxLights = 12 }),
})

Config.Scene = frozen({
	RoomWidth = 36,
	RoomDepth = 82,
	WallX = 18,
	CeilingY = 20.5,
	RunwayWidth = 26,
	RunwayY = -2.2,
	RunwayHeight = 0.24,
	StageY = -1.88,
	StageHeight = 0.48,
	PortalZ = 30,
	PortalX = 0,
	HeroZ = 9.8,
	HeroPlayerX = -1.2,
	CardScreenCenterX = 0.75,
	CluePanelX = 0.035,
	CluePanelY = 0.5,
	CluePanelWidth = 0.22,
	CluePanelHeight = 0.26,
	VignetteTransparency = 0.82,
	VignetteCenterTransparency = 1,
	NormalVisibleTransparency = 0,
	SilhouetteTransparency = 0,
	HiddenTransparency = 1,
	HumanoidRootTransparency = 1,
})

Config.LightingPhases = frozen({
	Blackout = frozen({ Ambient = Color3.fromRGB(24, 28, 30), Brightness = 2.05, Exposure = 0.02, LightColor = Color3.fromRGB(190, 210, 196), Light = 0.34 }),
	RoomWake = frozen({ Ambient = Color3.fromRGB(30, 35, 38), Brightness = 2.28, Exposure = 0.07, LightColor = Color3.fromRGB(220, 232, 222), Light = 0.48 }),
	TunnelIgnition = frozen({ Ambient = Color3.fromRGB(30, 35, 38), Brightness = 2.28, Exposure = 0.07, LightColor = Color3.fromRGB(220, 232, 222), Light = 0.48 }),
	CapsuleEntrance = frozen({ Ambient = Color3.fromRGB(32, 37, 40), Brightness = 2.38, Exposure = 0.1, LightColor = Color3.fromRGB(238, 238, 224), Light = 0.56 }),
	PackEntrance = frozen({ Ambient = Color3.fromRGB(32, 37, 40), Brightness = 2.38, Exposure = 0.1, LightColor = Color3.fromRGB(238, 238, 224), Light = 0.56 }),
	RarityTakeover = frozen({ Ambient = Color3.fromRGB(34, 39, 42), Brightness = 2.46, Exposure = 0.13, LightColor = Color3.fromRGB(245, 244, 232), Light = 0.65 }),
	PortalCharge = frozen({ Ambient = Color3.fromRGB(35, 40, 43), Brightness = 2.5, Exposure = 0.15, LightColor = Color3.fromRGB(250, 248, 238), Light = 0.72 }),
	EnergyCharge = frozen({ Ambient = Color3.fromRGB(35, 40, 43), Brightness = 2.5, Exposure = 0.15, LightColor = Color3.fromRGB(250, 248, 238), Light = 0.72 }),
	Silhouette = frozen({ Ambient = Color3.fromRGB(35, 41, 44), Brightness = 2.52, Exposure = 0.16, LightColor = Color3.fromRGB(255, 250, 238), Light = 0.78 }),
	Walkout = frozen({ Ambient = Color3.fromRGB(37, 43, 46), Brightness = 2.58, Exposure = 0.17, LightColor = Color3.fromRGB(255, 248, 230), Light = 0.84 }),
	Celebration = frozen({ Ambient = Color3.fromRGB(39, 45, 48), Brightness = 2.62, Exposure = 0.19, LightColor = Color3.fromRGB(255, 250, 235), Light = 0.91 }),
	CardMaterialize = frozen({ Ambient = Color3.fromRGB(39, 45, 48), Brightness = 2.62, Exposure = 0.19, LightColor = Color3.fromRGB(255, 250, 235), Light = 0.93 }),
	RatingReveal = frozen({ Ambient = Color3.fromRGB(41, 47, 50), Brightness = 2.68, Exposure = 0.2, LightColor = Color3.fromRGB(255, 252, 240), Light = 1 }),
	HeroHold = frozen({ Ambient = Color3.fromRGB(40, 46, 49), Brightness = 2.62, Exposure = 0.18, LightColor = Color3.fromRGB(255, 250, 236), Light = 0.94 }),
})

Config.GlobalLighting = frozen({
	Brightness = 2.38,
	Ambient = Color3.fromRGB(32, 36, 39),
	OutdoorAmbient = Color3.fromRGB(18, 21, 23),
	EnvironmentDiffuseScale = 0.5,
	EnvironmentSpecularScale = 0.78,
	ExposureCompensation = 0.1,
	BloomIntensity = 0.22,
	BloomSize = 18,
	BloomThreshold = 1.7,
	ColorCorrectionBrightness = 0.04,
	ColorCorrectionContrast = 0.1,
	ColorCorrectionSaturation = 0.05,
	AtmosphereDensity = 0.024,
	AtmosphereHaze = 0.08,
})

Config.Shots = frozen({
	Start = frozen({ Position = Vector3.new(0, 7.1, -31), Target = Vector3.new(0, 3.8, 12), FOV = 46, Duration = 0.3 }),
	RoomWake = frozen({ Position = Vector3.new(0, 6.5, -29), Target = Vector3.new(0, 3.7, 13), FOV = 44, Duration = 0.38 }),
	Tunnel = frozen({ Position = Vector3.new(0, 6.2, -27), Target = Vector3.new(0, 3.4, 13), FOV = 43, Duration = 0.48 }),
	PackEntrance = frozen({ Position = Vector3.new(-1.3, 5.5, -23), Target = Vector3.new(0, 2.6, 1), FOV = 41, Duration = 0.42 }),
	Charge = frozen({ Position = Vector3.new(1.2, 5.2, -20), Target = Vector3.new(0, 2.8, 2), FOV = 39, Duration = 0.46 }),
	RarityTakeover = frozen({ Position = Vector3.new(0, 5.7, -21), Target = Vector3.new(0, 3.2, 10), FOV = 39, Duration = 0.34 }),
	Rupture = frozen({ Position = Vector3.new(0, 5, -18), Target = Vector3.new(0, 2.8, 3), FOV = 37, Duration = 0.18 }),
	Silhouette = frozen({ Position = Vector3.new(0.8, 4.8, 13), Target = Vector3.new(0, 3.2, 30), FOV = 38, Duration = 0.36 }),
	WalkStart = frozen({ Position = Vector3.new(4.2, 4.8, 13.5), Target = Vector3.new(0, 2.8, 25), FOV = 37, Duration = 0.32 }),
	WalkMid = frozen({ Position = Vector3.new(3.2, 4.7, 1.5), Target = Vector3.new(-0.4, 2.8, 14), FOV = 35, Duration = 0.38 }),
	WalkEnd = frozen({ Position = Vector3.new(2.5, 4.6, -4), Target = Vector3.new(-0.7, 2.7, 10), FOV = 34, Duration = 0.38 }),
	CelebrationLow = frozen({ Position = Vector3.new(-5.2, 3.1, -2.2), Target = Vector3.new(-0.8, 2.6, 10), FOV = 34, Duration = 0.86 }),
	CelebrationSide = frozen({ Position = Vector3.new(6.2, 4.2, 0.5), Target = Vector3.new(-0.8, 2.8, 10), FOV = 34, Duration = 0.98 }),
	Hero = frozen({ Position = Vector3.new(4.7, 4.3, -5.5), Target = Vector3.new(-0.8, 2.7, 10), FOV = 33, Duration = 0.65 }),
	Card = frozen({ Position = Vector3.new(5.5, 4.3, -9), Target = Vector3.new(0.5, 2.8, 10), FOV = 33, Duration = 0.46 }),
	ResultsTransition = frozen({ Position = Vector3.new(0, 6, -25), Target = Vector3.new(0, 3.2, 11), FOV = 42, Duration = 0.3 }),
})

Config.LightStations = frozen({ -16, -9, -2, 5, 12, 19 })
Config.RunwaySegments = frozen({ -18, -9, 0, 9, 18, 27 })

function Config.ResolveEnvironment(card: any): any
	local cardType = tostring(card and (card.CardType or card.cardType or card.Type) or "Base")
	local rarity = tostring(card and (card.Rarity or card.rarity) or "Starter")
	return Config.SpecialEnvironmentProfiles[cardType] or Config.EnvironmentProfiles[rarity] or Config.EnvironmentProfiles.Common
end

function Config.ResolveTier(tierName: string?): any
	return Config.TierProfiles[tostring(tierName or "QuickReveal")] or Config.TierProfiles.QuickReveal
end

function Config.ResolveQuality(requested: string?, reducedMotion: boolean?): any
	local name = requested
	if not name or Config.QualityProfiles[name] == nil then
		local attribute = workspace:GetAttribute("VTRPackPresentationQuality")
		name = type(attribute) == "string" and attribute or "High"
	end
	if reducedMotion == true and name == "High" then name = "Medium" end
	return Config.QualityProfiles[name] or Config.QualityProfiles.High
end

function Config.SurfaceY(surface: string): number
	if surface == "Stage" then return Config.Scene.StageY + Config.Scene.StageHeight * 0.5 end
	return Config.Scene.RunwayY + Config.Scene.RunwayHeight * 0.5
end

function Config.CluePanelBounds(): any
	local scene = Config.Scene
	return { X = scene.CluePanelX, Y = scene.CluePanelY, Width = scene.CluePanelWidth, Height = scene.CluePanelHeight }
end

function Config.HeroLayout(): any
	return { PlayerScreenCenterX = 0.44, CardScreenCenterX = Config.Scene.CardScreenCenterX, CardMinClearance = 0.25 }
end

function Config.PairedLightStationCount(): (number, number)
	return #Config.LightStations, #Config.LightStations
end

function Config.LineBandForNormalVignette(): any
	return { EdgeTransparency = Config.Scene.VignetteTransparency, CenterTransparency = Config.Scene.VignetteCenterTransparency }
end

function Config.PackEntrance(startZ: number?, endZ: number?): any
	local start = tonumber(startZ) or 24
	local finish = tonumber(endZ) or -1
	return { Start = Vector3.new(0, 1.25, start), Finish = Vector3.new(0, 1.25, finish), TravelDistance = math.abs(start - finish) }
end

return table.freeze(Config)

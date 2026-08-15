--!strict

local RunService = game:GetService("RunService")

local Service = {}

local function card(name: string, rarity: string, overall: number, position: string, nation: string, cardType: string?): any
	local id = "studio_preview_" .. string.lower(rarity) .. "_" .. tostring(overall)
	return {
		Id = id,
		cardInstanceId = id,
		Name = name,
		DisplayName = name,
		Rarity = rarity,
		Rating = overall,
		Overall = overall,
		Position = position,
		Nation = nation,
		Club = "VOLTRA TEST XI",
		CardType = cardType or "Base",
		PrimaryColor = "24343D",
		SecondaryColor = "E7EFF2",
		AccentColor = "A8FF2E",
		portraitSeed = overall,
		PortraitKit = {
			Primary = "24343D",
			Secondary = "E7EFF2",
			Accent = "A8FF2E",
		},
		appearance = {
			skinTone = "WarmTan",
			hairStyle = "Fade",
			hairColor = "DarkBrown",
			faceShape = "Oval",
			eyeType = "Focused",
			eyebrowType = "Arched",
			noseType = "Straight",
			mouthType = "Confident",
			facialHair = "None",
			facialHairColor = "DarkBrown",
			accessoryType = "None",
			accessoryColor = "ClubPrimary",
			cardPose = "PowerStance",
			celebrationStyle = "PowerStance",
			walkStyle = "PowerWalk",
			specialPortrait = false,
		},
	}
end

Service.Cases = table.freeze({
	Common55 = table.freeze({ Title = "COMMON PREVIEW PACK", Reveals = table.freeze({ card("MICAH VALE", "Common", 55, "CM", "England") }), Metadata = table.freeze({ PackSource = "StudioPreview" }) }),
	Bronze59 = table.freeze({ Title = "BRONZE PREVIEW PACK", Reveals = table.freeze({ card("LUCA MERCER", "Bronze", 59, "RB", "France") }), Metadata = table.freeze({ PackSource = "StudioPreview" }) }),
	Silver65 = table.freeze({ Title = "SILVER PREVIEW PACK", Reveals = table.freeze({ card("ELIAS NORTH", "Silver", 65, "CDM", "Germany") }), Metadata = table.freeze({ PackSource = "StudioPreview" }) }),
	Gold75 = table.freeze({ Title = "GOLD PREVIEW PACK", Reveals = table.freeze({ card("MATEO SOL", "Gold", 75, "LW", "Spain") }), Metadata = table.freeze({ PackSource = "StudioPreview" }) }),
	Rare82 = table.freeze({ Title = "RARE PREVIEW PACK", Reveals = table.freeze({ card("JONAS REY", "Rare", 82, "CAM", "Argentina") }), Metadata = table.freeze({ PackSource = "StudioPreview" }) }),
	Elite86 = table.freeze({ Title = "ELITE PREVIEW PACK", Reveals = table.freeze({ card("NOAH VOSS", "Elite", 86, "ST", "Netherlands") }), Metadata = table.freeze({ PackSource = "StudioPreview" }) }),
	Legendary89 = table.freeze({ Title = "LEGENDARY PREVIEW PACK", Reveals = table.freeze({ card("ADRIAN CROWN", "Legendary", 89, "CM", "Portugal") }), Metadata = table.freeze({ PackSource = "StudioPreview" }) }),
	Icon92 = table.freeze({ Title = "ICON PREVIEW PACK", Reveals = table.freeze({ card("VICTOR AUREL", "Icon", 92, "CF", "Brazil", "Icon") }), Metadata = table.freeze({ PackSource = "StudioPreview" }) }),
	Mythic95 = table.freeze({ Title = "MYTHIC PREVIEW PACK", Reveals = table.freeze({ card("ZARA TEMPEST", "Mythic", 95, "ST", "France", "Mythic") }), Metadata = table.freeze({ PackSource = "StudioPreview" }) }),
	ReducedMotion = table.freeze({ Title = "REDUCED MOTION PREVIEW", Reveals = table.freeze({ card("ZARA TEMPEST", "Mythic", 95, "ST", "France", "Mythic") }), Metadata = table.freeze({ PackSource = "StudioPreview", ReducedMotion = true }) }),
	OnboardingStarter = table.freeze({ Title = "FOUNDERS STARTER PACK", Reveals = table.freeze({ card("FOUNDATION CAPTAIN", "Starter", 64, "CM", "England"), card("FOUNDATION KEEPER", "Starter", 61, "GK", "France"), card("FOUNDATION FORWARD", "Starter", 63, "ST", "Spain") }), Metadata = table.freeze({ PackSource = "Onboarding", PackId = "founders_starter", PackCount = 1 }) }),
	OpenAll = table.freeze({ Title = "OPEN ALL PREVIEW", Reveals = table.freeze({ card("NOAH VOSS", "Elite", 86, "ST", "Netherlands"), card("JONAS REY", "Rare", 82, "CAM", "Argentina"), card("MATEO SOL", "Gold", 75, "LW", "Spain"), card("ELIAS NORTH", "Silver", 65, "CDM", "Germany"), card("LUCA MERCER", "Bronze", 59, "RB", "France") }), Metadata = table.freeze({ PackSource = "StudioPreview", PackCount = 8, OpenAll = true }) }),
})

local function copy(value: any): any
	if type(value) ~= "table" then return value end
	local result = {}
	for key, child in value do result[key] = copy(child) end
	return result
end

function Service.Names(): { string }
	local names = {}
	for name in Service.Cases do table.insert(names, name) end
	table.sort(names)
	return names
end

function Service.Preview(flow: any, caseName: string): boolean
	if not RunService:IsStudio() then return false end
	local selected = Service.Cases[caseName]
	if not selected then
		local requested = string.lower(tostring(caseName))
		for name, candidate in Service.Cases do
			if string.lower(name) == requested then selected = candidate break end
		end
	end
	if not selected or flow.PackOpeningActive == true then return false end
	flow:PackOpening(selected.Title, function() end, copy(selected.Reveals), copy(selected.Metadata))
	return true
end

function Service.Attach(flow: any): RBXScriptConnection?
	if not RunService:IsStudio() then return nil end
	workspace:SetAttribute("VTRPackPreviewCases", table.concat(Service.Names(), ", "))
	local function run()
		local requested = workspace:GetAttribute("VTRPackPreviewCase")
		if type(requested) ~= "string" or requested == "" then return end
		workspace:SetAttribute("VTRPackPreviewCase", "")
		Service.Preview(flow, requested)
	end
	local connection = workspace:GetAttributeChangedSignal("VTRPackPreviewCase"):Connect(run)
	task.defer(run)
	return connection
end

return table.freeze(Service)

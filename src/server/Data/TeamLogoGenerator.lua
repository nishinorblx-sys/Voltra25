--!strict

-- Original Voltra crests derived from recognizable club colour traditions and
-- local identity cues. This module never copies an external badge image; it
-- produces a persistent code-native identity for every database team.

local Generator = { Version = 2 }

local SHAPES = { "Shield", "Circle", "Hex", "Crest", "Diamond", "V Badge" }
local SYMBOLS = {
	"Lightning Bolt", "Crown", "Star", "Wings", "Flame", "Falcon", "Lion Head", "Tiger",
	"Phoenix", "Shield Sword", "Mountain", "Tornado", "Viper", "Eagle", "Panther", "Meteor",
	"Knight Helmet", "Rocket", "Volt V", "Spartan Helmet",
}
local PATTERNS = { "Vertical Stripes", "Halves", "Hoops", "Diagonal Sash", "Cross", "Rays" }
local PRESETS = { "Classic", "Modern", "Electric", "Heritage", "Elite", "Premium Chrome", "Royal Glow", "Carbon Edge" }

local FALLBACK_PALETTES = {
	{ "B91835", "F5F7F2", "E8B84A" }, { "245BFF", "F5F7F2", "FFCB45" },
	{ "111111", "F5F7F2", "D9D9D9" }, { "167A42", "F5F7F2", "E8B84A" },
	{ "7D2CFF", "111111", "B7FF1A" }, { "FF7A18", "050505", "F5F7F2" },
	{ "17C3B2", "111111", "D9D9D9" }, { "192A56", "F5D547", "F5F7F2" },
	{ "6A1638", "F1E3C2", "E8B84A" }, { "39B8FF", "F5F7F2", "192A56" },
	{ "D91E36", "050505", "F5F7F2" }, { "F5D547", "111111", "F5F7F2" },
}

local COUNTRY_PALETTES: { [string]: { string } } = {
	argentina = { "75AADB", "F5F7F2", "E8B84A" }, australia = { "002B55", "F5D547", "F5F7F2" },
	austria = { "D91E36", "F5F7F2", "111111" }, belgium = { "111111", "F5D547", "D91E36" },
	brazil = { "167A42", "F5D547", "245BFF" }, canada = { "D91E36", "F5F7F2", "111111" },
	china = { "D91E36", "F5D547", "F5F7F2" }, colombia = { "F5D547", "245BFF", "D91E36" },
	croatia = { "D91E36", "F5F7F2", "245BFF" }, denmark = { "B91835", "F5F7F2", "111111" },
	england = { "F5F7F2", "192A56", "D91E36" }, france = { "192A56", "F5F7F2", "D91E36" },
	germany = { "111111", "F5F7F2", "E8B84A" }, india = { "FF7A18", "F5F7F2", "167A42" },
	italy = { "245BFF", "F5F7F2", "D91E36" }, japan = { "F5F7F2", "D91E36", "111111" },
	mexico = { "167A42", "F5F7F2", "D91E36" }, netherlands = { "FF7A18", "F5F7F2", "192A56" },
	norway = { "B91835", "F5F7F2", "192A56" }, poland = { "F5F7F2", "D91E36", "111111" },
	portugal = { "B91835", "167A42", "F5D547" }, romania = { "245BFF", "F5D547", "D91E36" },
	saudiarabia = { "167A42", "F5F7F2", "E8B84A" }, scotland = { "192A56", "F5F7F2", "D9D9D9" },
	southkorea = { "D91E36", "245BFF", "F5F7F2" }, spain = { "B91835", "F5D547", "192A56" },
	sweden = { "245BFF", "F5D547", "F5F7F2" }, switzerland = { "D91E36", "F5F7F2", "111111" },
	turkey = { "B91835", "F5F7F2", "111111" }, ukraine = { "245BFF", "F5D547", "F5F7F2" },
	unitedstates = { "192A56", "F5F7F2", "D91E36" }, uruguay = { "75AADB", "F5F7F2", "111111" },
	wales = { "D91E36", "F5F7F2", "167A42" },
}

type Rule = {
	Key: string, Tokens: { string }, Colors: { string }, Shape: string, Symbol: string,
	Pattern: string, Preset: string?, Behavior: string?,
}

local KNOWLEDGE_RULES: { Rule } = {
	{ Key="barcelona",Tokens={"vfcbarcelon","barcelondeoguaya"},Colors={"243C96","A50044","EDBB00"},Shape="Crest",Symbol="Football",Pattern="Vertical Stripes",Preset="Heritage" },
	{ Key="real_madrid",Tokens={"royalmadri"},Colors={"F5F7F2","192A56","E8B84A"},Shape="Crowned Shield",Symbol="Crown",Pattern="Diagonal Sash",Preset="Royal Glow" },
	{ Key="atletico_madrid",Tokens={"athleticomadri"},Colors={"D91E36","F5F7F2","192A56"},Shape="Shield",Symbol="Star",Pattern="Vertical Stripes",Preset="Classic" },
	{ Key="manchester_city",Tokens={"manchestmetro"},Colors={"75AADB","F5F7F2","192A56"},Shape="Circle",Symbol="Eagle",Pattern="Rays",Preset="Modern" },
	{ Key="manchester_united",Tokens={"manchestunion"},Colors={"D91E36","F5D547","111111"},Shape="Shield",Symbol="Shield Sword",Pattern="Halves",Preset="Heritage" },
	{ Key="liverpool",Tokens={"liverford"},Colors={"B91835","F5F7F2","17C3B2"},Shape="Crest",Symbol="Phoenix",Pattern="Vertical Stripes",Preset="Heritage" },
	{ Key="arsenal",Tokens={"ardenal"},Colors={"D91E36","F5F7F2","E8B84A"},Shape="Shield",Symbol="Shield Sword",Pattern="Diagonal Sash",Preset="Classic" },
	{ Key="chelsea",Tokens={"chelford"},Colors={"245BFF","F5F7F2","D91E36"},Shape="Circle",Symbol="Lion Head",Pattern="Rays",Preset="Elite" },
	{ Key="tottenham",Tokens={"tottenhaes"},Colors={"F5F7F2","192A56","D9D9D9"},Shape="Crest",Symbol="Falcon",Pattern="Halves",Preset="Minimal" },
	{ Key="newcastle",Tokens={"newcasten","newcastlez"},Colors={"111111","F5F7F2","39B8FF"},Shape="Shield",Symbol="Knight Helmet",Pattern="Vertical Stripes",Preset="Heritage" },
	{ Key="aston_villa",Tokens={"astoisvillon"},Colors={"6A1638","75AADB","F5D547"},Shape="Shield",Symbol="Lion Head",Pattern="Halves",Preset="Classic" },
	{ Key="west_ham",Tokens={"wesinhaio"},Colors={"6A1638","75AADB","E8B84A"},Shape="Shield",Symbol="Shield Sword",Pattern="Cross",Preset="Heritage" },
	{ Key="everton",Tokens={"evertis"},Colors={"245BFF","F5F7F2","E8B84A"},Shape="Shield",Symbol="Crown",Pattern="Rays",Preset="Classic" },
	{ Key="nottingham",Tokens={"nottinghezfore"},Colors={"D91E36","F5F7F2","167A42"},Shape="Crest",Symbol="Mountain",Pattern="Halves",Preset="Minimal" },
	{ Key="palace",Tokens={"crystaenpalac"},Colors={"245BFF","D91E36","F5D547"},Shape="Shield",Symbol="Eagle",Pattern="Vertical Stripes",Preset="Modern" },
	{ Key="dortmund",Tokens={"borussendort"},Colors={"F5D547","111111","F5F7F2"},Shape="Circle",Symbol="Star",Pattern="Rays",Preset="Electric" },
	{ Key="bayern",Tokens={"bavarianmuncheon"},Colors={"D91E36","F5F7F2","245BFF"},Shape="Circle",Symbol="Diamond",Pattern="Rays",Preset="Elite" },
	{ Key="leverkusen",Tokens={"bayeovleverk"},Colors={"D91E36","111111","F5D547"},Shape="Shield",Symbol="Lion Head",Pattern="Halves",Preset="Modern" },
	{ Key="psg",Tokens={"parionstgermain"},Colors={"192A56","D91E36","F5F7F2"},Shape="Circle",Symbol="Star",Pattern="Vertical Stripes",Preset="Elite" },
	{ Key="marseille",Tokens={"olympiqarodeemarse"},Colors={"39B8FF","F5F7F2","E8B84A"},Shape="V Badge",Symbol="Star",Pattern="Cross",Preset="Minimal" },
	{ Key="juventus",Tokens={"juvencia"},Colors={"111111","F5F7F2","E8B84A"},Shape="Shield",Symbol="Crown",Pattern="Vertical Stripes",Preset="Premium Chrome" },
	{ Key="ac_milan",Tokens={"apexmilan"},Colors={"D91E36","111111","F5F7F2"},Shape="Oval",Symbol="Star",Pattern="Vertical Stripes",Preset="Heritage" },
	{ Key="inter",Tokens={"internovaunited"},Colors={"245BFF","111111","E8B84A"},Shape="Circle",Symbol="Viper",Pattern="Hoops",Preset="Elite" },
	{ Key="napoli",Tokens={"neapolidynamos"},Colors={"39B8FF","F5F7F2","192A56"},Shape="Circle",Symbol="Volt V",Pattern="Rays",Preset="Minimal" },
	{ Key="roma",Tokens={"romonathletic"},Colors={"6A1638","F5D547","D91E36"},Shape="Shield",Symbol="Wolf Head",Pattern="Halves",Preset="Heritage" },
	{ Key="ajax",Tokens={"ajexunited"},Colors={"F5F7F2","D91E36","111111"},Shape="Circle",Symbol="Knight Helmet",Pattern="Vertical Stripes",Preset="Classic" },
	{ Key="benfica",Tokens={"slobenfico"},Colors={"D91E36","F5F7F2","E8B84A"},Shape="Shield",Symbol="Eagle",Pattern="Rays",Preset="Heritage" },
	{ Key="porto",Tokens={"vfcporton"},Colors={"245BFF","F5F7F2","E8B84A"},Shape="Circle",Symbol="Dragon Head",Pattern="Vertical Stripes",Preset="Classic" },
	{ Key="celtic",Tokens={"celtiiodynamos"},Colors={"167A42","F5F7F2","E8B84A"},Shape="Circle",Symbol="Star",Pattern="Hoops",Preset="Heritage" },
	{ Key="rangers",Tokens={"rangeezvfc"},Colors={"245BFF","F5F7F2","D91E36"},Shape="Circle",Symbol="Lion Head",Pattern="Rays",Preset="Classic" },
	{ Key="palmeiras",Tokens={"palmeiraez"},Colors={"167A42","F5F7F2","E8B84A"},Shape="Circle",Symbol="Star",Pattern="Rays",Preset="Heritage" },
	{ Key="flamengo",Tokens={"flamenez"},Colors={"D91E36","111111","F5F7F2"},Shape="Shield",Symbol="Vulture",Pattern="Hoops",Preset="Classic" },
	{ Key="corinthians",Tokens={"corinthianon"},Colors={"F5F7F2","111111","D91E36"},Shape="Circle",Symbol="Shield Sword",Pattern="Rays",Preset="Heritage" },
	{ Key="sao_paulo",Tokens={"saalpaulro"},Colors={"F5F7F2","D91E36","111111"},Shape="Shield",Symbol="Star",Pattern="Hoops",Preset="Minimal" },
	{ Key="boca",Tokens={"bocrojunior"},Colors={"192A56","F5D547","F5F7F2"},Shape="Shield",Symbol="Star",Pattern="Rays",Preset="Classic" },
	{ Key="river",Tokens={"riveezplaton"},Colors={"F5F7F2","D91E36","111111"},Shape="Shield",Symbol="Crown",Pattern="Diagonal Sash",Preset="Heritage" },
}

local function normalize(value: any): string return string.lower(tostring(value or "")):gsub("[^%a%d]", "") end

local function hash(value: string): number
	local result = 2166136261
	for index = 1, #value do result = bit32.band(bit32.bxor(result, string.byte(value, index)) * 16777619, 0x7fffffff) end
	return math.max(1, result)
end

local function abbreviation(name: string): string
	local ignored = { vfc=true, fc=true, club=true, clube=true, sporting=true, sportivo=true, athletic=true, town=true, circuit=true, forge=true, stars=true, rovers=true, union=true, metro=true, dynamos=true }
	local words = {}
	for word in string.gmatch(string.upper(name), "[%a%d]+") do if not ignored[string.lower(word)] then table.insert(words, word) end end
	if #words >= 2 then return string.sub(words[1], 1, 1) .. string.sub(words[2], 1, 1) .. (#words >= 3 and string.sub(words[3], 1, 1) or "") end
	local source = words[1] or string.upper(name):gsub("[^%a%d]", "")
	return string.sub(source ~= "" and source or "VTR", 1, 3)
end

local function knownRule(normalizedName: string): Rule?
	for _, rule in KNOWLEDGE_RULES do for _, token in rule.Tokens do if string.find(normalizedName, token, 1, true) then return rule end end end
	return nil
end

local function semanticSymbol(normalizedName: string, seed: number): string
	if string.find(normalizedName, "royal", 1, true) then return "Crown" end
	if string.find(normalizedName, "eagle", 1, true) then return "Eagle" end
	if string.find(normalizedName, "lion", 1, true) then return "Lion Head" end
	if string.find(normalizedName, "wolf", 1, true) then return "Wolf Head" end
	if string.find(normalizedName, "phoenix", 1, true) then return "Phoenix" end
	if string.find(normalizedName, "storm", 1, true) or string.find(normalizedName, "dynamo", 1, true) then return "Lightning Bolt" end
	if string.find(normalizedName, "forge", 1, true) then return "Flame" end
	if string.find(normalizedName, "star", 1, true) then return "Star" end
	if string.find(normalizedName, "apex", 1, true) then return "Mountain" end
	if string.find(normalizedName, "rover", 1, true) then return "Wings" end
	return SYMBOLS[((seed - 1) % #SYMBOLS) + 1]
end

local function semanticPalette(normalizedName: string, country: string, seed: number): { string }
	if string.find(normalizedName, "royal", 1, true) then return { "F5F7F2", "192A56", "E8B84A" } end
	if string.find(normalizedName, "metro", 1, true) or string.find(normalizedName, "city", 1, true) then return { "39B8FF", "192A56", "F5F7F2" } end
	if string.find(normalizedName, "united", 1, true) then return { "D91E36", "F5F7F2", "111111" } end
	if string.find(normalizedName, "sporting", 1, true) or string.find(normalizedName, "rover", 1, true) then return { "167A42", "F5F7F2", "E8B84A" } end
	if string.find(normalizedName, "dynamo", 1, true) then return { "245BFF", "F5F7F2", "39B8FF" } end
	if string.find(normalizedName, "forge", 1, true) then return { "FF7A18", "111111", "F5F7F2" } end
	if string.find(normalizedName, "circuit", 1, true) then return { "7D2CFF", "111111", "B7FF1A" } end
	local national = COUNTRY_PALETTES[normalize(country)]
	if national then
		local shift = seed % 3
		return { national[shift % 3 + 1], national[(shift + 1) % 3 + 1], national[(shift + 2) % 3 + 1] }
	end
	return FALLBACK_PALETTES[((seed - 1) % #FALLBACK_PALETTES) + 1]
end

function Generator.Generate(teamName: any, country: any, league: any, generated: boolean?): any
	local name = tostring(teamName or "VOLTRA CLUB")
	local normalizedName = normalize(name)
	local seed = hash(normalizedName .. ":" .. normalize(country) .. ":" .. normalize(league))
	local rule = knownRule(normalizedName)
	local colors = rule and table.clone(rule.Colors) or semanticPalette(normalizedName, tostring(country or ""), seed)
	local shape = rule and rule.Shape or SHAPES[((math.floor(seed / 7) % #SHAPES) + 1)]
	if shape == "Oval" then shape = "Circle" elseif shape == "Crowned Shield" then shape = "Shield" end
	local symbol = rule and rule.Symbol or semanticSymbol(normalizedName, math.floor(seed / 13))
	if symbol == "Diamond" then symbol = "Crown" elseif symbol == "Vulture" then symbol = "Wings" end
	local text = abbreviation(name)
	return {
		Abbreviation = text,
		Colors = { Primary = colors[1], Secondary = colors[2], Accent = colors[3] },
		BadgeIdentity = {
			PrimaryColor = colors[1], SecondaryColor = colors[2], AccentColor = colors[3],
			BadgePreset = rule and (rule.Preset or "Heritage") or PRESETS[((math.floor(seed / 17) % #PRESETS) + 1)],
			BadgeShape = shape, BadgeSymbol = symbol,
			BadgeColorBehavior = rule and (rule.Behavior or "Tri Color") or "Tri Color",
			BadgeText = text, BadgePattern = rule and rule.Pattern or PATTERNS[((math.floor(seed / 23) % #PATTERNS) + 1)],
			LogoVersion = Generator.Version, IdentitySource = rule and ("Knowledge:" .. rule.Key) or (generated and "GeneratedClub" or "SemanticClub"),
		},
	}
end

return table.freeze(Generator)

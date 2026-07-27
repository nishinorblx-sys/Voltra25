--!strict

local Config = {}

Config.Parks = table.freeze({
	{Id = "voltra_park", Name = "VOLTRA PARK", ModelName = "VoltraStreetDistrict", Aliases = {"VoltraStreetDisctric", "VoltraStreetDisctrict", "VOLTRA_STREET_DISTRICT"}, Image = "rbxassetid://137541635874765"},
	{Id = "beachside", Name = "VOLTRA BEACHSIDE", ModelName = "BeachsidePark", Image = "rbxassetid://114660425328670"},
	{Id = "core", Name = "VOLTRA CORE PARK", ModelName = "CorePark", Image = "rbxassetid://91013729546115"},
	{Id = "industry", Name = "VOLTRA INDUSTRY", ModelName = "IndustryYard", Aliases = {"IndustrialYard"}, Image = "rbxassetid://130630203272732"},
	{Id = "rooftop", Name = "VOLTRA ROOFTOP SKYCOURT", ModelName = "RooftopSkycourt", Image = "rbxassetid://105818663020892"},
})

function Config.Random(random: Random?): any
	local list = Config.Parks
	local rng = random or Random.new()
	return list[rng:NextInteger(1, #list)]
end

function Config.ByModelName(modelName: any): any?
	local wanted = tostring(modelName or "")
	for _, park in Config.Parks do
		if park.ModelName == wanted then
			return park
		end
		for _, alias in park.Aliases or {} do
			if alias == wanted then
				return park
			end
		end
	end
	return nil
end

return Config

--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local PackOpening = require(ReplicatedStorage.VTR.Shared.PackOpeningConfig)
local WalkoutPresentation = require(ReplicatedStorage.VTR.Shared.WalkoutPresentationConfig)
local Catalog = require(ReplicatedStorage.VTR.Shared.Catalog)

local Tests = {}

local function expect(condition: boolean, message: string)
	if not condition then error(message, 2) end
end

local function expectEqual(actual: any, expected: any, message: string)
	if actual ~= expected then error(message .. " expected=" .. tostring(expected) .. " actual=" .. tostring(actual), 2) end
end

local function duration(timeline: { any }): number
	local total = 0
	for _, phase in timeline do total += tonumber(phase.Duration) or 0 end
	return total
end

local function phases(timeline: { any }): { [string]: boolean }
	local result = {}
	for _, phase in timeline do result[tostring(phase.Name)] = true end
	return result
end

function Tests.Run(): any
	local results = { Passed = 0, Failed = 0, Failures = {}, Names = {} }
	local function test(name: string, callback: () -> ())
		local ok, message = pcall(callback)
		table.insert(results.Names, name)
		if ok then results.Passed += 1 else results.Failed += 1 table.insert(results.Failures, name .. ": " .. tostring(message)) end
	end

	test("all permanent rarities expose complete environments", function()
		for _, rarity in { "Starter", "Common", "Bronze", "Silver", "Gold", "Rare", "Elite", "Legendary", "Icon", "Mythic" } do
			local profile = WalkoutPresentation.EnvironmentProfiles[rarity]
			expect(profile ~= nil, rarity .. " environment missing")
			for _, key in { "WallColor", "WallSecondary", "PanelColor", "FloorColor", "PortalCore", "PortalEdge", "KeyLightColor", "FillLightColor", "RimLightColor", "AccentPrimary", "AccentSecondary", "Ambient", "OutdoorAmbient", "AtmosphereColor" } do
				expect(typeof(profile[key]) == "Color3", rarity .. " missing " .. key)
			end
			for _, key in { "FloorPattern", "PortalPattern", "ParticleStyle", "BeamStyle", "ShockwaveStyle", "ConfettiStyle" } do
				expect(type(profile[key]) == "string" and profile[key] ~= "", rarity .. " missing " .. key)
			end
		end
	end)

	test("rarity art directions remain distinct", function()
		local bronze = WalkoutPresentation.EnvironmentProfiles.Bronze
		local silver = WalkoutPresentation.EnvironmentProfiles.Silver
		local rare = WalkoutPresentation.EnvironmentProfiles.Rare
		local elite = WalkoutPresentation.EnvironmentProfiles.Elite
		local mythic = WalkoutPresentation.EnvironmentProfiles.Mythic
		expect(bronze.AccentPrimary.R > bronze.AccentPrimary.B, "Bronze lost its warm copper direction")
		expect(silver.AccentSecondary.B > silver.AccentSecondary.R, "Silver lost its cool cyan direction")
		expect(rare.AccentPrimary.B > rare.AccentPrimary.R, "Rare lost its electric blue direction")
		expect(elite.AccentSecondary.B > elite.AccentSecondary.G, "Elite lost its purple-magenta direction")
		expect(mythic.AccentPrimary.R > mythic.AccentPrimary.G, "Mythic lost its crimson direction")
	end)

	test("visibility contract stays readable", function()
		local global = WalkoutPresentation.GlobalLighting
		expect(global.Brightness >= 2.1 and global.Brightness <= 2.7, "Global brightness escaped visibility range")
		expect(global.ExposureCompensation >= 0.02, "Global exposure became negative")
		expect(global.EnvironmentDiffuseScale >= 0.4, "Diffuse fill became too weak")
		expect(global.EnvironmentSpecularScale >= 0.65, "Specular response became too weak")
		expect(WalkoutPresentation.Visibility.FogStart >= 70 and WalkoutPresentation.Visibility.FogEnd >= 200, "Fog hides the arena")
		expect(WalkoutPresentation.Visibility.DarkTransitionMaximum <= 0.12, "Dark transition exceeds visibility contract")
	end)

	test("quick reveal is complete and contains no blackout", function()
		local selection = PackOpening.SelectPresentation({ { Name = "Bronze 59", Rarity = "Bronze", Rating = 59 } }, {})
		local timeline = PackOpening.PhaseTimeline(selection)
		local present = phases(timeline)
		for _, phase in { "RoomWake", "CapsuleEntrance", "RarityTakeover", "Rupture", "CardMaterialize", "RatingReveal", "NameReveal", "HeroHold", "Results" } do
			expect(present[phase] == true, "Quick reveal missing " .. phase)
		end
		expect(present.Blackout ~= true, "Quick reveal still uses blackout")
		expect(duration(timeline) >= 2.4 and duration(timeline) <= 2.9, "Quick reveal pacing escaped target")
	end)

	test("tier pacing remains within presentation targets", function()
		local spotlight = PackOpening.SelectPresentation({ { Name = "Rare 82", Rarity = "Rare", Rating = 82 } }, {})
		local walkout = PackOpening.SelectPresentation({ { Name = "Elite 86", Rarity = "Elite", Rating = 86 } }, {})
		local super = PackOpening.SelectPresentation({ { Name = "Icon 92", Rarity = "Icon", Rating = 92 } }, {})
		local spotlightDuration = duration(PackOpening.PhaseTimeline(spotlight))
		local walkoutDuration = duration(PackOpening.PhaseTimeline(walkout))
		local superDuration = duration(PackOpening.PhaseTimeline(super))
		expect(spotlightDuration >= 4 and spotlightDuration <= 5.2, "Spotlight pacing escaped target")
		expect(walkoutDuration >= 6 and walkoutDuration <= 7.5, "Walkout pacing escaped target")
		expect(superDuration >= 7.5 and superDuration <= 9, "Super walkout pacing escaped target")
	end)

	test("quality profiles reduce density without reducing visibility", function()
		local low = WalkoutPresentation.QualityProfiles.Low
		local medium = WalkoutPresentation.QualityProfiles.Medium
		local high = WalkoutPresentation.QualityProfiles.High
		expect(low.Max3DParts <= medium.Max3DParts and medium.Max3DParts <= high.Max3DParts, "Part budgets are not ordered")
		expect(low.SparkNodes < medium.SparkNodes and medium.SparkNodes < high.SparkNodes, "Particle budgets are not ordered")
		expect(high.Max3DParts <= 60 and high.MaxLights <= 12 and high.ShadowLights <= 4, "High quality budget is unbounded")
		expect(WalkoutPresentation.ResolveQuality("Low", false).Name == "Low", "Low quality cannot resolve")
	end)

	test("special card types override rarity environments", function()
		expectEqual(WalkoutPresentation.ResolveEnvironment({ Rarity = "Gold", CardType = "Storm" }).Name, "STORM CURRENT", "Storm override")
		expectEqual(WalkoutPresentation.ResolveEnvironment({ Rarity = "Rare", CardType = "Limited" }).Name, "LIMITED CURRENT", "Limited override")
		expectEqual(WalkoutPresentation.ResolveEnvironment({ Rarity = "Elite", CardType = "Rising Star" }).Name, "RISING CURRENT", "Rising Star override")
	end)

	test("pack palettes explicitly cover every permanent rarity", function()
		for _, rarity in { "Starter", "Common", "Bronze", "Silver", "Gold", "Rare", "Elite", "Legendary", "Icon", "Mythic" } do
			local palette = PackOpening.PaletteForCard({ Rarity = rarity, CardType = "Base" })
			expect(palette == PackOpening.WalkoutColorPalettes[rarity], rarity .. " fell back to the generic palette")
		end
	end)

	test("reduced motion bypasses avatar travel and retains final reveal", function()
		local selection = PackOpening.SelectPresentation({ { Name = "Mythic 95", Rarity = "Mythic", Rating = 95 } }, { ReducedMotion = true })
		local present = phases(PackOpening.PhaseTimeline(selection))
		expect(present.Walkout ~= true and present.Celebration ~= true and present.Silhouette ~= true, "Reduced motion retained avatar travel")
		expect(present.CardMaterialize and present.RatingReveal and present.NameReveal and present.HeroHold, "Reduced motion lost final reveal")
	end)

	test("open all preserves authoritative reveal data", function()
		local reveals = { { Name = "A", Rarity = "Elite", Rating = 86 }, { Name = "B", Rarity = "Bronze", Rating = 59 }, { Name = "C", Rarity = "Silver", Rating = 65 } }
		local selection = PackOpening.SelectPresentation(reveals, { OpenAll = true, PackCount = 8 })
		expect(selection.OpenAll == true and selection.OneHeroCinematic == true, "Open All presentation contract changed")
		expectEqual(#selection.Reveals, #reveals, "Open All dropped reveals")
		expectEqual(reveals[1].Rating, 86, "Presentation mutated authoritative card data")
	end)

	test("store packs expose club support items", function()
		local types = {} for _, item in Catalog.Consumables do types[item.Type] = true end
		expect(types.Training and types.Stamina and types.Boost and types.Contract, "Club item catalog is missing a requested support category")
		for packId, definition in Catalog.Packs do if packId ~= "starter_launch" then expect((tonumber(definition.BonusItemCount) or 0) >= 1, packId .. " has no club item slot") end end
	end)

	return results
end

return Tests

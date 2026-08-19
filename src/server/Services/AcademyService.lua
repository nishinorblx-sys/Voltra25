--!strict

local CardFactoryService = require(script.Parent.CardFactoryService)

local Service = {}

local CAPACITY = 3
local POSITIONS = { "GK", "CB", "LB", "RB", "CM", "CAM", "LW", "RW", "ST" }
local NAMES = {
	"M. VEGA", "I. MENDEZ", "S. ADEYEMI", "N. PETROV", "Y. TANAKA", "R. COSTA",
	"E. MARTIN", "D. OWUSU", "A. DIALLO", "L. NOVAK", "J. SANTOS", "K. MORI",
}
local FOCUSES = { "Physical", "Passing", "Finishing", "Defending" }

local function copy(value: any): any
	if type(value) ~= "table" then return value end
	local result = {}
	for key, child in value do result[copy(key)] = copy(child) end
	return result
end

local function normalizeRoster(profile: any)
	local roster = profile.ClubMode.AcademyRoster
	for index = #roster, 1, -1 do
		local youth = roster[index]
		if type(youth) ~= "table" or youth.Promoted == true or youth.Released == true then table.remove(roster, index) end
	end
	while #roster > CAPACITY do table.remove(roster) end
end

local function newYouth(month: number, slot: number): any
	local sequence = (month - 1) * CAPACITY + slot
	local identity = "academy:" .. tostring(month) .. ":" .. tostring(slot)
	local overall = 44 + (sequence * 7 + month * 3) % 19
	local portraitSeed = CardFactoryService.GeneratedPortraitSeed(identity)
	return {
		YouthId = identity, Name = NAMES[(sequence - 1) % #NAMES + 1], Age = 15 + sequence % 4,
		Position = POSITIONS[(sequence - 1) % #POSITIONS + 1], Overall = overall,
		PotentialMinimum = math.min(89, overall + 17), PotentialMaximum = math.min(94, overall + 30),
		Behaviour = sequence % 3 == 0 and "Needs focus" or "Professional", Attendance = 84 + sequence % 13,
		Trend = sequence % 2 == 0 and "Rising" or "Stable", Injuries = 0,
		RecommendedFocus = FOCUSES[(sequence - 1) % #FOCUSES + 1],
		PortraitSeed = portraitSeed, Appearance = CardFactoryService.GeneratedAppearance(portraitSeed),
		JoinedMonth = month,
	}
end

local function fillVacancies(profile: any, month: number)
	normalizeRoster(profile)
	local used = {}
	for _, youth in profile.ClubMode.AcademyRoster do used[tostring(youth.YouthId)] = true end
	local slot = 1
	while #profile.ClubMode.AcademyRoster < CAPACITY do
		local candidate = newYouth(month, slot)
		while used[candidate.YouthId] do slot += 1 candidate = newYouth(month, slot) end
		used[candidate.YouthId] = true
		table.insert(profile.ClubMode.AcademyRoster, candidate)
		slot += 1
	end
end

local function pageFor(youth: any, rank: number, month: number, applyDevelopment: boolean): any
	local change = applyDevelopment and (month + rank) % 3 or 0
	if applyDevelopment then youth.Overall = math.min(74, youth.Overall + change) end
	local portraitSeed = tonumber(youth.PortraitSeed) or CardFactoryService.GeneratedPortraitSeed(youth.YouthId)
	youth.PortraitSeed = portraitSeed
	youth.Appearance = type(youth.Appearance) == "table" and youth.Appearance or CardFactoryService.GeneratedAppearance(portraitSeed)
	return {
		YouthId = youth.YouthId, Portrait = youth.YouthId, PortraitSeed = portraitSeed, Appearance = copy(youth.Appearance),
		Name = youth.Name, Age = youth.Age, Position = youth.Position, Overall = youth.Overall,
		PotentialEstimate = tostring(youth.PotentialMinimum) .. "-" .. tostring(youth.PotentialMaximum), MonthlyOverallChange = change,
		StatChanges = { PAC = change, PAS = math.max(0, change - 1), DRI = change, DEF = rank % 2 },
		AcademyStats = { Matches = 3, Goals = rank % 4, Assists = rank % 3 }, RankAmongPeers = rank,
		Behaviour = youth.Behaviour, TrainingAttendance = youth.Attendance, Strengths = { youth.RecommendedFocus },
		Weaknesses = { rank % 2 == 0 and "Positioning" or "Strength" }, Trend = youth.Trend, Injuries = youth.Injuries,
		RecommendedFocus = youth.RecommendedFocus,
		PromotionRecommendation = youth.Overall >= 68 and "Review for promotion" or "Continue academy development",
		StyleComparison = ({ "ELITE CREATOR ARCHETYPE", "ELITE FINISHER ARCHETYPE", "ELITE DEFENDER ARCHETYPE" })[(rank - 1) % 3 + 1],
		StyleComparisonDisclaimer = "STYLE COMPARISON — NOT CURRENT ABILITY",
	}
end

local function generate(profile: any, month: number)
	fillVacancies(profile, month)
	local pages = {}
	for rank, youth in profile.ClubMode.AcademyRoster do table.insert(pages, pageFor(youth, rank, month, true)) end
	table.insert(profile.ClubMode.AcademyMonthlyReports, { ReportId = "academy-report:" .. tostring(month), Month = month, Pages = pages })
end

local function syncLatest(profile: any)
	local latest = profile.ClubMode.AcademyMonthlyReports[#profile.ClubMode.AcademyMonthlyReports]
	if not latest then return end
	latest.Pages = {}
	for rank, youth in profile.ClubMode.AcademyRoster do table.insert(latest.Pages, pageFor(youth, rank, tonumber(latest.Month) or 1, false)) end
end

local function latestMatchesRoster(profile: any): boolean
	local latest = profile.ClubMode.AcademyMonthlyReports[#profile.ClubMode.AcademyMonthlyReports]
	local roster = profile.ClubMode.AcademyRoster
	if not latest or type(latest.Pages) ~= "table" or #latest.Pages ~= #roster then return false end
	for index, youth in roster do if tostring(latest.Pages[index] and latest.Pages[index].YouthId or "") ~= tostring(youth.YouthId or "") then return false end end
	return true
end

function Service.ProcessDay(profile: any, day: number)
	if day == 1 or (day - 1) % 30 ~= 0 then return end
	local month = math.floor((day - 1) / 30) + 1
	for _, report in profile.ClubMode.AcademyMonthlyReports do if report.Month == month then return end end
	generate(profile, month)
end

function Service.Ensure(profile: any)
	normalizeRoster(profile)
	if #profile.ClubMode.AcademyMonthlyReports == 0 then generate(profile, 1) elseif not latestMatchesRoster(profile) then syncLatest(profile) end
end

function Service.Remove(profile: any, youthId: string): boolean
	for index, youth in profile.ClubMode.AcademyRoster do
		if tostring(youth.YouthId) == youthId then
			table.remove(profile.ClubMode.AcademyRoster, index)
			syncLatest(profile)
			return true
		end
	end
	return false
end

function Service.Release(profile: any, youthId: string): (boolean, string)
	Service.Ensure(profile)
	if not Service.Remove(profile, youthId) then return false, "That academy player is no longer in the intake." end
	return true, "Academy place released. A new prospect can be recruited in next month's intake."
end

function Service.Public(profile: any): any
	Service.Ensure(profile)
	return {
		Capacity = CAPACITY, NextIntakeDay = math.floor((profile.ClubMode.ClubCalendar.CurrentDay - 1) / 30 + 1) * 30 + 1,
		Roster = copy(profile.ClubMode.AcademyRoster), Reports = copy(profile.ClubMode.AcademyMonthlyReports),
		LatestReport = copy(profile.ClubMode.AcademyMonthlyReports[#profile.ClubMode.AcademyMonthlyReports]),
	}
end

return Service

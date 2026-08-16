--!strict

local Service = {}

local POSITIONS = { "GK", "CB", "LB", "RB", "CM", "CAM", "LW", "RW", "ST" }

local function generate(profile: any, month: number)
	if #profile.ClubMode.AcademyRoster == 0 then
		for index = 1, 8 do
			local overall = 43 + (index * 5 + month) % 18
			table.insert(profile.ClubMode.AcademyRoster, { YouthId = "academy:" .. tostring(month) .. ":" .. tostring(index), Name = ({ "M. VEGA", "I. MENDEZ", "S. ADEYEMI", "N. PETROV", "Y. TANAKA", "R. COSTA", "E. MARTIN", "D. OWUSU" })[index], Age = 15 + index % 4, Position = POSITIONS[(index - 1) % #POSITIONS + 1], Overall = overall, PotentialMinimum = overall + 17, PotentialMaximum = math.min(94, overall + 30), Behaviour = index % 3 == 0 and "Needs focus" or "Professional", Attendance = 82 + index * 2, Trend = index % 2 == 0 and "Rising" or "Stable", Injuries = 0, RecommendedFocus = ({ "Physical", "Passing", "Finishing", "Defending" })[(index - 1) % 4 + 1] })
		end
	end
	local pages = {}
	for rank, youth in profile.ClubMode.AcademyRoster do
		local change = (month + rank) % 3
		youth.Overall = math.min(74, youth.Overall + change)
		table.insert(pages, { YouthId = youth.YouthId, Portrait = youth.YouthId, Name = youth.Name, Age = youth.Age, Position = youth.Position, Overall = youth.Overall, PotentialEstimate = tostring(youth.PotentialMinimum) .. "-" .. tostring(youth.PotentialMaximum), MonthlyOverallChange = change, StatChanges = { PAC = change, PAS = math.max(0, change - 1), DRI = change, DEF = rank % 2 }, AcademyStats = { Matches = 3, Goals = rank % 4, Assists = rank % 3 }, RankAmongPeers = rank, Behaviour = youth.Behaviour, TrainingAttendance = youth.Attendance, Strengths = { youth.RecommendedFocus }, Weaknesses = { rank % 2 == 0 and "Positioning" or "Strength" }, Trend = youth.Trend, Injuries = youth.Injuries, RecommendedFocus = youth.RecommendedFocus, PromotionRecommendation = youth.Overall >= 68 and "Review for promotion" or "Continue academy development", StyleComparison = ({ "ELITE CREATOR ARCHETYPE", "ELITE FINISHER ARCHETYPE", "ELITE DEFENDER ARCHETYPE" })[(rank - 1) % 3 + 1], StyleComparisonDisclaimer = "STYLE COMPARISON — NOT CURRENT ABILITY" })
	end
	table.insert(profile.ClubMode.AcademyMonthlyReports, { ReportId = "academy-report:" .. tostring(month), Month = month, Pages = pages })
end

function Service.ProcessDay(profile: any, day: number)
	if day == 1 or (day - 1) % 30 ~= 0 then return end
	local month = math.floor((day - 1) / 30) + 1
	for _, report in profile.ClubMode.AcademyMonthlyReports do if report.Month == month then return end end
	generate(profile, month)
end

function Service.Ensure(profile: any)
	if #profile.ClubMode.AcademyMonthlyReports == 0 then generate(profile, 1) end
end

function Service.Public(profile: any): any Service.Ensure(profile) return { Roster = profile.ClubMode.AcademyRoster, Reports = profile.ClubMode.AcademyMonthlyReports, LatestReport = profile.ClubMode.AcademyMonthlyReports[#profile.ClubMode.AcademyMonthlyReports] } end

return Service

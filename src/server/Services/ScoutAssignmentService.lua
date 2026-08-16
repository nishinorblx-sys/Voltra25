--!strict

local HttpService = game:GetService("HttpService")
local Service = {}

local SCOUTS = {
	{ ScoutId = "mina_kovac", Name = "MINA KOVAC", Quality = 2, Region = "Europe" }, { ScoutId = "joao_lima", Name = "JOAO LIMA", Quality = 3, Region = "South America" }, { ScoutId = "amara_diallo", Name = "AMARA DIALLO", Quality = 4, Region = "Africa" },
}

function Service.Assign(profile: any, payload: any): (boolean, string, any?)
	if #profile.ClubMode.ScoutAssignments >= 3 then return false, "All three scout assignment slots are occupied.", nil end
	local scout
	for _, item in SCOUTS do if item.ScoutId == payload.ScoutId then scout = item break end end
	if not scout then return false, "Choose a valid scout.", nil end
	local duration = math.clamp(math.floor(tonumber(payload.Duration) or 7), 3, 28)
	local assignment = { AssignmentId = HttpService:GenerateGUID(false), ScoutId = scout.ScoutId, ScoutName = scout.Name, Quality = scout.Quality, Region = tostring(payload.Region or scout.Region), CountryGroup = tostring(payload.CountryGroup or "Any"), AgeRange = tostring(payload.AgeRange or "18-24"), Position = tostring(payload.Position or "Any"), Archetype = tostring(payload.Archetype or "Any"), Duration = duration, PriorityAttribute = tostring(payload.PriorityAttribute or "Overall"), BudgetRange = tostring(payload.BudgetRange or "Flexible"), StartedDay = profile.ClubMode.ClubCalendar.CurrentDay, ReturnDay = profile.ClubMode.ClubCalendar.CurrentDay + duration, Status = "Travelling" }
	table.insert(profile.ClubMode.ScoutAssignments, assignment)
	return true, "Scout assignment started.", assignment
end

local function likelihood(profile: any, assignment: any, index: number): number
	local reputation = math.floor((tonumber(profile.ClubMode.LegacyClubReputation) or 0) / 100)
	local league = profile.ClubMode.LeagueSelection.LeagueId ~= "" and 12 or 0
	return math.clamp(34 + assignment.Quality * 8 + reputation + league - index * 4, 5, 95)
end

function Service.ProcessDay(profile: any, day: number)
	for _, assignment in profile.ClubMode.ScoutAssignments do
		if assignment.Status == "Travelling" and day >= assignment.ReturnDay then
			assignment.Status = "ReportReady"
			local candidates = {}
			for index = 1, 4 do
				local base = 61 + assignment.Quality * 4 + index
				table.insert(candidates, { CandidateId = assignment.AssignmentId .. ":" .. tostring(index), Name = ({ "L. MORENO", "A. KONE", "T. NOVAK", "M. SILVA" })[index], Position = assignment.Position == "Any" and ({ "ST", "CM", "CB", "RW" })[index] or assignment.Position, Region = assignment.Region, Age = 17 + index, Overall = assignment.Quality >= 4 and base or nil, OverallRange = assignment.Quality >= 4 and nil or { Minimum = base - 4, Maximum = base + 5 }, PotentialRange = { Minimum = base + 7, Maximum = math.min(94, base + 17) }, Personality = assignment.Quality >= 3 and ({ "Driven", "Calm", "Ambitious", "Team-first" })[index] or "Unknown", AgentType = assignment.Quality >= 4 and ({ "Career Planner", "Loyal Adviser", "Hard Negotiator", "Data Negotiator" })[index] or "Unknown", JoiningLikelihood = likelihood(profile, assignment, index), TacticalCompatibility = assignment.Quality >= 3 and ({ "Direct", "Possession", "Balanced", "Counter" })[index] or "Unknown" })
			end
			table.insert(profile.ClubMode.ScoutingReports, { ReportId = assignment.AssignmentId, Assignment = assignment, Candidates = candidates, ReturnedDay = day })
		end
	end
end

function Service.Public(profile: any): any return { Scouts = SCOUTS, Assignments = profile.ClubMode.ScoutAssignments, Reports = profile.ClubMode.ScoutingReports, MaximumAssignments = 3 } end

return Service

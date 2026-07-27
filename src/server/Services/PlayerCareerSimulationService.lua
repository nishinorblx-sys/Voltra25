--!strict

local Service = {}

local ActivityTemplates = {
	greet_teammates = {Title = "Greet New Teammates", Category = "Relationships", Energy = -4, Cooldown = 7, Manager = 0, Teammates = 4, Sharpness = 0, Body = "You spend time inside the dressing room and learn how the squad talks before training."},
	review_objectives = {Title = "Review Objectives", Category = "Manager", Energy = 0, Cooldown = 3, Manager = 2, Teammates = 0, Sharpness = 1, Body = "The coaching staff walks through the role agreement and what earns minutes this month."},
	film_room = {Title = "Film Room", Category = "Tactical", Energy = -2, Cooldown = 4, Manager = 1, Teammates = 0, Sharpness = 3, Body = "You study recent movement patterns and leave with two sharper decisions for the next session."},
	individual_training = {Title = "Individual Training", Category = "Training", Energy = -12, Cooldown = 3, Manager = 2, Teammates = 0, Sharpness = 5, Fatigue = 7, Body = "Extra reps improve sharpness, but the medical staff keep an eye on the workload."},
	recovery_session = {Title = "Recovery Session", Category = "Recovery", Energy = 10, Cooldown = 2, Manager = 1, Teammates = 0, Sharpness = -1, Fatigue = -12, Body = "A lighter day restores legs and lowers overload risk before the next fixture."},
	agent_meeting = {Title = "Agent Meeting", Category = "Agent", Energy = -2, Cooldown = 10, Manager = 0, Teammates = 0, Agent = 4, Sharpness = 0, Body = "Your agent reviews playing-time strategy, public image and the clubs quietly monitoring your progress."},
	study_opponent = {Title = "Study Upcoming Opponent", Category = "Match Prep", Energy = -3, Cooldown = 4, Manager = 2, Teammates = 1, Sharpness = 2, Body = "The analysis team highlights the zone you can attack and the runner you may need to track."},
}
local MatchdayPhases = {"Arrival", "Squad Announcement", "Tactical Briefing", "Dressing Room", "Warm-Up", "Match", "Halftime", "Full-Time", "Interview", "Recovery"}

local function nextDate(day: number): string
	local base = os.time({year = 2026, month = 7, day = 1 + day, hour = 12})
	return os.date("!%Y-%m-%d", base)
end

function Service.GenerateFixtures(career: any)
	career.Calendar = type(career.Calendar) == "table" and career.Calendar or {}
	if type(career.Calendar.Fixtures) == "table" and #career.Calendar.Fixtures > 0 then return career.Calendar.Fixtures end
	local opponents = {"Neon Forge","Aurora City","Harbor Union","Metro Pulse","Northline FC","Cobalt Rovers","Summit Athletic","Eastgate"}
	local fixtures = {}
	for index, opponent in opponents do
		table.insert(fixtures, {Id = "lg_2026_"..tostring(index), Date = nextDate(index * 7), Kickoff = "7:00 PM", Home = index % 2 == 0 and career.Club or opponent, Away = index % 2 == 0 and opponent or career.Club, Opponent = opponent, Competition = "Voltra League", HomePosition = math.clamp(20 - index, 1, 20), AwayPosition = math.clamp(11 + index % 5, 1, 20), Completed = false})
	end
	career.Calendar.Fixtures = fixtures
	career.Calendar.NextActivity = fixtures[1] and fixtures[1].Id or "training"
	return fixtures
end

local function currentFixture(career: any): any?
	for _, fixture in Service.GenerateFixtures(career) do
		if type(fixture) == "table" and fixture.Completed ~= true then return fixture end
	end
	return nil
end

local function pushBounded(list: any, item: any, maxItems: number)
	table.insert(list, 1, item)
	while #list > maxItems do table.remove(list) end
end

function Service.EnsureCareerWorld(career: any)
	Service.GenerateFixtures(career)
	career.Calendar.DayIndex = math.max(0, math.floor(tonumber(career.Calendar.DayIndex) or 0))
	career.World = type(career.World) == "table" and career.World or {}
	career.World.News = type(career.World.News) == "table" and career.World.News or {}
	career.World.Social = type(career.World.Social) == "table" and career.World.Social or {}
	career.World.Activities = type(career.World.Activities) == "table" and career.World.Activities or {}
	career.World.Notifications = type(career.World.Notifications) == "table" and career.World.Notifications or {}
	career.World.LeagueTable = type(career.World.LeagueTable) == "table" and career.World.LeagueTable or {}
	career.World.ActivityCooldowns = type(career.World.ActivityCooldowns) == "table" and career.World.ActivityCooldowns or {}
	if #career.World.LeagueTable == 0 then
		local clubs = {"Aurora City","Cobalt Rovers","Neon Forge","Summit Athletic", tostring(career.Club or "Voltra Academy"), "Harbor Union","Metro Pulse","Northline FC"}
		for index, club in clubs do table.insert(career.World.LeagueTable, {Club = club, Position = index, Played = 0, Points = math.max(0, 18 - index * 2), Form = index % 2 == 0 and "W-D-L" or "D-W-W"}) end
	end
	if #career.World.News == 0 then
		local fixture = currentFixture(career) or {}
		local name = tostring(career.Name or "Voltra prospect")
		local club = tostring(career.Club or "Voltra Academy")
		pushBounded(career.World.News, {Id = "opening_"..tostring(career.Slot or 1), Category = "My Career", Source = "VOLTRA NOW", Date = career.Calendar.CurrentDate or "2026-07-01", Headline = name.." begins the climb at "..club, Body = "The staff view the new 65 OVR "..tostring(career.Identity and career.Identity.PrimaryPosition or "ST").." as a development project with real minutes to earn.", RelatedClub = club, Importance = 70, Sentiment = "Hopeful"}, 12)
		pushBounded(career.World.News, {Id = "fixture_"..tostring(career.Slot or 1), Category = "Club News", Source = "CLUB ROOM", Date = career.Calendar.CurrentDate or "2026-07-01", Headline = "Training plan turns toward "..tostring(fixture.Opponent or "the next opponent"), Body = "Coaches are weighing sharpness, fitness and tactical trust before naming the next squad.", RelatedClub = club, RelatedFixture = fixture.Id, Importance = 52, Sentiment = "Focused"}, 12)
	end
	if #career.World.Social == 0 then
		pushBounded(career.World.Social, {Id = "social_start_"..tostring(career.Slot or 1), Author = "@voltra_touchline", Tone = "Analyst", Date = career.Calendar.CurrentDate or "2026-07-01", Body = tostring(career.Name or "The academy player").." has tools, but the first battle is earning trust without forcing the game."}, 10)
	end
	if #career.World.Activities == 0 then
		for id, template in ActivityTemplates do
			table.insert(career.World.Activities, {Id = id, Title = template.Title, Category = template.Category, Available = true, CooldownRemaining = 0, TimeCost = "Half day", EnergyCost = math.abs(template.Energy or 0), Summary = template.Body})
		end
	end
	career.World.Training = type(career.World.Training) == "table" and career.World.Training or {
		Week = math.floor((tonumber(career.Calendar.DayIndex) or 0) / 7) + 1,
		Load = tonumber(career.Condition and career.Condition.Workload) or 12,
		RecentGrades = {},
		Sessions = {
			{Id = "first_touch_pressure", Title = "First Touch Under Pressure", Family = "Technical", Focus = "Ball Control", BestGrade = "Unplayed", Mastery = 0},
			{Id = "passing_lane_recognition", Title = "Passing Lane Recognition", Family = "Tactical", Focus = "Passing", BestGrade = "Unplayed", Mastery = 0},
			{Id = "off_ball_run_timing", Title = "Off-Ball Run Timing", Family = "Movement", Focus = "Positioning", BestGrade = "Unplayed", Mastery = 0},
			{Id = "pressing_triggers", Title = "Pressing Triggers", Family = "Defensive", Focus = "Tactical Awareness", BestGrade = "Unplayed", Mastery = 0},
		},
	}
	career.World.Matchday = type(career.World.Matchday) == "table" and career.World.Matchday or {PhaseIndex = 0, ActiveFixtureId = nil, Decisions = {}, LastSummary = nil}
	return career.World
end

function Service.CompleteActivity(career: any, payload: any): (boolean, string, any?)
	payload = type(payload) == "table" and payload or {}
	local id = tostring(payload.ActivityId or "")
	local template = ActivityTemplates[id]
	if not template then return false, "Choose an available activity.", nil end
	local world = Service.EnsureCareerWorld(career)
	local dayIndex = math.floor(tonumber(career.Calendar.DayIndex) or 0)
	local lastDone = tonumber(world.ActivityCooldowns[id])
	if lastDone and dayIndex - lastDone < template.Cooldown then return false, "That activity needs a little time before repeating.", nil end
	world.ActivityCooldowns[id] = dayIndex
	career.Condition = type(career.Condition) == "table" and career.Condition or {}
	career.Condition.Fatigue = math.clamp((tonumber(career.Condition.Fatigue) or 0) + (template.Fatigue or math.max(0, -(template.Energy or 0))), 0, 100)
	career.Condition.Fitness = math.clamp((tonumber(career.Condition.Fitness) or 90) + (template.Energy or 0) * 0.35, 0, 100)
	career.Condition.Sharpness = math.clamp((tonumber(career.Condition.Sharpness) or 58) + (template.Sharpness or 0), 0, 100)
	career.Relationships = type(career.Relationships) == "table" and career.Relationships or {}
	career.Relationships.Manager = math.clamp((tonumber(career.Relationships.Manager) or 50) + (template.Manager or 0), 0, 100)
	career.Relationships.CloseTeammate = math.clamp((tonumber(career.Relationships.CloseTeammate) or 45) + (template.Teammates or 0), 0, 100)
	career.Relationships.Agent = math.clamp((tonumber(career.Relationships.Agent) or 50) + (template.Agent or 0), 0, 100)
	local date = tostring(career.Calendar.CurrentDate or "2026-07-01")
	local choice = tostring(payload.Choice or "Balanced")
	local relationshipBonus = choice == "Team First" and 2 or choice == "Confident" and 1 or choice == "Respectful" and 2 or 0
	career.Relationships.Manager = math.clamp((tonumber(career.Relationships.Manager) or 50) + relationshipBonus, 0, 100)
	pushBounded(world.Notifications, {Id = "activity_"..id.."_"..tostring(dayIndex), Date = date, Title = template.Title, Body = template.Body}, 8)
	pushBounded(world.News, {Id = "news_activity_"..id.."_"..tostring(dayIndex), Category = template.Category, Source = template.Category == "Agent" and "AGENT DESK" or "TRAINING GROUND", Date = date, Headline = tostring(career.Name or "Your pro").." completes "..template.Title, Body = template.Body.." Approach: "..choice..".", RelatedClub = career.Club, Importance = 35, Sentiment = "Positive"}, 12)
	return true, template.Title.." completed.", {Condition = career.Condition, Relationships = career.Relationships, World = world}
end

function Service.SimulateTraining(career: any, payload: any): (boolean, string, any?)
	payload = type(payload) == "table" and payload or {}
	local world = Service.EnsureCareerWorld(career)
	local training = world.Training
	local sessionId = tostring(payload.SessionId or "first_touch_pressure")
	local intensity = tostring(payload.Intensity or "Normal")
	local session = nil
	for _, item in training.Sessions do if item.Id == sessionId then session = item break end end
	if not session then return false, "Choose an available training session.", nil end
	local fatigue = tonumber(career.Condition and career.Condition.Fatigue) or 0
	local sharpness = tonumber(career.Condition and career.Condition.Sharpness) or 58
	local intensityBoost = intensity == "Intense" and 10 or intensity == "Light" and -4 or intensity == "Recovery" and -10 or 3
	local score = math.clamp(58 + sharpness * 0.28 - fatigue * 0.18 + intensityBoost + (tonumber(session.Mastery) or 0) * 0.08, 1, 100)
	local grade = score >= 92 and "S" or score >= 82 and "A" or score >= 70 and "B" or score >= 58 and "C" or "D"
	local gain = math.floor(score * (intensity == "Intense" and 1.18 or intensity == "Light" and 0.76 or intensity == "Recovery" and 0.42 or 1))
	session.Mastery = math.clamp((tonumber(session.Mastery) or 0) + gain, 0, 1000)
	session.BestGrade = session.BestGrade == "S" and "S" or grade
	training.Load = math.clamp((tonumber(training.Load) or 12) + (intensity == "Intense" and 18 or intensity == "Normal" and 10 or intensity == "Light" and 5 or -8), 0, 100)
	pushBounded(training.RecentGrades, {Session = session.Title, Grade = grade, Score = math.floor(score), At = career.Calendar.CurrentDate or "2026-07-01"}, 6)
	career.Condition = type(career.Condition) == "table" and career.Condition or {}
	career.Condition.Fatigue = math.clamp((tonumber(career.Condition.Fatigue) or 0) + (intensity == "Intense" and 14 or intensity == "Normal" and 8 or intensity == "Light" and 4 or -10), 0, 100)
	career.Condition.Sharpness = math.clamp((tonumber(career.Condition.Sharpness) or 58) + (grade == "S" and 5 or grade == "A" and 4 or grade == "B" and 3 or grade == "C" and 1 or 0), 0, 100)
	pushBounded(world.Notifications, {Id = "training_"..sessionId.."_"..tostring(career.Calendar.DayIndex or 0), Date = career.Calendar.CurrentDate, Title = session.Title.."  "..grade, Body = "Coach notes decision quality, execution and tactical habits before updating your development plan."}, 8)
	return true, "Training completed: "..grade, {Training = training, Condition = career.Condition}
end

function Service.AdvanceToImportantEvent(career: any): (boolean, string, any?)
	for _ = 1, 14 do
		local fixture = currentFixture(career)
		local nextDateValue = fixture and tostring(fixture.Date or "") or ""
		Service.AdvanceDay(career)
		if nextDateValue ~= "" and tostring(career.Calendar.CurrentDate) == nextDateValue then
			return true, "Advanced to match day.", {World = career.World, Calendar = career.Calendar}
		end
		if type(career.World.Notifications) == "table" and #career.World.Notifications > 0 and tostring(career.World.Notifications[1].Date) == tostring(career.Calendar.CurrentDate) then
			return true, "Advanced to an important career event.", {World = career.World, Calendar = career.Calendar}
		end
	end
	return true, "Advanced through routine days.", {World = career.World, Calendar = career.Calendar}
end

function Service.AdvanceMatchday(career: any, payload: any): (boolean, string, any?)
	payload = type(payload) == "table" and payload or {}
	local world = Service.EnsureCareerWorld(career)
	local matchday = world.Matchday
	local fixture = currentFixture(career)
	if not fixture then return false, "No fixture available.", nil end
	matchday.ActiveFixtureId = fixture.Id
	local current = math.clamp(math.floor(tonumber(matchday.PhaseIndex) or 0) + 1, 1, #MatchdayPhases)
	matchday.PhaseIndex = current
	local phase = MatchdayPhases[current]
	local role = tostring(career.ClubState and career.ClubState.SquadRole or "Prospect")
	local starts = (tonumber(career.Overall) or 65) >= 72 or string.find(role, "Starter") ~= nil or string.find(role, "Important") ~= nil
	matchday.Role = starts and "Starting" or current < 6 and "Substitute" or "Substitute Window"
	matchday.Instruction = tostring(career.Identity and career.Identity.PrimaryPosition or "ST") == "CM" and "Offer a safe passing option and track the central runner." or "Keep your role discipline and attack the space when it opens."
	if phase == "Full-Time" then
		local success, _, fixtureResult = Service.SimulateNextFixture(career, "career_matchday_"..tostring(fixture.Id))
		matchday.LastSummary = success and fixtureResult or matchday.LastSummary
		career.Condition.Form = math.clamp((tonumber(career.Condition.Form) or 50) + 4, 0, 100)
		career.Relationships.PerformanceTrust = math.clamp((tonumber(career.Relationships.PerformanceTrust) or tonumber(career.Relationships.Manager) or 40) + 3, 0, 100)
		pushBounded(world.News, {Id = "match_report_"..tostring(fixture.Id), Category = "My Career", Source = "FULL TIME", Date = career.Calendar.CurrentDate, Headline = tostring(career.Name or "Your pro").." completes a disciplined matchday", Body = "The staff highlight role compliance, fitness management and steady development after "..tostring(fixture.Home).." vs "..tostring(fixture.Away)..".", RelatedFixture = fixture.Id, Importance = 70, Sentiment = "Measured"}, 12)
	elseif phase == "Recovery" then
		matchday.PhaseIndex = 0
	end
	return true, phase, {Matchday = matchday, Fixture = fixture}
end

function Service.AdvanceDay(career: any)
	local world = Service.EnsureCareerWorld(career)
	local current = tostring(career.Calendar.CurrentDate or "2026-07-01")
	local year, month, day = string.match(current, "^(%d%d%d%d)%-(%d%d)%-(%d%d)$")
	local stamp = os.time({year = tonumber(year) or 2026, month = tonumber(month) or 7, day = (tonumber(day) or 1) + 1, hour = 12})
	career.Calendar.CurrentDate = os.date("!%Y-%m-%d", stamp)
	career.Calendar.DayIndex = math.max(0, math.floor(tonumber(career.Calendar.DayIndex) or 0) + 1)
	career.Condition = career.Condition or {}
	career.Condition.Fatigue = math.max(0, (tonumber(career.Condition.Fatigue) or 0) - 8)
	career.Condition.Fitness = math.clamp((tonumber(career.Condition.Fitness) or 90) + 3, 0, 100)
	career.Condition.Sharpness = math.clamp((tonumber(career.Condition.Sharpness) or 58) + 1, 0, 100)
	career.Condition.Confidence = math.clamp((tonumber(career.Condition.Confidence) or tonumber(career.Condition.Morale) or 60) + ((tonumber(career.Condition.Form) or 50) >= 55 and 1 or 0), 0, 100)
	local fixture = currentFixture(career)
	if fixture and tostring(fixture.Date) == career.Calendar.CurrentDate then
		pushBounded(world.Notifications, {Id = "matchday_"..tostring(fixture.Id), Date = career.Calendar.CurrentDate, Title = "Match Day", Body = tostring(fixture.Competition or "League").." against "..tostring(fixture.Opponent or "today's opponent").." needs your attention."}, 8)
		career.Calendar.NextActivity = tostring(fixture.Id)
	else
		local focus = career.Calendar.DayIndex % 3 == 0 and "film_room" or "study_opponent"
		career.Calendar.NextActivity = focus
	end
	if career.Calendar.DayIndex % 2 == 0 then
		local fixtureName = fixture and tostring(fixture.Opponent or "the next opponent") or "the league run-in"
		pushBounded(world.News, {Id = "daily_"..tostring(career.Calendar.DayIndex), Category = "Club News", Source = "VOLTRA DAILY", Date = career.Calendar.CurrentDate, Headline = tostring(career.Club or "Voltra Academy").." prepare for "..fixtureName, Body = "Training reports point to selection being shaped by fitness, sharpness and role discipline.", RelatedClub = career.Club, RelatedFixture = fixture and fixture.Id or nil, Importance = 42, Sentiment = "Focused"}, 12)
	end
	return world
end

function Service.SimulateNextFixture(career: any, operationId: string): (boolean, string, any?)
	career.Ledgers = type(career.Ledgers) == "table" and career.Ledgers or {}
	career.Ledgers.ProcessedMatchResultIds = type(career.Ledgers.ProcessedMatchResultIds) == "table" and career.Ledgers.ProcessedMatchResultIds or {}
	if career.Ledgers.ProcessedMatchResultIds[operationId] then return true, "Fixture already simulated.", nil end
	local fixtures = Service.GenerateFixtures(career)
	local fixture = nil
	for _, item in fixtures do if item.Completed ~= true then fixture = item break end end
	if not fixture then return false, "No fixture available.", nil end
	local seed = math.abs((tonumber(career.Revision) or 1) * 7919 + #fixtures * 97)
	local rng = Random.new(seed)
	local homeGoals = rng:NextInteger(0, 3)
	local awayGoals = rng:NextInteger(0, 3)
	fixture.Completed = true
	fixture.Score = tostring(homeGoals).." - "..tostring(awayGoals)
	fixture.ResultId = operationId
	career.Ledgers.ProcessedMatchResultIds[operationId] = true
	career.Statistics = type(career.Statistics) == "table" and career.Statistics or {}
	career.Statistics.Career = type(career.Statistics.Career) == "table" and career.Statistics.Career or {}
	local stats = career.Statistics.Career
	stats.Appearances = (tonumber(stats.Appearances) or 0) + 1
	stats.Starts = (tonumber(stats.Starts) or 0) + 1
	stats.Minutes = (tonumber(stats.Minutes) or 0) + 90
	stats.AverageRating = math.clamp(((tonumber(stats.AverageRating) or 6) + rng:NextNumber(5.8, 8.2)) / 2, 1, 10)
	career.Stats = career.Stats or {}
	career.Stats.Appearances = stats.Appearances
	career.Calendar.CompletedFixtureIds = career.Calendar.CompletedFixtureIds or {}
	career.Calendar.CompletedFixtureIds[fixture.Id] = true
	for _, item in fixtures do if item.Completed ~= true then career.Calendar.NextActivity = item.Id return true, "Fixture simulated.", fixture end end
	career.Calendar.NextActivity = "season_review"
	return true, "Fixture simulated.", fixture
end

return Service

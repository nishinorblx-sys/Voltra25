--!strict

local Relationship = require(script.Parent.PlayerRelationshipService)
local Coaching = require(script.Parent.CoachingStaffService)
local Scouting = require(script.Parent.ScoutAssignmentService)
local Academy = require(script.Parent.AcademyService)
local WorldNews = require(script.Parent.WorldNewsService)
local TransferWindow = require(script.Parent.TransferWindowService)
local TeamDatabase = require(script.Parent.Parent.Data.TeamDatabase)
local Service = {}

local SETUP_TASKS = {
	[1] = {
		{ Id = "board_welcome", Title = "Board welcome", Kind = "Acknowledge", Navigate = "HOME", Anchor = "SeasonPreparationStrip" },
		{ Id = "choose_league", Title = "Choose league", Kind = "League", Navigate = "CLUB", Anchor = "LeagueSelectionSection" },
		{ Id = "review_expectations", Title = "Review expectations", Kind = "Acknowledge", Navigate = "EXPECTATIONS", Anchor = "BoardExpectationsSection" },
		{ Id = "review_budget", Title = "Review budget", Kind = "Acknowledge", Navigate = "FINANCES", Anchor = "ClubFinancesSection" },
	},
	[2] = {
		{ Id = "coach_shortlist", Title = "Coach shortlist", Kind = "Acknowledge", Navigate = "TRAINING", Anchor = "CoachingStaffSection" },
		{ Id = "hire_coach", Title = "Hire a coach", Kind = "Coach", Navigate = "TRAINING", Anchor = "CoachingStaffSection" },
		{ Id = "training_identity", Title = "Set training identity", Kind = "Acknowledge", Navigate = "TRAINING", Anchor = "TrainingGroundWorkspace" },
	},
	[3] = {
		{ Id = "register_official_squad", Title = "Register official 22", Kind = "OfficialSquad", Navigate = "SQUAD", Anchor = "OfficialSquadWorkspace" },
		{ Id = "choose_captain", Title = "Choose captain", Kind = "Captain", Navigate = "SQUAD", Anchor = "OfficialSquadWorkspace" },
		{ Id = "review_contracts", Title = "Review contracts", Kind = "Acknowledge", Navigate = "SQUAD", Anchor = "OfficialSquadWorkspace" },
	},
	[4] = {
		{ Id = "assign_scout", Title = "Assign scouts", Kind = "Scout", Navigate = "MARKET", Anchor = "ScoutingNetworkSection" },
		{ Id = "create_watchlist", Title = "Create watchlist", Kind = "Acknowledge", Navigate = "MARKET", Anchor = "ScoutingNetworkSection" },
		{ Id = "review_transfer_needs", Title = "Review transfer needs", Kind = "Acknowledge", Navigate = "MARKET", Anchor = "ScoutingNetworkSection" },
	},
	[5] = {
		{ Id = "set_training", Title = "Set training", Kind = "Training", Navigate = "TRAINING", Anchor = "TrainingGroundWorkspace" },
		{ Id = "message_players", Title = "Message players", Kind = "Conversation", Navigate = "SQUAD", Anchor = "OfficialSquadWorkspace" },
		{ Id = "review_academy", Title = "Review academy", Kind = "Acknowledge", Navigate = "CLUB", Anchor = "AcademyReportSection" },
	},
	[6] = {
		{ Id = "choose_preseason", Title = "Choose preseason tournament", Kind = "Preseason", Navigate = "COMPETITIONS", Anchor = "PreseasonTournamentSection", Destination = "PRESEASON TOUR SELECTION" },
		{ Id = "confirm_matchday_squad", Title = "Confirm matchday squad", Kind = "MatchdaySquad", Navigate = "SQUAD", Anchor = "OfficialSquadWorkspace" },
		{ Id = "analyse_opponent", Title = "Analyse opponent", Kind = "Acknowledge", Navigate = "COMPETITIONS", Anchor = "RivalRevealSection", Destination = "OPPONENT SCOUT REPORT", FocusDestination = true },
	},
}

local TASK_BRIEFINGS = {
	board_welcome = "Read the board's opening message, the seven-day preparation plan, and the club's immediate operating priorities.",
	choose_league = "Choose the domestic league the club will enter, then review its fixture count, registration rules, and transfer windows.",
	review_expectations = "Review the board's first-season expectation: establish a registered, match-ready first team before competitive play begins.",
	review_budget = "Review the live club balance, transfer budget, wage cost, and the resources available for recruitment and staffing.",
	coach_shortlist = "Inspect every available coach, including specialisation, rating, capacity, cost, positive trait, and limitation.",
	hire_coach = "Hire at least one coach from the shortlist so training sessions can be scheduled.",
	training_identity = "Review the training section and decide which coaching specialisation will define the first preparation block.",
	register_official_squad = "Register exactly 22 eligible owned players in the official first-team squad.",
	choose_captain = "Open a registered player's dossier and select that player as the first-team captain.",
	review_contracts = "Inspect player contract length, wage expectations, agent profile, and any negotiation that requires attention.",
	assign_scout = "Choose a scout and launch a regional assignment with a position, age range, duration, and recruitment priority.",
	create_watchlist = "Review the scouting network and identify the profiles or positions that belong on the recruitment watchlist.",
	review_transfer_needs = "Compare the registered squad by position and note where recruitment depth is still required.",
	set_training = "Schedule a coach-led training session for the next day and select the players who will attend.",
	message_players = "Open a player dossier and complete a manager conversation about form, confidence, role, or expectations.",
	review_academy = "Read the latest academy report, including development change, potential estimate, and promotion recommendation.",
	choose_preseason = "Choose one of the three preseason tours after comparing difficulty, fixtures, credits, and coin rewards.",
	confirm_matchday_squad = "Confirm that a complete starting eleven is available from the registered official squad.",
	analyse_opponent = "Review the rival reveal, expected tactical identity, and the opponent's key player before matchday.",
}

local LEGACY_SETUP_FLAGS = {
	board_welcome = "BoardWelcomeSeen", review_expectations = "ExpectationsReviewed", review_budget = "BudgetReviewed",
	coach_shortlist = "CoachesReviewed", training_identity = "TrainingReviewed",
	create_watchlist = "ScoutsReviewed", review_academy = "AcademyReviewed",
}

local function dateAt(calendar: any, day: number): any
	local timestamp = calendar.StartTimestamp + (day - 1) * 86400
	return { Day = day, Timestamp = timestamp, Date = tonumber(os.date("!%d", timestamp)), Month = tonumber(os.date("!%m", timestamp)), Year = tonumber(os.date("!%Y", timestamp)), Weekday = tonumber(os.date("!%w", timestamp)) }
end

local function squadCount(profile: any): number
	local count = 0
	for _, cardId in profile.Squad or {} do if tostring(cardId or "") ~= "" then count += 1 end end
	return count
end

local function taskComplete(profile: any, definition: any, day: number): boolean
	local clubMode = profile.ClubMode
	if definition.Kind == "Acknowledge" then
		local setup = clubMode.ManagerSetup or {}
		local completed = setup.CompletedTasks or {}
		local legacyFlag = LEGACY_SETUP_FLAGS[definition.Id]
		local acknowledged = completed[definition.Id] == true or legacyFlag ~= nil and setup[legacyFlag] == true
		if definition.Id == "analyse_opponent" then return acknowledged and clubMode.Preseason.Selected == true and #(clubMode.Preseason.Fixtures or {}) > 0 end
		return acknowledged
	elseif definition.Kind == "League" then return tostring(clubMode.LeagueSelection.LeagueId or "") ~= ""
	elseif definition.Kind == "Coach" then return #(clubMode.CoachingStaff or {}) > 0
	elseif definition.Kind == "OfficialSquad" then return clubMode.OfficialSquad.RegistrationComplete == true and #(clubMode.OfficialSquad.Registered or {}) == 22
	elseif definition.Kind == "Captain" then return tostring(clubMode.OfficialSquad.CaptainId or "") ~= "" and table.find(clubMode.OfficialSquad.Registered or {}, clubMode.OfficialSquad.CaptainId) ~= nil
	elseif definition.Kind == "Scout" then return #(clubMode.ScoutAssignments or {}) > 0
	elseif definition.Kind == "Training" then return type(clubMode.TrainingSchedule[tostring(day + 1)]) == "table"
	elseif definition.Kind == "Conversation" then
		for _, history in clubMode.ConversationHistory or {} do for _, entry in history do if tonumber(entry.Day) == day then return true end end end
		return false
	elseif definition.Kind == "Preseason" then return clubMode.Preseason.Selected == true
	elseif definition.Kind == "MatchdaySquad" then return squadCount(profile) >= 11 and clubMode.OfficialSquad.RegistrationComplete == true end
	return false
end

local function acknowledgementAvailable(profile: any, definition: any, day: number): (boolean, string?)
	if definition.Kind ~= "Acknowledge" then return false, nil end
	if day > profile.ClubMode.ClubCalendar.CurrentDay then return false, "Available on preparation day " .. tostring(day) .. "." end
	if definition.Id == "analyse_opponent" then
		local preseason = profile.ClubMode.Preseason
		if preseason.Selected ~= true or #(preseason.Fixtures or {}) == 0 then return false, "Choose a preseason tournament before analysing an opponent." end
	end
	return true, nil
end

local function taskProgress(profile: any, definition: any, day: number): (number, number)
	local clubMode = profile.ClubMode
	if definition.Kind == "OfficialSquad" then return math.min(22, #(clubMode.OfficialSquad.Registered or {})), 22
	elseif definition.Kind == "Captain" then return taskComplete(profile, definition, day) and 1 or 0, 1
	elseif definition.Kind == "MatchdaySquad" then return math.min(11, squadCount(profile)), 11
	elseif definition.Kind == "Coach" then return math.min(1, #(clubMode.CoachingStaff or {})), 1
	elseif definition.Kind == "Scout" then return math.min(1, #(clubMode.ScoutAssignments or {})), 1
	elseif definition.Kind ~= "Acknowledge" then return taskComplete(profile, definition, day) and 1 or 0, 1 end
	return taskComplete(profile, definition, day) and 1 or 0, 1
end

local function tasks(profile: any, day: number): any
	local result = {}
	for _, definition in SETUP_TASKS[day] or {} do
		local progressCurrent, progressRequired = taskProgress(profile, definition, day)
		local canAcknowledge, blockedReason = acknowledgementAvailable(profile, definition, day)
		table.insert(result, {
			EventId = "setup:" .. definition.Id, TaskId = definition.Id, Kind = "Management", Title = definition.Title,
			Meaningful = true, IsTask = true, Required = true, Completed = taskComplete(profile, definition, day),
			Day = day, TaskKind = definition.Kind, Briefing = TASK_BRIEFINGS[definition.Id],
			CanAcknowledge = canAcknowledge, BlockedReason = blockedReason,
			Navigate = definition.Navigate, Anchor = definition.Anchor,
			DestinationLabel = definition.Destination or string.upper(tostring(definition.Navigate)),
			FocusDestination = definition.FocusDestination == true,
			ProgressCurrent = progressCurrent, ProgressRequired = progressRequired,
		})
	end
	return result
end

local function opponentBadge(teamId: any, supplied: any): any?
	if type(supplied) == "table" and next(supplied) ~= nil then return supplied end
	local roster = TeamDatabase.GetRoster(tostring(teamId or ""))
	local team = roster and roster.Team
	if not team then return nil end
	local identity = type(team.BadgeIdentity) == "table" and team.BadgeIdentity or type(team.badgeIdentity) == "table" and team.badgeIdentity or {}
	local colors = type(team.colors) == "table" and team.colors or {}
	return {
		PrimaryColor = identity.PrimaryColor or colors.Primary or "B7FF1A", SecondaryColor = identity.SecondaryColor or colors.Secondary or "050505",
		AccentColor = identity.AccentColor or colors.Accent or "D9D9D9", BadgePreset = identity.BadgePreset or team.badgePreset or "Modern",
		BadgeShape = identity.BadgeShape or "Shield", BadgeSymbol = identity.BadgeSymbol or "Football",
		BadgeColorBehavior = identity.BadgeColorBehavior or "Tri Color", BadgePattern = identity.BadgePattern, BadgeText = identity.BadgeText or team.logo,
	}
end

local function homeBadge(profile: any): any
	local identity = type(profile.ClubMembership) == "table" and profile.ClubMembership or {}
	return {
		PrimaryColor = identity.PrimaryColor or "B7FF1A", SecondaryColor = identity.SecondaryColor or "050505", AccentColor = identity.AccentColor or "D9D9D9",
		BadgePreset = identity.BadgePreset or "Modern", BadgeShape = identity.BadgeShape or "Shield", BadgeSymbol = identity.BadgeSymbol or "Volt V",
		BadgeColorBehavior = identity.BadgeColorBehavior or "Tri Color", BadgePattern = identity.BadgePattern, BadgeText = identity.Abbreviation or identity.Tag or "VTR",
	}
end

local function fixtureEvent(profile: any, fixture: any, day: number, title: string, opponent: string): any
	return {
		EventId = fixture.FixtureId, Kind = "Fixture", Title = title, Opponent = opponent, OpponentTeamId = fixture.OpponentTeamId,
		Meaningful = true, Played = fixture.Played == true, Result = fixture.Result, Day = day, Competition = fixture.Competition,
		Matchday = fixture.IsPreseason == true and nil or tonumber(fixture.Index),
		HomeTeamName = tostring(profile.ClubMembership and profile.ClubMembership.Name or "YOUR CLUB"), HomeBadgeIdentity = homeBadge(profile),
		OpponentBadgeIdentity = opponentBadge(fixture.OpponentTeamId, fixture.OpponentBadgeIdentity),
		HomeScore = math.max(0, math.floor(tonumber(fixture.HomeScore) or 0)), AwayScore = math.max(0, math.floor(tonumber(fixture.AwayScore) or 0)),
	}
end

local function events(profile: any, day: number): any
	local result = {}
	local boundary = TransferWindow.BoundaryEvent(day)
	if boundary then boundary.EventId = "transfer-window:" .. tostring(day) boundary.Day = day table.insert(result, boundary) end
	for _, task in tasks(profile, day) do table.insert(result, task) end
	local preseason = profile.ClubMode.Preseason
	for _, fixture in preseason.Fixtures or {} do if fixture.Day == day then table.insert(result, fixtureEvent(profile, fixture, day, preseason.TournamentId ~= "" and "PRESEASON MATCH" or "PRESEASON FIXTURE", tostring(fixture.Opponent or "OPPONENT PENDING"))) end end
	if day == 7 and #preseason.Fixtures == 0 then table.insert(result, { EventId = "preseason:pending:1", Kind = "Fixture", Title = "FIRST PRESEASON MATCH", Opponent = "RIVAL REVEAL PENDING", Meaningful = true, Played = false }) end
	local progress = type(profile.CampaignProgress) == "table" and profile.CampaignProgress or {}
	local season = type(progress.ActiveSeason) == "table" and progress.ActiveSeason or {}
	for _, fixture in type(season.LeagueFixtures) == "table" and season.LeagueFixtures or {} do
		if tonumber(fixture.CalendarDay) == day then
			local event = fixtureEvent(profile, fixture, day, "MATCHDAY " .. tostring(fixture.Index or ""), tostring(fixture.OpponentTeamName or "OPPONENT"))
			event.Competition = "League"
			table.insert(result, event)
		end
	end
	for _, assignment in profile.ClubMode.ScoutAssignments do if assignment.ReturnDay == day then table.insert(result, { EventId = assignment.AssignmentId, Kind = "ScoutReturn", Title = assignment.ScoutName .. " report returns", Meaningful = true }) end end
	if day == 1 or (day - 1) % 30 == 0 then table.insert(result, { EventId = "academy:" .. tostring(day), Kind = "AcademyReport", Title = "Monthly Academy Report", Meaningful = true }) end
	if day % 7 == 2 then table.insert(result, { EventId = "training:" .. tostring(day), Kind = "Training", Title = "First-team training", Meaningful = false }) end
	if day % 28 == 0 then table.insert(result, { EventId = "board:" .. tostring(day), Kind = "BoardMeeting", Title = "Board performance review", Meaningful = true }) end
	return result
end

function Service.Tasks(profile: any, day: number): any return tasks(profile, math.floor(tonumber(day) or 0)) end

function Service.PendingTasks(profile: any, day: number): any
	local pending = {}
	for _, task in tasks(profile, math.floor(tonumber(day) or 0)) do if task.Required and not task.Completed then table.insert(pending, task) end end
	return pending
end

function Service.AcknowledgeTask(profile: any, taskId: string, taskDay: number?): (boolean, string)
	local calendar = profile.ClubMode.ClubCalendar
	local definition
	local definitionDay = math.floor(tonumber(taskDay) or calendar.CurrentDay)
	for _, candidate in SETUP_TASKS[definitionDay] or {} do if candidate.Id == taskId then definition = candidate break end end
	if not definition then
		for scheduledDay, candidates in SETUP_TASKS do
			for _, candidate in candidates do
				if candidate.Id == taskId then definition = candidate;definitionDay = scheduledDay;break end
			end
			if definition then break end
		end
	end
	if not definition then return false, "That task is not part of today's checklist." end
	if definitionDay > calendar.CurrentDay then return false, "That briefing is not available until preparation day " .. tostring(definitionDay) .. "." end
	if definition.Kind ~= "Acknowledge" then return false, "Complete this task in its Club Mode section." end
	local available, blockedReason = acknowledgementAvailable(profile, definition, definitionDay)
	if not available then return false, blockedReason or "Complete the required preparation first." end
	profile.ClubMode.ManagerSetup = type(profile.ClubMode.ManagerSetup) == "table" and profile.ClubMode.ManagerSetup or {}
	local setup = profile.ClubMode.ManagerSetup
	setup.CompletedTasks = type(setup.CompletedTasks) == "table" and setup.CompletedTasks or {}
	setup.CompletedTasks[taskId] = true
	local legacyFlag = LEGACY_SETUP_FLAGS[taskId]
	if legacyFlag then setup[legacyFlag] = true end
	return true, definition.Title .. " reviewed."
end

function Service.Month(profile: any): any
	local calendar = profile.ClubMode.ClubCalendar
	local current = dateAt(calendar, calendar.CurrentDay)
	local firstTimestamp = os.time({ year = current.Year, month = current.Month, day = 1, hour = 12 })
	local nextMonth = current.Month == 12 and os.time({ year = current.Year + 1, month = 1, day = 1, hour = 12 }) or os.time({ year = current.Year, month = current.Month + 1, day = 1, hour = 12 })
	local days = math.floor((nextMonth - firstTimestamp) / 86400)
	local cells = {}
	calendar.SelectedDay = math.clamp(math.floor(tonumber(calendar.SelectedDay) or calendar.CurrentDay), 1, calendar.CurrentDay)
	for date = 1, days do
		local timestamp = os.time({ year = current.Year, month = current.Month, day = date, hour = 12 })
		local day = math.floor((timestamp - calendar.StartTimestamp) / 86400) + 1
		local playable = day >= 1
		table.insert(cells, { Day = day, Date = date, Weekday = tonumber(os.date("!%w", timestamp)), Timestamp = timestamp, Current = day == calendar.CurrentDay, Future = playable and day > calendar.CurrentDay, Selectable = playable and day <= calendar.CurrentDay, TransferWindow = playable and TransferWindow.IsOpen(day) or false, TransferWindowBoundary = playable and TransferWindow.BoundaryEvent(day) ~= nil or false, Events = playable and events(profile, day) or {} })
	end
	local currentTasks = tasks(profile, calendar.CurrentDay)
	local pendingTasks = Service.PendingTasks(profile, calendar.CurrentDay)
	local fixturePending = false
	for _, event in events(profile, calendar.CurrentDay) do if event.Kind == "Fixture" and event.Played ~= true then fixturePending = true break end end
	local window = TransferWindow.Status(calendar.CurrentDay)
	window.NextBoundaryTimestamp = calendar.StartTimestamp + (window.NextBoundaryDay - 1) * 86400
	window.NextOpenTimestamp = calendar.StartTimestamp + (window.NextOpenDay - 1) * 86400
	window.BoundaryDateLabel = os.date("!%d %B %Y", window.NextBoundaryTimestamp):upper()
	window.NextOpenDateLabel = os.date("!%d %B %Y", window.NextOpenTimestamp):upper()
	return { Month = current.Month, Year = current.Year, CurrentDay = calendar.CurrentDay, CurrentTimestamp = calendar.CurrentTimestamp, Cells = cells, SelectedDay = calendar.SelectedDay, SelectedEvents = events(profile, calendar.SelectedDay), TransferWindowOpen = window.Open, TransferWindow = window, CurrentTasks = currentTasks, PendingTasks = pendingTasks, RequiredTaskCount = #currentTasks, CompletedTaskCount = #currentTasks - #pendingTasks, CanAdvance = #pendingTasks == 0 and not fixturePending, AdvanceBlockReason = fixturePending and "COMPLETE TODAY'S FIXTURE" or nil }
end

function Service.Advance(profile: any, requestId: string): (boolean, string, any?)
	local calendar = profile.ClubMode.ClubCalendar
	if calendar.ProcessedDays[requestId] then return true, "Advance Day already processed.", calendar.ProcessedDays[requestId] end
	local todayTasks = tasks(profile, calendar.CurrentDay)
	local pendingTasks = Service.PendingTasks(profile, calendar.CurrentDay)
	if #pendingTasks > 0 then return false, "Complete today's tasks first (" .. tostring(#todayTasks - #pendingTasks) .. "/" .. tostring(#todayTasks) .. "): " .. pendingTasks[1].Title .. ".", { PendingTasks = pendingTasks } end
	for _, event in events(profile, calendar.CurrentDay) do if event.Kind == "Fixture" and event.Played ~= true then return false, "Complete the fixture before advancing the calendar.", Service.Month(profile) end end
	local nextDay = calendar.CurrentDay + 1
	Coaching.ProcessDay(profile, nextDay)
	Relationship.DailyDrift(profile)
	Scouting.ProcessDay(profile, nextDay)
	Academy.ProcessDay(profile, nextDay)
	WorldNews.Generate(profile, nextDay)
	calendar.CurrentDay = nextDay
	calendar.CurrentTimestamp = calendar.StartTimestamp + (nextDay - 1) * 86400
	calendar.SelectedDay = nextDay
	profile.ClubMode.WorldSimulation.Day = nextDay
	profile.ClubMode.OfficialSquad.RegistrationWindowOpen = TransferWindow.IsOpen(nextDay)
	if TransferWindow.IsOpen(nextDay) and #profile.ClubMode.IncomingTransfers > 0 then
		for _, incoming in profile.ClubMode.IncomingTransfers do for _, card in profile.PlayerCardInventory or {} do if tostring(card.cardInstanceId or card.Id) == incoming.CardInstanceId then card.location = "club" card.Location = "club" break end end end
		profile.ClubMode.IncomingTransfers = {}
	end
	local receipt = { RequestId = requestId, Day = nextDay, Timestamp = calendar.CurrentTimestamp }
	calendar.ProcessedDays[requestId] = receipt
	local boundary = TransferWindow.BoundaryEvent(nextDay)
	return true, "Advanced to " .. os.date("!%A %d %B", calendar.CurrentTimestamp) .. "." .. (boundary and " " .. boundary.Title .. "." or ""), receipt
end

function Service.SelectDay(profile: any, day: number): (boolean, string)
	day = math.floor(tonumber(day) or 0)
	if day < 1 then return false, "That date is outside the visible calendar." end
	if day > profile.ClubMode.ClubCalendar.CurrentDay then return false, "You cannot open a future calendar date." end
	profile.ClubMode.ClubCalendar.SelectedDay = day
	return true, "Calendar date selected."
end

return Service

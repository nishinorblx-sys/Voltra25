--!strict

local Migration = {}

local function copy(value: any): any
	if type(value) ~= "table" then return value end
	local result = {}
	for key, child in value do result[copy(key)] = copy(child) end
	return result
end

local function merge(target: any, defaults: any)
	for key, value in defaults do
		if target[key] == nil then target[key] = copy(value)
		elseif type(value) == "table" and type(target[key]) == "table" then merge(target[key], value) end
	end
end

local function cardId(card: any): string
	return tostring(card and (card.cardInstanceId or card.Id) or "")
end

local ROLE_RATES = { ["Club Star"] = .85, ["Key Player"] = .72, ["Important Player"] = .58, ["Role Player"] = .38, Prospect = .18, Backup = .08 }
local ROLE_INDEX = { Backup = 1, Prospect = 2, ["Role Player"] = 3, ["Important Player"] = 4, ["Key Player"] = 5, ["Club Star"] = 6 }

local function squadExpectations(profile: any): any
	local players = {}
	for _, card in profile.PlayerCardInventory or {} do
		local id = cardId(card)
		if id ~= "" and card.location ~= "transfer_list" then table.insert(players, { Id = id, Rating = math.clamp(math.floor(tonumber(card.overall or card.Rating) or 60), 1, 99) }) end
	end
	table.sort(players, function(a, b) if a.Rating ~= b.Rating then return a.Rating > b.Rating end return a.Id < b.Id end)
	local total = 0
	for _, player in players do total += player.Rating end
	local count = math.max(1, #players)
	local average = total / count
	local keyCutoff = math.min(count, 4)
	local importantCutoff = math.min(count, 9)
	local roleCutoff = math.min(count, 16)
	local prospectCutoff = math.min(count, 19)
	local result = {}
	for rank, player in players do
		local role = rank == 1 and "Club Star" or rank <= keyCutoff and "Key Player" or rank <= importantCutoff and "Important Player" or rank <= roleCutoff and "Role Player" or rank <= prospectCutoff and "Prospect" or "Backup"
		result[player.Id] = { Role = role, Rank = rank, SquadOverall = math.floor(average + .5), QualityGap = math.floor((player.Rating - average) * 10 + .5) / 10 }
	end
	return result
end

local function defaults(now: number): any
	local start = now - now % 86400
	return {
		Version = 3,
		Migration = { Version = 0, ProjectConverted = false, ConvertedAt = 0 },
		ClubCalendar = { StartTimestamp = start, CurrentDay = 1, CurrentTimestamp = start, ProcessedDays = {}, SelectedDay = 1, SeasonYear = tonumber(os.date("!%Y", start)) or 2026 },
		OfficialSquad = { Registered = {}, CaptainId = "", RoleAssignments = {}, RegistrationComplete = false, RegistrationWindowOpen = true, IncomingTransfers = {} },
		PlayerRelationships = {}, PlayerContracts = {}, RolePromises = {}, PlayerMood = {}, ConversationHistory = {}, AgentProfiles = {}, ContractNegotiations = {},
		TrainingCredits = 120, CoachingStaff = {}, TrainingSchedule = {}, TrainingProcessingLedger = {}, TrainingResults = {}, CoachTransactionLedger = {},
		ScoutAssignments = {}, ScoutingReports = {}, ScoutSigningLedger = {}, AcademyRoster = {}, AcademyMonthlyReports = {},
		WorldSimulation = { Seed = 77125, Day = 1, LastProcessedDay = 0, CalendarVersion = 0, ScheduledSeasons = {}, Fixtures = {}, Leagues = {}, Results = {}, Transfers = {}, Trophies = {}, TopScorers = {} }, WorldNews = {}, WorldNewsVotes = {},
		LeagueSelection = { LeagueId = "", Locked = false, SelectedAt = 0 },
		Preseason = { TournamentId = "", Selected = false, Fixtures = {}, Completed = false, RewardLedger = {} },
		IncomingTransfers = {}, IndividualBoosters = { Inventory = { pace = 1, shooting = 1, passing = 1, dribbling = 1, defending = 1, physical = 1, confidence = 1, fitness_protection = 1 }, ApplicationLedger = {} },
		ClubAlumni = {}, RecruitmentArchive = {}, TrophyHistory = {}, LegacyClubReputation = 0,
		ManagerSetup = { BoardWelcomeSeen = false, ExpectationsReviewed = false, BudgetReviewed = false, CoachesReviewed = false, RolesReviewed = false, ScoutsReviewed = false, TrainingReviewed = false, AcademyReviewed = false, CompletedTasks = {} },
	}
end

local function migrateProject(profile: any, clubMode: any, now: number)
	if clubMode.Migration.ProjectConverted == true then return end
	local progress = type(profile.CampaignProgress) == "table" and profile.CampaignProgress or {}
	progress.Placement = type(progress.Placement) == "table" and progress.Placement or {}
	progress.Placement.Completed = true
	progress.Placement.Reason = "Placement retired; converted to day-by-day Club Mode"
	local active = type(progress.ActiveProject) == "table" and progress.ActiveProject or nil
	if active then
		local id = tostring(active.CardInstanceId or "")
		if id ~= "" then
			profile.PlayerCardMeta = type(profile.PlayerCardMeta) == "table" and profile.PlayerCardMeta or {}
			local meta = type(profile.PlayerCardMeta[id]) == "table" and profile.PlayerCardMeta[id] or {}
			profile.PlayerCardMeta[id] = meta
			meta.IndividualDevelopment = type(meta.IndividualDevelopment) == "table" and meta.IndividualDevelopment or { XP = 0, CapacityUsed = 0 }
			meta.IndividualDevelopment.XP = math.max(0, math.floor(tonumber(meta.IndividualDevelopment.XP) or 0)) + math.max(0, math.floor(tonumber(active.XP) or 0))
			local pendingValue = math.max(0, math.floor(tonumber(active.PendingRewardValue or active.UnspentNodes or 0) or 0))
			clubMode.IndividualBoosters.Inventory.confidence = (tonumber(clubMode.IndividualBoosters.Inventory.confidence) or 0) + pendingValue
		end
	end
	for _, item in progress.ProjectHistory or {} do
		local stableId = tostring(item.ProjectId or item.CardInstanceId or item.PlayerName or #clubMode.ClubAlumni + 1)
		local found = false
		for _, alumni in clubMode.ClubAlumni do if alumni.AlumniId == stableId then found = true break end end
		if not found then table.insert(clubMode.ClubAlumni, { AlumniId = stableId, CardInstanceId = item.CardInstanceId, PlayerName = item.PlayerName or "CLUB ALUMNUS", CompletedAt = item.CompletedAt or now, Achievements = copy(item.AppliedNodeIds or {}), Destination = "CLUB HISTORY" }) end
	end
	clubMode.LegacyClubReputation = math.max(tonumber(clubMode.LegacyClubReputation) or 0, math.max(0, math.floor((tonumber(progress.HighestUnlockedDivision) or 1) * 100 + (tonumber(progress.TotalPromotions) or 0) * 250)))
	progress.ActiveProject = nil
	progress.ProjectHistory = {}
	clubMode.Migration.ProjectConverted = true
	clubMode.Migration.ConvertedAt = now
end

function Migration.Normalize(profile: any, timestamp: number?): (any, boolean)
	local now = math.floor(tonumber(timestamp) or os.time())
	local changed = type(profile.ClubMode) ~= "table"
	profile.ClubMode = type(profile.ClubMode) == "table" and profile.ClubMode or {}
	merge(profile.ClubMode, defaults(now))
	local clubMode = profile.ClubMode
	if (tonumber(clubMode.Version) or 0) < 3 then changed = true end
	if (tonumber(clubMode.Migration.Version) or 0) < 1 then
		migrateProject(profile, clubMode, now)
		clubMode.Migration.Version = 1
		changed = true
	end
	profile.PlayerCardMeta = type(profile.PlayerCardMeta) == "table" and profile.PlayerCardMeta or {}
	local expectations = squadExpectations(profile)
	for _, card in profile.PlayerCardInventory or {} do
		local id = cardId(card)
		if id ~= "" then
			profile.PlayerCardMeta[id] = type(profile.PlayerCardMeta[id]) == "table" and profile.PlayerCardMeta[id] or {}
			local meta = profile.PlayerCardMeta[id]
			local rating = math.clamp(math.floor(tonumber(card.overall or card.Rating) or 60), 1, 99)
			local expected = expectations[id] or { Role = "Role Player", Rank = 1, SquadOverall = rating, QualityGap = 0 }
			clubMode.PlayerMood[id] = type(clubMode.PlayerMood[id]) == "table" and clubMode.PlayerMood[id] or { Score = 0, LastReason = "Joined the first-team environment", UpdatedDay = clubMode.ClubCalendar.CurrentDay }
			clubMode.PlayerRelationships[id] = type(clubMode.PlayerRelationships[id]) == "table" and clubMode.PlayerRelationships[id] or { ManagerTrust = 50, Starts = 0, Minutes = 0, Appearances = 0, BrokenPromises = 0, LastConversationDay = 0, ManagerSessionsThisWeek = 0, SessionWeek = 1, UrgentPending = false }
			local roleMultiplier = ({ ["Backup"] = .72, ["Prospect"] = .84, ["Role Player"] = 1, ["Important Player"] = 1.18, ["Key Player"] = 1.4, ["Club Star"] = 1.68 })[expected.Role] or 1
			local initialWage = math.max(300, math.floor((350 + math.max(0, rating - 45) ^ 2 * .8) * roleMultiplier / 10 + .5) * 10)
			clubMode.PlayerContracts[id] = type(clubMode.PlayerContracts[id]) == "table" and clubMode.PlayerContracts[id] or { MatchesRemaining = 24, WeeklyWage = initialWage, LengthMatches = 24, SigningBonus = 0, AgentFee = 0, AppearanceBonus = 0, PerformanceBonus = 0, ReleaseClause = 0, QualificationBonus = 0, Status = "Active" }
			local previousPromise = clubMode.RolePromises[id]
			local hasExplicitAssignment = type(clubMode.OfficialSquad.RoleAssignments) == "table" and clubMode.OfficialSquad.RoleAssignments[id] ~= nil
			local migrateRelativeRole = type(previousPromise) ~= "table" or (previousPromise.ExpectedRole == nil and not hasExplicitAssignment)
			clubMode.RolePromises[id] = type(previousPromise) == "table" and previousPromise or { Role = expected.Role, ExpectedStartRate = ROLE_RATES[expected.Role], WindowAppearances = 0, WindowStarts = 0, Warning = false, Broken = false }
			local promise = clubMode.RolePromises[id]
			if migrateRelativeRole then promise.Role = expected.Role promise.ExpectedStartRate = ROLE_RATES[expected.Role] end
			promise.ExpectedRole = expected.Role
			promise.SquadRank = expected.Rank
			promise.SquadOverall = expected.SquadOverall
			promise.QualityGap = expected.QualityGap
			promise.ExpectedRoleStartRate = ROLE_RATES[expected.Role]
			promise.RoleMoodModifier = math.clamp(((ROLE_INDEX[tostring(promise.Role)] or 1) - (ROLE_INDEX[expected.Role] or 1)) * 15, -45, 30)
			clubMode.ConversationHistory[id] = type(clubMode.ConversationHistory[id]) == "table" and clubMode.ConversationHistory[id] or {}
			clubMode.AgentProfiles[id] = type(clubMode.AgentProfiles[id]) == "table" and clubMode.AgentProfiles[id] or { Archetype = ({ "Loyal Adviser", "Career Planner", "Cooperative Professional", "Data Negotiator", "Hard Negotiator", "Super Agent" })[(rating + #id) % 6 + 1], Difficulty = math.clamp(math.floor((rating - 45) / 11) + 1, 1, 5) }
			meta.IndividualBoosters = type(meta.IndividualBoosters) == "table" and meta.IndividualBoosters or { Active = {}, PermanentCapacityUsed = 0 }
		end
	end
	clubMode.Version = 3
	return clubMode, changed
end

return Migration

--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local CompetitionConfig = require(ReplicatedStorage.VTR.Shared.CompetitionConfig)
local TeamDatabase = require(script.Parent.Parent.Data.TeamDatabase)

local Generator = {}

local function hash(value: string): number
	local result = 2166136261
	for index = 1, #value do
		result = bit32.bxor(result, string.byte(value, index))
		result = bit32.band(result * 16777619, 0x7fffffff)
	end
	return math.max(1, result)
end

local function shuffledTeams(seed: number, count: number, excludedId: string?): { any }
	local candidates = {}
	for _, team in TeamDatabase.Teams do
		if team.teamId ~= excludedId and TeamDatabase.GetRoster(team.teamId) then table.insert(candidates, TeamDatabase.Summary(team)) end
	end
	local random = Random.new(seed)
	for index = #candidates, 2, -1 do
		local other = random:NextInteger(1, index)
		candidates[index], candidates[other] = candidates[other], candidates[index]
	end
	local result = {}
	for index = 1, math.min(count, #candidates) do table.insert(result, candidates[index]) end
	return result
end

local function entry(id: string, name: string, overall: number, seed: number): any
	return { TeamId = id, TeamName = name, Overall = overall, Seed = seed, Played = 0, Wins = 0, Draws = 0, Losses = 0, GF = 0, GA = 0, GD = 0, Points = 0 }
end

local function fixture(runId: string, index: number, round: number, stage: string, opponent: any): any
	return { FixtureId = runId .. ":" .. tostring(index), Index = index, Round = round, Stage = stage, OpponentTeamId = opponent.teamId, OpponentTeamName = opponent.teamName, OpponentOverall = opponent.overall, Played = false }
end

local function teamSnapshot(row: any): any
	return { TeamId = row.TeamId, TeamName = row.TeamName, Overall = row.Overall, Seed = row.Seed }
end

local function findParticipant(run: any, teamId: string): any?
	for _, row in run.Participants do if row.TeamId == teamId then return row end end
	return nil
end

local function addBracketStage(run: any, stage: string, entrants: { any }): any
	local ordered = {}
	local background = {}
	for index = 1, #entrants, 2 do
		local first = entrants[index]
		local second = entrants[index + 1]
		if first and second then
			if first.TeamId == run.UserClubId then
				table.insert(ordered, first)
				table.insert(ordered, second)
			elseif second.TeamId == run.UserClubId then
				table.insert(ordered, second)
				table.insert(ordered, first)
			else
				table.insert(background, first)
				table.insert(background, second)
			end
		end
	end
	for _, row in background do table.insert(ordered, row) end
	local stageState = { Stage = stage, Matches = {}, Completed = false }
	for index = 1, #ordered, 2 do
		local home = ordered[index]
		local away = ordered[index + 1]
		if home and away then
			table.insert(stageState.Matches, {
				MatchId = run.RunId .. ":bracket:" .. stage .. ":" .. tostring(math.ceil(index / 2)), Stage = stage,
				Home = teamSnapshot(home), Away = teamSnapshot(away), Played = false, WinnerTeamId = nil,
			})
		end
	end
	table.insert(run.Bracket.Stages, stageState)
	run.Bracket.CurrentStage = stage
	return stageState
end

local function userBracketMatch(run: any, stageState: any): any?
	for _, match in stageState.Matches do
		if match.Home.TeamId == run.UserClubId or match.Away.TeamId == run.UserClubId then return match end
	end
	return nil
end

local function openUserBracketFixture(run: any, stageState: any)
	local match = userBracketMatch(run, stageState)
	if not match then return end
	local opponent = match.Home.TeamId == run.UserClubId and match.Away or match.Home
	local nextFixture = fixture(run.RunId, #run.Fixtures + 1, #run.Fixtures + 1, stageState.Stage, { teamId = opponent.TeamId, teamName = opponent.TeamName, overall = opponent.Overall })
	nextFixture.FixtureId = match.MatchId
	table.insert(run.Fixtures, nextFixture)
	run.CurrentFixtureIndex = #run.Fixtures
	run.CurrentFixtureId = nextFixture.FixtureId
end

local function createKnockout(id: string, runId: string, teams: { any }, userClubId: string, userClubName: string, userOverall: number): any
	local participants = { entry(userClubId, userClubName, userOverall, 1) }
	for index, team in teams do table.insert(participants, entry(team.teamId, team.teamName, team.overall, index + 1)) end
	local run = {
		Version = 1, CompetitionId = id, RunId = runId, Format = "Knockout", Stage = "quarterfinal", Status = "Active",
		Participants = participants, OpponentPool = teams, UserClubId = userClubId, Fixtures = {}, CurrentFixtureIndex = 1,
		CurrentFixtureId = runId .. ":1", CreatedAt = os.time(), StartedAt = os.time(), UpdatedAt = os.time(), Champion = nil, EliminatedAt = nil, EliminationReason = nil, FinalPlacement = nil,
		PendingMatch = nil, PresentationQueue = {}, ResultLedger = {}, RewardReceipts = {}, QualificationSource = nil, RewardsClaimed = false, Bracket = { Stages = {}, CurrentStage = "quarterfinal" }, HistorySummary = nil,
	}
	local initial = {}
	for _, row in participants do table.insert(initial, row) end
	local stageState = addBracketStage(run, "quarterfinal", initial)
	openUserBracketFixture(run, stageState)
	return run
end

local function createContinental(id: string, runId: string, teams: { any }, userClubId: string, userClubName: string, userOverall: number, seedingBoost: number?): any
	local participants = { entry(userClubId, userClubName, userOverall, 1) }
	for index, team in teams do table.insert(participants, entry(team.teamId, team.teamName, team.overall, index + 1)) end
	local pots = { {}, {}, {} }
	local sorted = {}
	for _, row in participants do table.insert(sorted, { teamId = row.TeamId, teamName = row.TeamName, overall = row.Overall + (row.TeamId == userClubId and math.max(0, tonumber(seedingBoost) or 0) * 3 or 0) }) end
	table.sort(sorted, function(a, b) return a.overall > b.overall end)
	for index, team in sorted do table.insert(pots[math.clamp(math.ceil(index / 8), 1, 3)], team) end
	local drawPots = {}
	for potIndex, pot in pots do drawPots[potIndex] = {};for _, team in pot do table.insert(drawPots[potIndex], team.teamId) end end
	local selected = {}
	local fixtures = {}
	local random = Random.new(hash(runId .. ":pots"))
	for round = 1, 6 do
		local potIndex = math.ceil(round / 2)
		local pot = pots[potIndex]
		local choices = {}
		for _, team in pot do if team.teamId ~= userClubId and not selected[team.teamId] then table.insert(choices, team) end end
		if #choices == 0 then for _, team in teams do if team.teamId ~= userClubId and not selected[team.teamId] then table.insert(choices, team) end end end
		local opponent = choices[random:NextInteger(1, #choices)]
		selected[opponent.teamId] = true
		local scheduled = fixture(runId, round, round, "league_phase", opponent)
		scheduled.Pot = potIndex
		scheduled.UserIsHome = round % 2 == 1
		table.insert(fixtures, scheduled)
	end
	local positions = {}
	for index, row in participants do row.Position = index positions[row.TeamId] = index end
	return {
		Version = 1, CompetitionId = id, RunId = runId, Format = "LeagueKnockout", Stage = "league_phase", Status = "Active",
		Participants = participants, Fixtures = fixtures, CurrentFixtureIndex = 1, UserClubId = userClubId, Position = 1,
		CurrentFixtureId = fixtures[1].FixtureId, CreatedAt = os.time(), StartedAt = os.time(), UpdatedAt = os.time(), Champion = nil, EliminatedAt = nil, EliminationReason = nil, FinalPlacement = nil,
		PendingMatch = nil, PresentationQueue = {}, ResultLedger = {}, RewardReceipts = {}, QualificationSource = nil, RewardsClaimed = false,
		LeagueTable = { PositionByTeamId = positions, UpdatedAt = os.time() }, DrawPots = drawPots, SeedingBoost = math.max(0, tonumber(seedingBoost) or 0), Bracket = { Stages = {}, CurrentStage = nil }, DirectQualifiers = {}, HistorySummary = nil,
	}
end

function Generator.Create(id: string, userId: number, sequence: number, userClubId: string, userClubName: string, userOverall: number, seedingBoost: number?): any?
	local definition = CompetitionConfig.Get(id)
	if not definition or id == "club_league" or id == "global_ranked" or id == "global_nations_cup" then return nil end
	local runId = id .. ":" .. tostring(userId) .. ":" .. tostring(sequence)
	local opponents = shuffledTeams(hash(runId), definition.ParticipantCount - 1, userClubId)
	if #opponents < definition.ParticipantCount - 1 then return nil end
	if definition.Format == "LeagueKnockout" then return createContinental(id, runId, opponents, userClubId, userClubName, userOverall, seedingBoost) end
	return createKnockout(id, runId, opponents, userClubId, userClubName, userOverall)
end

local function update(row: any, goalsFor: number, goalsAgainst: number)
	row.Played += 1
	row.GF += goalsFor
	row.GA += goalsAgainst
	row.GD = row.GF - row.GA
	if goalsFor > goalsAgainst then row.Wins += 1 row.Points += 3 elseif goalsFor == goalsAgainst then row.Draws += 1 row.Points += 1 else row.Losses += 1 end
end

local function tableSort(rows: { any })
	table.sort(rows, function(a, b)
		if a.Points ~= b.Points then return a.Points > b.Points end
		if a.GD ~= b.GD then return a.GD > b.GD end
		if a.GF ~= b.GF then return a.GF > b.GF end
		return a.Seed < b.Seed
	end)
	for index, row in rows do row.Position = index end
end

local function updateLeagueTable(run: any)
	local positions = {}
	for _, row in run.Participants do positions[row.TeamId] = row.Position or row.Seed end
	run.LeagueTable = { PositionByTeamId = positions, UpdatedAt = os.time() }
end

local function simulateBackground(run: any, round: number, userOpponentId: string)
	local random = Random.new(hash(run.RunId .. ":round:" .. tostring(round)))
	local available = {}
	for _, row in run.Participants do if row.TeamId ~= run.UserClubId and row.TeamId ~= userOpponentId then table.insert(available, row) end end
	for index = #available, 2, -1 do
		local other = random:NextInteger(1, index)
		available[index], available[other] = available[other], available[index]
	end
	for index = 1, #available - 1, 2 do
		local home = available[index]
		local away = available[index + 1]
		local homeGoals = random:NextInteger(0, 3)
		local awayGoals = random:NextInteger(0, 3)
		update(home, homeGoals, awayGoals)
		update(away, awayGoals, homeGoals)
	end
end

local function simulateBracketMatch(run: any, match: any)
	if match.Played then return end
	local random = Random.new(hash(run.RunId .. ":" .. match.MatchId))
	local home = random:NextInteger(0, 3) + (match.Home.Overall > match.Away.Overall + 4 and 1 or 0)
	local away = random:NextInteger(0, 3) + (match.Away.Overall > match.Home.Overall + 4 and 1 or 0)
	local winner = nil
	if home == away then winner = random:NextNumber() >= .5 and match.Home.TeamId or match.Away.TeamId else winner = home > away and match.Home.TeamId or match.Away.TeamId end
	match.Played = true
	match.HomeScore = home
	match.AwayScore = away
	match.WinnerTeamId = winner
	match.DecidedBy = home == away and "Penalties" or "Regulation"
end

local function simulateBracketBackground(run: any, stageState: any)
	for _, match in stageState.Matches do if match.Home.TeamId ~= run.UserClubId and match.Away.TeamId ~= run.UserClubId then simulateBracketMatch(run, match) end end
	stageState.Completed = true
	for _, match in stageState.Matches do if not match.Played then stageState.Completed = false break end end
end

local function stageWinners(run: any, stageState: any): { any }
	local winners = {}
	for _, match in stageState.Matches do
		local row = findParticipant(run, tostring(match.WinnerTeamId or ""))
		if row then table.insert(winners, row) end
	end
	return winners
end

local function nextKnockoutStage(run: any, stage: string): string?
	if run.CompetitionId == "continental_crown" and stage == "playoff" then return "quarterfinal" end
	if stage == "quarterfinal" then return "semifinal" end
	if stage == "semifinal" then return "final" end
	return nil
end

local function finishRun(run: any, status: string, reason: string?)
	local finalStage = run.Stage
	run.Status = status
	run.Stage = status == "Champion" and "champion" or "eliminated"
	run.Champion = status == "Champion"
	run.CompletedAt = os.time()
	run.EliminatedAt = status == "Eliminated" and run.CompletedAt or nil
	run.EliminationReason = reason
	run.FinalPlacement = status == "Champion" and 1 or run.FinalPlacement
	run.HistorySummary = { Status = run.Status, FinalStage = finalStage, FinalPlacement = run.FinalPlacement, CompletedAt = run.CompletedAt }
end

local function advanceBracket(run: any, current: any, homeScore: number, awayScore: number, decidedWinner: string?)
	local stageState = run.Bracket.Stages[#run.Bracket.Stages]
	local match = userBracketMatch(run, stageState)
	if not match or match.MatchId ~= current.FixtureId then return end
	match.Played = true
	match.HomeScore = homeScore
	match.AwayScore = awayScore
	local userWon = homeScore > awayScore or homeScore == awayScore and decidedWinner == "Home"
	match.WinnerTeamId = userWon and run.UserClubId or (match.Home.TeamId == run.UserClubId and match.Away.TeamId or match.Home.TeamId)
	match.DecidedBy = homeScore == awayScore and "Penalties" or "Regulation"
	simulateBracketBackground(run, stageState)
	if not userWon then finishRun(run, "Eliminated", "Knockout defeat") return end
	local winners = stageWinners(run, stageState)
	if run.CompetitionId == "continental_crown" and stageState.Stage == "playoff" then
		for _, row in run.DirectQualifiers do table.insert(winners, row) end
	end
	local nextStage = nextKnockoutStage(run, stageState.Stage)
	if not nextStage then finishRun(run, "Champion", nil) return end
	local nextState = addBracketStage(run, nextStage, winners)
	run.Stage = nextStage
	openUserBracketFixture(run, nextState)
end

local function startContinentalKnockout(run: any)
	local direct = {}
	local playoffRows = {}
	for index, row in run.Participants do
		if index <= 4 then table.insert(direct, row) elseif index <= 12 then table.insert(playoffRows, row) end
	end
	local playoff = { playoffRows[1], playoffRows[8], playoffRows[2], playoffRows[7], playoffRows[3], playoffRows[6], playoffRows[4], playoffRows[5] }
	run.DirectQualifiers = {}
	for _, row in direct do table.insert(run.DirectQualifiers, teamSnapshot(row)) end
	local playoffState = addBracketStage(run, "playoff", playoff)
	local userInPlayoff = userBracketMatch(run, playoffState) ~= nil
	if userInPlayoff then
		run.Stage = "playoff"
		openUserBracketFixture(run, playoffState)
		return
	end
	simulateBracketBackground(run, playoffState)
	local quarterfinalists = stageWinners(run, playoffState)
	for _, row in direct do table.insert(quarterfinalists, row) end
	local quarterfinal = addBracketStage(run, "quarterfinal", quarterfinalists)
	run.Stage = "quarterfinal"
	openUserBracketFixture(run, quarterfinal)
end

function Generator.CurrentFixture(run: any): any?
	return run and run.Fixtures and run.Fixtures[run.CurrentFixtureIndex]
end

function Generator.Commit(run: any, homeScore: number, awayScore: number, decidedWinner: string?): any
	local current = Generator.CurrentFixture(run)
	if not current or current.Played then return run end
	current.Played = true
	current.HomeScore = homeScore
	current.AwayScore = awayScore
	current.Result = homeScore > awayScore and "Win" or homeScore < awayScore and "Loss" or decidedWinner == "Home" and "Win" or decidedWinner == "Away" and "Loss" or "Draw"
	current.PlayedAt = os.time()
	if run.Stage == "league_phase" then
		local user = findParticipant(run, run.UserClubId)
		if not user then return run end
		local opponent = nil
		for _, row in run.Participants do if row.TeamId == current.OpponentTeamId then opponent = row break end end
		update(user, homeScore, awayScore)
		if opponent then update(opponent, awayScore, homeScore) end
		simulateBackground(run, current.Round, current.OpponentTeamId)
		tableSort(run.Participants)
		updateLeagueTable(run)
		run.Position = user.Position
		if run.CurrentFixtureIndex >= 6 then
			if run.Position <= 12 then startContinentalKnockout(run) else run.FinalPlacement = run.Position finishRun(run, "Eliminated", "League phase position") end
		else run.CurrentFixtureIndex += 1 end
	else
		advanceBracket(run, current, homeScore, awayScore, decidedWinner)
	end
	local nextFixture = run.Status == "Active" and Generator.CurrentFixture(run) or nil
	run.CurrentFixtureId = nextFixture and nextFixture.FixtureId or nil
	run.UpdatedAt = os.time()
	return run
end

return Generator

--!strict

local Table = {}

local function copy(value: any): any
	if type(value) ~= "table" then return value end
	local result = {}
	for key, child in value do result[copy(key)] = copy(child) end
	return result
end

local function hash(value: string): number
	local result = 2166136261
	for index = 1, #value do
		result = bit32.bxor(result, string.byte(value, index))
		result = bit32.band(result * 16777619, 0x7fffffff)
	end
	return math.max(1, result)
end

local function row(participant: any, order: number): any
	return {
		ClubId = participant.ClubId, ClubName = participant.ClubName, Abbreviation = participant.Abbreviation,
		Overall = participant.Overall, IsUser = participant.IsUser == true, SeededOrder = order,
		Played = 0, Wins = 0, Draws = 0, Losses = 0, GoalsFor = 0, GoalsAgainst = 0, GoalDifference = 0, Points = 0, Form = {},
	}
end

local function pairKey(first: string, second: string): string
	return first < second and first .. "|" .. second or second .. "|" .. first
end

function Table.Create(participants: { any }, seed: number): any
	assert(#participants == 8, "Club League requires eight participants")
	local rows = {}
	local orderRandom = Random.new(seed)
	local orders = {}
	for index = 1, 8 do orders[index] = index end
	for index = #orders, 2, -1 do
		local swap = orderRandom:NextInteger(1, index)
		orders[index], orders[swap] = orders[swap], orders[index]
	end
	for index, participant in participants do rows[participant.ClubId] = row(participant, orders[index]) end
	local rotating = table.clone(participants)
	local matchdays = {}
	for day = 1, 7 do
		local fixtures = {}
		for index = 1, 4 do
			local left = rotating[index]
			local right = rotating[9 - index]
			local home = (day + index) % 2 == 0 and left or right
			local away = home == left and right or left
			table.insert(fixtures, {
				FixtureId = string.format("league:%d:%d:%s:%s", day, index, home.ClubId, away.ClubId), Matchday = day,
				HomeClubId = home.ClubId, AwayClubId = away.ClubId, Played = false, HomeGoals = nil, AwayGoals = nil,
			})
		end
		matchdays[day] = { Matchday = day, Fixtures = fixtures, Committed = false }
		local last = table.remove(rotating)
		table.insert(rotating, 2, last)
	end
	return { Version = 1, Seed = seed, Rows = rows, Matchdays = matchdays, HeadToHead = {}, UpdatedAt = 0 }
end

function Table.ApplyResult(state: any, fixture: any, homeGoals: number, awayGoals: number): boolean
	if type(state) ~= "table" or type(fixture) ~= "table" or fixture.Played == true then return false end
	local home = state.Rows[fixture.HomeClubId]
	local away = state.Rows[fixture.AwayClubId]
	if not home or not away then return false end
	homeGoals = math.clamp(math.floor(tonumber(homeGoals) or 0), 0, 20)
	awayGoals = math.clamp(math.floor(tonumber(awayGoals) or 0), 0, 20)
	fixture.Played = true
	fixture.HomeGoals = homeGoals
	fixture.AwayGoals = awayGoals
	for _, current in { home, away } do current.Played += 1 end
	home.GoalsFor += homeGoals
	home.GoalsAgainst += awayGoals
	away.GoalsFor += awayGoals
	away.GoalsAgainst += homeGoals
	home.GoalDifference = home.GoalsFor - home.GoalsAgainst
	away.GoalDifference = away.GoalsFor - away.GoalsAgainst
	local homeForm, awayForm
	if homeGoals > awayGoals then
		home.Wins += 1 home.Points += 3 away.Losses += 1 homeForm, awayForm = "W", "L"
	elseif awayGoals > homeGoals then
		away.Wins += 1 away.Points += 3 home.Losses += 1 homeForm, awayForm = "L", "W"
	else
		home.Draws += 1 away.Draws += 1 home.Points += 1 away.Points += 1 homeForm, awayForm = "D", "D"
	end
	table.insert(home.Form, homeForm)
	table.insert(away.Form, awayForm)
	while #home.Form > 5 do table.remove(home.Form, 1) end
	while #away.Form > 5 do table.remove(away.Form, 1) end
	state.HeadToHead[pairKey(home.ClubId, away.ClubId)] = { HomeClubId = home.ClubId, AwayClubId = away.ClubId, HomeGoals = homeGoals, AwayGoals = awayGoals }
	state.UpdatedAt = os.time()
	return true
end

local function simulateScore(state: any, fixture: any): (number, number)
	local home = state.Rows[fixture.HomeClubId]
	local away = state.Rows[fixture.AwayClubId]
	local random = Random.new(hash(tostring(state.Seed) .. ":" .. fixture.FixtureId))
	local delta = math.clamp(((tonumber(home.Overall) or 70) - (tonumber(away.Overall) or 70)) / 18, -1.2, 1.2)
	local homeGoals = math.clamp(math.floor(random:NextNumber(0, 3.65) + 0.35 + math.max(0, delta)), 0, 6)
	local awayGoals = math.clamp(math.floor(random:NextNumber(0, 3.35) + math.max(0, -delta)), 0, 6)
	return homeGoals, awayGoals
end

function Table.CommitMatchday(state: any, matchday: number, userClubId: string, userGoals: number, opponentGoals: number): boolean
	local day = state and state.Matchdays and state.Matchdays[matchday]
	if type(day) ~= "table" or day.Committed == true then return false end
	local userFixture = nil
	for _, fixture in day.Fixtures do
		if fixture.HomeClubId == userClubId or fixture.AwayClubId == userClubId then userFixture = fixture break end
	end
	if not userFixture then return false end
	if userFixture.HomeClubId == userClubId then Table.ApplyResult(state, userFixture, userGoals, opponentGoals) else Table.ApplyResult(state, userFixture, opponentGoals, userGoals) end
	for _, fixture in day.Fixtures do
		if fixture.Played ~= true then
			local homeGoals, awayGoals = simulateScore(state, fixture)
			Table.ApplyResult(state, fixture, homeGoals, awayGoals)
		end
	end
	day.Committed = true
	return true
end

local function headToHead(state: any, first: any, second: any): number
	local result = state.HeadToHead[pairKey(first.ClubId, second.ClubId)]
	if not result then return 0 end
	local firstGoals = result.HomeClubId == first.ClubId and result.HomeGoals or result.AwayGoals
	local secondGoals = result.HomeClubId == second.ClubId and result.HomeGoals or result.AwayGoals
	return firstGoals - secondGoals
end

function Table.Sorted(state: any): { any }
	local rows = {}
	for _, value in state and state.Rows or {} do table.insert(rows, copy(value)) end
	table.sort(rows, function(first, second)
		if first.Points ~= second.Points then return first.Points > second.Points end
		if first.GoalDifference ~= second.GoalDifference then return first.GoalDifference > second.GoalDifference end
		if first.GoalsFor ~= second.GoalsFor then return first.GoalsFor > second.GoalsFor end
		local direct = headToHead(state, first, second)
		if direct ~= 0 then return direct > 0 end
		return first.SeededOrder < second.SeededOrder
	end)
	for index, value in rows do value.Position = index end
	return rows
end

function Table.Position(state: any, clubId: string): number
	for index, value in Table.Sorted(state) do if value.ClubId == clubId then return index end end
	return 8
end

return Table

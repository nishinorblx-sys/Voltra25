--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ClubDynastyConfig = require(ReplicatedStorage.VTR.Shared.ClubDynastyConfig)
local UIConfig = require(ReplicatedStorage.VTR.Shared.UIConfig)
local CompetitionConfig = require(ReplicatedStorage.VTR.Shared.CompetitionConfig)
local ClubLeagueTable = require(ReplicatedStorage.VTR.Shared.ClubLeagueTable)
local CampaignConfig = require(ReplicatedStorage.VTR.Shared.CampaignAscensionConfig)
local Migration = require(script.Parent.Parent.Services.ClubDynastyMigration)
local CampaignMigration = require(script.Parent.Parent.Services.CampaignMigration)
local Generator = require(script.Parent.Parent.Services.CompetitionGenerator)
local CompetitionService = require(script.Parent.Parent.Services.CompetitionService)
local MatchResultPipeline = require(script.Parent.Parent.Services.MatchResultPipeline)
local RankedSquadService = require(script.Parent.Parent.Services.RankedSquadService)
local SquadService = require(script.Parent.Parent.Services.SquadService)
local CardInstanceFactory = require(script.Parent.Parent.Data.CardInstanceFactory)
local PlayerDatabase = require(script.Parent.Parent.Data.PlayerDatabase)

local Tests = {}

local function expect(condition: any, message: string)
	if not condition then error(message, 2) end
end

local function profile(overrides: any?): any
	local value = { Onboarding = { Complete = false }, PlayabilityProgress = {}, UIState = { LastPage = "Play" }, WorldCupHistory = {}, CampaignProgress = CampaignConfig.CreateProgress() }
	for key, child in overrides or {} do value[key] = child end
	return value
end

function Tests.Run(): any
	local results = { Passed = 0, Failed = 0, Failures = {}, Names = {} }
	local function test(name: string, callback: () -> ())
		local ok, message = pcall(callback)
		table.insert(results.Names, name)
		if ok then results.Passed += 1 else results.Failed += 1 table.insert(results.Failures, name .. ": " .. tostring(message)) end
	end

	local placement = CampaignConfig.CreateProgress()
	placement.Placement.Fixture = { FixtureId = "placement_fixture" }
	local activeSeason = CampaignConfig.CreateProgress()
	activeSeason.ActiveSeason = { SeasonId = "active_season", DivisionId = "street_league", Status = "Active", LeagueFixtures = {}, LeagueTable = {} }
	local promotion = CampaignConfig.CreateProgress()
	promotion.ActiveSeason = { SeasonId = "promotion_season", DivisionId = "city_championship", Status = "AwaitingSigning", LeagueFixtures = {}, LeagueTable = {}, PendingPromotionChoice = { ChoiceId = "promotion_choice", Claimed = false, Options = { "player_1" } } }
	local project = CampaignConfig.CreateProgress()
	project.ActiveProject = { CardInstanceId = "project_card", PlayerName = "PROJECT PLAYER", XP = 7, XPGrantLedger = { fixture = true }, AppliedNodeIds = {} }
	local facilities = CampaignConfig.CreateProgress()
	facilities.Facilities.scouting = 3
	facilities.Facilities.stadium = 2
	facilities.FacilityPoints = 9
	local champion = CampaignConfig.CreateProgress()
	champion.AscensionChampion = true
	champion.HighestUnlockedDivision = 10
	local stale = CampaignConfig.CreateProgress()
	stale.PendingMatch = { PendingId = "stale_pending", FixtureId = "fixture_stale", ExpiresAt = 1, ResultState = "Pending" }
	local committed = CampaignConfig.CreateProgress()
	committed.ResultLedger["committed_fixture"] = { Result = "Win", Reward = { Coins = 500 } }

	local scenarios = {
		{ Name = "fresh profile", Value = profile(), Assert = function(value: any) expect(value.Onboarding.Complete == false, "Fresh onboarding changed") end },
		{ Name = "mid club-name onboarding", Value = profile({ Onboarding = { Complete = false, Step = 2, ClubName = "HALF BUILT" }, ClubMembership = { Name = "HALF BUILT" } }), Assert = function(value: any) expect(value.Onboarding.Step == 2 and value.ClubMembership.Name == "HALF BUILT", "Club-name progress lost") end },
		{ Name = "starter pack claimed not opened", Value = profile({ Onboarding = { Complete = false, StarterPackClaimed = true, StarterPackOpened = false }, UnopenedPacks = { { Id = "starter_pack" } } }), Assert = function(value: any) expect(value.Onboarding.StarterPackClaimed and not value.Onboarding.StarterPackOpened and #value.UnopenedPacks == 1, "Starter pack state lost") end },
		{ Name = "onboarding complete", Value = profile({ Onboarding = { Complete = false }, OnboardingCompleted = true }), Assert = function(value: any) expect(value.Onboarding.Complete and value.Onboarding.TutorialCompleted, "Completed onboarding restarted") end },
		{ Name = "active Club League placement", Value = profile({ CampaignProgress = placement }), Assert = function(value: any) expect(value.CampaignProgress.Placement.Fixture.FixtureId == "placement_fixture", "Placement lost") end },
		{ Name = "active Club League season", Value = profile({ CampaignProgress = activeSeason }), Assert = function(value: any) expect(value.CampaignProgress.ActiveSeason.SeasonId == "active_season", "Active season lost") end },
		{ Name = "pending promotion choice", Value = profile({ CampaignProgress = promotion }), Assert = function(value: any) expect(value.CampaignProgress.ActiveSeason.PendingPromotionChoice.ChoiceId == "promotion_choice", "Promotion choice lost") end },
		{ Name = "active player development project", Value = profile({ CampaignProgress = project }), Assert = function(value: any) expect(value.CampaignProgress.ActiveProject.CardInstanceId == "project_card" and value.CampaignProgress.ActiveProject.XP == 7, "Project lost") end },
		{ Name = "upgraded facilities", Value = profile({ CampaignProgress = facilities }), Assert = function(value: any) expect(value.CampaignProgress.Facilities.scouting == 3 and value.CampaignProgress.Facilities.stadium == 2 and value.CampaignProgress.FacilityPoints == 9, "Facilities lost") end },
		{ Name = "Voltra Masters completed", Value = profile({ CampaignProgress = champion }), Assert = function(value: any) expect(value.CampaignProgress.AscensionChampion and value.CampaignProgress.HighestUnlockedDivision == 10 and value.ClubDynasty.TrophyRoom.club_league_title, "Champion status lost") end },
		{ Name = "active Nations Cup group", Value = profile({ WorldCup = { RunId = "nations_active", Stage = "Group", GroupMatchesPlayed = 1, Country = "France" } }), Assert = function(value: any) expect(value.WorldCup.RunId == "nations_active" and value.WorldCup.Stage == "Group", "Active national run lost") end },
		{ Name = "completed Nations Cup history", Value = profile({ WorldCupHistory = { { Id = "legacy_nations", Country = "France", Winner = "France", CompletedAt = 55 } } }), Assert = function(value: any) expect(#value.WorldCupHistory == 1 and #value.ClubDynasty.CompetitionHistory == 1 and value.ClubDynasty.TrophyRoom.global_nations_cup, "National history was not preserved and linked") end },
		{ Name = "Ranked history and rewards", Value = profile({ Ranked = { Wins = 9, History = { { Id = "ranked_history" } } }, RankedRewards = { { Id = "ranked_reward", Claimed = false } } }), Assert = function(value: any) expect(value.Ranked.Wins == 9 and #value.Ranked.History == 1 and #value.RankedRewards == 1, "Ranked data lost") end },
		{ Name = "legacy saved routes", Value = profile({ UIState = { LastPage = "WorldCup" } }), Assert = function(value: any) for route, expected in { WorldCup = "Compete", Dynasty = "Club", Campaign = "Club", Home = "Play" } do local routed = profile({ UIState = { LastPage = route } });Migration.Normalize(routed, 1000);expect(routed.UIState.LastPage == expected, "Route alias failed for " .. route) end end },
		{ Name = "stale pending match", Value = profile({ CampaignProgress = stale, WorldCupPendingMatch = { PendingId = "world_stale", ExpiresAt = 1 } }), Assert = function(value: any) expect(value.CampaignProgress.PendingMatch.PendingId == "stale_pending" and value.WorldCupPendingMatch.PendingId == "world_stale", "Pending recovery data lost") end },
		{ Name = "committed result ledger", Value = profile({ CampaignProgress = committed, MatchStats = { AppliedResults = { committed_fixture = true } }, ClubDynasty = { ResultLedger = { competition_fixture = { Payload = { Result = "Win" } } } } }), Assert = function(value: any) expect(value.CampaignProgress.ResultLedger.committed_fixture and value.MatchStats.AppliedResults.committed_fixture and value.ClubDynasty.ResultLedger.competition_fixture, "Committed result ledger lost") end },
	}
	for index, scenario in scenarios do
		test("migration " .. scenario.Name, function()
			local value = scenario.Value
			CampaignMigration.Normalize(value, 1000 + index)
			local dynasty = Migration.Normalize(value, 1000 + index)
			expect(dynasty.Version == ClubDynastyConfig.DataVersion, "Dynasty version missing")
			expect(type(dynasty.ResultLedger) == "table" and type(dynasty.TrophyRoom) == "table", "Durable ledgers missing")
			scenario.Assert(value)
			local beforeHistory = #dynasty.CompetitionHistory
			local _, campaignChanged = CampaignMigration.Normalize(value, 2000 + index)
			local _, dynastyChanged = Migration.Normalize(value, 2000 + index)
			expect(campaignChanged == false and dynastyChanged == false, "Migration is not idempotent")
			expect(#dynasty.CompetitionHistory == beforeHistory, "Migration duplicated history")
		end)
	end

	test("route aliases", function()
		expect(ClubDynastyConfig.NormalizeRoute("Home") == "Play", "Home alias")
		expect(ClubDynastyConfig.NormalizeRoute("Campaign") == "Club", "Campaign alias")
		expect(ClubDynastyConfig.NormalizeRoute("WorldCup") == "Compete", "World Cup alias")
		expect(ClubDynastyConfig.NormalizeRoute("Ranked") == "Ranked", "Ranked subroute")
	end)

	test("five permanent navigation routes", function()
		local expected = { { "Play", "PLAY" }, { "UltimateTeam", "SQUAD" }, { "Club", "CLUB" }, { "Compete", "COMPETE" }, { "Store", "STORE" } }
		expect(#UIConfig.Navigation == 5, "Permanent navigation must contain exactly five routes")
		for index, route in expected do expect(UIConfig.Navigation[index].Id == route[1] and UIConfig.Navigation[index].Label == route[2], "Permanent navigation order changed") end
	end)

	test("eight club single round robin", function()
		local participants = {}
		for index = 1, 8 do table.insert(participants, { ClubId = "club_" .. tostring(index), ClubName = "Club " .. tostring(index), Overall = 60 + index, Seed = index }) end
		local league = ClubLeagueTable.Create(participants, 91)
		expect(#league.Matchdays == 7, "Schedule must have seven matchdays")
		local pairs = {}
		for _, matchday in league.Matchdays do
			expect(#matchday.Fixtures == 4, "Every matchday must have four fixtures")
			for _, fixture in matchday.Fixtures do local first = fixture.HomeClubId < fixture.AwayClubId and fixture.HomeClubId or fixture.AwayClubId;local second = first == fixture.HomeClubId and fixture.AwayClubId or fixture.HomeClubId;local key = first .. ":" .. second;expect(not pairs[key], "Club pair repeated");pairs[key] = true end
		end
		expect((function() local count = 0;for _ in pairs do count += 1 end;return count end)() == 28, "Single round robin must contain 28 unique fixtures")
		ClubLeagueTable.CommitMatchday(league, 1, "club_1", 2, 1)
		expect(league.Rows.club_1.Played == 1, "Playable fixture was not committed exactly once")
		expect(ClubLeagueTable.CommitMatchday(league, 1, "club_1", 9, 0) == false and league.Rows.club_1.Played == 1, "Background results committed twice")
		expect(#ClubLeagueTable.Sorted(league) == 8, "Standings lost a club")
	end)

	test("league table tie breakers", function()
		local participants = {}
		for index = 1, 8 do table.insert(participants, { ClubId = "tie_" .. tostring(index), ClubName = "Tie " .. tostring(index), Overall = 70, Seed = index }) end
		local league = ClubLeagueTable.Create(participants, 17)
		local fixture = league.Matchdays[1].Fixtures[1]
		ClubLeagueTable.ApplyResult(league, fixture, 3, 1)
		local sorted = ClubLeagueTable.Sorted(league)
		expect(sorted[1].ClubId == fixture.HomeClubId and sorted[1].GoalDifference == 2, "Goal difference tie breaker failed")
	end)

	test("league promotion and survival zones", function()
		expect(CampaignConfig.LeagueOutcome(1, 1) == "Promoted" and CampaignConfig.LeagueOutcome(1, 2) == "Promoted", "Automatic promotion zone failed")
		expect(CampaignConfig.LeagueOutcome(4, 3) == "PromotionFinal" and CampaignConfig.LeagueOutcome(4, 4) == "PromotionFinal", "Promotion playoff zone failed")
		expect(CampaignConfig.LeagueOutcome(1, 7) == "Recovery" and CampaignConfig.LeagueOutcome(1, 8) == "Recovery", "Division 10 survival zone failed")
		expect(CampaignConfig.LeagueOutcome(10, 1) == "Champion" and CampaignConfig.LeagueOutcome(10, 4) == "Qualified", "Division 1 qualification failed")
		expect(CampaignConfig.LeagueOutcome(10, 5) == "Retained" and CampaignConfig.LeagueOutcome(10, 7) == "Recovery", "Division 1 survival zones failed")
	end)

	test("legacy six division mapping", function()
		local expected = { 1, 3, 5, 7, 9, 10 }
		for oldIndex, newIndex in expected do expect(CampaignConfig.LegacyDivisionIndexMapping[oldIndex] == newIndex, "Legacy division mapping failed") end
	end)

	test("competition definitions", function()
		expect(CompetitionConfig.Get("club_cup").ParticipantCount == 8, "Club Cup count")
		expect(CompetitionConfig.Get("continental_crown").ParticipantCount == 24, "Continental count")
		expect(CompetitionConfig.Get("global_nations_cup").ParticipantCount == 32, "Nations count")
		local continentalChampion = CompetitionConfig.Get("continental_crown").RewardTable.Champion
		expect(continentalChampion.PackId == "champion_pack" and continentalChampion.StadiumId == "continental_crown_tifo", "Continental champion payload incomplete")
		expect(CompetitionConfig.Get("global_club_finals").RewardTable.Champion.StadiumId == "global_club_centerpiece", "Global champion centerpiece missing")
	end)

	test("deterministic competition draw", function()
		local first = Generator.Create("club_cup", 1401, 1, "user_club", "TEST CLUB", 72)
		local second = Generator.Create("club_cup", 1401, 1, "user_club", "TEST CLUB", 72)
		expect(first and second and first.RunId == second.RunId, "Draw generation failed")
		expect(first.Fixtures[1].OpponentTeamId == second.Fixtures[1].OpponentTeamId, "Draw is not deterministic")
		expect(#first.Participants == 8 and #first.OpponentPool == 7, "Stored participant count is incorrect")
		expect(#first.Bracket.Stages == 1 and #first.Bracket.Stages[1].Matches == 4, "Quarterfinal bracket missing")
	end)

	test("knockout advancement elimination and champion", function()
		local run = Generator.Create("club_cup", 1402, 1, "user_club", "TEST CLUB", 78)
		local ids = {}
		for _ = 1, 3 do local current = Generator.CurrentFixture(run);expect(current and not ids[current.FixtureId], "Fixture ID repeated");ids[current.FixtureId] = true;Generator.Commit(run, 2, 1, nil) end
		expect(run.Status == "Champion" and #run.Bracket.Stages == 3, "Knockout champion path failed")
		expect(#run.Bracket.Stages[1].Matches == 4 and #run.Bracket.Stages[2].Matches == 2 and #run.Bracket.Stages[3].Matches == 1, "Knockout bracket sizes failed")
		local eliminated = Generator.Create("global_club_finals", 1403, 1, "user_club", "TEST CLUB", 78)
		Generator.Commit(eliminated, 0, 1, nil)
		expect(eliminated.Status == "Eliminated" and eliminated.EliminationReason == "Knockout defeat", "Knockout elimination failed")
	end)

	test("continental table and stage rules", function()
		local run = Generator.Create("continental_crown", 1501, 1, "user_club", "TEST CLUB", 82)
		expect(run and #run.Participants == 24 and #run.Fixtures == 6, "Continental structure invalid")
		expect(#run.DrawPots == 3, "Continental must use three strength pots")
		for _, pot in run.DrawPots do expect(#pot == 8, "Continental pots must contain eight clubs") end
		local potCounts = { 0, 0, 0 }
		local homeCount = 0
		for _, current in run.Fixtures do potCounts[current.Pot] += 1;homeCount += current.UserIsHome and 1 or 0 end
		for _, count in potCounts do expect(count == 2, "Continental draw must select two opponents from each pot") end
		expect(homeCount == 3, "Continental league phase must contain three home fixtures")
		for _ = 1, 6 do Generator.Commit(run, 2, 0, nil) end
		for _, row in run.Participants do expect(row.Played == 6, "Continental background schedule is incomplete") end
		expect(run.Status == "Active" and run.Stage == "quarterfinal", "Top-four club did not advance directly")
		expect(#run.Bracket.Stages[1].Matches == 4 and run.Bracket.Stages[1].Completed and #run.Bracket.Stages[2].Matches == 4, "Continental playoff did not produce eight quarterfinalists")
		for _ = 1, 3 do Generator.Commit(run, 3, 1, nil) end
		expect(run.Status == "Champion", "Continental final did not produce a champion")
	end)

	test("continental playoff and league elimination", function()
		local playoff = Generator.Create("continental_crown", 1502, 1, "user_club", "TEST CLUB", 75)
		for _ = 1, 5 do Generator.Commit(playoff, 1, 1, nil) end
		local high = 0
		for _, row in playoff.Participants do if row.TeamId == playoff.UserClubId then row.Points = 50 else high += 1;row.Points = high <= 4 and 100 or 0 end end
		Generator.Commit(playoff, 1, 1, nil)
		expect(playoff.Position >= 5 and playoff.Position <= 12 and playoff.Stage == "playoff", "Positions 5-12 did not enter playoff")
		Generator.Commit(playoff, 2, 1, nil)
		expect(playoff.Stage == "quarterfinal" and #playoff.Bracket.Stages[2].Matches == 4, "Playoff winner did not join quarterfinals")
		local eliminated = Generator.Create("continental_crown", 1503, 1, "user_club", "TEST CLUB", 75)
		for _ = 1, 5 do Generator.Commit(eliminated, 1, 1, nil) end
		high = 0
		for _, row in eliminated.Participants do if row.TeamId == eliminated.UserClubId then row.Points = 50 else high += 1;row.Points = high <= 12 and 100 or 0 end end
		Generator.Commit(eliminated, 1, 1, nil)
		expect(eliminated.Status == "Eliminated" and eliminated.FinalPlacement >= 13, "Positions 13-24 were not eliminated")
	end)

	test("academy intake is deterministic fictional and single-sign", function()
		local value = profile({ ClubMembership = { Country = "France" }, Squad = {}, PlayerCardInventory = {}, PlayerCardMeta = {}, CampaignProgress = CampaignConfig.CreateProgress(), ClubDynasty = ClubDynastyConfig.CreateState() })
		value.CampaignProgress.Facilities.academy = 2
		local profiles: any = {}
		function profiles:GetProfile(): any return value end
		function profiles:Save(): boolean return true end
		local inventory: any = { Calls = 0 }
		function inventory:AddCard(_player: any, definition: any, metadata: any): (boolean, any)
			self.Calls += 1
			if metadata.Academy == true then expect(definition.academyGenerated == true, "Academy definition was not server generated") end
			local card = { cardInstanceId = "granted_card_" .. tostring(self.Calls), location = "club" }
			value.PlayerCardMeta[card.cardInstanceId] = metadata
			return true, card
		end
		local service = CompetitionService.new(profiles, function() end, {}, inventory, {})
		local player = { UserId = 404 }
		local ok, _, intake = service:GetAcademy(player :: any)
		expect(ok and #intake.Options == 3, "Academy did not generate exactly three prospects")
		for _, option in intake.Options do expect(option.Age >= 16 and option.Age <= 19 and option.Potential > option.Overall and option.PlayerId:find("academy:") == 1, "Academy prospect fields invalid") end
		local optionId = intake.Options[1].OptionId
		expect(service:SignAcademy(player :: any, optionId), "Academy signing failed")
		expect(service:SignAcademy(player :: any, optionId), "Academy signing retry was not idempotent")
		expect(inventory.Calls == 1 and value.ClubDynasty.Academy.SignedOptionId == optionId, "Academy card was granted more than once")
		local transferOk, _, transfer = service:GetStarterTransfer(player :: any)
		expect(transferOk and #transfer.Options == 3 and transfer.Options[1].TransferRole == "SAFE UPGRADE" and transfer.Options[2].TransferRole == "HIGH POTENTIAL" and transfer.Options[3].TransferRole == "SPECIALIST", "Starter transfer roles were not generated")
		expect(service:SelectStarterTransfer(player :: any, transfer.Options[2].OptionId), "Starter transfer selection failed")
		expect(service:SelectStarterTransfer(player :: any, transfer.Options[2].OptionId), "Starter transfer retry failed")
		expect(inventory.Calls == 2, "Starter transfer card was granted more than once")
	end)

	test("generated academy cards hydrate into the shared match roster", function()
		local value = profile({
			Onboarding = { Complete = true }, Formation = "4-3-3", ClubMembership = { Name = "ACADEMY XI", Abbreviation = "AXI" },
			Squad = {}, Bench = {}, Reserves = {}, PlayerCardInventory = {}, PlayerCardMeta = {}, StoreOwnership = { Kits = { "home_kit" }, Stadiums = {}, Cosmetics = {} },
			UIState = { LastPage = "UltimateTeam", EquippedCosmetics = {} }, PlayerInstructions = {}, TeamTactics = {},
		})
		local academy = CardInstanceFactory.Create({ playerId = "academy:404:season:1", basePlayerId = "academy:404:season:1", displayName = "MILO VAREN", shortName = "VAREN", rarity = "Silver", overall = 68, bestPosition = "ST", positions = { "ST", "CF" }, appearance = {}, portraitSeed = 404, mainStats = { PAC = 72, SHO = 70, PAS = 61, DRI = 68, DEF = 35, PHY = 64 }, cardType = "Academy", country = "France", nationality = "France", fictionalClub = "ACADEMY XI", league = "YOUTH ACADEMY", academyGenerated = true, potential = 84, age = 17, preferredFoot = "Right", height = 183, bodyProfile = "Athletic", archetype = "Direct Forward" })
		expect(CardInstanceFactory.Hydrate(academy) and CardInstanceFactory.GetDetails(academy).academyGenerated == true, "Generated academy card hydration failed")
		table.insert(value.PlayerCardInventory, academy)
		local slots = { "GK", "LB", "CB1", "CB2", "RB", "CDM", "CM1", "CM2", "LW", "ST", "RW" }
		local used = {}
		for _, slot in slots do
			if slot == "ST" then value.Squad[slot] = academy.cardInstanceId else
				for _, definition in PlayerDatabase.Players do
					local identity = tostring(definition.basePlayerId or definition.playerId)
					if not used[identity] then
						used[identity] = true
						local card = CardInstanceFactory.Create(definition)
						table.insert(value.PlayerCardInventory, card)
						value.Squad[slot] = card.cardInstanceId
						break
					end
				end
			end
		end
		local profiles = { GetProfile = function() return value end }
		local ready, _, roster = RankedSquadService.new(profiles):GetRoster({ UserId = 404, Name = "AcademyTest", DisplayName = "AcademyTest" } :: any)
		expect(ready and #roster.StartingXI == 11, "Academy graduate was rejected by the shared match roster")
		local found = false
		for _, playerData in roster.StartingXI do if playerData.playerId == academy.playerId then found = true break end end
		expect(found, "Academy graduate identity was lost in the match roster")
	end)

	test("foundation starter cards auto build a playable Starting XI", function()
		local value = {
			Onboarding = { StarterPackClaimed = true, StarterPackOpened = true, SquadFilled = false },
			PlayerCardInventory = {}, PlayerCardMeta = {}, Squad = {}, Bench = {}, Reserves = {}, TransferList = {}, PlayerInstructions = {}, Formation = "4-3-3",
			SquadState = { startingXI = {}, bench = {}, reserves = {}, transferList = {} },
			UIState = { SelectedSquad = {}, EquippedCosmetics = { ActiveKit = "home_kit" } },
			Objectives = { { objectiveId = "build_first_xi", groupId = "starter_journey", title = "BUILD XI", description = "Build the first XI.", progress = 0, target = 11, reward = {}, status = "active", sortOrder = 1, cadence = "Starter" } },
			Inventory = { Items = {} }, Currency = { Coins = 0, Bolts = 0, VoltraPoints = 0 }, StoreOwnership = { Kits = { "home_kit" }, Stadiums = {}, Cosmetics = {}, GamePasses = {} },
			ClubMembership = { Name = "FOUNDATION XI", Abbreviation = "FXI", PrimaryColor = "electric_green", SecondaryColor = "pure_black", AccentColor = "silver", KitStyle = "Solid", BadgeShape = "Shield", BadgeSymbol = "Lightning Bolt" }, TeamTactics = {},
		}
		local profiles: any = {}
		function profiles:GetProfile(): any return value end
		function profiles:Save(): boolean return true end
		function profiles:GetClientData(): any return {} end
		local progression: any = { GetClientData = function() return {} end }
		local publish = function() end
		local squad = SquadService.new(profiles, publish, progression)
		local player = { UserId = 505, Name = "FoundationTest", DisplayName = "FoundationTest" }
		local usedPlayers = {}
		for _, position in { "GK", "LB", "CB", "CB", "RB", "CM", "CM", "CM", "LW", "ST", "RW" } do
			for _, definition in PlayerDatabase.Pools.Starter do
				if definition.bestPosition == position and not usedPlayers[definition.playerId] then
					usedPlayers[definition.playerId] = true
					table.insert(value.PlayerCardInventory, CardInstanceFactory.Create(definition))
					break
				end
			end
		end
		for _, definition in PlayerDatabase.Pools.Starter do
			if #value.PlayerCardInventory >= 18 then break end
			if not usedPlayers[definition.playerId] then usedPlayers[definition.playerId] = true;table.insert(value.PlayerCardInventory, CardInstanceFactory.Create(definition)) end
		end
		expect(#value.PlayerCardInventory == 18, "Foundation starter pool did not produce 18 unique cards")
		local built, message = squad:AutoBuildSquad(player :: any)
		expect(built, "Foundation auto build failed: " .. tostring(message))
		value.Onboarding.SquadFilled = true
		local inventoryIds = {}
		for _, card in value.PlayerCardInventory do inventoryIds[card.cardInstanceId] = card end
		for _, slot in { "GK", "LB", "CB1", "CB2", "RB", "CDM", "CM1", "CM2", "LW", "ST", "RW" } do expect(inventoryIds[value.Squad[slot]] ~= nil, "Auto build did not store a card ID in " .. slot) end
		local ready, _, roster = RankedSquadService.new(profiles):GetRoster(player :: any)
		expect(ready and #roster.StartingXI == 11 and value.Onboarding.SquadFilled == true, "Auto-built foundation squad was not match-ready")
		value.Squad.ST = inventoryIds[value.Squad.ST].Name
		local repaired = RankedSquadService.new(profiles):GetRoster(player :: any)
		expect(repaired == true, "Existing name-based foundation squad was not recovered")
	end)

	test("club player records use real match telemetry", function()
		local records = ClubDynastyConfig.CreateState().ClubRecords
		MatchResultPipeline.UpdateClubPlayerRecords(records, { PlayerRatings = {
			{ Team = "Home", playerId = "forward", cardInstanceId = "card_forward", Name = "ARI VALE", Position = "ST", Goals = 2, Assists = 1, Saves = 0 },
			{ Team = "Home", playerId = "keeper", cardInstanceId = "card_keeper", Name = "BO KESTREL", Position = "GK", Goals = 0, Assists = 0, Saves = 4 },
			{ Team = "Away", playerId = "opponent", cardInstanceId = "card_opponent", Name = "OPPONENT", Position = "ST", Goals = 5, Assists = 0, Saves = 0 },
		} }, "Home", true)
		expect(records.TopScorer.Name == "ARI VALE" and records.TopScorer.Goals == 2, "Top scorer did not use club telemetry")
		expect(records.TopAssister.Name == "ARI VALE" and records.MostAppearances ~= nil, "Assist or appearance records missing")
		expect(records.BestGoalkeeper.Name == "BO KESTREL" and records.BestGoalkeeper.CleanSheets == 1 and records.BestGoalkeeper.Saves == 4, "Goalkeeper record did not use clean-sheet telemetry")
		expect(records.PlayerStats.card_opponent == nil, "Opponent telemetry leaked into club records")
	end)

	return results
end

return Tests

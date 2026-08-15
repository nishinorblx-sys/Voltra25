local TutorialProgressService = require(script.Parent.Parent.Services.TutorialProgressService)

local Tests = {}

local function copy(value: any): any
	if type(value) ~= "table" then return value end
	local result = {}
	for key, child in value do result[copy(key)] = copy(child) end
	return result
end

local function expect(condition: any, message: string)
	if not condition then error(message, 2) end
end

local function profile(overrides: any?): any
	local value = {
		Onboarding = { Complete = false, Step = 10, SquadFilled = true, TacticalIdentityConfigured = true, ResultLedger = {} },
		OnboardingCompleted = false,
		PlayabilityProgress = {},
		ClubMembership = { Name = "PRESERVED CLUB" },
		PlayerCardInventory = { { cardInstanceId = "preserved_card" } },
		Currency = { Coins = 777 },
	}
	for key, child in overrides or {} do value[key] = child end
	return value
end

local function store(initial: any): any
	local value = { Profile = initial, Persisted = copy(initial), Saves = 0, FailNext = false }
	function value:GetProfile(_player: any): any return self.Profile end
	function value:Save(_player: any, _force: boolean?): boolean
		self.Saves += 1
		if self.FailNext then self.FailNext = false return false end
		self.Persisted = copy(self.Profile)
		return true
	end
	return value
end

local function serviceFor(initial: any, prefix: string?): (any, any, any)
	local profiles = store(initial)
	local count = 0
	local service = TutorialProgressService.new(profiles, function()
		count += 1
		return tostring(prefix or "attempt") .. "_" .. tostring(count)
	end)
	return service, profiles, { UserId = 101 }
end

local function begin(initial: any): (any, any, any, any)
	local service, profiles, player = serviceFor(initial)
	local ok, message, state = service:BeginAttempt(player)
	expect(ok, message)
	return service, profiles, player, state
end

local function advance(service: any, player: any, state: any, nextPhase: string): any
	local ok, message, nextState = service:Transition(player, state.AttemptId, state.PhaseRevision, state.Phase, nextPhase)
	expect(ok, message)
	return nextState
end

local function ledgerCount(ledger: any): number
	local count = 0
	for _ in ledger do count += 1 end
	return count
end

function Tests.Run(): any
	local results = { Passed = 0, Failed = 0, Failures = {}, Names = {} }
	local function test(name: string, callback: () -> ())
		local ok, message = pcall(callback)
		table.insert(results.Names, name)
		if ok then results.Passed += 1 else results.Failed += 1 table.insert(results.Failures, name .. ": " .. tostring(message)) end
	end

	test("fresh player saves Movement", function()
		local _, profiles, _, state = begin(profile())
		expect(state.Phase == "Movement" and state.AttemptId ~= "", "Fresh tutorial did not save Movement")
		expect(profiles.Persisted.Onboarding.Tutorial.Phase == "Movement", "Movement was not persisted")
	end)

	test("Movement completion saves Passing", function()
		local service, _, player, state = begin(profile())
		state = advance(service, player, state, "Passing")
		expect(state.Phase == "Passing" and state.CompletedPhases.Movement == true, "Movement did not advance to Passing")
	end)

	test("Passing reconnect skips Movement", function()
		local service, profiles, player, state = begin(profile())
		state = advance(service, player, state, "Passing")
		local reconnectService, reconnectProfiles, reconnectPlayer = serviceFor(copy(profiles.Persisted), "reconnect")
		local ok, _, resumed = reconnectService:BeginAttempt(reconnectPlayer)
		expect(ok and resumed.Phase == "Passing", "Passing did not resume")
		expect(reconnectProfiles.Profile.Onboarding.Tutorial.CompletedPhases.Movement == true, "Movement completion was lost")
	end)

	test("Shooting reconnect starts Shooting", function()
		local service, profiles, player, state = begin(profile())
		state = advance(service, player, state, "Passing")
		state = advance(service, player, state, "Shooting")
		local reconnectService, _, reconnectPlayer = serviceFor(copy(profiles.Persisted), "shooting")
		local ok, _, resumed = reconnectService:BeginAttempt(reconnectPlayer)
		expect(ok and resumed.Phase == "Shooting", "Shooting did not resume directly")
	end)

	test("Defending reconnect starts Defending", function()
		local service, profiles, player, state = begin(profile())
		for _, nextPhase in { "Passing", "Shooting", "Defending" } do state = advance(service, player, state, nextPhase) end
		local reconnectService, _, reconnectPlayer = serviceFor(copy(profiles.Persisted), "defending")
		local ok, _, resumed = reconnectService:BeginAttempt(reconnectPlayer)
		expect(ok and resumed.Phase == "Defending", "Defending did not resume directly")
	end)

	test("FullMatch reconnect reconstructs second half 1-1", function()
		local service, profiles, player, state = begin(profile())
		for _, nextPhase in { "Passing", "Shooting", "Defending", "FullMatch" } do state = advance(service, player, state, nextPhase) end
		local reconnectService, _, reconnectPlayer = serviceFor(copy(profiles.Persisted), "full_match")
		local ok, _, resumed = reconnectService:BeginAttempt(reconnectPlayer)
		local runtime = TutorialProgressService.RuntimeState(resumed.Phase)
		expect(ok and resumed.Phase == "FullMatch", "FullMatch did not resume directly")
		expect(runtime.StartingHalf == 2 and runtime.StartingGameSeconds == 2700 and runtime.StartingHomeScore == 1 and runtime.StartingAwayScore == 1, "FullMatch reconstruction was not 45:00 at 1-1")
		expect(runtime.WorldCupTutorial == false, "FullMatch incorrectly replayed drills")
	end)

	test("PenaltyShootout reconnect restarts cleanly", function()
		local service, profiles, player, state = begin(profile())
		for _, nextPhase in { "Passing", "Shooting", "Defending", "FullMatch", "PenaltyShootout" } do state = advance(service, player, state, nextPhase) end
		local reconnectService, _, reconnectPlayer = serviceFor(copy(profiles.Persisted), "penalties")
		local ok, _, resumed = reconnectService:BeginAttempt(reconnectPlayer)
		local runtime = TutorialProgressService.RuntimeState(resumed.Phase)
		expect(ok and resumed.Phase == "PenaltyShootout" and runtime.TutorialPenaltyResume == true, "Penalty shootout did not resume cleanly")
		expect(resumed.PenaltiesCompleted == false and resumed.ResultToken == "", "Partial penalty state was serialized")
	end)

	test("tutorial completion sets authoritative completion fields", function()
		local service, profiles, player, state = begin(profile())
		for _, nextPhase in { "Passing", "Shooting", "Defending", "FullMatch" } do state = advance(service, player, state, nextPhase) end
		local committed, _, matchState = service:CompleteGameplay(player, state.AttemptId, state.PhaseRevision, { Home = 2, Away = 1 })
		expect(committed and matchState.Phase == "TransferChoice", "Gameplay completion did not enter transfer choice")
		profiles.Profile.Onboarding.StarterTransferCompleted = true
		local transferred, _, divisionState = service:AdvancePostMatch(player, "TransferChoice", "DivisionIntroduction")
		expect(transferred and divisionState.Phase == "DivisionIntroduction", "Transfer choice was not durable")
		profiles.Profile.Onboarding.DivisionIntroduced = true
		local completed, _, completedState = service:CompleteOnboarding(player)
		expect(completed and completedState.Phase == "Complete", "Tutorial phase did not become Complete")
		expect(profiles.Profile.Onboarding.Complete == true and profiles.Profile.OnboardingCompleted == true and completedState.GameplayCompleted == true, "Completion flags were not set together")
	end)

	test("stale AttemptId transition is rejected", function()
		local service, profiles, player, first = begin(profile())
		local ok, _, second = service:BeginAttempt(player)
		expect(ok and second.AttemptId ~= first.AttemptId, "New attempt was not created")
		local accepted = service:Transition(player, first.AttemptId, first.PhaseRevision, "Movement", "Passing")
		expect(accepted == false and profiles.Profile.Onboarding.Tutorial.Phase == "Movement", "Stale attempt overwrote the newer session")
	end)

	test("save failure does not skip phase", function()
		local service, profiles, player, state = begin(profile())
		local revision = state.PhaseRevision
		profiles.FailNext = true
		local accepted = service:Transition(player, state.AttemptId, revision, "Movement", "Passing")
		expect(accepted == false, "Failed save was accepted")
		expect(profiles.Profile.Onboarding.Tutorial.Phase == "Movement" and profiles.Profile.Onboarding.Tutorial.PhaseRevision == revision, "Failed save advanced the in-memory phase")
	end)

	test("duplicate completion callback commits once", function()
		local service, profiles, player, state = begin(profile())
		for _, nextPhase in { "Passing", "Shooting", "Defending", "FullMatch" } do state = advance(service, player, state, nextPhase) end
		local first = service:CompleteGameplay(player, state.AttemptId, state.PhaseRevision, { Home = 3, Away = 2 })
		local second = service:CompleteGameplay(player, state.AttemptId, state.PhaseRevision, { Home = 9, Away = 9 })
		expect(first == true and second == true, "Idempotent completion was rejected")
		expect(ledgerCount(profiles.Profile.Onboarding.ResultLedger) == 1, "Duplicate completion created another result")
	end)

	test("existing profile migration preserves unrelated data", function()
		local existing = profile({ Onboarding = { Complete = false, Step = 10, SquadFilled = true, ClubFoundationMatchCompleted = true }, ClubMembership = { Name = "LEGACY CLUB", ClubId = "legacy_1" }, PlayerCardInventory = { { cardInstanceId = "legacy_card" } }, Currency = { Coins = 4321 } })
		local state, changed = TutorialProgressService.Normalize(existing, 100)
		expect(changed and state.Phase == "TransferChoice" and state.GameplayCompleted == true, "Legacy tutorial evidence was not migrated")
		expect(existing.ClubMembership.ClubId == "legacy_1" and existing.PlayerCardInventory[1].cardInstanceId == "legacy_card" and existing.Currency.Coins == 4321, "Migration changed unrelated profile data")
		local _, changedAgain = TutorialProgressService.Normalize(existing, 200)
		expect(changedAgain == false, "Tutorial migration was not idempotent")
	end)

	return results
end

return Tests

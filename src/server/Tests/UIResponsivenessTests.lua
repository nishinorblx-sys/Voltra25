--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Core = require(ReplicatedStorage.VTR.Shared.UIResponsivenessCore)
local MockProfileStore = require(script.Parent.Parent.MockProfileStore)

local Tests = {}

local function expect(condition: any, message: string)
	if not condition then error(message, 2) end
end

local function at(state: any, resource: string, key: string): any
	local value = Core.Get(state, resource)
	return type(value) == "table" and value[key] or nil
end

function Tests.Run(): any
	local results = {Passed = 0, Failed = 0, Failures = {}, Names = {}, Metrics = {}}
	local function test(name: string, callback: () -> ())
		local ok, message = pcall(callback)
		table.insert(results.Names, name)
		if ok then results.Passed += 1 else results.Failed += 1 table.insert(results.Failures, name .. ": " .. tostring(message)) end
	end

	test("optimistic mutations apply before latency can matter", function()
		for _, latency in {0, .08, .16, .3, .8} do
			local state = Core.NewState()
			Core.Set(state, "Currency", {Coins = 100}, 1)
			local mutation = Core.BeginMutation(state, "Currency", "Spend", {Latency = latency}, Core.MakePatch(Core.Get(state, "Currency"), {Coins = 75}))
			expect(at(state, "Currency", "Coins") == 75, "local value should update immediately")
			expect(state.Pending[mutation.ClientMutationId] ~= nil, "mutation should remain pending until ack")
			expect(Core.ConfirmMutation(state, {ClientMutationId = mutation.ClientMutationId, Resource = "Currency", Revision = 2, Success = true}), "ack should confirm")
			expect(at(state, "Currency", "Coins") == 75, "confirmed value should stay stable")
		end
	end)

	test("lineup edits can confirm against a newer revision", function()
		local state = Core.NewState()
		Core.Set(state, "Squad", {ST = "card_1", CM = "card_2"}, 8)
		local mutation = Core.BeginMutation(state, "Squad", "MoveCard", {CardId = "card_9"}, {Set = {{Path = {"ST"}, Value = "card_9"}}})
		expect(at(state, "Squad", "ST") == "card_9", "slot should update locally")
		expect(Core.ConfirmMutation(state, {ClientMutationId = mutation.ClientMutationId, Resource = "Squad", Revision = 9, Patch = {Set = {{Path = {"Chemistry"}, Value = 31}}}}), "lineup ack should confirm")
		expect(at(state, "Squad", "ST") == "card_9", "server patch should not erase local slot")
		expect(at(state, "Squad", "Chemistry") == 31, "server canonical fields should merge")
	end)

	test("rejected mutations roll back only their own visible change", function()
		local state = Core.NewState()
		Core.Set(state, "Squad", {ST = "card_1", CM = "card_2"}, 1)
		local first = Core.BeginMutation(state, "Squad", "MoveST", {}, {Set = {{Path = {"ST"}, Value = "card_3"}}})
		local second = Core.BeginMutation(state, "Squad", "MoveSTAgain", {}, {Set = {{Path = {"ST"}, Value = "card_4"}}})
		expect(at(state, "Squad", "ST") == "card_4", "second local change should win")
		expect(Core.RejectMutation(state, first.ClientMutationId, "stale"), "first rejection should be handled")
		expect(at(state, "Squad", "ST") == "card_4", "first rollback should not overwrite second change")
		expect(Core.RejectMutation(state, second.ClientMutationId, "invalid"), "second rejection should be handled")
		expect(at(state, "Squad", "ST") == "card_3", "second rollback should restore its base")
	end)

	test("stale and duplicate acknowledgments are ignored deterministically", function()
		local state = Core.NewState()
		Core.Set(state, "UIState", {Active = "Store"}, 5)
		local mutation = Core.BeginMutation(state, "UIState", "Tab", {}, Core.MakePatch(Core.Get(state, "UIState"), {Active = "Inventory"}))
		expect(not Core.ConfirmMutation(state, {ClientMutationId = mutation.ClientMutationId, Resource = "UIState", Revision = 4}), "stale ack should be ignored")
		expect(state.Stats.StaleResponsesIgnored == 1, "stale counter should increment")
		local nextMutation = Core.BeginMutation(state, "UIState", "Tab", {}, Core.MakePatch(Core.Get(state, "UIState"), {Active = "Settings"}))
		expect(Core.ConfirmMutation(state, {ClientMutationId = nextMutation.ClientMutationId, Resource = "UIState", Revision = 6}), "fresh ack should confirm")
		expect(not Core.ConfirmMutation(state, {ClientMutationId = nextMutation.ClientMutationId, Resource = "UIState", Revision = 6}), "duplicate ack should be ignored")
		expect(state.Stats.DuplicateTransactions == 1, "duplicate counter should increment")
	end)

	test("network coalescing metrics count collapsed duplicate work", function()
		local state = Core.NewState()
		Core.TrackCoalescedRequest(state)
		Core.TrackCoalescedRequest(state)
		expect(state.Stats.RequestsCoalesced == 2, "coalesced requests should be counted")
	end)

	test("profile saves expose snapshot diagnostics", function()
		local store = MockProfileStore.new({Currency = {Coins = 0}}, nil)
		local profile = store:LoadAsync(123)
		profile.Currency.Coins = 40
		expect(store:SaveAsync(123, true), "save should succeed")
		local diagnostics = store:GetDiagnostics()
		expect(diagnostics.Snapshots == 1, "snapshot counter should increment")
		expect(diagnostics.Pending == 0, "in-memory save should not leave pending writes")
	end)

	return results
end

return Tests

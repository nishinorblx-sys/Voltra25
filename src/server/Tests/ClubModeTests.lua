--!strict

local Migration = require(script.Parent.Parent.Services.ClubModeMigration)
local OfficialSquad = require(script.Parent.Parent.Services.OfficialSquadService)
local Relationships = require(script.Parent.Parent.Services.PlayerRelationshipService)
local Contracts = require(script.Parent.Parent.Services.ContractNegotiationService)
local Coaches = require(script.Parent.Parent.Services.CoachingStaffService)
local Management = require(script.Parent.Parent.Services.ClubManagementService)
local Boosters = require(script.Parent.Parent.Services.IndividualBoosterService)
local Scouts = require(script.Parent.Parent.Services.ScoutAssignmentService)
local Academy = require(script.Parent.Parent.Services.AcademyService)
local News = require(script.Parent.Parent.Services.WorldNewsService)
local Calendar = require(script.Parent.Parent.Services.ClubCalendarService)
local Preseason = require(script.Parent.Parent.Services.PreseasonService)
local Matchday = require(script.Parent.Parent.Services.ClubMatchdayService)
local TransferWindow = require(script.Parent.Parent.Services.TransferWindowService)
local Ascension = require(script.Parent.Parent.Services.CampaignAscensionService)
local TeamDatabase = require(script.Parent.Parent.Data.TeamDatabase)
local TeamLogoGenerator = require(script.Parent.Parent.Data.TeamLogoGenerator)
local WorldNewsCatalog = require(script.Parent.Parent.Data.WorldNewsCatalog)
local Resolver = require(game:GetService("ReplicatedStorage").VTR.Shared.CardProgressionResolver)
local Tests = {}

local function expect(condition: any, message: string)
	if not condition then error(message, 2) end
end

local function profile(): any
	local value = { Version = 18, SchemaVersion = 18, Currency = { Coins = 100000 }, PlayerCardInventory = {}, PlayerCardMeta = {}, CampaignProgress = { Placement = { Completed = false }, HighestUnlockedDivision = 3, ActiveProject = nil, ProjectHistory = {} }, Squad = {} }
	local slots = { "GK", "LB", "LCB", "RCB", "RB", "LCM", "CM", "RCM", "LW", "ST", "RW" }
	for index = 1, 24 do
		local id = "official:" .. tostring(index)
		local position = index <= 2 and "GK" or index <= 10 and "CB" or index <= 17 and "CM" or "ST"
		table.insert(value.PlayerCardInventory, { Id = id, cardInstanceId = id, Name = "PLAYER " .. tostring(index), Position = position, bestPosition = position, Rating = 60 + index, overall = 60 + index, Rarity = "Gold", mainStats = { PAC = 70, SHO = 70, PAS = 70, DRI = 70, DEF = 70, PHY = 70 }, detailedStats = {} })
		if index <= 11 then value.Squad[slots[index]] = id end
	end
	Migration.Normalize(value, 1780000000)
	return value
end

function Tests.Run(): any
	local results = { Passed = 0, Failed = 0, Failures = {}, Names = {} }
	local function test(name: string, callback: () -> ())
		local ok, message = pcall(callback)
		table.insert(results.Names, name)
		if ok then results.Passed += 1 else results.Failed += 1 table.insert(results.Failures, name .. ": " .. tostring(message)) end
	end

	test("migration is idempotent and preserves cards currency and project value", function()
		local value = profile()
		value.CampaignProgress.ActiveProject = { CardInstanceId = "official:1", XP = 425, UnspentNodes = 2 }
		value.ClubMode.Migration.ProjectConverted = false
		value.ClubMode.Migration.Version = 0
		local cards, coins = #value.PlayerCardInventory, value.Currency.Coins
		Migration.Normalize(value, 1780000000)
		local xp = value.PlayerCardMeta["official:1"].IndividualDevelopment.XP
		local inventory = value.ClubMode.IndividualBoosters.Inventory.confidence
		Migration.Normalize(value, 1780000000)
		expect(#value.PlayerCardInventory == cards, "Migration lost a card")
		expect(value.Currency.Coins == coins, "Migration changed currency")
		expect(value.PlayerCardMeta["official:1"].IndividualDevelopment.XP == xp and value.ClubMode.IndividualBoosters.Inventory.confidence == inventory, "Migration duplicated converted rewards")
		expect(value.CampaignProgress.Placement.Completed == true, "Placement was not retired")
	end)

	test("official squad requires exactly 22 owned unique players", function()
		local value = profile()
		local ok = OfficialSquad.AutoRegister(value)
		expect(ok and #value.ClubMode.OfficialSquad.Registered == 22, "Auto registration did not produce 22")
		local bad = OfficialSquad.Register(value, { "official:1" })
		expect(not bad, "Invalid registration was accepted")
	end)

	test("official squad promotes the exact academy shortfall and remains idempotent", function()
		local value = profile()
		while #value.PlayerCardInventory > 19 do table.remove(value.PlayerCardInventory) end
		local ok, message = OfficialSquad.AutoRegister(value)
		expect(ok, "Nineteen-player starter club was not completed from the academy: " .. tostring(message))
		expect(#value.PlayerCardInventory == 22 and #value.ClubMode.OfficialSquad.Registered == 22, "Academy promotion did not create an official 22")
		local academyCards = {}
		for _, card in value.PlayerCardInventory do if card.AcademyGenerated == true then table.insert(academyCards, card) end end
		expect(#academyCards == 3, "Registration did not sign exactly three academy players")
		academyCards[1].portraitSeed = "legacy:academy:seed"
		academyCards[1].PortraitSeed = nil
		academyCards[1].appearance = {}
		academyCards[1].Appearance = nil
		local publicSquad=OfficialSquad.Public(value);expect(publicSquad.Count==22 and #publicSquad.Players==22 and publicSquad.RosterRevision>0,"Academy signing hid existing first-team players or failed to refresh the roster")
		for _, card in academyCards do
			local cardId = tostring(card.cardInstanceId or card.Id)
			local meta = value.PlayerCardMeta[cardId]
			expect(card.Untradeable == true and meta and meta.QuickSellBlocked == true and meta.TransferBlocked == true, "Academy registration player can be sold or transferred")
			expect(value.ClubMode.PlayerContracts[cardId] ~= nil and value.ClubMode.RolePromises[cardId] ~= nil and value.ClubMode.PlayerRelationships[cardId] ~= nil, "Academy player did not receive first-team management data")
			expect(type(card.portraitSeed) == "number" and type(card.appearance) == "table" and type(card.appearance.skinTone) == "string" and type(card.appearance.hairStyle) == "string" and type(card.appearance.hairColor) == "string", "Academy player does not satisfy the clickable portrait contract")
		end
		local academyWorkspace = Management.PlayerWorkspace(value, tostring(academyCards[1].cardInstanceId))
		expect(academyWorkspace ~= nil and type(academyWorkspace.PortraitSeed) == "number" and type(academyWorkspace.Appearance.skinTone) == "string", "Promoted academy player cannot open the management workspace")
		local inventoryCount = #value.PlayerCardInventory
		expect(OfficialSquad.AutoRegister(value), "Repeated academy registration did not recover cleanly")
		expect(#value.PlayerCardInventory == inventoryCount, "Repeated registration duplicated academy signings")
	end)

	test("official squad directs clubs to player packs when academy depth is insufficient", function()
		local value = profile()
		while #value.PlayerCardInventory > 10 do table.remove(value.PlayerCardInventory) end
		local ok, _, recovery = OfficialSquad.AutoRegister(value)
		expect(not ok and recovery and recovery.Navigate == "Store" and recovery.Shortfall == 9, "Registration did not return the player-pack recovery route")
		local public = OfficialSquad.Public(value)
		expect(public.OwnedPlayerCount == 13 and public.NeededFor22 == 9 and public.RequiresPack == true, "Public registration state does not expose the remaining pack shortfall")
	end)

	test("role caps and measurable promises are enforced", function()
		local value = profile()
		OfficialSquad.AutoRegister(value)
		for _, promise in value.ClubMode.RolePromises do promise.Role = "Backup" end
		local firstId = value.ClubMode.OfficialSquad.Registered[1]
		local secondId = value.ClubMode.OfficialSquad.Registered[2]
		local first = OfficialSquad.SetRole(value, firstId, "Club Star")
		local second = OfficialSquad.SetRole(value, secondId, "Club Star")
		expect(first and not second, "Club Star cap was not enforced")
		expect(value.ClubMode.RolePromises[firstId].ExpectedStartRate == OfficialSquad.RoleRates["Club Star"], "Role promise has no measurable start rate")
	end)

	test("day three only requires captain selection after squad registration", function()
		local value = profile()
		value.ClubMode.ClubCalendar.CurrentDay = 3
		expect(OfficialSquad.AutoRegister(value), "Could not prepare registered squad for leadership tasks")
		local function taskById(taskId: string): any
			for _, task in Calendar.Tasks(value, 3) do if task.TaskId == taskId then return task end end
			return nil
		end
		local captain = taskById("choose_captain")
		expect(taskById("assign_roles") == nil, "Day three still includes the removed Assign roles task")
		expect(captain and captain.Completed == false and captain.CanAcknowledge == false and captain.ProgressCurrent == 0 and captain.ProgressRequired == 1, "Captain task is not a real 0/1 action")
		expect(not Calendar.AcknowledgeTask(value, "choose_captain", 3), "Captain task can still be completed by opening it")
		local captainId = value.ClubMode.OfficialSquad.Registered[1]
		expect(OfficialSquad.SetCaptain(value, captainId), "Could not select registered captain")
		captain = taskById("choose_captain")
		expect(captain.Completed == true and captain.ProgressCurrent == 1 and value.ClubMode.OfficialSquad.CaptainId == captainId, "Captain action did not complete the checklist task")
	end)

	test("manager has two weekly conversations while urgent player messages remain answerable", function()
		local value = profile()
		expect(Relationships.Converse(value, "official:1", "encourage", false), "First conversation failed")
		expect(Relationships.Converse(value, "official:1", "praise_form", false), "Second conversation failed")
		expect(not Relationships.Converse(value, "official:1", "challenge", false), "Third manager conversation was allowed")
		value.ClubMode.PlayerRelationships["official:1"].UrgentPending = true
		expect(Relationships.Converse(value, "official:1", "transfer_request_response", true), "Urgent player conversation consumed the manager limit")
	end)

	test("mood changes map to frozen match modifiers without permanent stat mutation", function()
		local value = profile()
		Relationships.ChangeMood(value, "official:1", 80, "Visible test event")
		local mood = Relationships.Mood(value.ClubMode.PlayerMood["official:1"].Score)
		expect(mood.Modifier == 2, "Inspired mood modifier is incorrect")
		local meta = value.PlayerCardMeta["official:1"]
		meta.ClubMatchSnapshot = { MoodModifier = mood.Modifier, MoodState = mood.State, MoodEmoji = mood.Emoji }
		local before = value.PlayerCardInventory[1].mainStats.PAC
		local resolved = Resolver.Resolve(value.PlayerCardInventory[1], meta)
		expect(resolved.mainStats.PAC == before + 2 and value.PlayerCardInventory[1].mainStats.PAC == before, "Mood changed permanent stats or failed to affect snapshot stats")
	end)

	test("player mood reflects the promised role relative to squad standing", function()
		local value = profile()
		expect(OfficialSquad.AutoRegister(value), "Could not register squad for role mood test")
		local bestId = value.ClubMode.OfficialSquad.Registered[1]
		local promise = value.ClubMode.RolePromises[bestId]
		expect(promise.ExpectedRole == "Club Star", "Best player was not assigned a squad-relative role expectation")
		promise.Role = "Backup"
		local underPromised = Relationships.Public(value, bestId)
		expect(underPromised.RoleMoodModifier < 0 and underPromised.Mood.Score < 0 and string.find(tostring(underPromised.MoodReason), "Expects Club Star", 1, true) ~= nil, "A top player's mood does not react to a role discrepancy")
		promise.Role = "Club Star"
		local matched = Relationships.Public(value, bestId)
		expect(matched.RoleMoodModifier == 0 and matched.Mood.Score > underPromised.Mood.Score, "Matching the player's squad standing did not recover the role mood")
	end)

	test("contract rounds agent priorities and idempotent signature are enforced", function()
		local value = profile()
		OfficialSquad.AutoRegister(value)
		Management.Normalize(value)
		local cardId = value.ClubMode.OfficialSquad.Registered[1]
		local finalId = value.ClubMode.OfficialSquad.Registered[#value.ClubMode.OfficialSquad.Registered]
		expect(Contracts.Start(value, cardId, "open:1"), "Negotiation did not start")
		expect(Contracts.Start(value, finalId, "open:last"), "Lower-ranked negotiation did not start")
		local bestDemand = value.ClubMode.ContractNegotiations[cardId].Desired
		local finalDemand = value.ClubMode.ContractNegotiations[finalId].Desired
		expect(bestDemand.WeeklyWage > finalDemand.WeeklyWage and bestDemand.PromisedRole == "Club Star" and finalDemand.PromisedRole ~= "Club Star", "Wage and role expectations do not scale from the player's OVR relative to the squad")
		expect(Contracts.PlayerConversation(value, cardId, "CommitRole"), "Player stage did not complete")
		local negotiation = value.ClubMode.ContractNegotiations[cardId]
		expect(Contracts.Offer(value, cardId, negotiation.Desired), "Agent rejected matching terms")
		local coins = value.Currency.Coins
		local clubFunds = value.CampaignProgress.Management.Finance.ClubBalance
		expect(Contracts.Sign(value, cardId, "sign:1"), "Contract did not sign")
		local after = value.CampaignProgress.Management.Finance.ClubBalance
		expect(Contracts.Sign(value, cardId, "sign:1"), "Repeated signing was not recoverable")
		expect(value.Currency.Coins == coins and value.CampaignProgress.Management.Finance.ClubBalance == after and after < clubFunds, "Contract payment touched the pack wallet or duplicated club deductions")
		expect(negotiation.Round <= Contracts.MaximumRounds, "Round limit was exceeded")
		local signed = value.ClubMode.PlayerContracts[cardId]
		for _, key in { "PromisedRole", "WeeklyWage", "LengthMatches", "SigningBonus", "AppearanceBonus", "ReleaseClause", "PerformanceBonus", "AgentFee" } do expect(signed[key] == negotiation.Desired[key], "Signed contract lost negotiated category " .. key) end
		local reduced = profile()
		OfficialSquad.AutoRegister(reduced)
		local reducedId = reduced.ClubMode.OfficialSquad.Registered[1]
		expect(Contracts.Start(reduced, reducedId, "open:reduced"), "Reduced negotiation did not start")
		expect(Contracts.PlayerConversation(reduced, reducedId, "CommitRole"), "Reduced negotiation conversation failed")
		local reducedNegotiation = reduced.ClubMode.ContractNegotiations[reducedId]
		local reducedOffer = table.clone(reducedNegotiation.Desired)
		reducedOffer.AppearanceBonus = 0 reducedOffer.ReleaseClause = 0 reducedOffer.PerformanceBonus = 0 reducedOffer.AgentFee = 0
		local revisedOk, revisedMessage = Contracts.Offer(reduced, reducedId, reducedOffer)
		expect(revisedOk and revisedMessage == "Agent has revised the contract.", "Rejected offer did not return the explicit agent revision message")
		expect(reducedNegotiation.CounterOffer ~= nil and #reducedNegotiation.CounterChanges >= 4, "Agent rejection did not return editable counter terms")
		for _, change in reducedNegotiation.CounterChanges do expect((change.Direction == "+" or change.Direction == "-") and tostring(change.Label) ~= "", "Counter demand is missing its signed direction or term") end
		expect(reducedNegotiation.AgentAcceptance < negotiation.AgentAcceptance, "Appearance, release, performance, and agent-fee terms do not affect acceptance")
		expect(Contracts.Cancel(reduced, reducedId), "Active negotiation could not be cancelled")
		expect(reducedNegotiation.Status == "Cancelled" and not Contracts.Cancel(reduced, reducedId), "Cancelled negotiation remained active")
	end)

	test("club opening capital funds a balanced 22-player wage structure once", function()
		local value = profile()
		value.Currency.Coins = 2500
		expect(OfficialSquad.AutoRegister(value), "Could not register official 22 for wage budget test")
		Management.Normalize(value)
		local finance = value.CampaignProgress.Management.Finance
		expect(value.Currency.Coins == 2500 and finance.ClubBalance == Management.OpeningClubCapital and finance.StartingBalance == Management.OpeningClubCapital and finance.OpeningCapitalGrant == Management.OpeningClubCapital, "Club did not receive a separate opening capitalization")
		local capitalized = finance.ClubBalance
		Management.Normalize(value)
		expect(value.Currency.Coins == 2500 and finance.ClubBalance == capitalized, "Opening club capital changed the pack wallet or was granted more than once")
		local weeklyWages = 0
		for index, cardId in value.ClubMode.OfficialSquad.Registered do
			expect(Contracts.Start(value, cardId, "budget:" .. tostring(index)), "Could not calculate a squad contract demand")
			weeklyWages += value.ClubMode.ContractNegotiations[cardId].Desired.WeeklyWage
		end
		expect(weeklyWages > 0 and weeklyWages * 3 < Management.OpeningClubCapital, "Opening finances cannot support a measured 22-player wage structure")
	end)

	test("coach hiring deducts Training Credits once and training processes once", function()
		local value = profile()
		local publicCoaches = Coaches.Public(value)
		expect(#publicCoaches.Shortlist == 30, "Coach market does not expose all 30 candidates")
		for _, coach in publicCoaches.Shortlist do
			expect(coach.StarRating >= 1 and coach.StarRating <= 5 and tostring(coach.Nationality) ~= "" and coach.PortraitSeed ~= nil, "Coach is missing stars, nationality, or face data")
			expect(type(coach.Face) == "table" and type(coach.Face.skinTone) == "string" and type(coach.Face.hairStyle) == "string" and type(coach.Face.hairColor) == "string" and coach.Face.avatarVersion == "R6", "Coach face does not satisfy the portrait appearance contract")
		end
		local before = value.ClubMode.TrainingCredits
		expect(Coaches.Hire(value, "finishing_varga", "coach:1"), "Coach hiring failed")
		local after = value.ClubMode.TrainingCredits
		expect(Coaches.Hire(value, "finishing_varga", "coach:1") and value.ClubMode.TrainingCredits == after and after < before, "Coach transaction duplicated")
		Management.Normalize(value)
		local clubFunds, wallet = value.CampaignProgress.Management.Finance.ClubBalance, value.Currency.Coins
		expect(Coaches.Hire(value, "passing_santos", "coach:finance", "Finance"), "Coach could not be hired from club finances")
		expect(value.CampaignProgress.Management.Finance.ClubBalance < clubFunds and value.Currency.Coins == wallet, "Coach fee did not use the separate club operating balance")
		expect(Coaches.Schedule(value, { CoachId = "finishing_varga", Intensity = "High", DurationHours = 8, AssignmentMode = "Single", PlayerIds = { "official:1" } }), "Training scheduling failed")
		local day = value.ClubMode.ClubCalendar.CurrentDay + 1
		local scheduled = value.ClubMode.TrainingSchedule[tostring(day)]
		expect(scheduled.Intensity == "High" and scheduled.DurationHours == 8 and scheduled.AssignmentMode == "Single", "Training controls did not reach the persisted session")
		expect(scheduled.CompletesAt-scheduled.StartedAt==8*3600,"Training session does not expose its real completion time")
		Coaches.ProcessRealtime(value,scheduled.StartedAt+4*3600)
		expect(scheduled.Progress>=.49 and scheduled.Progress<=.51 and scheduled.Processed~=true,"Training progress is not derived from elapsed time")
		Coaches.ProcessDay(value, day)
		Coaches.ProcessDay(value, day)
		expect(value.ClubMode.TrainingProcessingLedger[tostring(day)] == true, "Training did not record its processing ledger")
		local session = value.ClubMode.TrainingSchedule[tostring(day)]
		expect(session.Processed == true and #session.Results == 1 and #value.ClubMode.TrainingResults == 1, "Training did not persist player improvement results")
	end)

	test("expectations and finance analytics scale from live club data", function()
		local value = profile()
		expect(OfficialSquad.AutoRegister(value), "Could not register squad for board model")
		local public = Management.Public(value, nil, 20, nil)
		expect(public.Expectations.SquadOverall > 0 and public.Expectations.LeagueOverall > 0 and tostring(public.Expectations.Tier) ~= "", "Board expectations are not calculated from squad and league OVR")
		expect(#public.Expectations.Objectives == 4 and public.Finance.Income.Sponsors ~= nil and public.Finance.Income.StadiumTickets ~= nil and public.Finance.Income.FansAndMerchandise ~= nil and public.Finance.Income.Competitions ~= nil and public.Finance.Income.Trophies ~= nil, "Finance workspace is missing requested revenue channels")
		expect(type(public.Finance.History) == "table" and #public.Finance.History >= 1 and public.Finance.ExpectedBalance ~= nil and public.Finance.NetBalance ~= nil, "Finance analytics do not expose actual-versus-expected history")
		local openingBalance, wallet = public.Finance.ClubBalance, value.Currency.Coins
		Management.ApplyPostMatch(value, "Win", { OpponentTeamName = "Ledger Test" }, { GrantedCoins = 1000 }, "finance:1")
		Management.ApplyPostMatch(value, "Draw", { OpponentTeamName = "Ledger Test Two" }, { GrantedCoins = 500 }, "finance:2")
		local updated = Management.Public(value, nil, 20, nil).Finance
		expect(updated.TotalIncome == 1500 and updated.ClubBalance == openingBalance + 1500 and value.Currency.Coins == wallet, "Match income duplicated, missed the club balance, or leaked into the pack wallet")
	end)

	test("individual booster capacity and idempotency are enforced", function()
		local value = profile()
		expect(Boosters.Apply(value, "official:1", "pace", "boost:1"), "Booster application failed")
		local quantity = value.ClubMode.IndividualBoosters.Inventory.pace
		expect(Boosters.Apply(value, "official:1", "pace", "boost:1") and value.ClubMode.IndividualBoosters.Inventory.pace == quantity, "Booster application duplicated")
	end)

	test("scout assignment board returns negotiable players and gates signings by the transfer window", function()
		local value = profile()
		local ok, _, assignment = Scouts.Assign(value, { ScoutId = "amara_diallo", Region = "Africa", Position = "ST", AgeRange = "22-25", Duration = 3 })
		expect(ok and assignment.ReturnDay == value.ClubMode.ClubCalendar.CurrentDay + 3 and assignment.Region == "Africa" and assignment.AgeRange == "22-25" and assignment.Position == "ST", "Configured scout assignment was not persisted")
		Scouts.ProcessDay(value, assignment.ReturnDay)
		local candidate = value.ClubMode.ScoutingReports[1].Candidates[1]
		expect(candidate.JoiningLikelihood >= 5 and candidate.JoiningLikelihood <= 95 and candidate.Age >= 22 and candidate.Age <= 25 and candidate.Position == "ST", "Returned player list ignored the configured search filters")
		local scoutingBoard = Scouts.Public(value)
		expect(#scoutingBoard.Scouts == 3 and #scoutingBoard.Regions >= 5 and #scoutingBoard.Durations >= 5 and #scoutingBoard.AgeRanges >= 4 and #scoutingBoard.Positions >= 10 and scoutingBoard.Reports[1].Candidates[1].SigningOverall == nil, "Scouting board options are incomplete or expose the hidden exact rating")
		expect(Scouts.Meet(value, candidate.CandidateId), "Returned player could not be met")
		expect(candidate.Negotiation.Status == "Offer" and candidate.Negotiation.Desired.WeeklyWage > 0 and candidate.Negotiation.Desired.TransferFee > 0, "Player meeting did not open contract and transfer terms")
		expect(Scouts.Offer(value, candidate.CandidateId, candidate.Negotiation.Desired), "Requested terms did not reach agreement")
		expect(candidate.Status == "Agreement", "Accepted scouted-player contract did not become a transfer agreement")
		value.ClubMode.ClubCalendar.CurrentDay = 29
		local inventoryBefore = #value.PlayerCardInventory
		expect(not Scouts.Sign(value, candidate.CandidateId, "scout:closed") and #value.PlayerCardInventory == inventoryBefore, "Player joined while the transfer window was closed")
		value.ClubMode.ClubCalendar.CurrentDay = 150
		Management.Normalize(value)
		local wallet, clubFunds = value.Currency.Coins, value.CampaignProgress.Management.Finance.ClubBalance
		expect(Scouts.Sign(value, candidate.CandidateId, "scout:open"), "Agreed player could not sign during an open transfer window")
		local paidBalance = value.CampaignProgress.Management.Finance.ClubBalance
		local signedCard = value.PlayerCardInventory[#value.PlayerCardInventory]
		expect(#value.PlayerCardInventory == inventoryBefore + 1 and candidate.Status == "Signed" and signedCard.ScoutedSigning == true and signedCard.AcademyGenerated ~= true and value.PlayerCardMeta[signedCard.cardInstanceId].ClubManagement.Wage == candidate.Negotiation.AgreedOffer.WeeklyWage and paidBalance < clubFunds and value.Currency.Coins == wallet, "Scouted signing did not create the real player, apply its contract, or charge club-only finances")
		expect(Scouts.Sign(value, candidate.CandidateId, "scout:open") and #value.PlayerCardInventory == inventoryBefore + 1 and value.CampaignProgress.Management.Finance.ClubBalance == paidBalance, "Repeated scouted signing duplicated the player or payment")
		Academy.Ensure(value)
		local youth = value.ClubMode.AcademyRoster[1]
		expect(#value.ClubMode.AcademyRoster == 3 and youth.Age >= 15 and youth.Age <= 18 and youth.Overall < 75 and type(youth.Appearance) == "table" and type(youth.PortraitSeed) == "number", "Academy intake does not contain three face-ready prospects in the valid range")
		expect(#value.ClubMode.AcademyMonthlyReports >= 1, "Monthly Academy Report was not generated")
		local releasedId = youth.YouthId
		expect(Academy.Release(value, releasedId) and #value.ClubMode.AcademyRoster == 2, "Academy release did not create an open intake place")
		Academy.ProcessDay(value, 31)
		expect(#value.ClubMode.AcademyRoster == 3 and value.ClubMode.AcademyRoster[3].YouthId ~= releasedId, "Next monthly intake did not refill the released academy place")
		local inventoryBeforeCallUp = #value.PlayerCardInventory
		expect(OfficialSquad.CallUpAcademyPlayer(value, value.ClubMode.AcademyRoster[1].YouthId), "Academy call-up failed")
		expect(#value.PlayerCardInventory == inventoryBeforeCallUp + 1 and #value.ClubMode.AcademyRoster == 2 and value.PlayerCardInventory[#value.PlayerCardInventory].AcademyGenerated == true, "Academy call-up did not move the prospect into the real first-team player pool")
	end)

	test("world news catalog simulation and factual desk contracts", function()
		local value = profile()
		local appearance = { skinTone = "Brown", faceShape = "Oval", eyeType = "Focused", eyebrowType = "Straight", noseType = "Straight", mouthType = "Neutral", hairStyle = "BuzzCut", hairColor = "Black", facialHair = "None", facialHairColor = "None", bodyBuild = "Balanced", heightClass = "Average", portraitExpression = "Focused", specialPortrait = false, accessoryType = "None", accessoryColor = "Black", avatarVersion = "R6", cardPose = "Standard", celebrationStyle = "Calm", walkStyle = "Balanced" }
		for index, card in value.PlayerCardInventory do card.Appearance = appearance card.PortraitSeed = index end
		local catalog = News.CatalogSummary()
		expect(catalog.Count == WorldNewsCatalog.Count and catalog.Count >= 100, "World News does not expose at least 100 typed formats")
		expect(catalog.ScopeCounts.Club >= 30 and catalog.ScopeCounts.Nation >= 30 and catalog.ScopeCounts.Global >= 30, "A news desk has insufficient editorial variety")
		local stories = News.Public(value)
		local ids, counts = {}, { Club = 0, Nation = 0, Global = 0 }
		for _, story in stories do
			expect(not ids[story.StableId], "World News duplicated a stable event") ids[story.StableId] = true
			expect(story.Headline ~= "" and story.CardTitle ~= "" and story.Summary ~= "" and story.Detail ~= "" and story.TypeId ~= "", "World News story is missing editorial content")
			expect(type(story.ArticleSections) == "table" and #story.ArticleSections >= 5, "Opened article does not contain a full editorial treatment")
			expect(WorldNewsCatalog.ById[story.TypeId] ~= nil, "World News used an unregistered story type")
			counts[story.Scope] += 1
			if story.Scope == "Club" then expect(not string.find(string.upper(story.Headline .. " " .. story.Detail), "INJUR", 1, true), "Club News fabricated an injury") end
		end
		expect(#stories >= 8, "World News contains fewer than eight factual setup-day stories")
		local voteId=stories[1].StableId;expect(News.Upvote(value,voteId),"Article upvote failed");local upvoted=News.Public(value)[1];expect(upvoted.StableId==voteId and upvoted.HasUpvoted==true and upvoted.Upvotes==1,"Article upvote did not persist");expect(News.Upvote(value,voteId)and News.Public(value)[1].Upvotes==1,"Article upvote was counted twice")
		expect(counts.Club >= 5 and counts.Club <= 15 and counts.Nation > 0 and counts.Global > 0, "World News desks did not publish the required daily mix")
		local secondRead = News.Public(value)
		expect(#secondRead == #stories and secondRead[1].StableId == stories[1].StableId, "Repeated World News reads duplicated or reordered reports")

		News.Generate(value, 2)
		local clubInterviews = 0
		for _, story in value.ClubMode.WorldNews do
			if story.Day == 2 and story.Scope == "Club" and story.PreviewKind == "Interview" then
				clubInterviews += 1
				expect(story.Player and type(story.Player.appearance) == "table" and type(story.Player.portraitSeed) == "number", "Club interview does not include the real saved player model data")
			end
		end
		expect(clubInterviews >= 2, "The every-two-days club interview cadence did not publish")

		News.Generate(value, 3)
		local simulation = value.ClubMode.WorldSimulation
		local countryCount, resultCountries = 0, {}
		for country in simulation.Leagues do countryCount += 1 resultCountries[country] = false end
		expect(countryCount == #TeamDatabase.GetCountries(), "Not every supported national league is being simulated")
		expect(#simulation.Results == 0, "League or friendly results were generated during the six setup days")
		expect(type(simulation.Fixtures) == "table" and #simulation.Fixtures > 0 and simulation.ScheduledSeasons["1"] == true, "The annual world fixture calendar was not persisted")
		local scheduledByCountry = {}
		for _, fixture in simulation.Fixtures do
			local countsForCountry = scheduledByCountry[fixture.Country] or { Preseason = 0, League = 0 }
			scheduledByCountry[fixture.Country] = countsForCountry
			countsForCountry[fixture.Competition] = countsForCountry[fixture.Competition] + 1
		end
		for country in simulation.Leagues do expect(scheduledByCountry[country].Preseason == 3 and scheduledByCountry[country].League == 18, country .. " does not have a complete annual season calendar") end
		expect(#simulation.Transfers > 0 and simulation.Transfers[1].OpenedDay == 3, "The cross-league transaction simulation did not advance with the calendar")
		for _, story in value.ClubMode.WorldNews do expect(not (story.Day == 3 and story.PreviewKind == "Match" and story.Scope ~= "Club"), "A world fixture article appeared before preseason started") end

		News.Generate(value, 7)
		local preseasonResults = 0
		for _, result in simulation.Results do
			if result.Day == 7 then
				preseasonResults += 1
				expect(result.SeasonPhase == "Preseason" and result.Competition == "Preseason", "Day seven generated a domestic league result")
				expect(result.HomeCountry ~= result.AwayCountry, "A preseason fixture paired two clubs from the same domestic league")
			end
		end
		expect(preseasonResults > 0, "The first scheduled preseason round did not run")
		for _, league in simulation.Leagues do for _, team in league.Teams do expect(team.Played == 0 and team.Points == 0, "A preseason result changed domestic standings") end end

		News.Generate(value, 16)
		for _, result in simulation.Results do if result.Day == 16 and result.Competition == "League" then resultCountries[result.Country] = true end end
		for country, simulated in resultCountries do expect(simulated, country .. " has no result on the scheduled league-opening date") end
		for _, story in value.ClubMode.WorldNews do
			if story.Day == 16 and (story.TypeId:find("league_result",1,true)or story.TypeId:find("major_result",1,true)or story.TypeId:find("high_stakes_fixture",1,true))then
				local graphic=story.GraphicData;local validVariant=graphic and(graphic.DesignVariant=="CrestClash"or graphic.DesignVariant=="SquadSplit"or graphic.DesignVariant=="StarDuel")
				expect(story.PreviewKind=="Match"and type(graphic)=="table"and type(graphic.Home)=="table"and type(graphic.Away)=="table","A fixture report still uses a player Viewport instead of a designed matchup graphic")
				expect(validVariant and type(graphic.HomePlayers)=="table"and #graphic.HomePlayers>0 and type(graphic.AwayPlayers)=="table"and #graphic.AwayPlayers>0 and tostring(graphic.HomeStar)~=""and tostring(graphic.AwayStar)~="","A fixture poster is missing its deterministic design family or real featured-player data")
				expect(type(graphic.Home.BadgeIdentity)=="table"and tostring(graphic.Home.BadgeIdentity.BadgeSymbol)~=""and tostring(graphic.Home.BadgeIdentity.BadgeShape)~=""and type(graphic.Away.BadgeIdentity)=="table"and tostring(graphic.Away.BadgeIdentity.BadgeSymbol)~=""and tostring(graphic.Away.BadgeIdentity.BadgeShape)~="","Fixture news did not preserve or generate both teams' logo identities")
			end
			if story.Day == 3 and story.PreviewKind=="Transfer"then expect(type(story.GraphicData)=="table"and story.GraphicData.From and story.GraphicData.To and story.GraphicData.FeeLabel,"Transfer report is missing its designed club-to-club graphic data")end
		end
		local legacyStory=nil
		for _,story in value.ClubMode.WorldNews do if story.Day==16 and story.PreviewKind=="Match"and story.Scope~="Club"then legacyStory=story break end end
		expect(legacyStory~=nil,"No fixture was available for the saved-logo migration check")
		legacyStory.GraphicData.Home.BadgeIdentity={PrimaryColor="B7FF1A",SecondaryColor="050505",AccentColor="D9D9D9",BadgeShape="Shield",BadgeSymbol="Football"}
		News.Generate(value,16)
		expect(tonumber(legacyStory.GraphicData.Home.BadgeIdentity.LogoVersion)==TeamLogoGenerator.Version and tostring(legacyStory.GraphicData.Home.BadgeIdentity.BadgeText)~="","Existing fixture story retained its old generic badge instead of migrating to the team logo")

		News.Generate(value,79)
		local showcase=nil
		for _,story in value.ClubMode.WorldNews do if story.Day==79 and story.PreviewKind=="PlayerShowcase"then showcase=story break end end
		expect(showcase~=nil and showcase.Player and showcase.PlayerStats,"World simulation did not publish an earned player showcase")
		local playerStats=showcase.PlayerStats
		local qualified=(tonumber(playerStats.Goals)or 0)>=2 or(tonumber(playerStats.Assists)or 0)>=2 or(tonumber(playerStats.AverageRating)or 0)>=8.2 or(tonumber(playerStats.CurrentStreak)or 0)>=2
		expect(qualified and(tonumber(playerStats.Appearances)or 0)>=1 and tonumber(playerStats.Season)~=nil,"Player showcase was awarded without good current-season statistics or a genuine form streak")
	end)

	test("every database team has a persistent club-specific generated logo", function()
		local teamCount, generatedCount, knowledgeCount = 0, 0, 0
		local signatures = {}
		for _, team in TeamDatabase.Teams do
			teamCount += 1
			local identity = team.BadgeIdentity
			expect(type(identity) == "table", "Team has no badge identity: " .. tostring(team.teamName))
			expect(tonumber(identity.LogoVersion) == TeamLogoGenerator.Version, "Team logo is not on the current generator version: " .. tostring(team.teamName))
			expect(tostring(identity.BadgeText) ~= "" and tostring(identity.BadgePattern) ~= "" and tostring(identity.BadgeShape) ~= "" and tostring(identity.BadgeSymbol) ~= "", "Team generated crest is incomplete: " .. tostring(team.teamName))
			expect(team.logo == identity.BadgeText, "Team abbreviation and generated crest monogram disagree: " .. tostring(team.teamName))
			expect(team.colors.Primary == identity.PrimaryColor and team.colors.Secondary == identity.SecondaryColor and team.colors.Accent == identity.AccentColor, "Team colors and generated crest palette disagree: " .. tostring(team.teamName))
			local signature = table.concat({ identity.PrimaryColor, identity.SecondaryColor, identity.AccentColor, identity.BadgeShape, identity.BadgeSymbol, identity.BadgePattern, identity.BadgeText }, ":")
			signatures[signature] = true
			if team.generated then generatedCount += 1 end
			if string.find(tostring(identity.IdentitySource), "Knowledge:", 1, true) == 1 then knowledgeCount += 1 end
		end
		local uniqueCount = 0 for _ in signatures do uniqueCount += 1 end
		expect(teamCount >= #TeamDatabase.GetCountries() * TeamDatabase.MinimumPerCountry and generatedCount > 0, "Logo generator did not cover the complete database and generated leagues")
		expect(uniqueCount >= math.floor(teamCount * .75), "Database logos are repeating instead of remaining club-specific")
		expect(knowledgeCount >= 12, "Recognizable clubs are not receiving knowledge-informed identity treatments")
	end)

	test("every preparation task has a briefing and valid destination", function()
		local value = profile()
		for day = 1, 6 do
			local dayTasks = Calendar.Tasks(value, day)
			expect(#dayTasks > 0, "Preparation day has no tasks: " .. tostring(day))
			for _, task in dayTasks do
				expect(task.Day == day, "Task is missing its scheduled day: " .. task.Title)
				expect(tostring(task.Briefing or "") ~= "", "Task is missing a briefing: " .. task.Title)
				expect(tostring(task.Navigate or "") ~= "" and tostring(task.Anchor or "") ~= "", "Task is missing a workspace destination: " .. task.Title)
				expect(tostring(task.TaskKind or "") ~= "", "Task is missing its completion type: " .. task.Title)
				expect(tonumber(task.ProgressCurrent) ~= nil and tonumber(task.ProgressRequired) ~= nil, "Task is missing progress data: " .. task.Title)
				expect(tostring(task.DestinationLabel or "") ~= "", "Task is missing an accurate destination label: " .. task.Title)
				if task.TaskId == "choose_preseason" then expect(task.DestinationLabel == "PRESEASON TOUR SELECTION", "Preseason task has a generic competition destination") end
				if task.TaskId == "analyse_opponent" then expect(task.DestinationLabel == "OPPONENT SCOUT REPORT" and task.FocusDestination == true, "Opponent task does not target its scout report") end
			end
		end
		value.ClubMode.ClubCalendar.CurrentDay = 3
		expect(Calendar.AcknowledgeTask(value, "board_welcome", 1), "Past informational briefing could not be acknowledged")
		expect(not Calendar.AcknowledgeTask(value, "analyse_opponent", 6), "Future informational briefing was acknowledged early")
		value.ClubMode.ClubCalendar.CurrentDay = 6
		expect(not Calendar.AcknowledgeTask(value, "analyse_opponent", 6), "Opponent analysis completed without an opponent")
		expect(Preseason.Select(value, "regional"), "Could not generate opponent for analysis")
		expect(Calendar.AcknowledgeTask(value, "analyse_opponent", 6), "Opponent analysis did not unlock after selecting a tour")
	end)

	test("calendar uses real dates transfer shading advance idempotency and fixture blocking", function()
		local value = profile()
		local month = Calendar.Month(value)
		expect(#month.Cells >= 28 and month.Cells[1].Date >= 1, "Calendar month did not generate real dates")
		expect(month.TransferWindowOpen == true and month.TransferWindow.Open == true and month.TransferWindow.CloseDay == 28 and tostring(month.TransferWindow.BoundaryDateLabel) ~= "", "Opening transfer window does not expose its exact closing date")
		expect(month.SelectedEvents[1] and month.SelectedEvents[1].Kind == "TransferWindow" and string.find(month.SelectedEvents[1].Title, "OPENS", 1, true) ~= nil, "Transfer-window opening is not a visible calendar event")
		local closedWindow = TransferWindow.Status(29)
		local secondWindow = TransferWindow.Status(150)
		local deadline = TransferWindow.BoundaryEvent(28)
		expect(closedWindow.Open == false and closedWindow.NextOpenDay == 150 and secondWindow.Open == true and secondWindow.CloseDay == 178 and deadline and deadline.Kind == "TransferDeadline", "Transfer-window start and end boundaries are inaccurate")
		expect(month.CanAdvance == false and #month.PendingTasks == 4, "Day one did not expose its required checklist")
		expect(not Calendar.SelectDay(value, value.ClubMode.ClubCalendar.CurrentDay + 1), "Calendar accepted a future date")
		expect(not Calendar.Advance(value, "blocked:tasks"), "Calendar advanced before required tasks were complete")
		local function acknowledge(taskId: string) expect(Calendar.AcknowledgeTask(value, taskId), "Could not acknowledge " .. taskId) end
		local function completeCurrentDay()
			local day = value.ClubMode.ClubCalendar.CurrentDay
			if day == 1 then
				acknowledge("board_welcome") acknowledge("review_expectations") acknowledge("review_budget") value.ClubMode.LeagueSelection.LeagueId = "england"
			elseif day == 2 then
				acknowledge("coach_shortlist") acknowledge("training_identity") expect(Coaches.Hire(value, "finishing_varga", "calendar:coach"), "Calendar coach task failed")
			elseif day == 3 then
				expect(OfficialSquad.AutoRegister(value), "Calendar registration task failed")
				for index = 1, 3 do expect(OfficialSquad.SetRole(value, value.ClubMode.OfficialSquad.Registered[index], "Backup"), "Calendar role task failed") end
				expect(OfficialSquad.SetCaptain(value, value.ClubMode.OfficialSquad.Registered[1]), "Calendar captain task failed")
				acknowledge("review_contracts")
			elseif day == 4 then
				expect(Scouts.Assign(value, { ScoutId = "amara_diallo", Region = "Africa", Position = "ST", Duration = 3 }), "Calendar scout task failed") acknowledge("create_watchlist") acknowledge("review_transfer_needs")
			elseif day == 5 then
				expect(Coaches.Schedule(value, { CoachId = "finishing_varga", Intensity = "Normal", PlayerIds = { "official:1" } }), "Calendar training task failed") expect(Relationships.Converse(value, "official:1", "encourage", false), "Calendar conversation task failed") acknowledge("review_academy")
			elseif day == 6 then
				expect(Preseason.Select(value, "elite"), "Calendar preseason task failed") acknowledge("analyse_opponent")
			end
			local ready = Calendar.Month(value)
			expect(ready.CanAdvance == true and #ready.PendingTasks == 0, "Completed checklist did not unlock Advance Day " .. tostring(day))
			for _, task in ready.CurrentTasks do expect(task.Completed == true, "Checklist task was not ticked: " .. task.Title) end
		end
		completeCurrentDay()
		local ok = Calendar.Advance(value, "advance:1")
		expect(ok, "Advance Day failed")
		local day = value.ClubMode.ClubCalendar.CurrentDay
		expect(Calendar.Advance(value, "advance:1") and value.ClubMode.ClubCalendar.CurrentDay == day, "Advance Day repeated")
		while value.ClubMode.ClubCalendar.CurrentDay < 7 do completeCurrentDay() expect(Calendar.Advance(value, "advance:" .. tostring(value.ClubMode.ClubCalendar.CurrentDay)), "Completed preparation day did not advance") end
		expect(not Calendar.Advance(value, "blocked:fixture"), "Calendar advanced beyond an unplayed fixture")
	end)

	test("preseason has exactly three matches and capped modest rewards", function()
		local value = profile()
		expect(Preseason.Select(value, "elite"), "Preseason selection failed")
		expect(#value.ClubMode.Preseason.Fixtures == 3 and value.ClubMode.Preseason.Fixtures[1].Day == 7 and value.ClubMode.Preseason.Fixtures[2].Day == 10 and value.ClubMode.Preseason.Fixtures[3].Day == 13, "Preseason fixture structure is invalid")
		local firstFixture = value.ClubMode.Preseason.Fixtures[1]
		expect(tostring(firstFixture.Opponent or "") ~= "" and tostring(firstFixture.TacticLabel or "") ~= "" and tostring(firstFixture.StarPlayerName or "") ~= "" and tostring(firstFixture.ScoutSummary or "") ~= "", "Preseason opponent intelligence is incomplete")
		for _, fixture in value.ClubMode.Preseason.Fixtures do fixture.Played = true end
		local ok, _, reward = Preseason.Claim(value, "preseason:reward")
		expect(ok and reward.Coins <= 2000 and reward.TrainingCredits <= 30, "Preseason reward exceeded caps")
		local coins = value.Currency.Coins
		Preseason.Claim(value, "preseason:reward")
		expect(value.Currency.Coins == coins, "Preseason reward duplicated")
	end)

	test("matchday exposes both real elevens and completing it clears the calendar fixture", function()
		local value = profile()
		expect(Preseason.Select(value, "regional"), "Could not create the matchday schedule")
		value.ClubMode.ClubCalendar.CurrentDay = 7
		value.ClubMode.ClubCalendar.SelectedDay = 7
		local home = TeamDatabase.GetRoster(TeamDatabase.Teams[1].teamId)
		local awayTeam = TeamDatabase.Teams[2]
		local fixture = { FixtureId = "campaign:test:01", OpponentTeamId = awayTeam.teamId, OpponentTeamName = awayTeam.teamName, OpponentOverall = awayTeam.overall, TacticLabel = "Controlled press", StarPlayerName = "TEST STAR", Strength = "central overloads", Weakness = "space behind the fullbacks", IsHome = true, IsPreseason = true, CalendarDay = 7 }
		expect(Matchday.SyncCalendarSchedule(value, { PreseasonFixtures = { fixture } }) == 1 and value.ClubMode.Preseason.Fixtures[1].Opponent == awayTeam.teamName, "Calendar schedule did not sync to the real campaign opponent")
		local public = Matchday.Public(value, home, fixture)
		expect(public and public.Active == true and public.Day == 7, "Scheduled fixture did not become an active matchday")
		expect(#public.Home.StartingXI == 11 and #public.Away.StartingXI == 11, "Matchday did not expose both exact starting elevens")
		expect(public.Away.Name == awayTeam.teamName and public.Away.BadgeIdentity ~= nil, "Opponent identity does not match the campaign fixture")
		expect(Matchday.CompleteCurrentSchedule(value, fixture, "Win", 2, 1), "Campaign result did not update the calendar fixture")
		local scheduled = value.ClubMode.Preseason.Fixtures[1]
		expect(scheduled.Played == true and scheduled.CampaignFixtureId == fixture.FixtureId and scheduled.HomeScore == 2 and scheduled.AwayScore == 1, "Calendar did not retain the completed match result")
		expect(Calendar.Month(value).CanAdvance == true, "Completed matchday did not unlock Advance Day")
	end)

	test("advancing onto day seven automatically opens the playable matchday", function()
		local value = profile()
		value.ClubMode.ClubCalendar.CurrentDay = 6
		value.ClubMode.ClubCalendar.SelectedDay = 6
		value.ClubMode.LeagueSelection.LeagueId = "england"
		expect(OfficialSquad.AutoRegister(value), "Could not register the matchday squad")
		expect(Preseason.Select(value, "regional"), "Could not choose the preseason schedule")
		expect(Calendar.AcknowledgeTask(value, "analyse_opponent", 6), "Could not complete opponent analysis")
		expect(#Calendar.PendingTasks(value, 6) == 0, "Day six setup was not complete")
		local profiles: any = {}
		function profiles:GetProfile(_player: any): any return value end
		function profiles:Save(_player: any, _force: boolean?): boolean return true end
		local ranked: any = {}
		function ranked:GetRoster(_player: any): (boolean, string, any?) return true, "Ready", TeamDatabase.GetRoster(TeamDatabase.Teams[1].teamId) end
		local progression: any = {}
		function progression:GetClientData(_player: any): any return {} end
		local service = Ascension.new(profiles, function() end, progression, {}, ranked)
		local success, _, state = service:_dispatchAction({ UserId = 7788 } :: any, "AdvanceClubDay", { RequestId = "matchday:advance" })
		expect(success and value.ClubMode.ClubCalendar.CurrentDay == 7, "Advance Day did not reach matchday")
		expect(value.CampaignProgress.ActiveSeason ~= nil and state and state.Matchday and state.Matchday.Active == true, "Day seven did not automatically create the playable matchday takeover")
		expect(state.Matchday.CalendarFixtureId == value.ClubMode.Preseason.Fixtures[1].FixtureId and state.Matchday.Away.Name == value.ClubMode.Preseason.Fixtures[1].Opponent, "Calendar and campaign opponents were not synchronized")
	end)

	return results
end

return Tests

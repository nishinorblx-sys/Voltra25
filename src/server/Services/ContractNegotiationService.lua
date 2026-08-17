--!strict

local HttpService = game:GetService("HttpService")
local OfficialSquadService = require(script.Parent.OfficialSquadService)
local ClubFinanceService = require(script.Parent.ClubFinanceService)
local Service = {}

Service.MaximumRounds = 4

local PRIORITIES = {
	["Loyal Adviser"] = { Wage = .7, Role = 1.2, Length = 1.1 }, ["Career Planner"] = { Wage = .9, Role = 1.3, Length = .9 },
	["Cooperative Professional"] = { Wage = .8, Role = 1, Length = 1 }, ["Data Negotiator"] = { Wage = 1.1, Role = .9, Length = 1 },
	["Hard Negotiator"] = { Wage = 1.3, Role = 1.1, Length = .9 }, ["Super Agent"] = { Wage = 1.5, Role = 1.25, Length = .8 },
}

local ROLE_OPTIONS = { "Backup", "Prospect", "Role Player", "Important Player", "Key Player", "Club Star" }
local ROLE_INDEX = {} :: {[string]: number}
for index, role in ROLE_OPTIONS do ROLE_INDEX[role] = index end

local TERM_ORDER = {
	{ Key = "PromisedRole", Label = "ROLE PROMISE", Kind = "Role" },
	{ Key = "WeeklyWage", Label = "WAGE", Kind = "Money" },
	{ Key = "LengthMatches", Label = "CONTRACT LENGTH", Kind = "Length" },
	{ Key = "SigningBonus", Label = "SIGNING BONUS", Kind = "Money" },
	{ Key = "AppearanceBonus", Label = "APPEARANCE BONUS", Kind = "Money" },
	{ Key = "ReleaseClause", Label = "RELEASE CLAUSE", Kind = "Money" },
	{ Key = "PerformanceBonus", Label = "PERFORMANCE BONUS", Kind = "Money" },
	{ Key = "AgentFee", Label = "AGENT FEE", Kind = "Money" },
}

local function cardId(card: any): string return tostring(card and (card.cardInstanceId or card.Id) or "") end
local function cardRating(card: any): number return math.clamp(math.floor(tonumber(card and (card.overall or card.Rating)) or 60), 1, 99) end
local function roundTo(value: number, step: number): number return math.floor(value / step + .5) * step end

local function squadContext(profile: any, targetId: string): any
	local registered = profile.ClubMode.OfficialSquad and profile.ClubMode.OfficialSquad.Registered or {}
	local registeredLookup = {}
	for _, id in registered do registeredLookup[tostring(id)] = true end
	local restrictToRegistered = #registered >= 11
	local players = {}
	for _, card in profile.PlayerCardInventory or {} do
		local id = cardId(card)
		if id ~= "" and card.location ~= "transfer_list" and (not restrictToRegistered or registeredLookup[id]) then
			table.insert(players, { Id = id, Rating = cardRating(card) })
		end
	end
	table.sort(players, function(a, b) if a.Rating ~= b.Rating then return a.Rating > b.Rating end return a.Id < b.Id end)
	local total, targetRating, rank = 0, 60, #players
	for index, player in players do
		total += player.Rating
		if player.Id == targetId then targetRating = player.Rating rank = index end
	end
	local count = math.max(1, #players)
	local average = total / count
	local keyCutoff = math.min(count, 4)
	local importantCutoff = math.min(count, 9)
	local roleCutoff = math.min(count, 16)
	local prospectCutoff = math.min(count, 19)
	local expectedRole = rank == 1 and "Club Star" or rank <= keyCutoff and "Key Player" or rank <= importantCutoff and "Important Player" or rank <= roleCutoff and "Role Player" or rank <= prospectCutoff and "Prospect" or "Backup"
	return { Rating = targetRating, SquadOverall = math.floor(average + .5), QualityGap = targetRating - average, Rank = rank, Count = count, ExpectedRole = expectedRole }
end

local function roleMoodModifier(promise: any): number
	if type(promise) ~= "table" then return 0 end
	local assigned = ROLE_INDEX[tostring(promise.Role)] or 1
	local expected = ROLE_INDEX[tostring(promise.ExpectedRole or promise.Role)] or assigned
	return math.clamp((assigned - expected) * 15, -45, 30)
end

local function desire(profile: any, cardIdValue: string): number
	local mood = profile.ClubMode.PlayerMood[cardIdValue]
	local relationship = profile.ClubMode.PlayerRelationships[cardIdValue]
	local promise = profile.ClubMode.RolePromises[cardIdValue]
	return math.clamp(55 + (mood and mood.Score or 0) * .25 + roleMoodModifier(promise) + ((relationship and relationship.ManagerTrust or 50) - 50) * .35 - (promise and promise.Broken and 25 or 0), 0, 100)
end

local function demand(profile: any, cardIdValue: string): any
	local agent = profile.ClubMode.AgentProfiles[cardIdValue]
	local priority = PRIORITIES[agent.Archetype] or PRIORITIES["Cooperative Professional"]
	local context = squadContext(profile, cardIdValue)
	local roleMultiplier = ({ ["Backup"] = .72, ["Prospect"] = .84, ["Role Player"] = 1, ["Important Player"] = 1.18, ["Key Player"] = 1.4, ["Club Star"] = 1.68 })[context.ExpectedRole] or 1
	local ratingCurve = 350 + math.max(0, context.Rating - 45) ^ 2 * .8
	local relativePremium = math.max(0, context.QualityGap) * 45
	local agentMultiplier = 1 + (priority.Wage - .7) * .12 + math.max(0, (tonumber(agent.Difficulty) or 1) - 1) * .025
	local base = math.clamp(roundTo((ratingCurve + relativePremium) * roleMultiplier * agentMultiplier, 10), 300, 12000)
	local promise = profile.ClubMode.RolePromises[cardIdValue]
	if promise then
		promise.ExpectedRole = context.ExpectedRole
		promise.SquadOverall = context.SquadOverall
		promise.QualityGap = roundTo(context.QualityGap, .1)
		promise.SquadRank = context.Rank
		promise.RoleMoodModifier = roleMoodModifier(promise)
	end
	return {
		LengthMatches = agent.Archetype == "Career Planner" and 36 or 30,
		WeeklyWage = base,
		SigningBonus = roundTo(base * 2.5, 10),
		AgentFee = roundTo(base * (.45 + (tonumber(agent.Difficulty) or 1) * .15), 10),
		PromisedRole = context.ExpectedRole,
		AppearanceBonus = roundTo(base * .12, 10),
		PerformanceBonus = roundTo(base * .25, 10),
		ReleaseClause = roundTo(base * 80, 100),
		QualificationBonus = roundTo(base * .4, 10),
	}
end

local function normalizeOffer(offer: any): any
	offer = type(offer) == "table" and offer or {}
	return {
		LengthMatches = math.clamp(math.floor(tonumber(offer.LengthMatches) or 0), 6, 60),
		WeeklyWage = math.clamp(math.floor(tonumber(offer.WeeklyWage) or 0), 0, 10000000),
		SigningBonus = math.clamp(math.floor(tonumber(offer.SigningBonus) or 0), 0, 100000000),
		AgentFee = math.clamp(math.floor(tonumber(offer.AgentFee) or 0), 0, 100000000),
		PromisedRole = tostring(offer.PromisedRole or ""),
		AppearanceBonus = math.clamp(math.floor(tonumber(offer.AppearanceBonus) or 0), 0, 10000000),
		PerformanceBonus = math.clamp(math.floor(tonumber(offer.PerformanceBonus) or 0), 0, 10000000),
		ReleaseClause = math.clamp(math.floor(tonumber(offer.ReleaseClause) or 0), 0, 1000000000),
		QualificationBonus = math.clamp(math.floor(tonumber(offer.QualificationBonus) or 0), 0, 10000000),
	}
end

local function changesBetween(fromOffer: any, toOffer: any): {any}
	local changes = {}
	for _, term in TERM_ORDER do
		local from = fromOffer and fromOffer[term.Key]
		local to = toOffer and toOffer[term.Key]
		if term.Kind == "Role" then
			local fromIndex = ROLE_INDEX[tostring(from)] or 1
			local toIndex = ROLE_INDEX[tostring(to)] or 1
			if fromIndex ~= toIndex then
				table.insert(changes, { Key = term.Key, Label = term.Label, Kind = term.Kind, Direction = toIndex > fromIndex and "+" or "-", Delta = math.abs(toIndex - fromIndex), From = tostring(from or "Backup"), To = tostring(to or "Backup") })
			end
		else
			local delta = (tonumber(to) or 0) - (tonumber(from) or 0)
			if delta ~= 0 then table.insert(changes, { Key = term.Key, Label = term.Label, Kind = term.Kind, Direction = delta > 0 and "+" or "-", Delta = math.abs(delta), From = tonumber(from) or 0, To = tonumber(to) or 0 }) end
		end
	end
	return changes
end

local function revisedOffer(submitted: any, desired: any): any
	local revised = table.clone(submitted)
	for _, key in { "WeeklyWage", "SigningBonus", "AppearanceBonus", "PerformanceBonus", "AgentFee", "QualificationBonus" } do revised[key] = math.max(tonumber(submitted[key]) or 0, tonumber(desired[key]) or 0) end
	revised.LengthMatches = desired.LengthMatches
	revised.ReleaseClause = desired.ReleaseClause
	local submittedRole = ROLE_INDEX[tostring(submitted.PromisedRole)] or 1
	local desiredRole = ROLE_INDEX[tostring(desired.PromisedRole)] or 1
	revised.PromisedRole = submittedRole >= desiredRole and submitted.PromisedRole or desired.PromisedRole
	return revised
end

function Service.Start(profile: any, cardIdValue: string, requestId: string): (boolean, string, any?)
	if not profile.ClubMode.PlayerContracts[cardIdValue] then return false, "Player contract was not found.", nil end
	local current = profile.ClubMode.ContractNegotiations[cardIdValue]
	if current and current.Status == "CoolingOff" and current.CoolingOffUntilDay > profile.ClubMode.ClubCalendar.CurrentDay then return false, "The player and agent are in a cooling-off period.", current end
	if current and current.StartRequestId == requestId then return true, "Negotiation already opened.", current end
	local desired = demand(profile, cardIdValue)
	local negotiation = {
		NegotiationId = HttpService:GenerateGUID(false), StartRequestId = requestId, CardInstanceId = cardIdValue, Stage = 1, Round = 0,
		MaximumRounds = Service.MaximumRounds, Status = "PlayerConversation", PlayerAcceptance = desire(profile, cardIdValue), AgentAcceptance = 25,
		Desired = desired, Offer = nil, CounterOffer = desired, CounterChanges = changesBetween(profile.ClubMode.PlayerContracts[cardIdValue], desired),
		AgentMessage = "The agent has presented opening terms.", Reasons = { "Current mood", "Manager relationship", "Playing-time promise", "Squad standing", "Agent priorities" }, SignatureLedger = {},
	}
	profile.ClubMode.ContractNegotiations[cardIdValue] = negotiation
	return true, "Player conversation opened.", negotiation
end

function Service.PlayerConversation(profile: any, cardIdValue: string, response: string): (boolean, string, any?)
	local negotiation = profile.ClubMode.ContractNegotiations[cardIdValue]
	if not negotiation or negotiation.Status ~= "PlayerConversation" then return false, "Start a player conversation first.", negotiation end
	local effect = response == "CommitRole" and 12 or response == "ExplainAmbition" and 8 or response == "BeHonest" and 5 or -8
	negotiation.PlayerAcceptance = math.clamp(negotiation.PlayerAcceptance + effect, 0, 100)
	negotiation.ConversationAcceptance = negotiation.PlayerAcceptance
	negotiation.Stage = 2
	negotiation.Status = "AgentNegotiation"
	return true, "The agent is ready to negotiate.", negotiation
end

function Service.Offer(profile: any, cardIdValue: string, offer: any): (boolean, string, any?)
	local negotiation = profile.ClubMode.ContractNegotiations[cardIdValue]
	if not negotiation or negotiation.Status ~= "AgentNegotiation" then return false, "The agent negotiation is not active.", negotiation end
	if negotiation.Round >= negotiation.MaximumRounds then return false, "The negotiation round limit has been reached.", negotiation end
	local desired = negotiation.Desired
	local sanitized = normalizeOffer(offer)
	negotiation.Round += 1
	negotiation.LastSubmittedOffer = sanitized
	local function ratio(key: string): number return math.clamp((tonumber(sanitized[key]) or 0) / math.max(1, tonumber(desired[key]) or 0), 0, 1.2) end
	local function fit(key: string): number
		local wanted = tonumber(desired[key]) or 0
		return math.clamp(1 - math.abs((tonumber(sanitized[key]) or 0) - wanted) / math.max(1, wanted), 0, 1)
	end
	local financial = ratio("WeeklyWage") * 26 + ratio("SigningBonus") * 10 + ratio("AppearanceBonus") * 8 + ratio("PerformanceBonus") * 8 + ratio("AgentFee") * 12
	local offeredRole = ROLE_INDEX[sanitized.PromisedRole] or 1
	local desiredRole = ROLE_INDEX[desired.PromisedRole] or 1
	local role = offeredRole >= desiredRole and 15 or math.max(0, 15 - (desiredRole - offeredRole) * 6)
	local length = fit("LengthMatches") * 10
	local releaseClause = fit("ReleaseClause") * 8
	negotiation.AgentAcceptance = math.clamp(math.floor(financial + role + length + releaseClause), 0, 100)
	local currentRolePenalty = math.min(0, roleMoodModifier(profile.ClubMode.RolePromises[cardIdValue]))
	local roleEffect = offeredRole >= desiredRole and 18 - currentRolePenalty or -(desiredRole - offeredRole) * 10
	negotiation.PlayerAcceptance = math.clamp((tonumber(negotiation.ConversationAcceptance) or tonumber(negotiation.PlayerAcceptance) or 0) + roleEffect, 0, 100)
	if negotiation.AgentAcceptance >= 72 and negotiation.PlayerAcceptance >= 55 then
		negotiation.Stage = 3 negotiation.Status = "FinalApproval" negotiation.Offer = sanitized negotiation.CounterOffer = nil negotiation.CounterChanges = {} negotiation.AgentMessage = "The agent recommends acceptance."
		return true, "The agent recommends acceptance.", negotiation
	end
	if negotiation.Round >= negotiation.MaximumRounds then
		negotiation.Status = "CoolingOff" negotiation.CoolingOffUntilDay = profile.ClubMode.ClubCalendar.CurrentDay + 7 negotiation.Offer = nil
		return false, "The offer was rejected. Talks are cooling off for seven days.", negotiation
	end
	local counter = revisedOffer(sanitized, desired)
	negotiation.Offer = nil
	negotiation.CounterOffer = counter
	negotiation.CounterChanges = changesBetween(sanitized, counter)
	negotiation.AgentMessage = "Agent has revised the contract."
	return true, "Agent has revised the contract.", negotiation
end

function Service.Cancel(profile: any, cardIdValue: string): (boolean, string, any?)
	local negotiation = profile.ClubMode.ContractNegotiations[cardIdValue]
	if not negotiation or (negotiation.Status ~= "PlayerConversation" and negotiation.Status ~= "AgentNegotiation" and negotiation.Status ~= "FinalApproval") then return false, "There is no active contract negotiation to cancel.", negotiation end
	negotiation.Status = "Cancelled"
	negotiation.Stage = 0
	negotiation.CancelledAtRound = negotiation.Round
	negotiation.AgentMessage = "Negotiation cancelled by the club."
	return true, "Contract negotiation cancelled.", negotiation
end

function Service.Sign(profile: any, cardIdValue: string, requestId: string): (boolean, string, any?)
	local negotiation = profile.ClubMode.ContractNegotiations[cardIdValue]
	if negotiation and negotiation.SignatureLedger and negotiation.SignatureLedger[requestId] then return true, "Contract was already signed.", negotiation.SignatureLedger[requestId] end
	if not negotiation or negotiation.Status ~= "FinalApproval" or not negotiation.Offer then return false, "The contract is not ready for signature.", negotiation end
	local offer = negotiation.Offer
	local payment = offer.SigningBonus + offer.AgentFee
	local ledger = ClubFinanceService.Ensure(profile)
	if (tonumber(ledger.ClubBalance) or 0) < payment then return false, "The club cannot fund the signing bonus and agent fee.", negotiation end
	local roleAccepted, roleMessage = OfficialSquadService.SetRole(profile, cardIdValue, offer.PromisedRole)
	if not roleAccepted then return false, roleMessage, negotiation end
	local paid = ClubFinanceService.Spend(profile, payment, "ContractSpend")
	if not paid then return false, "The club cannot fund the signing bonus and agent fee.", negotiation end
	local contract = profile.ClubMode.PlayerContracts[cardIdValue]
	for key, value in offer do contract[key] = value end
	contract.MatchesRemaining = offer.LengthMatches
	contract.LengthMatches = offer.LengthMatches
	contract.Status = "Active"
	local receipt = { RequestId = requestId, NegotiationId = negotiation.NegotiationId, Paid = payment, SignedAtDay = profile.ClubMode.ClubCalendar.CurrentDay, Contract = table.clone(contract) }
	negotiation.SignatureLedger[requestId] = receipt
	negotiation.Status = "Signed"
	return true, "Contract signed and payment recorded.", receipt
end

function Service.Public(profile: any, cardIdValue: string): any
	local agent = profile.ClubMode.AgentProfiles[cardIdValue]
	return { Contract = profile.ClubMode.PlayerContracts[cardIdValue], Agent = agent, Priorities = agent and PRIORITIES[agent.Archetype], Negotiation = profile.ClubMode.ContractNegotiations[cardIdValue], MaximumRounds = Service.MaximumRounds }
end

return Service

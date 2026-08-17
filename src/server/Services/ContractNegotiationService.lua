--!strict

local HttpService = game:GetService("HttpService")
local OfficialSquadService = require(script.Parent.OfficialSquadService)
local Service = {}

Service.MaximumRounds = 4

local PRIORITIES = {
	["Loyal Adviser"] = { Wage = .7, Role = 1.2, Length = 1.1 }, ["Career Planner"] = { Wage = .9, Role = 1.3, Length = .9 },
	["Cooperative Professional"] = { Wage = .8, Role = 1, Length = 1 }, ["Data Negotiator"] = { Wage = 1.1, Role = .9, Length = 1 },
	["Hard Negotiator"] = { Wage = 1.3, Role = 1.1, Length = .9 }, ["Super Agent"] = { Wage = 1.5, Role = 1.25, Length = .8 },
}

local function desire(profile: any, cardId: string): number
	local mood = profile.ClubMode.PlayerMood[cardId]
	local relationship = profile.ClubMode.PlayerRelationships[cardId]
	local promise = profile.ClubMode.RolePromises[cardId]
	return math.clamp(55 + (mood and mood.Score or 0) * .25 + ((relationship and relationship.ManagerTrust or 50) - 50) * .35 - (promise and promise.Broken and 25 or 0), 0, 100)
end

local function demand(profile: any, cardId: string): any
	local contract = profile.ClubMode.PlayerContracts[cardId]
	local agent = profile.ClubMode.AgentProfiles[cardId]
	local priority = PRIORITIES[agent.Archetype]
	local role = profile.ClubMode.RolePromises[cardId].Role
	local base = math.max(180, tonumber(contract.WeeklyWage) or 180)
	return { LengthMatches = agent.Archetype == "Career Planner" and 36 or 30, WeeklyWage = math.floor(base * (1.08 + agent.Difficulty * .04) * priority.Wage / 10 + .5) * 10, SigningBonus = math.floor(base * 2.5 / 10 + .5) * 10, AgentFee = math.floor(base * agent.Difficulty * .6 / 10 + .5) * 10, PromisedRole = role, AppearanceBonus = math.floor(base * .12 / 10 + .5) * 10, PerformanceBonus = math.floor(base * .25 / 10 + .5) * 10, ReleaseClause = math.floor(base * 80 / 100 + .5) * 100, QualificationBonus = math.floor(base * .4 / 10 + .5) * 10 }
end

function Service.Start(profile: any, cardId: string, requestId: string): (boolean, string, any?)
	if not profile.ClubMode.PlayerContracts[cardId] then return false, "Player contract was not found.", nil end
	local current = profile.ClubMode.ContractNegotiations[cardId]
	if current and current.Status == "CoolingOff" and current.CoolingOffUntilDay > profile.ClubMode.ClubCalendar.CurrentDay then return false, "The player and agent are in a cooling-off period.", current end
	if current and current.StartRequestId == requestId then return true, "Negotiation already opened.", current end
	local desired = demand(profile, cardId)
	local negotiation = { NegotiationId = HttpService:GenerateGUID(false), StartRequestId = requestId, CardInstanceId = cardId, Stage = 1, Round = 0, MaximumRounds = Service.MaximumRounds, Status = "PlayerConversation", PlayerAcceptance = desire(profile, cardId), AgentAcceptance = 25, Desired = desired, Offer = nil, Reasons = { "Current mood", "Manager relationship", "Playing-time promise", "Agent priorities" }, SignatureLedger = {} }
	profile.ClubMode.ContractNegotiations[cardId] = negotiation
	return true, "Player conversation opened.", negotiation
end

function Service.PlayerConversation(profile: any, cardId: string, response: string): (boolean, string, any?)
	local negotiation = profile.ClubMode.ContractNegotiations[cardId]
	if not negotiation or negotiation.Status ~= "PlayerConversation" then return false, "Start a player conversation first.", negotiation end
	local effect = response == "CommitRole" and 12 or response == "ExplainAmbition" and 8 or response == "BeHonest" and 5 or -8
	negotiation.PlayerAcceptance = math.clamp(negotiation.PlayerAcceptance + effect, 0, 100)
	negotiation.Stage = 2
	negotiation.Status = "AgentNegotiation"
	return true, "The agent is ready to negotiate.", negotiation
end

function Service.Offer(profile: any, cardId: string, offer: any): (boolean, string, any?)
	local negotiation = profile.ClubMode.ContractNegotiations[cardId]
	if not negotiation or negotiation.Status ~= "AgentNegotiation" then return false, "The agent negotiation is not active.", negotiation end
	if negotiation.Round >= negotiation.MaximumRounds then return false, "The negotiation round limit has been reached.", negotiation end
	local desired = negotiation.Desired
	local sanitized = { LengthMatches = math.clamp(math.floor(tonumber(offer.LengthMatches) or 0), 6, 60), WeeklyWage = math.clamp(math.floor(tonumber(offer.WeeklyWage) or 0), 0, 10000000), SigningBonus = math.clamp(math.floor(tonumber(offer.SigningBonus) or 0), 0, 100000000), AgentFee = math.clamp(math.floor(tonumber(offer.AgentFee) or 0), 0, 100000000), PromisedRole = tostring(offer.PromisedRole or ""), AppearanceBonus = math.clamp(math.floor(tonumber(offer.AppearanceBonus) or 0), 0, 10000000), PerformanceBonus = math.clamp(math.floor(tonumber(offer.PerformanceBonus) or 0), 0, 10000000), ReleaseClause = math.clamp(math.floor(tonumber(offer.ReleaseClause) or 0), 0, 1000000000), QualificationBonus = math.clamp(math.floor(tonumber(offer.QualificationBonus) or 0), 0, 10000000) }
	negotiation.Round += 1
	negotiation.Offer = sanitized
	local function ratio(key: string): number return math.clamp((tonumber(sanitized[key]) or 0) / math.max(1, tonumber(desired[key]) or 0), 0, 1.2) end
	local function fit(key: string): number
		local wanted = tonumber(desired[key]) or 0
		return math.clamp(1 - math.abs((tonumber(sanitized[key]) or 0) - wanted) / math.max(1, wanted), 0, 1)
	end
	local financial = ratio("WeeklyWage") * 26 + ratio("SigningBonus") * 10 + ratio("AppearanceBonus") * 8 + ratio("PerformanceBonus") * 8 + ratio("AgentFee") * 12
	local role = sanitized.PromisedRole == desired.PromisedRole and 15 or 2
	local length = fit("LengthMatches") * 10
	local releaseClause = fit("ReleaseClause") * 8
	negotiation.AgentAcceptance = math.clamp(math.floor(financial + role + length + releaseClause), 0, 100)
	if negotiation.AgentAcceptance >= 72 and negotiation.PlayerAcceptance >= 55 then negotiation.Stage = 3 negotiation.Status = "FinalApproval" return true, "The agent recommends acceptance.", negotiation end
	if negotiation.Round >= negotiation.MaximumRounds then negotiation.Status = "CoolingOff" negotiation.CoolingOffUntilDay = profile.ClubMode.ClubCalendar.CurrentDay + 7 return false, "The offer was rejected. Talks are cooling off for seven days.", negotiation end
	return true, "The agent expects an improved offer.", negotiation
end

function Service.Sign(profile: any, cardId: string, requestId: string): (boolean, string, any?)
	local negotiation = profile.ClubMode.ContractNegotiations[cardId]
	if negotiation and negotiation.SignatureLedger and negotiation.SignatureLedger[requestId] then return true, "Contract was already signed.", negotiation.SignatureLedger[requestId] end
	if not negotiation or negotiation.Status ~= "FinalApproval" or not negotiation.Offer then return false, "The contract is not ready for signature.", negotiation end
	local offer = negotiation.Offer
	local payment = offer.SigningBonus + offer.AgentFee
	if (tonumber(profile.Currency and profile.Currency.Coins) or 0) < payment then return false, "The club cannot fund the signing bonus and agent fee.", negotiation end
	local roleAccepted, roleMessage = OfficialSquadService.SetRole(profile, cardId, offer.PromisedRole)
	if not roleAccepted then return false, roleMessage, negotiation end
	profile.Currency.Coins -= payment
	local management=profile.CampaignProgress and profile.CampaignProgress.Management
	if management then management.Finance=type(management.Finance)=="table"and management.Finance or{};management.Finance.ContractSpend=(tonumber(management.Finance.ContractSpend)or 0)+payment end
	local contract = profile.ClubMode.PlayerContracts[cardId]
	for key, value in offer do contract[key] = value end
	contract.MatchesRemaining = offer.LengthMatches
	contract.LengthMatches = offer.LengthMatches
	contract.Status = "Active"
	local receipt = { RequestId = requestId, NegotiationId = negotiation.NegotiationId, Paid = payment, SignedAtDay = profile.ClubMode.ClubCalendar.CurrentDay, Contract = table.clone(contract) }
	negotiation.SignatureLedger[requestId] = receipt
	negotiation.Status = "Signed"
	return true, "Contract signed and payment recorded.", receipt
end

function Service.Public(profile: any, cardId: string): any
	local agent = profile.ClubMode.AgentProfiles[cardId]
	return { Contract = profile.ClubMode.PlayerContracts[cardId], Agent = agent, Priorities = agent and PRIORITIES[agent.Archetype], Negotiation = profile.ClubMode.ContractNegotiations[cardId], MaximumRounds = Service.MaximumRounds }
end

return Service

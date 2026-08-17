--!strict

local HttpService = game:GetService("HttpService")
local CardFactoryService = require(script.Parent.CardFactoryService)
local ClubFinanceService = require(script.Parent.ClubFinanceService)
local ClubModeMigration = require(script.Parent.ClubModeMigration)
local TransferWindowService = require(script.Parent.TransferWindowService)
local Service = {}

local SCOUTS = {
	{ ScoutId = "mina_kovac", Name = "MINA KOVAC", Quality = 2, Region = "Europe" },
	{ ScoutId = "joao_lima", Name = "JOAO LIMA", Quality = 3, Region = "South America" },
	{ ScoutId = "amara_diallo", Name = "AMARA DIALLO", Quality = 4, Region = "Africa" },
}
local REGIONS = { "Europe", "South America", "Africa", "Asia", "North America" }
local DURATIONS = { 3, 7, 14, 21, 28 }
local AGE_RANGES = { ["16-18"] = { 16, 18 }, ["18-21"] = { 18, 21 }, ["22-25"] = { 22, 25 }, ["26-30"] = { 26, 30 } }
local AGE_RANGE_ORDER = { "16-18", "18-21", "22-25", "26-30" }
local POSITIONS = { "Any", "GK", "LB", "CB", "RB", "CM", "CAM", "LW", "RW", "ST" }
local ROLE_INDEX = { Backup = 1, Prospect = 2, ["Role Player"] = 3, ["Important Player"] = 4, ["Key Player"] = 5, ["Club Star"] = 6 }
local CANDIDATE_NAMES = {
	Europe = { "T. NOVAK", "M. PETROVIC", "L. WEBER", "A. MARTIN" },
	["South America"] = { "L. MORENO", "M. SILVA", "J. PEREIRA", "R. ALVAREZ" },
	Africa = { "A. KONE", "S. DIALLO", "K. MENSAH", "Y. OKAFOR" },
	Asia = { "R. ITO", "J. KIM", "H. TANAKA", "W. CHEN" },
	["North America"] = { "M. JOHNSON", "D. REYES", "E. CARTER", "L. MARTINEZ" },
}

local function findScout(scoutId: string): any?
	for _, scout in SCOUTS do if scout.ScoutId == scoutId then return scout end end
	return nil
end

local function activeAssignments(profile: any): number
	local count = 0
	for _, assignment in profile.ClubMode.ScoutAssignments or {} do if assignment.Status == "Travelling" then count += 1 end end
	return count
end

local function findCandidate(profile: any, candidateId: string): (any?, any?)
	for _, report in profile.ClubMode.ScoutingReports or {} do
		for _, candidate in report.Candidates or {} do if tostring(candidate.CandidateId) == candidateId then return candidate, report end end
	end
	return nil, nil
end

local function squadAverage(profile: any): number
	local registered = profile.ClubMode.OfficialSquad and profile.ClubMode.OfficialSquad.Registered or {}
	local allowed = {} for _, id in registered do allowed[tostring(id)] = true end
	local restrict = #registered >= 11
	local total, count = 0, 0
	for _, card in profile.PlayerCardInventory or {} do
		local id = tostring(card.cardInstanceId or card.Id or "")
		if card.location ~= "transfer_list" and (not restrict or allowed[id]) then total += math.clamp(math.floor(tonumber(card.overall or card.Rating) or 60), 1, 99) count += 1 end
	end
	return count > 0 and total / count or 60
end

local function expectedRole(profile: any, overall: number): string
	local gap = overall - squadAverage(profile)
	return gap >= 12 and "Club Star" or gap >= 7 and "Key Player" or gap >= 3 and "Important Player" or gap >= -2 and "Role Player" or gap >= -6 and "Prospect" or "Backup"
end

local function likelihood(profile: any, assignment: any, index: number): number
	local reputation = math.floor((tonumber(profile.ClubMode.LegacyClubReputation) or 0) / 100)
	local league = profile.ClubMode.LeagueSelection.LeagueId ~= "" and 12 or 0
	return math.clamp(34 + assignment.Quality * 8 + reputation + league - index * 4, 5, 95)
end

local function candidatePosition(assignment: any, index: number): string
	if assignment.Position ~= "Any" then return assignment.Position end
	return ({ "ST", "CM", "CB", "RW" })[index]
end

local function candidateStats(overall: number, position: string): any
	local stats = { PAC = overall + 1, SHO = overall, PAS = overall, DRI = overall, DEF = overall - 2, PHY = overall }
	if position == "GK" then stats = { PAC = overall - 10, SHO = overall - 12, PAS = overall - 2, DRI = overall - 5, DEF = overall + 6, PHY = overall + 3 }
	elseif table.find({ "LB", "CB", "RB" }, position) then stats.DEF += 6 stats.PHY += 3 stats.SHO -= 6
	elseif table.find({ "LW", "RW", "ST" }, position) then stats.PAC += 4 stats.SHO += 5 stats.DEF -= 7
	elseif position == "CAM" then stats.PAS += 5 stats.DRI += 5 stats.DEF -= 5 end
	for key, value in stats do stats[key] = math.clamp(math.floor(value), 25, 96) end
	return stats
end

local function desiredTerms(profile: any, candidate: any): any
	local overall = math.clamp(math.floor(tonumber(candidate.Overall or candidate.SigningOverall) or 60), 40, 94)
	local role = expectedRole(profile, overall)
	local multiplier = ({ Backup = .75, Prospect = .85, ["Role Player"] = 1, ["Important Player"] = 1.18, ["Key Player"] = 1.4, ["Club Star"] = 1.65 })[role] or 1
	local wage = math.max(300, math.floor((350 + math.max(0, overall - 45) ^ 2 * .8) * multiplier / 10 + .5) * 10)
	return { WeeklyWage = wage, LengthMatches = overall >= 78 and 36 or 30, PromisedRole = role, SigningBonus = math.floor(wage * 2.5 / 10 + .5) * 10, AgentFee = math.floor(wage * .8 / 10 + .5) * 10, TransferFee = math.max(5000, math.floor(math.max(1, overall - 50) ^ 2 * 65 / 100) * 100) }
end

local function sanitizedOffer(offer: any, desired: any): any
	offer = type(offer) == "table" and offer or {}
	local promisedRole = tostring(offer.PromisedRole or desired.PromisedRole)
	if not ROLE_INDEX[promisedRole] then promisedRole = desired.PromisedRole end
	return { WeeklyWage = math.clamp(math.floor(tonumber(offer.WeeklyWage) or desired.WeeklyWage), 0, 10000000), LengthMatches = math.clamp(math.floor(tonumber(offer.LengthMatches) or desired.LengthMatches), 6, 60), PromisedRole = promisedRole, SigningBonus = math.clamp(math.floor(tonumber(offer.SigningBonus) or desired.SigningBonus), 0, 100000000), AgentFee = desired.AgentFee, TransferFee = desired.TransferFee }
end

function Service.Assign(profile: any, payload: any): (boolean, string, any?)
	payload = type(payload) == "table" and payload or {}
	if activeAssignments(profile) >= 3 then return false, "All three scout assignment slots are occupied.", nil end
	local scout = findScout(tostring(payload.ScoutId or ""))
	if not scout then return false, "Choose one of the three scouts.", nil end
	for _, assignment in profile.ClubMode.ScoutAssignments or {} do if assignment.Status == "Travelling" and assignment.ScoutId == scout.ScoutId then return false, "That scout is already on assignment.", nil end end
	local region = tostring(payload.Region or scout.Region)
	local duration = math.floor(tonumber(payload.Duration) or 7)
	local ageRange = tostring(payload.AgeRange or "18-21")
	local position = tostring(payload.Position or "Any")
	if not table.find(REGIONS, region) then return false, "Choose a valid scouting region.", nil end
	if not table.find(DURATIONS, duration) then return false, "Choose a listed scouting duration.", nil end
	if not AGE_RANGES[ageRange] then return false, "Choose a valid player age range.", nil end
	if not table.find(POSITIONS, position) then return false, "Choose a valid position or Any.", nil end
	local assignment = { AssignmentId = HttpService:GenerateGUID(false), ScoutId = scout.ScoutId, ScoutName = scout.Name, Quality = scout.Quality, Region = region, AgeRange = ageRange, Position = position, Duration = duration, StartedDay = profile.ClubMode.ClubCalendar.CurrentDay, ReturnDay = profile.ClubMode.ClubCalendar.CurrentDay + duration, Status = "Travelling" }
	table.insert(profile.ClubMode.ScoutAssignments, assignment)
	return true, scout.Name .. " dispatched to " .. region .. ". Report due on day " .. tostring(assignment.ReturnDay) .. ".", assignment
end

function Service.ProcessDay(profile: any, day: number)
	for _, assignment in profile.ClubMode.ScoutAssignments do
		if assignment.Status == "Travelling" and day >= assignment.ReturnDay then
			assignment.Status = "ReportReady"
			local candidates = {}
			local ageLimits = AGE_RANGES[assignment.AgeRange] or AGE_RANGES["18-21"]
			local names = CANDIDATE_NAMES[assignment.Region] or CANDIDATE_NAMES.Europe
			for index = 1, 4 do
				local base = math.clamp(57 + assignment.Quality * 4 + index * 2, 48, 88)
				local age = ageLimits[1] + ((index + assignment.Quality - 2) % (ageLimits[2] - ageLimits[1] + 1))
				local exactOverall = math.clamp(base - math.max(0, age - 25), 45, 90)
				table.insert(candidates, { CandidateId = assignment.AssignmentId .. ":" .. tostring(index), Name = names[index], Position = candidatePosition(assignment, index), Region = assignment.Region, Age = age, Overall = assignment.Quality >= 4 and exactOverall or nil, SigningOverall = exactOverall, OverallRange = assignment.Quality >= 4 and nil or { Minimum = math.max(40, exactOverall - 4), Maximum = math.min(94, exactOverall + 5) }, PotentialRange = { Minimum = math.min(94, exactOverall + 5), Maximum = math.min(94, exactOverall + 15) }, Personality = assignment.Quality >= 3 and ({ "Driven", "Calm", "Ambitious", "Team-first" })[index] or "Unknown", AgentType = assignment.Quality >= 4 and ({ "Career Planner", "Loyal Adviser", "Hard Negotiator", "Data Negotiator" })[index] or "Unknown", JoiningLikelihood = likelihood(profile, assignment, index), TacticalCompatibility = assignment.Quality >= 3 and ({ "Direct", "Possession", "Balanced", "Counter" })[index] or "Unknown", Status = "Scouted" })
			end
			table.insert(profile.ClubMode.ScoutingReports, 1, { ReportId = assignment.AssignmentId, Assignment = assignment, Candidates = candidates, ReturnedDay = day })
			while #profile.ClubMode.ScoutingReports > 8 do table.remove(profile.ClubMode.ScoutingReports) end
		end
	end
end

function Service.Meet(profile: any, candidateId: string): (boolean, string, any?)
	local candidate = findCandidate(profile, candidateId)
	if not candidate then return false, "Choose a player from a returned scout report.", nil end
	if candidate.Status == "Signed" then return false, "This player has already joined the club.", candidate end
	if candidate.Negotiation then return true, "Player meeting already completed.", candidate end
	local desired = desiredTerms(profile, candidate)
	candidate.Status = "Negotiating"
	candidate.Negotiation = { Status = "Offer", Round = 0, Desired = desired, CounterOffer = desired, AgentMessage = "The player and agent are ready to discuss terms." }
	return true, "Meeting completed. The player is ready to discuss a contract.", candidate
end

function Service.Offer(profile: any, candidateId: string, offer: any): (boolean, string, any?)
	local candidate = findCandidate(profile, candidateId)
	local negotiation = candidate and candidate.Negotiation
	if not candidate or not negotiation or negotiation.Status ~= "Offer" then return false, "Meet the player before submitting contract terms.", candidate end
	local desired = negotiation.Desired
	local submitted = sanitizedOffer(offer, desired)
	negotiation.Round += 1
	negotiation.LastSubmittedOffer = submitted
	local wage = math.clamp(submitted.WeeklyWage / math.max(1, desired.WeeklyWage), 0, 1.2) * 45
	local bonus = math.clamp(submitted.SigningBonus / math.max(1, desired.SigningBonus), 0, 1.2) * 20
	local role = (ROLE_INDEX[submitted.PromisedRole] or 1) >= (ROLE_INDEX[desired.PromisedRole] or 1) and 25 or 5
	local length = math.clamp(1 - math.abs(submitted.LengthMatches - desired.LengthMatches) / math.max(1, desired.LengthMatches), 0, 1) * 10
	negotiation.Acceptance = math.floor(wage + bonus + role + length)
	if negotiation.Acceptance >= 75 then
		negotiation.Status = "Agreement" negotiation.AgreedOffer = submitted negotiation.CounterOffer = nil negotiation.AgentMessage = "Contract terms agreed."
		candidate.Status = "Agreement"
		return true, "Contract terms agreed. Sign the player while the transfer window is open.", candidate
	end
	negotiation.CounterOffer = desired
	negotiation.AgentMessage = "Agent has revised the contract."
	return true, "Agent has revised the contract.", candidate
end

local function candidateDefinition(candidate: any): any
	local overall = math.clamp(math.floor(tonumber(candidate.SigningOverall or candidate.Overall) or 60), 40, 94)
	local seed = CardFactoryService.GeneratedPortraitSeed(candidate.CandidateId)
	return { playerId = "scout_" .. tostring(candidate.CandidateId):gsub("[^%w]+", "_"), displayName = candidate.Name, shortName = candidate.Name, overall = overall, potential = math.clamp(math.floor(tonumber(candidate.PotentialRange and candidate.PotentialRange.Maximum) or overall + 8), overall, 94), bestPosition = candidate.Position, positions = { candidate.Position }, country = candidate.Region, nationality = candidate.Region, fictionalClub = "Scouted Transfer", league = "World Recruitment", rarity = overall >= 82 and "Elite" or overall >= 74 and "Gold" or overall >= 65 and "Silver" or "Bronze", cardType = "Base", portraitSeed = seed, appearance = CardFactoryService.GeneratedAppearance(seed), mainStats = candidateStats(overall, candidate.Position), scoutedGenerated = true, age = candidate.Age, preferredFoot = "Right", height = (candidate.Position == "GK" or candidate.Position == "CB") and 188 or 180, bodyProfile = (candidate.Position == "GK" or candidate.Position == "CB") and "Tall" or "Balanced", archetype = candidate.TacticalCompatibility }
end

function Service.Sign(profile: any, candidateId: string, requestId: string): (boolean, string, any?)
	profile.ClubMode.ScoutSigningLedger = type(profile.ClubMode.ScoutSigningLedger) == "table" and profile.ClubMode.ScoutSigningLedger or {}
	if requestId ~= "" and profile.ClubMode.ScoutSigningLedger[requestId] then return true, "Scouted-player signing already processed.", profile.ClubMode.ScoutSigningLedger[requestId] end
	local candidate = findCandidate(profile, candidateId)
	local negotiation = candidate and candidate.Negotiation
	if not candidate or not negotiation or negotiation.Status ~= "Agreement" or not negotiation.AgreedOffer then return false, "Agree contract terms before signing this player.", candidate end
	local day = profile.ClubMode.ClubCalendar.CurrentDay
	if not TransferWindowService.IsOpen(day) then local status = TransferWindowService.Status(day) return false, "The transfer window is closed. This agreement can be completed on day " .. tostring(status.NextOpenDay) .. ".", candidate end
	local offer = negotiation.AgreedOffer
	local totalCost = offer.TransferFee + offer.SigningBonus + offer.AgentFee
	local ledger = ClubFinanceService.Ensure(profile)
	if ledger.ClubBalance < totalCost then return false, "The club cannot fund the transfer fee and contract costs.", candidate end
	local card = CardFactoryService.Create(candidateDefinition(candidate))
	if not card then return false, "The scouted player card could not be created safely.", candidate end
	local transferPaid = ClubFinanceService.Spend(profile, offer.TransferFee, "TransferSpend")
	local contractPaid = ClubFinanceService.Spend(profile, offer.SigningBonus + offer.AgentFee, "ContractSpend")
	if not transferPaid or not contractPaid then return false, "The club cannot fund the transfer fee and contract costs.", candidate end
	card.location = "club" card.Location = "club" card.ScoutedSigning = true card.ScoutCandidateId = candidate.CandidateId
	table.insert(profile.PlayerCardInventory, card)
	ClubModeMigration.Normalize(profile)
	local id = tostring(card.cardInstanceId or card.Id)
	local contract = profile.ClubMode.PlayerContracts[id]
	for key, value in offer do contract[key] = value end
	contract.MatchesRemaining = offer.LengthMatches contract.Status = "Active"
	local promise = profile.ClubMode.RolePromises[id]
	promise.Role = offer.PromisedRole promise.ExpectedStartRate = ({ Backup = .08, Prospect = .18, ["Role Player"] = .38, ["Important Player"] = .58, ["Key Player"] = .72, ["Club Star"] = .85 })[offer.PromisedRole] or .18
	profile.PlayerCardMeta[id] = type(profile.PlayerCardMeta[id]) == "table" and profile.PlayerCardMeta[id] or {}
	local meta = profile.PlayerCardMeta[id]
	meta.ClubManagement = type(meta.ClubManagement) == "table" and meta.ClubManagement or {}
	meta.ClubManagement.Wage = offer.WeeklyWage
	meta.ClubManagement.ContractMatches = offer.LengthMatches
	meta.ClubManagement.Role = (offer.PromisedRole == "Club Star" or offer.PromisedRole == "Key Player") and "Star" or offer.PromisedRole == "Important Player" and "Important" or offer.PromisedRole == "Role Player" and "Rotation" or "Prospect"
	candidate.Status = "Signed" candidate.SignedCardInstanceId = id candidate.SignedDay = day
	negotiation.Status = "Signed"
	local receipt = { RequestId = requestId, CandidateId = candidateId, CardInstanceId = id, Paid = totalCost, SignedDay = day }
	if requestId ~= "" then profile.ClubMode.ScoutSigningLedger[requestId] = receipt end
	return true, candidate.Name .. " signed and joined the club.", receipt
end

function Service.Public(profile: any): any
	local day = profile.ClubMode.ClubCalendar.CurrentDay
	local reports = {}
	for _, report in profile.ClubMode.ScoutingReports or {} do
		local publicReport = table.clone(report)
		publicReport.Assignment = table.clone(report.Assignment)
		publicReport.Candidates = {}
		for _, candidate in report.Candidates or {} do
			local publicCandidate = table.clone(candidate)
			publicCandidate.SigningOverall = nil
			if candidate.Negotiation then
				publicCandidate.Negotiation = table.clone(candidate.Negotiation)
				for _, key in { "Desired", "CounterOffer", "LastSubmittedOffer", "AgreedOffer" } do
					if candidate.Negotiation[key] then publicCandidate.Negotiation[key] = table.clone(candidate.Negotiation[key]) end
				end
			end
			table.insert(publicReport.Candidates, publicCandidate)
		end
		table.insert(reports, publicReport)
	end
	return { Scouts = SCOUTS, Regions = REGIONS, Durations = DURATIONS, AgeRanges = AGE_RANGE_ORDER, Positions = POSITIONS, Assignments = profile.ClubMode.ScoutAssignments, ActiveAssignments = activeAssignments(profile), Reports = reports, MaximumAssignments = 3, TransferWindow = TransferWindowService.Status(day) }
end

return Service

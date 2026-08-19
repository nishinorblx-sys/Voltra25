--!strict

local AcademyService = require(script.Parent.AcademyService)
local CardFactoryService = require(script.Parent.CardFactoryService)
local ClubModeMigration = require(script.Parent.ClubModeMigration)
local PlayerRelationshipService = require(script.Parent.PlayerRelationshipService)

local Service = {}

Service.RoleCaps = { ["Club Star"] = 1, ["Key Player"] = 3, ["Important Player"] = 5, ["Role Player"] = 7 }
Service.RoleRates = { ["Club Star"] = .85, ["Key Player"] = .72, ["Important Player"] = .58, ["Role Player"] = .38, Prospect = .18, Backup = .08 }
local ROLE_INDEX = { Backup = 1, Prospect = 2, ["Role Player"] = 3, ["Important Player"] = 4, ["Key Player"] = 5, ["Club Star"] = 6 }

local function id(card: any): string return tostring(card and (card.cardInstanceId or card.Id) or "") end
local function rating(card: any): number return math.clamp(math.floor(tonumber(card and (card.overall or card.Rating)) or 1), 1, 99) end

local function eligibleCards(profile: any): { any }
	local cards = {}
	for _, card in profile.PlayerCardInventory or {} do
		if card.location ~= "transfer_list" then table.insert(cards, card) end
	end
	return cards
end

local function academyStats(youth: any): any
	local overall = math.clamp(math.floor(tonumber(youth.Overall) or 50), 35, 74)
	local position = string.upper(tostring(youth.Position or "CM"))
	local stats = { PAC = overall + 2, SHO = overall - 2, PAS = overall, DRI = overall, DEF = overall - 2, PHY = overall - 1 }
	if position == "GK" then stats = { PAC = overall - 8, SHO = overall - 12, PAS = overall - 2, DRI = overall - 4, DEF = overall + 5, PHY = overall + 3 }
	elseif table.find({ "CB", "LB", "RB", "LWB", "RWB" }, position) then stats.DEF += 6 stats.PHY += 3 stats.SHO -= 5
	elseif table.find({ "ST", "LW", "RW", "CF" }, position) then stats.SHO += 6 stats.PAC += 3 stats.DEF -= 6 end
	for key, value in stats do stats[key] = math.clamp(math.floor(value), 25, 84) end
	return stats
end

local function academyDefinition(youth: any): any
	local youthId = tostring(youth.YouthId)
	local position = string.upper(tostring(youth.Position or "CM"))
	local overall = math.clamp(math.floor(tonumber(youth.Overall) or 50), 35, 74)
	local portraitSeed = CardFactoryService.GeneratedPortraitSeed(youthId)
	return {
		playerId = "club_" .. string.gsub(youthId, ":", "_"), basePlayerId = "academy_" .. youthId,
		displayName = tostring(youth.Name or "ACADEMY PLAYER"), shortName = tostring(youth.Name or "ACADEMY PLAYER"),
		overall = overall, potential = math.clamp(math.floor(tonumber(youth.PotentialMaximum) or overall + 20), overall, 94),
		bestPosition = position, positions = { position }, country = "Club Academy", nationality = "Club Academy",
		fictionalClub = "Voltra Academy", league = "Club Academy", rarity = "Bronze", cardType = "Base",
		portraitSeed = portraitSeed, appearance = CardFactoryService.GeneratedAppearance(portraitSeed), mainStats = academyStats(youth), academyGenerated = true,
		age = math.clamp(math.floor(tonumber(youth.Age) or 17), 15, 21), preferredFoot = "Right",
		height = (position == "GK" or position == "CB") and 188 or 180,
		bodyProfile = (position == "GK" or position == "CB") and "Tall" or "Balanced",
		archetype = tostring(youth.RecommendedFocus or "Development"),
	}
end

local function promoteYouth(profile: any, youth: any): any?
	local youthId = tostring(youth.YouthId or "")
	if youthId == "" then return nil end
	for _, ownedCard in profile.PlayerCardInventory or {} do
		if tostring(ownedCard.AcademyYouthId or "") == youthId then return nil end
	end
	local card = CardFactoryService.Create(academyDefinition(youth))
	if not card then return nil end
	card.AcademyYouthId = youthId
	card.AcademyGenerated = true
	card.Untradeable = true
	table.insert(profile.PlayerCardInventory, card)
	profile.PlayerCardMeta = type(profile.PlayerCardMeta) == "table" and profile.PlayerCardMeta or {}
	local meta = type(profile.PlayerCardMeta[id(card)]) == "table" and profile.PlayerCardMeta[id(card)] or {}
	profile.PlayerCardMeta[id(card)] = meta
	meta.AcademyEmergencyPromotion = true
	meta.AcademyYouthId = youthId
	meta.QuickSellBlocked = true
	meta.TransferBlocked = true
	return card
end

local function promoteAcademyPlayers(profile: any, count: number): number
	if count <= 0 then return 0 end
	AcademyService.Ensure(profile)
	local promotedYouth = {}
	for _, card in profile.PlayerCardInventory or {} do
		if card.AcademyYouthId then promotedYouth[tostring(card.AcademyYouthId)] = true end
	end
	local promoted = 0
	local intake = table.clone(profile.ClubMode.AcademyRoster or {})
	for _, youth in intake do
		local youthId = tostring(youth.YouthId or "")
		if promoted >= count then break end
		if youthId ~= "" and youth.Promoted ~= true and not promotedYouth[youthId] then
			local card = promoteYouth(profile, youth)
			if card then
				AcademyService.Remove(profile, youthId)
				promotedYouth[youthId] = true
				promoted += 1
			end
		end
	end
	if promoted > 0 then ClubModeMigration.Normalize(profile) end
	return promoted
end

function Service.CallUpAcademyPlayer(profile: any, youthId: string): (boolean, string, any?)
	AcademyService.Ensure(profile)
	local youth = nil
	for _, candidate in profile.ClubMode.AcademyRoster or {} do if tostring(candidate.YouthId or "") == youthId then youth = candidate break end end
	if not youth then return false, "That academy player is no longer available." end
	local card = promoteYouth(profile, youth)
	if not card then return false, "The academy call-up could not be completed." end
	AcademyService.Remove(profile, youthId)
	ClubModeMigration.Normalize(profile)
	return true, tostring(youth.Name or "Academy player") .. " has joined the first-team player pool.", { CardInstanceId = id(card) }
end

local function owned(profile: any, cardId: string): boolean
	for _, card in profile.PlayerCardInventory or {} do if id(card) == cardId then return true end end
	return false
end

function Service.AutoRegister(profile: any): (boolean, string, any?)
	local state = profile.ClubMode.OfficialSquad
	if #state.Registered == 22 then state.RegistrationComplete = true return true, "Official first team is registered." end
	local cards = eligibleCards(profile)
	local promoted = promoteAcademyPlayers(profile, math.max(0, 22 - #cards))
	cards = eligibleCards(profile)
	table.sort(cards, function(a, b) if rating(a) ~= rating(b) then return rating(a) > rating(b) end return id(a) < id(b) end)
	state.Registered = {}
	for index = 1, math.min(22, #cards) do table.insert(state.Registered, id(cards[index])) end
	state.RosterRevision = (tonumber(state.RosterRevision) or 0) + 1
	if tostring(state.CaptainId or "") ~= "" and not table.find(state.Registered, state.CaptainId) then state.CaptainId = "" end
	state.RegistrationComplete = #state.Registered == 22
	if state.RegistrationComplete then
		return true, promoted > 0 and tostring(promoted) .. " academy players signed. Your official 22 is registered." or "Best available 22 registered."
	end
	local shortfall = 22 - #state.Registered
	return false, tostring(#state.Registered) .. "/22 players available. Open Player Packs in the Store to sign " .. tostring(shortfall) .. " more.", { Navigate = "Store", Shortfall = shortfall }
end

function Service.Register(profile: any, ids: any): (boolean, string)
	if profile.ClubMode.OfficialSquad.RegistrationWindowOpen ~= true then return false, "The registration window is closed." end
	if type(ids) ~= "table" or #ids ~= 22 then return false, "Select exactly 22 owned players." end
	local seen = {}
	for _, cardId in ids do
		cardId = tostring(cardId)
		if seen[cardId] or not owned(profile, cardId) then return false, "Registration contains a duplicate or unowned card." end
		seen[cardId] = true
	end
	profile.ClubMode.OfficialSquad.Registered = table.clone(ids)
	if tostring(profile.ClubMode.OfficialSquad.CaptainId or "") ~= "" and not table.find(profile.ClubMode.OfficialSquad.Registered, profile.ClubMode.OfficialSquad.CaptainId) then profile.ClubMode.OfficialSquad.CaptainId = "" end
	profile.ClubMode.OfficialSquad.RegistrationComplete = true
	return true, "Official 22 registered."
end

function Service.SetRole(profile: any, cardId: string, role: string): (boolean, string)
	if not table.find(profile.ClubMode.OfficialSquad.Registered, cardId) then return false, "Only registered first-team players can receive a squad role." end
	if not Service.RoleRates[role] then return false, "Choose a valid squad role." end
	local promises = profile.ClubMode.RolePromises
	local promise = promises[cardId]
	local cap = Service.RoleCaps[role]
	if cap and promise.Role ~= role then
		local count = 0
		for idValue, promise in promises do if idValue ~= cardId and promise.Role == role and table.find(profile.ClubMode.OfficialSquad.Registered, idValue) then count += 1 end end
		if count >= cap then return false, role .. " is at its maximum. Downgrade another player first." end
	end
	promise.Role = role
	promise.ExpectedStartRate = Service.RoleRates[role]
	promise.RoleMoodModifier = math.clamp(((ROLE_INDEX[role] or 1) - (ROLE_INDEX[tostring(promise.ExpectedRole or role)] or 1)) * 15, -45, 30)
	promise.Warning = false
	promise.Broken = false
	local state = profile.ClubMode.OfficialSquad
	state.RoleAssignments = type(state.RoleAssignments) == "table" and state.RoleAssignments or {}
	state.RoleAssignments[cardId] = role
	return true, role .. " promise assigned."
end

function Service.SetCaptain(profile: any, cardId: string): (boolean, string)
	local state = profile.ClubMode.OfficialSquad
	if not table.find(state.Registered, cardId) then return false, "Choose a player from the registered official squad." end
	state.CaptainId = cardId
	return true, "First-team captain selected."
end

function Service.UpdatePromises(profile: any)
	for _, cardId in profile.ClubMode.OfficialSquad.Registered do
		local promise = profile.ClubMode.RolePromises[cardId]
		local relationship = profile.ClubMode.PlayerRelationships[cardId]
		if promise and relationship and relationship.Appearances >= 3 then
			local rate = relationship.Starts / math.max(1, relationship.Appearances)
			promise.Warning = rate < promise.ExpectedStartRate + .1 and rate >= promise.ExpectedStartRate - .1
			promise.Broken = rate < promise.ExpectedStartRate - .1
		end
	end
end

function Service.Public(profile: any): any
	local state = profile.ClubMode.OfficialSquad
	AcademyService.Ensure(profile)
	for _, card in profile.PlayerCardInventory or {} do
		if card.AcademyGenerated == true or card.AcademyYouthId ~= nil then
			card.AcademyGenerated = true
			CardFactoryService.Hydrate(card)
		end
	end
	local reconciled, seen = {}, {}
	for _, registeredId in state.Registered or {} do
		registeredId = tostring(registeredId)
		if registeredId ~= "" and not seen[registeredId] and owned(profile, registeredId) then seen[registeredId] = true table.insert(reconciled, registeredId) end
	end
	if #reconciled ~= #(state.Registered or {}) then state.Registered = reconciled state.RegistrationComplete = #reconciled == 22 state.RosterRevision = (tonumber(state.RosterRevision) or 0) + 1 end
	local captainId = table.find(state.Registered or {}, state.CaptainId) and state.CaptainId or ""
	local lookup = {}
	for _, card in profile.PlayerCardInventory or {} do lookup[id(card)] = card end
	local players = {}
	for _, cardId in state.Registered do
		local card = lookup[cardId]
		if card then
			local mood = PlayerRelationshipService.Public(profile, cardId).Mood
			local relationship = profile.ClubMode.PlayerRelationships[cardId]
			local contract = profile.ClubMode.PlayerContracts[cardId]
			local promise = profile.ClubMode.RolePromises[cardId]
			local meta = profile.PlayerCardMeta[cardId] or {}
			table.insert(players, { CardInstanceId = cardId, Name = card.Name or card.displayName or "PLAYER", Position = card.Position or card.bestPosition or "--", Overall = rating(card), Rarity = card.Rarity or "Common", PortraitSeed = card.portraitSeed, Appearance = card.appearance, Mood = mood, Relationship = relationship, Contract = contract, Promise = promise, Agent = profile.ClubMode.AgentProfiles[cardId], Fitness = meta.ClubManagement and meta.ClubManagement.Fitness or 100, Sharpness = meta.ClubManagement and meta.ClubManagement.Sharpness or 72, Form = meta.ClubManagement and meta.ClubManagement.Form or "Average", BoosterState = meta.IndividualBoosters, UnreadMessage = relationship and relationship.UrgentPending == true, IsCaptain = captainId == cardId })
		end
	end
	local eligibleCount = #eligibleCards(profile)
	local academyAvailable = 0
	local promotedYouth = {}
	for _, card in profile.PlayerCardInventory or {} do if card.AcademyYouthId then promotedYouth[tostring(card.AcademyYouthId)] = true end end
	for _, youth in profile.ClubMode.AcademyRoster or {} do
		local youthId = tostring(youth.YouthId or "")
		if youthId ~= "" and youth.Promoted ~= true and not promotedYouth[youthId] then academyAvailable += 1 end
	end
	local needed = math.max(0, 22 - eligibleCount)
	local roleAssignmentCount = 0
	local roleAssignments = type(state.RoleAssignments) == "table" and state.RoleAssignments or {}
	for cardId in roleAssignments do if table.find(state.Registered, cardId) then roleAssignmentCount += 1 end end
	return {
		Players = players, Count = #players, Required = 22, RegistrationComplete = #players == 22,
		CaptainId = captainId, RegistrationWindowOpen = state.RegistrationWindowOpen, IncomingTransfers = state.IncomingTransfers,
		OwnedPlayerCount = eligibleCount, AcademyAvailable = academyAvailable, NeededFor22 = needed,
		CanCompleteWithAcademy = needed > 0 and academyAvailable >= needed, RequiresPack = needed > academyAvailable,
		RoleAssignmentCount = roleAssignmentCount, RoleAssignmentRequired = 3, RosterRevision = tonumber(state.RosterRevision) or 0,
	}
end

return Service

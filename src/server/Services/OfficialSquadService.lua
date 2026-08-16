--!strict

local Service = {}

Service.RoleCaps = { ["Club Star"] = 1, ["Key Player"] = 3, ["Important Player"] = 5, ["Role Player"] = 7 }
Service.RoleRates = { ["Club Star"] = .85, ["Key Player"] = .72, ["Important Player"] = .58, ["Role Player"] = .38, Prospect = .18, Backup = .08 }

local function id(card: any): string return tostring(card and (card.cardInstanceId or card.Id) or "") end
local function rating(card: any): number return math.clamp(math.floor(tonumber(card and (card.overall or card.Rating)) or 1), 1, 99) end

local function owned(profile: any, cardId: string): boolean
	for _, card in profile.PlayerCardInventory or {} do if id(card) == cardId then return true end end
	return false
end

function Service.AutoRegister(profile: any): (boolean, string)
	local state = profile.ClubMode.OfficialSquad
	if #state.Registered == 22 then state.RegistrationComplete = true return true, "Official first team is registered." end
	local cards = {}
	for _, card in profile.PlayerCardInventory or {} do if card.location ~= "transfer_list" then table.insert(cards, card) end end
	table.sort(cards, function(a, b) if rating(a) ~= rating(b) then return rating(a) > rating(b) end return id(a) < id(b) end)
	state.Registered = {}
	for index = 1, math.min(22, #cards) do table.insert(state.Registered, id(cards[index])) end
	state.RegistrationComplete = #state.Registered == 22
	return state.RegistrationComplete, state.RegistrationComplete and "Best available 22 registered." or tostring(#state.Registered) .. "/22 players available. Acquire more players before registration closes."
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
	profile.ClubMode.OfficialSquad.RegistrationComplete = true
	return true, "Official 22 registered."
end

function Service.SetRole(profile: any, cardId: string, role: string): (boolean, string)
	if not table.find(profile.ClubMode.OfficialSquad.Registered, cardId) then return false, "Only registered first-team players can receive a squad role." end
	if not Service.RoleRates[role] then return false, "Choose a valid squad role." end
	local promises = profile.ClubMode.RolePromises
	local cap = Service.RoleCaps[role]
	if cap then
		local count = 0
		for idValue, promise in promises do if idValue ~= cardId and promise.Role == role and table.find(profile.ClubMode.OfficialSquad.Registered, idValue) then count += 1 end end
		if count >= cap then return false, role .. " is at its maximum. Downgrade another player first." end
	end
	local promise = promises[cardId]
	promise.Role = role
	promise.ExpectedStartRate = Service.RoleRates[role]
	promise.Warning = false
	promise.Broken = false
	return true, role .. " promise assigned."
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
	local lookup = {}
	for _, card in profile.PlayerCardInventory or {} do lookup[id(card)] = card end
	local players = {}
	for _, cardId in state.Registered do
		local card = lookup[cardId]
		if card then
			local mood = profile.ClubMode.PlayerMood[cardId]
			local relationship = profile.ClubMode.PlayerRelationships[cardId]
			local contract = profile.ClubMode.PlayerContracts[cardId]
			local promise = profile.ClubMode.RolePromises[cardId]
			local meta = profile.PlayerCardMeta[cardId] or {}
			table.insert(players, { CardInstanceId = cardId, Name = card.Name or card.displayName or "PLAYER", Position = card.Position or card.bestPosition or "--", Overall = rating(card), Rarity = card.Rarity or "Common", PortraitSeed = card.portraitSeed, Appearance = card.appearance, Mood = mood, Relationship = relationship, Contract = contract, Promise = promise, Agent = profile.ClubMode.AgentProfiles[cardId], Fitness = meta.ClubManagement and meta.ClubManagement.Fitness or 100, Sharpness = meta.ClubManagement and meta.ClubManagement.Sharpness or 72, Form = meta.ClubManagement and meta.ClubManagement.Form or "Average", BoosterState = meta.IndividualBoosters, UnreadMessage = relationship and relationship.UrgentPending == true })
		end
	end
	return { Players = players, Count = #players, Required = 22, RegistrationComplete = #players == 22, CaptainId = state.CaptainId, RegistrationWindowOpen = state.RegistrationWindowOpen, IncomingTransfers = state.IncomingTransfers }
end

return Service

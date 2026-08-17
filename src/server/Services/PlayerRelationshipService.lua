--!strict

local Service = {}

local ROLE_INDEX = { Backup = 1, Prospect = 2, ["Role Player"] = 3, ["Important Player"] = 4, ["Key Player"] = 5, ["Club Star"] = 6 }

local function roleMood(profile: any, cardId: string): (number, string?)
	local promise = profile.ClubMode.RolePromises[cardId]
	if type(promise) ~= "table" then return 0, nil end
	local assigned = tostring(promise.Role or "Backup")
	local expected = tostring(promise.ExpectedRole or assigned)
	local modifier = math.clamp(((ROLE_INDEX[assigned] or 1) - (ROLE_INDEX[expected] or 1)) * 15, -45, 30)
	promise.RoleMoodModifier = modifier
	if modifier < 0 then return modifier, "Expects " .. expected .. "; currently promised " .. assigned .. "." end
	if modifier > 0 then return modifier, "Role promise exceeds the player's current squad standing." end
	return modifier, nil
end

local TOPICS = {
	praise_form = { Manager = "Your recent form has lifted the team.", Positive = 12, Trust = 8 }, encourage = { Manager = "Keep working. Your opportunity is coming.", Positive = 7, Trust = 5 },
	challenge = { Manager = "I need a stronger response from you.", Positive = -4, Trust = 1 }, promise_minutes = { Manager = "I will give you meaningful minutes.", Positive = 8, Trust = 4 },
	explain_rotation = { Manager = "Rotation is part of the plan, not a punishment.", Positive = 4, Trust = 6 }, discuss_role = { Manager = "Let us be clear about your role.", Positive = 2, Trust = 4 },
	discuss_contract = { Manager = "I want to discuss your future here.", Positive = 5, Trust = 5 }, congratulate_development = { Manager = "Your development has been excellent.", Positive = 10, Trust = 7 },
	warn_conduct = { Manager = "Your conduct must improve.", Positive = -8, Trust = -3 }, apologize = { Manager = "I got that decision wrong. I am sorry.", Positive = 14, Trust = 12 },
	reassure_injury = { Manager = "Take your time. The club is behind you.", Positive = 11, Trust = 9 }, mentorship_request = { Manager = "I want you to help guide a younger teammate.", Positive = 6, Trust = 6 },
	transfer_request_response = { Manager = "We will review your future honestly.", Positive = 1, Trust = 5 },
}

function Service.Mood(score: number): any
	score = math.clamp(math.floor(tonumber(score) or 0), -100, 100)
	if score >= 60 then return { State = "Inspired", Emoji = "🤩", Modifier = 2, Score = score }
	elseif score >= 20 then return { State = "Happy", Emoji = "🙂", Modifier = 1, Score = score }
	elseif score > -20 then return { State = "Stable", Emoji = "😐", Modifier = 0, Score = score }
	elseif score > -60 then return { State = "Unhappy", Emoji = "😟", Modifier = -1, Score = score }
	else return { State = "Furious", Emoji = "😡", Modifier = -2, Score = score } end
end

function Service.ChangeMood(profile: any, cardId: string, amount: number, reason: string)
	local mood = profile.ClubMode.PlayerMood[cardId]
	if not mood then return end
	mood.Score = math.clamp(math.floor((tonumber(mood.Score) or 0) + amount), -100, 100)
	mood.LastReason = string.sub(reason, 1, 120)
	mood.UpdatedDay = profile.ClubMode.ClubCalendar.CurrentDay
end

function Service.Converse(profile: any, cardId: string, topicId: string, initiatedByPlayer: boolean?): (boolean, string, any?)
	local topic = TOPICS[topicId]
	local relationship = profile.ClubMode.PlayerRelationships[cardId]
	if not topic or not relationship then return false, "Choose a valid player and conversation topic.", nil end
	local week = math.floor((profile.ClubMode.ClubCalendar.CurrentDay - 1) / 7) + 1
	if relationship.SessionWeek ~= week then relationship.SessionWeek = week relationship.ManagerSessionsThisWeek = 0 end
	if not initiatedByPlayer and relationship.ManagerSessionsThisWeek >= 2 then return false, "You have already initiated two conversations with this player this week.", nil end
	if initiatedByPlayer and relationship.UrgentPending ~= true then return false, "There is no urgent player message waiting.", nil end
	if not initiatedByPlayer then relationship.ManagerSessionsThisWeek += 1 else relationship.UrgentPending = false end
	local mood = profile.ClubMode.PlayerMood[cardId]
	local personality = profile.ClubMode.AgentProfiles[cardId] and profile.ClubMode.AgentProfiles[cardId].Archetype or "Cooperative Professional"
	local reaction = topic.Positive + (relationship.ManagerTrust >= 65 and 3 or relationship.ManagerTrust < 35 and -3 or 0)
	if topicId == "challenge" and mood.Score < -25 then reaction -= 5 end
	Service.ChangeMood(profile, cardId, reaction, "Conversation: " .. topicId)
	relationship.ManagerTrust = math.clamp(relationship.ManagerTrust + topic.Trust, 0, 100)
	relationship.LastConversationDay = profile.ClubMode.ClubCalendar.CurrentDay
	local response = reaction >= 9 and "I appreciate that, boss. I will repay your trust." or reaction >= 2 and "Understood. I know what you expect from me." or "I hear you, but I need to see actions as well."
	if personality == "Hard Negotiator" and topicId == "discuss_contract" then response = "My agent will want a serious proposal before I commit." end
	local history = profile.ClubMode.ConversationHistory[cardId]
	local entry = { Id = tostring(profile.ClubMode.ClubCalendar.CurrentDay) .. ":" .. tostring(#history + 1), Day = profile.ClubMode.ClubCalendar.CurrentDay, Topic = topicId, Manager = topic.Manager, Player = response, InitiatedByPlayer = initiatedByPlayer == true, MoodDelta = reaction }
	table.insert(history, entry)
	while #history > 30 do table.remove(history, 1) end
	return true, "Conversation completed.", entry
end

function Service.DailyDrift(profile: any)
	for cardId, mood in profile.ClubMode.PlayerMood do
		if mood.Score > 0 then Service.ChangeMood(profile, cardId, -1, "Daily emotional balance") elseif mood.Score < 0 then Service.ChangeMood(profile, cardId, 1, "Daily emotional balance") end
	end
end

function Service.Public(profile: any, cardId: string): any
	local mood = profile.ClubMode.PlayerMood[cardId]
	local roleModifier, roleReason = roleMood(profile, cardId)
	local emotionalScore = tonumber(mood and mood.Score) or 0
	return { Mood = Service.Mood(emotionalScore + roleModifier), MoodReason = roleReason or mood and mood.LastReason, EmotionalScore = emotionalScore, RoleMoodModifier = roleModifier, Relationship = profile.ClubMode.PlayerRelationships[cardId], History = profile.ClubMode.ConversationHistory[cardId] or {}, Topics = TOPICS }
end

return Service

--!strict

local Service = {}

local COACHES = {
	{ CoachId = "finishing_varga", Name = "MILA VARGA", Nationality = "HUNGARY", Rating = 78, Specialisation = "Finishing", Capacity = 6, DevelopmentStyle = "Technical repetition", Personality = "Demanding", Cost = 36, PositiveTrait = "Elite shot detail", Limitation = "High fatigue", ContractLength = 1, TacticalCompatibility = "Direct" },
	{ CoachId = "passing_santos", Name = "RAFA SANTOS", Nationality = "PORTUGAL", Rating = 81, Specialisation = "Passing", Capacity = 7, DevelopmentStyle = "Pattern play", Personality = "Collaborative", Cost = 42, PositiveTrait = "Combination play", Limitation = "Lower physical gain", ContractLength = 1, TacticalCompatibility = "Possession" },
	{ CoachId = "defending_okafor", Name = "ADA OKAFOR", Nationality = "NIGERIA", Rating = 80, Specialisation = "Defending", Capacity = 7, DevelopmentStyle = "Unit coaching", Personality = "Structured", Cost = 40, PositiveTrait = "Defensive awareness", Limitation = "Slow adaptation", ContractLength = 1, TacticalCompatibility = "Balanced" },
	{ CoachId = "recovery_ito", Name = "REN ITO", Nationality = "JAPAN", Rating = 76, Specialisation = "Recovery", Capacity = 10, DevelopmentStyle = "Load management", Personality = "Calm", Cost = 30, PositiveTrait = "Fitness protection", Limitation = "No technical gain", ContractLength = 1, TacticalCompatibility = "Any" },
	{ CoachId = "goalkeeping_rossi", Name = "LUCA ROSSI", Nationality = "ITALY", Rating = 79, Specialisation = "Goalkeeping", Capacity = 3, DevelopmentStyle = "Reaction training", Personality = "Focused", Cost = 34, PositiveTrait = "Keeper growth", Limitation = "Keeper only", ContractLength = 1, TacticalCompatibility = "Any" },
	{ CoachId = "mentality_morgan", Name = "JAY MORGAN", Nationality = "ENGLAND", Rating = 77, Specialisation = "Mentality and Chemistry", Capacity = 11, DevelopmentStyle = "Team culture", Personality = "Inspirational", Cost = 33, PositiveTrait = "Mood improvement", Limitation = "Small stat gain", ContractLength = 1, TacticalCompatibility = "Any" },
}

function Service.Hire(profile: any, coachId: string, requestId: string): (boolean, string)
	profile.ClubMode.CoachTransactionLedger = type(profile.ClubMode.CoachTransactionLedger) == "table" and profile.ClubMode.CoachTransactionLedger or {}
	if profile.ClubMode.CoachTransactionLedger[requestId] then return true, "Coach hiring already processed." end
	if #profile.ClubMode.CoachingStaff >= 4 then return false, "The first team may employ up to four coaches." end
	local definition
	for _, coach in COACHES do if coach.CoachId == coachId then definition = coach break end end
	if not definition then return false, "Choose a valid coach." end
	for _, coach in profile.ClubMode.CoachingStaff do if coach.CoachId == coachId then return false, "This coach is already employed." end end
	if profile.ClubMode.TrainingCredits < definition.Cost then return false, "Not enough Training Credits." end
	profile.ClubMode.TrainingCredits -= definition.Cost
	table.insert(profile.ClubMode.CoachingStaff, table.clone(definition))
	profile.ClubMode.CoachTransactionLedger[requestId] = { CoachId = coachId, Cost = definition.Cost }
	return true, definition.Name .. " joined the coaching staff."
end

function Service.Schedule(profile: any, payload: any): (boolean, string)
	local coach
	for _, item in profile.ClubMode.CoachingStaff do if item.CoachId == payload.CoachId then coach = item break end end
	if not coach then return false, "Hire the selected coach first." end
	local players = type(payload.PlayerIds) == "table" and payload.PlayerIds or {}
	if #players == 0 or #players > coach.Capacity then return false, "The training group exceeds this coach's capacity." end
	local intensity = table.find({ "Light", "Normal", "High" }, payload.Intensity) and payload.Intensity or "Normal"
	local day = profile.ClubMode.ClubCalendar.CurrentDay + 1
	profile.ClubMode.TrainingSchedule[tostring(day)] = { Day = day, CoachId = coach.CoachId, Focus = coach.Specialisation, Intensity = intensity, PlayerIds = table.clone(players), Processed = false }
	return true, "Training session scheduled."
end

function Service.ProcessDay(profile: any, day: number)
	local session = profile.ClubMode.TrainingSchedule[tostring(day)]
	if not session or profile.ClubMode.TrainingProcessingLedger[tostring(day)] then return end
	local sharpness = session.Intensity == "High" and 9 or session.Intensity == "Light" and 3 or 6
	local fitness = session.Intensity == "High" and -10 or session.Intensity == "Light" and -2 or -6
	for _, cardId in session.PlayerIds do
		local meta = profile.PlayerCardMeta[cardId]
		if meta and meta.ClubManagement then meta.ClubManagement.Sharpness = math.clamp(meta.ClubManagement.Sharpness + sharpness, 0, 100) meta.ClubManagement.Fitness = math.clamp(meta.ClubManagement.Fitness + fitness, 0, 100) end
	end
	session.Processed = true
	profile.ClubMode.TrainingProcessingLedger[tostring(day)] = true
end

function Service.Public(profile: any): any return { TrainingCredits = profile.ClubMode.TrainingCredits, Shortlist = COACHES, Staff = profile.ClubMode.CoachingStaff, Schedule = profile.ClubMode.TrainingSchedule } end

return Service

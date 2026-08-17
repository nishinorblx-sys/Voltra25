--!strict

local HttpService = game:GetService("HttpService")
local Service = {}

local NAMES = {
	{"MILA VARGA","HUNGARY"},{"RAFA SANTOS","PORTUGAL"},{"ADA OKAFOR","NIGERIA"},{"REN ITO","JAPAN"},{"LUCA ROSSI","ITALY"},{"JAY MORGAN","ENGLAND"},
	{"INES MARTIN","SPAIN"},{"MALIK DIALLO","SENEGAL"},{"SOFIA KOSTA","GREECE"},{"NOAH WEBER","GERMANY"},{"LENA DUPONT","FRANCE"},{"DAVI COSTA","BRAZIL"},
	{"AMARA MENSAH","GHANA"},{"ELIAS BERG","SWEDEN"},{"MAYA CHEN","CANADA"},{"TOMAS NOVAK","CZECHIA"},{"NORA VAN DIJK","NETHERLANDS"},{"SAMIR HADDAD","MOROCCO"},
	{"KEIRA O'NEILL","IRELAND"},{"MATEO SILVA","URUGUAY"},{"ZARA KHAN","PAKISTAN"},{"IVAN PETROV","BULGARIA"},{"ANA TORRES","MEXICO"},{"LEO KIM","SOUTH KOREA"},
	{"FREYA LARSEN","DENMARK"},{"OMAR FAROUK","EGYPT"},{"MIA JOHNSON","UNITED STATES"},{"TIAGO ALVES","CAPE VERDE"},{"ELENA POPOV","ROMANIA"},{"KOFI BOATENG","IVORY COAST"},
}
local SPECIALISATIONS = {"Finishing","Passing","Defending","Recovery","Goalkeeping","Mentality and Chemistry","Pace","Dribbling","Physical","Tactical"}
local STYLES = {"Technical repetition","Pattern play","Unit coaching","Load management","Reaction training","Team culture","Explosive mechanics","Pressure circuits","Power development","Video-led rehearsal"}
local TRAITS = {"Elite detail","Combination play","Defensive awareness","Fitness protection","Keeper growth","Mood improvement","Acceleration gains","Close control","Strength gains","Tactical clarity"}
local LIMITS = {"Higher fatigue","Lower physical gain","Slower attacking gain","No technical gain","Goalkeepers only","Small stat gain","Higher workload","Small groups preferred","Recovery required","Longer sessions"}
local LEGACY_IDS = {"finishing_varga","passing_santos","defending_okafor","recovery_ito","goalkeeping_rossi","mentality_morgan"}
local SKIN_TONES = {"Brown","DeepBrown","Ebony","Fair","Golden","LightWarm","MediumBrown","OliveLight","Sand","Tan","WarmTan"}
local HAIR_STYLES = {"BuzzCut","CurlyShort","Fade","SidePart","ShortMessy","Afro","Braids","CrewCut","SlickBack","WavyShort"}
local HAIR_COLORS = {"Black","DarkBrown","Brown","Black","LightBrown","Red"}
local FACE_SHAPES = {"Oval","Square","Wide","Narrow"}
local EYE_TYPES = {"Focused","Calm","Narrow","Bright"}
local EYEBROW_TYPES = {"Straight","Serious","Angled","Thick"}
local NOSE_TYPES = {"Straight","Rounded","Wide","Small"}
local FACIAL_HAIR = {"None","None","ShortBeard","Mustache","Goatee"}
local CARD_POSES = {"CalmPortrait","ThreeQuarterBust","ArmsFolded","FrontBust","PowerStance"}

local function coachAppearance(index: number, stars: number): any
	local hairColor = HAIR_COLORS[(index - 1) % #HAIR_COLORS + 1]
	return {
		skinTone = SKIN_TONES[(index * 3 - 1) % #SKIN_TONES + 1],
		faceShape = FACE_SHAPES[(index - 1) % #FACE_SHAPES + 1],
		eyeType = EYE_TYPES[(index * 2 - 1) % #EYE_TYPES + 1],
		eyebrowType = EYEBROW_TYPES[(index * 3 - 1) % #EYEBROW_TYPES + 1],
		noseType = NOSE_TYPES[(index * 5 - 1) % #NOSE_TYPES + 1],
		mouthType = index % 3 == 0 and "Confident" or "Focused",
		hairStyle = HAIR_STYLES[(index * 2 - 1) % #HAIR_STYLES + 1],
		hairColor = hairColor,
		facialHair = FACIAL_HAIR[(index - 1) % #FACIAL_HAIR + 1],
		facialHairColor = hairColor,
		bodyBuild = stars >= 4 and "Athletic" or "Balanced",
		heightClass = "Average",
		portraitExpression = "Focused",
		specialPortrait = stars == 5,
		accessoryType = "None",
		accessoryColor = "Black",
		avatarVersion = "R6",
		cardPose = CARD_POSES[stars],
		celebrationStyle = "Calm",
		walkStyle = "Balanced",
	}
end

local COACHES = {}
for index, identity in NAMES do
	local specialIndex = (index - 1) % #SPECIALISATIONS + 1
	local stars = math.clamp(math.floor((index - 1) / 6) + 1, 1, 5)
	local rating = 61 + stars * 6 + (index * 3) % 6
	table.insert(COACHES, {CoachId = LEGACY_IDS[index] or string.lower((identity[1] :: string):gsub("[^%w]+", "_")), Name = identity[1], Nationality = identity[2], Rating = rating, StarRating = stars, Specialisation = SPECIALISATIONS[specialIndex], Capacity = 3 + stars * 2, DevelopmentStyle = STYLES[specialIndex], Personality = ({"CALM","DEMANDING","COLLABORATIVE","ANALYTICAL","INSPIRATIONAL"})[stars], Cost = 12 + stars * 12 + (index % 4) * 2, FinanceCost = 1800 + stars * 2600 + index * 125, PositiveTrait = TRAITS[specialIndex], Limitation = LIMITS[specialIndex], ContractLength = 1, TacticalCompatibility = specialIndex == 2 and "Possession" or specialIndex == 1 and "Direct" or "Any", PortraitSeed = 8800 + index * 97, Face = coachAppearance(index, stars)})
end

local function cardId(card: any): string return tostring(card and (card.cardInstanceId or card.Id) or "") end
local function findCoach(list: any, coachId: string): any? for _, coach in list or {} do if tostring(coach.CoachId) == coachId then return coach end end return nil end
local function findCard(profile: any, targetId: string): any? for _, card in profile.PlayerCardInventory or {} do if cardId(card) == targetId then return card end end return nil end
local function finance(profile: any): any
	profile.CampaignProgress = type(profile.CampaignProgress) == "table" and profile.CampaignProgress or {}
	profile.CampaignProgress.Management = type(profile.CampaignProgress.Management) == "table" and profile.CampaignProgress.Management or {}
	local management = profile.CampaignProgress.Management
	management.Finance = type(management.Finance) == "table" and management.Finance or {}
	return management.Finance
end

local function complete(profile: any, session: any)
	if session.Processed == true then return end
	local groupSize = math.max(1, #(session.PlayerIds or {}))
	local efficiency = math.clamp(tonumber(session.Efficiency) or 1, .18, 1.25)
	local intensity = tostring(session.Intensity or "Normal")
	local sharpnessBase = intensity == "High" and 9 or intensity == "Light" and 3 or 6
	local fitnessBase = intensity == "High" and -12 or intensity == "Light" and -3 or -7
	local statGain = math.max(1, math.floor(efficiency * ((tonumber(session.DurationHours) or 4) >= 8 and 2 or 1) + .25))
	local results = {}
	for _, targetId in session.PlayerIds or {} do
		local card = findCard(profile, tostring(targetId))
		local meta = profile.PlayerCardMeta and profile.PlayerCardMeta[tostring(targetId)]
		if card and meta then
			meta.ClubManagement = type(meta.ClubManagement) == "table" and meta.ClubManagement or {Fitness = 100, Sharpness = 72, Morale = 78, Form = "Average"}
			local club = meta.ClubManagement
			local beforeFitness, beforeSharpness = tonumber(club.Fitness) or 100, tonumber(club.Sharpness) or 72
			local recovery = tostring(session.Focus) == "Recovery"
			club.Sharpness = math.clamp(beforeSharpness + (recovery and 1 or math.max(1, math.floor(sharpnessBase * efficiency))), 0, 100)
			club.Fitness = math.clamp(beforeFitness + (recovery and math.max(8, math.floor(18 * efficiency)) or fitnessBase), 0, 100)
			club.TrainingGrowth = (tonumber(club.TrainingGrowth) or 0) + (recovery and 0 or statGain)
			local improvedStat = tostring(session.Focus or "General")
			if not recovery then
				card.mainStats = type(card.mainStats) == "table" and card.mainStats or {}
				local statKey = ({Finishing="SHO",Passing="PAS",Defending="DEF",Goalkeeping="DEF",Pace="PAC",Dribbling="DRI",Physical="PHY",Tactical="PAS"})[improvedStat] or "PHY"
				card.mainStats[statKey] = math.clamp(math.floor(tonumber(card.mainStats[statKey]) or tonumber(card.overall or card.Rating) or 60) + statGain, 1, 99)
				improvedStat = statKey
			end
			table.insert(results, {CardInstanceId = tostring(targetId), Name = tostring(card.Name or card.displayName or "PLAYER"), Stat = improvedStat, Gain = recovery and 0 or statGain, FitnessBefore = beforeFitness, FitnessAfter = club.Fitness, SharpnessBefore = beforeSharpness, SharpnessAfter = club.Sharpness})
		end
	end
	session.Processed = true session.Progress = 1 session.CompletedAt = os.time() session.Results = results
	profile.ClubMode.TrainingResults = type(profile.ClubMode.TrainingResults) == "table" and profile.ClubMode.TrainingResults or {}
	table.insert(profile.ClubMode.TrainingResults, 1, {SessionId = session.SessionId, CoachId = session.CoachId, Focus = session.Focus, Efficiency = efficiency, PlayerCount = groupSize, Results = results, CompletedAt = session.CompletedAt})
	while #profile.ClubMode.TrainingResults > 12 do table.remove(profile.ClubMode.TrainingResults) end
end

function Service.Hire(profile: any, coachId: string, requestId: string, paymentMethod: string?): (boolean, string)
	profile.ClubMode.CoachTransactionLedger = type(profile.ClubMode.CoachTransactionLedger) == "table" and profile.ClubMode.CoachTransactionLedger or {}
	if requestId ~= "" and profile.ClubMode.CoachTransactionLedger[requestId] then return true, "Coach hiring already processed." end
	if #profile.ClubMode.CoachingStaff >= 6 then return false, "The first team may employ up to six coaches." end
	local definition = findCoach(COACHES, coachId)
	if not definition then return false, "Choose a valid coach." end
	if findCoach(profile.ClubMode.CoachingStaff, coachId) then return false, "This coach is already employed." end
	local method = paymentMethod == "Finance" and "Finance" or "TrainingCredits"
	local cost = method == "Finance" and definition.FinanceCost or definition.Cost
	if method == "Finance" then
		if not profile.Currency or (tonumber(profile.Currency.Coins) or 0) < cost then return false, "The club cannot afford this coach." end
		profile.Currency.Coins -= cost local ledger = finance(profile) ledger.CoachSpend = (tonumber(ledger.CoachSpend) or 0) + cost
	else
		if (tonumber(profile.ClubMode.TrainingCredits) or 0) < cost then return false, "Not enough Training Credits." end
		profile.ClubMode.TrainingCredits -= cost
	end
	table.insert(profile.ClubMode.CoachingStaff, table.clone(definition))
	if requestId ~= "" then profile.ClubMode.CoachTransactionLedger[requestId] = {CoachId = coachId, Cost = cost, PaymentMethod = method} end
	return true, definition.Name .. " joined the coaching staff."
end

function Service.Schedule(profile: any, payload: any): (boolean, string)
	local coach = findCoach(profile.ClubMode.CoachingStaff, tostring(payload.CoachId or ""))
	if not coach then return false, "Hire the selected coach first." end
	local players, seen = {}, {}
	for _, targetId in type(payload.PlayerIds) == "table" and payload.PlayerIds or {} do targetId = tostring(targetId) if targetId ~= "" and not seen[targetId] and findCard(profile, targetId) then seen[targetId] = true table.insert(players, targetId) end end
	if #players == 0 then return false, "Choose at least one owned player for training." end
	local intensity = table.find({"Light","Normal","High"}, payload.Intensity) and payload.Intensity or "Normal"
	local duration = math.clamp(math.floor(tonumber(payload.DurationHours) or 4), 1, 24)
	local now = os.time()
	local efficiency = math.clamp((tonumber(coach.Rating) or 70) / 85 * math.min(1, (tonumber(coach.Capacity) or 5) / #players), .18, 1.2)
	local day = profile.ClubMode.ClubCalendar.CurrentDay + 1
	local sessionId = tostring(payload.RequestId or "") ~= "" and tostring(payload.RequestId) or HttpService:GenerateGUID(false)
	local session = {SessionId = sessionId, Day = day, CoachId = coach.CoachId, CoachName = coach.Name, Focus = tostring(payload.Focus or coach.Specialisation), Intensity = intensity, AssignmentMode = tostring(payload.AssignmentMode or (#players == 1 and "Single" or "Selected")), Position = payload.Position, DurationHours = duration, PlayerIds = players, Efficiency = efficiency, StartedAt = now, CompletesAt = now + duration * 3600, Progress = 0, Processed = false}
	profile.ClubMode.TrainingSchedule[tostring(day)] = session
	return true, tostring(#players) .. " players started a " .. tostring(duration) .. "-hour " .. string.lower(session.Focus) .. " session."
end

function Service.ProcessRealtime(profile: any, timestamp: number?)
	local now = math.floor(tonumber(timestamp) or os.time())
	for _, session in profile.ClubMode.TrainingSchedule or {} do if session.Processed ~= true then local started, finishes = tonumber(session.StartedAt) or now, tonumber(session.CompletesAt) or now session.Progress = math.clamp((now - started) / math.max(1, finishes - started), 0, 1) if now >= finishes then complete(profile, session) end end end
end

function Service.ProcessDay(profile: any, day: number)
	local session = profile.ClubMode.TrainingSchedule[tostring(day)]
	if not session or profile.ClubMode.TrainingProcessingLedger[tostring(day)] then return end
	complete(profile, session) profile.ClubMode.TrainingProcessingLedger[tostring(day)] = true
end

function Service.Public(profile: any): any
	Service.ProcessRealtime(profile)
	local sessions = {} for _, session in profile.ClubMode.TrainingSchedule or {} do table.insert(sessions, session) end
	table.sort(sessions, function(a, b) return (tonumber(a.StartedAt) or 0) > (tonumber(b.StartedAt) or 0) end)
	return {TrainingCredits = profile.ClubMode.TrainingCredits, Shortlist = COACHES, Staff = profile.ClubMode.CoachingStaff, Schedule = profile.ClubMode.TrainingSchedule, Sessions = sessions, Results = profile.ClubMode.TrainingResults, MaximumStaff = 6}
end

return Service

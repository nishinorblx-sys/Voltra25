local HttpService = game:GetService("HttpService")

local Service = {}
Service.__index = Service

local PHASES = {
	Movement = true,
	Passing = true,
	Shooting = true,
	Defending = true,
	FullMatch = true,
	PenaltyShootout = true,
	TransferChoice = true,
	DivisionIntroduction = true,
	Complete = true,
}

local GAMEPLAY_PHASES = {
	Movement = true,
	Passing = true,
	Shooting = true,
	Defending = true,
	FullMatch = true,
	PenaltyShootout = true,
}

local TRANSITIONS = {
	Movement = { Passing = true },
	Passing = { Shooting = true },
	Shooting = { Defending = true },
	Defending = { FullMatch = true },
	FullMatch = { PenaltyShootout = true, TransferChoice = true },
	PenaltyShootout = { TransferChoice = true },
	TransferChoice = { DivisionIntroduction = true },
	DivisionIntroduction = { Complete = true },
}

local ORDER = { "Movement", "Passing", "Shooting", "Defending", "FullMatch", "PenaltyShootout", "TransferChoice", "DivisionIntroduction", "Complete" }

local function copy(value: any): any
	if type(value) ~= "table" then return value end
	local result = {}
	for key, child in value do result[copy(key)] = copy(child) end
	return result
end

local function setValue(target: any, key: any, value: any): boolean
	if target[key] == value then return false end
	target[key] = value
	return true
end

local function inferredPhase(profile: any): string
	local onboarding = profile.Onboarding
	if onboarding.Complete == true or profile.OnboardingCompleted == true then return "Complete" end
	if onboarding.DivisionIntroduced == true or onboarding.DivisionIntroductionAcknowledged == true then return "DivisionIntroduction" end
	if onboarding.StarterTransferCompleted == true or onboarding.StarterTransferSelected == true then return "DivisionIntroduction" end
	if onboarding.ClubFoundationMatchCompleted == true or onboarding.GuidedMatchCompleted == true or onboarding.TutorialCompleted == true then return "TransferChoice" end
	if onboarding.GuidedDrillsCompleted == true then return "FullMatch" end
	return "Movement"
end

local function markEarlierCompleted(state: any, phase: string): boolean
	local changed = false
	local phaseIndex = table.find(ORDER, phase) or 1
	for index = 1, phaseIndex - 1 do
		local earlier = ORDER[index]
		if earlier ~= "PenaltyShootout" and state.CompletedPhases[earlier] ~= true then
			state.CompletedPhases[earlier] = true
			changed = true
		end
	end
	return changed
end

function Service.CreateState(): any
	return {
		Version = 1,
		Phase = "Movement",
		PhaseRevision = 1,
		AttemptId = "",
		CompletedPhases = {},
		GameplayCompleted = false,
		MatchCompleted = false,
		PenaltiesCompleted = false,
		ResultToken = "",
		UpdatedAt = 0,
	}
end

function Service.Normalize(profile: any, timestamp: number?): (any, boolean)
	local changed = false
	profile.Onboarding = type(profile.Onboarding) == "table" and profile.Onboarding or {}
	local onboarding = profile.Onboarding
	if onboarding.StarterTransferSelected == true and onboarding.StarterTransferCompleted ~= true then onboarding.StarterTransferCompleted = true changed = true end
	if onboarding.DivisionIntroductionAcknowledged == true and onboarding.DivisionIntroduced ~= true then onboarding.DivisionIntroduced = true changed = true end
	local created = type(onboarding.Tutorial) ~= "table"
	local state = created and Service.CreateState() or onboarding.Tutorial
	onboarding.Tutorial = state
	changed = created or changed
	local phase = PHASES[state.Phase] and state.Phase or inferredPhase(profile)
	local inferred = inferredPhase(profile)
	if inferred == "Complete" then phase = "Complete"
	elseif inferred == "DivisionIntroduction" and table.find(ORDER, phase) and (table.find(ORDER, phase) :: number) < (table.find(ORDER, inferred) :: number) then phase = inferred
	elseif inferred == "TransferChoice" and GAMEPLAY_PHASES[phase] then phase = inferred
	elseif inferred == "FullMatch" and phase ~= "PenaltyShootout" and GAMEPLAY_PHASES[phase] and (table.find(ORDER, phase) :: number) < 5 then phase = inferred end
	changed = setValue(state, "Version", 1) or changed
	changed = setValue(state, "Phase", phase) or changed
	local revision = math.max(1, math.floor(tonumber(state.PhaseRevision) or 1))
	changed = setValue(state, "PhaseRevision", revision) or changed
	changed = setValue(state, "AttemptId", tostring(state.AttemptId or "")) or changed
	if type(state.CompletedPhases) ~= "table" then state.CompletedPhases = {} changed = true end
	changed = setValue(state, "GameplayCompleted", state.GameplayCompleted == true) or changed
	changed = setValue(state, "MatchCompleted", state.MatchCompleted == true) or changed
	changed = setValue(state, "PenaltiesCompleted", state.PenaltiesCompleted == true) or changed
	changed = setValue(state, "ResultToken", tostring(state.ResultToken or "")) or changed
	changed = setValue(state, "UpdatedAt", math.max(0, math.floor(tonumber(state.UpdatedAt) or 0))) or changed
	changed = markEarlierCompleted(state, phase) or changed
	if phase == "TransferChoice" or phase == "DivisionIntroduction" or phase == "Complete" then
		changed = setValue(state, "GameplayCompleted", true) or changed
		changed = setValue(state, "MatchCompleted", true) or changed
	end
	if state.PenaltiesCompleted == true and state.CompletedPhases.PenaltyShootout ~= true then state.CompletedPhases.PenaltyShootout = true changed = true end
	if phase == "Complete" then
		for _, completedPhase in ORDER do
			if completedPhase ~= "PenaltyShootout" and completedPhase ~= "Complete" and state.CompletedPhases[completedPhase] ~= true then state.CompletedPhases[completedPhase] = true changed = true end
		end
		changed = setValue(onboarding, "Complete", true) or changed
		if profile.OnboardingCompleted ~= true then profile.OnboardingCompleted = true changed = true end
	end
	if onboarding.GuidedDrillsCompleted == true then
		for _, drill in { "Movement", "Passing", "Shooting", "Defending" } do if state.CompletedPhases[drill] ~= true then state.CompletedPhases[drill] = true changed = true end end
	end
	if onboarding.ClubFoundationMatchCompleted == true then
		if state.CompletedPhases.FullMatch ~= true then state.CompletedPhases.FullMatch = true changed = true end
		changed = setValue(state, "GameplayCompleted", true) or changed
		changed = setValue(state, "MatchCompleted", true) or changed
	end
	return state, changed
end

function Service.RuntimeState(phase: string): any
	local drill = phase == "Movement" or phase == "Passing" or phase == "Shooting" or phase == "Defending"
	return {
		WorldCupTutorial = drill,
		WorldCupOnboarding = drill,
		TutorialResumePhase = phase,
		TutorialPenaltyResume = phase == "PenaltyShootout",
		StartingHalf = 2,
		StartingHomeScore = 1,
		StartingAwayScore = 1,
		StartingGameSeconds = 2700,
	}
end

function Service.new(profiles: any, attemptFactory: (() -> string)?): any
	return setmetatable({ Profiles = profiles, AttemptFactory = attemptFactory, Busy = {} }, Service)
end

function Service:_attemptId(): string
	if self.AttemptFactory then return tostring(self.AttemptFactory()) end
	return HttpService:GenerateGUID(false)
end

function Service:_save(player: Player): boolean
	if not self.Profiles or not self.Profiles.Save then return false end
	local ok, saved = pcall(self.Profiles.Save, self.Profiles, player, true)
	return ok and saved == true
end

function Service:_begin(player: Player): (any?, any?)
	if self.Busy[player] then return nil, nil end
	local profile = self.Profiles and self.Profiles:GetProfile(player) or nil
	if not profile then return nil, nil end
	self.Busy[player] = true
	Service.Normalize(profile)
	return profile, {
		Onboarding = copy(profile.Onboarding),
		OnboardingCompleted = profile.OnboardingCompleted,
		PlayabilityProgress = copy(profile.PlayabilityProgress),
	}
end

function Service:_finish(player: Player, profile: any, snapshot: any, save: boolean): boolean
	local saved = save and self:_save(player) or false
	if not saved then
		profile.Onboarding = snapshot.Onboarding
		profile.OnboardingCompleted = snapshot.OnboardingCompleted
		profile.PlayabilityProgress = snapshot.PlayabilityProgress
	end
	self.Busy[player] = nil
	return saved
end

function Service:Get(player: Player): any?
	local profile = self.Profiles and self.Profiles:GetProfile(player) or nil
	if not profile then return nil end
	local state = Service.Normalize(profile)
	return copy(state)
end

function Service:BeginAttempt(player: Player): (boolean, string, any?)
	local profile, snapshot = self:_begin(player)
	if not profile then return false, "Tutorial progress is busy or unavailable.", nil end
	local state = profile.Onboarding.Tutorial
	if not GAMEPLAY_PHASES[state.Phase] then self.Busy[player] = nil return false, "Tutorial gameplay is already complete.", copy(state) end
	state.AttemptId = self:_attemptId()
	state.PhaseRevision += 1
	state.UpdatedAt = os.time()
	if not self:_finish(player, profile, snapshot, true) then return false, "Tutorial checkpoint could not be saved.", nil end
	return true, "Tutorial checkpoint saved.", copy(state)
end

function Service:Transition(player: Player, attemptId: string, phaseRevision: number, expectedPhase: string, nextPhase: string): (boolean, string, any?)
	if not TRANSITIONS[expectedPhase] or TRANSITIONS[expectedPhase][nextPhase] ~= true then return false, "Invalid tutorial phase transition.", nil end
	local profile, snapshot = self:_begin(player)
	if not profile then return false, "Tutorial progress is busy or unavailable.", nil end
	local state = profile.Onboarding.Tutorial
	if state.AttemptId ~= attemptId or state.PhaseRevision ~= phaseRevision or state.Phase ~= expectedPhase then self.Busy[player] = nil return false, "Stale tutorial phase transition rejected.", copy(state) end
	state.CompletedPhases[expectedPhase] = true
	state.Phase = nextPhase
	state.PhaseRevision += 1
	state.UpdatedAt = os.time()
	if expectedPhase == "Defending" then profile.Onboarding.GuidedDrillsCompleted = true profile.Onboarding.TutorialStage = 4 end
	if not self:_finish(player, profile, snapshot, true) then return false, "Tutorial checkpoint could not be saved.", nil end
	return true, "Tutorial phase saved.", copy(state)
end

function Service:CompleteGameplay(player: Player, attemptId: string, phaseRevision: number, result: any): (boolean, string, any?)
	local profile, snapshot = self:_begin(player)
	if not profile then return false, "Tutorial progress is busy or unavailable.", nil end
	local state = profile.Onboarding.Tutorial
	local token = "club_foundation:" .. attemptId
	profile.Onboarding.ResultLedger = type(profile.Onboarding.ResultLedger) == "table" and profile.Onboarding.ResultLedger or {}
	if state.ResultToken == token and profile.Onboarding.ResultLedger[token] then self.Busy[player] = nil return true, "Tutorial result already committed.", copy(state) end
	if state.AttemptId ~= attemptId or state.PhaseRevision ~= phaseRevision or (state.Phase ~= "FullMatch" and state.Phase ~= "PenaltyShootout") then self.Busy[player] = nil return false, "Stale tutorial result rejected.", copy(state) end
	local completedPhase = state.Phase
	state.CompletedPhases[completedPhase] = true
	state.GameplayCompleted = true
	state.MatchCompleted = true
	state.PenaltiesCompleted = state.PenaltiesCompleted == true or completedPhase == "PenaltyShootout"
	state.ResultToken = token
	state.Phase = "TransferChoice"
	state.PhaseRevision += 1
	state.UpdatedAt = os.time()
	profile.Onboarding.ResultLedger[token] = copy(result or {})
	profile.Onboarding.GuidedDrillsCompleted = true
	profile.Onboarding.ClubFoundationMatchCompleted = true
	profile.Onboarding.GuidedMatchCompleted = true
	profile.Onboarding.TutorialCompleted = true
	profile.Onboarding.Step = math.max(tonumber(profile.Onboarding.Step) or 1, 12)
	if not self:_finish(player, profile, snapshot, true) then return false, "Tutorial result could not be saved.", nil end
	return true, "Tutorial gameplay result committed.", copy(state)
end

function Service:AdvancePostMatch(player: Player, expectedPhase: string, nextPhase: string): (boolean, string, any?)
	if expectedPhase ~= "TransferChoice" or nextPhase ~= "DivisionIntroduction" then return false, "Invalid post-match tutorial transition.", nil end
	local profile, snapshot = self:_begin(player)
	if not profile then return false, "Tutorial progress is busy or unavailable.", nil end
	local state = profile.Onboarding.Tutorial
	if state.Phase == nextPhase or state.Phase == "Complete" then self.Busy[player] = nil return true, "Tutorial phase already saved.", copy(state) end
	if state.Phase ~= expectedPhase or state.GameplayCompleted ~= true or profile.Onboarding.StarterTransferCompleted ~= true then self.Busy[player] = nil return false, "Post-match tutorial requirements are incomplete.", copy(state) end
	state.CompletedPhases[expectedPhase] = true
	state.Phase = nextPhase
	state.PhaseRevision += 1
	state.UpdatedAt = os.time()
	if not self:_finish(player, profile, snapshot, true) then return false, "Post-match tutorial checkpoint could not be saved.", nil end
	return true, "Post-match tutorial checkpoint saved.", copy(state)
end

function Service:CompleteOnboarding(player: Player): (boolean, string, any?)
	local profile, snapshot = self:_begin(player)
	if not profile then return false, "Tutorial progress is busy or unavailable.", nil end
	local onboarding = profile.Onboarding
	local state = onboarding.Tutorial
	if state.Phase == "Complete" and onboarding.Complete == true and profile.OnboardingCompleted == true then self.Busy[player] = nil return true, "Tutorial already complete.", copy(state) end
	if state.Phase ~= "DivisionIntroduction" or state.GameplayCompleted ~= true or onboarding.ClubFoundationMatchCompleted ~= true or onboarding.StarterTransferCompleted ~= true or onboarding.DivisionIntroduced ~= true then self.Busy[player] = nil return false, "Tutorial completion requirements are incomplete.", copy(state) end
	state.CompletedPhases.DivisionIntroduction = true
	state.Phase = "Complete"
	state.PhaseRevision += 1
	state.UpdatedAt = os.time()
	onboarding.Complete = true
	onboarding.Step = math.max(tonumber(onboarding.Step) or 1, 15)
	profile.OnboardingCompleted = true
	profile.PlayabilityProgress = type(profile.PlayabilityProgress) == "table" and profile.PlayabilityProgress or {}
	profile.PlayabilityProgress.ClubFoundationCompleted = true
	if not self:_finish(player, profile, snapshot, true) then return false, "Tutorial completion could not be saved.", nil end
	return true, "Tutorial completed.", copy(state)
end

Service.Phases = table.freeze(copy(PHASES))
Service.GameplayPhases = table.freeze(copy(GAMEPLAY_PHASES))

return Service

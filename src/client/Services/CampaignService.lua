--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local HttpService = game:GetService("HttpService")
local NetworkConfig = require(ReplicatedStorage.VTR.Shared.NetworkConfig)
local RemoteResolver = require(script.Parent.RemoteResolver)
local VoltraMatchTeleport = require(script:FindFirstAncestor("VTRClient").Components.VoltraMatchTeleport)

local remote = RemoteResolver.WaitForFunction(NetworkConfig.MatchFunction)
local Service = {}
local locks: { [string]: number } = {}

local readActions = {
	GetCampaignState = true,
	GetCampaignEligibleProjects = true,
	GetCampaignHistory = true,
	GetCampaignMastery = true,
	GetClubPlayerWorkspace = true,
}

local loadingActions = {
	StartCampaignPlacement = true,
	StartCampaignFixture = true,
	StartCampaignMasteryFixture = true,
	ResumeCampaignMatch = true,
}

local function normalize(response: any, fallback: string): any
	if type(response) ~= "table" then return { Success = false, Message = fallback } end
	return { Success = response.Success == true, Message = tostring(response.Message or fallback), Data = response.Data }
end

local function request(action: string, payload: any?): any
	local now = os.clock()
	if loadingActions[action] and (locks[action] or 0) > now then return { Success = false, Message = "Already loading.", Data = { AlreadyStarting = true } } end
	if locks[action] and locks[action] > now then return { Success = false, Message = "Please wait." } end
	locks[action] = now + (loadingActions[action] and 4 or readActions[action] and 0.1 or 0.35)
	local attempts = readActions[action] and 5 or 2
	local fallback = "Club League service unavailable."
	for attempt = 1, attempts do
		local ok, response = pcall(function() return remote:InvokeServer(action, payload or {}) end)
		if ok and type(response) == "table" then
			local result = normalize(response, fallback)
			if result.Success or attempt == attempts then
				if not result.Success then locks[action] = nil end
				return result
			end
			fallback = result.Message
		elseif not ok then
			fallback = tostring(response)
		end
		task.wait(readActions[action] and math.min(0.15 * attempt, 0.6) or 0.4)
	end
	locks[action] = nil
	return { Success = false, Message = fallback }
end

local function launch(title: string, action: string, payload: any): any
	return VoltraMatchTeleport.Run(title, function() return request(action, payload) end)
end

function Service:GetState(): any return request("GetCampaignState") end
function Service:GetEligibleProjects(): any return request("GetCampaignEligibleProjects") end
function Service:StartPlacement(): any return launch("Club League Placement", "StartCampaignPlacement", { Mode = "Manual" }) end
function Service:StartSeason(): any return request("StartCampaignSeason") end
function Service:ChooseScoutingFocus(focus: string): any return request("ChooseCampaignScoutingFocus", { Focus = focus }) end
function Service:SelectProject(cardInstanceId: string): any return request("SelectCampaignProject", { CardInstanceId = cardInstanceId }) end
function Service:SkipProject(): any return request("SkipCampaignProject") end
function Service:RetireProject(): any return request("RetireCampaignProject") end
function Service:StartFixture(mode: string): any
	if mode == "QuickSim" then return request("StartCampaignFixture", { Mode = mode }) end
	return launch(mode == "Manage" and "Manage Club League Match" or mode == "Spectate" and "Spectate Club League Match" or mode == "KeyMoments" and "Club League Key Moments" or "Club League Match", "StartCampaignFixture", { Mode = mode })
end
function Service:ResumeMatch(): any return launch("Resume Club League Match", "ResumeCampaignMatch", {}) end
function Service:ChooseProjectUpgrade(optionId: string): any return request("ChooseCampaignProjectUpgrade", { OptionId = optionId }) end
function Service:GeneratePromotionChoice(): any return request("GenerateCampaignPromotionChoice") end
function Service:RerollPromotionChoice(): any return request("RerollCampaignPromotionChoice") end
function Service:ChoosePromotionPlayer(playerId: string): any return request("ChooseCampaignPromotionPlayer", { PlayerId = playerId }) end
function Service:UpgradeFacility(facilityId: string): any return request("UpgradeCampaignFacility", { FacilityId = facilityId, RequestId = HttpService:GenerateGUID(false) }) end
function Service:ApplyCounterPlan(): any return request("ApplyCampaignCounterPlan") end
function Service:AcknowledgePresentation(presentationId: string): any return request("AcknowledgeCampaignPresentation", { PresentationId = presentationId }) end
function Service:GetHistory(): any return request("GetCampaignHistory") end
function Service:GetMastery(): any return request("GetCampaignMastery") end
function Service:StartMastery(contractId: string): any return request("StartCampaignMastery", { ContractId = contractId }) end
function Service:SelectWorldLeague(leagueId: string): any return request("SelectClubWorldLeague", { LeagueId = leagueId }) end
function Service:SetSquadRole(cardInstanceId: string, role: string): any return request("SetClubSquadRole", { CardInstanceId = cardInstanceId, Role = role }) end
function Service:SetCaptain(cardInstanceId: string): any return request("SetClubCaptain", { CardInstanceId = cardInstanceId }) end
function Service:GetPlayerWorkspace(cardInstanceId: string): any return request("GetClubPlayerWorkspace", { CardInstanceId = cardInstanceId }) end
function Service:AutoRegisterOfficialSquad(): any return request("AutoRegisterOfficialSquad") end
function Service:CallUpAcademyPlayer(youthId: string): any return request("CallUpAcademyPlayer", { YouthId = youthId }) end
function Service:ReleaseAcademyPlayer(youthId: string): any return request("ReleaseAcademyPlayer", { YouthId = youthId }) end
function Service:StartConversation(cardInstanceId: string, topicId: string, initiatedByPlayer: boolean?): any return request("StartPlayerConversation", { CardInstanceId = cardInstanceId, TopicId = topicId, InitiatedByPlayer = initiatedByPlayer == true }) end
function Service:StartContractNegotiation(cardInstanceId: string): any return request("StartContractNegotiation", { CardInstanceId = cardInstanceId, RequestId = HttpService:GenerateGUID(false) }) end
function Service:ContinueContractConversation(cardInstanceId: string, response: string): any return request("ContinueContractConversation", { CardInstanceId = cardInstanceId, Response = response }) end
function Service:SubmitContractOffer(cardInstanceId: string, offer: any): any return request("SubmitContractOffer", { CardInstanceId = cardInstanceId, Offer = offer }) end
function Service:CancelContractNegotiation(cardInstanceId: string): any return request("CancelContractNegotiation", { CardInstanceId = cardInstanceId }) end
function Service:SignContract(cardInstanceId: string): any return request("SignClubContract", { CardInstanceId = cardInstanceId, RequestId = HttpService:GenerateGUID(false) }) end
function Service:HireCoach(coachId: string, paymentMethod: string?): any return request("HireClubCoach", { CoachId = coachId, PaymentMethod = paymentMethod or "TrainingCredits", RequestId = HttpService:GenerateGUID(false) }) end
function Service:ScheduleTraining(coachId: string, focus: string, intensity: string, playerIds: any, options: any?): any local payload=type(options)=="table"and table.clone(options)or{};payload.CoachId=coachId;payload.Focus=focus;payload.Intensity=intensity;payload.PlayerIds=playerIds;payload.RequestId=HttpService:GenerateGUID(false);return request("ScheduleClubTraining",payload) end
function Service:UseClubUtility(utilityId: string, cardInstanceId: string?): any return request("UseClubUtility", {UtilityId=utilityId,CardInstanceId=cardInstanceId}) end
function Service:UpvoteNews(stableId: string): any return request("UpvoteClubNews", {StableId=stableId}) end
function Service:AssignScout(payload: any): any payload = table.clone(payload) return request("AssignClubScout", payload) end
function Service:MeetScoutedCandidate(candidateId: string): any return request("MeetScoutedCandidate", { CandidateId = candidateId }) end
function Service:SubmitScoutedCandidateOffer(candidateId: string, offer: any): any return request("SubmitScoutedCandidateOffer", { CandidateId = candidateId, Offer = offer }) end
function Service:SignScoutedCandidate(candidateId: string): any return request("SignScoutedCandidate", { CandidateId = candidateId, RequestId = HttpService:GenerateGUID(false) }) end
function Service:SelectPreseason(tournamentId: string): any return request("SelectPreseasonTournament", { TournamentId = tournamentId }) end
function Service:ApplyIndividualBooster(cardInstanceId: string, boosterId: string): any return request("ApplyIndividualBooster", { CardInstanceId = cardInstanceId, BoosterId = boosterId, RequestId = HttpService:GenerateGUID(false) }) end
function Service:AdvanceDay(): any return request("AdvanceClubDay", { RequestId = HttpService:GenerateGUID(false) }) end
function Service:SelectCalendarDay(day: number): any return request("SelectClubCalendarDay", { Day = day }) end
function Service:AcknowledgeCalendarTask(taskId: string, day: number?): any return request("AcknowledgeClubCalendarTask", { TaskId = taskId, Day = day }) end
function Service:StartMasteryFixture(mode: string): any return launch("Club League Mastery", "StartCampaignMasteryFixture", { Mode = mode }) end

return Service

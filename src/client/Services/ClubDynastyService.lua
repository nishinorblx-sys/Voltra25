--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local NetworkConfig = require(ReplicatedStorage.VTR.Shared.NetworkConfig)
local RemoteResolver = require(script.Parent.RemoteResolver)
local VoltraMatchTeleport = require(script:FindFirstAncestor("VTRClient").Components.VoltraMatchTeleport)

local remote = RemoteResolver.WaitForFunction(NetworkConfig.MatchFunction)
local Service = {}
local locks: { [string]: number } = {}

local function request(action: string, payload: any?): any
	local now = os.clock()
	if (locks[action] or 0) > now then return { Success = false, Message = "Please wait." } end
	locks[action] = now + (action == "GetClubDynastyState" and .1 or .35)
	local attempts = action == "GetClubDynastyState" and 5 or 2
	local fallback = "Club Dynasty service unavailable."
	for attempt = 1, attempts do
		local ok, response = pcall(function() return remote:InvokeServer(action, payload or {}) end)
		if ok and type(response) == "table" then
			if response.Success or attempt == attempts then if not response.Success then locks[action] = nil end return response end
			fallback = tostring(response.Message or fallback)
		else fallback = tostring(response) end
		task.wait(math.min(.15 * attempt, .6))
	end
	locks[action] = nil
	return { Success = false, Message = fallback }
end

function Service:GetState(): any return request("GetClubDynastyState") end
function Service:GetCompetition(id: string): any return request("GetCompetitionState", { CompetitionId = id }) end
function Service:StartCompetition(id: string): any return request("StartCompetition", { CompetitionId = id }) end
function Service:StartFixture(id: string): any
	return VoltraMatchTeleport.Run("Competition Match", function() return request("StartCompetitionFixture", { CompetitionId = id, Mode = "Manual" }) end)
end
function Service:SimulateFixture(id: string): any return request("SimulateCompetitionFixture", { CompetitionId = id }) end
function Service:ResumeFixture(id: string): any return VoltraMatchTeleport.Run("Competition Match", function() return request("ResumeCompetitionMatch", { CompetitionId = id, Mode = "Manual" }) end) end
function Service:AcknowledgePresentation(id: string): any return request("AcknowledgeCompetitionPresentation", { PresentationId = id }) end
function Service:ClaimCompetitionReward(id: string): any return request("ClaimCompetitionReward", { CompetitionId = id }) end
function Service:GetTrophyRoom(): any return request("GetTrophyRoom") end
function Service:GetAcademy(): any return request("GetAcademyIntake") end
function Service:SignAcademy(optionId: string): any return request("SignAcademyPlayer", { OptionId = optionId }) end
function Service:GetStarterTransfer(): any return request("GetStarterTransfer") end
function Service:SelectStarterTransfer(optionId: string): any return request("SelectStarterTransfer", { OptionId = optionId }) end
function Service:StartFoundationTutorial(): any return VoltraMatchTeleport.Run("Club Foundation", function() return request("StartClubFoundationTutorial") end) end

return Service

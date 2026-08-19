--!strict

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("VTR"):WaitForChild("Shared")
local NetworkConfig = require(Shared.NetworkConfig)
local DefaultProfile = require(script.Parent.Data.DefaultProfile)
local MockProfileStore = require(script.Parent.MockProfileStore)
local ProfileService = require(script.Parent.Services.ProfileService)
local CurrencyService = require(script.Parent.Services.CurrencyService)
local SeasonProgressService = require(script.Parent.Services.SeasonProgressService)
local RankedService = require(script.Parent.Services.RankedService)
local ObjectiveService = require(script.Parent.Services.ObjectiveService)
local FixtureService = require(script.Parent.Services.FixtureService)
local NotificationService = require(script.Parent.Services.NotificationService)
local MatchTestService = require(script.Parent.Services.MatchTestService)
local GameplayConfig = require(Shared.GameplayConfig)
local MatchEntityDiagnostics = require(Shared.MatchEntityDiagnostics)
local UIStateService = require(script.Parent.Services.UIStateService)
local ProgressionService = require(script.Parent.Services.ProgressionService)
local LaunchService = require(script.Parent.Services.LaunchService)
local InventoryService = require(script.Parent.Services.InventoryService)
local PackService = require(script.Parent.Services.PackService)
local RewardService = require(script.Parent.Services.RewardService)
local SquadService = require(script.Parent.Services.SquadService)
local StoreService = require(script.Parent.Services.StoreService)
local RankedProfileService = require(script.Parent.Services.RankedProfileService)
local RankedQueueService = require(script.Parent.Services.RankedQueueService)
local RankedWinPackReward = require(script.Parent.Services.RankedWinPackReward)
local FiveVFiveQueueService = require(script.Parent.Services.FiveVFiveQueueService)
local RankedSquadService = require(script.Parent.Services.RankedSquadService)
local CareerService = require(script.Parent.Services.CareerService)
local ClubIdentityService = require(script.Parent.Services.ClubIdentityService)
local OnboardingService = require(script.Parent.Services.OnboardingService)
local PlayerDatabaseService = require(script.Parent.Services.PlayerDatabaseService)
local MatchSetupService = require(script.Parent.Services.MatchSetupService)
local MatchRuntimeService = require(script.Parent.Gameplay.MatchRuntimeService)
local TransferMarketService=require(script.Parent.Services.TransferMarketService)
local DailyLoginRewardService = require(script.Parent.Services.DailyLoginRewardService)
local MonetizationReceiptService = require(script.Parent.Services.MonetizationReceiptService)
local DeveloperPackGrantService = require(script.Parent.Services.DeveloperPackGrantService)
local RuntimeInspectorService = require(script.Parent.Services.RuntimeInspectorService)
local CampaignAscensionService = require(script.Parent.Services.CampaignAscensionService)
local CompetitionService = require(script.Parent.Services.CompetitionService)
local PlayabilityAnalyticsService = require(script.Parent.Services.PlayabilityAnalyticsService)
local TutorialProgressService = require(script.Parent.Services.TutorialProgressService)

local ServerApp = {}

local function remote(parent: Instance, className: string, name: string): Instance
	local existing = parent:FindFirstChild(name)
	if existing and existing.ClassName == className then return existing end
	if existing then existing:Destroy() end
	local instance = Instance.new(className)
	instance.Name = name
	instance.Parent = parent
	return instance
end

function ServerApp.Start()
	local vtr = ReplicatedStorage:WaitForChild("VTR")
	local remotes = vtr:FindFirstChild(NetworkConfig.FolderName) or Instance.new("Folder")
	remotes.Name = NetworkConfig.FolderName
	remotes.Parent = vtr
	local requestData = remote(remotes, "RemoteFunction", NetworkConfig.RequestFunction) :: RemoteFunction
	local dataUpdated = remote(remotes, "RemoteEvent", NetworkConfig.DataEvent) :: RemoteEvent
	local notificationRemote = remote(remotes, "RemoteEvent", NetworkConfig.NotificationEvent) :: RemoteEvent
	local uiStateRemote = remote(remotes, "RemoteEvent", NetworkConfig.UIStateEvent) :: RemoteEvent
	local progressionAction = remote(remotes, "RemoteFunction", NetworkConfig.ProgressionFunction) :: RemoteFunction
	local launchAction = remote(remotes, "RemoteFunction", NetworkConfig.LaunchFunction) :: RemoteFunction
	local squadAction = remote(remotes, "RemoteFunction", NetworkConfig.SquadFunction) :: RemoteFunction
	local playerDataAction = remote(remotes, "RemoteFunction", NetworkConfig.PlayerDataFunction) :: RemoteFunction
	local packAction = remote(remotes, "RemoteFunction", NetworkConfig.PackFunction) :: RemoteFunction
	local inventoryAction = remote(remotes, "RemoteFunction", NetworkConfig.InventoryFunction) :: RemoteFunction
	local matchAction = remote(remotes, "RemoteFunction", NetworkConfig.MatchFunction) :: RemoteFunction
	local careerAction = remote(remotes, "RemoteFunction", NetworkConfig.CareerFunction) :: RemoteFunction
	local developerAction = remote(remotes, "RemoteFunction", NetworkConfig.DeveloperFunction) :: RemoteFunction
	local runtimeInspectorAction = remote(remotes, "RemoteFunction", NetworkConfig.RuntimeInspectorFunction) :: RemoteFunction
	local publishDiagnostics = {Published = 0, Dropped = 0, Stale = 0, ByService = {}, Revisions = {}}

	local function publish(player: Player, serviceName: string, payload: any)
		local byService = publishDiagnostics.ByService
		byService[serviceName] = (tonumber(byService[serviceName]) or 0) + 1
		if player.Parent == Players then
			local revision = type(payload) == "table" and tonumber(payload.Revision or payload._revision or payload.LastUpdate) or nil
			if revision then
				local userRevisions = publishDiagnostics.Revisions[player.UserId] or {}
				publishDiagnostics.Revisions[player.UserId] = userRevisions
				local lastRevision = tonumber(userRevisions[serviceName]) or 0
				if revision < lastRevision then publishDiagnostics.Stale += 1 else userRevisions[serviceName] = revision end
			end
			publishDiagnostics.Published += 1
			dataUpdated:FireClient(player, serviceName, payload)
		else
			publishDiagnostics.Dropped += 1
		end
	end

	local notifications = NotificationService.new(notificationRemote)
	-- v8 intentionally starts every account from a fresh profile after the full data reset.
	-- Bump this only when another full live data reset is desired.
	local profiles = ProfileService.new(MockProfileStore.new(DefaultProfile, "VTR25_LaunchProfiles_v8"))
	local uiState = UIStateService.new(profiles, uiStateRemote, publish)
	local inventory = InventoryService.new(profiles)
	local progression = ProgressionService.new(profiles, publish, inventory)
	local analytics = PlayabilityAnalyticsService.new(profiles)
	local packs = PackService.new(profiles, inventory)
	local playerDatabase = PlayerDatabaseService.new(inventory)
	local matchRuntime = MatchRuntimeService.new()
	local tutorialProgress = TutorialProgressService.new(profiles)
	local launch = LaunchService.new(profiles, progression, publish, inventory, packs)
	local rewards = RewardService.new(profiles, inventory)
	local squad = SquadService.new(profiles, publish, progression)
	launch:SetSquads(squad)
	local transferMarket=TransferMarketService.new(profiles,inventory,squad)
	local store = StoreService.new(profiles, inventory)
	local rankedProfile = RankedProfileService.new(profiles, publish, progression)
	if packs.SetRankedProfiles then packs:SetRankedProfiles(rankedProfile) end
	if launch.SetRankedProfiles then launch:SetRankedProfiles(rankedProfile) end
	if launch.SetMatchRuntime then launch:SetMatchRuntime(matchRuntime) end
	local rankedSquads=RankedSquadService.new(profiles)
	local matchSetup = MatchSetupService.new(profiles,publish,progression,matchRuntime,rankedSquads)
	local campaignAscension=CampaignAscensionService.new(profiles,publish,progression,inventory,rankedSquads)
	local competition=CompetitionService.new(profiles,publish,progression,inventory,rankedSquads)
	launch:SetTutorialProgress(tutorialProgress)
	matchSetup:SetTutorialProgress(tutorialProgress)
	competition:SetTutorialProgress(tutorialProgress)
	campaignAscension:SetMatchSetup(matchSetup)
	competition:SetMatchSetup(matchSetup)
	matchSetup:SetCampaignAscension(campaignAscension)
	matchSetup:SetCompetition(competition)
	matchRuntime:SetCampaignAscension(campaignAscension)
	matchRuntime:SetAnalytics(analytics)
	if matchRuntime.SetPlayWinPackGrant then
		matchRuntime:SetPlayWinPackGrant(function(_, winner: Player)
			return RankedWinPackReward.Grant(progression, winner, publish, {
				Title = "PLAY WIN REWARD",
				Source = "PlayWin",
			})
		end)
	end
	local rankedQueue = RankedQueueService.new(profiles,matchRuntime,rankedProfile,notifications,rankedSquads,progression,publish)
	local fiveVFiveQueue = FiveVFiveQueueService.new(matchRuntime, publish, notifications, profiles)
	if matchRuntime.SetFiveVFiveQueueService then matchRuntime:SetFiveVFiveQueueService(fiveVFiveQueue) end
	local dailyLogin = DailyLoginRewardService.new(profiles,inventory,publish)
	local monetization = MonetizationReceiptService.new(profiles, inventory, progression, publish)
	local developerPacks = DeveloperPackGrantService.new(profiles, inventory, progression, publish, notifications, fiveVFiveQueue, matchRuntime)
	local runtimeInspector = RuntimeInspectorService.new()
	_G.VTRAnalyzePlayLobbyLayout = function(printReport: boolean?)
		return matchRuntime:AnalyzePlayLobbyLayout(printReport)
	end
	_G.VTRAnalyzeMatchEntities = function(printReport: boolean?)
		return MatchEntityDiagnostics.Analyze(printReport ~= false)
	end
	local career = CareerService.new(profiles,publish)
	local clubIdentity = ClubIdentityService.new(profiles)
	local onboarding = OnboardingService.new(profiles)
	local services = {
		PlayerProfile = profiles,
		Currency = CurrencyService.new(profiles, publish),
		SeasonProgress = SeasonProgressService.new(profiles, publish),
		Ranked = rankedProfile,
		Objective = ObjectiveService.new(profiles, publish),
		Fixture = FixtureService.new(profiles),
		UIState = uiState,
		Progression = progression,
		Inventory = inventory,
		Pack = packs,
		Reward = rewards,
		Squad = squad,
		TransferMarket=transferMarket,
		Store = store,
		RankedProfile = rankedProfile,
		RankedQueue = rankedQueue,
		FiveVFiveQueue = fiveVFiveQueue,
		DailyLogin = dailyLogin,
		Monetization = monetization,
		DeveloperPacks = developerPacks,
		RuntimeInspector = runtimeInspector,
		RankedSquad = rankedSquads,
		Career = career,
		ClubIdentity = clubIdentity,
		Onboarding = onboarding,
		PlayerDatabase = playerDatabase,
		TutorialProgress = tutorialProgress,
		MatchSetup = matchSetup,
		MatchRuntime = matchRuntime,
		Campaign = campaignAscension,
		ClubDynasty = competition,
	}
	profiles:Start()
	analytics:Start()
	monetization:Start()
	dailyLogin:Start()
	transferMarket:Start()
	uiState:Start()
	for _, player in Players:GetPlayers() do
		rankedQueue:HandleTeleportedPlayer(player)
		fiveVFiveQueue:HandleTeleportedPlayer(player)
	end
	Players.PlayerAdded:Connect(function(player)
		rankedQueue:HandleTeleportedPlayer(player)
		fiveVFiveQueue:HandleTeleportedPlayer(player)
	end)

	local lastRequest: { [Player]: { [string]: number } } = {}
	requestData.OnServerInvoke = function(player: Player, serviceName: any)
		if type(serviceName) ~= "string" or #serviceName > 32 or not NetworkConfig.Services[serviceName] then
			return { Success = false, Error = "INVALID_SERVICE" }
		end
		local now = os.clock()
		local playerRequests = lastRequest[player] or {}
		lastRequest[player] = playerRequests
		if playerRequests[serviceName] and now - playerRequests[serviceName] < NetworkConfig.RequestCooldown then
			return { Success = false, Error = "RATE_LIMITED" }
		end
		playerRequests[serviceName] = now
		local service = services[serviceName]
		local ok, result = pcall(function() return service:GetClientData(player) end)
		if (not ok or result == nil) and profiles.WaitForProfile then
			profiles:WaitForProfile(player, 2.5)
			ok, result = pcall(function() return service:GetClientData(player) end)
		end
		if not ok then
			warn("[VTR DATA] "..serviceName.." failed for "..player.Name..": "..tostring(result))
			return { Success = false, Error = "DATA_ERROR" }
		end
		if result == nil then return { Success = false, Error = "DATA_UNAVAILABLE" } end
		return { Success = true, Data = result }
	end
	local lastProgressionAction: { [Player]: { [string]: number } } = {}
	progressionAction.OnServerInvoke = function(player:Player,kind:any,id:any)
		if type(kind)~="string" or (kind~="Ranked" and kind~="Objective") or type(id)~="string" or #id>64 then return {Success=false,Message="Invalid request."} end
		local now=os.clock();local claimKey=kind..":"..id;lastProgressionAction[player]=lastProgressionAction[player] or{};if now-(lastProgressionAction[player][claimKey] or 0)<.5 then return {Success=false,Message="Please wait."} end;lastProgressionAction[player][claimKey]=now
		local ok,success,message,data=pcall(function() local claimed,text,result=progression:Claim(player,kind,id);return claimed,text,result end)
		return {Success=ok and success,Message=ok and message or "Claim failed.",Data=ok and data or nil}
	end
	local lastLaunchAction:{[Player]:number}={}
	launchAction.OnServerInvoke=function(player:Player,action:any,payload:any)
		if type(action)~="string" or #action>32 then return {Success=false,Message="Invalid action."} end;local now=os.clock();if now-(lastLaunchAction[player] or 0)<.25 then return {Success=false,Message="Please wait."} end;lastLaunchAction[player]=now
		local ok,success,message,data=pcall(function() local accepted,text,result=launch:Handle(player,action,payload);return accepted,text,result end);return {Success=ok and success,Message=ok and message or "Action failed.",Data=ok and data or nil}
	end
	local lastSquadAction:{[Player]:number}={}
	squadAction.OnServerInvoke=function(player:Player,action:any,payload:any)
		if type(action)~="string" or #action>32 then return {Success=false,Message="Invalid squad action."} end;local now=os.clock();if action~="GetSquad" and action~="GetSquadState" and action~="GetClubPlayers" and action~="GetEligiblePlayersForSlot" and now-(lastSquadAction[player] or 0)<.12 then return {Success=false,Message="Please wait."} end;lastSquadAction[player]=now;payload=type(payload)=="table" and payload or {}
		local ok,success,message,completed,data=pcall(function()
			if action=="GetSquad" then local data=squad:GetSquad(player);return data~=nil,data and "Squad loaded." or "Squad unavailable.",false,data
			elseif action=="GetSquadState" then local data=squad:GetSquadState(player);return data~=nil,data and "Squad state loaded." or "Squad unavailable.",false,data
			elseif action=="GetClubPlayers" then local data=squad:GetClubPlayers(player);return data~=nil,data and "Club players loaded." or "Club unavailable.",false,data
			elseif action=="GetEligiblePlayersForSlot" then local data=squad:GetEligiblePlayersForSlot(player,payload.Slot);return data~=nil,data and "Players loaded." or "Invalid slot.",false,data
			elseif action=="SetSquadSlot" then local accepted,text,justCompleted=squad:SetSquadSlot(player,payload.Slot,payload.CardId);return accepted,text,justCompleted,squad:GetSquad(player)
			elseif action=="RemoveSquadSlot" then local accepted,text,justCompleted=squad:RemoveSquadSlot(player,payload.Slot);return accepted,text,justCompleted,squad:GetSquad(player)
			elseif action=="AutoBuildSquad" then local accepted,text,justCompleted=squad:AutoBuildSquad(player);return accepted,text,justCompleted,squad:GetSquad(player)
			elseif action=="ClearSquad" then local accepted,text,justCompleted=squad:ClearSquad(player);return accepted,text,justCompleted,squad:GetSquad(player)
			elseif action=="MovePlayer" then local accepted,text,justCompleted=squad:MovePlayer(player,payload.CardId,payload.DestinationType,payload.DestinationSlot);return accepted,text,justCompleted,squad:GetSquad(player)
			elseif action=="SetFormation" then local accepted,text,justCompleted=squad:SetFormation(player,payload.Formation);return accepted,text,justCompleted,squad:GetSquad(player)
			elseif action=="SetMovementProfile" then local accepted,text,justCompleted=squad:SetMovementProfile(player,payload.Slot,payload.ProfileId);return accepted,text,justCompleted,squad:GetSquad(player)
			elseif action=="SetPlayerInstructions" then local accepted,text,data=squad:SetPlayerInstructions(player,payload.CardInstanceId,payload.OffBall,payload.Defending);return accepted,text,false,data
			elseif action=="SetCardFlag" then local accepted,text,justCompleted=squad:SetCardFlag(player,payload.CardId,payload.Flag,payload.Value);return accepted,text,justCompleted,squad:GetSquad(player)
			elseif action=="MoveCardToStarting" then local accepted,text,data=squad:MoveCardToStarting(player,payload.CardInstanceId,payload.PositionSlot);return accepted,text,false,data
			elseif action=="MoveCardToBench" then local accepted,text,data=squad:MoveCardToBench(player,payload.CardInstanceId,payload.BenchSlot);return accepted,text,false,data
			elseif action=="MoveCardToReserves" then local accepted,text,data=squad:MoveCardToReserves(player,payload.CardInstanceId);return accepted,text,false,data
			elseif action=="SwapCards" then local accepted,text,data=squad:SwapCards(player,payload.CardInstanceIdA,payload.CardInstanceIdB);return accepted,text,false,data
			elseif action=="RemoveCardFromStarting" then local accepted,text,data=squad:RemoveCardFromStarting(player,payload.PositionSlot);return accepted,text,false,data
			elseif action=="LockCard" then local accepted,text,data=squad:LockCard(player,payload.CardInstanceId,payload.Locked);return accepted,text,false,data
			elseif action=="FavoriteCard" then local accepted,text,data=squad:FavoriteCard(player,payload.CardInstanceId,payload.Favorite);return accepted,text,false,data
			elseif action=="QuickSellCard"then local accepted,text,data=squad:QuickSellCard(player,payload.CardInstanceId);return accepted,text,false,data
			elseif action=="BulkQuickSellCards"then local accepted,text,data=squad:BulkQuickSellCards(player,payload.CardInstanceIds);return accepted,text,false,data
			elseif action=="CreateTransferListing"then local accepted,text,data=transferMarket:CreateListing(player,payload.CardInstanceId,payload.StartPrice,payload.Duration);return accepted,text,false,data
			elseif action=="GetTransferListings"then return true,"Listings loaded.",false,transferMarket:GetListings(player)
			elseif action=="PlaceTransferBid"then local accepted,text,data=transferMarket:PlaceBid(player,payload.ListingId,payload.Amount);return accepted,text,false,data end
			return false,"Unsupported squad action.",false,nil
		end)
		if not ok then return {Success=false,Message="Squad service failed."} end;return {Success=success,Message=message,CompletedNow=completed,Data=data}
	end
	local lastPlayerData:{[Player]:number}={}
	playerDataAction.OnServerInvoke=function(player:Player,action:any,payload:any)
		if type(payload)~="table" then return {Success=false,Message="Invalid player data request."} end
		local now=os.clock();if now-(lastPlayerData[player] or 0)<.12 then return {Success=false,Message="Please wait."} end;lastPlayerData[player]=now
		if action=="SearchPlayers" then local data=playerDatabase:Search(payload.Filters,payload.Offset,payload.Limit);return {Success=true,Data=data} end
		if action=="GetValidationReport" then return {Success=true,Data=playerDatabase:GetValidationReport()} end
		if action~="GetPlayerDetails" then return {Success=false,Message="Invalid player data request."} end
		local details=playerDatabase:GetOwnedPlayerDetails(player,payload.cardInstanceId)
		return details and {Success=true,Data=details} or {Success=false,Message="Player card is not owned."}
	end
	local lastPackAction:{[Player]:number}={}
	local packTransactions:{[Player]:{[string]:any}}={}
	local function transactionId(payload:any):string?
		if type(payload)~="table" then return nil end
		local id=tostring(payload.ClientMutationId or "")
		if id=="" or #id>120 then return nil end
		return id
	end
	local function transactionResult(player:Player,id:string?):any?
		local ledger=id and packTransactions[player]
		return ledger and ledger[id] or nil
	end
	local function recordTransaction(player:Player,id:string?,result:any):any
		if not id then return result end
		local ledger=packTransactions[player] or{}
		packTransactions[player]=ledger
		ledger[id]=result
		local count=0
		for key in ledger do
			count+=1
			if count>40 then ledger[key]=nil;break end
		end
		return result
	end
	packAction.OnServerInvoke=function(player:Player,action:any,payload:any)
		if type(action)~="string" or #action>24 then return {Success=false,Message="Invalid pack request."} end
		if action=="GetInventory" then local data=packs:GetClientData(player);return data and {Success=true,Data=data} or {Success=false,Message="Pack inventory unavailable."} end
		if action=="OpenAll" then if type(payload)~="table" or type(payload.PackId)~="string" or #payload.PackId>48 then return {Success=false,Message="Invalid pack type."} end;local mutationId=transactionId(payload);local duplicate=transactionResult(player,mutationId);if duplicate then return duplicate end;local now=os.clock();if now-(lastPackAction[player] or 0)<.9 then return {Success=false,Message="Pack chamber is cooling down."} end;lastPackAction[player]=now;local ok,success,result,count=pcall(function() return packs:OpenAll(player,payload.PackId) end);if not ok or not success then return {Success=false,Message=ok and result or "Open All failed."} end;local p=profiles:GetProfile(player);if p then for _,instance in result do local exists=false;for _,item in p.Inventory.Items do if item.Id==instance.cardInstanceId then exists=true;break end end;if not exists then table.insert(p.Inventory.Items,{Id=instance.cardInstanceId,Kind="PlayerCard",Quantity=1,AcquiredAt=os.time()}) end end;for _,objective in p.Objectives do if objective.objectiveId=="open_first_pack" and objective.status~="claimed" then objective.progress=1;if objective.status=="active" then objective.status="claimable" end;break end end;launch:_push(player,p) end;return recordTransaction(player,mutationId,{Success=true,ClientMutationId=mutationId,Resource="PackInventory",Message=count.." packs opened.",Data=result,OpenedCount=count,Inventory=packs:GetClientData(player)}) end
		if action~="OpenPack" or type(payload)~="table" or type(payload.PackInstanceId)~="string" or #payload.PackInstanceId>80 then return {Success=false,Message="Invalid pack action."} end
		local mutationId=transactionId(payload);local duplicate=transactionResult(player,mutationId);if duplicate then return duplicate end
		local now=os.clock();if now-(lastPackAction[player] or 0)<.9 then return {Success=false,Message="Pack chamber is cooling down."} end;lastPackAction[player]=now
		local ok,success,message,data=pcall(function() return launch:Handle(player,"OpenPack",{PackInstanceId=payload.PackInstanceId}) end)
		return recordTransaction(player,mutationId,{Success=ok and success,ClientMutationId=mutationId,Resource="PackInventory",Message=ok and message or "Pack opening failed.",Data=ok and data or nil,Inventory=packs:GetClientData(player)})
	end
	local lastInventoryAction:{[Player]:number}={}
	inventoryAction.OnServerInvoke=function(player:Player,action:any)
		if action~="GetInventory" then return {Success=false,Message="Invalid inventory request."} end;local now=os.clock();if now-(lastInventoryAction[player] or 0)<.15 then return {Success=false,Message="Please wait."} end;lastInventoryAction[player]=now;local data=inventory:GetClientData(player);return data and {Success=true,Data=data} or {Success=false,Message="Inventory unavailable."}
	end
	local lastDeveloperAction:{[Player]:number}={}
	developerAction.OnServerInvoke=function(player:Player,action:any,payload:any)
		if type(action)~="string" or #action>32 then return{Success=false,Message="Invalid developer action."}end
		local now=os.clock();if now-(lastDeveloperAction[player] or 0)<.2 then return{Success=false,Message="Please wait."}end;lastDeveloperAction[player]=now
		local ok,success,message,data=pcall(function()return developerPacks:Handle(player,action,payload)end)
		return{Success=ok and success,Message=ok and message or"Developer action failed.",Data=ok and data or nil}
	end
	runtimeInspectorAction.OnServerInvoke=function(player:Player,action:any,payload:any)
		local ok,result=pcall(function()return runtimeInspector:Handle(player,action,payload)end)
		if not ok then
			warn("[VTR INSPECTOR] request failed for "..player.Name..": "..tostring(result))
			return{Success=false,Authorized=true,Message="Inspector request failed."}
		end
		return result
	end
	local lastCareerAction:{[Player]:number}={}
	careerAction.OnServerInvoke=function(player:Player,action:any,payload:any)
		if type(action)~="string"or#action>40 then return{Success=false,Message="Invalid career action."}end
		payload=type(payload)=="table"and payload or{}
		local now=os.clock()
		if action~="GetCareerHub"and action~="GetCareer"and now-(lastCareerAction[player]or 0)<.18 then return{Success=false,Message="Please wait."}end
		lastCareerAction[player]=now
		local ok,success,message,data=pcall(function()return career:Handle(player,action,payload)end)
		if not ok then warn("[VTR CAREER ERROR] "..tostring(success));return{Success=false,Message=RunService:IsStudio()and("Career failed: "..tostring(success))or"Career service failed.",Data=nil}end
		return{Success=success,Message=message,Data=data,Revision=type(data)=="table"and data.Revision or nil}
	end
	local lastMatchAction:{[Player]:number}={}
	local campaignActions={
		GetCampaignState=true,GetCampaignEligibleProjects=true,StartCampaignPlacement=true,StartCampaignSeason=true,ChooseCampaignScoutingFocus=true,SelectCampaignProject=true,SkipCampaignProject=true,RetireCampaignProject=true,StartCampaignFixture=true,ResumeCampaignMatch=true,ChooseCampaignProjectUpgrade=true,GenerateCampaignPromotionChoice=true,RerollCampaignPromotionChoice=true,ChooseCampaignPromotionPlayer=true,UpgradeCampaignFacility=true,ApplyCampaignCounterPlan=true,AcknowledgeCampaignPresentation=true,GetCampaignHistory=true,GetCampaignMastery=true,StartCampaignMastery=true,StartCampaignMasteryFixture=true,
		GetClubPlayerWorkspace=true,SelectClubWorldLeague=true,AutoRegisterOfficialSquad=true,RegisterOfficialSquad=true,CallUpAcademyPlayer=true,ReleaseAcademyPlayer=true,SetClubSquadRole=true,SetClubCaptain=true,StartPlayerConversation=true,StartContractNegotiation=true,ContinueContractConversation=true,SubmitContractOffer=true,CancelContractNegotiation=true,SignClubContract=true,HireClubCoach=true,ScheduleClubTraining=true,UseClubUtility=true,UpvoteClubNews=true,AssignClubScout=true,MeetScoutedCandidate=true,SubmitScoutedCandidateOffer=true,SignScoutedCandidate=true,SelectPreseasonTournament=true,ApplyIndividualBooster=true,AdvanceClubDay=true,SelectClubCalendarDay=true,AcknowledgeClubCalendarTask=true,
	}
	local competitionActions={GetClubDynastyState=true,GetCompetitionState=true,StartCompetition=true,StartCompetitionRun=true,StartCompetitionFixture=true,ResumeCompetitionMatch=true,SimulateCompetitionFixture=true,AcknowledgeCompetitionPresentation=true,ClaimCompetitionReward=true,GetTrophyRoom=true,GetAcademyIntake=true,GetAcademyState=true,GenerateAcademyIntake=true,SignAcademyPlayer=true,GetStarterTransfer=true,GetStarterTransferChoice=true,SelectStarterTransfer=true}
	matchAction.OnServerInvoke=function(player:Player,action:any,payload:any)
		if type(action)~="string"or#action>48 then return{Success=false,Message="Invalid match action."}end;payload=type(payload)=="table"and payload or{};local now=os.clock();if action~="GetConfig"and action~="GetRoster"and action~="GetTeams"and action~="GetWorldCup"and action~="GetRankedLeaderboards"and action~="PlayabilityTelemetry"and now-(lastMatchAction[player]or 0)<.2 then return{Success=false,Message="Please wait."}end;if action~="PlayabilityTelemetry"then lastMatchAction[player]=now end
		local ok,success,message,data=pcall(function()if campaignActions[action]then return campaignAscension:Handle(player,action,payload)elseif competitionActions[action]then return competition:Handle(player,action,payload)elseif action=="StartClubFoundationTutorial"then return matchSetup:StartClubFoundationTutorial(player)elseif action=="PlayabilityTelemetry"then local accepted=analytics:HandleClientHint(player,payload);return accepted,accepted and"Telemetry accepted."or"Telemetry rejected.",nil elseif action=="GetConfig"then local result=matchSetup:GetClientData(player);if not result and profiles.WaitForProfile then profiles:WaitForProfile(player,8);result=matchSetup:GetClientData(player)end;return result~=nil,result and"Match setup loaded."or"Match setup unavailable.",result elseif action=="GetRoster"then local result=matchSetup:GetRoster(player,payload.TeamId);return result~=nil,result and"Roster loaded."or"Unknown team.",result elseif action=="GetTeams"then local result=matchSetup:GetTeams(player,payload.Country,payload.League);return result~=nil,result and"Teams loaded."or"Invalid country or league.",result elseif action=="SaveSetup"then return matchSetup:Save(player,payload)elseif action=="StartMatch"then return matchSetup:StartMatch(player)elseif action=="WatchMatch"then return matchSetup:WatchMatch(player)elseif action=="StartShootingPractice"then return matchSetup:StartShootingPractice(player,payload) elseif action=="GetWorldCup"then return matchSetup:GetWorldCup(player)elseif action=="PrepareWorldCupTutorial"then return matchSetup:PrepareWorldCupTutorial(player)elseif action=="BeginWorldCup"then return matchSetup:BeginWorldCup(player,tostring(payload.Country or""),payload)elseif action=="ResetWorldCup"then return matchSetup:ResetWorldCup(player)elseif action=="EndWorldCup"then return matchSetup:EndWorldCup(player)elseif action=="ClaimWorldCupRewards"then return matchSetup:ClaimWorldCupRewards(player)elseif action=="ClaimWorldCupQuest"then return matchSetup:ClaimWorldCupQuest(player,tostring(payload.QuestId or ""))elseif action=="StartWorldCupMatch"then return matchSetup:StartWorldCupMatch(player,payload)elseif action=="SimulateWorldCupMatch"then return matchSetup:SimulateWorldCupMatch(player)elseif action=="SimulateRestOfWorldCup"then return matchSetup:SimulateRestOfWorldCup(player)elseif action=="JoinRankedQueue"then
		if player:GetAttribute("VTRInMatch")==true or (tonumber(player:GetAttribute("VTRRankedQueueLockedUntil"))or 0)>os.clock() then
			return{Success=false,Message="Finish the current ranked match first."}
		end
return rankedQueue:Join(player,payload)elseif action=="LeaveRankedQueue"then return rankedQueue:Leave(player)elseif action=="GetRankedQueue"then return true,"Ranked queue status loaded.",rankedQueue:GetStatus(player)elseif action=="JoinFiveVFiveQueue"then return fiveVFiveQueue:Join(player,payload)elseif action=="LeaveFiveVFiveQueue"then return fiveVFiveQueue:Leave(player)elseif action=="RejoinFiveVFive"then return fiveVFiveQueue:Rejoin(player)elseif action=="GetFiveVFiveQueue"then return true,"5v5 queue status loaded.",fiveVFiveQueue:GetStatus(player)elseif action=="GetPlayBuilder"then return fiveVFiveQueue:GetPlayBuilder(player)elseif action=="SavePlayBuilder"then return fiveVFiveQueue:SavePlayBuilder(player,payload)elseif action=="CreateFiveVFiveLobby"then return fiveVFiveQueue:CreateLobby(player,payload)elseif action=="ListFiveVFiveLobbies"then return fiveVFiveQueue:ListLobbies(player,payload.Query)elseif action=="JoinFiveVFiveLobby"then return fiveVFiveQueue:JoinLobby(player,payload)elseif action=="RandomFiveVFiveLobby"then return fiveVFiveQueue:RandomJoin(player,payload)elseif action=="AssignFiveVFiveLobbyPlayer"then return fiveVFiveQueue:AssignLobbyPlayer(player,payload)elseif action=="KickFiveVFiveLobbyPlayer"then return fiveVFiveQueue:KickLobbyPlayer(player,payload)elseif action=="StartFiveVFiveLobby"then return fiveVFiveQueue:StartLobby(player)elseif action=="GetRankedLeaderboards"then return true,"Ranked leaderboards loaded.",rankedProfile:GetLeaderboards()elseif action=="ClaimRankedPathReward"then return rankedProfile:ClaimPathReward(player)elseif action=="DebugCompleteRankedPath"then return rankedProfile:DebugCompleteSevenWinPath(player)elseif action=="ReturnToMenu"then local result=matchSetup:ReturnToMenu(player);return result,result and"Returned to menu."or"No active match.",nil end;return false,"Unsupported match action.",nil end)
		if not ok then
			warn("[VTR MATCH ERROR] "..tostring(success))
			return{Success=false,Message=RunService:IsStudio()and("Match failed: "..tostring(success))or"Match service failed.",Data=nil}
		end
		return{Success=success,Message=message,Data=data}
	end
	Players.PlayerRemoving:Connect(function(player)rankedQueue:PlayerRemoving(player);fiveVFiveQueue:PlayerRemoving(player);campaignAscension:PlayerRemoving(player);if rankedProfile.PlayerRemoving then rankedProfile:PlayerRemoving(player)end;if matchRuntime.PlayerRemoving then matchRuntime:PlayerRemoving(player)else matchSetup:ReturnToMenu(player)end;analytics:PlayerRemoving(player);lastRequest[player] = nil;lastProgressionAction[player]=nil;lastLaunchAction[player]=nil;lastSquadAction[player]=nil;lastPlayerData[player]=nil;lastPackAction[player]=nil;lastInventoryAction[player]=nil;lastDeveloperAction[player]=nil;lastCareerAction[player]=nil;lastMatchAction[player]=nil;packTransactions[player]=nil end)

	-- Public server API for future gameplay systems. Nothing here is exposed as
	-- a client-controlled mutation remote.
	ServerApp.Services = services
	ServerApp.NotificationService = notifications
	ServerApp.LaunchService = launch
	ServerApp.UIResponsivenessDiagnostics = publishDiagnostics
	if GameplayConfig.AutoStartTestMatch then
		local matchTestService = MatchTestService.new()
		matchTestService:Start()
		ServerApp.MatchTestService = matchTestService
	end
	task.defer(function()
		for _, player in Players:GetPlayers() do notifications:Send(player, "VTR 25", "Profile connected to Voltra services.", "Info") end
	end)
	Players.PlayerAdded:Connect(function(player)
		task.delay(1, function()
			if player.Parent == Players then notifications:Send(player, "VTR 25", "Profile connected to Voltra services.", "Info") end
		end)
	end)
end

return ServerApp



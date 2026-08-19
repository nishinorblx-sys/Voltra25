local VTRPendingPackAnimation = require(script.Parent.Parent.Services:WaitForChild("PendingPackAnimationService"))
function VTRSecondHalfNeedsBothReady(readyCount, playerCount, timerExpired)
	if timerExpired then
		return true
	end
	return readyCount>=math.min(2, math.max(1, playerCount or 2))
end
--!strict
local Players=game:GetService("Players")
local RunService=game:GetService("RunService")
local Workspace=game:GetService("Workspace")
local ReplicatedStorage=game:GetService("ReplicatedStorage")
local ServerStorage=game:GetService("ServerStorage")
local TeleportService=game:GetService("TeleportService")
local TweenService=game:GetService("TweenService")
local Config=require(ReplicatedStorage.VTR.Shared.GameplayConfig)
local MovementTuning=require(ReplicatedStorage.VTR.Shared.MovementTuningConfig)
local MovementStatsResolver=require(ReplicatedStorage.VTR.Shared.MovementStatsResolver)
local StaminaConfig=require(ReplicatedStorage.VTR.Shared.StaminaConfig)
local MatchFormatConfig=require(ReplicatedStorage.VTR.Shared.MatchFormatConfig)
local MatchExperienceConfig=require(ReplicatedStorage.VTR.Shared.MatchExperienceConfig)
local DifficultyConfig=require(ReplicatedStorage.VTR.Shared.DifficultyConfig)
local Remotes=require(ReplicatedStorage.VTR.Shared.Remotes)
local PenaltyConfig=require(ReplicatedStorage.VTR.Shared.PenaltyConfig)
local AITacticConfig=require(ReplicatedStorage.VTR.Shared.AITacticConfig)
local AIPlaystyleConfig=require(ReplicatedStorage.VTR.Shared.AIPlaystyleConfig)
local AIPlaystyleResolver=require(ReplicatedStorage.VTR.Shared.AIPlaystyleResolver)
local AIPlayerInstructionConfig=require(ReplicatedStorage.VTR.Shared.AIPlayerInstructionConfig)
local Catalog=require(ReplicatedStorage.VTR.Shared.Catalog)
local TeamDatabase=require(script.Parent.Parent.Data.TeamDatabase)
local TeamSpawnService=require(script.Parent.TeamSpawnService)
local PossessionService=require(script.Parent.PossessionService)
local BallService=require(script.Parent.BallService)
local GoalService=require(script.Parent.GoalService)
local AIService=require(script.Parent.AIService)
local StatsService=require(script.Parent.MatchStatsService)
local RefereeService=require(script.Parent.RefereeService)
local StadiumAnalyzer=require(script.Parent.StadiumAnalyzer)
local TeamControlService=require(script.Parent.TeamControlService)
local ReceiverMovementService=require(script.Parent.ReceiverMovementService)
local OutOfBoundsService=require(script.Parent.OutOfBoundsService)
local SetPieceService=require(script.Parent.SetPieceService)
local KickoffPositionService=require(script.Parent.KickoffPositionService)
local MatchClockService=require(script.Parent.MatchClockService)
local StaminaService=require(script.Parent.StaminaService)
local BallFactoryService=require(script.Parent.BallFactoryService)
local BallCollisionService=require(script.Parent.BallCollisionService)
local BallGroundingService=require(script.Parent.BallGroundingService)
local GoalShotPassThroughService=require(script.Parent.GoalShotPassThroughService)
local MatchAnimationService=require(script.Parent.MatchAnimationService)
local MatchCharacterFactory=require(script.Parent.MatchCharacterFactory)
local GoalkeeperService=require(script.Parent.GoalkeeperService)
local OffsideService=require(script.Parent.OffsideService)
local GameplayLinkDebugService=require(script.Parent.GameplayLinkDebugService)
local PitchConfig=require(script.Parent.PitchConfig)
local PlayBuilderConfig=require(ReplicatedStorage.VTR.Shared.PlayBuilderConfig)
local PlayParkConfig=require(ReplicatedStorage.VTR.Shared.PlayParkConfig)
local GoalModelResolver=require(ReplicatedStorage.VTR.Shared.GoalModelResolver)
local FormationConfig=require(ReplicatedStorage.VTR.Shared.FormationConfig)
local FormationService=require(script.Parent.FormationService)
local CharacterVisibilityService=require(script.Parent.Parent.Services.CharacterVisibilityService)
local DeveloperAccessService=require(script.Parent.Parent.Services.DeveloperAccessService)
local GameplayDebugPolicy=require(script.Parent.GameplayDebugPolicy)
local ReplayRestartGate=require(script.Parent.ReplayRestartGate)
local StoppageSubstitutionService=require(script.Parent.StoppageSubstitutionService)
local Service={};Service.__index=Service
local POST_MATCH_WORLD_CLEANUP_DELAY=8.0
local TUTORIAL_DEFENSE_POSSESSION_HOLD_SECONDS=2
local SHOOTING_PRACTICE_KEEPER_BASELINE={Reaction=1.75,DiveSpeed=1.15,Reach=1.65,Handling=1.65,SaveBias=1}
local function packRarity(definition:any):string
	local odds=definition and definition.Odds or{}
	if(tonumber(odds.Mythic)or 0)>0 then return"Mythic"end
	if(tonumber(odds.Icon)or 0)>0 then return"Icon"end
	if(tonumber(odds.Legendary)or 0)>0 then return"Legendary"end
	if(tonumber(odds.Elite)or 0)>0 then return"Elite"end
	if(tonumber(odds.Rare)or 0)>0 then return"Rare"end
	if(tonumber(odds.Gold)or 0)>0 then return"Gold"end
	if(tonumber(odds.Silver)or 0)>0 then return"Silver"end
	return"Common"
end
local function rankedPackChoices():{any}
	local choices={}
	for id,definition in Catalog.Packs do
		if definition.PriceCoins and definition.PriceCoins>0 and not string.find(id,"starter",1,true)and id~="voltage_standard"and id~="elite_electrum"then
			table.insert(choices,{PackId=id,Name=definition.Name,Rarity=packRarity(definition)})
		end
	end
	table.sort(choices,function(a,b)return tostring(a.PackId)<tostring(b.PackId)end)
	return choices
end
local function attackSignForSide(session:any,side:string):number
	local playSigns=session and session.World and session.World.PlayAttackSigns
	local playSign=playSigns and tonumber(playSigns[side])
	if playSign then return playSign>=0 and 1 or-1 end
	local half=session.Clock and session.Clock:Payload().Half or 1
	if side=="Home"then return half>=2 and 1 or-1 end
	return half>=2 and-1 or 1
end
local function pitchOptionsForSession(session:any):any
	return{
		PitchCFrame=session.World.PitchCFrame,
		Width=session.World.Width,
		Length=session.World.Length,
		AttackSigns={
			Home=attackSignForSide(session,"Home"),
			Away=attackSignForSide(session,"Away"),
		},
	}
end
local function isFinalThirdForTeam(session:any,side:string,position:Vector3):boolean
	if not session or not session.World then return false end
	local pitchPosition=PitchConfig.WorldToTeamPitchPosition(position,side,pitchOptionsForSession(session))
	return pitchPosition.Z>=PitchConfig.Zones.FinalThird.ZMin
end
local function kickoffDebugEnabled():boolean
	return Workspace:GetAttribute("VTRKickoffDebug")==true and(RunService:IsStudio()or game.PrivateServerId~="")
end
local function debugKickoff(message:string,...:any)
	if kickoffDebugEnabled()then print("[VTR KICKOFF][Runtime] "..message,...)end
end
local function setServerNetworkOwner(part:BasePart?):boolean
	if not part or not part:IsA("BasePart")or not part:IsDescendantOf(Workspace)then return false end
	local ok=pcall(function()part:SetNetworkOwner(nil)end)
	return ok
end
local function syncSessionBall(session:any):BasePart?
	local ball=session and session.World and session.World.Ball
	if not ball or not ball.Parent then return nil end
	if session.Possession then session.Possession.Ball=ball end
	if session.BallService then
		session.BallService.Ball=ball
		if session.BallService.Curve then session.BallService.Curve.Ball=ball end
		if session.Ranked==true and session.BallService.PassReception then session.BallService.PassReception.Ball=ball end
	end
	if session.TeamControl then
		session.TeamControl.Ball=ball
		if session.Ranked==true and session.TeamControl.Reception then session.TeamControl.Reception.Ball=ball end
	end
	if session.Grounding then session.Grounding.Ball=ball end
	if session.Goals then session.Goals.Ball=ball end
	if session.Goalkeepers then session.Goalkeepers.Ball=ball end
	if session.OutOfBounds then session.OutOfBounds.Ball=ball end
	if session.AI then session.AI.Ball=ball end
	if session.SetPieces and session.SetPieces.World then session.SetPieces.World.Ball=ball end
	return ball
end
local function broadcast(remote:RemoteEvent,session:any,payload:any)
	for _,participant in session.Players or{session.Player}do if participant.Parent==Players then remote:FireClient(participant,payload)end end
end
local function allParticipantsReady(session:any,field:string):boolean
	local ready=session[field]
	if type(ready)~="table"then return false end
	local count=0
	for _,participant in session.ExpectedParticipants or session.Players or{session.Player}do
		if participant.Parent==Players then
			count+=1
			if ready[participant]~=true then return false end
		end
	end
	local expected=session.ExpectedParticipants
	return count>0 and(type(expected)~="table"or count==#expected)
end

local function rankedStatePayload(session:any,player:Player,reason:string):any
	local world=session.World
	local clock=session.Clock and session.Clock:Payload()or{}
	local active=session.TeamControl and session.TeamControl:GetActive(player)or nil
	return{Type="RankedLiveState",Reason=reason,Ranked=true,MatchSessionId=world.Folder.Name,World=world.Folder,WorldName=world.Folder.Name,Ball=world.Ball,BallId=world.Ball:GetAttribute("VTRMatchBallId"),ControlledSide=session.PlayerSides[player],ActivePlayer=active,Home=session.MatchStartPayloads[player]and session.MatchStartPayloads[player].Home,Away=session.MatchStartPayloads[player]and session.MatchStartPayloads[player].Away,TeamModels=session.Teams,PitchCFrame=world.PitchCFrame,PitchWidth=world.Width,PitchLength=world.Length,Phase=session.Phase,HomeScore=world.HomeScore.Value,AwayScore=world.AwayScore.Value,Clock=clock}
end
function Service:_syncRankedKickoffControl(session:any, reason:string?)
	if not session or session.Ranked~=true or not session.World then return end
	local ball=syncSessionBall(session)
	local participants=session.ExpectedParticipants or session.Players or{session.Player}
	for _,participant in participants do
		if participant and participant.Parent==Players then
			local active=session.TeamControl and session.TeamControl:GetActive(participant)or nil
			if active and active.Parent then
				self.State:FireClient(participant,{Type="ActivePlayer",Model=active,Name=active:GetAttribute("DisplayName"),Position=active:GetAttribute("position"),Reason=reason or"RankedKickoffControlSync",Ball=ball,ForceControl=true})
			end
			if ball and ball.Parent then
				self.State:FireClient(participant,{Type="PlayBallReady",Ball=ball,Position=ball.Position,BallId=ball:GetAttribute("VTRMatchBallId")})
			end
			self.State:FireClient(participant,{Type="Phase",Phase=session.Phase or"IN PLAY"})
			if session.World.Ball then
				self.State:FireClient(participant,rankedStatePayload(session,participant,reason or"RankedKickoffControlSync"))
			end
		end
	end
end
function Service:_queueRankedKickoffControlSync(session:any, reason:string?)
	if not session or session.Ranked~=true then return end
	local syncReason=reason or"RankedKickoffControlSync"
	self:_syncRankedKickoffControl(session,syncReason)
	for _,delaySeconds in{.25,.85,1.5}do
		task.delay(delaySeconds,function()
			if session.Ended or session.Ranked~=true or session.Running~=true then return end
			self:_syncRankedKickoffControl(session,syncReason.."Delayed")
		end)
	end
end
local function presentationStopped(session:any):boolean
	return session.Ended==true or session.PrematchSkipped==true or session.PresentationFinished==true
end
local function developmentAccess(player:Player):boolean
	return(RunService:IsStudio()or game.PrivateServerId~="")and DeveloperAccessService.IsAuthorized(player)
end
local function aiLabAccess(player:Player):boolean
	if DeveloperAccessService.IsLabDeveloper then return DeveloperAccessService.IsLabDeveloper(player) end
	return developmentAccess(player)
end
local function worldCupSession(session:any):boolean
	local setup=session and session.Setup or{}
	return session and session.PrivateWorldCupMatch==true or setup.WorldCup==true or setup.WorldCupSolo==true or setup.WorldCupOnboarding==true or setup.WorldCupTutorial==true or tostring(setup.Competition or"")=="WorldCup"
end
local function matchMode(session:any):string
	if session.Ranked then return"Ranked"end
	if session.FiveVFive then return"Play"end
	if session.ShootingPractice then return"ShootingPractice"end
	if worldCupSession(session)then return"WorldCup"end
	if session.Setup and session.Setup.CampaignAscension==true then return"Campaign"end
	return"Custom"
end
local function delayUnpaused(session:any,seconds:number,callback:() -> ())
	task.spawn(function()
		local remaining=math.max(0,seconds)
		while remaining>0 do
			if session.Ended then return end
			local step=math.min(.1,remaining)
			task.wait(step)
			if not session.Paused then remaining-=step end
		end
		if not session.Ended then callback()end
	end)
end
local function sanitizeRuntimeTactics(payload:any):any
	if type(payload)=="table"and payload.Tactics~=nil then
		return AIPlaystyleResolver.ResolveTactics(payload,nil)
	end
	local normalized=AITacticConfig.Normalize(payload)
	if type(payload)=="table"then
		local function clone(value:any):any
			if type(value)~="table"then return value end
			local result={}
			for key,child in pairs(value)do result[key]=clone(child)end
			return result
		end
		local builtIn=AIPlaystyleConfig.ResolveBuiltIn(payload.PlaystyleId or payload.PlaystyleName or payload.PresetId)
		if builtIn then
			normalized.PlaystyleId=builtIn.PlaystyleId
			normalized.PlaystyleVersion=builtIn.Version
			normalized.PlaystyleName=builtIn.Name
			normalized.PlaystyleStatus=builtIn.Status
			normalized.PassRules=clone(builtIn.PassRules)
			normalized.PositioningRules=clone(builtIn.PositioningRules)
			normalized.PressRules=clone(builtIn.PressRules)
			normalized.RoleInstructions=clone(builtIn.RoleInstructions)
			normalized.SequenceRules=clone(builtIn.SequenceRules)
			normalized.MetricsTargets=clone(builtIn.MetricsTargets)
		end
		for _,key in ipairs({"Formation","PlaystyleId","PlaystyleVersion","PlaystyleName","PlaystyleStatus","PassRules","PositioningRules","PressRules","RoleInstructions","SequenceRules","MetricsTargets"})do
			if payload[key]~=nil then normalized[key]=payload[key]end
		end
	end
	return normalized
end
local function liveInstructionKey(model:Model):string
	local cardId=tostring(model:GetAttribute("VTRInstructionCardId")or"")
	if cardId~=""then return"card:"..cardId end
	return"model:"..model.Name
end
local function snapshotLiveInstructions(team:{Model}?):any
	local output={}
	for _,model in team or{}do
		local role=tostring(model:GetAttribute("position")or"")
		local current=AIPlayerInstructionConfig.Normalize({OffBall=model:GetAttribute("VTRAttackInstruction"),Defending=model:GetAttribute("VTRDefensiveInstruction")},role)
		output[liveInstructionKey(model)]={CardId=tostring(model:GetAttribute("VTRInstructionCardId")or""),ModelName=model.Name,Name=tostring(model:GetAttribute("DisplayName")or model.Name),Position=role,OffBall=current.OffBall,Defending=current.Defending}
	end
	return output
end
local function applyLiveInstructions(team:{Model}?,incoming:any):(boolean,any)
	if type(incoming)~="table"then return false,snapshotLiveInstructions(team)end
	local byKey={}
	local byCard={}
	local byName={}
	for _,model in team or{}do
		byKey[liveInstructionKey(model)]=model
		local cardId=tostring(model:GetAttribute("VTRInstructionCardId")or"")
		if cardId~=""then byCard[cardId]=model end
		byName[model.Name]=model
	end
	local changed=false
	for key,value in pairs(incoming)do
		if type(value)~="table"then continue end
		local model=byKey[tostring(key)] or byCard[tostring(value.CardId or"")] or byName[tostring(value.ModelName or"")]
		if model then
			local role=tostring(model:GetAttribute("position")or"")
			local normalized=AIPlayerInstructionConfig.Normalize({OffBall=value.OffBall,Defending=value.Defending},role)
			if tostring(model:GetAttribute("VTRAttackInstruction")or"")~=normalized.OffBall or tostring(model:GetAttribute("VTRDefensiveInstruction")or"")~=normalized.Defending then
				model:SetAttribute("VTRAttackInstruction",normalized.OffBall)
				model:SetAttribute("VTRDefensiveInstruction",normalized.Defending)
				model:SetAttribute("AIInstructionOffBall",normalized.OffBall)
				model:SetAttribute("AIInstructionDefending",normalized.Defending)
				model:SetAttribute("AIInstructionEffect","ManagerInstructionApplied")
				changed=true
			end
		end
	end
	return changed,snapshotLiveInstructions(team)
end
local function getGoalkeeper(team:{Model}?):Model?
	if not team then return nil end
	for _,model in team do
		if tostring(model:GetAttribute("position"))=="GK"then return model end
	end
	return nil
end
local function modelRoot(model:Model?):BasePart?
	return model and model:FindFirstChild("HumanoidRootPart")::BasePart?
end
local function easeInOut(t:number):number
	return t<.5 and 2*t*t or 1-((-2*t+2)^2)/2
end
local function lookAtFlat(position:Vector3,target:Vector3):CFrame
	local flat=Vector3.new(target.X,position.Y,target.Z)
	if (flat-position).Magnitude<.05 then flat=position+Vector3.zAxis end
	return CFrame.lookAt(position,flat)
end
local function safeReturnCFrame(state:any):CFrame
	if state and typeof(state.ReturnCFrame)=="CFrame" then return state.ReturnCFrame + Vector3.new(0,3,0) end
	local spawn=Workspace:FindFirstChildWhichIsA("SpawnLocation",true)
	if spawn then return spawn.CFrame + Vector3.new(0,5,0) end
	return CFrame.new(0,18,0)
end
local function markerCFrame(name:string):CFrame?
	local marker=Workspace:FindFirstChild(name) or Workspace:FindFirstChild(name,true)
	if not marker then return nil end
	if marker:IsA("BasePart")then return marker.CFrame end
	if marker:IsA("Model")then return marker:GetPivot()end
	if marker:IsA("Attachment")then return marker.WorldCFrame end
	return nil
end
local PLAY_LOBBY_LAYOUT_NAME="VOLTRA_PLAY_LOBBY_LAYOUT"
local PLAY_LOBBY_LAYOUT_NAMES={"VOLTRA_PLAY_LOBBY_LAYOUT","VOLTRA_PLAY_LOBBY_LAYOU"}
local PLAY_ACTIVE_PARK_NAME="VTR_ACTIVE_PLAY_PARK"
local PLAY_STREET_MODEL_NAMES={"VoltraStreetDistrict","VoltraStreetDisctric","VoltraStreetDisctrict","VOLTRA_STREET_DISTRICT"}
local PLAY_FORCED_PARK_MODEL="VoltraStreetDistrict"
local PLAY_PARK_ALIASES={
	VoltraStreetDisctrict={"VoltraStreetDisctrict","VoltraStreetDisctric","VoltraStreetDistrict","VOLTRA_STREET_DISTRICT"},
	VoltraStreetDisctric={"VoltraStreetDisctric","VoltraStreetDisctrict","VoltraStreetDistrict","VOLTRA_STREET_DISTRICT"},
	VoltraStreetDistrict={"VoltraStreetDistrict","VoltraStreetDisctric","VoltraStreetDisctrict","VOLTRA_STREET_DISTRICT"},
}
local function firstBasePartNamed(root:Instance?,name:string):BasePart?
	local found=root and root:FindFirstChild(name,true)
	return found and found:IsA("BasePart") and found or nil
end
local function firstInstanceNamed(root:Instance?,name:string):Instance?
	if not root then return nil end
	if root.Name==name and (root:IsA("Model")or root:IsA("BasePart"))then return root end
	for _,item in root:GetDescendants()do
		if item.Name==name and item:IsA("Model")then return item end
	end
	local bestPart:BasePart?=nil
	local bestArea=-math.huge
	for _,item in root:GetDescendants()do
		if item.Name==name and item:IsA("BasePart")then
			local area=math.max(item.Size.X,item.Size.Z)*math.min(item.Size.X,item.Size.Z)
			if area>bestArea then
				bestArea=area
				bestPart=item
			end
		end
	end
	return bestPart
end
local function findPlayLayout(root:Instance?):Instance?
	for _,name in PLAY_LOBBY_LAYOUT_NAMES do
		local found=root and root:FindFirstChild(name,true)or Workspace:FindFirstChild(name,true)
		if found and (found:IsA("Folder")or found:IsA("Model"))then return found end
	end
	return nil
end
local function playStreetRoot():Instance?
	local active=Workspace:FindFirstChild(PLAY_ACTIVE_PARK_NAME)
	if active then return active end
	for _,name in PLAY_STREET_MODEL_NAMES do
		local found=Workspace:FindFirstChild(name,true)
		if found then return found end
	end
	return nil
end
local function choosePlayPark(setup:any):any
	local configured=PlayParkConfig.ByModelName(PLAY_FORCED_PARK_MODEL)
	if configured then return configured end
	return{Id="voltra_park",Name="VOLTRA PARK",ModelName=PLAY_FORCED_PARK_MODEL,Aliases={"VoltraStreetDisctric","VoltraStreetDisctrict","VOLTRA_STREET_DISTRICT"},Image="rbxassetid://137541635874765"}
end
local function playParkNameCandidates(modelName:string):{string}
	local names={}
	local seen={}
	local function add(name:any)
		name=tostring(name or "")
		if name~=""and not seen[name]then
			seen[name]=true
			table.insert(names,name)
		end
	end
	add(modelName)
	for _,alias in PLAY_PARK_ALIASES[modelName]or{}do add(alias)end
	return names
end
local function findPlayParkSource(modelName:string):Instance?
	local candidates=playParkNameCandidates(modelName)
	local containers={ReplicatedStorage:FindFirstChild("Parks"),ServerStorage:FindFirstChild("Parks"),Workspace:FindFirstChild("Parks"),ReplicatedStorage:FindFirstChild("VoltraFields"),ServerStorage:FindFirstChild("VoltraFields"),Workspace:FindFirstChild("VoltraFields"),ReplicatedStorage,ServerStorage,Workspace}
	for _,container in containers do
		if container then
			for _,name in candidates do
				local found=container:FindFirstChild(name,true)
				if found and found.Name~=PLAY_ACTIVE_PARK_NAME and (found:IsA("Model")or found:IsA("Folder"))then
					return found
				end
			end
		end
	end
	return nil
end
local function preparePlayPark(setup:any):Instance?
	for _,name in PLAY_LOBBY_LAYOUT_NAMES do
		local oldLayout=Workspace:FindFirstChild(name,true)
		if oldLayout and oldLayout:GetAttribute("GeneratedFromStreetModel")==true then oldLayout:Destroy()end
	end
	local park=choosePlayPark(setup)
	setup.PlayParkModel=park.ModelName
	setup.PlayParkName=park.Name
	setup.PlayParkImage=park.Image
	local old=Workspace:FindFirstChild(PLAY_ACTIVE_PARK_NAME)
	local source=findPlayParkSource(park.ModelName)
	if not source then
		source=findPlayParkSource(PLAY_FORCED_PARK_MODEL)
	end
	if not source then
		if old then return old end
		warn("[VTR PLAY] Park source missing for "..tostring(park.ModelName)..". Expected one of: "..table.concat(playParkNameCandidates(park.ModelName),", "))
		return nil
	end
	if old then old:Destroy()end
	local clone=source:Clone()
	clone.Name=PLAY_ACTIVE_PARK_NAME
	clone.Parent=Workspace
	return clone
end
local function pitchFrameFromPart(pitch:BasePart):(CFrame,number,number)
	local rawSize=pitch.Size
	local pitchCFrame=pitch.CFrame
	if rawSize.X>rawSize.Z then pitchCFrame=pitchCFrame*CFrame.Angles(0,math.rad(90),0)end
	local topCenter=pitch.Position+pitch.CFrame.UpVector*(pitch.Size.Y*.5)
	pitchCFrame=CFrame.fromMatrix(topCenter,pitchCFrame.RightVector,pitch.CFrame.UpVector,pitchCFrame.LookVector)
	return pitchCFrame,math.min(rawSize.X,rawSize.Z),math.max(rawSize.X,rawSize.Z)
end
local function pitchFrameFromInstance(pitch:Instance):(CFrame,number,number)
	if pitch:IsA("Model")then
		local rawCFrame,rawSize=pitch:GetBoundingBox()
		local pitchCFrame=rawCFrame
		if rawSize.X>rawSize.Z then pitchCFrame=pitchCFrame*CFrame.Angles(0,math.rad(90),0)end
		local topCenter=rawCFrame.Position+rawCFrame.UpVector*(rawSize.Y*.5)
		pitchCFrame=CFrame.fromMatrix(topCenter,pitchCFrame.RightVector,rawCFrame.UpVector,pitchCFrame.LookVector)
		return pitchCFrame,math.min(rawSize.X,rawSize.Z),math.max(rawSize.X,rawSize.Z)
	end
	if pitch:IsA("BasePart")then
		return pitchFrameFromPart(pitch)
	end
	return CFrame.new(),Config.Pitch.Width,Config.Pitch.Length
end
local function hidePlayLobbyLayout(layout:Instance?)
	if not layout then return end
	local pitchRoot=firstInstanceNamed(layout,"Pitch")or firstInstanceNamed(playStreetRoot(),"Pitch")
	for _,item in layout:GetDescendants()do
		if item:IsA("BasePart")then
			if item.Name=="Pitch" or item:GetAttribute("VTRPlayPitch")==true or (pitchRoot and item:IsDescendantOf(pitchRoot))then continue end
			item.Transparency=1
			item.CanCollide=false
			item.CanTouch=false
			item.CanQuery=false
		elseif item:IsA("BillboardGui")or item:IsA("SurfaceGui")then
			item.Enabled=false
		end
	end
end
local function makePlayLayoutMarker(parent:Instance,name:string,pitchCFrame:CFrame,localPosition:Vector3,side:string?,mode:number?,slotIndex:number?,role:string?):BasePart
	local marker=Instance.new("Part")
	marker.Name=name
	marker.Anchored=true
	marker.CanCollide=false
	marker.CanTouch=false
	marker.CanQuery=false
	marker.Transparency=1
	marker.Size=Vector3.new(1,1,1)
	marker.CFrame=CFrame.new(pitchCFrame:PointToWorldSpace(localPosition))
	if side then marker:SetAttribute("Team",side)end
	if mode then marker:SetAttribute("Mode",mode)end
	if slotIndex then marker:SetAttribute("SlotIndex",slotIndex)end
	if role then marker:SetAttribute("Role",role)end
	marker.Parent=parent
	return marker
end
local function populatePlayLayoutMarkers(layout:Instance,pitch:Instance,pitchCFrame:CFrame,width:number,length:number)
	if layout:FindFirstChild("Markers")then return end
	local rawCFrame,rawSize
	if pitch:IsA("Model")then
		rawCFrame,rawSize=pitch:GetBoundingBox()
	else
		local part=pitch::BasePart
		rawCFrame,rawSize=part.CFrame,part.Size
	end
	local topY=rawCFrame.Position.Y+rawSize.Y*.5
	local markerY=topY+2.85-pitchCFrame.Position.Y
	local ballY=topY+1.45-pitchCFrame.Position.Y
	local lengthPad=math.max(6,length*.035)
	local widthPad=math.max(5,width*.05)
	local halfWidth=math.max(18,width*.5-widthPad)
	local halfLength=math.max(30,length*.5-lengthPad)
	local markerFolder=Instance.new("Folder")
	markerFolder.Name="Markers"
	markerFolder.Parent=layout
	makePlayLayoutMarker(markerFolder,"MatchBall",pitchCFrame,Vector3.new(0,ballY,0))
	makePlayLayoutMarker(markerFolder,"Home_AI_GK",pitchCFrame,Vector3.new(0,markerY,halfLength-math.max(6,length*.055)),"Home",nil,nil,"GK")
	makePlayLayoutMarker(markerFolder,"Away_AI_GK",pitchCFrame,Vector3.new(0,markerY,-halfLength+math.max(6,length*.055)),"Away",nil,nil,"GK")
	local modeSlots={
		[1]={Home={{0,-10,"ST"}},Away={{0,10,"ST"}}},
		[2]={Home={{-halfWidth*.24,-18,"LM"},{halfWidth*.24,-10,"ST"}},Away={{halfWidth*.24,18,"LM"},{-halfWidth*.24,10,"ST"}}},
		[3]={Home={{0,-halfLength*.36,"CB"},{-halfWidth*.25,-18,"CM"},{halfWidth*.25,-9,"ST"}},Away={{0,halfLength*.36,"CB"},{halfWidth*.25,18,"CM"},{-halfWidth*.25,9,"ST"}}},
		[4]={Home={{-halfWidth*.26,-halfLength*.38,"LB"},{halfWidth*.26,-halfLength*.38,"RB"},{-halfWidth*.22,-18,"CM"},{halfWidth*.22,-9,"ST"}},Away={{halfWidth*.26,halfLength*.38,"LB"},{-halfWidth*.26,halfLength*.38,"RB"},{halfWidth*.22,18,"CM"},{-halfWidth*.22,9,"ST"}}},
		[5]={Home={{0,-halfLength*.55,"CB"},{-halfWidth*.38,-halfLength*.24,"LW"},{0,-halfLength*.18,"CM"},{halfWidth*.38,-halfLength*.24,"RW"},{0,-9,"ST"}},Away={{0,halfLength*.55,"CB"},{halfWidth*.38,halfLength*.24,"LW"},{0,halfLength*.18,"CM"},{-halfWidth*.38,halfLength*.24,"RW"},{0,9,"ST"}}},
	}
	for mode,sides in pairs(modeSlots)do
		local modeFolder=Instance.new("Folder")
		modeFolder.Name=tostring(mode).."v"..tostring(mode)
		modeFolder.Parent=markerFolder
		for side,slots in pairs(sides)do
			for index,slot in ipairs(slots)do
				makePlayLayoutMarker(modeFolder,string.format("%s_%dv%d_P%d_%s",side,mode,mode,index,slot[3]),pitchCFrame,Vector3.new(slot[1],markerY,slot[2]),side,mode,index,slot[3])
			end
		end
	end
end
local function syncPlayLayoutGoalGeometry(layout:Instance,root:Instance?,pitchCFrame:CFrame,width:number,length:number):number
	local maxGoalZ=math.max(1,length*.5)
	for _,name in{"HomeGoal","AwayGoal","HomeDetection","AwayDetection"}do
		local part=firstBasePartNamed(root,name)or firstBasePartNamed(layout,name)
		if part then
			layout:SetAttribute(name,part:GetFullName())
			local localPosition=pitchCFrame:PointToObjectSpace(part.Position)
			maxGoalZ=math.max(maxGoalZ,math.abs(localPosition.Z))
		end
	end
	local adjustedLength=math.max(length,maxGoalZ*2)
	layout:SetAttribute("PitchWidth",width)
	layout:SetAttribute("PitchLength",adjustedLength)
	return adjustedLength
end
local function analyzePlayStreetModel():Instance?
	local root=playStreetRoot()
	local pitch=firstInstanceNamed(root,"Pitch")
	if not root or not pitch then return nil end
	local old=findPlayLayout(root)or findPlayLayout(Workspace)
	local layout=old and (old:IsA("Folder")or old:IsA("Model")) and old or nil
	if not layout then
		layout=Instance.new("Folder")
		layout.Name=PLAY_LOBBY_LAYOUT_NAME
		layout.Parent=Workspace
	end
	local pitchCFrame,width,length=pitchFrameFromInstance(pitch)
	layout:SetAttribute("PitchPart",pitch:GetFullName())
	layout:SetAttribute("PitchCFrame",pitchCFrame)
	layout:SetAttribute("PitchWidth",width)
	layout:SetAttribute("PitchLength",length)
	layout:SetAttribute("AnalyzedRoot",root:GetFullName())
	layout:SetAttribute("GeneratedFromStreetModel",true)
	length=syncPlayLayoutGoalGeometry(layout,root,pitchCFrame,width,length)
	populatePlayLayoutMarkers(layout,pitch,pitchCFrame,width,length)
	hidePlayLobbyLayout(layout)
	return layout
end
local instanceFromFullName:any
local function playLobbyLayout():Instance?
	local root=playStreetRoot()
	local layout=findPlayLayout(root)or findPlayLayout(Workspace)
	if layout and (layout:IsA("Folder")or layout:IsA("Model"))then
		local pitch=firstInstanceNamed(layout,"Pitch")or firstInstanceNamed(root,"Pitch")or instanceFromFullName(layout:GetAttribute("PitchPart"))
		if pitch and (pitch:IsA("BasePart")or pitch:IsA("Model"))then
			local pitchCFrame,width,length=pitchFrameFromInstance(pitch)
			layout:SetAttribute("PitchPart",pitch:GetFullName())
			layout:SetAttribute("PitchCFrame",pitchCFrame)
			layout:SetAttribute("PitchWidth",width)
			layout:SetAttribute("PitchLength",length)
			layout:SetAttribute("AnalyzedRoot",(root or pitch.Parent or Workspace):GetFullName())
			syncPlayLayoutGoalGeometry(layout,root or layout,pitchCFrame,width,length)
		end
		if typeof(layout:GetAttribute("PitchCFrame"))=="CFrame"then
			hidePlayLobbyLayout(layout)
			return layout
		end
	end
	return analyzePlayStreetModel()
end
local function childMarker(layout:Instance?,name:string):BasePart?
	if not layout then return nil end
	local markerRoot=layout:FindFirstChild("Markers")
	local marker=markerRoot and markerRoot:FindFirstChild(name) or nil
	if marker and marker:IsA("BasePart")then return marker end
	marker=markerRoot and markerRoot:FindFirstChild(name,true) or nil
	if marker and marker:IsA("BasePart")then return marker end
	marker=layout:FindFirstChild(name,true)
	return marker and marker:IsA("BasePart") and marker or nil
end
local function childMarkerAny(layout:Instance?,names:{string}):BasePart?
	for _,name in names do
		local marker=childMarker(layout,name)
		if marker then return marker end
	end
	return nil
end
function instanceFromFullName(fullName:any):Instance?
	local path=tostring(fullName or "")
	if path==""then return nil end
	local current:Instance?=game
	for token in string.gmatch(path,"[^%.]+")do
		if token=="game"then
			current=game
		elseif token=="Workspace"or token=="workspace"then
			current=Workspace
		elseif current then
			current=current:FindFirstChild(token)
		end
		if not current then return nil end
	end
	return current
end
local function playGoalPart(layout:Instance?,side:string):BasePart?
	if not layout then return nil end
	local name=side=="Away"and"AwayGoal"or"HomeGoal"
	local fromAttribute=instanceFromFullName(layout:GetAttribute(name))
	if fromAttribute and fromAttribute:IsA("BasePart")then return fromAttribute end
	return firstBasePartNamed(layout,name)or firstBasePartNamed(playStreetRoot(),name)
end
local function playKeeperMarker(layout:Instance?,side:string):BasePart?
	if not layout then return nil end
	return childMarkerAny(layout,{side.."_AI_GK",side.."_GK",side.."_Keeper",side.."AIKeeper",side.."Goalkeeper"})
end
local function configurePlayLobbyCollision(layout:Instance)
	local root=instanceFromFullName(layout:GetAttribute("AnalyzedRoot"))or playStreetRoot()
	if root then BallCollisionService.ApplyWorld(root)end
	local pitch=instanceFromFullName(layout:GetAttribute("PitchPart"))or firstInstanceNamed(root,"Pitch")
	local function isPitchPart(part:BasePart):boolean
		return part.Name=="Pitch" or part:GetAttribute("VTRPlayPitch")==true or (pitch and part:IsDescendantOf(pitch))
	end
	local function isBounceWallPart(part:BasePart):boolean
		if string.lower(part.Name)=="bouncewalls" or part:GetAttribute("VTRPlayBounceWall")==true then return true end
		local current=part.Parent
		while current and current~=root and current~=Workspace do
			if string.lower(current.Name)=="bouncewalls" or current:GetAttribute("VTRPlayBounceWall")==true then return true end
			current=current.Parent
		end
		return false
	end
	if root then
		for _,part in root:GetDescendants()do
			if part:IsA("BasePart") then
				local lower=string.lower(part.Name)
				local isGoalPart=part.Name=="HomeGoal" or part.Name=="AwayGoal" or string.find(lower,"goal",1,true)~=nil or string.find(lower,"net",1,true)~=nil
				local isDetector=part.Name=="HomeDetection" or part.Name=="AwayDetection" or part:GetAttribute("VTRGoalDetector")==true or part:GetAttribute("VTRGoalRegister")==true or string.find(lower,"detection",1,true)~=nil or string.find(lower,"goalregister",1,true)~=nil or string.find(lower,"goalsensor",1,true)~=nil or string.find(lower,"goaltrigger",1,true)~=nil
				if isBounceWallPart(part) then
					part:SetAttribute("VTRPlayBounceWall",true)
					part.CollisionGroup="BounceWalls"
					part.Anchored=true
					part.CanCollide=true
					part.CanTouch=true
					part.CanQuery=true
					part.Color=Color3.fromRGB(0,85,255)
					part.Transparency=0
					part.Material=Enum.Material.ForceField
					part.CustomPhysicalProperties=PhysicalProperties.new(.7,.15,.72,1,100)
				elseif isPitchPart(part) then
					part.CollisionGroup="Pitch"
					part.CanCollide=true
					part.CanTouch=true
					part.CanQuery=true
				elseif isDetector then
					part:SetAttribute("VTRGoalDetector",true)
					part.CollisionGroup="GoalDetector"
					part.CanCollide=false
					part.CanTouch=false
					part.CanQuery=true
				elseif not isGoalPart then
					part.CollisionGroup="Stadium"
					part.CanCollide=false
					part.CanTouch=false
					part.CanQuery=false
				end
			end
		end
	end
	if pitch and pitch:IsA("BasePart")then
		pitch.CollisionGroup="Pitch";pitch.CanCollide=true;pitch.CanTouch=true;pitch.CanQuery=true
	elseif pitch and pitch:IsA("Model")then
		for _,part in pitch:GetDescendants()do
			if part:IsA("BasePart")then
				part.CollisionGroup="Pitch";part.CanCollide=true;part.CanTouch=true;part.CanQuery=true
			end
		end
	end
	for _,name in{"HomeGoal","AwayGoal"}do
		local goal=instanceFromFullName(layout:GetAttribute(name))or firstBasePartNamed(root,name)
		if goal and goal:IsA("BasePart")then
			goal.CanCollide=false;goal.CanTouch=false;goal.CanQuery=true
		end
	end
	for _,name in{"HomeDetection","AwayDetection"}do
		local detector=instanceFromFullName(layout:GetAttribute(name))or firstBasePartNamed(root,name)
		if detector and detector:IsA("BasePart")then
			detector.Transparency=1;detector.CollisionGroup="GoalDetector";detector.CanCollide=false;detector.CanTouch=false;detector.CanQuery=true;detector:SetAttribute("VTRGoalDetector",true)
		end
	end
end
local function playPitchFrame(layout:Instance):(CFrame,number,number)
	local pitch=instanceFromFullName(layout:GetAttribute("PitchPart"))
	local pitchCFrame=layout:GetAttribute("PitchCFrame")
	local width=tonumber(layout:GetAttribute("PitchWidth"))
	local length=tonumber(layout:GetAttribute("PitchLength"))
	if pitch and (pitch:IsA("BasePart")or pitch:IsA("Model"))then
		pitchCFrame,width,length=pitchFrameFromInstance(pitch)
	end
	return typeof(pitchCFrame)=="CFrame" and pitchCFrame or CFrame.new(),width or Config.Pitch.Width,length or Config.Pitch.Length
end
local function playPitchSurfacePosition(layout:Instance,position:Vector3,height:number):Vector3
	local pitchCFrame,width,length=playPitchFrame(layout)
	if typeof(pitchCFrame)=="CFrame"then
		local localPoint=pitchCFrame:PointToObjectSpace(position)
		local function clampAxis(value:number,size:number):number
			local half=math.max(tonumber(size)or 0,0)*.5
			local inset=math.min(1,math.max(half-.05,0))
			local min=-half+inset
			local max=half-inset
			if max<min then return 0 end
			return math.clamp(value,min,max)
		end
		return pitchCFrame:PointToWorldSpace(Vector3.new(clampAxis(localPoint.X,width),math.max(height,.2),clampAxis(localPoint.Z,length)))
	end
	return position+Vector3.new(0,height,0)
end
local function liftModelOntoPlayPitch(layout:Instance,model:Model?,surfacePosition:Vector3)
	if not model then return end
	local root=modelRoot(model)
	if not root then return end
	local boxCFrame,boxSize=model:GetBoundingBox()
	local bottomY=boxCFrame.Position.Y-boxSize.Y*.5
	local desiredBottomY=surfacePosition.Y+.08
	if bottomY<desiredBottomY then
		model:PivotTo(model:GetPivot()+Vector3.new(0,desiredBottomY-bottomY,0))
		root.AssemblyLinearVelocity=Vector3.zero
		root.AssemblyAngularVelocity=Vector3.zero
	end
end
local function enforcePlayPitchFloor(session:any)
	if not session or session.FiveVFive~=true then return end
	local layout=session.World and session.World.PlayLobbyLayout
	if not layout then return end
	local pitchCFrame=playPitchFrame(layout)
	for _,model in session.Models or{}do
		local root=modelRoot(model)
		if not root then continue end
		local humanoid=model:FindFirstChildOfClass("Humanoid")
		local clearance=math.max(2.85,(tonumber(humanoid and humanoid.HipHeight)or 0)+root.Size.Y*.5+.15)
		local localRoot=pitchCFrame:PointToObjectSpace(root.Position)
		-- Use the stable root height, not the animated rig bounding box. Limb
		-- movement changes the box every frame and previously caused repeated pivots.
		if localRoot.Y<clearance-.65 then
			local targetPosition=playPitchSurfacePosition(layout,root.Position,clearance)
			local forward=Vector3.new(root.CFrame.LookVector.X,0,root.CFrame.LookVector.Z)
			if forward.Magnitude<.05 then forward=Vector3.zAxis end
			model:PivotTo(CFrame.lookAt(targetPosition,targetPosition+forward.Unit))
			root.AssemblyLinearVelocity=Vector3.new(root.AssemblyLinearVelocity.X,math.max(0,root.AssemblyLinearVelocity.Y),root.AssemblyLinearVelocity.Z)
			root.AssemblyAngularVelocity=Vector3.zero
			if session.LastPositions then session.LastPositions[model]=root.Position end
		end
	end
end
local function playLobbyMarkerPosition(layout:Instance,name:string):Vector3?
	local marker=childMarker(layout,name)
	if marker then return marker.Position end
	local value=layout:GetAttribute(name)
	return typeof(value)=="Vector3" and value or nil
end
local function playLobbyMarkerPositionAny(layout:Instance,names:{string}):Vector3?
	for _,name in names do
		local position=playLobbyMarkerPosition(layout,name)
		if position then return position end
	end
	return nil
end
local function playPitchInstance(layout:Instance):Instance?
	local pitch=instanceFromFullName(layout:GetAttribute("PitchPart"))
	if pitch then return pitch end
	local root=instanceFromFullName(layout:GetAttribute("AnalyzedRoot"))or playStreetRoot()
	return root and firstInstanceNamed(root,"Pitch")or nil
end
local function playLobbyBallPosition(layout:Instance?):Vector3?
	if not layout then return nil end
	local position=playLobbyMarkerPositionAny(layout,{"MatchBall","PitchCenter","Ball","KickoffBall","CenterBall"})
	if not position then
		local pitchCFrame=playPitchFrame(layout)
		position=pitchCFrame.Position
	end
	local pitch=playPitchInstance(layout)
	if pitch then
		local params=RaycastParams.new()
		params.FilterType=Enum.RaycastFilterType.Include
		params.FilterDescendantsInstances={pitch}
		params.IgnoreWater=true
		local hit=Workspace:Raycast(position+Vector3.new(0,100,0),Vector3.new(0,-250,0),params)
		if hit then
			local normal=hit.Normal.Y>.45 and hit.Normal or Vector3.yAxis
			return hit.Position+normal*(Config.Ball.Radius+.12)
		end
		if pitch:IsA("BasePart")then
			local localPoint=pitch.CFrame:PointToObjectSpace(position)
			return pitch.CFrame:PointToWorldSpace(Vector3.new(localPoint.X,pitch.Size.Y*.5+Config.Ball.Radius+.12,localPoint.Z))
		end
	end
	return playPitchSurfacePosition(layout,position,Config.Ball.Radius+.24)
end
local function placePlayBallAtStart(session:any):Vector3?
	local world=session and session.World
	local ball=world and world.Ball
	local layout=world and world.PlayLobbyLayout
	if not ball or not layout then return nil end
	if not ball.Parent and world.Folder then
		pcall(function()ball.Parent=world.Folder end)
	end
	if not ball.Parent then return nil end
	local position=playLobbyBallPosition(layout)
	if not position then return nil end
	BallCollisionService.ApplyPlayBall(ball)
	ball.Anchored=false
	ball.CanCollide=true
	ball.CanTouch=true
	ball.CanQuery=true
	ball.Transparency=0
	BallFactoryService.MoveTo(ball, CFrame.new(position))
	ball.AssemblyLinearVelocity=Vector3.zero
	ball.AssemblyAngularVelocity=Vector3.zero
	setServerNetworkOwner(ball)
	session.PlayWallPreviousBallPosition=position
	return position
end
local function playLobbyModeMarkers(layout:Instance,side:string,teamSize:number):{BasePart}
	local markers={}
	local markerRoot=layout:FindFirstChild("Markers")
	local modeRoot=markerRoot and markerRoot:FindFirstChild(tostring(teamSize).."v"..tostring(teamSize))
	local searchRoot=modeRoot or markerRoot or layout
	local sideLower=string.lower(side)
	local modeText=tostring(teamSize).."v"..tostring(teamSize)
	for _,item in searchRoot:GetDescendants()do
		if item:IsA("BasePart")then
			local itemTeam=tostring(item:GetAttribute("Team")or"")
			local itemMode=tonumber(item:GetAttribute("Mode"))
			local name=string.lower(item.Name)
			local nameMatches=string.find(name,sideLower,1,true)~=nil and string.find(name,modeText,1,true)~=nil and not string.find(name,"gk",1,true) and not string.find(name,"keeper",1,true)
			if (itemTeam==side and itemMode==teamSize)or nameMatches then
				table.insert(markers,item)
			end
		end
	end
	table.sort(markers,function(a,b)
		local aIndex=tonumber(a:GetAttribute("SlotIndex"))or tonumber(string.match(a.Name,"P(%d+)"))or tonumber(string.match(a.Name,"_(%d+)_"))or 99
		local bIndex=tonumber(b:GetAttribute("SlotIndex"))or tonumber(string.match(b.Name,"P(%d+)"))or tonumber(string.match(b.Name,"_(%d+)_"))or 99
		return aIndex<bIndex
	end)
	local bySlot={}
	for _,marker in markers do
		local slot=tonumber(marker:GetAttribute("SlotIndex"))or tonumber(string.match(marker.Name,"P(%d+)"))or tonumber(string.match(marker.Name,"_(%d+)_"))
		if slot and not bySlot[slot]then bySlot[slot]=marker end
	end
	local ordered={}
	for index=1,teamSize do
		if bySlot[index]then table.insert(ordered,bySlot[index])end
	end
	if #ordered>0 then return ordered end
	return markers
end
local function playTeamRoleModels(team:{Model}?):(Model?,{Model})
	local keeper:Model?=nil
	local fieldPlayers={}
	for _,model in team or{}do
		if model:GetAttribute("VTRFiveVFiveAIKeeper")==true or tostring(model:GetAttribute("position")or"")=="GK"then
			keeper=keeper or model
		else
			table.insert(fieldPlayers,model)
		end
	end
	table.sort(fieldPlayers,function(a,b)
		local aIndex=tonumber(a:GetAttribute("VTRIndex"))or tonumber(a:GetAttribute("ShirtNumber"))or 99
		local bIndex=tonumber(b:GetAttribute("VTRIndex"))or tonumber(b:GetAttribute("ShirtNumber"))or 99
		return aIndex<bIndex
	end)
	return keeper,fieldPlayers
end
local function placeModelFlat(model:Model?,position:Vector3,target:Vector3)
	local root=modelRoot(model)
	if not model or not root then return end
	model:PivotTo(lookAtFlat(position,target))
	root.AssemblyLinearVelocity=Vector3.zero
	root.AssemblyAngularVelocity=Vector3.zero
end
local function playRigClearance(model:Model?):number
	local root=modelRoot(model)
	local humanoid=model and model:FindFirstChildOfClass("Humanoid")
	return math.max(2.85,(tonumber(humanoid and humanoid.HipHeight)or 0)+(root and root.Size.Y*.5 or 1)+.15)
end
local function placeModelAtPlayMarker(layout:Instance,model:Model?,marker:BasePart?,fallbackTarget:Vector3)
	local root=modelRoot(model)
	if not model or not root or not marker then return end
	local surfacePosition=playPitchSurfacePosition(layout,marker.Position,.08)
	local position=playPitchSurfacePosition(layout,marker.Position,playRigClearance(model))
	local forward=Vector3.new(fallbackTarget.X-position.X,0,fallbackTarget.Z-position.Z)
	if forward.Magnitude<.05 then forward=Vector3.zAxis end
	model:PivotTo(CFrame.lookAt(position,position+forward.Unit))
	liftModelOntoPlayPitch(layout,model,surfacePosition)
	root.AssemblyLinearVelocity=Vector3.zero
	root.AssemblyAngularVelocity=Vector3.zero
end
local function applyPlayTeamRing(model:Model?,side:string)
	local root=modelRoot(model)
	if not model or not root then return end
	local old=model:FindFirstChild("VTRPlayTeamRing")
	if old then old:Destroy()end
	local ring=Instance.new("Part")
	ring.Name="VTRPlayTeamRing"
	ring.Shape=Enum.PartType.Cylinder
	ring.Material=Enum.Material.Neon
	ring.Color=side=="Away"and Color3.fromHex("FF2E3A")or Color3.fromHex("167CFF")
	ring.Transparency=.28
	ring.Size=Vector3.new(5.8,.08,5.8)
	ring.CanCollide=false
	ring.CanTouch=false
	ring.CanQuery=false
	ring.Massless=true
	ring.CastShadow=false
	ring.Parent=model
	ring.CFrame=root.CFrame*CFrame.new(0,-2.75,0)
	local weld=Instance.new("WeldConstraint")
	weld.Part0=root
	weld.Part1=ring
	weld.Parent=ring
end
local function applyPlayLobbySpawnLayout(session:any,teamSize:number)
	local layout=session and session.World and session.World.PlayLobbyLayout
	if not layout then return end
	local pitch=session.World.PitchCFrame
	local center=pitch.Position
	local homeGoal=playGoalPart(layout,"Home")
	local awayGoal=playGoalPart(layout,"Away")
	local function attackTargetFor(side:string):Vector3
		local goal=side=="Home"and homeGoal or awayGoal
		return goal and goal.Position or center
	end
	local function attackSignFrom(target:Vector3):number
		local localPoint=pitch:PointToObjectSpace(target)
		return localPoint.Z>=0 and 1 or-1
	end
	local homeAttackTarget=attackTargetFor("Home")
	local awayAttackTarget=attackTargetFor("Away")
	session.World.PlayAttackSigns={
		Home=attackSignFrom(homeAttackTarget),
		Away=attackSignFrom(awayAttackTarget),
	}
	Workspace:SetAttribute("VTRPlayHomeAttackSign",session.World.PlayAttackSigns.Home)
	Workspace:SetAttribute("VTRPlayAwayAttackSign",session.World.PlayAttackSigns.Away)
	-- Goal aiming is independent from the map-facing signs used by the camera.
	Workspace:SetAttribute("VTRPlayHomeAimGoalSign",session.World.PlayAttackSigns.Home)
	Workspace:SetAttribute("VTRPlayAwayAimGoalSign",session.World.PlayAttackSigns.Away)
	local ballPosition=placePlayBallAtStart(session)or playLobbyBallPosition(layout)or center
	session.World.Folder:SetAttribute("UsesPlayLobbyLayout",true)
	session.World.PlayTeamSize=teamSize
	session.World.Folder:SetAttribute("PlayTeamSize",teamSize)
	for _,side in{"Home","Away"}do
		local team=session.Teams and session.Teams[side]
		if not team then continue end
		local keeper,fieldPlayers=playTeamRoleModels(team)
		local keeperMarker=playKeeperMarker(layout,side)
		if keeperMarker and keeper then
			keeper:SetAttribute("VTRPlayMarkerName",keeperMarker.Name)
			keeper:SetAttribute("VTRPlayDefendedMarkerSide",side)
			placeModelAtPlayMarker(layout,keeper,keeperMarker,ballPosition)
			local keeperRoot=modelRoot(keeper)
			if keeperRoot then
				keeper:SetAttribute("VTRPlayKeeperHomePosition",keeperRoot.Position)
				keeper:SetAttribute("VTRPlayKeeperMarkerName",keeperMarker.Name)
				if session.LastPositions then session.LastPositions[keeper]=keeperRoot.Position end
			end
		end
		local attackTarget=side=="Home"and homeAttackTarget or awayAttackTarget
		local markers=playLobbyModeMarkers(layout,side,teamSize)
		for index,marker in ipairs(markers)do
			local model=fieldPlayers[index]
			if model then
				local position=playPitchSurfacePosition(layout,marker.Position,playRigClearance(model))
				model:SetAttribute("VTRPlayMarkerName",marker.Name)
				placeModelAtPlayMarker(layout,model,marker,attackTarget)
				local placedRoot=modelRoot(model)
				if placedRoot and session.LastPositions then session.LastPositions[model]=placedRoot.Position end
				if session.Formation and session.Formation[side]then
					local localPoint=pitch:PointToObjectSpace(position)
					local sign=side=="Home"and 1 or-1
					session.Formation[side][index+1]=Vector2.new(localPoint.X,localPoint.Z/sign)
				end
			end
		end
	end
end
local function colorFromKitValue(value:any,fallback:Color3):Color3
	if typeof(value)=="Color3"then return value end
	if type(value)=="string"then
		local ok,color=pcall(Color3.fromHex,value:gsub("#",""))
		if ok then return color end
	end
	return fallback
end
local function rememberStandVisual(world:any,instance:BasePart)
	world.StandSnapshots=world.StandSnapshots or{}
	if not world.StandSnapshots[instance]then world.StandSnapshots[instance]={Color=instance.Color,Material=instance.Material}end
end
local function restoreStandVisuals(world:any)
	for instance,snapshot in world and world.StandSnapshots or{}do
		if instance and instance.Parent then instance.Color=snapshot.Color;instance.Material=snapshot.Material end
	end
	BallFactoryService.RestoreQuarantined(world and world.StaticBallSnapshots or nil)
	if world then world.StandSnapshots=nil end
	if world then world.StaticBallSnapshots=nil end
end
local function applyStandForFansColors(world:any,homeKit:any)
	if type(homeKit)~="table"then return end
	local primary=colorFromKitValue(homeKit.Primary,Color3.fromHex("B7FF1A"))
	local secondary=colorFromKitValue(homeKit.Secondary,Color3.fromHex("050505"))
	for _,instance in world.FanStands or{}do
		if instance and instance.Parent then rememberStandVisual(world,instance);instance.Color=instance:GetAttribute("High")~=nil and primary or secondary end
	end
end
local function part(parent:Instance,name:string,size:Vector3,cframe:CFrame,color:Color3,collide:boolean?):Part local p=Instance.new("Part");p.Name=name;p.Size=size;p.CFrame=cframe;p.Anchored=true;p.CanCollide=collide~=false;p.Color=color;p.Material=Enum.Material.SmoothPlastic;p.Parent=parent;return p end
local function applyAscensionStadium(world:any,setup:any,homeKit:any)
	if setup.CampaignAscension~=true then return end
	local level=math.clamp(math.floor(tonumber(setup.StadiumAscensionLevel)or 0),0,3)
	world.Folder:SetAttribute("VTRAscensionStadiumLevel",level)
	if level>=2 then
		local primary=colorFromKitValue(homeKit and homeKit.Primary,Color3.fromHex("B7FF1A"))
		local secondary=colorFromKitValue(homeKit and homeKit.Secondary,Color3.fromHex("050505"))
		local index=0
		for _,instance in world.Stands or{}do
			if instance and instance.Parent then rememberStandVisual(world,instance);index+=1;instance.Color=index%3==0 and primary or secondary;if level>=3 and index%6==0 then instance.Material=Enum.Material.Neon end end
		end
	end
	if level>=3 and setup.AscensionPromotionFinal==true then
		local model=Instance.new("Model")
		model.Name="AscensionTrophyDisplay"
		model.Parent=world.Folder
		local baseCFrame=world.PitchCFrame*CFrame.new(world.Width/2+8,1.2,-world.Length*.24)
		local gold=Color3.fromHex("F2C94C")
		part(model,"Base",Vector3.new(4,.8,4),baseCFrame,gold,false)
		local stem=part(model,"Stem",Vector3.new(2.8,.8,.8),baseCFrame*CFrame.new(0,1.7,0)*CFrame.Angles(0,0,math.rad(90)),gold,false)
		stem.Shape=Enum.PartType.Cylinder
		local cup=part(model,"Trophy",Vector3.new(2.7,2.7,2.7),baseCFrame*CFrame.new(0,3.25,0),gold,false)
		cup.Shape=Enum.PartType.Ball
		part(model,"Plinth",Vector3.new(2.2,.55,2.2),baseCFrame*CFrame.new(0,.7,0),Color3.fromHex("111111"),false)
	end
end
local function buildWorld(player:Player,setup:any):any
	local old=Workspace:FindFirstChild("VTRMatch_"..player.UserId);if old then old:Destroy()end
	if setup and setup.FiveVFive==true then preparePlayPark(setup)end
	local lobbyLayout=setup and setup.FiveVFive==true and playLobbyLayout() or nil
	if setup and setup.FiveVFive==true then local analysisDebug=Workspace:FindFirstChild("VTRStadiumAnalysis");if analysisDebug then analysisDebug:Destroy()end end
	if setup and setup.FiveVFive==true and not lobbyLayout then error("[VTR PLAY] Could not find VOLTRA_PLAY_LOBBY_LAYOUT/VOLTRA_PLAY_LOBBY_LAYOU or a Play park Pitch. Refusing to use old stadium for PLAY.")end
	if lobbyLayout then configurePlayLobbyCollision(lobbyLayout)end
	local analysis:any=nil
	if not lobbyLayout then local analysisOk,result=pcall(StadiumAnalyzer.Analyze,nil);if not analysisOk then warn("[VTR STADIUM ANALYZER] "..tostring(result));result=nil end;analysis=result end
	local folder=Instance.new("Folder");folder.Name="VTRMatch_"..player.UserId;folder.Parent=Workspace;folder:SetAttribute("StadiumId",setup.StadiumId);folder:SetAttribute("Weather",setup.Weather);folder:SetAttribute("Time",setup.Time)
	local pitchCFrame:CFrame;local width:number;local length:number
	local fanStands:{BasePart}=analysis and analysis.FanStands or{};local stands:{BasePart}=analysis and analysis.Stands or{}
	if lobbyLayout then
		pitchCFrame=lobbyLayout:GetAttribute("PitchCFrame")::CFrame
		width=tonumber(lobbyLayout:GetAttribute("PitchWidth"))or Config.Pitch.Width
		length=tonumber(lobbyLayout:GetAttribute("PitchLength"))or Config.Pitch.Length
		folder:SetAttribute("UsesPlayLobbyLayout",true)
		folder:SetAttribute("PlayLobbyLayout",lobbyLayout:GetFullName())
	elseif analysis then
		pitchCFrame=analysis.PitchCFrame;width=analysis.Width;length=analysis.Length;folder:SetAttribute("UsesExistingStadium",true);if Workspace:GetAttribute("VTRStadiumDebug")==true and(RunService:IsStudio()or game.PrivateServerId~="")then StadiumAnalyzer.PrintReport(analysis);StadiumAnalyzer.CreateDebugMarkers(analysis)end
	else
		local center=Vector3.new((player.UserId%100)*350,0,2200);pitchCFrame=CFrame.new(center+Vector3.new(0,.5,0));width=Config.Pitch.Width;length=Config.Pitch.Length
		part(folder,"Pitch",Vector3.new(width,1,length),CFrame.new(center),Color3.fromHex("173F19"));part(folder,"CenterLine",Vector3.new(width,.08,.45),pitchCFrame,Color3.fromHex("D9D9D9"),false)
		for _,z in{-length/2-10,length/2+10}do table.insert(stands,part(folder,"Stand",Vector3.new(width+30,24,14),pitchCFrame*CFrame.new(0,11.5,z),Color3.fromHex("111111")))end;for _,x in{-width/2-10,width/2+10}do table.insert(stands,part(folder,"Stand",Vector3.new(14,24,length+10),pitchCFrame*CFrame.new(x,11.5,0),Color3.fromHex("1B1B1B")))end
	end
	local pitchSnapshots:any={}
	if setup and setup.Ranked==true then
		local sourcePitch=analysis and analysis.Pitch
		if sourcePitch and sourcePitch:IsA("BasePart")then
			pitchSnapshots[sourcePitch]={Color=sourcePitch.Color,Material=sourcePitch.Material}
			sourcePitch.Color=Color3.fromHex("173F19")
			sourcePitch.Material=Enum.Material.Grass
		end
		local stripeWidth=width/10
		for index=2,10,2 do
			local x=-width/2+stripeWidth*(index-.5)
			local stripe=part(folder,"RankedMowingStripe",Vector3.new(stripeWidth,.025,math.max(1,length-1)),pitchCFrame*CFrame.new(x,.012,0),Color3.fromHex("285D2B"),false)
			stripe.Material=Enum.Material.Grass
			stripe.Transparency=.56
			stripe.CanTouch=false
			stripe.CanQuery=false
			stripe.CastShadow=false
		end
	end
	BallCollisionService.ApplyWorld(folder);if not lobbyLayout then BallCollisionService.ApplyGoalNets()end;local ballPosition=lobbyLayout and playLobbyBallPosition(lobbyLayout)or nil;local ball=BallFactoryService.Create(folder,ballPosition and CFrame.new(ballPosition)or pitchCFrame*CFrame.new(0,Config.Ball.Radius+.15,0));ball:SetAttribute("VTRMatchWorldName",folder.Name);ball:SetAttribute("VTRMatchBallId",folder.Name..":MatchBall");BallFactoryService.EnforceSingle(folder,ball);if lobbyLayout then BallCollisionService.ApplyPlayBall(ball)end
	local staticBallSnapshots = setup.Ranked==true and setup.FiveVFive~=true and BallFactoryService.QuarantinePitchDuplicates(ball,pitchCFrame,width,length)or{}
	local score=Instance.new("Folder");score.Name="Score";score.Parent=folder;local home=Instance.new("IntValue");home.Name="Home";home.Parent=score;local away=home:Clone();away.Name="Away";away.Parent=score
	return{Folder=folder,Center=pitchCFrame.Position,PitchCFrame=pitchCFrame,Width=width,Length=length,Ball=ball,HomeScore=home,AwayScore=away,Analysis=analysis,FanStands=fanStands,Stands=stands,StandSnapshots=pitchSnapshots,StaticBallSnapshots=staticBallSnapshots,PlayLobbyLayout=lobbyLayout}
end
function Service.new()local action,state=Remotes.Create();local self=setmetatable({Action=action,State=state,Sessions={},PostMatchReturns={},CampaignAscension=nil,Analytics=nil,PlayWinPackGrant=nil},Service);action.OnServerEvent:Connect(function(player,payload)self:_action(player,payload)end);RunService.Heartbeat:Connect(function(dt)self:_step(dt)end);return self end
function Service:SetCampaignAscension(service:any)self.CampaignAscension=service end
function Service:SetAnalytics(service:any)self.Analytics=service end
function Service:SetFiveVFiveQueueService(service:any)self.FiveVFiveQueue=service end
function Service:SetPlayWinPackGrant(callback:any)self.PlayWinPackGrant=callback end
function Service:AnalyzePlayLobbyLayout(printReport:boolean?):(boolean,string,any?)
	local layout=playLobbyLayout()
	if not layout then return false,"VOLTRA_PLAY_LOBBY_LAYOUT or VoltraStreetDisctric/Pitch was not found.",nil end
	local pitchCFrame,width,length=playPitchFrame(layout)
	local function roundedVector(position:Vector3)
		return{X=math.round(position.X*100)/100,Y=math.round(position.Y*100)/100,Z=math.round(position.Z*100)/100}
	end
	local function vectorData(position:Vector3)
		return{World=roundedVector(position),PitchLocal=roundedVector(pitchCFrame:PointToObjectSpace(position))}
	end
	local report={
		Layout=layout:GetFullName(),
		Root=tostring(layout:GetAttribute("AnalyzedRoot")or""),
		PitchPart=tostring(layout:GetAttribute("PitchPart")or""),
		PitchWidth=math.round(width*100)/100,
		PitchLength=math.round(length*100)/100,
		PitchCenter=vectorData(pitchCFrame.Position),
		Special={},
		Modes={},
		Warnings={},
	}
	for _,name in{"MatchBall","PitchCenter","Home_AI_GK","Away_AI_GK","HomeGoal","AwayGoal","HomeDetection","AwayDetection"}do
		local instance=childMarker(layout,name)or instanceFromFullName(layout:GetAttribute(name))
		if instance and instance:IsA("BasePart")then
			report.Special[name]={Path=instance:GetFullName(),Data=vectorData(instance.Position)}
		else
			table.insert(report.Warnings,"Missing "..name)
		end
	end
	for size=1,5 do
		local mode=tostring(size).."v"..tostring(size)
		report.Modes[mode]={Home={},Away={}}
		for _,side in{"Home","Away"}do
			for _,marker in ipairs(playLobbyModeMarkers(layout,side,size))do
				table.insert(report.Modes[mode][side],{
					Name=marker.Name,
					Path=marker:GetFullName(),
					Slot=tonumber(marker:GetAttribute("SlotIndex"))or tonumber(string.match(marker.Name,"P(%d+)"))or(#report.Modes[mode][side]+1),
					Role=tostring(marker:GetAttribute("Role")or string.match(marker.Name,"_P%d+_(.+)$")or""),
					Data=vectorData(marker.Position),
				})
			end
			if #report.Modes[mode][side]<size then
				table.insert(report.Warnings,string.format("%s %s has %d/%d player markers",mode,side,#report.Modes[mode][side],size))
			end
		end
	end
	if printReport~=false then
		print(string.format("[VTR PLAY LAYOUT] Layout=%s Root=%s Pitch=%s Width=%.2f Length=%.2f",report.Layout,report.Root,report.PitchPart,report.PitchWidth,report.PitchLength))
		for _,name in{"MatchBall","PitchCenter","Home_AI_GK","Away_AI_GK","HomeGoal","AwayGoal","HomeDetection","AwayDetection"}do
			local item=report.Special[name]
			if item then
				local worldPosition=item.Data.World
				local localPosition=item.Data.PitchLocal
				print(string.format("[VTR PLAY LAYOUT] %s world=(%.2f, %.2f, %.2f) local=(%.2f, %.2f, %.2f)",name,worldPosition.X,worldPosition.Y,worldPosition.Z,localPosition.X,localPosition.Y,localPosition.Z))
			end
		end
		for size=1,5 do
			local mode=tostring(size).."v"..tostring(size)
			for _,side in{"Home","Away"}do
				for _,marker in ipairs(report.Modes[mode][side])do
					local worldPosition=marker.Data.World
					local localPosition=marker.Data.PitchLocal
					print(string.format("[VTR PLAY LAYOUT] %s %s slot=%d role=%s marker=%s world=(%.2f, %.2f, %.2f) local=(%.2f, %.2f, %.2f)",mode,side,marker.Slot,marker.Role,marker.Name,worldPosition.X,worldPosition.Y,worldPosition.Z,localPosition.X,localPosition.Y,localPosition.Z))
				end
			end
		end
		for _,warning in ipairs(report.Warnings)do warn("[VTR PLAY LAYOUT] "..warning)end
	end
	return true,"Play lobby layout analyzed.",report
end
local TELEMETRY_SCOPE_FIELDS={
	playability_tutorial_stage_entered={"tutorialStage"},playability_tutorial_stage_duration={"tutorialStage"},playability_tutorial_assistance={"tutorialStage","helpLevel"},playability_tutorial_soft_retry={"tutorialStage"},
	playability_forced_defensive_switch={"switchMode"},playability_defensive_switch_recommendation={"switchMode","etaBand"},playability_automatic_switch_undone={"previousSwitchReason"},playability_receiver_switch={"switchReason","receiverEtaBand"},
	playability_first_touch={"firstTouchMode","firstTouchOutcome"},playability_tackle_outcome={"tackleOutcome","tackleGeometryBand"},playability_possession_contact={"contactOutcome"},playability_ball_hard_correction={"hardCorrectionReason","hardCorrectionMagnitudeBand"},playability_ball_divergence={"divergenceBand"},
	playability_mobile_action_cancelled={"cancellationReason"},playability_mobile_charge_conflict_rejected={"actionFamily"},playability_action_queue_cancelled={"cancellationReason"},playability_stale_action_cancelled={"cancellationReason"},playability_shot_power={"shotPowerBand","overhitBand"},playability_pass_selection={"passFamily","targetChanged"},
	playability_reception_started={"receptionId"},playability_reception_committed={"receptionId"},playability_reception_camera_prepared={"receptionId"},playability_reception_control_transferred={"receptionId"},playability_reception_contact={"receptionId"},playability_reception_completed={"receptionId"},playability_reception_cancelled={"receptionId"},playability_reception_retargeted={"receptionId","receptionRevision"},playability_reception_override={"receptionId"},playability_first_touch_intent={"receptionId"},playability_first_time_action={"receptionId"},playability_reception_route_conflict={"receptionId"},
}
local function firstSessionProgressionState(session:any):string
	local setup=session.Setup or{}
	if setup.PlayabilityLegacyAccess==true then return"ReturningLegacy"end
	local completed=math.max(0,math.floor(tonumber(setup.PlayabilityCompletedMatches)or 0))
	if completed<=0 then return"FirstMatch"end
	if completed<3 then return"IntroMatch"..tostring(completed+1)end
	return"Returning"
end
function Service:_track(session:any,player:Player,eventName:string,properties:any?)
	if not self.Analytics then return end
	local fields={mode=matchMode(session),presentationProfile=tostring(session.PresentationProfile or"Standard"),matchFormat=tostring(session.MatchFormat or"Standard"),firstSessionProgressionState=firstSessionProgressionState(session)}
	local state=session.PlayerState and session.PlayerState[player]
	if state then fields.device=tostring(state.Device or"Unknown");fields.assistanceMode=tostring(state.ReceiverAssistMode or"Standard");fields.cameraPreset=tostring(state.CameraPreset or"Auto");fields.latencyBand=tostring(state.LatencyBand or"Unknown");if state.PerformanceBand then fields.performanceBand=tostring(state.PerformanceBand)end end
	for key,value in type(properties)=="table"and properties or{}do fields[key]=value end
	local scope=tostring(session.World and session.World.Folder.Name or session.StartedAt or"match")
	for _,key in TELEMETRY_SCOPE_FIELDS[eventName]or{}do scope..=":"..string.sub(tostring(fields[key]or""),1,20)end
	self.Analytics:TrackOnce(player,scope,eventName,fields)
end
function Service:_controlEnabled(session:any)
	if session.ControlEnabledAt then return end
	session.ControlEnabledAt=os.clock()
	for _,participant in session.Players do
		self:_track(session,participant,"playability_control_enabled",{stageDuration=session.ControlEnabledAt-(tonumber(session.StartedAt)or session.ControlEnabledAt)})
		if developmentAccess(participant)and self.Analytics then
			self.State:FireClient(participant,{Type="PlayabilityDiagnostics",Summary=self.Analytics:GetSummary(participant),ControlSeconds=session.ControlEnabledAt-(tonumber(session.StartedAt)or session.ControlEnabledAt)})
		end
	end
end
function Service:StartMatch(player:Player,setup:any,opponent:Player?,opponentSetup:any?,homeRoster:any?,awayRoster:any?):(boolean,string,any?)
	if self.Analytics then self.Analytics:MarkMatchRequested(player,{mode=opponent and"Ranked"or tostring(setup and(setup.Competition or setup.MatchType)or"Custom")});self.Analytics:Track(player,"playability_runtime_creation_started",{mode=opponent and"Ranked"or tostring(setup and(setup.Competition or setup.MatchType)or"Custom")})end
	self:EndMatch(player,false);if opponent then self:EndMatch(opponent,false)end
	local players={player};if opponent then table.insert(players,opponent)end
	local humanoids:any={};for _,participant in players do local character=participant.Character;local hum=character and character:FindFirstChildOfClass("Humanoid");if not character or not hum then return false,participant.Name.." is not ready.",nil end;humanoids[participant]=hum end
	local finalSetup=table.clone(setup);if opponentSetup then finalSetup.AwayTeamId=opponentSetup.HomeTeamId;finalSetup.AwayKit=opponentSetup.AwayKit or"Away";finalSetup.AwayTactics=opponentSetup.TeamTactics or opponentSetup.HomeTactics or opponentSetup.AwayTactics end
	local tutorialHooks=type(finalSetup.TutorialHooks)=="table"and finalSetup.TutorialHooks or nil
	finalSetup.TutorialHooks=nil
	finalSetup.MatchFormat=MatchFormatConfig.Normalize(finalSetup.MatchFormat or finalSetup.MatchLength)
	finalSetup.PresentationProfile=opponent and"Broadcast"or MatchExperienceConfig.Normalize(finalSetup.PresentationProfile)
	local format=MatchFormatConfig.Get(finalSetup.MatchFormat)
	local presentation=MatchExperienceConfig.Get(finalSetup.PresentationProfile)
	local rankedMatch=opponent~=nil and finalSetup.FiveVFive~=true
	if rankedMatch then
		finalSetup.Ranked=true
		finalSetup.NoPrematch=true
		finalSetup.SkipPrematch=true
		finalSetup.RealSeconds=10*60
		finalSetup.ClockGameSeconds=nil
		finalSetup.SinglePeriod=false
		finalSetup.NoAddedTime=false
	end
	local playParkIntro=finalSetup.FiveVFive==true and finalSetup.PlayParkIntro==true
	local noPrematch=rankedMatch or ((finalSetup.NoPrematch==true or finalSetup.SkipPrematch==true or finalSetup.NoPresentation==true or finalSetup.FiveVFive==true) and not playParkIntro)
	local home=homeRoster or TeamDatabase.GetRoster(finalSetup.HomeTeamId);local away=awayRoster or TeamDatabase.GetRoster(finalSetup.AwayTeamId);if not home or not away then return false,"Selected rosters are unavailable.",nil end
	local world=buildWorld(player,finalSetup);world.Ball:SetAttribute("VTRRankedMatch",rankedMatch);local teams,formation,kits=TeamSpawnService.Spawn(world.Folder,world.PitchCFrame,world.Width,world.Length,player,home,away,finalSetup);applyStandForFansColors(world,kits and kits.Home);applyAscensionStadium(world,finalSetup,kits and kits.Home);local models={};for _,m in teams.Home do table.insert(models,m)end;for _,m in teams.Away do table.insert(models,m)end;BallCollisionService.ApplyPlayers(models);for _,m in models do m:SetAttribute("VTRSession",player.UserId);m:SetAttribute("VTRRankedMatch",rankedMatch);for _,descendant in m:GetDescendants()do if descendant:IsA("BasePart")then descendant.CastShadow=true end end end
	for _,group in{"Width","Depth","Press","Passing","Runs","Shape","Keeper"}do workspace:SetAttribute("TacticalDebug"..group,false)end;workspace:SetAttribute("TacticalDebug",false)
	local postGoalAnchorGuard=world.Ball:GetPropertyChangedSignal("Anchored"):Connect(function()
		local untilTime=tonumber(world.Ball:GetAttribute("VTRPostGoalPhysicsUntil"))or 0
		if untilTime>os.clock() and world.Ball.Anchored then
			local velocity=world.Ball:GetAttribute("VTRPostGoalVelocity")
			local angular=world.Ball:GetAttribute("VTRPostGoalAngularVelocity")
			world.Ball.Anchored=false
			if typeof(velocity)=="Vector3"then world.Ball.AssemblyLinearVelocity=velocity end
			if typeof(angular)=="Vector3"then world.Ball.AssemblyAngularVelocity=angular end
			setServerNetworkOwner(world.Ball)
		end
	end)
	local parkedReturnCFrames:any={}
	for index,participant in players do
		local character=participant.Character
		local root=character and character:FindFirstChild("HumanoidRootPart")::BasePart?
		if character and root then
			parkedReturnCFrames[participant]=character:GetPivot()
			character:PivotTo(world.PitchCFrame*CFrame.new(index==1 and -10 or 10,-85,0))
			root.Anchored=true
			root.AssemblyLinearVelocity=Vector3.zero
			root.AssemblyAngularVelocity=Vector3.zero
			character:SetAttribute("VTRParked",true)
			character:SetAttribute("VTRCinematicParked",true)
		end
	end
	local ballServiceKind=rankedMatch and"RankedUnified"or(finalSetup.FiveVFive==true and"Play"or"Standard")
	local ballServiceFactory=BallService
	world.Ball:SetAttribute("VTRBallServiceKind",ballServiceKind)
	local stats=StatsService.new(models,world.PitchCFrame,world.Width,world.Length);local possession=PossessionService.new(world.Ball,self.State);local animations=MatchAnimationService.new(models);local ballService=ballServiceFactory.new(world.Ball,possession,self.State,stats,models,animations);local teamControl=TeamControlService.new(self.State,teams,world.Ball,possession,ballService,world.PitchCFrame,world.Width,world.Length,animations);local duration=math.max(60,tonumber(finalSetup.RealSeconds)or tonumber(format.RealSeconds)or 300);local clockOptions=finalSetup.SinglePeriod==true and{SinglePeriod=true,GameDurationSeconds=tonumber(finalSetup.ClockGameSeconds)or 900,NoAddedTime=finalSetup.NoAddedTime==true}or nil;local practiceMode=finalSetup.ShootingPractice==true
	local session={Player=player,Players=players,ExpectedParticipants=rankedMatch and{player,opponent}or players,SidePlayers={Home=player,Away=opponent},PlayerSides={[player]="Home"},PlayerState={},StepOwner=player,Ranked=rankedMatch,BallServiceKind=ballServiceKind,ShootingPractice=practiceMode,Setup=finalSetup,World=world,Teams=teams,Kits=kits,Formation=formation,Models=models,Stats=stats,Possession=possession,BallService=ballService,Animations=animations,TeamControl=teamControl,Grounding=BallGroundingService.new(world.Ball,world.PitchCFrame,models),Clock=MatchClockService.new(duration,clockOptions),StaminaService=StaminaService.new(),Remaining=duration,Duration=duration,MatchFormat=finalSetup.MatchFormat,Format=format,PresentationProfile=finalSetup.PresentationProfile,Presentation=presentation,NoPrematch=noPrematch,ClientReady={},PresentationReady={},MatchStartPayloads={},HalfTimeTriggered=false,Phase=practiceMode and"SHOOTING PRACTICE"or"PRE MATCH",Running=false,Ended=false,Accumulator=0,StaminaAccumulator=0,StartedAt=os.clock(),LastPositions={},MovementSpeeds={},BenchData={Home=home.Bench or{},Away=away.Bench or{}},UsedBench={Home={},Away={}},PendingSubstitutions={Home={},Away={}},PauseSecondsByPlayer={},PauseRequester=nil,PauseResumeVotes={},PauseQueueVotes={},PauseGrantIndex=0,PauseTimerAccumulator=0,PrematchSkipUnlockAt=os.clock()+(noPrematch and 0 or math.max(0,tonumber(presentation.SkipLock)or 0)),Connections={postGoalAnchorGuard}}
	session.TutorialAttemptId=tostring(finalSetup.TutorialAttemptId or"")
	session.TutorialPhase=tostring(finalSetup.TutorialResumePhase or"")
	session.TutorialPhaseRevision=math.max(0,math.floor(tonumber(finalSetup.TutorialPhaseRevision)or 0))
	session.OnTutorialPhaseTransition=tutorialHooks and tutorialHooks.Transition or nil
	session.TutorialMatchRequirePenalties=finalSetup.ClubFoundationTutorial==true
	syncSessionBall(session)
	teamControl.PlayMode=finalSetup.FiveVFive==true
	teamControl.RankedMode=rankedMatch==true
	teamControl.CampaignAscensionMode=finalSetup.CampaignAscension==true
	if finalSetup.FiveVFive==true then applyPlayLobbySpawnLayout(session,tonumber(finalSetup.TeamSize)or 5)end
	teamControl:SetTelemetry(function(participant:Player,eventName:string,properties:any)self:_track(session,participant,eventName,properties)end)
	teamControl:SetTutorialPassCallback(function(participant:Player,passer:Model,receiver:Model,receivePoint:Vector3?)
		if session.Ended or session.WorldCupTutorial~=true or tonumber(session.TutorialStage)~=2 then return end
		session.TutorialPassAttempted=true
		session.TutorialPassAttemptedAt=os.clock()
		session.TutorialPassInFlight=true
		session.TutorialPassLaunchedAt=os.clock()
		session.TutorialPasser=passer
		session.TutorialPassTarget=receiver
		session.TutorialIntendedReceiver=receiver
	end)
	if ballService.SetPassCompletedCallback then
		ballService:SetPassCompletedCallback(function(passer:Model,receiver:Model)
			self:_tutorialPassCompleted(session,passer,receiver)
		end)
	end
	if possession.SetOwnerChangedCallback then
		possession:SetOwnerChangedCallback(function(receiver:Model)
			local passer=session.TutorialPasser
			if session.WorldCupTutorial==true and tonumber(session.TutorialStage)==2 and session.TutorialPassInFlight==true and passer and receiver~=passer and tostring(receiver:GetAttribute("VTRTeam")or"")==tostring(passer:GetAttribute("VTRTeam")or"")then
				self:_tutorialPassCompleted(session,passer,receiver)
			end
		end)
	end
	ballService:SetTelemetry(function(model:Model?,eventName:string,properties:any)
		local side=model and tostring(model:GetAttribute("VTRTeam")or"")or""
		for _,participant in players do if side==""or session.PlayerSides[participant]==side then self:_track(session,participant,eventName,properties)end end
	end)
	session.LinkDebug=GameplayLinkDebugService.new()
	for _,model in models do session.StaminaService:Reset(model)end
	if opponent then session.PlayerSides[opponent]="Away"end
	for _,participant in players do local hum=humanoids[participant];session.PlayerState[participant]={Stamina=Config.Stamina.Maximum,Endurance=Config.Stamina.Maximum,SprintRequested=false,SprintActual=false,SprintLastSignalAt=0,PreviousSpeed=hum.WalkSpeed,PreviousJump=hum.JumpPower,ReturnCFrame=parkedReturnCFrames[participant] or CFrame.new(0,8,0)};session.PauseSecondsByPlayer[participant]=60;hum.WalkSpeed=0;hum.JumpPower=0;participant:SetAttribute("VTRInMatch",true);self.Sessions[participant]=session end
	if rankedMatch then assert(self.Sessions[player]==session and self.Sessions[opponent]==session,"Ranked participants must share one session")end
	for _,model in models do local modelRoot=model:FindFirstChild("HumanoidRootPart")::BasePart?;if modelRoot then session.LastPositions[model]=modelRoot.Position end end
	if finalSetup.WorldCupTutorial==true then world.Ball:SetAttribute("VTRTutorialPhysics",true)end
	local homeTactics=sanitizeRuntimeTactics(finalSetup.HomeTactics or finalSetup.TeamTactics)
	local awayTactics=sanitizeRuntimeTactics(finalSetup.AwayTactics or finalSetup.OpponentTactics)
	finalSetup.HomeTactics=homeTactics;finalSetup.AwayTactics=awayTactics;finalSetup.HomeTacticPresetId=homeTactics.PresetId;finalSetup.AwayTacticPresetId=awayTactics.PresetId
	session.Goals=GoalService.new(world.Ball,world.PitchCFrame,world.Width,world.Length,function(team)self:_goal(session,team)end);session.AI=AIService.new(teams,formation,world.PitchCFrame,world.Width,world.Length,finalSetup.Difficulty,world.Ball,possession,ballService,{HomeTactics=homeTactics,AwayTactics=awayTactics});if finalSetup.FirstPlayableMatch==true or finalSetup.WorldCupOnboarding==true or finalSetup.WorldCupTutorial==true then session.AI:SetFirstMatchAssistance(true)end;session.Goalkeepers=GoalkeeperService.new(world.Ball,teams,world.PitchCFrame,world.Width,world.Length,ballService,animations,self.State,session.AI,world.Folder);if finalSetup.FiveVFive==true and session.Goalkeepers.SetPlayMode then session.Goalkeepers:SetPlayMode(true)end;session.SetPieces=SetPieceService.new(self.State,world,teams,formation,possession,teamControl,ballService,function()return session.Paused==true end);session.OutOfBounds=OutOfBoundsService.new(world.Ball,world.PitchCFrame,world.Width,world.Length,ballService,function(kind,restartTeam,location)self:_startSetPiece(session,kind,restartTeam,location)end)
	if finalSetup.FiveVFive==true and world.PlayLobbyLayout and session.OutOfBounds then
		session.OutOfBounds.WallBoundaryMargin=math.clamp(math.min(world.Width,world.Length)*.14,10,18)
	end
	if finalSetup.CampaignAscension==true and session.AI and session.AI.UpdateTactics then
		if type(finalSetup.AscensionOpponentTactics)=="table"then session.AI:UpdateTactics("Away",sanitizeRuntimeTactics(finalSetup.AscensionOpponentTactics))end
		if type(finalSetup.AscensionCounterPlan)=="string"and finalSetup.AscensionCounterPlan~=""then session.AI:UpdateTactics("Home",sanitizeRuntimeTactics({Identity=finalSetup.AscensionCounterPlan}))end
	end
	if session.AI and session.AI.SetManualTackleSides then
		local manualTackleSides:any={}
		if finalSetup.WatchMode~=true and not practiceMode then
			for _,side in session.PlayerSides do
				manualTackleSides[side]=true
			end
		end
		session.AI:SetManualTackleSides(manualTackleSides)
	end
	if finalSetup.FiveVFive==true then
		session.Referee=nil
		session.Offside=nil
		session.OffsideDisabled=true
		ballService:SetReferee(nil)
		ballService:SetOffsideService(nil)
	else
		session.Referee=RefereeService.new(self.State,stats,function(restartTeam:string,location:Vector3,restartKind:string?,forcedTaker:Model?)if not session.Ended then self:_startSetPiece(session,restartKind or "FreeKick",restartTeam,location,forcedTaker)end end,world.PitchCFrame,world.Width,world.Length);session.Referee.RedCardsEnabled=finalSetup.RedCardsEnabled~=false;ballService:SetReferee(session.Referee)
		session.Offside=OffsideService.new(self.State,stats,teams,world.PitchCFrame,function(restartTeam:string,location:Vector3)if not session.Ended then session.World.Ball:SetAttribute("VTRRestartDisplayKind","Offside");self:_startSetPiece(session,"FreeKick",restartTeam,location)end end);ballService:SetOffsideService(session.Offside)
	end
	if finalSetup.WorldCupOnboarding==true then
		session.WorldCupOnboarding=true
		session.WorldCupTutorial=finalSetup.WorldCupTutorial==true
		session.WorldCupFirstPassPending=false
		world.Ball:SetAttribute("VTRWorldCupFirstPassPending",nil)
		session.OffsideDisabled=true
		ballService:SetOffsideService(nil)
		if session.SetPieces then session.SetPieces.OnboardingNoAutoKickoff=true end
	end
	if finalSetup.WorldCupTutorial~=true then
		local startingHome=tonumber(finalSetup.StartingHomeScore)
		local startingAway=tonumber(finalSetup.StartingAwayScore)
		if startingHome~=nil then world.HomeScore.Value=math.max(0,math.floor(startingHome))end
		if startingAway~=nil then world.AwayScore.Value=math.max(0,math.floor(startingAway))end
		local startingGameSeconds=tonumber(finalSetup.StartingGameSeconds)
		local startingHalf=math.floor(tonumber(finalSetup.StartingHalf)or(startingGameSeconds and startingGameSeconds>=2700 and 2 or 1))
		if startingHalf>=2 and session.Clock then
			session.Clock:StartSecondHalf();session.HalfTimeTriggered=true
			local seconds=math.max(2700,startingGameSeconds or 2700)
			session.Clock.HalfElapsed=math.max(0,(seconds-2700)/session.Clock:GetRate())
			if session.AI and session.AI.SetHalf then session.AI:SetHalf(2)end
			if session.Referee and session.Referee.SetHalf then session.Referee:SetHalf(2)end
			if session.Offside and session.Offside.SetHalf then session.Offside:SetHalf(2)end
			if session.Goalkeepers and session.Goalkeepers.SetHalf then session.Goalkeepers:SetHalf(2)end
			if session.OutOfBounds and session.OutOfBounds.SetHalf then session.OutOfBounds:SetHalf(2)end
		end
	end
	local homeSummary=TeamDatabase.Summary(home.Team);local awaySummary=TeamDatabase.Summary(away.Team);local watchMode=finalSetup.WatchMode==true
	if type(homeSummary)=="table"then
		homeSummary.Kits=home.Team.kits or home.Team.Kits or homeSummary.Kits or homeSummary.kits
		homeSummary.kits=homeSummary.Kits
		homeSummary.HomeKitData=kits and kits.Home or homeSummary.HomeKitData
		homeSummary.homeKitData=homeSummary.HomeKitData
	end
	if type(awaySummary)=="table"then
		awaySummary.Kits=away.Team.kits or away.Team.Kits or awaySummary.Kits or awaySummary.kits
		awaySummary.kits=awaySummary.Kits
		awaySummary.AwayKitData=kits and kits.Away or awaySummary.AwayKitData
		awaySummary.awayKitData=awaySummary.AwayKitData
	end
	local defaultFoulPolicy={HumanSides=watchMode and{}or{Home=true,Away=opponent~=nil}}
	ballService:SetFoulPolicy(defaultFoulPolicy)
	if finalSetup.WorldCupOnboarding==true or finalSetup.WorldCupTutorial==true then
		session.TutorialPreviousFoulPolicy=defaultFoulPolicy
		session.TutorialFoulPolicySaved=true
		ballService:SetFoulPolicy({Disabled=true})
	end
	if watchMode then
		for _,model in models do
			model:SetAttribute("controlledByUser",false)
			model:SetAttribute("aiControlled",true)
			model:SetAttribute("VTRUserId",nil)
		end
	end
	if session.Ranked==true then
		self:_positionPrematchKickoff(session)
	end
	for _,participant in players do
		local side=session.PlayerSides[participant]
		local activePlayer=watchMode and(teams.Home[10]or teams.Home[1])or teamControl:Register(participant,side)
		if session.WorldCupTutorial==true and not watchMode then
			local tutorialStarter=teams.Home[10]or teams.Home[9]or teams.Home[1]
			if tutorialStarter then
				teamControl:SetActive(participant,tutorialStarter,"TutorialMovement")
				activePlayer=tutorialStarter
			end
		end
		local payload={Type="MatchStarted",MatchSessionId=world.Folder.Name,Ranked=session.Ranked,FiveVFive=finalSetup.FiveVFive==true,WatchMode=watchMode,PracticeMode=practiceMode,DeveloperAccess=aiLabAccess(participant)and not session.Ranked and not worldCupSession(session),Setup=finalSetup,MatchFormat=session.MatchFormat,PresentationProfile=session.PresentationProfile,PresentationDuration=playParkIntro and 4 or tonumber(presentation.Duration)or 8,PlayParkName=finalSetup.PlayParkName,PlayParkImage=finalSetup.PlayParkImage,PlayPlayers=finalSetup.PlayPlayers,HomeOverall=homeSummary.Overall or homeSummary.overall,AwayOverall=awaySummary.Overall or awaySummary.overall,ForceCameraMode=finalSetup.ForceCameraMode,NoPrematch=noPrematch,PrematchSkipDelay=(practiceMode or noPrematch)and 0 or math.max(0,tonumber(presentation.SkipLock)or 0),ControlledSide=side,Opponent=opponent and(opponent==participant and player.Name or opponent.Name)or(watchMode and"AI vs AI"or(practiceMode and"Goalkeeper"or"AI")),WorldName=world.Folder.Name,Ball=world.Ball,Home=home.Team.teamName,Away=away.Team.teamName,HomeSummary=homeSummary,AwaySummary=awaySummary,HomeLogo=home.Team.logo,AwayLogo=away.Team.logo,HomeFlagImage=home.Team.FlagImage or home.Team.flagImage or homeSummary.FlagImage or homeSummary.flagImage,AwayFlagImage=away.Team.FlagImage or away.Team.flagImage or awaySummary.FlagImage or awaySummary.flagImage,HomeBadgeIdentity=home.Team.BadgeIdentity or home.Team.badgeIdentity or homeSummary.BadgeIdentity or homeSummary.badgeIdentity,AwayBadgeIdentity=away.Team.BadgeIdentity or away.Team.badgeIdentity or awaySummary.BadgeIdentity or awaySummary.badgeIdentity,HomeColor=home.Team.colors.Primary,AwayColor=away.Team.colors.Primary,HomeTeamId=home.Team.teamId,AwayTeamId=away.Team.teamId,HomeKitData=kits and kits.Home or nil,AwayKitData=kits and kits.Away or nil,HomeFormation=home.Formation or home.Team.formation or finalSetup.HomeFormation or "4-3-3",AwayFormation=away.Formation or away.Team.formation or finalSetup.AwayFormation or "4-3-3",HomeSetup={Formation=home.Formation or home.Team.formation or "4-3-3"},AwaySetup={Formation=away.Formation or away.Team.formation or "4-3-3"},HomeLineup=home.StartingXI or{},AwayLineup=away.StartingXI or{},HomeBench=home.Bench or{},AwayBench=away.Bench or{},Duration=session.Remaining,Difficulty=finalSetup.Difficulty,ActivePlayer=activePlayer,ActivePlayerName=activePlayer and activePlayer.Name or nil,TeamModels=teams,PitchCFrame=world.PitchCFrame,PitchWidth=world.Width,PitchLength=world.Length}
		if finalSetup.FiveVFive~=true then
			session.MatchStartPayloads[participant]=payload
			self.State:FireClient(participant,payload)
			self:_track(session,participant,"playability_runtime_ready",{stageDuration=os.clock()-session.StartedAt})
			self:_track(session,participant,"playability_active_player_assigned",{})
		end
	end
	if finalSetup.FiveVFive~=true then self:_beginClientReadiness(session)end
	return true,practiceMode and"Shooting practice loaded."or(opponent and"Ranked 1v1 match loaded."or(watchMode and"AI vs AI match loaded."or"Playable AI match loaded.")),{Setup=finalSetup,Home=homeSummary,Away=awaySummary,WorldName=world.Folder.Name,Objective="PLAY YOUR FIRST MATCH",ObjectiveCompletedNow=not watchMode and not practiceMode,WatchMode=watchMode,PracticeMode=practiceMode}
end

function Service:StartAILabMatch(player:Player,payload:any):(boolean,string,any?)
	if not aiLabAccess(player)then return false,"Developer AI LAB access required.",nil end
	payload=type(payload)=="table"and payload or{}
	local homeTeam=TeamDatabase.GetRoster(tostring(payload.HomeTeamId or"eng_sunderland"))or TeamDatabase.GetRoster(tostring(payload.HomeTeamId or""))or TeamDatabase.GetRoster(TeamDatabase.Teams[1].teamId)
	local awayTeam=TeamDatabase.GetRoster(tostring(payload.AwayTeamId or"eng_arsenal"))or TeamDatabase.GetRoster(tostring(payload.AwayTeamId or""))or TeamDatabase.GetRoster(TeamDatabase.Teams[2]and TeamDatabase.Teams[2].teamId or TeamDatabase.Teams[1].teamId)
	if not homeTeam or not awayTeam then return false,"AI LAB rosters are unavailable.",nil end
	local setup={
		MatchMode="AILab",
		MatchType="AI LAB",
		AILab=true,
		PrivateDevelopmentMatch=true,
		WatchMode=true,
		NoPrematch=true,
		SkipPrematch=true,
		PresentationProfile="Minimal",
		MatchFormat="Standard",
		MatchLength=90,
		Difficulty=tostring(payload.Difficulty or"Professional"),
		HomeTeamId=homeTeam.Team.teamId,
		AwayTeamId=awayTeam.Team.teamId,
		HomeKit="Home",
		AwayKit="Away",
		StadiumId=tostring(payload.StadiumId or"voltra_arena"),
		Weather="Clear",
		Time="Evening",
		Completed=true,
		HomeFormation=tostring(payload.HomeFormation or homeTeam.Formation or"4-3-3"),
		AwayFormation=tostring(payload.AwayFormation or awayTeam.Formation or"4-3-3"),
		HomeTactics=sanitizeRuntimeTactics(payload.HomeTactics or{PresetId="balanced_control"}),
		AwayTactics=sanitizeRuntimeTactics(payload.AwayTactics or{PresetId="balanced_control"}),
		AILabRevision=tonumber(payload.Revision)or 0,
		ForceCameraMode="Tactical",
	}
	local ok,message,data=self:StartMatch(player,setup,nil,nil,homeTeam,awayTeam)
	if not ok then return ok,message,data end
	local session=self:GetSession(player)
	if session then
		session.AILab={Assignments=payload.Assignments or{},Revision=setup.AILabRevision,StartedAt=os.time(),Applied={Home=setup.HomeTactics,Away=setup.AwayTactics}}
		session.PrematchSkipped=true
		session.PresentationFinished=true
		session.Phase="IN PLAY"
		session.Running=false
		session.Paused=true
		session.ManualPaused=true
		self:_freezeWorldForPause(session)
		self:_setPlayersFrozen(session,true)
		self.State:FireClient(player,{Type="AILabSessionStarted",Paused=true,Revision=setup.AILabRevision,Setup=setup,HomeTactics=setup.HomeTactics,AwayTactics=setup.AwayTactics})
		self.State:FireClient(player,self:_pausePayload(session,true,player))
	end
	return true,"AI LAB match loaded.",data
end

function Service:StartRankedMatch(homePlayer:Player,awayPlayer:Player,homeSetup:any,awaySetup:any,homeRoster:any,awayRoster:any):(boolean,string,any?)
	return self:StartMatch(homePlayer,homeSetup,awayPlayer,awaySetup,homeRoster,awayRoster)
end

local FIVE_V_FIVE_SLOTS = {
	{Position = "GK", Label = "GK", Automatic = true, X = 0, Y = -54},
	{Position = "CB", Label = "CB", X = 0, Y = -28},
	{Position = "MID", Label = "MID", X = -22, Y = 4},
	{Position = "MID", Label = "MID", X = 22, Y = 4},
	{Position = "CF", Label = "CF", X = -15, Y = 38},
	{Position = "CF", Label = "CF", X = 15, Y = 38},
}

local function fiveVFiveSlots(teamSize:number): {any}
	teamSize = math.clamp(math.floor(tonumber(teamSize) or 5), 1, 5)
	if teamSize == 1 then
		return {FIVE_V_FIVE_SLOTS[1], FIVE_V_FIVE_SLOTS[5]}
	elseif teamSize == 2 then
		return {FIVE_V_FIVE_SLOTS[1], FIVE_V_FIVE_SLOTS[3], FIVE_V_FIVE_SLOTS[5]}
	elseif teamSize == 3 then
		return {FIVE_V_FIVE_SLOTS[1], FIVE_V_FIVE_SLOTS[2], FIVE_V_FIVE_SLOTS[3], FIVE_V_FIVE_SLOTS[5]}
	elseif teamSize == 4 then
		return {FIVE_V_FIVE_SLOTS[1], FIVE_V_FIVE_SLOTS[2], FIVE_V_FIVE_SLOTS[3], FIVE_V_FIVE_SLOTS[4], FIVE_V_FIVE_SLOTS[5]}
	end
	return FIVE_V_FIVE_SLOTS
end

local function fiveVFiveCard(name: string, userId: number?, slot: any, index: number, builder: any?): any
	builder = userId and userId > 0 and PlayBuilderConfig.Normalize(builder) or nil
	local stats = builder and PlayBuilderConfig.StatsFor(builder) or nil
	local role = tostring(slot.Position or builder and builder.Role or "MID")
	local autoKeeper = role == "GK" and (not userId or userId <= 0)
	local mainStats = {
		PAC = stats and stats.PAC or (autoKeeper and 48 or 70),
		SHO = stats and stats.SHO or (autoKeeper and 35 or 70),
		PAS = stats and stats.PAS or (autoKeeper and 68 or 70),
		DRI = stats and stats.DRI or (autoKeeper and 42 or 70),
		DEF = stats and stats.DEF or (autoKeeper and 74 or 70),
		PHY = stats and stats.PHY or (autoKeeper and 72 or 70),
	}
	return {
		playerId = "fivevfive_" .. tostring(userId or index) .. "_" .. tostring(index),
		AppearanceUserId = userId,
		UserId = userId,
		PreserveAvatarAppearance = userId and userId > 0 or false,
		cardInstanceId = "",
		displayName = name,
		shortName = name,
		bestPosition = role,
		Position = role,
		overall = stats and stats.overall or (autoKeeper and 72 or 70),
		rarity = "Common",
		cardType = "MyPlayer",
		MainStats = mainStats,
		mainStats = mainStats,
		DetailedStats = stats,
		detailedStats = stats,
		PAC = mainStats.PAC,
		SHO = mainStats.SHO,
		PAS = mainStats.PAS,
		DRI = mainStats.DRI,
		DEF = mainStats.DEF,
		PHY = mainStats.PHY,
		acceleration = stats and stats.acceleration or (autoKeeper and 42 or 70),
		sprintSpeed = stats and stats.sprintSpeed or (autoKeeper and 42 or 70),
		agility = stats and stats.agility or 70,
		stamina = stats and stats.stamina or 70,
		shotPower = stats and stats.shotPower or 70,
		longShots = stats and stats.longShots or 70,
		finishing = stats and stats.finishing or 70,
		shortPassing = stats and stats.shortPassing or 70,
		longPassing = stats and stats.longPassing or 70,
		vision = stats and stats.vision or 70,
		crossing = stats and stats.crossing or 70,
		curve = stats and stats.curve or 70,
		fkAccuracy = stats and stats.fkAccuracy or 70,
		penalties = stats and stats.penalties or 70,
		volleys = stats and stats.volleys or 70,
		standingTackle = stats and stats.standingTackle or 70,
		slidingTackle = stats and stats.slidingTackle or 70,
		defensiveAwareness = stats and stats.defensiveAwareness or 70,
		interceptions = stats and stats.interceptions or 70,
		dribbling = stats and stats.dribbling or 70,
		ballControl = stats and stats.ballControl or 70,
		balance = stats and stats.balance or 70,
		reactions = stats and stats.reactions or (autoKeeper and 78 or 70),
		gkDiving = autoKeeper and 76 or nil,
		gkReflexes = autoKeeper and 78 or nil,
		gkHandling = autoKeeper and 72 or nil,
		gkPositioning = autoKeeper and 76 or nil,
		VTRPlaySimpleKeeper = autoKeeper,
		strength = stats and stats.strength or 70,
		aggression = stats and stats.aggression or 70,
		jumping = stats and stats.jumping or 70,
		headingAccuracy = stats and stats.headingAccuracy or 70,
		attackingPosition = stats and stats.attackingPosition or 70,
		composure = stats and stats.composure or 70,
		skillMoves = stats and stats.skillMoves or 1,
		weakFoot = stats and stats.weakFoot or 3,
		positions = {role},
		PlayBuilder = builder,
		PlayArchetype = builder and builder.Archetype or nil,
		PlayTraitA = builder and builder.TraitA or nil,
		PlayTraitB = builder and builder.TraitB or nil,
		PlayTraitLevels = builder and builder.Traits or nil,
		PlayStyle = builder and builder.Style or nil,
		FormationCoordinate = {X = slot.X, Y = slot.Y},
		FormationLabel = slot.Label,
		ExpectedPosition = slot.Position,
	}
end

local function fiveVFiveTeam(side: string, players: {Player}, color: string, accent: string, teamSize: number, buildersByUserId: {[number]: any}?): any
	local starting = {}
	for index, slot in fiveVFiveSlots(teamSize) do
		local source = slot.Automatic and nil or players[index - 1]
		local builder = source and buildersByUserId and buildersByUserId[source.UserId] or nil
		table.insert(starting, fiveVFiveCard(source and (source.DisplayName ~= "" and source.DisplayName or source.Name) or (side .. " AUTO GK"), source and source.UserId or 0, slot, index, builder))
	end
	local starPlayers = {}
	for index = 1, math.min(3, #starting) do
		table.insert(starPlayers, starting[index])
	end
	local totalOverall = 0
	local counted = 0
	for _, playerCard in starting do
		if tonumber(playerCard.UserId) and tonumber(playerCard.UserId) > 0 then
			totalOverall += tonumber(playerCard.overall) or 70
			counted += 1
		end
	end
	local teamOverall = counted > 0 and math.floor(totalOverall / counted + 0.5) or 70
	return {
		Team = {
			teamId = "fivevfive_" .. string.lower(side),
			teamName = side == "Home" and "PLAY HOME" or "PLAY AWAY",
			logo = side == "Home" and "H" or "A",
			country = "ONLINE",
			league = "PLAY",
			overall = teamOverall,
			attack = teamOverall,
			midfield = teamOverall,
			defense = teamOverall,
			colors = {Primary = color, Secondary = "050505", Accent = accent},
			kits = {
				Home = {Primary = color, Secondary = "050505", Accent = accent, NumberColor = "050505", Style = "Solid"},
				Away = {Primary = color, Secondary = "050505", Accent = accent, NumberColor = "050505", Style = "Solid"},
			},
			formation = "5V5",
			starPlayers = starPlayers,
		},
		Formation = "5V5",
		StartingXI = starting,
		Bench = {},
	}
end

function Service:StartFiveVFiveMatch(participants: {Player}, data: any): (boolean, string, any?)
	local teamSize = math.clamp(math.floor(tonumber(data and data.TeamSize) or 5), 1, 5)
	local required = teamSize * 2
	if #participants < required then return false, "Need " .. tostring(required) .. " players for this lobby.", nil end
	for _, participant in participants do self:EndMatch(participant, false) end
	local homePlayers = {}
	local awayPlayers = {}
	local teamByUserId = {}
	local buildersByUserId = {}
	if type(data and data.Players) == "table" then
		for _, entry in data.Players do
			local userId = tonumber(entry.UserId)
			local team = tostring(entry.Team or "")
			if userId then
				buildersByUserId[userId] = PlayBuilderConfig.Normalize(entry.PlayBuilder)
			end
			if userId and (team == "Home" or team == "Away") then
				teamByUserId[userId] = team
			end
		end
	end
	for _, participant in participants do
		local team = teamByUserId[participant.UserId]
		if team == "Home" and #homePlayers < teamSize then
			table.insert(homePlayers, participant)
		elseif team == "Away" and #awayPlayers < teamSize then
			table.insert(awayPlayers, participant)
		end
	end
	for _, participant in participants do
		if not table.find(homePlayers, participant) and not table.find(awayPlayers, participant) then
			if #homePlayers < teamSize then
				table.insert(homePlayers, participant)
			elseif #awayPlayers < teamSize then
				table.insert(awayPlayers, participant)
			end
		end
	end
	if #homePlayers ~= teamSize or #awayPlayers ~= teamSize then return false, "PLAY teams were not assigned correctly.", nil end
	local setup = {
		MatchLength = 3,
		MatchFormat = "Quick",
		RealSeconds = 2 * 60,
		SinglePeriod = true,
		ClockGameSeconds = 2 * 60,
		NoAddedTime = true,
		Difficulty = "World Class",
		MatchType = "FiveVFive",
		HomeTeamId = "fivevfive_home",
		AwayTeamId = "fivevfive_away",
		HomeKit = "Home",
		AwayKit = "Away",
		Weather = "Clear",
		Time = "Evening",
		Completed = true,
		FiveVFive = true,
		TeamSize = teamSize,
		PlayParkIntro = true,
		PlayPlayers = data and data.Players or nil,
		SkipPrematch = false,
		NoPresentation = false,
		RedCardsEnabled = false,
		ForceCameraMode = "PlayThirdPerson",
	}
	local homeRoster = fiveVFiveTeam("Home", homePlayers, "B7FF1A", "FFFFFF", teamSize, buildersByUserId)
	local awayRoster = fiveVFiveTeam("Away", awayPlayers, "2F6BFF", "FFFFFF", teamSize, buildersByUserId)
	local success, message, payload = self:StartMatch(homePlayers[1], setup, awayPlayers[1], setup, homeRoster, awayRoster)
	if not success then return success, message, payload end
	local session = self:GetSession(homePlayers[1])
	if not session then return false, "5v5 session did not start.", nil end
	session.FiveVFive = true
	session.PlayWinPackGrant = self.PlayWinPackGrant
	session.MatchId = tostring(data and data.MatchId or HttpService:GenerateGUID(false))
	session.ReturnPlaceId = tonumber(data and data.ReturnPlaceId) or game.PlaceId
	local function attachParticipant(participant: Player, side: string, model: Model?)
		local character = participant.Character
		local hum = character and character:FindFirstChildOfClass("Humanoid")
		local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
		if not table.find(session.Players, participant) then table.insert(session.Players, participant) end
		session.PlayerSides[participant] = side
		self.Sessions[participant] = session
		session.PlayerState[participant] = session.PlayerState[participant] or {
			Stamina = Config.Stamina.Maximum,
			Endurance = Config.Stamina.Maximum,
			SprintRequested = false,
			SprintActual = false,
			SprintLastSignalAt = 0,
			PreviousSpeed = hum and hum.WalkSpeed or 16,
			PreviousJump = hum and hum.JumpPower or 50,
			ReturnCFrame = character and character:GetPivot() or CFrame.new(),
		}
		session.PauseSecondsByPlayer[participant] = session.PauseSecondsByPlayer[participant] or 60
		CharacterVisibilityService.HidePlayer(participant, "PlayMatch")
		CharacterVisibilityService.ShowPlayer(participant, "PlayQueue")
		CharacterVisibilityService.ShowPlayer(participant, "PlayLobby")
		if character and hum and root then
			character:PivotTo(session.World.PitchCFrame * CFrame.new(side == "Home" and -18 or 18, -85, 0))
			root.Anchored = true
			root.AssemblyLinearVelocity = Vector3.zero
			root.AssemblyAngularVelocity = Vector3.zero
			character:SetAttribute("VTRParked", true)
			character:SetAttribute("VTRCinematicParked", true)
			hum.WalkSpeed = 0
			hum.JumpPower = 0
		end
		participant:SetAttribute("VTRInMatch", true)
		if model then
			session.TeamControl.PlayerSides[participant] = side
			if session.TeamControl.LockActive then
				session.TeamControl:LockActive(participant, model, "FiveVFive")
			else
				session.TeamControl:SetActive(participant, model, "FiveVFive")
			end
			model:SetAttribute("VTRFiveVFiveAssignedUserId", participant.UserId)
		end
	end
	local _,homeFieldPlayers=playTeamRoleModels(session.Teams.Home)
	local _,awayFieldPlayers=playTeamRoleModels(session.Teams.Away)
	for index, participant in homePlayers do
		local model = homeFieldPlayers[index]
		attachParticipant(participant, "Home", model)
	end
	for index, participant in awayPlayers do
		local model = awayFieldPlayers[index]
		attachParticipant(participant, "Away", model)
	end
	for _, model in session.Teams.Home do
		model:SetAttribute("VTRFiveVFive", true)
		applyPlayTeamRing(model,"Home")
		if tostring(model:GetAttribute("position") or "") == "GK" then
			model:SetAttribute("VTRFiveVFiveAIKeeper", true)
			model:SetAttribute("controlledByUser", false)
			model:SetAttribute("aiControlled", false)
			model:SetAttribute("AIAssignment","GoalkeeperPosition")
			model:SetAttribute("VTRUserId", nil)
		end
	end
	for _, model in session.Teams.Away do
		model:SetAttribute("VTRFiveVFive", true)
		applyPlayTeamRing(model,"Away")
		if tostring(model:GetAttribute("position") or "") == "GK" then
			model:SetAttribute("VTRFiveVFiveAIKeeper", true)
			model:SetAttribute("controlledByUser", false)
			model:SetAttribute("aiControlled", false)
			model:SetAttribute("AIAssignment","GoalkeeperPosition")
			model:SetAttribute("VTRUserId", nil)
		end
	end
	applyPlayLobbySpawnLayout(session, teamSize)
	placePlayBallAtStart(session)
	local summaryHome = {teamName = homeRoster.Team.teamName, logo = homeRoster.Team.logo, overall = homeRoster.Team.overall, attack = homeRoster.Team.attack, midfield = homeRoster.Team.midfield, defense = homeRoster.Team.defense, colors = homeRoster.Team.colors}
	local summaryAway = {teamName = awayRoster.Team.teamName, logo = awayRoster.Team.logo, overall = awayRoster.Team.overall, attack = awayRoster.Team.attack, midfield = awayRoster.Team.midfield, defense = awayRoster.Team.defense, colors = awayRoster.Team.colors}
	local function fireStart(participant: Player)
		local side = session.PlayerSides[participant] or "Home"
		local activePlayer = session.TeamControl:GetActive(participant)
		local startPayload = {
			Type = "MatchStarted",
			MatchSessionId = session.World.Folder.Name,
			Ranked = false,
			FiveVFive = true,
			ForceCameraMode = "PlayThirdPerson",
			WatchMode = false,
			PracticeMode = false,
			PlayLive = session.Running == true and session.Phase == "IN PLAY",
			NoPrematch = false,
			PrematchSkipDelay = 0,
			PresentationDuration = 4,
			PlayParkName = session.Setup and session.Setup.PlayParkName or "VOLTRA PARK",
			PlayParkImage = session.Setup and session.Setup.PlayParkImage or nil,
			PlayPlayers = data and data.Players or nil,
			HomeOverall = summaryHome.overall,
			AwayOverall = summaryAway.overall,
			ControlledSide = side,
			Opponent = side == "Home" and "5V5 AWAY" or "5V5 HOME",
			WorldName = session.World.Folder.Name,
			Ball = session.World.Ball,
			Home = homeRoster.Team.teamName,
			Away = awayRoster.Team.teamName,
			HomeSummary = summaryHome,
			AwaySummary = summaryAway,
			HomeLogo = homeRoster.Team.logo,
			AwayLogo = awayRoster.Team.logo,
			HomeColor = homeRoster.Team.colors.Primary,
			AwayColor = awayRoster.Team.colors.Primary,
			HomeTeamId = homeRoster.Team.teamId,
			AwayTeamId = awayRoster.Team.teamId,
			HomeKitData = session.Kits and session.Kits.Home or nil,
			AwayKitData = session.Kits and session.Kits.Away or nil,
			HomeFormation = "5V5",
			AwayFormation = "5V5",
			HomeSetup = {Formation = "5V5"},
			AwaySetup = {Formation = "5V5"},
			HomeLineup = homeRoster.StartingXI,
			AwayLineup = awayRoster.StartingXI,
			HomeBench = {},
			AwayBench = {},
			Duration = session.Remaining,
			Difficulty = "World Class",
			ActivePlayer = activePlayer,
			ActivePlayerName = activePlayer and activePlayer.Name or nil,
			TeamModels = session.Teams,
			PitchCFrame = session.World.PitchCFrame,
			PitchWidth = session.World.Width,
			PitchLength = session.World.Length,
		}
		session.MatchStartPayloads[participant] = startPayload
		self.State:FireClient(participant, startPayload)
	end
	for _, participant in session.Players do fireStart(participant) end
	task.spawn(function()
		local deadline = os.clock() + 16
		while not session.Ended and os.clock() < deadline and not allParticipantsReady(session, "ClientReady") do
			task.wait(.75)
			for _, participant in session.Players do
				if participant.Parent == Players and not session.ClientReady[participant] then
					fireStart(participant)
					if session.Running == true and session.Phase == "IN PLAY" then
						local active = session.TeamControl and session.TeamControl:GetActive(participant) or nil
						if active and active.Parent then
							self.State:FireClient(participant, {
								Type = "ActivePlayer",
								Model = active,
								Name = active:GetAttribute("DisplayName"),
								Position = active:GetAttribute("position"),
								Reason = "FiveVFiveLive",
							})
						end
						local ball = session.World and session.World.Ball
						if ball and ball.Parent then
							self.State:FireClient(participant, {Type = "PlayBallReady", Ball = ball, Position = ball.Position})
						end
						self.State:FireClient(participant, {Type = "Phase", Phase = "IN PLAY"})
						firePlayLiveState(self.State, session, participant, "StartupResend")
					end
				end
			end
		end
	end)
	session.PlayStartupEarliestAt = os.clock() + 5
	session.PlayStartupDeadline = os.clock() + 9
	local function startPlayKickoff(force: boolean?)
		if session.Ended or session.Running or session.Phase ~= "PRE MATCH" or session.PlayKickoffStarting then
			return
		end
		if force ~= true and not allParticipantsReady(session, "ClientReady") then
			return
		end
		session.PlayKickoffStarting = true
		applyPlayLobbySpawnLayout(session, teamSize)
		placePlayBallAtStart(session)
		session.PrematchSkipped = true
		self:_startSetPiece(session, "Kickoff", "Home", session.World.PitchCFrame.Position)
		session.PlayKickoffStarting = nil
	end
	session.StartPlayKickoff = startPlayKickoff
	task.delay(2, function()
		if session.Ended or session.Running or session.Phase ~= "PRE MATCH" then return end
		applyPlayLobbySpawnLayout(session, teamSize)
		placePlayBallAtStart(session)
	end)
	task.delay(5, function()
		startPlayKickoff(false)
	end)
	task.delay(9, function()
		startPlayKickoff(true)
	end)
	return true, tostring(teamSize) .. "v" .. tostring(teamSize) .. " match loaded.", payload
end

function Service:GetFiveVFiveSession(matchId: string): any?
	for _, session in self.Sessions do
		if session and session.FiveVFive==true and tostring(session.MatchId or "")==tostring(matchId or "") and not session.Ended then
			return session
		end
	end
	return nil
end

function Service:GetFiveVFiveSessions(): {any}
	local sessions = {}
	local seen: {[any]: boolean} = {}
	for _, session in self.Sessions do
		if session and session.FiveVFive==true and not session.Ended and not seen[session] then
			seen[session] = true
			table.insert(sessions, session)
		end
	end
	return sessions
end

function Service:CancelFiveVFiveMatches(reason: string?): {any}
	local cancelled = {}
	for _, session in self:GetFiveVFiveSessions() do
		local players = {}
		for _, participant in session.Players or {} do
			table.insert(players, {UserId = participant.UserId, Name = participant.Name, DisplayName = participant.DisplayName})
		end
		table.insert(cancelled, {MatchId = tostring(session.MatchId or ""), Players = players})
		session.ForfeitReason = reason or "DeveloperCancel"
		session.FiveVFiveCancelled = true
		self:EndMatch(session.StepOwner, true)
	end
	return cancelled
end

function Service:RejoinFiveVFivePlayer(player: Player, data: any): (boolean, string)
	local session = self:GetFiveVFiveSession(tostring(data and data.MatchId or ""))
	if not session then return false, "5v5 match is no longer running." end
	local assigned: Model? = nil
	local side = "Home"
	for _, teamSide in {"Home","Away"} do
		for _, model in session.Teams[teamSide] or {} do
			if tonumber(model:GetAttribute("VTRFiveVFiveAssignedUserId")) == player.UserId then
				assigned = model
				side = teamSide
				break
			end
		end
	end
	if not assigned then return false, "Your 5v5 slot was not found." end
	local character = player.Character
	local hum = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not character or not hum or not root then return false, "Character is not ready." end
	if not table.find(session.Players, player) then table.insert(session.Players, player) end
	session.PlayerSides[player] = side
	self.Sessions[player] = session
	session.PlayerState[player] = {
		Stamina = Config.Stamina.Maximum,
		Endurance = Config.Stamina.Maximum,
		SprintRequested = false,
		SprintActual = false,
		SprintLastSignalAt = 0,
		PreviousSpeed = hum.WalkSpeed,
		PreviousJump = hum.JumpPower,
		ReturnCFrame = character:GetPivot(),
	}
	session.PauseSecondsByPlayer[player] = 60
	character:PivotTo(session.World.PitchCFrame * CFrame.new(side=="Home" and -18 or 18, -85, 0))
	root.Anchored = true
	root.AssemblyLinearVelocity = Vector3.zero
	root.AssemblyAngularVelocity = Vector3.zero
	character:SetAttribute("VTRParked", true)
	character:SetAttribute("VTRCinematicParked", true)
	hum.WalkSpeed = 0
	hum.JumpPower = 0
	player:SetAttribute("VTRInMatch", true)
	session.TeamControl.PlayerSides[player] = side
	if session.TeamControl.LockActive then
		session.TeamControl:LockActive(player, assigned, "FiveVFiveRejoin")
	else
		session.TeamControl:SetActive(player, assigned, "FiveVFiveRejoin")
	end
	local payload = {
		Type = "MatchStarted",
		MatchSessionId = session.World.Folder.Name,
		Ranked = false,
		FiveVFive = true,
		ForceCameraMode = "PlayThirdPerson",
		WatchMode = false,
		PracticeMode = false,
		PrematchSkipDelay = 0,
		ControlledSide = side,
		Opponent = side=="Home" and "5V5 AWAY" or "5V5 HOME",
		WorldName = session.World.Folder.Name,
		Ball = session.World.Ball,
		Home = "5V5 HOME",
		Away = "5V5 AWAY",
		HomeSummary = {teamName="5V5 HOME",logo="H",overall=70,attack=70,midfield=70,defense=70},
		AwaySummary = {teamName="5V5 AWAY",logo="A",overall=70,attack=70,midfield=70,defense=70},
		HomeLogo = "H",
		AwayLogo = "A",
		HomeColor = "B7FF1A",
		AwayColor = "2F6BFF",
		HomeTeamId = "fivevfive_home",
		AwayTeamId = "fivevfive_away",
		HomeFormation = "5V5",
		AwayFormation = "5V5",
		HomeSetup = {Formation="5V5"},
		AwaySetup = {Formation="5V5"},
		HomeLineup = {},
		AwayLineup = {},
		HomeBench = {},
		AwayBench = {},
		Duration = session.Remaining,
		Difficulty = "World Class",
		ActivePlayer = assigned,
		ActivePlayerName = assigned.Name,
		TeamModels = session.Teams,
		PitchCFrame = session.World.PitchCFrame,
		PitchWidth = session.World.Width,
		PitchLength = session.World.Length,
	}
	self.State:FireClient(player, payload)
	return true, "Rejoined 5v5 match."
end

function Service:_fiveVFiveTeamSize(session:any): number
	return math.clamp(math.floor(tonumber(session and session.Setup and session.Setup.TeamSize) or tonumber(session and session.TeamSize) or 5), 1, 5)
end

function Service:_releaseFiveVFiveActive(player: Player?)
	if player and self.FiveVFiveQueue and self.FiveVFiveQueue.ReleaseActivePlayer then
		pcall(function()
			self.FiveVFiveQueue:ReleaseActivePlayer(player)
		end)
	end
end

function Service:_releaseFiveVFiveMatch(session:any)
	if session and session.FiveVFive==true and self.FiveVFiveQueue and self.FiveVFiveQueue.ReleaseActiveMatch then
		pcall(function()
			self.FiveVFiveQueue:ReleaseActiveMatch({Players = session.Players or {}})
		end)
	end
end

function Service:_detachFiveVFivePlayer(session:any, player: Player, reason:string?, notifyClient:boolean): boolean
	if not session or session.FiveVFive~=true then return false end
	local side=session.PlayerSides and session.PlayerSides[player] or "Home"
	local homeScore=session.World and session.World.HomeScore and session.World.HomeScore.Value or 0
	local awayScore=session.World and session.World.AwayScore and session.World.AwayScore.Value or 0
	local assigned=session.TeamControl and session.TeamControl.GetActive and session.TeamControl:GetActive(player) or nil
	if assigned then
		assigned:SetAttribute("VTRFiveVFiveAssignedUserId", nil)
		assigned:SetAttribute("VTRUserId", nil)
		assigned:SetAttribute("controlledByUser", false)
		assigned:SetAttribute("aiControlled", true)
	end
	if notifyClient and player.Parent==Players then
		self.State:FireClient(player,{Type="MatchEnded",Ranked=false,FiveVFive=true,LocalSide=side,Result="Left",Forfeit=false,ForfeitReason=reason or "Leave",Home=homeScore,Away=awayScore,ResultDelay=0,PostMatchSummarySeconds=0,NextMatchInputSeconds=1})
	end
	local character=player.Character
	local state=session.PlayerState and session.PlayerState[player]
	if character then
		local accountRoot=character:FindFirstChild("HumanoidRootPart")::BasePart?
		if accountRoot then accountRoot.Anchored=false;accountRoot.AssemblyLinearVelocity=Vector3.zero;accountRoot.AssemblyAngularVelocity=Vector3.zero end
		character:SetAttribute("VTRParked",nil);character:SetAttribute("VTRCinematicParked",nil);character:SetAttribute("VTRSession",nil);character:SetAttribute("VTRSprinting",nil)
		character:PivotTo(safeReturnCFrame(state))
		local humanoid=character:FindFirstChildOfClass("Humanoid")
		if humanoid then humanoid.WalkSpeed=state and state.PreviousSpeed or 16;humanoid.JumpPower=state and state.PreviousJump or 50;humanoid.AutoRotate=true;humanoid.PlatformStand=false;humanoid.Sit=false;humanoid.Health=math.max(1,humanoid.MaxHealth)end
	end
	if session.LocalPausedPlayers then session.LocalPausedPlayers[player]=nil end
	if session.TeamControl then session.TeamControl:Destroy(player)end
	self.Sessions[player]=nil
	if session.PlayerSides then session.PlayerSides[player]=nil end
	if session.PlayerState then session.PlayerState[player]=nil end
	if session.PauseSecondsByPlayer then session.PauseSecondsByPlayer[player]=nil end
	for index=#(session.Players or{}),1,-1 do
		if session.Players[index]==player then table.remove(session.Players,index)end
	end
	if player.Parent==Players then player:SetAttribute("VTRInMatch",false)end
	CharacterVisibilityService.ShowPlayer(player, "PlayQueue")
	CharacterVisibilityService.ShowPlayer(player, "PlayLobby")
	CharacterVisibilityService.ShowPlayer(player, "PlayMatch")
	self:_releaseFiveVFiveActive(player)
	if session.StepOwner==player then session.StepOwner=session.Players and session.Players[1] or nil end
	if #(session.Players or{})<=0 then
		session.Ended=true
		session.Running=false
		if session.LinkDebug then session.LinkDebug:Destroy()end
		if session.AI then session.AI:Destroy()end
		if session.Animations then session.Animations:Destroy()end
		if session.OfficialAnimations then session.OfficialAnimations:Destroy()end
		restoreStandVisuals(session.World)
		if session.World and session.World.Folder and session.World.Folder.Parent then session.World.Folder:Destroy()end
	end
	return true
end

function Service:ClearFiveVFivePlayer(player: Player, reason: string?): boolean
	local session=self.Sessions[player]
	if not session or session.FiveVFive~=true then return false end
	if self:_fiveVFiveTeamSize(session)<=1 then
		return self:EndMatch(player,false)
	end
	return self:_detachFiveVFivePlayer(session,player,reason or"NewLobby",false)
end

function Service:GetSession(player:Player):any?return self.Sessions[player]end

function Service:ApplyAIBehaviorLive(player: Player, side: string, tactics: any): (boolean, string, any?)
	local session = self:GetSession(player)
	if not session or session.Ended then
		return false, "No live match found.", nil
	end
	if session.Ranked == true or worldCupSession(session) then
		return false, "Live AI tuning is disabled for this match.", nil
	end
	local targetSide = side == "Away" and "Away" or "Home"
	local normalized = sanitizeRuntimeTactics(tactics)
	if not session.AI or not session.AI.UpdateTactics then
		return false, "AI service is not active.", nil
	end
	session.AI:UpdateTactics(targetSide, normalized)
	if session.AI.ClearTransientPlans then
		session.AI:ClearTransientPlans(targetSide)
	end
	session.Setup = session.Setup or {}
	if targetSide == "Away" then
		session.Setup.AwayTactics = normalized
	else
		session.Setup.HomeTactics = normalized
	end
	if session.AILab then
		session.AILab.Applied = session.AILab.Applied or {}
		session.AILab.Applied[targetSide] = normalized
		session.AILab.AppliedAt = os.time()
	end
	return true, "AI behavior applied to " .. targetSide .. ".", {Side = targetSide, Tactics = normalized}
end
local kickoffFormation={
	Vector2.new(0,76),Vector2.new(-42,55),Vector2.new(-15,58),Vector2.new(15,58),Vector2.new(42,55),
	Vector2.new(-28,22),Vector2.new(0,30),Vector2.new(28,22),Vector2.new(-38,-22),Vector2.new(0,-34),Vector2.new(38,-22),
}

function Service:_syncPositions(session:any)
	for _,model in session.Models do local modelRoot=model:FindFirstChild("HumanoidRootPart")::BasePart?;if modelRoot then session.LastPositions[model]=modelRoot.Position end end
end

function Service:_ensurePresentationOfficials(session:any):{Model}
	if session.PresentationOfficials then return session.PresentationOfficials end
	local officials={}
	local team={teamId="voltra_officials",logo="V"}
	for index=1,3 do
		local kit=index==1 and{Primary="B7FF1A",Secondary="050505",Accent="FFFFFF",NumberColor="050505",Style="Lightning Trim"}or{Primary="FF7A00",Secondary="050505",Accent="B7FF1A",NumberColor="050505",Style="Lightning Trim"}
		local model=MatchCharacterFactory.Create({
			playerId="official_"..index,
			shortName=index==1 and "REF" or "AR"..tostring(index-1),
			displayName=index==1 and "VOLTRA REFEREE" or "VOLTRA ASSISTANT REFEREE",
			bestPosition="REF",
			overall=80,
			appearance={skinTone=index==1 and "Tan" or index==2 and "Light" or "MediumBrown",hairColor=index==2 and "Brown" or "Black",hairStyle=index==3 and "Shaved" or "BuzzCut"},
		},team,"Official",index,kit)
		model.Name="Official_"..index
		model:SetAttribute("VTROfficial",true)
		model:SetAttribute("VTRTeam","Officials")
		model.Parent=session.World.Folder
		table.insert(officials,model)
	end
	session.PresentationOfficials=officials
	session.OfficialAnimations=MatchAnimationService.new(officials)
	return officials
end

function Service:_destroyPresentationOfficials(session:any)
	if session.OfficialAnimations then session.OfficialAnimations:Destroy();session.OfficialAnimations=nil end
	for _,model in session.PresentationOfficials or{}do
		if model and model.Parent then model:Destroy()end
	end
	session.PresentationOfficials=nil
end

function Service:_presentationFrame(session:any,model:Model,index:number,side:string,stage:string):CFrame
	local sign=side=="Home"and 1 or-1
	local pitch=session.World.PitchCFrame
	local width=session.World.Width
	local length=session.World.Length
	local target=pitch.Position
	if stage=="Tunnel"then
		local tunnel=markerCFrame("Tunnel")
		if tunnel then
			local lane=side=="Home"and-5.1 or side=="Away"and 5.1 or index==2 and-3.1 or index==3 and 3.1 or 0
			local row=side=="Official"and(index==1 and 25.0 or 21.0)or index*1.45+(side=="Away"and .72 or 0)
			local world=(tunnel*CFrame.new(lane,3,row)).Position
			return lookAtFlat(world,(tunnel*CFrame.new(lane,3,row+10)).Position)
		end
		local row=index%2==0 and 1 or-1
		local localPos=Vector3.new(row*5.2,3,-length*.5-34-sign*(index*.55))
		if side=="Away"then localPos=Vector3.new(row*9.2,3,-length*.5-40-sign*(index*.55))end
		local world=pitch:PointToWorldSpace(localPos)
		return lookAtFlat(world,pitch:PointToWorldSpace(Vector3.new(0,3,-length*.5)))
	elseif stage=="Walkout"then
		local tunnel=markerCFrame("Tunnel")
		local anthem=markerCFrame("AnthemPoint")
		if tunnel and anthem then
			local lane=side=="Home"and-6.2 or side=="Away"and 6.2 or index==2 and-3.2 or index==3 and 3.2 or 0
			local followGap=side=="Official"and(index==1 and 19.0 or 15.0)or index*1.35
			local base=tunnel:Lerp(anthem,.36)
			local world=(base*CFrame.new(lane,3,followGap)).Position
			return lookAtFlat(world,(anthem*CFrame.new(lane,3,0)).Position)
		end
		local lane=side=="Home"and-5.5 or 5.5
		local localPos=Vector3.new(lane+(index%2==0 and 1.2 or-1.2),3,-length*.32-index*2.1)
		local world=pitch:PointToWorldSpace(localPos)
		return lookAtFlat(world,pitch:PointToWorldSpace(Vector3.new(lane,3,0)))
	elseif stage=="Lineup"then
		local anthem=markerCFrame("AnthemPoint")
		if anthem then
			if side=="Official"then
				local x=index==1 and 0 or index==2 and -3.1 or 3.1
				local world=(anthem*CFrame.new(x,3,0)).Position
				return lookAtFlat(world,(anthem*CFrame.new(x,3,-10)).Position)
			end
			local spacing=3.15
			local start=side=="Home"and -38 or 6
			local x=start+(index-1)*spacing
			local world=(anthem*CFrame.new(x,3,0)).Position
			return lookAtFlat(world,(anthem*CFrame.new(x,3,-10)).Position)
		end
		local x=-width*.42+(index-1)*(width*.84/10)
		local z=side=="Home"and-8 or 8
		local world=pitch:PointToWorldSpace(Vector3.new(x,3,z))
		return lookAtFlat(world,pitch:PointToWorldSpace(Vector3.new(0,3,0)))
	elseif stage=="Kickoff"then
		local formation=session.Formation and session.Formation[side]
		local point=formation and formation[index]or Vector2.zero
		local z=point.Y*sign
		local restartTeam="Home"
		local ownSign=sign
		if side==restartTeam and index==10 then
			local world=pitch:PointToWorldSpace(Vector3.new(0,3,ownSign*1.8))
			local face=pitch:PointToWorldSpace(Vector3.new(0,3,-ownSign*12))
			return lookAtFlat(world,face)
		elseif side==restartTeam and index==7 then
			local world=pitch:PointToWorldSpace(Vector3.new(8,3,ownSign*7.5))
			return lookAtFlat(world,pitch.Position)
		end
		local minDistance=side==restartTeam and 12 or 62
		z=ownSign*math.max(math.abs(z),minDistance)
		local world=pitch:PointToWorldSpace(Vector3.new(point.X,3,z))
		local face=pitch.Position
		return lookAtFlat(world,face)
	end
	local root=modelRoot(model)
	return root and root.CFrame or pitch
end

function Service:_movePresentationModel(session:any,model:Model,target:CFrame,duration:number,state:string)
	if presentationStopped(session)then return end
	local root=modelRoot(model)
	if not root then return end
	root.Anchored=true
	root.AssemblyLinearVelocity=Vector3.zero
	root.AssemblyAngularVelocity=Vector3.zero
	model:SetAttribute("VTRPresentationState",state)
	model:SetAttribute("VTRForceIdle",nil)
	local animations=if model:GetAttribute("VTROfficial")==true then session.OfficialAnimations else session.Animations
	if animations then
		local animationName="Walk"
		if state=="LineupIdle"or state=="KickoffReady"then
			animationName=model:GetAttribute("position")=="GK"and"GoalkeeperIdle"or"Idle"
		end
		animations:_movement(model,animationName,1)
	end
	if duration <= 0 then
		model:PivotTo(target)
	else
		local tween=TweenService:Create(root,TweenInfo.new(duration,Enum.EasingStyle.Sine,Enum.EasingDirection.InOut),{CFrame=target})
		session.PresentationTweens=session.PresentationTweens or{}
		session.PresentationTweens[tween]=true
		tween:Play()
		local finished=false
		local connection=tween.Completed:Connect(function()finished=true end)
		while model.Parent and not finished and not presentationStopped(session)do task.wait()end
		connection:Disconnect()
		if session.PresentationTweens then session.PresentationTweens[tween]=nil end
		tween:Cancel()
	end
	if presentationStopped(session)then
		if animations then animations:ForceIdle(model)end
		return
	end
	if model.Parent then model:PivotTo(target)end
	if animations then animations:ForceIdle(model)end
end

function Service:_cancelPrematchPresentation(session:any)
	session.PresentationActive=false
	if session.PresentationTweens then
		for tween in session.PresentationTweens do
			pcall(function()tween:Cancel()end)
		end
		session.PresentationTweens=nil
	end
	self:_destroyPresentationOfficials(session)
	for _,model in session.Models do
		local root=modelRoot(model)
		if root then
			root.AssemblyLinearVelocity=Vector3.zero
			root.AssemblyAngularVelocity=Vector3.zero
		end
		if session.Animations then session.Animations:ForceIdle(model)end
	end
end

function Service:_movePresentationStage(session:any,stage:string,duration:number)
	if presentationStopped(session)then return end
	local jobs={}
	for _,side in{"Home","Away"}do
		for index,model in session.Teams[side]or{}do
			table.insert(jobs,task.spawn(function()
				self:_movePresentationModel(session,model,self:_presentationFrame(session,model,index,side,stage),duration,stage=="Kickoff"and"KickoffReady"or stage=="Lineup"and"LineupIdle"or"WalkForward")
			end))
		end
	end
	if stage~="Kickoff"then
		for index,model in self:_ensurePresentationOfficials(session)do
			table.insert(jobs,task.spawn(function()
				self:_movePresentationModel(session,model,self:_presentationFrame(session,model,index,"Official",stage),duration,stage=="Lineup"and"LineupIdle"or"WalkForward")
			end))
		end
	end
	local started=os.clock()
	while os.clock()-started<duration do
		if presentationStopped(session)then return end
		task.wait(.05)
	end
	if presentationStopped(session)then return end
	self:_syncPositions(session)
end

function Service:_teleportPresentationStage(session:any,stage:string,state:string)
	for _,side in{"Home","Away"}do
		for index,model in session.Teams[side]or{}do
			model:PivotTo(self:_presentationFrame(session,model,index,side,stage))
			local root=modelRoot(model)
			if root then root.Anchored=true;root.AssemblyLinearVelocity=Vector3.zero;root.AssemblyAngularVelocity=Vector3.zero end
			model:SetAttribute("VTRPresentationState",state)
			model:SetAttribute("VTRForceIdle",true)
			if session.Animations then session.Animations:ForceIdle(model)end
		end
	end
	if stage~="Kickoff"then
		for index,model in self:_ensurePresentationOfficials(session)do
			model:PivotTo(self:_presentationFrame(session,model,index,"Official",stage))
			local root=modelRoot(model)
			if root then root.Anchored=true;root.AssemblyLinearVelocity=Vector3.zero;root.AssemblyAngularVelocity=Vector3.zero end
			model:SetAttribute("VTRPresentationState",state)
			model:SetAttribute("VTRForceIdle",true)
			if session.OfficialAnimations then session.OfficialAnimations:ForceIdle(model)end
		end
	end
	self:_syncPositions(session)
end

function Service:_positionPrematchKickoff(session:any)
	self:_cancelPrematchPresentation(session)
	local half=session.Clock and session.Clock:Payload().Half or 1
	KickoffPositionService.Position(session.Teams,session.Formation,session.World.PitchCFrame,"Home",half)
	for _,model in session.Models do
		local root=modelRoot(model)
		if root then
			root.Anchored=true
			root.AssemblyLinearVelocity=Vector3.zero
			root.AssemblyAngularVelocity=Vector3.zero
		end
		model:SetAttribute("VTRPresentationState","KickoffReady")
		model:SetAttribute("VTRForceIdle",true)
		if session.Animations then session.Animations:ForceIdle(model)end
	end
	self:_syncPositions(session)
end

function Service:_startConfiguredMatch(session:any)
	local setup=session.Setup or{}
	local scenario=type(setup.KeyMomentsScenario)=="table"and setup.KeyMomentsScenario or nil
	if not scenario then
		local kickoffSide=setup.ClubFoundationTutorial==true and setup.TutorialResumePhase=="FullMatch"and"Away"or"Home"
		self:_startSetPiece(session,"Kickoff",kickoffSide,session.World.PitchCFrame.Position)
		return
	end
	local side=tostring(setup.PossessionSide or scenario.PossessionSide)=="Away"and"Away"or"Home"
	local restart=tostring(setup.RestartType or scenario.RestartType or"Kickoff")
	if restart~="FreeKick"and restart~="Penalty"then restart="Kickoff"end
	local location=session.World.PitchCFrame.Position
	if restart=="FreeKick"then
		local sign=attackSignForSide(session,side)
		location=session.World.PitchCFrame:PointToWorldSpace(Vector3.new(session.World.Width*.08,3,sign*(session.World.Length*.5-82)))
	end
	local controlled=tostring(setup.ControlledPlayer or scenario.ControlledPlayer or"")
	local forcedTaker=nil
	if controlled~=""then
		for _,model in session.Teams[side]or{}do
			if tostring(model:GetAttribute("position")or"")==controlled or tostring(model:GetAttribute("PlayerId")or"")==controlled then forcedTaker=model break end
		end
	end
	self:_startSetPiece(session,restart,side,location,forcedTaker)
end

function Service:_finishPrematchPresentation(session:any)
	if session.Ended or session.PresentationFinished or session.Phase~="PRE MATCH"then return end
	session.PresentationFinished=true
	self:_positionPrematchKickoff(session)
	task.delay(.15,function()
		if self.Sessions[session.Player]==session and not session.Ended and session.Phase=="PRE MATCH"then
			self:_startConfiguredMatch(session)
		end
	end)
end

function Service:_startPrematchPresentation(session:any)
	if session.PresentationActive or session.PresentationFinished then return end
	session.PresentationActive=true
	session.PresentationStartedAt=os.clock()
	for _,participant in session.Players do self:_track(session,participant,"playability_presentation_started",{})end
	local duration=session.Setup and session.Setup.PlayParkIntro==true and 4 or math.max(1,tonumber(session.Presentation and session.Presentation.Duration)or 8)
	self:_positionPrematchKickoff(session)
	session.PresentationActive=true
	task.spawn(function()
		local profile=tostring(session.PresentationProfile or"Standard")
		local earliest=session.PresentationStartedAt+(profile=="Acquisition"and.5 or math.max(.5,duration-.35))
		local deadline=session.PresentationStartedAt+duration
		while not presentationStopped(session)and os.clock()<deadline do
			if os.clock()>=earliest and allParticipantsReady(session,"PresentationReady")then break end
			task.wait(.05)
		end
		if not presentationStopped(session)then self:_finishPrematchPresentation(session)end
	end)
end

function Service:_beginClientReadiness(session:any)
	if session.ReadinessStarted then return end
	session.ReadinessStarted=true
	local function continueStart(force:boolean?)
		if session.ReadinessContinued or session.Ended or(force~=true and not allParticipantsReady(session,"ClientReady"))then return end
		session.ReadinessContinued=true
		session.ReadinessCompletedAt=os.clock()
		if session.WorldCupTutorial==true then
			self:_startWorldCupTutorial(session)
		elseif session.ShootingPractice==true then
			self:_resetShootingPractice(session,"START")
			self:_controlEnabled(session)
		elseif session.Setup and session.Setup.ClubFoundationTutorial==true and session.Setup.TutorialPenaltyResume==true then
			session.TutorialMatchRequirePenalties=true
			session.ExtraTimeStarted=true
			session.ExtraTimeCompleted=true
			self:_startRankedPenaltyShootout(session)
		elseif session.NoPrematch==true then
			session.PrematchSkipped=true
			self:_startConfiguredMatch(session)
		else
			for _,participant in session.Players do
				local payload=session.MatchStartPayloads[participant]
				if payload and participant.Parent==Players then
					local presentationPayload=table.clone(payload)
					presentationPayload.Type="PresentationStart"
					self.State:FireClient(participant,presentationPayload)
				end
			end
			self:_startPrematchPresentation(session)
		end
	end
	session.ContinueAfterClientReady=continueStart
	task.spawn(function()
		local timeout=math.max(2,tonumber(session.Presentation and session.Presentation.ReadinessTimeout)or 6)
		local deadline=os.clock()+timeout
		while not session.Ended and not allParticipantsReady(session,"ClientReady")and os.clock()<deadline do task.wait(.05)end
		if session.Ended or self.Sessions[session.Player]~=session then return end
		if session.Ranked==true and not allParticipantsReady(session,"ClientReady")then
			for _,participant in session.ExpectedParticipants do
				if participant.Parent==Players and session.ClientReady[participant]~=true then
					local payload=session.MatchStartPayloads[participant]
					if payload then self.State:FireClient(participant,payload)end
				end
			end
			return
		end
		continueStart(session.Ranked~=true)
	end)
end

function Service:_skipPrematch(session:any)
	if session.Ended or session.PrematchSkipped or session.PrematchSkipInProgress or session.Phase~="PRE MATCH"then return end
	session.PrematchSkipInProgress=true
	session.PrematchSkipped=true
	for _,participant in session.Players do self:_track(session,participant,"playability_presentation_skipped",{stageDuration=os.clock()-(tonumber(session.PresentationStartedAt)or os.clock())})end
	self:_positionPrematchKickoff(session)
	broadcast(self.State,session,{Type="PrematchSkip",Immediate=true})
	task.delay(.45,function()
		if self.Sessions[session.Player]==session and not session.Ended and session.Phase=="PRE MATCH"then
			self:_startConfiguredMatch(session)
		end
	end)
end

function Service:_forceEndPrematchForResult(session:any,reason:string?)
	if not session or session.Ended or session.Phase~="PRE MATCH"then return end
	session.PrematchSkipped=true
	session.PrematchSkipInProgress=false
	session.PresentationFinished=true
	session.PresentationReady=session.PresentationReady or{}
	for _,participant in session.Players or{}do
		session.PresentationReady[participant]=true
	end
	self:_cancelPrematchPresentation(session)
	broadcast(self.State,session,{Type="PrematchCancelled",Reason=reason or"Result"})
end

function Service:_setPieceRunup(session:any,model:Model?,actionType:string?)
	if not model or model:GetAttribute("VTRSetPieceTaker")~=true then return end
	local modelRoot=model:FindFirstChild("HumanoidRootPart")::BasePart?
	if not modelRoot then return end
	modelRoot.AssemblyLinearVelocity=Vector3.zero
	modelRoot.AssemblyAngularVelocity=Vector3.zero
	local ball=session.World and session.World.Ball
	if not ball then return end
	local toBall=Vector3.new(ball.Position.X-modelRoot.Position.X,0,ball.Position.Z-modelRoot.Position.Z)
	if toBall.Magnitude<1 then return end
	local direction=toBall.Unit
	local target=ball.Position-direction*1.85
	local targetPosition=Vector3.new(target.X,modelRoot.Position.Y,target.Z)
	local targetCFrame=CFrame.lookAt(targetPosition,Vector3.new(ball.Position.X,modelRoot.Position.Y,ball.Position.Z))
	if tostring(model:GetAttribute("VTRSetPieceKind")or"")=="Penalty" then
		model:PivotTo(targetCFrame)
		if session.Animations and actionType=="Shot" then session.Animations:PlayAction(model,"Shoot")end
		return
	end
	if actionType=="Shot" then
		model:SetAttribute("VTRForceIdle",nil)
		if session.Animations then session.Animations:_movement(model,"Jog",1.2)end
		local tween=TweenService:Create(modelRoot,TweenInfo.new(.18,Enum.EasingStyle.Quad,Enum.EasingDirection.In),{CFrame=targetCFrame})
		tween:Play()
		tween.Completed:Wait()
	else
		model:PivotTo(targetCFrame)
	end
end

function Service:_jumpFreeKickWall(session:any)
	if not session or not session.Models then return end
	for _,wallModel in session.Models do
		if wallModel:GetAttribute("VTRSetPieceWall")==true then
			local wallRoot=wallModel:FindFirstChild("HumanoidRootPart")::BasePart?
			local humanoid=wallModel:FindFirstChildOfClass("Humanoid")
			if wallRoot and humanoid then
				wallModel:SetAttribute("VTRBlocking",true)
				wallModel:SetAttribute("VTRWallJumpUntil",os.clock()+.95)
				wallModel:SetAttribute("VTRBlockUntil",os.clock()+1.1)
				wallRoot.AssemblyLinearVelocity=Vector3.new(0,34,0)
				humanoid:ChangeState(Enum.HumanoidStateType.Jumping)
			end
		end
	end
end

function Service:_setPlayersFrozen(session:any,frozen:boolean)
	if frozen then
		for _,state in session.PlayerState or{}do state.SprintRequested=false;state.SprintActual=false;state.SprintLastSignalAt=0 end
	end
	for _,model in session.Models do
		if session.FiveVFive==true then
			model:SetAttribute("VTRFrozen",frozen and true or nil)
		else
			model:SetAttribute("VTRFrozen",frozen)
		end
		local humanoid=model:FindFirstChildOfClass("Humanoid")
		local root=model:FindFirstChild("HumanoidRootPart")::BasePart?
		if humanoid then
			local keeperDiveLocked=model:GetAttribute("VTRKeeperDiveAnimationLocked")==true or model:GetAttribute("VTRGoalkeeperSaving")==true or model:GetAttribute("VTRGoalkeeperState")=="Diving" or model:GetAttribute("VTRGoalkeeperState")=="Falling"
			if frozen and keeperDiveLocked then
				model:SetAttribute("VTRFrozenIdle",nil)
				model:SetAttribute("VTRForceIdle",nil)
				humanoid:Move(Vector3.zero,false)
				continue
			end
			for _,state in{Enum.HumanoidStateType.FallingDown,Enum.HumanoidStateType.Ragdoll,Enum.HumanoidStateType.Physics,Enum.HumanoidStateType.PlatformStanding}do
				humanoid:SetStateEnabled(state,false)
			end
			if model:GetAttribute("VTRSentOff")==true then humanoid.WalkSpeed=0;humanoid:Move(Vector3.zero,false);model:SetAttribute("VTRForceIdle",true);continue end
			local exempt=false
			humanoid.WalkSpeed=frozen and 0 or Config.Movement.WalkSpeed
			if frozen then
				model:SetAttribute("VTRFrozenIdle",true)
				model:SetAttribute("VTRForceIdle",true)
				model:SetAttribute("VTRMoveMagnitude",0)
				model:SetAttribute("VTRSprinting",false)
				humanoid:Move(Vector3.zero,false)
				if root then root.Anchored=true;root.AssemblyLinearVelocity=Vector3.zero;root.AssemblyAngularVelocity=Vector3.zero end
				if session.Animations then session.Animations:ForceIdle(model)end
			elseif model:GetAttribute("VTRFrozenIdle")==true then
				model:SetAttribute("VTRFrozenIdle",nil)
				model:SetAttribute("VTRForceIdle",nil)
				humanoid.PlatformStand=false
				humanoid.Sit=false
				humanoid.AutoRotate=true
				humanoid:Move(Vector3.zero,false)
				humanoid:ChangeState(Enum.HumanoidStateType.Running)
				if root then root.Anchored=false;root.AssemblyLinearVelocity=Vector3.zero;root.AssemblyAngularVelocity=Vector3.zero end
			elseif root and root.Anchored then
				root.Anchored=false
				root.AssemblyLinearVelocity=Vector3.zero
				root.AssemblyAngularVelocity=Vector3.zero
				humanoid.PlatformStand=false
				humanoid.Sit=false
				humanoid.AutoRotate=true
				humanoid:ChangeState(Enum.HumanoidStateType.Running)
			end
		end
	end
end

function Service:_stabilizePlayers(session:any)
	for _,model in session.Models do
		if model:GetAttribute("VTRKeeperDiveAnimationLocked")==true or model:GetAttribute("VTRGoalkeeperSaving")==true then continue end
		local humanoid=model:FindFirstChildOfClass("Humanoid")
		local root=model:FindFirstChild("HumanoidRootPart")::BasePart?
		if humanoid then
			for _,state in{Enum.HumanoidStateType.FallingDown,Enum.HumanoidStateType.Ragdoll,Enum.HumanoidStateType.Physics,Enum.HumanoidStateType.PlatformStanding}do
				humanoid:SetStateEnabled(state,false)
			end
			humanoid.PlatformStand=false
			humanoid.Sit=false
			humanoid.AutoRotate=true
			humanoid:Move(Vector3.zero,false)
			humanoid:ChangeState(Enum.HumanoidStateType.GettingUp)
			task.defer(function()
				if humanoid.Parent then humanoid:ChangeState(Enum.HumanoidStateType.Running)end
			end)
		end
		if root then
			root.AssemblyLinearVelocity=Vector3.zero
			root.AssemblyAngularVelocity=Vector3.zero
		end
	end
end

function Service:_releasePlayersForLive(session:any)
	for _,model in session.Models do
		if model:GetAttribute("VTRSentOff")==true then continue end
		if session.FiveVFive==true then
			model:SetAttribute("VTRFrozen",nil)
		else
			model:SetAttribute("VTRFrozen",false)
		end
		model:SetAttribute("VTRFrozenIdle",nil)
		model:SetAttribute("VTRForceIdle",nil)
		if model:GetAttribute("VTRPresentationState")~=nil then model:SetAttribute("VTRPresentationState",nil)end
		if model:GetAttribute("VTRSetPieceTaker")~=nil then model:SetAttribute("VTRSetPieceTaker",nil)end
		if model:GetAttribute("VTRSetPieceKind")~=nil then model:SetAttribute("VTRSetPieceKind",nil)end
		local humanoid=model:FindFirstChildOfClass("Humanoid")
		local root=model:FindFirstChild("HumanoidRootPart")::BasePart?
		if humanoid then
			humanoid.PlatformStand=false
			humanoid.Sit=false
			humanoid.AutoRotate=true
			humanoid.WalkSpeed=Config.Movement.WalkSpeed
			humanoid:Move(Vector3.zero,false)
			humanoid:ChangeState(Enum.HumanoidStateType.Running)
		end
		if root then
			root.Anchored=false
			root.AssemblyLinearVelocity=Vector3.zero
			root.AssemblyAngularVelocity=Vector3.zero
			local assignedUserId=tonumber(model:GetAttribute("VTRFiveVFiveAssignedUserId"))
			local assignedPlayer=assignedUserId and Players:GetPlayerByUserId(assignedUserId)or nil
			if assignedPlayer then pcall(function()root:SetNetworkOwner(assignedPlayer)end)end
		end
	end
end


local function reviveMatchBallForKickoff(session:any,reason:string?)
	local world=session.World
	if not world or not world.Folder then return end
	local layout=world.PlayLobbyLayout
	local ball=world.Ball
	if ball and not ball.Parent then
		pcall(function()ball.Parent=world.Folder end)
	end
	if not ball or not ball.Parent then
		local spawnPosition=session.FiveVFive==true and playLobbyBallPosition(layout)or nil
		spawnPosition=spawnPosition or world.PitchCFrame.Position+Vector3.new(0,Config.Ball.Radius+.2,0)
		ball=BallFactoryService.Create(world.Folder,CFrame.new(spawnPosition))
		ball:SetAttribute("VTRMatchWorldName",world.Folder.Name)
		ball:SetAttribute("VTRMatchBallId",world.Folder.Name..":MatchBall")
		ball:SetAttribute("VTRRankedMatch",session.Ranked==true)
		ball:SetAttribute("VTRBallServiceKind",session.BallServiceKind or(session.Ranked==true and"RankedReference"or(session.FiveVFive==true and"Play"or"Standard")))
		world.Ball=ball
		syncSessionBall(session)
	end

	pcall(function()GoalShotPassThroughService.Clear(ball)end)
	pcall(function()
		if session.FiveVFive==true then
			BallCollisionService.ApplyPlayBall(ball)
		else
			BallCollisionService.ApplyBall(ball)
		end
	end)
	if session.World and session.World.Folder then
		BallFactoryService.EnforceSingle(session.World.Folder, ball)
	end
	if session.Ranked==true and session.FiveVFive~=true then
		world.StaticBallSnapshots=world.StaticBallSnapshots or{}
		for _,snapshot in BallFactoryService.QuarantinePitchDuplicates(ball,world.PitchCFrame,world.Width,world.Length)do
			table.insert(world.StaticBallSnapshots,snapshot)
		end
	end

	ball.Anchored=false
	ball.CanCollide=true
	ball.CanTouch=true
	ball.CanQuery=true
	ball.Massless=false
	ball.Transparency=0
	pcall(function()ball.LocalTransparencyModifier=0 end)
	ball.AssemblyLinearVelocity=Vector3.zero
	ball.AssemblyAngularVelocity=Vector3.zero
	local playBallPosition=session.FiveVFive==true and placePlayBallAtStart(session)or playLobbyBallPosition(layout)
	if not playBallPosition then
		playBallPosition=session.World.PitchCFrame.Position+Vector3.new(0,Config.Ball.Radius+.2,0)
		BallFactoryService.MoveTo(ball, CFrame.new(playBallPosition))
	end
	setServerNetworkOwner(ball)

	for _,attribute in{"OwnerModel","OwnerUserId","VTRPossessionTeam","VTRWorldPaused","VTRPauseSavedVelocity","VTRPauseSavedAngularVelocity","VTRPostGoalPhysicsUntil","VTRPostGoalVelocity","VTRPostGoalAngularVelocity","VTRGoalCalledAt","VTRGoalEntryVelocity","VTRGoalEntryAngularVelocity","VTRGoalEntryPosition","VTRGoalEntryNormal","VTRPenaltyShotActive","VTRGoalkeeperHeld","VTRGoalkeeperTracking","VTRGoalkeeperReleaseCameraUntil","VTRPassTarget","VTRPassStartedAt","VTRPassTeam","VTRPassReceiver","VTRLobTarget","VTRLobPassActive","VTRSetPieceReady","VTRSetPieceKind","VTRSetPieceTeam","VTRSetPieceTaker","VTRSetPieceLocked","VTRCornerTarget","VTRLastCornerTeam","VTRCornerTakenAt","VTRMotionKind","VTRRestartDisplayKind"}do
		ball:SetAttribute(attribute,nil)
	end

	if session.BallService then
		session.BallService.MotionKind="Loose"
		session.BallService.MotionStarted=os.clock()
		session.BallService.ShotPlan=nil
		session.BallService.PassPlan=nil
		session.BallService.PassTargetPoint=nil
		session.BallService.ExpectedReceiver=nil
		session.BallService.PendingCurve=nil
		session.BallService.Last={}
		session.BallService.LastTouchPlayer=nil
		session.BallService.LastTouchTeam=nil
		if session.BallService.Curve then session.BallService.Curve:Stop()end
		if session.BallService.ClearGoalkeeperHoldState then session.BallService:ClearGoalkeeperHoldState(nil)end
	end

	if session.Possession then
		session.Possession:Reset()
	end

	if session.TeamControl and session.TeamControl.CancelReception then session.TeamControl:CancelReception("SetPiece") end

	local remote = session.State or session.Remote or Remotes.Create()
	broadcast(remote,session,{Type="BallRevived",Reason=reason or"Kickoff",Ball=ball})
	if session.FiveVFive == true then
		broadcastPlayLiveState(remote, session, reason or "BallRevived")
	end
end


function Service:_resetForSecondHalfKickoff(session:any)
	session.PendingReplayRestart=nil
	session.ReplayRestartGate=nil
	session.FinalChance=nil
	session.PendingAIPenalty=nil
	session.PendingGoalRestart=nil
	session.SetPieceAutoSeq=(session.SetPieceAutoSeq or 0)+1
	session.ManualPaused=false
	session.Paused=false
	session.PauseRequester=nil
	session.PauseResumeVotes={}
	session.PauseQueued=false
	session.PauseRequestedBy=nil
	session.PauseQueueVotes={}
	if session.SetPieces and session.SetPieces.Cancel then session.SetPieces:Cancel()end
	if session.OutOfBounds and session.OutOfBounds.Reset then session.OutOfBounds:Reset()end
	if session.Goals and session.Goals.Unlock then session.Goals:Unlock()end
	if session.Possession then session.Possession:Reset()end
	if session.BallService then
		session.BallService:ClearGoalkeeperHoldState(nil)
		session.BallService.MotionKind="Loose"
		session.BallService.MotionStarted=os.clock()
		session.BallService.ShotPlan=nil
		session.BallService.PassPlan=nil
		session.BallService.PassTargetPoint=nil
		session.BallService.ExpectedReceiver=nil
		session.BallService.PendingCurve=nil
		if session.BallService.Curve then session.BallService.Curve:Stop()end
	end
	local ball=session.World and session.World.Ball
	if ball then
		reviveMatchBallForKickoff(session,"SecondHalfReset")
		ball=session.World and session.World.Ball
		if not ball then return end
		ball.Anchored=false
		ball.CanCollide=true
		ball.CanTouch=true
		ball.Massless=false
		ball.AssemblyLinearVelocity=Vector3.zero
		ball.AssemblyAngularVelocity=Vector3.zero
		setServerNetworkOwner(ball)
		for _,attribute in{"VTRPossessionTeam","VTRWorldPaused","VTRPauseSavedVelocity","VTRPauseSavedAngularVelocity","VTRPostGoalPhysicsUntil","VTRPostGoalVelocity","VTRPostGoalAngularVelocity","VTRGoalCalledAt","VTRGoalEntryVelocity","VTRGoalEntryAngularVelocity","VTRGoalEntryPosition","VTRGoalEntryNormal","VTRPenaltyShotActive","VTRGoalkeeperHeld","VTRGoalkeeperTracking","VTRPassTarget","VTRPassStartedAt","VTRPassTeam","VTRPassReceiver","VTRLobTarget","VTRLobPassActive","VTRSetPieceReady","VTRSetPieceKind","VTRSetPieceTeam","VTRCornerTarget"}do
			ball:SetAttribute(attribute,nil)
		end
	end
	for _,model in session.Models or{}do
		for _,attribute in{"VTRGoalkeeperHolding","VTRGoalkeeperHoldingSince","VTRKeeperMustDistributeUntil","VTRGoalkeeperSaving","VTRKeeperDiveAnimationLocked","VTRBlocking","VTRBlockUntil","VTRDribbleMoveUntil","VTRPostSkillVulnerableUntil","VTRStunnedUntil","VTRCannotRecoverBallUntil","VTRReceiverAssist","VTRPreparingReceive","VTRReceiveUntil","VTRReceiveTarget","VTRSetPieceWall","VTRWallJumpUntil","VTRPenaltyGuessSlot","VTRPenaltyGuessPoint","VTRSetPieceTaker","VTRForceIdle","VTRKickoffReady","VTRCornerTaker","VTRThrowInTaker"}do
			model:SetAttribute(attribute,nil)
		end
		ReceiverMovementService.Clear(model)
		local humanoid=model:FindFirstChildOfClass("Humanoid")
		local root=model:FindFirstChild("HumanoidRootPart")::BasePart?
		if humanoid then
			humanoid.PlatformStand=false
			humanoid.Sit=false
			humanoid.AutoRotate=true
			humanoid:Move(Vector3.zero,false)
			humanoid:ChangeState(Enum.HumanoidStateType.Running)
		end
		if root then
			root.Anchored=false
			root.AssemblyLinearVelocity=Vector3.zero
			root.AssemblyAngularVelocity=Vector3.zero
		end
		session.MovementSpeeds[model]=0
	end
	self:_releasePlayersForLive(session)
	self:_stabilizePlayers(session)
	self:_syncPositions(session)
end

function Service:_practiceActors(session:any):(Model?,Model?)
	local shooter=session.PracticeShooter
	if not shooter or not shooter.Parent then shooter=session.Teams and session.Teams.Home and session.Teams.Home[1]or nil end
	local keeper=session.PracticeKeeper
	if not keeper or not keeper.Parent then keeper=getGoalkeeper(session.Teams and session.Teams.Away)or(session.Teams and session.Teams.Away and session.Teams.Away[1]or nil)end
	return shooter,keeper
end

function Service:_resetPracticeModel(model:Model?,frame:CFrame)
	if not model or not model.Parent then return end
	model:SetAttribute("VTRFrozenIdle",nil);model:SetAttribute("VTRForceIdle",nil);model:SetAttribute("VTRSetPieceTaker",nil);model:SetAttribute("VTRSetPieceKind",nil);model:SetAttribute("VTRCannotRecoverBallUntil",nil);model:SetAttribute("VTRStunnedUntil",nil)
	local humanoid=model:FindFirstChildOfClass("Humanoid")
	if humanoid then humanoid.PlatformStand=false;humanoid.Sit=false;humanoid.AutoRotate=true;humanoid.WalkSpeed=Config.Movement.WalkSpeed;humanoid:Move(Vector3.zero,false);humanoid:ChangeState(Enum.HumanoidStateType.Running)end
	model:PivotTo(frame)
	local root=modelRoot(model)
	if root then root.Anchored=false;root.AssemblyLinearVelocity=Vector3.zero;root.AssemblyAngularVelocity=Vector3.zero end
end

function Service:_sanitizeShootingPracticeTuning(payload:any):any
	local source=type(payload)=="table"and payload or{}
	local keeper=type(source.Keeper)=="table"and source.Keeper or{}
	local shooting=type(source.Shooting)=="table"and source.Shooting or{}
	return{
		Keeper={
			Reaction=math.clamp(tonumber(keeper.Reaction)or 1,.05,1.75),
			DiveSpeed=math.clamp(tonumber(keeper.DiveSpeed)or 1,.05,1.65),
			Reach=math.clamp(tonumber(keeper.Reach)or 1,.05,1.65),
			Handling=math.clamp(tonumber(keeper.Handling)or 1,.05,1.65),
			SaveBias=math.clamp(tonumber(keeper.SaveBias)or 1,.05,1.65),
		},
		Shooting={
			Speed=math.clamp(tonumber(shooting.Speed)or 1,.55,1.55),
			Accuracy=math.clamp(tonumber(shooting.Accuracy)or 1,.55,1.55),
			Lift=math.clamp(tonumber(shooting.Lift)or 1.2,.55,1.55),
			Curve=math.clamp(tonumber(shooting.Curve)or 1,.55,1.55),
			FinesseCurve=math.clamp(tonumber(shooting.FinesseCurve)or 0,0,100),
			Power=math.clamp(tonumber(shooting.Power)or 1,.55,1.55),
		},
	}
end

function Service:_applyShootingPracticeTuning(session:any,tuning:any?)
	if not session or not session.ShootingPractice then return end
	local sanitized=self:_sanitizeShootingPracticeTuning(tuning or session.PracticeTuning)
	session.PracticeTuning=sanitized
	local shooter,keeper=self:_practiceActors(session)
	if keeper then
		keeper:SetAttribute("VTRPracticeKeeperReaction",math.clamp(sanitized.Keeper.Reaction*SHOOTING_PRACTICE_KEEPER_BASELINE.Reaction,.05,2.2))
		keeper:SetAttribute("VTRPracticeKeeperDiveSpeed",math.clamp(sanitized.Keeper.DiveSpeed*SHOOTING_PRACTICE_KEEPER_BASELINE.DiveSpeed,.05,2.2))
		keeper:SetAttribute("VTRPracticeKeeperReach",math.clamp(sanitized.Keeper.Reach*SHOOTING_PRACTICE_KEEPER_BASELINE.Reach,.05,2.2))
		keeper:SetAttribute("VTRPracticeKeeperHandling",math.clamp(sanitized.Keeper.Handling*SHOOTING_PRACTICE_KEEPER_BASELINE.Handling,.05,2.2))
		keeper:SetAttribute("VTRPracticeKeeperSaveBias",math.clamp(sanitized.Keeper.SaveBias*SHOOTING_PRACTICE_KEEPER_BASELINE.SaveBias,.05,2.2))
	end
	if shooter then
		shooter:SetAttribute("VTRPracticeShotSpeed",sanitized.Shooting.Speed)
		shooter:SetAttribute("VTRPracticeShotAccuracy",sanitized.Shooting.Accuracy)
		shooter:SetAttribute("VTRPracticeShotLift",sanitized.Shooting.Lift)
		shooter:SetAttribute("VTRPracticeShotCurve",sanitized.Shooting.Curve)
		shooter:SetAttribute("VTRPracticeFinesseCurve",sanitized.Shooting.FinesseCurve)
		shooter:SetAttribute("VTRPracticeShotPower",sanitized.Shooting.Power)
	end
end

function Service:_shootingPracticeLayout(session:any):any
	local pitch=session.World.PitchCFrame;local length=session.World.Length;local attackSign=attackSignForSide(session,"Home");local shotDistance=math.clamp(length*.29,56,82)
	return{
		Goal=pitch:PointToWorldSpace(Vector3.new(0,3,attackSign*(length*.5-6))),
		Ball=pitch:PointToWorldSpace(Vector3.new(0,Config.Ball.Radius+.22,attackSign*(length*.5-shotDistance))),
		Shooter=pitch:PointToWorldSpace(Vector3.new(0,3,attackSign*(length*.5-shotDistance-7))),
		Keeper=pitch:PointToWorldSpace(Vector3.new(0,3,attackSign*(length*.5-10))),
	}
end

function Service:_resetShootingPractice(session:any,reason:string?)
	if not session or not session.ShootingPractice or session.Ended then return end
	local shooter,keeper=self:_practiceActors(session)
	if not shooter or not keeper then return end
	session.PracticeShooter=shooter;session.PracticeKeeper=keeper;session.PracticeResetting=false;session.PracticeShotStartedAt=nil;session.PracticePeakShotSpeed=nil;session.PracticeShotResult=nil;session.FinalChance=nil;session.PendingReplayRestart=nil;session.ReplayRestartGate=nil;session.PrematchSkipped=true;session.Phase="SHOOTING PRACTICE";session.Running=true
	local layout=self:_shootingPracticeLayout(session)
	self:_resetPracticeModel(shooter,lookAtFlat(layout.Shooter,layout.Goal))
	self:_resetPracticeModel(keeper,lookAtFlat(layout.Keeper,layout.Ball))
	self:_applyShootingPracticeTuning(session)
	keeper:SetAttribute("VTRGoalkeeperSaving",false);keeper:SetAttribute("VTRGoalkeeperHolding",nil);keeper:SetAttribute("VTRGoalkeeperHoldingSince",nil);keeper:SetAttribute("VTRGoalkeeperState","Ready");keeper:SetAttribute("VTRNoAutoPassUntil",nil);keeper:SetAttribute("VTRKeeperMustDistributeUntil",nil);keeper:SetAttribute("AIAssignment","GoalkeeperPosition")
	local ball=session.World.Ball
	if session.BallService then session.BallService:ReleaseGoalkeeperHold(keeper);session.BallService.MotionKind="Loose";session.BallService.MotionStarted=os.clock();session.BallService.ShotPlan=nil;session.BallService.PassPlan=nil;session.BallService.PassTargetPoint=nil;session.BallService.ExpectedReceiver=nil;session.BallService.OffsideCandidate=nil;session.BallService.OffsideCandidates=nil;session.BallService.OffsidePasser=nil;session.BallService.OffsidePassStartedAt=nil;session.BallService.LastPassTeam=nil;session.BallService.LastPasser=nil;if session.BallService.Curve then session.BallService.Curve:Stop()end end
	GoalShotPassThroughService.Clear(ball);BallCollisionService.ApplyBall(ball)
	ball.Anchored=false;ball.CanCollide=true;ball.CanTouch=true;ball.Massless=false;setServerNetworkOwner(ball);BallFactoryService.MoveTo(ball, CFrame.new(layout.Ball));ball.AssemblyLinearVelocity=Vector3.zero;ball.AssemblyAngularVelocity=Vector3.zero
	for _,attribute in{"VTRPossessionTeam","VTRPostGoalPhysicsUntil","VTRPostGoalVelocity","VTRPostGoalAngularVelocity","VTRGoalCalledAt","VTRGoalEntryVelocity","VTRGoalEntryAngularVelocity","VTRGoalEntryPosition","VTRGoalEntryNormal","VTRPenaltyShotActive","VTRGoalkeeperHeld","VTRGoalkeeperTracking","VTRPassTarget","VTRPassStartedAt","VTRPassTeam","VTRPassReceiver","VTRLobTarget","VTRLobPassActive"}do ball:SetAttribute(attribute,nil)end
	ball:SetAttribute("VTRMotionKind","Loose")
	if session.Possession then session.Possession:Reset();session.Possession:ForcePickup(shooter)end
	if session.TeamControl then if session.TeamControl.CancelReception then session.TeamControl:CancelReception("MatchInterrupted")end;session.TeamControl:SetActive(session.Player,shooter,"ShootingPractice")end
	if session.OutOfBounds and session.OutOfBounds.Reset then session.OutOfBounds:Reset()end;if session.Goals and session.Goals.Unlock then session.Goals:Unlock()end;if session.AI and session.AI.SetExternalPhase then session.AI:SetExternalPhase(nil)end;if session.Goalkeepers and session.Goalkeepers.SetHalf then session.Goalkeepers:SetHalf(session.Clock and session.Clock:Payload().Half or 1)end
	self:_releasePlayersForLive(session);self:_syncPositions(session)
	broadcast(self.State,session,{Type="PracticeReset",Reason=reason or"RESET",Shooter=shooter,Keeper=keeper,Ball=ball,Tuning=session.PracticeTuning})
	broadcast(self.State,session,{Type="Phase",Phase="SHOOTING PRACTICE"})
end

function Service:_scheduleShootingPracticeReset(session:any,result:string,delaySeconds:number?)
	if not session or not session.ShootingPractice or session.Ended or session.PracticeResetting then return end
	session.PracticeResetting=true;session.PracticeShotResult=result;session.Running=false
	broadcast(self.State,session,{Type="PracticeShotResult",Result=result})
	task.delay(delaySeconds or.8,function()
		if session.Ended then return end
		self:_resetShootingPractice(session,result)
	end)
end

function Service:_practiceKeeperStoppedShot(session:any,motion:string,started:number):boolean
	local keeper=session.PracticeKeeper
	local ball=session.World and session.World.Ball
	if not keeper or not keeper.Parent or not ball then return false end
	local keeperRoot=modelRoot(keeper)
	if not keeperRoot then return false end
	local state=tostring(keeper:GetAttribute("VTRGoalkeeperState")or"")
	local saving=keeper:GetAttribute("VTRGoalkeeperSaving")==true or state=="Diving"or state=="Saved"or keeper:GetAttribute("VTRSaveTarget")~=nil
	if not saving then return false end
	local age=os.clock()-started
	if age<.14 then return false end
	local ballSpeed=ball.AssemblyLinearVelocity.Magnitude
	session.PracticePeakShotSpeed=math.max(tonumber(session.PracticePeakShotSpeed)or 0,ballSpeed)
	local peak=math.max(tonumber(session.PracticePeakShotSpeed)or 0,ballSpeed)
	local distance=(ball.Position-keeperRoot.Position).Magnitude
	if state=="Saved"then return true end
	if distance<=18 and(motion=="Deflection"or motion=="Save"or ballSpeed<=math.max(13,peak*.48))then return true end
	if distance<=10 and age>.28 and ballSpeed<=math.max(22,peak*.62)then return true end
	return false
end

function Service:_stepShootingPractice(session:any,dt:number)
	if not session or not session.ShootingPractice or session.PracticeResetting then return end
	local ball=session.World and session.World.Ball
	if not ball then return end
	local motion=session.BallService and session.BallService.MotionKind or tostring(ball:GetAttribute("VTRMotionKind")or"")
	local started=tonumber(session.PracticeShotStartedAt)
	if motion=="Shot"then
		started=started or os.clock()
		session.PracticeShotStartedAt=started
		session.PracticePeakShotSpeed=math.max(tonumber(session.PracticePeakShotSpeed)or 0,ball.AssemblyLinearVelocity.Magnitude)
		if self:_practiceKeeperStoppedShot(session,motion,started)then self:_scheduleShootingPracticeReset(session,"SAVE",.55)end
		return
	end
	if not started then return end
	if self:_practiceKeeperStoppedShot(session,motion,started)then self:_scheduleShootingPracticeReset(session,"SAVE",.55);return end
	local owner=session.Possession and session.Possession:GetOwner()or nil
	if motion=="Save"or motion=="KeeperClaim"or owner==session.PracticeKeeper or(session.PracticeKeeper and session.PracticeKeeper:GetAttribute("VTRGoalkeeperHolding")==true)then self:_scheduleShootingPracticeReset(session,"SAVE",.55);return end
	local localBall=session.World.PitchCFrame:PointToObjectSpace(ball.Position)
	local outside=math.abs(localBall.X)>session.World.Width*.58 or math.abs(localBall.Z)>session.World.Length*.56 or localBall.Y<-8
	if outside or os.clock()-started>4.2 or(os.clock()-started>1.4 and ball.AssemblyLinearVelocity.Magnitude<2.2)then self:_scheduleShootingPracticeReset(session,"MISS",.7)end
end

function Service:_pausePayload(session:any,paused:boolean,requester:Player?):any
	local gameSeconds=session.Clock and session.Clock:Payload().GameSeconds or 0
	local lineups={Home={},Away={}}
	for _,side in{"Home","Away"}do
		for _,model in session.Teams[side]or{}do
			table.insert(lineups[side],{
				Model=model,
				Name=model:GetAttribute("DisplayName")or model.Name,
				Position=model:GetAttribute("position")or"--",
				Number=model:GetAttribute("ShirtNumber")or 0,
				Overall=model:GetAttribute("overall")or 60,
				Rating=model:GetAttribute("VTRMatchRating")or 6,
				Stamina=model:GetAttribute("VTRStamina")or 100,
				PAC=model:GetAttribute("PAC")or 60,
				SHO=model:GetAttribute("SHO")or 60,
				PAS=model:GetAttribute("PAS")or 60,
				DRI=model:GetAttribute("DRI")or 60,
				DEF=model:GetAttribute("DEF")or 60,
				PHY=model:GetAttribute("PHY")or 60,
			})
		end
	end
	local benches={Home={},Away={}}
	for _,side in{"Home","Away"}do
		for index,entry in session.BenchData and session.BenchData[side] or{}do
			local copy=table.clone(entry)
			copy.BenchIndex=index
			copy.Used=session.UsedBench and session.UsedBench[side] and session.UsedBench[side][index] or false
			copy.Pending=StoppageSubstitutionService.IsBenchPending(session,side,index)
			table.insert(benches[side],copy)
		end
	end
	local remaining=requester and session.PauseSecondsByPlayer and session.PauseSecondsByPlayer[requester] or 60
	return{Type="PauseState",Paused=paused,Requester=requester and requester.Name or nil,PauseRemaining=math.max(0,math.floor((remaining or 0)+.5)),Home=session.World.HomeScore.Value,Away=session.World.AwayScore.Value,Stats=session.Stats:Serialize(session.World.HomeScore.Value,session.World.AwayScore.Value,gameSeconds),Lineups=lineups,Benches=benches}
end

function Service:_applyQueuedSubstitution(session:any,request:any,stoppageKind:string):boolean
	local side=tostring(request.Side or"")
	local benchIndex=math.floor(tonumber(request.BenchIndex)or 0)
	local outgoing=request.Outgoing
	local incoming=session.BenchData and session.BenchData[side]and session.BenchData[side][benchIndex]
	if side~="Home"and side~="Away"or benchIndex<1 or not incoming or not outgoing or not outgoing.Parent or outgoing:GetAttribute("VTRTeam")~=side or outgoing:GetAttribute("VTRSentOff")==true or session.UsedBench and session.UsedBench[side]and session.UsedBench[side][benchIndex]then
		local requester=request.Player
		if requester and requester.Parent==Players then self.State:FireClient(requester,{Type="SubstitutionCancelled",Message="Substitution could not be completed."})end
		return false
	end
	local outgoingName=tostring(outgoing:GetAttribute("DisplayName")or request.OutgoingName or outgoing.Name)
	local outgoingNumber=tonumber(outgoing:GetAttribute("ShirtNumber"))or 0
	local outgoingPosition=tostring(outgoing:GetAttribute("position")or"--")
	if session.TeamControl and session.TeamControl.CancelReceptionForReceiver then session.TeamControl:CancelReceptionForReceiver(outgoing,"Substitution")end
	outgoing:SetAttribute("playerId",incoming.playerId or incoming.PlayerId)
	outgoing:SetAttribute("DisplayName",incoming.displayName or incoming.DisplayName or incoming.shortName or incoming.Name or"SUBSTITUTE")
	outgoing:SetAttribute("overall",incoming.overall or incoming.Overall or 60)
	if incoming.shirtNumber or incoming.ShirtNumber or incoming.Number then outgoing:SetAttribute("ShirtNumber",incoming.shirtNumber or incoming.ShirtNumber or incoming.Number)end
	session.StaminaService:Reset(outgoing)
	if session.AI and session.AI.ResetFootballer then session.AI:ResetFootballer(outgoing)end
	session.MovementSpeeds[outgoing]=nil
	for _,participant in session.Players do
		if session.TeamControl:GetActive(participant)==outgoing then
			local state=session.PlayerState[participant]
			if state then state.Stamina=StaminaConfig.Maximum;state.Endurance=StaminaConfig.Maximum;state.SprintRequested=false;state.SprintActual=false;state.SprintLastSignalAt=0 end
		end
	end
	for _,key in{"PAC","SHO","PAS","DRI","DEF","PHY"}do outgoing:SetAttribute(key,tonumber(incoming.mainStats and incoming.mainStats[key])or tonumber(incoming[key])or incoming.overall or incoming.Overall or 60)end
	local detailed=incoming.detailedStats or incoming.DetailedStats or{}
	local shooting=tonumber(incoming.mainStats and incoming.mainStats.SHO)or tonumber(incoming.SHO)or incoming.overall or incoming.Overall or 60
	outgoing:SetAttribute("ShotPower",tonumber(incoming.shotPower)or tonumber(incoming.ShotPower)or tonumber(detailed.shotPower)or tonumber(detailed.ShotPower)or shooting)
	outgoing:SetAttribute("LongShots",tonumber(incoming.longShots)or tonumber(incoming.LongShots)or tonumber(detailed.longShots)or tonumber(detailed.LongShots)or shooting)
	session.UsedBench[side][benchIndex]=true
	session.Clock:Record("Substitution")
	local substitutionPayload={Type="Substitution",Side=side,Outgoing=outgoingName,Incoming=outgoing:GetAttribute("DisplayName"),OutgoingNumber=outgoingNumber,IncomingNumber=tonumber(outgoing:GetAttribute("ShirtNumber"))or 0,OutgoingPosition=outgoingPosition,IncomingPosition=outgoingPosition,Stoppage=stoppageKind,Model=outgoing}
	broadcast(self.State,session,substitutionPayload)
	for _,participant in session.Players do
		if session.TeamControl:GetActive(participant)==outgoing then self.State:FireClient(participant,{Type="ActivePlayer",Model=outgoing,Name=outgoing:GetAttribute("DisplayName"),Position=outgoing:GetAttribute("position"),Reason="ManualSubstitution"})end
	end
	if session.Setup and session.Setup.CampaignAscension==true and session.Setup.WatchMode==true and session.CampaignManager then
		local half=session.Clock and session.Clock:Payload().Half or 1
		local recorded=self.CampaignAscension and self.CampaignAscension:RecordManagerInteraction(request.Player,session,"Substitution",{AfterHalf=half>=2 or session.HalfTimeBreak==true})
		if recorded and request.Player and request.Player.Parent==Players then self.State:FireClient(request.Player,{Type="CampaignManagerState",Manager=table.clone(session.CampaignManager),Objective=session.Setup.AscensionObjective})end
	end
	return true
end

function Service:_applyPendingSubstitutions(session:any,stoppageKind:string):number
	local applied=0
	for _,request in StoppageSubstitutionService.TakeAll(session)do
		if self:_applyQueuedSubstitution(session,request,stoppageKind)then applied+=1 end
	end
	return applied
end

function Service:_freezeWorldForPause(session:any)
	if session.PauseWorldFrozen==true then return end
	session.PauseWorldFrozen=true
	session.PauseFrozenParts={}
	session.PauseFrozenTracks={}
	local root=session.World and session.World.Folder
	if root then
		for _,inst in root:GetDescendants()do
			if inst:IsA("BasePart")then
				table.insert(session.PauseFrozenParts,{Part=inst,Anchored=inst.Anchored,Linear=inst.AssemblyLinearVelocity,Angular=inst.AssemblyAngularVelocity})
				inst.AssemblyLinearVelocity=Vector3.zero
				inst.AssemblyAngularVelocity=Vector3.zero
				inst.Anchored=true
			end
		end
	end
	local ball=session.World and session.World.Ball
	if ball and ball.Parent and not table.find(session.PauseFrozenParts,ball)then
		ball.AssemblyLinearVelocity=Vector3.zero
		ball.AssemblyAngularVelocity=Vector3.zero
		ball.Anchored=true
		ball:SetAttribute("VTRWorldPaused",true)
	end
	for _,model in session.Models or{}do
		local humanoid=model:FindFirstChildOfClass("Humanoid")
		if humanoid then
			humanoid:Move(Vector3.zero,false)
			humanoid.WalkSpeed=0
			model:SetAttribute("VTRFrozenIdle",true)
			model:SetAttribute("VTRForceIdle",true)
			local animator=humanoid:FindFirstChildOfClass("Animator")
			if animator then
				for _,track in animator:GetPlayingAnimationTracks()do
					local speed=1
					pcall(function()speed=track.Speed end)
					table.insert(session.PauseFrozenTracks,{Track=track,Speed=speed})
					pcall(function()track:AdjustSpeed(0)end)
				end
			end
		end
	end
end

function Service:_resumeWorldFromPause(session:any)
	if session.PauseWorldFrozen~=true then return end
	session.PauseWorldFrozen=false
	for _,entry in session.PauseFrozenParts or{}do
		local part=entry.Part
		if part and part.Parent then
			part.Anchored=entry.Anchored==true
			part.AssemblyLinearVelocity=typeof(entry.Linear)=="Vector3"and entry.Linear or Vector3.zero
			part.AssemblyAngularVelocity=typeof(entry.Angular)=="Vector3"and entry.Angular or Vector3.zero
		end
	end
	for _,entry in session.PauseFrozenTracks or{}do
		local track=entry.Track
		if track then pcall(function()track:AdjustSpeed(tonumber(entry.Speed)or 1)end)end
	end
	session.PauseFrozenParts=nil
	session.PauseFrozenTracks=nil
	local ball=session.World and session.World.Ball
	if ball and ball.Parent then ball:SetAttribute("VTRWorldPaused",nil)end
	for _,model in session.Models or{}do
		local humanoid=model:FindFirstChildOfClass("Humanoid")
		local root=model:FindFirstChild("HumanoidRootPart")::BasePart?
		if humanoid and model:GetAttribute("VTRSentOff")~=true then
			model:SetAttribute("VTRFrozenIdle",nil)
			model:SetAttribute("VTRForceIdle",nil)
			humanoid.WalkSpeed=Config.Movement.WalkSpeed
			humanoid.PlatformStand=false
			humanoid.Sit=false
			humanoid.AutoRotate=true
			humanoid:Move(Vector3.zero,false)
			humanoid:ChangeState(Enum.HumanoidStateType.Running)
		end
		if root and model:GetAttribute("VTRSentOff")~=true then
			root.Anchored=false
			root.AssemblyLinearVelocity=Vector3.zero
			root.AssemblyAngularVelocity=Vector3.zero
		end
	end
end

function Service:_openPause(session:any,requester:Player?)
	if session.Ended or session.Paused then return end
	if session.TeamControl and session.TeamControl.CancelAllReceptionQueuedActions then session.TeamControl:CancelAllReceptionQueuedActions("pause") end
	local remaining=requester and session.PauseSecondsByPlayer and session.PauseSecondsByPlayer[requester] or 60
	if remaining<=0 then
		if requester then self.State:FireClient(requester,{Type="Info",Message="No pause time available until the next 30-minute window.",Important=true})end
		return
	end
	session.Paused=true
	session.PauseQueued=false
	session.PauseRequestedBy=nil
	session.PauseQueueVotes={}
	session.PauseRequester=requester
	session.PauseResumeVotes={}
	self:_freezeWorldForPause(session)
	self:_setPlayersFrozen(session,true)
	broadcast(self.State,session,self:_pausePayload(session,true,requester))
end

function Service:_resumePause(session:any)
	session.ManualPaused = false
	session.Paused = false
	session.PauseQueued=false
	session.PauseRequestedBy=nil
	session.PauseQueueVotes={}
	session.PauseRequester=nil
	session.PauseResumeVotes={}
	self:_resumeWorldFromPause(session)
	self:_setPlayersFrozen(session,false)
	if not session.Ended then
		self:_releasePlayersForLive(session)
		self:_stabilizePlayers(session)
		self:_syncPositions(session)
		task.delay(.16,function()
			if not session.Ended and not session.Paused then
				self:_releasePlayersForLive(session)
				self:_stabilizePlayers(session)
				self:_syncPositions(session)
			end
		end)
	end
	broadcast(self.State,session,self:_pausePayload(session,false,nil))
end

function Service:_checkQueuedPause(session:any)
	if session.PauseQueued and not session.Paused then
		self:_openPause(session,session.PauseRequestedBy)
	end
end

function Service:_setLocalFiveVFivePause(session:any,player:Player,paused:boolean)
	if not session or session.FiveVFive~=true then return end
	session.LocalPausedPlayers=session.LocalPausedPlayers or{}
	if paused then
		if session.TeamControl and session.TeamControl.CancelReceptionQueuedAction then session.TeamControl:CancelReceptionQueuedAction(player,"pause") end
		session.LocalPausedPlayers[player]=true
		local active=session.TeamControl and session.TeamControl:GetActive(player)or nil
		local humanoid=active and active:FindFirstChildOfClass("Humanoid")
		if active then
			active:SetAttribute("VTRMoveMagnitude",0)
			active:SetAttribute("VTRMoveDirection",Vector3.zero)
			active:SetAttribute("VTRSprinting",false)
			active:SetAttribute("VTRCloseControl",false)
		end
		if humanoid then humanoid:Move(Vector3.zero,false)end
	else
		session.LocalPausedPlayers[player]=nil
	end
	local payload=self:_pausePayload(session,paused,player)
	payload.LocalOnly=true
	self.State:FireClient(player,payload)
end

function Service:_autoReleaseSetPiece(session:any,controller:Player?)
	if not session or session.Ended or session.Running then return end
	local phase=session.Phase
	if phase=="Corner" then
		local active=session.SetPieces and session.SetPieces.ActiveCorner
		if active and session.SetPieces._releaseCorner then
			local data=active.Data
			local target=data and data.PitchCFrame and data.PitchCFrame:PointToWorldSpace(Vector3.new(0,.15,(tonumber(data.GoalSign)or 1)*((tonumber(data.Length)or session.World.Length)*.5-18))) or session.World.Ball.Position
			session.SetPieces:_releaseCorner(active.Player,{Delivery="Cross",Power=.65,Target=target,ServerAI=true})
		end
	elseif phase=="FreeKick" then
		self:_releaseAIFieldRestart(session)
	elseif phase=="GoalKick" then
		self:_releaseGoalKickClearance(session,controller or session.StepOwner)
	elseif phase=="ThrowIn" then
		self:_releaseAIThrowIn(session)
	elseif phase=="Penalty" then
		self:_releaseAIPenalty(session)
	end
end

function Service:_startSetPiece(session:any,kind:string,restartTeam:string,location:Vector3,forcedTaker:Model?)
	if session.Ended then return end
	if session.FiveVFive==true and kind=="Kickoff"then
		local team=session.Teams and session.Teams[restartTeam]
		local ball=session.World and session.World.Ball
		if not team or not ball then return end
		if session.SetPieces and session.SetPieces.Cancel then session.SetPieces:Cancel()end
		applyPlayLobbySpawnLayout(session,tonumber(session.World and session.World.PlayTeamSize)or tonumber(session.Setup and session.Setup.TeamSize)or 5)
		local ballPosition=playLobbyBallPosition(session.World and session.World.PlayLobbyLayout)or session.World.PitchCFrame.Position
		local taker:Model?=nil
		local bestDistance=math.huge
		for _,model in team do
			if model:GetAttribute("VTRSentOff")~=true and model:GetAttribute("VTRFiveVFiveAIKeeper")~=true and tostring(model:GetAttribute("position")or"")~="GK"then
				local modelRoot=modelRoot(model)
				if modelRoot then
					local distance=(Vector3.new(modelRoot.Position.X-ballPosition.X,0,modelRoot.Position.Z-ballPosition.Z)).Magnitude
					if not taker or tostring(model:GetAttribute("position")or"")=="ST" or distance<bestDistance then
						taker=model
						bestDistance=distance
					end
				end
			end
		end
		if taker and session.TeamControl and session.SidePlayers and session.SidePlayers[restartTeam]then
			session.TeamControl:SetActive(session.SidePlayers[restartTeam],taker,"FiveVFiveKickoff")
		end
		if session.TeamControl and session.TeamControl.CancelReception then session.TeamControl:CancelReception("Kickoff")end
		if session.Possession then session.Possession:Reset()end
		if session.BallService and session.BallService.StopForRestart then session.BallService:StopForRestart()end
		BallCollisionService.ApplyPlayBall(ball)
		ball.Anchored=false
		BallFactoryService.MoveTo(ball, CFrame.new(ballPosition))
		ball.AssemblyLinearVelocity=Vector3.zero
		ball.AssemblyAngularVelocity=Vector3.zero
		local takerRoot=taker and modelRoot(taker)
		setServerNetworkOwner(ball)
		session.Running=true
		session.Phase="IN PLAY"
		if session.AI then session.AI:SetExternalPhase(nil)end
		if session.Goalkeepers then session.Goalkeepers:Reset()end
		if session.OutOfBounds then session.OutOfBounds:Reset()end
		if session.Goals then session.Goals:Unlock()end
		self:_setPlayersFrozen(session,session.Paused==true)
		if not session.Paused then self:_releasePlayersForLive(session);self:_stabilizePlayers(session)end
		for _,participant in session.Players do
			local active=session.TeamControl and session.TeamControl:GetActive(participant)or nil
			if active and active.Parent then
				self.State:FireClient(participant,{Type="ActivePlayer",Model=active,Name=active:GetAttribute("DisplayName"),Position=active:GetAttribute("position"),Reason="FiveVFiveLive"})
			end
		end
		broadcast(self.State,session,{Type="Phase",Phase="IN PLAY"})
		self:_controlEnabled(session)
		if takerRoot then
			local flat=Vector3.new(takerRoot.Position.X-ballPosition.X,0,takerRoot.Position.Z-ballPosition.Z)
			if flat.Magnitude>.1 then
				ball:SetAttribute("VTRPlayKickoffRollTeam",restartTeam)
				BallFactoryService.MoveTo(ball, CFrame.new(ballPosition))
				ball.AssemblyLinearVelocity=flat.Unit*math.clamp(flat.Magnitude*1.25,18,30)
				ball.AssemblyAngularVelocity=Vector3.new(flat.Unit.Z,0,-flat.Unit.X)*7
				setServerNetworkOwner(ball)
			end
		end
		session.PlayKickoffTeam=restartTeam
		session.PlayKickoffTaker=taker
		session.PlayBallStartupGuardUntil=os.clock()+6
		session.PlayBallStartupStableFrames=0
		session.PlayBallStartupRecoveryAt=0
		broadcast(self.State,session,{Type="PlayBallReady",Ball=ball,Position=ballPosition})
		broadcastPlayLiveState(self.State,session,"FiveVFiveKickoff")
		local clockPayload=session.Clock and session.Clock:Payload()or nil
		local duration=tonumber(session.Clock and session.Clock.GameDurationSeconds)or 300
		local displaySeconds=session.GoldenGoalActive==true and 0 or math.max(0,duration-(tonumber(clockPayload and clockPayload.GameSeconds)or 0))
		for _,participant in session.Players do
			local state=session.PlayerState and session.PlayerState[participant]
			self.State:FireClient(participant,{Type="Clock",GameSeconds=displaySeconds,Half=clockPayload and clockPayload.Half or 1,AddedMinutes=0,InAddedTime=false,AddedElapsed=0,GoldenGoal=session.GoldenGoalActive==true,GoldenGoalElapsed=session.GoldenGoalActive==true and math.max(0,os.clock()-(tonumber(session.GoldenGoalStartedAt)or os.clock()))or nil,Home=session.World.HomeScore.Value,Away=session.World.AwayScore.Value,Stamina=state and state.Stamina or Config.Stamina.Maximum,Endurance=state and state.Stamina or Config.Stamina.Maximum,SprintActual=state and state.SprintActual==true,SprintLocked=false})
		end
		for _,delaySeconds in{.35,1.2}do
			task.delay(delaySeconds,function()
				if session.Ended or not session.Running or session.Phase~="IN PLAY"or not ball.Parent then return end
				for _,participant in session.Players do
					local active=session.TeamControl and session.TeamControl:GetActive(participant)or nil
					if active and active.Parent then
						self.State:FireClient(participant,{Type="ActivePlayer",Model=active,Name=active:GetAttribute("DisplayName"),Position=active:GetAttribute("position"),Reason="FiveVFiveLive"})
					end
					self.State:FireClient(participant,{Type="PlayBallReady",Ball=ball,Position=ball.Position})
					self.State:FireClient(participant,{Type="Phase",Phase="IN PLAY"})
					firePlayLiveState(self.State,session,participant,"FiveVFiveDelayedSync")
				end
			end)
		end
		return
	end
	if session.FiveVFive==true and kind~="Kickoff"then
		if session.TeamControl and session.TeamControl.CancelReception then session.TeamControl:CancelReception("PlayLooseBall")end
		if session.Possession then session.Possession:Reset()end
		if session.BallService and session.BallService.StopForRestart then session.BallService:StopForRestart()end
		if session.World and session.World.Ball then
			BallCollisionService.ApplyPlayBall(session.World.Ball)
			session.World.Ball.Anchored=false
			session.World.Ball.AssemblyLinearVelocity=Vector3.zero
			session.World.Ball.AssemblyAngularVelocity=Vector3.zero
			setServerNetworkOwner(session.World.Ball)
		end
		session.Phase="IN PLAY"
		session.Running=true
		if session.AI then session.AI:SetExternalPhase(nil)end
		if session.OutOfBounds then session.OutOfBounds:Reset()end
		if session.Goals then session.Goals:Unlock()end
		self:_setPlayersFrozen(session,session.Paused==true)
		if not session.Paused then self:_releasePlayersForLive(session)end
		broadcast(self.State,session,{Type="Phase",Phase="IN PLAY"})
		return
	end
	if session.FinalChance and session.Clock and(session.Clock:ShouldEndMatch()or session.Clock:ShouldHalfTime())then
		if kind=="FreeKick"or kind=="Penalty"then
			self:_holdFinalChanceForSetPiece(session,kind,restartTeam)
		else
			local target=session.FinalChance.Target or(session.Clock:ShouldHalfTime()and"HalfTime"or"FullTime")
			self:_clearFinalChance(session)
			if target=="HalfTime"then
				self:_halfTime(session)
			else
				self:EndMatch(session.StepOwner,true)
			end
			return
		end
	end
	self:_applyPendingSubstitutions(session,kind)
	if kind~="Kickoff"then session.Clock:Record(kind)end
	local restartDisplayKind=tostring(session.World.Ball:GetAttribute("VTRRestartDisplayKind")or"")
	local receptionCancelReason=if restartDisplayKind=="Offside"then"Offside"elseif kind=="Corner"or kind=="ThrowIn"or kind=="GoalKick"then"BallOut"elseif kind=="FreeKick"or kind=="Penalty"then"Foul"else"SetPiece"
	if session.TeamControl and session.TeamControl.CancelReception then session.TeamControl:CancelReception(receptionCancelReason) end
	session.Running=false;session.Phase=kind;session.Possession:Reset();session.AI:SetExternalPhase(kind)
	if kind=="Kickoff"then debugKickoff("start set piece","team",restartTeam,"running",session.Running,"phase",session.Phase)end
	self:_setPlayersFrozen(session,true)
	if session.Goalkeepers then session.Goalkeepers:Reset()end
	local watchMode=session.Setup and session.Setup.WatchMode==true
	local sideController=if watchMode then nil else session.SidePlayers and session.SidePlayers[restartTeam]
	local setPiecePlayer=sideController or session.Player
	local controller=sideController
	if session.SetPieces then
		session.SetPieces.Half = session.Clock and session.Clock:Payload().Half or 1
	end
	local currentHalf=session.Clock and session.Clock:Payload().Half or 1
	if session.AI and session.AI.SetHalf then session.AI:SetHalf(currentHalf)end
	if session.Referee and session.Referee.SetHalf then session.Referee:SetHalf(currentHalf)end
	if session.Offside and session.Offside.SetHalf then session.Offside:SetHalf(currentHalf)end
	if session.Goalkeepers and session.Goalkeepers.SetHalf then session.Goalkeepers:SetHalf(currentHalf)end
	session.SetPieceAutoSeq=(session.SetPieceAutoSeq or 0)+1
	local setPieceAutoSeq=session.SetPieceAutoSeq
	local function releaseSetPiece()
		if session.SetPieceReleasedSeq==setPieceAutoSeq then return end
		session.SetPieceReleasedSeq=setPieceAutoSeq
		if session.Ended then return end
		if kind=="Kickoff"then debugKickoff("ready callback","team",restartTeam,"owner",session.Possession:GetOwner()and session.Possession:GetOwner().Name or"nil","ballSpeed",math.floor(session.World.Ball.AssemblyLinearVelocity.Magnitude*10)/10)end
		if kind=="FreeKick"or kind=="Penalty"then self:_resumeFinalChanceAfterSetPiece(session)end
		session.OutOfBounds:Reset();session.Goals:Unlock();session.Phase="IN PLAY";session.AI:SetExternalPhase(nil);self:_setPlayersFrozen(session,session.Paused==true);if not session.Paused then self:_releasePlayersForLive(session);self:_stabilizePlayers(session);task.delay(.18,function()if not session.Ended and session.Running then self:_releasePlayersForLive(session);self:_stabilizePlayers(session)end end)end;session.Running=true;self:_syncPositions(session);broadcast(self.State,session,{Type="Phase",Phase="IN PLAY"})
		if kind=="Kickoff"and session.Ranked==true then self:_queueRankedKickoffControlSync(session,"RankedKickoffLive")end
		self:_controlEnabled(session)
		if kind=="Kickoff"and session.WorldCupOnboarding==true and session.WorldCupOnboardingMidfieldStarted~=true then
			session.WorldCupOnboardingMidfieldStarted=true
			task.defer(function()self:_beginWorldCupOnboardingPossession(session)end)
		end
		if kind=="Kickoff"then debugKickoff("phase broadcast","phase",session.Phase,"running",session.Running,"externalPhaseCleared",true)end
	end
	if session.Ranked==true and kind=="Kickoff"then
		for _,participant in session.ExpectedParticipants or session.Players do
			if participant~=setPiecePlayer and participant.Parent==Players then
				self.State:FireClient(participant,{Type="SetPiece",Kind="Kickoff",ActualKind="Kickoff",Team=restartTeam,Location=location,Duration=.35,UserControlled=false,WatchOnly=true})
			end
		end
	end
	session.SetPieces:Start(setPiecePlayer,kind,restartTeam,location,releaseSetPiece,sideController~=nil,forcedTaker)
	if kind=="Penalty"then
		session.PenaltyActionLockedUntil=os.clock()+2
	end
	if session.Ranked==true and kind=="Kickoff"then
		session.RankedKickoffGuardStartedAt=os.clock()
		session.RankedKickoffLastForceAt=0
		session.RankedKickoffForceAttempts=0
		session.RankedKickoffGuardTeam=restartTeam
		session.RankedKickoffGuardTaker=session.SetPieces and session.SetPieces.RestartTaker or nil
		session.RankedKickoffGuardBallPosition=session.World and session.World.Ball and session.World.Ball.Position or nil
	end
	if kind=="Penalty"and session.SidePlayers and not watchMode then
		local defendingSide=restartTeam=="Home"and"Away"or"Home"
		local defender=session.SidePlayers[defendingSide]
		local keeper=getGoalkeeper(session.Teams[defendingSide])
		if defender and defender~=controller and keeper then
			session.TeamControl:SetActive(defender,keeper,"PenaltyDefense")
			keeper:SetAttribute("VTRPenaltyUserKeeper",true)
			local goalSign=tonumber(session.SetPieces and session.SetPieces.RestartGoalSign)or(restartTeam=="Home"and-1 or 1)
			local goalPosition=session.World.PitchCFrame:PointToWorldSpace(Vector3.new(0,3,goalSign*session.World.Length*.5))
			self.State:FireClient(defender,{Type="ActivePlayer",Model=keeper,Name=keeper:GetAttribute("DisplayName"),Position=keeper:GetAttribute("position"),Reason="PenaltyDefense",PenaltyLocation=session.World.Ball.Position,GoalPosition=goalPosition,GoalSign=goalSign})
		end
	end
	if kind=="Penalty"and watchMode then
		local defendingSide=restartTeam=="Home"and"Away"or"Home"
		local keeper=getGoalkeeper(session.Teams[defendingSide])
		if keeper then
			keeper:SetAttribute("VTRPenaltyUserKeeper", nil)
			keeper:SetAttribute("VTRPenaltyGuessSlot", nil)
			keeper:SetAttribute("VTRPenaltyGuessPoint", nil)
		end
	end
	
	if kind~="Kickoff"and not(session.PenaltyShootoutStarted==true and session.PenaltyShootoutResolved~=true and kind=="Penalty")then
		local configuredDelay=tonumber(session.Format and(session.Format.SetPieceDecisionSeconds or session.Format.SetPieceSeconds))or 4
		local autoDelay=kind=="ThrowIn" and 0.05 or math.clamp(tonumber(workspace:GetAttribute("VTRSetPieceAutoDecisionDelay"))or configuredDelay,3,5)
		delayUnpaused(session,autoDelay,function()
			if session.Ended or session.Running or session.SetPieceAutoSeq~=setPieceAutoSeq or session.Phase~=kind then return end
			self:_autoReleaseSetPiece(session,controller)
		end)
	end
	if kind=="Corner"and session.SetPieces.ActiveCorner then session.Animations:ForceIdle(session.SetPieces.ActiveCorner.Data.Taker)end
	if session.Setup and session.Setup.WatchMode==true or sideController==nil then
		if kind=="Penalty"then
			session.PendingAIPenalty={Player=controller,AttackingSide=restartTeam,At=os.clock()+2.35}
		elseif kind=="FreeKick"then
			delayUnpaused(session,1.6,function()if not session.Ended and not session.Running and session.Phase=="FreeKick"then self:_releaseAIFieldRestart(session)end end)
		elseif kind=="GoalKick"then
			delayUnpaused(session,1.2,function()if not session.Ended and not session.Running and session.Phase=="GoalKick"then self:_releaseGoalKickClearance(session,controller)end end)
		elseif kind=="ThrowIn"then
			delayUnpaused(session,0.05,function()if not session.Ended and not session.Running and session.Phase=="ThrowIn"then self:_releaseAIThrowIn(session)end end)
		end
	end
	self:_setPlayersFrozen(session,kind~="ThrowIn" and kind~="GoalKick")
	self:_syncPositions(session)
	self:_checkQueuedPause(session)
end

function Service:_allReplayAcks(session:any):boolean
	local gate=session.ReplayRestartGate
	if not gate then return false end
	return gate:IsComplete(function(participant:Instance):boolean
		return participant.Parent==Players
	end)
end

function Service:_queueReplayRestart(session:any,kind:string,restartTeam:string,location:Vector3):number
	session.ReplayRestartSequence=(tonumber(session.ReplayRestartSequence)or 0)+1
	local replayId=session.ReplayRestartSequence
	session.PendingReplayRestart={Kind=kind,Team=restartTeam,Location=location,Ready=false,ReplayId=replayId}
	session.ReplayRestartGate=ReplayRestartGate.new(replayId,session.Players or{})
	debugKickoff("replay restart hold queued","id",replayId,"kind",kind,"team",restartTeam)
	return replayId
end

function Service:_resumeReplayRestart(session:any,reason:string)
	local pending=session.PendingReplayRestart
	if not pending or session.Ended or pending.Ready~=true then return end
	session.PendingReplayRestart=nil
	session.ReplayRestartGate=nil
	debugKickoff("replay restart released","reason",reason,"kind",pending.Kind,"team",pending.Team)
	if session.FinalChanceGoalScored==true then
		session.FinalChanceGoalScored=nil
		local target=session.FinalChance and session.FinalChance.Target or "FullTime"
		self:_clearFinalChance(session)
		if target=="HalfTime"then
			self:_halfTime(session)
		else
			self:EndMatch(session.StepOwner,true)
		end
		return
	end
	self:_startSetPiece(session,pending.Kind,pending.Team,pending.Location)
end

function Service:_markReplayRestartReady(session:any)
	local pending=session.PendingReplayRestart
	if not pending or session.Ended then return end
	pending.Ready=true
	debugKickoff("replay restart ready","kind",pending.Kind,"team",pending.Team,"allAcked",self:_allReplayAcks(session))
	if self:_allReplayAcks(session)then self:_resumeReplayRestart(session,"client ack")end
end

function Service:_ackReplayFinished(session:any,player:Player,replayId:any)
	local pending=session.PendingReplayRestart
	if not pending or session.Ended then return end
	local gate=session.ReplayRestartGate
	local numericId=tonumber(replayId)
	if not gate or not numericId or numericId~=tonumber(pending.ReplayId)or not gate:Acknowledge(player,numericId)then
		debugKickoff("replay finished ack ignored","player",player.Name,"id",replayId,"expected",pending.ReplayId)
		return
	end
	debugKickoff("replay finished ack","player",player.Name,"id",numericId,"ready",pending.Ready==true,"pending",gate:PendingCount(function(participant:Instance):boolean return participant.Parent==Players end))
	if pending.Ready==true and self:_allReplayAcks(session)then self:_resumeReplayRestart(session,"client ack")end
end

function Service:_goal(session:any,team:string)
	if not session.Running then return end
	if session.FiveVFive==true and session.World and session.World.Ball then
		local localEntry=session.World.PitchCFrame:PointToObjectSpace(session.World.Ball.Position)
		local enteredSign=localEntry.Z>=0 and 1 or-1
		local signs=session.World.PlayAttackSigns
		local homeSign=signs and tonumber(signs.Home)or nil
		local awaySign=signs and tonumber(signs.Away)or nil
		if homeSign and awaySign and math.sign(homeSign)~=math.sign(awaySign)then
			team=enteredSign==math.sign(homeSign)and"Away"or"Home"
		else
			local lastTouch=session.BallService and session.BallService:GetLastTouchTeam()or nil
			if lastTouch=="Home"or lastTouch=="Away"then team=lastTouch=="Home"and"Away"or"Home" end
		end
		session.World.Ball:SetAttribute("VTRLastGoalEnteredSign",enteredSign)
		session.World.Ball:SetAttribute("VTRLastGoalScoringTeam",team)
	end
	if session.TeamControl and session.TeamControl.CancelReception then session.TeamControl:CancelReception("Goal") end
	local clockPayloadForGoal=session.Clock:Payload()
	if session.FiveVFive~=true and (clockPayloadForGoal.Half or 1)>=2 then
		-- GoalService resolves physical goal hitboxes as first-half scoring sides:
		-- AwayGoal -> Home scores, HomeGoal -> Away scores. After halftime the
		-- teams switch ends, so the credited scoring side must flip.
		team=team=="Home"and"Away"or"Home"
	end
	for _,participant in session.Players do self:_track(session,participant,"playability_first_goal",{scoringSide=team})end
	if session.ShootingPractice then
		if session.Goalkeepers and session.Goalkeepers.FinishActiveDiveAfterGoal then session.Goalkeepers:FinishActiveDiveAfterGoal()end
		session.Running=false
		GoalShotPassThroughService.Clear(session.World.Ball)
		self:_scheduleShootingPracticeReset(session,"GOAL",1.45)
		return
	end
	if session.WorldCupTutorial==true and session.GuidedTutorialFlow~=true and session.TutorialStage==3 then
		if session.TutorialShootingRestarting==true then return end
		session.TutorialShootingRestarting=true
		session.TutorialShootingGoals=math.clamp(math.floor(tonumber(session.TutorialShootingGoals)or 0)+1,0,3)
		if session.Goalkeepers and session.Goalkeepers.FinishActiveDiveAfterGoal then session.Goalkeepers:FinishActiveDiveAfterGoal()end
		BallCollisionService.ApplyScoredBall(session.World.Ball)
		session.World.Ball.Anchored=false
		setServerNetworkOwner(session.World and session.World.Ball)
		if session.TutorialShootingGoals>=3 then
			self:_tutorialPrompt(session,"SHOOTING COMPLETE","",3,3)
			self:_scheduleTutorialAdvance(session,3,4,1.6)
		else
			self:_tutorialPrompt(session,"GOAL - "..tostring(session.TutorialShootingGoals).." / 3","Shoot",session.TutorialShootingGoals,3,false,nil,nil,session.TutorialShootingGoalSign or attackSignForSide(session,"Home"))
			self:_scheduleTutorialRestart(session,3,1.35)
		end
		return
	end
	if session.WorldCupTutorial==true and session.GuidedTutorialFlow~=true and session.TutorialStage==4 then
		if session.TutorialRestarting==true then return end
		session.TutorialRestarting=true
		self:_playTutorialRestartTransition(session)
		self:_scheduleTutorialRestart(session,4,.75)
		return
	end
	local currentGoalVelocity=session.World.Ball.AssemblyLinearVelocity
	local entryGoalVelocity=session.World.Ball:GetAttribute("VTRGoalEntryVelocity")
	local goalVelocity=typeof(entryGoalVelocity)=="Vector3"and entryGoalVelocity.Magnitude>currentGoalVelocity.Magnitude and entryGoalVelocity or currentGoalVelocity
	local entryAngularVelocity=session.World.Ball:GetAttribute("VTRGoalEntryAngularVelocity")
	local goalAngularVelocity=typeof(entryAngularVelocity)=="Vector3"and entryAngularVelocity or session.World.Ball.AssemblyAngularVelocity
	local entryPosition=session.World.Ball:GetAttribute("VTRGoalEntryPosition")
	local penaltyGoal=session.World.Ball:GetAttribute("VTRPenaltyShotActive")==true
	local playStraightCut=session.FiveVFive==true
	if session.PenaltyShootoutStarted==true and session.PenaltyShootoutResolved~=true and session.RankedShootout and penaltyGoal then
		local activeSide=tostring(session.RankedShootout.ActiveSide or team)
		if session.Goalkeepers and session.Goalkeepers.FinishActiveDiveAfterGoal then session.Goalkeepers:FinishActiveDiveAfterGoal()end
		GoalShotPassThroughService.Clear(session.World.Ball)
		self:_completeRankedShootoutAttempt(session,activeSide,true,"Goal")
		return
	end
	local goalPhysicsUntil=os.clock()+(playStraightCut and .45 or penaltyGoal and 4.5 or 3.5)
	session.World.Ball:SetAttribute("VTRPostGoalPhysicsUntil",goalPhysicsUntil)
	session.World.Ball:SetAttribute("VTRGoalCalledAt",os.clock())
	session.World.Ball:SetAttribute("VTRPostGoalVelocity",goalVelocity)
	session.World.Ball:SetAttribute("VTRPostGoalAngularVelocity",goalAngularVelocity)
	GoalShotPassThroughService.Clear(session.World.Ball)
	if session.FiveVFive==true then BallCollisionService.ApplyPlayBall(session.World.Ball)else BallCollisionService.ApplyScoredBall(session.World.Ball)end
	session.World.Ball.Anchored=false
	setServerNetworkOwner(session.World and session.World.Ball)
	if session.Goalkeepers and session.Goalkeepers.FinishActiveDiveAfterGoal then session.Goalkeepers:FinishActiveDiveAfterGoal()end
	session.Running=false
	if session.FinalChance then session.FinalChanceGoalScored=true end
	self:_setPlayersFrozen(session,kind~="ThrowIn" and kind~="GoalKick")
	session.World.Ball.Anchored=false
	setServerNetworkOwner(session.World and session.World.Ball)
	session.World.Ball.AssemblyLinearVelocity=goalVelocity
	session.World.Ball.AssemblyAngularVelocity=goalAngularVelocity
	broadcast(self.State,session,{Type="GoalSoundPreview",Team=team})
	task.wait(.08)
	broadcast(self.State,session,{Type="GoalSoundPreview",Team=team})
	task.wait(.08)
	if team=="Home"then session.World.HomeScore.Value+=1 else session.World.AwayScore.Value+=1 end
	local scorerModel=session.BallService:GetLastTouchPlayer()
	local scorer=scorerModel and scorerModel:GetAttribute("DisplayName")or nil
	local ownGoal=scorerModel~=nil and scorerModel:GetAttribute("VTRTeam")~=team
	session.Stats:Goal(team,scorerModel,ownGoal,clockPayloadForGoal.GameSeconds)
	local cornerTeam=session.World.Ball:GetAttribute("VTRLastCornerTeam");local cornerAt=tonumber(session.World.Ball:GetAttribute("VTRCornerTakenAt"))or 0;if cornerTeam==team and os.clock()-cornerAt<10 then session.Stats:Add(team,"CornerGoals");broadcast(self.State,session,{Type="CornerObjective",Event="cornerGoal"})end
	session.Clock:Record("Goal")
	session.Possession:Release(nil,0)
	session.World.Ball.AssemblyLinearVelocity=goalVelocity
	session.World.Ball.AssemblyAngularVelocity=goalAngularVelocity
	local goldenGoalWinner=session.FiveVFive==true and session.GoldenGoalActive==true
	if goldenGoalWinner then
		session.GoldenGoalWinner=team
		session.GoldenGoalScored=true
	end
	local restartTeam=team=="Home"and"Away"or"Home"
	local replayId=(goldenGoalWinner or playStraightCut) and nil or self:_queueReplayRestart(session,"Kickoff",restartTeam,session.World.PitchCFrame.Position)
	local scoringPlayer=session.SidePlayers and session.SidePlayers[team];local customGoalMusic=scoringPlayer and tostring(scoringPlayer:GetAttribute("VTRCustomGoalMusicId")or"")or"";local customGoalMusicStart=scoringPlayer and tonumber(scoringPlayer:GetAttribute("VTRCustomGoalMusicStart"))or 0;local goalMusic=scoringPlayer and tostring(scoringPlayer:GetAttribute("VTRGoalMusic")or"")or"";local goalEffect=playStraightCut and""or(scoringPlayer and tostring(scoringPlayer:GetAttribute("VTRGoalEffect")or"")or"");local goalCelebration=playStraightCut and""or(scoringPlayer and tostring(scoringPlayer:GetAttribute("VTRCelebration")or"")or"");local canCelebrate=not playStraightCut and scorerModel and scorerModel:GetAttribute("VTRTeam")==team and goalCelebration~="";if canCelebrate then scorerModel:SetAttribute("VTRCelebrating",true);task.delay(6.2,function()if scorerModel and scorerModel.Parent then scorerModel:SetAttribute("VTRCelebrating",nil)end end)end;local clockPayload=clockPayloadForGoal;broadcast(self.State,session,{Type="Goal",ReplayId=replayId,Team=team,Home=session.World.HomeScore.Value,Away=session.World.AwayScore.Value,GameSeconds=clockPayload.GameSeconds,AddedMinutes=clockPayload.AddedMinutes,InAddedTime=clockPayload.InAddedTime,AddedElapsed=clockPayload.AddedElapsed,GoldenGoal=goldenGoalWinner,GoldenGoalElapsed=goldenGoalWinner and math.max(0,os.clock()-(tonumber(session.GoldenGoalStartedAt)or os.clock()))or nil,Scorer=scorer,ScorerModel=scorerModel,Penalty=penaltyGoal,GoalMusicId=customGoalMusic~=""and customGoalMusic or(goalMusic~=""and goalMusic or nil),GoalMusicStart=customGoalMusic~=""and customGoalMusicStart or nil,GoalEffectId=goalEffect~=""and goalEffect or nil,CelebrationId=canCelebrate and goalCelebration or nil})
	if penaltyGoal then task.delay(1.1,function()if session.World and session.World.Ball then session.World.Ball:SetAttribute("VTRPenaltyShotActive",nil)end end)end
	self:_checkQueuedPause(session)
	task.spawn(function()
		local started=os.clock()
		local lastSpeed=goalVelocity.Magnitude
		local lastVelocity=goalVelocity
		local minWait=playStraightCut and .28 or penaltyGoal and 3.6 or 2.8
		local maxWait=playStraightCut and .38 or penaltyGoal and 4.5 or 3.5
		while not session.Ended and session.World and session.World.Ball and session.World.Ball.Parent do
			session.World.Ball.Anchored=false
			local elapsed=os.clock()-started
			local velocity=session.World.Ball.AssemblyLinearVelocity
			local speed=velocity.Magnitude
			if lastVelocity.Magnitude>8 and speed>5 and velocity:Dot(lastVelocity)<-8 then
				session.World.Ball.AssemblyLinearVelocity=velocity*.58
				session.World.Ball.AssemblyAngularVelocity*=.65
				velocity=session.World.Ball.AssemblyLinearVelocity
				speed=velocity.Magnitude
			end
			if elapsed<1.2 and lastSpeed>8 and speed<1 then
				session.World.Ball.AssemblyLinearVelocity=goalVelocity
				session.World.Ball.AssemblyAngularVelocity=goalAngularVelocity
				speed=goalVelocity.Magnitude
				velocity=goalVelocity
			end
			lastSpeed=speed
			lastVelocity=velocity
			if elapsed>=minWait then break end
			if elapsed>=maxWait then break end
			task.wait(.12)
		end
		if session.World and session.World.Ball then if session.FiveVFive==true then BallCollisionService.ApplyPlayBall(session.World.Ball)else BallCollisionService.ApplyBall(session.World.Ball)end;session.World.Ball:SetAttribute("VTRPostGoalPhysicsUntil",nil);session.World.Ball:SetAttribute("VTRPostGoalVelocity",nil);session.World.Ball:SetAttribute("VTRPostGoalAngularVelocity",nil);session.World.Ball:SetAttribute("VTRGoalCalledAt",nil);session.World.Ball:SetAttribute("VTRGoalEntryVelocity",nil);session.World.Ball:SetAttribute("VTRGoalEntryAngularVelocity",nil);session.World.Ball:SetAttribute("VTRGoalEntryPosition",nil);session.World.Ball:SetAttribute("VTRGoalEntryNormal",nil)end
		if session.Ended then return end
		if goldenGoalWinner then
			self:EndMatch(session.StepOwner,true)
			return
		end
		if playStraightCut then
			broadcast(self.State,session,{Type="PlayGoalReset",Team=team,RestartTeam=restartTeam})
			applyPlayLobbySpawnLayout(session,tonumber(session.World and session.World.PlayTeamSize)or tonumber(session.Setup and session.Setup.TeamSize)or 1)
			session.Phase="GOAL RESET"
			self:_setPlayersFrozen(session,true)
			task.wait(.72)
			if session.Ended then return end
			self:_startSetPiece(session,"Kickoff",restartTeam,session.World.PitchCFrame.Position)
		else
			self:_markReplayRestartReady(session)
		end
	end)
end

function Service:_startFiveVFiveGoldenGoal(session:any): boolean
	if not session or session.Ended or session.FiveVFive~=true or session.GoldenGoalActive==true then return false end
	if not session.World or not session.World.HomeScore or not session.World.AwayScore then return false end
	if session.World.HomeScore.Value~=session.World.AwayScore.Value then return false end
	session.GoldenGoalActive=true
	session.GoldenGoalStartedAt=os.clock()
	session.GoldenGoalGameStartedAt=tonumber(session.Clock and session.Clock.Payload and session.Clock:Payload().GameSeconds)or 300
	session.FinalChance=nil
	session.Phase="IN PLAY"
	if session.AI and session.AI.SetExternalPhase then session.AI:SetExternalPhase(nil)end
	broadcast(self.State,session,{Type="GoldenGoal",Active=true,Home=session.World.HomeScore.Value,Away=session.World.AwayScore.Value,GameSeconds=0,GoldenGoalElapsed=0})
	broadcast(self.State,session,{Type="Info",Message="GOLDEN GOAL - NEXT GOAL WINS",Important=true})
	return true
end

function Service:_halfTime(session:any)
	if session.HalfTimeTriggered or session.Ended then return end
	if session.TeamControl and session.TeamControl.CancelReception then session.TeamControl:CancelReception("HalfTime") end
	for _,participant in session.Players do self:_track(session,participant,"playability_halftime",{})end
	session.HalfTimeTriggered=true;session.Running=false;session.Phase="HALF TIME";session.Possession:Reset();self:_setPlayersFrozen(session,true)
	if session.CampaignManager then session.CampaignManager.FirstHalfGoalDifference=session.World.HomeScore.Value-session.World.AwayScore.Value end
	local gameSeconds=session.Clock:Payload().GameSeconds
	local payload=self:_pausePayload(session,true,nil)
	local presentationDuration=7.2
	local presentationFallback=presentationDuration+1.8
	local configuredBreak=session.ExtraTimeActive==true and (tonumber(session.ExtraTimeHalfPauseSeconds) or 7) or math.max(3,tonumber(session.Format and session.Format.HalftimeSeconds)or 7)
	local halfTimeBreakSeconds=math.max(configuredBreak,presentationFallback)
	payload.Type="HalfTime";payload.HalfTime=true;payload.ExtraTime=session.ExtraTimeActive==true;payload.PauseRemaining=halfTimeBreakSeconds;payload.PresentationDuration=presentationDuration;payload.Home=session.World.HomeScore.Value;payload.Away=session.World.AwayScore.Value;payload.Stats=session.Stats:Serialize(session.World.HomeScore.Value,session.World.AwayScore.Value,gameSeconds)
	session.HalfTimeBreak=true;session.HalfTimeBreakEndsAt=os.clock()+halfTimeBreakSeconds;session.HalfTimePresentationDeadline=os.clock()+presentationFallback;session.HalfTimePresentationReady={};session.HalfTimeTimerAccumulator=0;session.HalfTimeResumeVotes={}
	broadcast(self.State,session,payload)
	task.delay(halfTimeBreakSeconds,function()if not session.Ended and session.HalfTimeBreak then self:_resumeHalfTime(session)end end)
end

function Service:_resumeHalfTime(session:any)
	if session.Ended or not session.HalfTimeBreak then return end
	if session.HalfTimeResuming then return end
	if os.clock()<(tonumber(session.HalfTimePresentationDeadline)or 0)then for _,participant in session.Players do if not(session.HalfTimePresentationReady and session.HalfTimePresentationReady[participant])then return end end end
	session.HalfTimeResuming=true
	session.HalfTimeBreak=false
	session.HalfTimeBreakEndsAt=nil
	session.HalfTimePresentationDeadline=nil
	session.HalfTimePresentationReady=nil
	session.HalfTimeResumeVotes={}
	session.ManualPaused=false
	session.Paused=false
	session.PauseRequester=nil
	session.PauseResumeVotes={}
	if session.World and session.World.Ball then
		session.World.Ball.Anchored=false
		session.World.Ball:SetAttribute("VTRWorldPaused",nil)
		session.World.Ball:SetAttribute("VTRPauseSavedVelocity",nil)
		session.World.Ball:SetAttribute("VTRPauseSavedAngularVelocity",nil)
		setServerNetworkOwner(session.World and session.World.Ball)
	end
	for _,model in session.Models or{}do
		model:SetAttribute("VTRPauseSavedVelocity",nil)
		model:SetAttribute("VTRPauseSavedAngularVelocity",nil)
		local root=model:FindFirstChild("HumanoidRootPart")::BasePart?
		if root then
			root.Anchored=false
			root.AssemblyLinearVelocity=Vector3.zero
			root.AssemblyAngularVelocity=Vector3.zero
		end
	end
	self:_resetForSecondHalfKickoff(session)
	reviveMatchBallForKickoff(session,"SecondHalfKickoff")
	session.SecondHalfStartedAt=os.clock()
	session.Clock:StartSecondHalf();if session.AI and session.AI.SetHalf then session.AI:SetHalf(2)end;if session.Referee and session.Referee.SetHalf then session.Referee:SetHalf(2)end;if session.Offside and session.Offside.SetHalf then session.Offside:SetHalf(2)end;if session.Goalkeepers and session.Goalkeepers.SetHalf then session.Goalkeepers:SetHalf(2)end;if session.OutOfBounds and session.OutOfBounds.SetHalf then session.OutOfBounds:SetHalf(2)end;reviveMatchBallForKickoff(session,"SecondHalfKickoffStart")
	self:_startSetPiece(session,"Kickoff","Away",session.World.PitchCFrame.Position)
	broadcast(self.State,session,{Type=session.ExtraTimeActive==true and "ExtraTimeResume" or "HalfTimeResume",ExtraTime=session.ExtraTimeActive==true})
	task.delay(.35,function()
		if not session.Ended and session.HalfTimeResuming and session.Phase=="Kickoff" then
			broadcast(self.State,session,{Type=session.ExtraTimeActive==true and "ExtraTimeResume" or "HalfTimeResume",ExtraTime=session.ExtraTimeActive==true})
		end
	end)
	task.delay(4.5,function()
		if not session.Ended and session.HalfTimeResuming and session.Phase=="Kickoff" and not session.Running then
			self:_forceSecondHalfKickoffLive(session)
		end
	end)
	task.delay(7,function()
		if not session.Ended and session.HalfTimeResuming and not session.Running then
			self:_forceSecondHalfKickoffLive(session)
		end
		session.HalfTimeResuming=nil
	end)
end

function Service:_watchdogResetSecondHalf(session:any,player:Player?):boolean
	if not session or session.Ended then return false end
	local half=session.Clock and session.Clock.Payload and session.Clock:Payload().Half or 1
	if half<2 then return false end
	local clockPayload=session.Clock and session.Clock.Payload and session.Clock:Payload()
	local gameSeconds=clockPayload and tonumber(clockPayload.GameSeconds)or 0
	if gameSeconds>3000 then return false end
	if os.clock()-(tonumber(session.SecondHalfWatchdogResetAt)or 0)<8 then return false end
	session.SecondHalfWatchdogResetAt=os.clock()
	session.Running=false
	session.Paused=false
	session.ManualPaused=false
	session.HalfTimeBreak=false
	session.HalfTimeBreakEndsAt=nil
	session.HalfTimeResumeVotes={}
	session.HalfTimeResuming=true
	if session.Possession then session.Possession:Reset()end
	if session.TeamControl and session.TeamControl.CancelReception then session.TeamControl:CancelReception("HalfTime")end
	if session.SetPieces then session.SetPieces:Cancel()end
	if session.World and session.World.Ball then
		session.World.Ball.Anchored=false
		session.World.Ball.AssemblyLinearVelocity=Vector3.zero
		session.World.Ball.AssemblyAngularVelocity=Vector3.zero
		session.World.Ball:SetAttribute("VTRWorldPaused",nil)
		session.World.Ball:SetAttribute("VTRMotionKind",nil)
		setServerNetworkOwner(session.World and session.World.Ball)
	end
	self:_resetForSecondHalfKickoff(session)
	reviveMatchBallForKickoff(session,"SecondHalfWatchdog")
	if session.AI and session.AI.SetHalf then session.AI:SetHalf(2)end
	if session.Referee and session.Referee.SetHalf then session.Referee:SetHalf(2)end
	if session.Offside and session.Offside.SetHalf then session.Offside:SetHalf(2)end
	if session.Goalkeepers and session.Goalkeepers.SetHalf then session.Goalkeepers:SetHalf(2)end
	if session.OutOfBounds and session.OutOfBounds.SetHalf then session.OutOfBounds:SetHalf(2)end
	broadcast(self.State,session,{Type=session.ExtraTimeActive==true and "ExtraTimeResume" or "HalfTimeResume",ExtraTime=session.ExtraTimeActive==true})
	self:_startSetPiece(session,"Kickoff","Away",session.World.PitchCFrame.Position)
	task.delay(6,function()
		if not session.Ended and session.HalfTimeResuming and not session.Running then
			self:_forceSecondHalfKickoffLive(session)
		end
		session.HalfTimeResuming=nil
	end)
	return true
end

function Service:_forceSecondHalfKickoffLive(session:any)
	if session.Ended then return end
	session.HalfTimeBreak=false
	session.HalfTimeBreakEndsAt=nil
	session.ManualPaused=false
	session.Paused=false
	local clockPayload=session.Clock and session.Clock.Payload and session.Clock:Payload()
	if session.Clock and clockPayload and (tonumber(clockPayload.Half)or 1)<2 then session.Clock:StartSecondHalf()end
	local setPieces=session.SetPieces
	local taker=setPieces and setPieces.RestartTaker
	local partner:Model?=nil
	local team=session.Teams and session.Teams.Away
	if team then
		for _,candidate in team do
			if candidate~=taker and tostring(candidate:GetAttribute("position")or"")~="GK"then partner=candidate;break end
		end
	end
	local ball=session.World and session.World.Ball
	if ball then
		reviveMatchBallForKickoff(session,"ForceSecondHalfLive")
		ball=session.World and session.World.Ball
		ball.Anchored=false
		ball:SetAttribute("VTRWorldPaused",nil)
		ball:SetAttribute("VTRSetPieceReady",nil)
		setServerNetworkOwner(ball)
	end
	if taker and taker.Parent and ball then
		session.Possession:ForcePickup(taker)
		local takerRoot=modelRoot(taker)
		local partnerRoot=partner and modelRoot(partner)
		local target=partnerRoot and partnerRoot.Position or (takerRoot and takerRoot.Position+session.World.PitchCFrame:VectorToWorldSpace(Vector3.new(0,0,-18)) or session.World.PitchCFrame.Position)
		if takerRoot then session.BallService:Kick(taker,"Pass",target-takerRoot.Position,.18,partner,"Ground",(target-takerRoot.Position).Magnitude,target)end
	end
	if setPieces and setPieces.ReleaseRestartTaker then setPieces:ReleaseRestartTaker()end
	if session.OutOfBounds and session.OutOfBounds.Reset then session.OutOfBounds:Reset()end
	if session.Goals and session.Goals.Unlock then session.Goals:Unlock()end
	session.Phase="IN PLAY"
	if session.AI and session.AI.SetExternalPhase then session.AI:SetExternalPhase(nil)end
	self:_setPlayersFrozen(session,false);self:_releasePlayersForLive(session);self:_stabilizePlayers(session);session.Running=true;self:_syncPositions(session);broadcast(self.State,session,{Type="Phase",Phase="IN PLAY"})
end

function Service:_forceRankedKickoffPass(session:any, reason:string?)
	if not session or session.Ended or session.Ranked~=true then return false end
	local ball=session.World and session.World.Ball
	if not ball or not ball.Parent then
		reviveMatchBallForKickoff(session,reason or"RankedKickoffPassWatchdog")
		ball=session.World and session.World.Ball
	end
	local setPieces=session.SetPieces
	local taker=setPieces and setPieces.RestartTaker or session.RankedKickoffGuardTaker or session.Possession and session.Possession:GetOwner()
	local restartTeam=tostring(setPieces and setPieces.RestartTeam or session.RankedKickoffGuardTeam or taker and taker:GetAttribute("VTRTeam") or "Home")
	local team=session.Teams and session.Teams[restartTeam]
	if (not taker or not taker.Parent) and team then
		for _,candidate in team do
			if candidate.Parent and candidate:GetAttribute("VTRSentOff")~=true and tostring(candidate:GetAttribute("position")or"")~="GK" and modelRoot(candidate) then
				taker=candidate
				break
			end
		end
	end
	if not taker or not taker.Parent then return false end
	local takerRoot=modelRoot(taker)
	if not ball or not ball.Parent or not team or not takerRoot then return false end
	local best:Model?=nil
	local bestDistance=math.huge
	for _,candidate in team do
		if candidate~=taker and candidate.Parent and candidate:GetAttribute("VTRSentOff")~=true and tostring(candidate:GetAttribute("position")or"")~="GK"then
			local candidateRoot=modelRoot(candidate)
			local humanoid=candidate:FindFirstChildOfClass("Humanoid")
			if candidateRoot and humanoid and humanoid.Health>0 then
				local distance=(Vector3.new(candidateRoot.Position.X,0,candidateRoot.Position.Z)-Vector3.new(takerRoot.Position.X,0,takerRoot.Position.Z)).Magnitude
				if distance<bestDistance then best=candidate;bestDistance=distance end
			end
		end
	end
	local partnerRoot=best and modelRoot(best)
	local forward=session.World.PitchCFrame:VectorToWorldSpace(Vector3.new(0,0,restartTeam=="Home" and -1 or 1))
	local target=partnerRoot and partnerRoot.Position or takerRoot.Position+forward*20
	local offset=target-takerRoot.Position
	if offset.Magnitude<=1 then offset=forward*20;target=takerRoot.Position+offset end
	ball.Anchored=false
	ball.CanCollide=true
	ball.CanTouch=true
	ball.CanQuery=true
	ball:SetAttribute("VTRSetPieceReady",nil)
	ball:SetAttribute("VTRKickoffAwaitingPass",true)
	setServerNetworkOwner(ball)
	taker:SetAttribute("VTRSetPieceTaker",true)
	taker:SetAttribute("VTRSetPieceKind","Kickoff")
	local picked=session.Possession:ForcePickup(taker)
	if session.BallService and session.BallService.Last then session.BallService.Last[taker]={}end
	local before=tonumber(session.BallService and session.BallService.MotionStarted)or 0
	local released=picked and session.BallService and session.BallService:Kick(taker,"Pass",offset,.2,best,"Ground",offset.Magnitude,target)==true
	released=released and (tonumber(session.BallService.MotionStarted)or 0)>before
	if released and ball.AssemblyLinearVelocity.Magnitude<6 then
		released=false
	end
	if not released then
		local direction=Vector3.new(offset.X,0,offset.Z)
		if direction.Magnitude<=.1 then direction=forward end
		local velocity=direction.Unit*math.clamp(offset.Magnitude*2.8,42,64)+Vector3.yAxis*1.8
		local launchPosition=takerRoot.Position+direction.Unit*2.2+Vector3.yAxis*(math.max(ball.Size.Y,ball.Size.X)*.5+.08)
		BallFactoryService.MoveTo(ball,CFrame.new(launchPosition))
		ball.AssemblyLinearVelocity=velocity
		ball.AssemblyAngularVelocity=Vector3.new(direction.Unit.Z,0,-direction.Unit.X)*9
		ball:SetAttribute("VTRKickoffAwaitingPass",nil)
		ball:SetAttribute("VTRMotionKind","Pass")
		ball:SetAttribute("VTRPassStartedAt",os.clock())
		ball:SetAttribute("VTRPassTeam",restartTeam)
		ball:SetAttribute("VTRPassReceiver",best and best.Name or nil)
		ball:SetAttribute("VTRPassTarget",target)
		if session.BallService then
			session.BallService.MotionKind="Pass"
			session.BallService.MotionStarted=os.clock()
			session.BallService.LastPassTeam=restartTeam
			session.BallService.LastPasser=taker
			session.BallService.LastPassOrigin=takerRoot.Position
			session.BallService.ExpectedReceiver=best
			session.BallService.PassTargetPoint=target
			session.BallService.PassSequence=(tonumber(session.BallService.PassSequence)or 0)+1
			if session.BallService.Stats then session.BallService.Stats:RecordPassAttempt(taker)end
		end
		session.Possession:Release(velocity,.82)
		broadcast(self.State,session,{Type="Pass",Actor=taker,ActorUserId=tonumber(taker:GetAttribute("VTRUserId")),ActorControlledByUser=taker:GetAttribute("controlledByUser")==true,Receiver=best,Charge=.2,PassFamily="Ground"})
		released=true
	end
	if released then
		if setPieces and setPieces.ReleaseRestartTaker then setPieces:ReleaseRestartTaker()end
		if session.OutOfBounds and session.OutOfBounds.Reset then session.OutOfBounds:Reset()end
		if session.Goals and session.Goals.Unlock then session.Goals:Unlock()end
		session.Phase="IN PLAY"
		if session.AI and session.AI.SetExternalPhase then session.AI:SetExternalPhase(nil)end
		self:_setPlayersFrozen(session,session.Paused==true)
		if not session.Paused then self:_releasePlayersForLive(session);self:_stabilizePlayers(session)end
		session.Running=true
		self:_syncPositions(session)
		broadcast(self.State,session,{Type="Phase",Phase="IN PLAY"})
		local kickoffController=session.SidePlayers and session.SidePlayers[restartTeam]or nil
		if kickoffController and best and best.Parent and session.TeamControl then
			session.TeamControl:SetActive(kickoffController,best,"RankedKickoffForcedReceiver")
		end
		self:_queueRankedKickoffControlSync(session,"RankedKickoffForcedPass")
		session.RankedKickoffGuardStartedAt=session.RankedKickoffGuardStartedAt or os.clock()
		session.RankedKickoffGuardTeam=restartTeam
		session.RankedKickoffGuardTaker=taker
		session.RankedKickoffGuardBallPosition=ball.Position
	end
	return released
end

function Service:_stepRankedKickoffWatchdog(session:any)
	if not session or session.Ended or session.Ranked~=true or session.Paused==true then return end
	local ball=session.World and session.World.Ball
	local awaiting=ball and ball:GetAttribute("VTRKickoffAwaitingPass")==true
	local kickoffStuck=session.Phase=="Kickoff" and session.Running~=true
	local rawStarted=tonumber(session.RankedKickoffGuardStartedAt)
	if not rawStarted and not awaiting and not kickoffStuck then return end
	local started=rawStarted or os.clock()
	session.RankedKickoffGuardStartedAt=started
	if not session.RankedKickoffGuardBallPosition and ball then
		session.RankedKickoffGuardBallPosition=ball.Position
	end
	local now=os.clock()
	local motionKind=tostring(ball and ball:GetAttribute("VTRMotionKind") or "")
	local passStarted=math.max(tonumber(ball and ball:GetAttribute("VTRPassStartedAt"))or 0, motionKind=="Pass" and (tonumber(session.BallService and session.BallService.MotionStarted)or 0) or 0)
	local owner=session.Possession and session.Possession:GetOwner()or nil
	local taker=session.RankedKickoffGuardTaker
	local speed=ball and ball.AssemblyLinearVelocity.Magnitude or 0
	local guardPosition=session.RankedKickoffGuardBallPosition
	local moved=ball and typeof(guardPosition)=="Vector3" and (Vector3.new(ball.Position.X-guardPosition.X,0,ball.Position.Z-guardPosition.Z).Magnitude>5) or false
	local livePassReallyStarted=passStarted>=started and not awaiting and (speed>6 or moved or owner~=nil and (not taker or owner~=taker))
	if livePassReallyStarted then
		session.RankedKickoffGuardStartedAt=nil
		session.RankedKickoffGuardTeam=nil
		session.RankedKickoffGuardTaker=nil
		session.RankedKickoffGuardBallPosition=nil
		return
	end
	local deadTimestampedPass=passStarted>=started and not awaiting and now-passStarted>.45 and speed<3 and not moved
	local liveNoPass=rawStarted~=nil and session.Phase=="IN PLAY" and session.Running==true and (passStarted<started or deadTimestampedPass) and (ball and ball.Anchored==true or speed<2.5 or owner~=nil and (not taker or owner==taker) or deadTimestampedPass)
	if not awaiting and not kickoffStuck and not liveNoPass then return end
	if now-started<1.05 then return end
	if now-(tonumber(session.RankedKickoffLastForceAt)or 0)<.65 then return end
	session.RankedKickoffLastForceAt=now
	session.RankedKickoffForceAttempts=(tonumber(session.RankedKickoffForceAttempts)or 0)+1
	self:_forceRankedKickoffPass(session,"RankedKickoffWatchdog")
end

function Service:_isWorldCupKnockoutTiebreakMatch(session:any):boolean
	if not session or session.Ranked or session.ShootingPractice then
		return false
	end

	local setup=session.Setup or{}
	if setup.RequireWinner==true then return true end
	local mode=tostring(setup.MatchType or setup.MatchMode or setup.Mode or setup.Type or setup.Competition or "")
	local stage=tostring(setup.WorldCupStage or setup.Stage or setup.Round or setup.KnockoutRound or "")
	local lowerMode=string.lower(mode)
	local lowerStage=string.lower(stage)

	local worldCup=session.PrivateWorldCupMatch==true or setup.WorldCup==true or setup.WorldCupSolo==true or string.find(lowerMode,"worldcup",1,true)~=nil or string.find(lowerMode,"world cup",1,true)~=nil
	if not worldCup then
		return false
	end

	if setup.WorldCupKnockout==true or setup.Knockout==true or setup.IsKnockout==true then
		return true
	end

	if lowerStage~="" and not string.find(lowerStage,"group",1,true) then
		return true
	end

	return session.PrivateWorldCupMatch==true and setup.WorldCupGroup~=true and setup.GroupStage~=true
end

function Service:_scoreTied(session:any):boolean
	return session and session.World and session.World.HomeScore.Value==session.World.AwayScore.Value
end

function Service:_beginWorldCupOnboardingPossession(session:any)
	if not session or session.Ended or session.WorldCupOnboarding~=true then return end
	if session.WorldCupTutorial==true then return end
	local player=session.Player
	local active=session.TeamControl and session.TeamControl:GetActive(player)or nil
	if not active or not active.Parent then
		active=session.Teams and session.Teams.Home and (session.Teams.Home[6]or session.Teams.Home[7]or session.Teams.Home[1])or nil
		if active and session.TeamControl then session.TeamControl:SetActive(player,active,"WorldCupOnboarding")end
	end
	if not active or not active.Parent then return end
	local root=active:FindFirstChild("HumanoidRootPart")::BasePart?
	if not root then return end
	local pitch=session.World and session.World.PitchCFrame or CFrame.new()
	local safePosition=pitch:PointToWorldSpace(Vector3.new(0,3,-42))
	local facing=pitch.LookVector
	active:PivotTo(CFrame.lookAt(safePosition,safePosition+Vector3.new(facing.X,0,facing.Z)))
	root.AssemblyLinearVelocity=Vector3.zero
	root.AssemblyAngularVelocity=Vector3.zero
	if session.World and session.World.Ball then
		session.World.Ball.Anchored=false
		session.World.Ball.AssemblyLinearVelocity=Vector3.zero
		session.World.Ball.AssemblyAngularVelocity=Vector3.zero
		BallFactoryService.MoveTo(session.World.Ball, CFrame.new(safePosition+pitch.LookVector*2.35+Vector3.new(0,-1.55,0)))
		session.World.Ball:SetAttribute("VTRWorldCupFirstPassPending",true)
	end
	if session.Possession then session.Possession:Reset();session.Possession:ForcePickup(active)end
	session.WorldCupFirstPassPending=true
	session.WorldCupFirstPassPasser=active
	active:SetAttribute("VTRNoAutoPassUntil",os.clock()+999)
	if self.State then self.State:FireClient(player,{Type="ActivePlayer",Model=active,Name=active:GetAttribute("DisplayName"),Position=active:GetAttribute("position"),Reason="WorldCupOnboarding"})end
end

local function tutorialRoot(model:Model?):BasePart?
	return model and model:FindFirstChild("HumanoidRootPart")::BasePart? or nil
end

local function flatUnit(vector:Vector3,fallback:Vector3):Vector3
	local flat=Vector3.new(vector.X,0,vector.Z)
	return flat.Magnitude>.05 and flat.Unit or fallback
end

local function tutorialWorldPoint(session:any,localPos:Vector3):Vector3
	local pitch=session.World and session.World.PitchCFrame or CFrame.new()
	local right=flatUnit(pitch.RightVector,Vector3.xAxis)
	local look=flatUnit(pitch.LookVector,Vector3.zAxis)
	return pitch.Position+right*localPos.X+Vector3.new(0,localPos.Y,0)+look*localPos.Z
end

local function tutorialPitchGoalPoint(session:any,goalSign:number,x:number,y:number,distanceFromLine:number):Vector3
	local world=session.World
	local pitch=world and world.PitchCFrame or CFrame.new()
	local length=world and tonumber(world.Length)or Config.Pitch.Length
	local z=goalSign*(length*.5-distanceFromLine)
	return pitch:PointToWorldSpace(Vector3.new(x,y,z))
end

local function tutorialPart(parent:Instance,name:string,size:Vector3,offset:CFrame,color:Color3,root:BasePart):BasePart
	local part=Instance.new("Part")
	part.Name=name
	part.Size=size
	part.Color=color
	part.Material=Enum.Material.SmoothPlastic
	part.Anchored=false
	part.CanCollide=name~="HumanoidRootPart"
	part.CanTouch=true
	part.CanQuery=true
	part.Massless=true
	part.CFrame=root.CFrame*offset
	part.Parent=parent
	if part~=root then
		local weld=Instance.new("WeldConstraint")
		weld.Part0=root
		weld.Part1=part
		weld.Parent=part
	end
	return part
end

local function createTutorialGoalkeeper(parent:Instance,teamSide:string?):Model
	local model=Instance.new("Model")
	model.Name="TutorialShootingGoalkeeper"
	model:SetAttribute("DisplayName","Goalkeeper")
	model:SetAttribute("position","GK")
	model:SetAttribute("IsGoalkeeper",true)
	model:SetAttribute("Goalkeeper",true)
	model:SetAttribute("VTRGoalkeeper",true)
	model:SetAttribute("VTRTutorialKeeper",true)
	model:SetAttribute("VTRTutorialFrozen",true)
	model:SetAttribute("VTRTeam",teamSide=="Home"and"Home"or"Away")
	local root=Instance.new("Part")
	root.Name="HumanoidRootPart"
	root.Size=Vector3.new(2.4,2.4,1.2)
	root.Transparency=1
	root.Anchored=true
	root.CanCollide=false
	root.CanTouch=true
	root.CanQuery=true
	root.Parent=model
	model.PrimaryPart=root
	local humanoid=Instance.new("Humanoid")
	humanoid.Name="Humanoid"
	humanoid.DisplayDistanceType=Enum.HumanoidDisplayDistanceType.None
	humanoid.WalkSpeed=0
	humanoid.JumpPower=0
	humanoid.Parent=model
	local kit=Color3.fromHex("1A1F2C")
	local gloves=Color3.fromHex("B7FF1A")
	local skin=Color3.fromRGB(235,188,145)
	tutorialPart(model,"Torso",Vector3.new(2.6,2.6,1.15),CFrame.new(0,0,0),kit,root)
	tutorialPart(model,"Head",Vector3.new(1.35,1.05,1.05),CFrame.new(0,1.95,0),skin,root)
	tutorialPart(model,"Left Arm",Vector3.new(.7,2.25,.7),CFrame.new(-1.75,.1,0),gloves,root)
	tutorialPart(model,"Right Arm",Vector3.new(.7,2.25,.7),CFrame.new(1.75,.1,0),gloves,root)
	tutorialPart(model,"Left Leg",Vector3.new(.82,2.25,.82),CFrame.new(-.55,-2.2,0),Color3.fromHex("10131B"),root)
	tutorialPart(model,"Right Leg",Vector3.new(.82,2.25,.82),CFrame.new(.55,-2.2,0),Color3.fromHex("10131B"),root)
	model.Parent=parent
	return model
end

local function cloneTutorialGoalkeeper(source:Model?,parent:Instance,teamSide:string?):Model?
	if not source then return nil end
	local oldArchivable=source.Archivable
	source.Archivable=true
	local ok,clone=pcall(function()return source:Clone()end)
	source.Archivable=oldArchivable
	if not ok or not clone or not clone:IsA("Model")then return nil end
	clone.Name="TutorialShootingGoalkeeper"
	clone:SetAttribute("DisplayName",source:GetAttribute("DisplayName")or"Goalkeeper")
	clone:SetAttribute("position","GK")
	clone:SetAttribute("IsGoalkeeper",true)
	clone:SetAttribute("Goalkeeper",true)
	clone:SetAttribute("VTRGoalkeeper",true)
	clone:SetAttribute("VTRTutorialKeeper",true)
	clone:SetAttribute("VTRTeam",teamSide=="Home"and"Home"or"Away")
	clone:SetAttribute("VTRParked",nil)
	clone:SetAttribute("VTRCinematicParked",nil)
	clone:SetAttribute("aiControlled",false)
	clone:SetAttribute("controlledByUser",false)
	clone:SetAttribute("AIAssignment","GoalkeeperPosition")
	clone:SetAttribute("VTRGoalkeeperState","Ready")
	clone.Parent=parent
	return clone
end

local function tutorialKeeperDiagnosticsEnabled():boolean
	return RunService:IsStudio()or Workspace:GetAttribute("VTRGoalkeeperDebug")==true
end

local function setTutorialModelVisible(model:Model,visible:boolean)
	if visible then model:SetAttribute("VTRTutorialInactive",nil)else model:SetAttribute("VTRTutorialInactive",true)end
	for _,descendant in model:GetDescendants()do
		if descendant:IsA("BasePart")then
			if visible then
				local transparency=descendant:GetAttribute("VTRTutorialSavedTransparency")
				local canCollide=descendant:GetAttribute("VTRTutorialSavedCanCollide")
				local canTouch=descendant:GetAttribute("VTRTutorialSavedCanTouch")
				local canQuery=descendant:GetAttribute("VTRTutorialSavedCanQuery")
				if typeof(transparency)=="number"then descendant.Transparency=transparency end
				if typeof(canCollide)=="boolean"then descendant.CanCollide=canCollide end
				if typeof(canTouch)=="boolean"then descendant.CanTouch=canTouch end
				if typeof(canQuery)=="boolean"then descendant.CanQuery=canQuery end
				descendant:SetAttribute("VTRTutorialSavedTransparency",nil)
				descendant:SetAttribute("VTRTutorialSavedCanCollide",nil)
				descendant:SetAttribute("VTRTutorialSavedCanTouch",nil)
				descendant:SetAttribute("VTRTutorialSavedCanQuery",nil)
			else
				if descendant:GetAttribute("VTRTutorialSavedTransparency")==nil then descendant:SetAttribute("VTRTutorialSavedTransparency",descendant.Transparency)end
				if descendant:GetAttribute("VTRTutorialSavedCanCollide")==nil then descendant:SetAttribute("VTRTutorialSavedCanCollide",descendant.CanCollide)end
				if descendant:GetAttribute("VTRTutorialSavedCanTouch")==nil then descendant:SetAttribute("VTRTutorialSavedCanTouch",descendant.CanTouch)end
				if descendant:GetAttribute("VTRTutorialSavedCanQuery")==nil then descendant:SetAttribute("VTRTutorialSavedCanQuery",descendant.CanQuery)end
				descendant.Transparency=1
				descendant.CanCollide=false
				descendant.CanTouch=false
				descendant.CanQuery=false
			end
		end
	end
end

local function clearTutorialKeeperAttributes(keeper:Model)
	for _,name in{"VTRTutorialKeeper","VTRTutorialKeeperHomePosition","VTRTutorialKeeperGoalPath","VTRTutorialInactive","VTRTutorialFrozen","VTRTutorialPressing","VTRTutorialShot","VTRKeeperReturningToBox","VTRGoalkeeperSaving","VTRGoalkeeperHolding","VTRKeeperDiveAnimationLocked","VTRKeeperGroundRecoveryLogged","VTRParked","VTRCinematicParked"}do keeper:SetAttribute(name,nil)end
end

local function tutorialGoalLayout(session:any,goalSign:number):(any,Vector3,Vector3)
	local world=session.World
	local rectangle=GoalModelResolver.ResolveByAttackSign(goalSign,world.PitchCFrame,world.Width,world.Length,world.Folder)
	local base=GoalModelResolver.Point(rectangle,(rectangle.Left+rectangle.RightBound)*.5,0)
	local inward=flatUnit(world.PitchCFrame.Position-base,-world.PitchCFrame.LookVector*goalSign)
	return rectangle,base,inward
end

local function tutorialPitchHeight(world:any,position:Vector3,height:number):Vector3
	local localPosition=world.PitchCFrame:PointToObjectSpace(position)
	return world.PitchCFrame:PointToWorldSpace(Vector3.new(localPosition.X,height,localPosition.Z))
end

local function placeTutorialActorWorld(session:any,model:Model?,position:Vector3,lookTarget:Vector3)
	local actorRoot=tutorialRoot(model)
	if not model or not actorRoot then return end
	setTutorialModelVisible(model,true)
	actorRoot.Anchored=false
	model:PivotTo(CFrame.lookAt(position,Vector3.new(lookTarget.X,position.Y,lookTarget.Z),session.World.PitchCFrame.UpVector))
	actorRoot.AssemblyLinearVelocity=Vector3.zero
	actorRoot.AssemblyAngularVelocity=Vector3.zero
	if session.LastPositions then session.LastPositions[model]=actorRoot.Position end
end

local function placeTutorialGoalkeeper(session:any,keeper:Model?,goalSign:number,source:string):boolean
	local world=session and session.World
	local keeperRoot=tutorialRoot(keeper)
	if not world or not keeper or not keeperRoot then return false end
	local previousLocal=world.PitchCFrame:PointToObjectSpace(keeperRoot.Position)
	local groundingCorrection=previousLocal.Y<0 or previousLocal.Y>18
	local rectangle,center,inward=tutorialGoalLayout(session,goalSign)
	local raw=center+inward*7
	local localTarget=world.PitchCFrame:PointToObjectSpace(raw)
	local target=world.PitchCFrame:PointToWorldSpace(Vector3.new(localTarget.X,3.05,localTarget.Z))
	local params=RaycastParams.new()
	params.FilterType=Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances={keeper,world.Ball}
	params.IgnoreWater=true
	local hit=Workspace:Raycast(target+world.PitchCFrame.UpVector*30,-world.PitchCFrame.UpVector*70,params)
	local grounded=false
	if hit and hit.Instance:IsDescendantOf(world.Folder)and hit.Normal:Dot(world.PitchCFrame.UpVector)>.45 then
		target=hit.Position+world.PitchCFrame.UpVector*3.05
		grounded=true
	end
	local lookTarget=target+inward*40
	local humanoid=keeper:FindFirstChildOfClass("Humanoid")
	keeperRoot.Anchored=true
	keeper:PivotTo(CFrame.lookAt(target,Vector3.new(lookTarget.X,target.Y,lookTarget.Z),world.PitchCFrame.UpVector))
	keeperRoot=tutorialRoot(keeper)or keeperRoot
	keeperRoot.AssemblyLinearVelocity=Vector3.zero
	keeperRoot.AssemblyAngularVelocity=Vector3.zero
	if humanoid then humanoid.PlatformStand=false;humanoid.Sit=false;humanoid.AutoRotate=true;humanoid:Move(Vector3.zero,false)end
	keeperRoot.Anchored=false
	setServerNetworkOwner(keeperRoot)
	keeper:SetAttribute("VTRTutorialKeeperHomePosition",target)
	keeper:SetAttribute("VTRTutorialKeeperGoalPath",rectangle.Hitbox and rectangle.Hitbox:GetFullName()or"SessionGeometry")
	keeper:SetAttribute("VTRKeeperReturningToBox",nil)
	session.TutorialShootingKeeperHome=target
	session.TutorialKeeperGroundCorrectionApplied=groundingCorrection or grounded
	if session.LastPositions then session.LastPositions[keeper]=keeperRoot.Position end
	if tutorialKeeperDiagnosticsEnabled()then
		print("[VTR GOALKEEPER][MatchRuntime]","stage",session.TutorialStage,"keeper",keeper:GetFullName(),"world",keeperRoot.Position,"local",world.PitchCFrame:PointToObjectSpace(keeperRoot.Position),"goal",keeper:GetAttribute("VTRTutorialKeeperGoalPath"),"groundingCorrection",groundingCorrection or grounded,"source",source)
	end
	return true
end

function Service:_tutorialPivot(session:any,model:Model?,localPos:Vector3,lookSign:number?)
	local root=tutorialRoot(model)
	if not model or not root then return end
	setTutorialModelVisible(model,true)
	local pitch=session.World and session.World.PitchCFrame or CFrame.new()
	local world=tutorialWorldPoint(session,localPos)
	local look=flatUnit(pitch.LookVector,Vector3.zAxis)*(lookSign or 1)
	root.Anchored=false
	model:PivotTo(CFrame.lookAt(world,world+Vector3.new(look.X,0,look.Z)))
	root.AssemblyLinearVelocity=Vector3.zero
	root.AssemblyAngularVelocity=Vector3.zero
	if session.LastPositions then session.LastPositions[model]=root.Position end
end

function Service:_tutorialBallTo(session:any,model:Model?)
	local root=tutorialRoot(model)
	if not root or not session.World or not session.World.Ball then return end
	local ball=session.World.Ball
	ball.Anchored=false
	ball.AssemblyLinearVelocity=Vector3.zero
	ball.AssemblyAngularVelocity=Vector3.zero
	BallFactoryService.MoveTo(ball, CFrame.new(root.Position+root.CFrame.LookVector*2.25+Vector3.new(0,-1.55,0)))
	if session.Possession then session.Possession:Reset();session.Possession:ForcePickup(model)end
	model:SetAttribute("VTRNoAutoPassUntil",os.clock()+999)
end

function Service:_tutorialSetActive(session:any,model:Model?,reason:string)
	if not model then return end
	local player=session.Player
	if session.TeamControl then session.TeamControl:SetActive(player,model,reason)end
	self.State:FireClient(player,{Type="ActivePlayer",Model=model,Name=model:GetAttribute("DisplayName"),Position=model:GetAttribute("position"),Reason=reason})
end

function Service:_tutorialPrompt(session:any,message:string,action:string?,count:number?,target:number?,requiresOk:boolean?,targetModel:Model?,targetModels:any?,goalSign:number?,laneTarget:Vector3?,helpLevel:number?,routePoints:any?,currentPoint:number?)
	self.State:FireClient(session.Player,{Type="TutorialStage",Stage=session.TutorialStage,StageModels=session.TutorialStageModels,Message=message,Action=action,Count=count,Target=target,RequiresOk=requiresOk==true,TargetModel=targetModel,TargetModels=targetModels,GoalSign=goalSign,LaneTarget=laneTarget,HelpLevel=helpLevel,RoutePoints=routePoints,CurrentPoint=currentPoint})
end

function Service:_playTutorialRestartTransition(session:any)
	self.State:FireClient(session.Player,{Type="TutorialRestart"})
end

function Service:_tutorialNextPassTarget(session:any,owner:Model?):Model?
	local options=session and session.TutorialPassTargets
	if type(options)~="table"or #options<=0 then return nil end
	local ownerIndex=1
	for index,model in options do
		if model==owner then ownerIndex=index;break end
	end
	for offset=1,#options do
		local candidate=options[((ownerIndex+offset-1)%#options)+1]
		if candidate and candidate.Parent and candidate~=owner then return candidate end
	end
	return nil
end

function Service:_tutorialPassReceiverTargets(session:any,owner:Model?):{Model}
	local result={}
	local options=session and session.TutorialPassTargets
	if type(options)~="table"then return result end
	for _,candidate in options do
		if candidate and candidate.Parent and candidate~=owner then
			table.insert(result,candidate)
		end
	end
	return result
end

function Service:_tutorialUpdatePassTarget(session:any,owner:Model?)
	if not session or session.Ended or session.WorldCupTutorial~=true or session.TutorialStage~=2 then return end
	if not owner or not owner.Parent or tostring(owner:GetAttribute("VTRTeam")or"")~="Home"then return end
	local target=self:_tutorialNextPassTarget(session,owner)
	session.TutorialPassTarget=target
	local count=tonumber(session.TutorialPasses)or 0
	if session.TutorialPassPromptOwner==owner and session.TutorialPassPromptTarget==target and session.TutorialPassPromptCount==count then return end
	session.TutorialPassPromptOwner=owner
	session.TutorialPassPromptTarget=target
	session.TutorialPassPromptCount=count
	local message=count>0 and"COMPLETE THE PASSING SEQUENCE"or"PASS TO THE HIGHLIGHTED PLAYER"
	self:_tutorialPrompt(session,message,"Pass",count,3,false,target,self:_tutorialPassReceiverTargets(session,owner))
end

function Service:_tutorialPassCompleted(session:any,passer:Model,receiver:Model)
	if not session or session.Ended or session.WorldCupTutorial~=true or tonumber(session.TutorialStage)~=2 then return end
	if session.TutorialPassInFlight~=true and session.TutorialPassAttempted~=true then return end
	if not passer or not receiver or not passer.Parent or not receiver.Parent or passer==receiver then return end
	local side=tostring(passer:GetAttribute("VTRTeam")or"")
	if side==""or tostring(receiver:GetAttribute("VTRTeam")or"")~=side then return end
	local controlledSide=tostring(session.PlayerSides and session.PlayerSides[session.Player]or"Home")
	if side~=controlledSide then return end
	session.TutorialPassAttempted=false
	session.TutorialPassInFlight=nil
	session.TutorialPassLaunchedAt=nil
	session.TutorialPasser=nil
	session.TutorialIntendedReceiver=nil
	if session.GuidedTutorialFlow==true then
		self:_tutorialPrompt(session,"PASS COMPLETE","",1,1)
		if session.World and session.World.Ball then session.World.Ball:SetAttribute("VTRTutorialStage",0)end
		session.TutorialStage=0
		task.delay(.75,function()
			if self.Sessions[session.Player]==session and session.GuidedTutorialFlow==true and session.TutorialStage==0 then self:_guidedTutorialStage(session,3)end
		end)
		return
	end
	session.TutorialPasses=(tonumber(session.TutorialPasses)or 0)+1
	if session.TeamControl and session.TeamControl:GetActive(session.Player)~=receiver then self:_tutorialSetActive(session,receiver,"TutorialPassReceiver")end
	if session.TutorialPasses>=3 then
		self:_tutorialPrompt(session,"PASSING COMPLETE","",3,3)
		if session.World and session.World.Ball then session.World.Ball:SetAttribute("VTRTutorialStage",0)end
		self:_scheduleTutorialAdvance(session,2,3,1.6)
	else
		self:_tutorialUpdatePassTarget(session,receiver)
	end
end

function Service:_setTutorialDrillMode(session:any,active:boolean)
	session.Running=active
	session.Phase=active and "IN PLAY" or "TUTORIAL"
	if session.AI and session.AI.SetExternalPhase then session.AI:SetExternalPhase(active and "Tutorial" or nil)end
	if session.Goals and session.Goals.Unlock then session.Goals:Unlock()end
	broadcast(self.State,session,{Type="Phase",Phase=active and"IN PLAY"or"TUTORIAL"})
end

local TUTORIAL_STAGE_PHASES={[1]="Movement",[2]="Passing",[3]="Shooting",[4]="Defending",[5]="FullMatch"}
local TUTORIAL_PHASE_STAGES={Movement=1,Passing=2,Shooting=3,Defending=4,FullMatch=5}

function Service:_tutorialSessionCurrent(session:any,expectedStage:number?,attemptId:string?):boolean
	if not session or session.Ended or self.Sessions[session.Player]~=session or session.Player.Parent~=Players then return false end
	if expectedStage and session.TutorialStage~=expectedStage then return false end
	if attemptId and attemptId~=""and session.TutorialAttemptId~=attemptId then return false end
	if session.Setup and session.Setup.ClubFoundationTutorial==true and tostring(session.Setup.TutorialAttemptId or"")~=session.TutorialAttemptId then return false end
	return true
end

function Service:_advanceTutorialStage(session:any,expectedStage:number,nextStage:number):boolean
	if not self:_tutorialSessionCurrent(session,expectedStage,session.TutorialAttemptId)then return false end
	if session.Setup and session.Setup.ClubFoundationTutorial==true then
		local expectedPhase=TUTORIAL_STAGE_PHASES[expectedStage]
		local nextPhase=TUTORIAL_STAGE_PHASES[nextStage]
		if not expectedPhase or not nextPhase or session.TutorialPhase~=expectedPhase or not session.OnTutorialPhaseTransition then return false end
		local called,saved,message,state=pcall(session.OnTutorialPhaseTransition,session.TutorialAttemptId,session.TutorialPhaseRevision,expectedPhase,nextPhase)
		if not called or saved~=true then
			session.TutorialAdvancing=nil
			self:_tutorialPrompt(session,"PROGRESS SAVE FAILED — RETRYING "..string.upper(expectedPhase),"",0,0)
			self:_scheduleTutorialRestart(session,expectedStage,1.1)
			return false
		end
		session.TutorialPhase=nextPhase
		session.TutorialPhaseRevision=type(state)=="table"and tonumber(state.PhaseRevision)or session.TutorialPhaseRevision+1
		session.Setup.TutorialResumePhase=nextPhase
		session.Setup.TutorialPhaseRevision=session.TutorialPhaseRevision
		self:_track(session,session.Player,"tutorial_phase_checkpointed",{phase=nextPhase,phaseRevision=session.TutorialPhaseRevision,message=tostring(message or"")})
	end
	session.TutorialAdvancing=nil
	self:_restartWorldCupTutorialStage(session,nextStage)
	return true
end

function Service:_scheduleTutorialAdvance(session:any,expectedStage:number,nextStage:number,seconds:number)
	if session.TutorialAdvancing==true then return end
	session.TutorialAdvancing=true
	local attemptId=session.TutorialAttemptId
	task.delay(seconds,function()
		if self:_tutorialSessionCurrent(session,expectedStage,attemptId)then self:_advanceTutorialStage(session,expectedStage,nextStage)end
	end)
end

function Service:_scheduleTutorialRestart(session:any,expectedStage:number,seconds:number)
	local attemptId=session.TutorialAttemptId
	task.delay(seconds,function()
		if self:_tutorialSessionCurrent(session,expectedStage,attemptId)then self:_restartWorldCupTutorialStage(session,expectedStage)end
	end)
end

function Service:StartTutorialPhase(session:any,phase:string):boolean
	local stage=TUTORIAL_PHASE_STAGES[phase]
	if not stage or stage>=5 or not self:_tutorialSessionCurrent(session,nil,session.TutorialAttemptId)then return false end
	session.TutorialPhase=phase
	self:_restartWorldCupTutorialStage(session,stage)
	return true
end

function Service:_ensureTutorialPenaltyCheckpoint(session:any):boolean
	if not session.Setup or session.Setup.ClubFoundationTutorial~=true then return true end
	if session.TutorialPhase=="PenaltyShootout"then return true end
	if session.TutorialPhase~="FullMatch"or not session.OnTutorialPhaseTransition or not self:_tutorialSessionCurrent(session,nil,session.TutorialAttemptId)then return false end
	local called,saved,message,state=pcall(session.OnTutorialPhaseTransition,session.TutorialAttemptId,session.TutorialPhaseRevision,"FullMatch","PenaltyShootout")
	if not called or saved~=true then
		self.State:FireClient(session.Player,{Type="Info",Message="PENALTY CHECKPOINT COULD NOT BE SAVED. REJOIN TO RETRY.",Important=true})
		return false
	end
	session.TutorialPhase="PenaltyShootout"
	session.TutorialPhaseRevision=type(state)=="table"and tonumber(state.PhaseRevision)or session.TutorialPhaseRevision+1
	session.Setup.TutorialResumePhase="PenaltyShootout"
	session.Setup.TutorialPhaseRevision=session.TutorialPhaseRevision
	self:_track(session,session.Player,"tutorial_phase_checkpointed",{phase="PenaltyShootout",phaseRevision=session.TutorialPhaseRevision,message=tostring(message or"")})
	return true
end

function Service:_guidedTutorialStage(session:any,stage:number)
	if not session or session.Ended or session.GuidedTutorialFlow~=true then return end
	if session.BallService and session.BallService.SetFoulPolicy then
		if session.TutorialFoulPolicySaved~=true then session.TutorialPreviousFoulPolicy=session.BallService.FoulPolicy;session.TutorialFoulPolicySaved=true end
		session.BallService:SetFoulPolicy({Disabled=true})
	end
	local now=os.clock()
	local previous=tonumber(session.TutorialStage)or 0
	if previous>0 and session.TutorialStageStartedAt then
		self:_track(session,session.Player,"playability_tutorial_stage_duration",{tutorialStage=previous,stageDuration=now-session.TutorialStageStartedAt})
	end
	session.TutorialStage=stage
	if session.World and session.World.Ball then session.World.Ball:SetAttribute("VTRTutorialStage",stage)end
	session.TutorialStageStartedAt=now
	session.TutorialHelpLevel=0
	session.TutorialPassAttempted=false
	session.TutorialPasser=nil
	session.TutorialShotTaken=false
	session.TutorialSwitched=stage==4 and defenseStops>0
	session.TutorialTackleAttempts=0
	session.TutorialSoftRetryAt=nil
	session.TutorialAdvanceAt=nil
	self:_track(session,session.Player,"playability_tutorial_stage_entered",{tutorialStage=stage})
	for _,model in session.Models or{}do
		model:SetAttribute("VTRTutorialPressing",nil)
		model:SetAttribute("VTRTutorialFrozen",nil)
		model:SetAttribute("VTRTutorialShot",nil)
		model:SetAttribute("VTRCannotPossessBall",nil)
		model:SetAttribute("VTRPracticeShotSpeed",nil)
		model:SetAttribute("VTRPracticeShotLift",nil)
		model:SetAttribute("VTRForceIdle",nil)
		model:SetAttribute("VTRPracticeKeeperReaction",nil)
		model:SetAttribute("VTRPracticeKeeperDiveSpeed",nil)
		model:SetAttribute("VTRPracticeKeeperReach",nil)
		model:SetAttribute("VTRPracticeKeeperHandling",nil)
		model:SetAttribute("VTRPracticeKeeperSaveBias",nil)
		model:SetAttribute("VTRNoAutoPassUntil",os.clock()+999)
	end
	local home=session.Teams and session.Teams.Home or{}
	local away=session.Teams and session.Teams.Away or{}
	if stage==1 then
		session.TutorialAllowAI=false
		local active=session.Possession and session.Possession:GetOwner()or home[10]or home[9]or home[1]
		if not active or tostring(active:GetAttribute("VTRTeam")or"")~="Home"then active=home[10]or home[9]or home[1];self:_tutorialBallTo(session,active)end
		self:_tutorialSetActive(session,active,"TutorialMovement")
		local activeRoot=tutorialRoot(active)
		session.TutorialMovementStartPosition=activeRoot and activeRoot.Position or nil
		session.TutorialMovementInputStartedAt=nil
		session.TutorialMovementInputActiveUntil=nil
		local attackSign=attackSignForSide(session,"Home")
		local direction=session.World.PitchCFrame:VectorToWorldSpace(Vector3.new(0,0,attackSign))
		local target=activeRoot and activeRoot.Position+flatUnit(direction,Vector3.zAxis)*20+session.World.PitchCFrame.RightVector*8 or session.World.PitchCFrame.Position
		session.TutorialMovementLaneTarget=target
		self:_tutorialPrompt(session,"MOVE INTO SPACE","Move",0,1,false,nil,nil,nil,target,0)
	elseif stage==2 then
		session.TutorialAllowAI=false
		local passer=session.Possession and session.Possession:GetOwner()or nil
		if not passer or tostring(passer:GetAttribute("VTRTeam")or"")~="Home"then passer=home[10]or home[9]or home[1];self:_tutorialBallTo(session,passer)end
		local passerRoot=tutorialRoot(passer)
		local receiver:Model?=nil
		local best=math.huge
		for _,candidate in home do
			local candidateRoot=tutorialRoot(candidate)
			if candidate~=passer and candidateRoot and tostring(candidate:GetAttribute("position")or"")~="GK"then
				local distance=passerRoot and(candidateRoot.Position-passerRoot.Position).Magnitude or math.huge
				if distance>=8 and distance<best then receiver=candidate;best=distance end
			end
		end
		session.TutorialPassTarget=receiver
		session.TutorialPasser=passer
		self:_tutorialSetActive(session,passer,"TutorialPassing")
		self:_tutorialPrompt(session,"PASS TO THE HIGHLIGHTED PLAYER","Pass",0,1,false,receiver,receiver and{receiver}or nil)
	elseif stage==3 then
		session.TutorialAllowAI=false
		local attacker=home[10]or home[9]or home[1]
		local keeper=getGoalkeeper(away)
		local goalSign=attackSignForSide(session,"Home")
		local goalCenter=tutorialPitchGoalPoint(session,goalSign,0,3.2,0)
		local shotStart=tutorialPitchGoalPoint(session,goalSign,0,3.2,72)
		local attackerRoot=tutorialRoot(attacker)
		if attackerRoot then attacker:PivotTo(CFrame.lookAt(shotStart,shotStart+flatUnit(goalCenter-shotStart,session.World.PitchCFrame.LookVector)));attackerRoot.Anchored=false;attackerRoot.AssemblyLinearVelocity=Vector3.zero;attackerRoot.AssemblyAngularVelocity=Vector3.zero end
		if attacker then attacker:SetAttribute("VTRTutorialShot",true);attacker:SetAttribute("VTRPracticeShotSpeed",.56);attacker:SetAttribute("VTRPracticeShotLift",.72);attacker:SetAttribute("VTRForceIdle",nil)end
		if keeper then local keeperScale=math.clamp(tonumber(DifficultyConfig.FirstMatch.CleanShotKeeperScale)or .68,.45,1);keeper:SetAttribute("VTRForceIdle",nil);keeper:SetAttribute("VTRNoAutoPassUntil",nil);keeper:SetAttribute("VTRPracticeKeeperReaction",keeperScale);keeper:SetAttribute("VTRPracticeKeeperDiveSpeed",keeperScale);keeper:SetAttribute("VTRPracticeKeeperReach",keeperScale);keeper:SetAttribute("VTRPracticeKeeperHandling",keeperScale);keeper:SetAttribute("VTRPracticeKeeperSaveBias",keeperScale);local keeperRoot=tutorialRoot(keeper);if keeperRoot then keeperRoot.Anchored=false end end
		self:_tutorialBallTo(session,attacker)
		session.TutorialShootingKeeper=keeper
		session.TutorialShootingGoalSign=goalSign
		self:_tutorialSetActive(session,attacker,"TutorialShooting")
		self:_tutorialPrompt(session,"HOLD SHOOT AND RELEASE","Shoot",0,1,false,nil,nil,goalSign)
	elseif stage==4 then
		session.TutorialAllowAI=true
		if session.AI and session.AI.SetExternalPhase then session.AI:SetExternalPhase(nil)end
		for _,model in session.Models or{}do model:SetAttribute("VTRForceIdle",nil);model:SetAttribute("VTRNoAutoPassUntil",nil)end
		local attacker=away[10]or away[9]or away[1]
		local defender=home[4]or home[5]or home[1]
		local support=home[5]or home[4]or home[2]
		local sign=attackSignForSide(session,"Away")
		local pitch=session.World.PitchCFrame
		local start=pitch:PointToWorldSpace(Vector3.new(0,3,-sign*38))
		local direction=flatUnit(pitch:VectorToWorldSpace(Vector3.new(0,0,sign)),pitch.LookVector)
		local attackerRoot=tutorialRoot(attacker)
		if attackerRoot then attacker:PivotTo(CFrame.lookAt(start,start+direction));attackerRoot.Anchored=false;attackerRoot.AssemblyLinearVelocity=Vector3.zero end
		local defenderRoot=tutorialRoot(defender);if defenderRoot then defender:PivotTo(CFrame.lookAt(start-direction*24-pitch.RightVector*22,start));defenderRoot.Anchored=false end
		local supportRoot=tutorialRoot(support);if supportRoot then support:PivotTo(CFrame.lookAt(start+direction*18+pitch.RightVector*8,start));supportRoot.Anchored=false end
		if attacker then attacker:SetAttribute("VTRNoAutoPassUntil",os.clock()+2.2);attacker:SetAttribute("VTRAISprintRequested",true)end
		self:_tutorialBallTo(session,attacker)
		session.TutorialDefenseInitialOwner=attacker
		self:_tutorialSetActive(session,defender,"TutorialDefending")
		self:_tutorialPrompt(session,"SWITCH TO THE NEAREST DEFENDER","Switch",0,1,false,support,support and{support}or nil)
	end
end

function Service:_retiredGuidedWorldCupMatch(session:any)
	if not session or session.Ended or session.GuidedTutorialFlow==true then return end
	session.GuidedTutorialFlow=true
	session.WorldCupTutorial=true
	session.PrematchSkipped=true
	session.TutorialStage=0
	session.TutorialStartedAt=os.clock()
	session.TutorialAllowAI=false
	session.World.HomeScore.Value=0
	session.World.AwayScore.Value=0
	if session.World and session.World.Ball then session.World.Ball:SetAttribute("VTRTutorialPhysics",nil)end
	if session.SetPieces then session.SetPieces.OnboardingNoAutoKickoff=true end
	local starter=session.Teams and(session.Teams.Home[10]or session.Teams.Home[9]or session.Teams.Home[1])or nil
	self:_startSetPiece(session,"Kickoff","Home",session.World.PitchCFrame.Position,starter)
	task.spawn(function()
		local deadline=os.clock()+6
		while self.Sessions[session.Player]==session and not session.Ended and not session.Running and os.clock()<deadline do task.wait(.05)end
		if self.Sessions[session.Player]==session and not session.Ended then self:_guidedTutorialStage(session,1)end
	end)
end

function Service:_completeGuidedWorldCupMatch(session:any)
	if not session or session.Ended or session.GuidedTutorialFlow~=true then return end
	local now=os.clock()
	if session.TutorialStageStartedAt then self:_track(session,session.Player,"playability_tutorial_stage_duration",{tutorialStage=tonumber(session.TutorialStage)or 0,stageDuration=now-session.TutorialStageStartedAt})end
	self:_track(session,session.Player,"playability_tutorial_complete",{stageDuration=now-(tonumber(session.TutorialStartedAt)or now)})
	if session.TutorialFoulPolicySaved==true and session.BallService and session.BallService.SetFoulPolicy then
		session.BallService:SetFoulPolicy(session.TutorialPreviousFoulPolicy)
	end
	session.TutorialPreviousFoulPolicy=nil
	session.TutorialFoulPolicySaved=nil
	if session.World and session.World.Ball then session.World.Ball:SetAttribute("VTRTutorialStage",nil)end
	if session.AI and session.AI.BeginFirstMatchRestoration then session.AI:BeginFirstMatchRestoration()end
	session.GuidedTutorialFlow=false
	session.WorldCupTutorial=false
	session.WorldCupOnboarding=false
	session.TutorialStage=nil
	session.TutorialAllowAI=false
	session.TutorialPassTarget=nil
	session.TutorialShootingKeeper=nil
	session.TutorialDefenseInitialOwner=nil
	if type(session.Setup)=="table"then session.Setup.WorldCupTutorial=false;session.Setup.WorldCupOnboarding=false end
	local startingHome=tonumber(session.Setup and session.Setup.StartingHomeScore)
	local startingAway=tonumber(session.Setup and session.Setup.StartingAwayScore)
	if startingHome~=nil then session.World.HomeScore.Value=math.max(0,math.floor(startingHome))end
	if startingAway~=nil then session.World.AwayScore.Value=math.max(0,math.floor(startingAway))end
	local startingGameSeconds=tonumber(session.Setup and session.Setup.StartingGameSeconds)
	if startingGameSeconds and session.Clock then
		if startingGameSeconds>=2700 then session.Clock:StartSecondHalf()end
		local base=startingGameSeconds>=2700 and 2700 or 0
		session.Clock.HalfElapsed=math.max(0,(startingGameSeconds-base)/session.Clock:GetRate())
	end
	if session.OnGuidedTutorialCompleted then session.OnGuidedTutorialCompleted(session)end
	if session.World and session.World.Ball then session.World.Ball:SetAttribute("VTRWorldCupFirstPassPending",nil);session.World.Ball:SetAttribute("VTRTutorialPhysics",nil)end
	session.OffsideDisabled=false
	if session.BallService and session.Offside then session.BallService:SetOffsideService(session.Offside)end
	if session.SetPieces then session.SetPieces.OnboardingNoAutoKickoff=false end
	if session.AI and session.AI.SetExternalPhase then session.AI:SetExternalPhase(nil)end
	for _,model in session.Models or{}do
		model:SetAttribute("VTRNoAutoPassUntil",nil)
		model:SetAttribute("VTRTutorialFrozen",nil)
		model:SetAttribute("VTRTutorialPressing",nil)
		model:SetAttribute("VTRTutorialShot",nil)
		model:SetAttribute("VTRCannotPossessBall",nil)
		model:SetAttribute("VTRPracticeShotSpeed",nil)
		model:SetAttribute("VTRPracticeShotLift",nil)
		model:SetAttribute("VTRForceIdle",nil)
		model:SetAttribute("VTRPracticeKeeperReaction",nil)
		model:SetAttribute("VTRPracticeKeeperDiveSpeed",nil)
		model:SetAttribute("VTRPracticeKeeperReach",nil)
		model:SetAttribute("VTRPracticeKeeperHandling",nil)
		model:SetAttribute("VTRPracticeKeeperSaveBias",nil)
	end
	self:_tutorialPrompt(session,"","",0,0)
	self:_startSetPiece(session,"Kickoff","Home",session.World.PitchCFrame.Position)
end

function Service:_handleGuidedWorldCupAction(session:any,player:Player,payload:any):boolean
	local stage=tonumber(session.TutorialStage)or 0
	if payload.Type=="TutorialReady"then return true end
	if stage==1 and payload.Type=="Move"then
		local direction=typeof(payload.Direction)=="Vector3"and payload.Direction or Vector3.zero
		if direction.Magnitude>.12 then session.TutorialMovementInputStartedAt=session.TutorialMovementInputStartedAt or os.clock();session.TutorialMovementInputActiveUntil=os.clock()+.16 end
	elseif stage==2 and payload.Type=="Pass"then
		if payload.TutorialPassReleased~=true then return false end
		session.TutorialPassAttempted=true
		session.TutorialPassAttemptedAt=os.clock()
		session.TutorialPasser=typeof(payload.TutorialPasserModel)=="Instance"and payload.TutorialPasserModel:IsA("Model")and payload.TutorialPasserModel or session.TeamControl and session.TeamControl:GetActive(player)or session.TutorialPasser
		local receiver=session.BallService and session.BallService.ExpectedReceiver or typeof(payload.TargetModel)=="Instance"and payload.TargetModel:IsA("Model")and payload.TargetModel or session.TutorialPassTarget
		if receiver and receiver.Parent and tostring(receiver:GetAttribute("VTRTeam")or"")==tostring(session.TutorialPasser and session.TutorialPasser:GetAttribute("VTRTeam")or"Home")then
			session.TutorialPassTarget=receiver
			local reception=session.TeamControl and session.TeamControl.Reception or nil
			if reception and reception.ManualSwitchToReceiver then reception:ManualSwitchToReceiver(player,receiver)end
			self:_tutorialSetActive(session,receiver,"TutorialPassReceiver")
		end
		elseif stage==3 and payload.Type=="Shot"then
			local keeper=session.TutorialShootingKeeper
			local keeperRoot=tutorialRoot(keeper)
			local keeperBusy=keeper and(keeper:GetAttribute("VTRGoalkeeperSaving")==true or keeper:GetAttribute("VTRGoalkeeperHolding")==true or keeper:GetAttribute("VTRKeeperDiveAnimationLocked")==true)
			if keeperRoot and session.World and not keeperBusy then
				local localKeeper=session.World.PitchCFrame:PointToObjectSpace(keeperRoot.Position)
				if localKeeper.Y<0 or localKeeper.Y>18 then placeTutorialGoalkeeper(session,keeper,tonumber(session.TutorialShootingGoalSign)or attackSignForSide(session,"Home"),"PreShotRecovery")end
			end
			session.TutorialShotTaken=true
		session.TutorialAdvanceAt=os.clock()+1.1
	elseif stage==4 and payload.Type=="Switch"then
		session.TutorialSwitched=true
		self:_tutorialPrompt(session,"TACKLE WHEN CLOSE","Tackle",0,1)
	elseif stage==4 and payload.Type=="Tackle"then
		session.TutorialTackleAttempts=(tonumber(session.TutorialTackleAttempts)or 0)+1
		if session.TutorialTackleAttempts>=2 then session.TutorialAdvanceAt=os.clock()+.4 end
	end
	return false
end

function Service:_stepGuidedWorldCupMatch(session:any,dt:number)
	local stage=tonumber(session.TutorialStage)or 0
	local now=os.clock()
	local elapsed=now-(tonumber(session.TutorialStageStartedAt)or now)
	if stage==1 then
		local active=session.TeamControl and session.TeamControl:GetActive(session.Player)or nil
		local activeRoot=tutorialRoot(active)
		local start=session.TutorialMovementStartPosition
		local moved=activeRoot and typeof(start)=="Vector3"and Vector3.new(activeRoot.Position.X-start.X,0,activeRoot.Position.Z-start.Z).Magnitude>=5
		local inputHeld=session.TutorialMovementInputStartedAt and now-session.TutorialMovementInputStartedAt>=.6 and(tonumber(session.TutorialMovementInputActiveUntil)or 0)>=now
		if moved or inputHeld or elapsed>=12 then
			self:_tutorialPrompt(session,"MOVEMENT COMPLETE","",1,1)
			task.delay(.75,function()if self.Sessions[session.Player]==session and session.GuidedTutorialFlow==true and session.TutorialStage==1 then self:_guidedTutorialStage(session,2)end end)
			session.TutorialStage=0
		elseif elapsed>=8 and session.TutorialHelpLevel<2 then
			session.TutorialHelpLevel=2;self:_track(session,session.Player,"playability_tutorial_assistance",{tutorialStage=1,helpLevel=2});self:_tutorialPrompt(session,"MOVE INTO SPACE","Move",0,1,false,nil,nil,nil,session.TutorialMovementLaneTarget,2)
		elseif elapsed>=4 and session.TutorialHelpLevel<1 then
			session.TutorialHelpLevel=1;self:_track(session,session.Player,"playability_tutorial_assistance",{tutorialStage=1,helpLevel=1});self:_tutorialPrompt(session,"MOVE INTO SPACE","Move",0,1,false,nil,nil,nil,session.TutorialMovementLaneTarget,1)
		end
	elseif stage==2 then
		local owner=session.Possession and session.Possession:GetOwner()or nil
		local completed=session.Stats and session.Stats.LastCompletedPass or nil
		local completedAt=completed and tonumber(completed.At)or 0
		local connected=session.TutorialPassAttempted and completed and completedAt>=(tonumber(session.TutorialPassAttemptedAt)or math.huge)and completed.Passer==session.TutorialPasser and tostring(completed.Team or"")=="Home"
		if connected or session.TutorialPassAttempted and owner and owner~=session.TutorialPasser and tostring(owner:GetAttribute("VTRTeam")or"")=="Home"then
			self:_tutorialPrompt(session,"PASS COMPLETE","",1,1)
			task.delay(.75,function()if self.Sessions[session.Player]==session and session.GuidedTutorialFlow==true and session.TutorialStage==2 then self:_guidedTutorialStage(session,3)end end)
			session.TutorialStage=0
		elseif owner and tostring(owner:GetAttribute("VTRTeam")or"")=="Away"then
			session.TutorialSoftRetryAt=session.TutorialSoftRetryAt or now+.7
			if now>=session.TutorialSoftRetryAt then
				local home=session.Teams.Home;local passer=home[10]or home[9]or home[1];self:_tutorialBallTo(session,passer);self:_tutorialSetActive(session,passer,"TutorialPassing");session.TutorialPasser=passer;session.TutorialPassAttempted=false;session.TutorialSoftRetryAt=nil;self:_track(session,session.Player,"playability_tutorial_soft_retry",{tutorialStage=2});self:_tutorialPrompt(session,"PASS TO THE HIGHLIGHTED PLAYER","Pass",0,1,false,session.TutorialPassTarget,session.TutorialPassTarget and{session.TutorialPassTarget}or nil)
			end
		elseif elapsed>=18 then
			self:_guidedTutorialStage(session,3)
		end
	elseif stage==3 then
		if session.TutorialShotTaken and session.Running and now>=(tonumber(session.TutorialAdvanceAt)or math.huge)then
			self:_tutorialPrompt(session,"SHOOTING COMPLETE","",1,1)
			task.delay(.75,function()if self.Sessions[session.Player]==session and session.GuidedTutorialFlow==true and session.TutorialStage==3 and session.Running then self:_guidedTutorialStage(session,4)end end)
			session.TutorialAdvanceAt=math.huge
		elseif elapsed>=25 and session.Running then
			self:_guidedTutorialStage(session,4)
		end
	elseif stage==4 then
		local owner=session.Possession and session.Possession:GetOwner()or nil
		local won=owner and tostring(owner:GetAttribute("VTRTeam")or"")=="Home"
		if won or now>=(tonumber(session.TutorialAdvanceAt)or math.huge)or elapsed>=25 then
			self:_tutorialPrompt(session,"DEFENDING COMPLETE","",1,1)
			session.TutorialStage=0
			task.delay(.9,function()if self.Sessions[session.Player]==session and session.GuidedTutorialFlow==true then self:_completeGuidedWorldCupMatch(session)end end)
		end
	end
end

function Service:_startWorldCupTutorial(session:any)
	session.GuidedTutorialFlow=false
	local phase=tostring(session.Setup and session.Setup.TutorialResumePhase or"Movement")
	if not self:StartTutorialPhase(session,phase)then
		session.TutorialPhase="Movement"
		self:_restartWorldCupTutorialStage(session,1)
	end
end

function Service:_restartWorldCupTutorialStage(session:any,stage:number)
	if not session or session.Ended then return end
	if session.BallService and session.BallService.SetFoulPolicy then
		if session.TutorialFoulPolicySaved~=true then session.TutorialPreviousFoulPolicy=session.BallService.FoulPolicy;session.TutorialFoulPolicySaved=true end
		session.BallService:SetFoulPolicy({Disabled=true})
	end
	if session.Goalkeepers and session.Goalkeepers.Reset then session.Goalkeepers:Reset()end
	local shootingGoals=stage==3 and math.clamp(math.floor(tonumber(session.TutorialShootingGoals)or 0),0,3)or 0
	local defenseStops=stage==4 and math.clamp(math.floor(tonumber(session.TutorialStops)or 0),0,2)or 0
	local defenseStep=stage==4 and math.clamp(math.floor(tonumber(session.TutorialDefenseStep)or 1),1,3)or 1
	session.TutorialStage=stage
	if session.World and session.World.Ball then session.World.Ball:SetAttribute("VTRTutorialStage",stage)end
	session.TutorialPasses=0
	session.TutorialStops=defenseStops
	session.TutorialShootingGoals=shootingGoals
	session.TutorialShotTaken=false
	session.TutorialFocusAsked=false
	session.TutorialSwitched=stage==4 and defenseStep>=2
	session.TutorialTackled=false
	session.TutorialAllowAI=false
	session.TutorialRestarting=false
	session.TutorialReady=stage~=2
	session.TutorialStageModels=nil
	session.TutorialDefender=nil
	session.TutorialMovementStartPosition=nil
	session.TutorialMovementStartedAt=nil
	session.TutorialMovementInputStartedAt=nil
	session.TutorialMovementInputActiveUntil=nil
	session.TutorialMovementCompleted=nil
	session.TutorialMovementHelpLevel=0
	session.TutorialMovementLaneTarget=nil
	session.TutorialMovementPoints=nil
	session.TutorialMovementPointIndex=nil
	session.TutorialMovementSprintPrompted=nil
	session.TutorialMovementSprintSeen=nil
	session.TutorialShootingRestarting=nil
	session.TutorialShotStartedAt=nil
	session.TutorialShotResolvedAt=nil
	session.TutorialDefenseAttackers=nil
	session.TutorialDefenseDefenders=nil
	session.TutorialDefenseGoalSign=nil
	session.TutorialDefenseShotAt=nil
	session.TutorialDefenseShotStartedAt=nil
	session.TutorialDefenseNextAttackAt=nil
	session.TutorialDefenseStopCooldownUntil=nil
	session.TutorialDefenseTackleAttemptAt=nil
	session.TutorialDefenseLastAwayOwner=nil
	session.TutorialDefensePossessionWonAt=nil
	session.TutorialDefensePossessionOwner=nil
	session.TutorialDefensePendingSuccessfulTackle=nil
	session.TutorialDefensePassTarget=nil
	session.TutorialDefensePassStartedAt=nil
	session.TutorialDefensePassesThisAttack=0
	session.TutorialDefenseNextPassAt=nil
	session.TutorialDefenseAttackStartedAt=nil
	if stage==4 then session.TutorialDefenseStep=defenseStep else session.TutorialDefenseStep=nil end
	session.TutorialAdvancing=nil
	session.TutorialIntendedReceiver=nil
	session.TutorialPassInFlight=nil
	session.TutorialPasser=nil
	session.TutorialPassDefenderReleased=nil
	session.TutorialPassPromptOwner=nil
	session.TutorialPassPromptTarget=nil
	session.TutorialPassPromptCount=nil
	session.TutorialPassStations=nil
	session.TutorialPassDefenderTackleAt=nil
	local tutorialKeepers={}
	if session.TutorialShootingClone then table.insert(tutorialKeepers,session.TutorialShootingClone)end
	if session.World and session.World.Folder then
		for _,candidate in session.World.Folder:GetDescendants()do
			if candidate:IsA("Model")and(candidate:GetAttribute("VTRTutorialKeeper")==true or candidate.Name=="TutorialShootingGoalkeeper")and not table.find(tutorialKeepers,candidate)then table.insert(tutorialKeepers,candidate)end
		end
	end
	for _,tutorialKeeper in tutorialKeepers do
		if type(session.Models)=="table"then
			for index=#session.Models,1,-1 do if session.Models[index]==tutorialKeeper then table.remove(session.Models,index)end end
		end
		if session.Teams then
			for _,side in{"Home","Away"}do
				local team=session.Teams[side]
				if type(team)=="table"then
					for index=#team,1,-1 do if team[index]==tutorialKeeper then table.remove(team,index)end end
				end
			end
		end
		if session.Animations and session.Animations.Unregister then session.Animations:Unregister(tutorialKeeper)end
		clearTutorialKeeperAttributes(tutorialKeeper)
		if tutorialKeeper.Parent then tutorialKeeper:Destroy()end
	end
	session.TutorialShootingClone=nil
	session.TutorialShootingKeeper=nil
	session.TutorialShootingKeeperHome=nil
	session.TutorialDefenseKeeper=nil
	session.WorldCupFirstPassPending=false
	session.WorldCupFirstPassPasser=nil
	if session.World and session.World.Ball then session.World.Ball:SetAttribute("VTRWorldCupFirstPassPending",nil)end
	local home=session.Teams and session.Teams.Home or{}
	local away=session.Teams and session.Teams.Away or{}
	for _,model in session.Models or{}do
		setTutorialModelVisible(model,false)
		model:SetAttribute("VTRNoAutoPassUntil",os.clock()+999)
		model:SetAttribute("VTRTutorialFrozen",nil)
		model:SetAttribute("VTRTutorialPressing",nil)
		model:SetAttribute("VTRTutorialShot",nil)
		model:SetAttribute("VTRCannotPossessBall",nil)
		model:SetAttribute("VTRPracticeShotSpeed",nil)
		model:SetAttribute("VTRPracticeShotLift",nil)
		model:SetAttribute("VTRSprinting",false)
		local humanoid=model:FindFirstChildOfClass("Humanoid")
		if humanoid then humanoid:Move(Vector3.zero,false)end
		local root=tutorialRoot(model)
		if root then
			local park=(session.World and session.World.PitchCFrame or CFrame.new())*CFrame.new(0,-70,0)
			model:PivotTo(park)
			root.AssemblyLinearVelocity=Vector3.zero
			root.AssemblyAngularVelocity=Vector3.zero
			root.Anchored=true
			if session.LastPositions then session.LastPositions[model]=root.Position end
		end
	end
	if stage==1 then
		local attacker=home[10]or home[9]or home[1]
		local attackSign=1
		local pointLocals={
			Vector3.new(0,3,-42),
			Vector3.new(-24,3,-8),
			Vector3.new(-4,3,30),
			Vector3.new(28,3,66),
			Vector3.new(4,3,108),
		}
		self:_tutorialPivot(session,attacker,Vector3.new(0,3,-74),attackSign)
		local root=tutorialRoot(attacker)
		session.TutorialMovementStartPosition=root and root.Position or nil
		session.TutorialMovementStartedAt=os.clock()
		session.TutorialMovementPoints={}
		if session.World then
			for _,localPoint in pointLocals do
				table.insert(session.TutorialMovementPoints,tutorialWorldPoint(session,localPoint))
			end
		end
		session.TutorialMovementPointIndex=1
		session.TutorialMovementLaneTarget=session.TutorialMovementPoints and session.TutorialMovementPoints[1]or nil
		session.TutorialStageModels={attacker}
		self:_tutorialSetActive(session,attacker,"TutorialMovement")
		self:_tutorialBallTo(session,attacker)
		self:_tutorialPrompt(session,"MOVE INTO SPACE","Move",0,5,false,nil,nil,nil,session.TutorialMovementLaneTarget,0,session.TutorialMovementPoints,1)
	elseif stage==2 then
		local a,b,c=home[6]or home[1],home[8]or home[2]or home[1],home[10]or home[3]or home[1]
		local defender=away[5]or away[4]or away[1]
		self:_tutorialPivot(session,a,Vector3.new(0,3,-62),1)
		self:_tutorialPivot(session,b,Vector3.new(-54,3,34),1)
		self:_tutorialPivot(session,c,Vector3.new(54,3,34),1)
		self:_tutorialPivot(session,defender,Vector3.new(0,3,0),-1)
		local defenderRoot=tutorialRoot(defender)
		if defenderRoot then defenderRoot.Anchored=true end
		if defender then
			defender:SetAttribute("aiControlled",false)
			defender:SetAttribute("controlledByUser",false)
			defender:SetAttribute("VTRCannotPossessBall",nil)
			defender:SetAttribute("StandingTackle",99)
			defender:SetAttribute("DEF",99)
			defender:SetAttribute("Strength",99)
			local defenderHumanoid=defender:FindFirstChildOfClass("Humanoid")
			if defenderHumanoid then defenderHumanoid.AutoRotate=true end
		end
		session.TutorialStageModels={a,b,c,defender}
		session.TutorialPassTargets={a,b,c}
		for _,passer in{a,b,c}do
			if passer then
				passer:SetAttribute("aiControlled",false)
				passer:SetAttribute("controlledByUser",false)
				local passerHumanoid=passer:FindFirstChildOfClass("Humanoid")
				if passerHumanoid then passerHumanoid.AutoRotate=true end
			end
		end
		session.TutorialDefender=defender
		session.WorldCupFirstPassPending=true
		session.WorldCupFirstPassPasser=a
		if session.World and session.World.Ball then session.World.Ball:SetAttribute("VTRWorldCupFirstPassPending",true)end
		self:_tutorialSetActive(session,a,"TutorialPassing")
		self:_tutorialBallTo(session,a)
		session.TutorialPassTarget=b
		self:_tutorialPrompt(session,"PASS TO THE HIGHLIGHTED PLAYER","Pass",0,3,true,b,{b,c})
	elseif stage==3 then
		local attacker=home[9]or home[10]or home[1]
		local goalSign=attackSignForSide(session,"Home")
		local sourceKeeper=getGoalkeeper(away)or away[1]
		local keeper=cloneTutorialGoalkeeper(sourceKeeper,session.World and session.World.Folder or workspace,"Away")or createTutorialGoalkeeper(session.World and session.World.Folder or workspace,"Away")
		placeTutorialGoalkeeper(session,keeper,goalSign,"Stage3Clone")
		if attacker and session.World then
			local rectangle,goalBase,inward=tutorialGoalLayout(session,goalSign)
			local goalCenter=GoalModelResolver.Point(rectangle,(rectangle.Left+rectangle.RightBound)*.5,3.2)
			local shotStart=tutorialPitchHeight(session.World,goalBase+inward*150,3.2)
			placeTutorialActorWorld(session,attacker,shotStart,goalCenter)
		end
		if attacker then
			attacker:SetAttribute("VTRTutorialShot",nil)
			attacker:SetAttribute("VTRPracticeShotSpeed",nil)
			attacker:SetAttribute("VTRPracticeShotLift",nil)
		end
		if keeper and session.World then
			setTutorialModelVisible(keeper,true)
			session.TutorialShootingClone=keeper
			session.TutorialShootingKeeper=keeper
			if session.Teams and type(session.Teams.Away)=="table"and not table.find(session.Teams.Away,keeper)then table.insert(session.Teams.Away,1,keeper)end
			keeper:SetAttribute("position","GK")
			keeper:SetAttribute("IsGoalkeeper",true)
			keeper:SetAttribute("Goalkeeper",true)
			keeper:SetAttribute("VTRGoalkeeper",true)
			keeper:SetAttribute("VTRTutorialKeeper",true)
			keeper:SetAttribute("VTRParked",nil)
			keeper:SetAttribute("VTRCinematicParked",nil)
			keeper:SetAttribute("aiControlled",false)
			keeper:SetAttribute("controlledByUser",false)
			keeper:SetAttribute("VTRTutorialFrozen",nil)
			keeper:SetAttribute("AIAssignment","GoalkeeperPosition")
			keeper:SetAttribute("VTRGoalkeeperState","Ready")
			for _,descendant in keeper:GetDescendants()do
				if descendant:IsA("BasePart")then
					descendant.LocalTransparencyModifier=0
					if descendant.Name~="HumanoidRootPart"then descendant.Transparency=0 else descendant.Transparency=1 end
					descendant.CanCollide=descendant.Name~="HumanoidRootPart"
					descendant.CanTouch=true
				end
			end
			if type(session.Models)=="table"and not table.find(session.Models,keeper)then table.insert(session.Models,keeper)end
			if session.Animations and session.Animations.Register then session.Animations:Register(keeper)end
			BallCollisionService.ApplyPlayers({keeper})
			placeTutorialGoalkeeper(session,keeper,goalSign,"Stage3Ready")
			keeper:SetAttribute("aiControlled",true)
		end
		session.TutorialShootingGoalSign=goalSign
		if session.World and session.World.Ball then session.World.Ball:SetAttribute("VTRTutorialPhysics",nil)end
		session.TutorialStageModels={attacker,keeper}
		self:_tutorialSetActive(session,attacker,"TutorialShooting")
		self:_tutorialBallTo(session,attacker)
		self:_tutorialPrompt(session,"SCORE 3 GOALS","Shoot",shootingGoals,3,false,nil,nil,goalSign)
	elseif stage==4 then
		if session.BallService and session.BallService.SetFoulPolicy then
			if session.TutorialFoulPolicySaved~=true then
				session.TutorialPreviousFoulPolicy=session.BallService.FoulPolicy
				session.TutorialFoulPolicySaved=true
			end
			session.BallService:SetFoulPolicy({Disabled=true})
		end
		local goalSign=attackSignForSide(session,"Away")
		local rectangle,goalBase,inward=tutorialGoalLayout(session,goalSign)
		local lateral=flatUnit(rectangle.Right,session.World.PitchCFrame.RightVector)
		local function position(x:number,distance:number):Vector3 return tutorialPitchHeight(session.World,goalBase+inward*distance+lateral*x,3)end
		local d1,d2=home[4]or home[1],home[5]or home[2]
		local a1,a2,a3=away[9]or away[1],away[10]or away[2],away[11]or away[3]
		local sourceKeeper=getGoalkeeper(home)or home[1]
		local keeper=cloneTutorialGoalkeeper(sourceKeeper,session.World and session.World.Folder or workspace,"Home")or createTutorialGoalkeeper(session.World and session.World.Folder or workspace,"Home")
		placeTutorialGoalkeeper(session,keeper,goalSign,"Stage4Clone")
		placeTutorialActorWorld(session,d1,position(-8,150),goalBase)
		placeTutorialActorWorld(session,d2,position(10,142),goalBase)
		placeTutorialActorWorld(session,a1,position(-14,205),goalBase)
		placeTutorialActorWorld(session,a2,position(10,212),goalBase)
		placeTutorialActorWorld(session,a3,position(0,230),goalBase)
		session.TutorialDefenseAttackers={a1,a2,a3}
		session.TutorialDefenseDefenders={d1,d2}
		session.TutorialDefenseGoalSign=goalSign
		session.TutorialDefenseKeeper=keeper
		session.TutorialShootingClone=keeper
		if keeper then
			setTutorialModelVisible(keeper,true)
			if session.Teams and type(session.Teams.Home)=="table"and not table.find(session.Teams.Home,keeper)then table.insert(session.Teams.Home,1,keeper)end
			keeper:SetAttribute("VTRTutorialFrozen",nil)
			keeper:SetAttribute("aiControlled",false)
			keeper:SetAttribute("controlledByUser",false)
			keeper:SetAttribute("AIAssignment","GoalkeeperPosition")
			for _,descendant in keeper:GetDescendants()do
				if descendant:IsA("BasePart")then
					descendant.LocalTransparencyModifier=0
					if descendant.Name~="HumanoidRootPart"then descendant.Transparency=0 end
					descendant.CanTouch=true
				end
			end
			if type(session.Models)=="table"and not table.find(session.Models,keeper)then table.insert(session.Models,keeper)end
			if session.Animations and session.Animations.Register then session.Animations:Register(keeper)end
			BallCollisionService.ApplyPlayers({keeper})
			placeTutorialGoalkeeper(session,keeper,goalSign,"Stage4Ready")
			keeper:SetAttribute("aiControlled",true)
		end
		for _,attacker in{a1,a2,a3}do
			if attacker then
				attacker:SetAttribute("aiControlled",true)
				attacker:SetAttribute("controlledByUser",false)
				attacker:SetAttribute("VTRNoAutoPassUntil",nil)
				attacker:SetAttribute("VTRSprinting",false)
			end
		end
		if d2 then
			d2:SetAttribute("aiControlled",true)
			d2:SetAttribute("controlledByUser",false)
		end
		self:_tutorialSetActive(session,d1,"TutorialDefending")
		self:_tutorialBallTo(session,a1)
		session.TutorialDefenseLastAwayOwner=a1
		if defenseStep>=2 then
			session.TutorialAllowAI=true
			session.TutorialDefenseAttackStartedAt=os.clock()
			if defenseStep>=3 or defenseStops>0 then
				session.TutorialDefenseNextPassAt=os.clock()+.8
				self:_tutorialPrompt(session,"DEFEND THE PASSING ATTACK","Tackle",defenseStops,2)
			else
				self:_tutorialPrompt(session,"DEFEND THE 1 V 1","Tackle",0,2)
			end
		else
			session.TutorialAllowAI=false
			self:_tutorialPrompt(session,"SWITCH PLAYER","Switch",0,2)
		end
	elseif stage==5 then
		self:_setTutorialDrillMode(session,false)
		self:_completeWorldCupTutorial(session)
	end
	if stage<5 and session.Goals and session.Goals.Unlock then session.Goals:Unlock()end
end

function Service:_restoreTutorialFullMatchFormation(session:any,restartTeam:string?)
	if not session or session.Ended or not session.Teams or not session.Formation or not session.World then return false end
	local half=session.Clock and session.Clock:Payload().Half or 1
	local restart=restartTeam=="Away"and"Away"or"Home"
	KickoffPositionService.Position(session.Teams,session.Formation,session.World.PitchCFrame,restart,half)
	for _,side in{"Home","Away"}do
		for _,model in session.Teams[side]or{}do
			setTutorialModelVisible(model,true)
			model:SetAttribute("VTRParked",nil)
			model:SetAttribute("VTRCinematicParked",nil)
			model:SetAttribute("VTRTutorialFrozen",nil)
			model:SetAttribute("VTRTutorialPressing",nil)
			model:SetAttribute("VTRCannotPossessBall",nil)
			model:SetAttribute("VTRNoAutoPassUntil",nil)
			local modelRoot=tutorialRoot(model)
			if modelRoot then
				modelRoot.Anchored=false
				modelRoot.AssemblyLinearVelocity=Vector3.zero
				modelRoot.AssemblyAngularVelocity=Vector3.zero
				if session.LastPositions then session.LastPositions[model]=modelRoot.Position end
			end
		end
	end
	local playerSide=session.PlayerSides and session.PlayerSides[session.Player]or"Home"
	local playerTeam=session.Teams[playerSide]or session.Teams.Home or{}
	local active=playerTeam[10]or playerTeam[9]or playerTeam[2]or playerTeam[1]
	if active then self:_tutorialSetActive(session,active,"TutorialFullMatch")end
	self:_syncPositions(session)
	return #(session.Teams.Home or{})>=11 and #(session.Teams.Away or{})>=11
end

function Service:_completeWorldCupTutorial(session:any)
	if not session or session.Ended then return end
	if session.TutorialFoulPolicySaved==true and session.BallService and session.BallService.SetFoulPolicy then
		session.BallService:SetFoulPolicy(session.TutorialPreviousFoulPolicy)
	end
	session.TutorialPreviousFoulPolicy=nil
	session.TutorialFoulPolicySaved=nil
	if session.World and session.World.Ball then session.World.Ball:SetAttribute("VTRTutorialStage",nil)end
	for _,participant in session.Players do self:_track(session,participant,"playability_tutorial_complete",{})end
	if session.AI then
		if session.AI.SetFirstMatchAssistance then session.AI:SetFirstMatchAssistance(false)end
		if session.AI.ClearTransientPlans then session.AI:ClearTransientPlans()end
	end
	session.WorldCupTutorial=false
	session.WorldCupOnboarding=false
	session.WorldCupOnboardingMidfieldStarted=true
	session.WorldCupFirstPassPending=false
	if type(session.Setup)=="table"then
		session.Setup.WorldCupTutorial=false
		session.Setup.WorldCupOnboarding=false
	end
	if session.World and session.World.Ball then session.World.Ball:SetAttribute("VTRWorldCupFirstPassPending",nil);session.World.Ball:SetAttribute("VTRTutorialPhysics",nil)end
	session.OffsideDisabled=false
	if session.BallService and session.Offside then session.BallService:SetOffsideService(session.Offside)end
	if session.SetPieces then session.SetPieces.OnboardingNoAutoKickoff=false end
	local active=session.TeamControl and session.TeamControl:GetActive(session.Player)or nil
	for _,model in session.Models or{}do
		local root=tutorialRoot(model)
		if root then
			root.Anchored=false
			root.AssemblyLinearVelocity=Vector3.zero
			root.AssemblyAngularVelocity=Vector3.zero
			if session.LastPositions then session.LastPositions[model]=root.Position end
		end
		model:SetAttribute("VTRNoAutoPassUntil",nil)
		model:SetAttribute("VTRTutorialFrozen",nil)
		model:SetAttribute("VTRTutorialPressing",nil)
		model:SetAttribute("VTRCannotPossessBall",nil)
		if model~=active then
			model:SetAttribute("controlledByUser",false)
			model:SetAttribute("aiControlled",true)
			model:SetAttribute("VTRUserId",nil)
		end
		model:SetAttribute("VTRAISprintRequested",nil)
		model:SetAttribute("VTRSprinting",false)
		model:SetAttribute("VTRMoveMagnitude",0)
		if session.AI and session.AI.ResetFootballer then session.AI:ResetFootballer(model)end
	end
	session.TutorialStage=nil
	session.TutorialAllowAI=false
	session.TutorialStageModels=nil
	session.TutorialDefender=nil
	session.TutorialShootingKeeper=nil
	session.TutorialShootingClone=nil
	session.TutorialDefenseAttackers=nil
	session.TutorialDefenseDefenders=nil
	session.TutorialDefenseGoalSign=nil
	session.TutorialDefenseShotAt=nil
	session.TutorialDefenseNextAttackAt=nil
	local startingHome=tonumber(session.Setup and session.Setup.StartingHomeScore)
	local startingAway=tonumber(session.Setup and session.Setup.StartingAwayScore)
	session.World.HomeScore.Value=math.max(0,math.floor(startingHome or 0))
	session.World.AwayScore.Value=math.max(0,math.floor(startingAway or 0))
	local restartSide="Away"
	local restored=self:_restoreTutorialFullMatchFormation(session,restartSide)
	if not restored then
		self.State:FireClient(session.Player,{Type="Info",Message="RESTORING THE FULL STARTING XI",Important=true})
	end
	if session.Goalkeepers then
		if session.Goalkeepers.SetHalf then session.Goalkeepers:SetHalf(session.Clock and session.Clock:Payload().Half or 1)end
		if session.Goalkeepers.Reset then session.Goalkeepers:Reset()end
	end
	session.Running=false
	session.HalfTimeResuming=nil
	session.Phase="TUTORIAL"
	self:_tutorialPrompt(session,"","",0,0)
	self:_startSetPiece(session,"Kickoff",restartSide,session.World.PitchCFrame.Position)
end

function Service:_handleWorldCupTutorialAction(session:any,player:Player,payload:any)
	if not session.WorldCupTutorial then return false end
	if session.GuidedTutorialFlow==true then return self:_handleGuidedWorldCupAction(session,player,payload)end
	if payload.Type=="TutorialReady"then
		session.TutorialReady=true
		return true
	end
	if session.TutorialStage==1 and payload.Type~="Move"and payload.Type~="Sprint"then
		return true
	end
	if session.TutorialStage==2 and payload.Type~="Pass"and payload.Type~="Move"then
		return true
	end
	if session.TutorialReady~=true then
		return true
	end
	local stage=tonumber(session.TutorialStage)or 0
	if stage==1 and payload.Type=="Move"then
		local direction=typeof(payload.Direction)=="Vector3"and payload.Direction or Vector3.zero
		if direction.Magnitude>.12 then session.TutorialMovementInputActiveUntil=os.clock()+.16;session.TutorialMovementInputStartedAt=session.TutorialMovementInputStartedAt or os.clock()end
		return false
	elseif stage==1 and payload.Type=="Sprint"then
		session.TutorialMovementSprintSeen=payload.Active==true or session.TutorialMovementSprintSeen==true
		return false
	elseif stage==2 and payload.Type=="Pass"then
		if payload.TutorialPassReleased~=true then return false end
		local requestedReceiver=typeof(payload.TargetModel)=="Instance"and payload.TargetModel:IsA("Model")and payload.TargetModel or nil
		local intendedReceiver=session.BallService and session.BallService.ExpectedReceiver or requestedReceiver or session.TutorialPassTarget
		if intendedReceiver and(not intendedReceiver.Parent or tostring(intendedReceiver:GetAttribute("VTRTeam")or"")~="Home")then intendedReceiver=nil end
		session.TutorialPassTarget=intendedReceiver
		session.TutorialPassInFlight=true
		session.TutorialPasser=typeof(payload.TutorialPasserModel)=="Instance"and payload.TutorialPasserModel:IsA("Model")and payload.TutorialPasserModel or session.BallService and session.BallService.LastPasser or session.TutorialPasser
		session.TutorialPassLaunchedAt=os.clock()
		if intendedReceiver and intendedReceiver.Parent then
			session.TutorialIntendedReceiver=intendedReceiver
			local reception=session.TeamControl and session.TeamControl.Reception or nil
			if reception and reception.ManualSwitchToReceiver then reception:ManualSwitchToReceiver(player,intendedReceiver)end
			self:_tutorialSetActive(session,intendedReceiver,"TutorialPassReceiver")
		end
		if session.TutorialPassDefenderReleased~=true then
			session.TutorialPassDefenderReleased=true
			session.TutorialAllowAI=true
			session.WorldCupFirstPassPending=false
			if session.World and session.World.Ball then session.World.Ball:SetAttribute("VTRWorldCupFirstPassPending",nil)end
			if session.WorldCupFirstPassPasser and session.WorldCupFirstPassPasser.Parent then session.WorldCupFirstPassPasser:SetAttribute("VTRNoAutoPassUntil",nil)end
			local defender=session.TutorialDefender
			local defenderRoot=tutorialRoot(defender)
			if defenderRoot then defenderRoot.Anchored=false;defenderRoot.AssemblyLinearVelocity=Vector3.zero;defenderRoot.AssemblyAngularVelocity=Vector3.zero end
			if defender then defender:SetAttribute("aiControlled",false);defender:SetAttribute("controlledByUser",false);defender:SetAttribute("VTRTutorialPressing",true);defender:SetAttribute("VTRSprinting",true)end
		end
		return false
	elseif stage==3 and payload.Type=="Shot"then
		session.TutorialShotTaken=true
		session.TutorialShotStartedAt=os.clock()
		self:_tutorialPrompt(session,"SCORE PAST THE GOALKEEPER","Shoot",tonumber(session.TutorialShootingGoals)or 0,3,false,nil,nil,session.TutorialShootingGoalSign or attackSignForSide(session,"Home"))
		return false
	elseif stage==3 and payload.Type=="ShootingFocus"then
		session.TutorialFocusAsked=true
		self:_tutorialPrompt(session,"SCORE PAST THE GOALKEEPER","Shoot",tonumber(session.TutorialShootingGoals)or 0,3,false,nil,nil,session.TutorialShootingGoalSign or attackSignForSide(session,"Home"))
		return true
	elseif stage==4 then
		if payload.Type=="Switch"and not session.TutorialSwitched then
			session.TutorialSwitched=true
			session.TutorialDefenseStep=2
			session.TutorialAllowAI=true
			session.TutorialDefenseAttackStartedAt=os.clock()
			session.TutorialDefenseNextPassAt=os.clock()+.8
			self:_tutorialPrompt(session,"DEFEND THE 1 V 1","Tackle",0,2)
		elseif payload.Type=="Tackle"and session.TutorialAllowAI==true then
			session.TutorialTackled=true
			session.TutorialDefenseTackleAttemptAt=os.clock()
		end
		return false
	end
	return false
end

function Service:_stepWorldCupTutorial(session:any,dt:number)
	if not session or session.Ended or session.WorldCupTutorial~=true then return end
	if session.GuidedTutorialFlow==true then self:_stepGuidedWorldCupMatch(session,dt);return end
	if session.TutorialStage==1 then
		local active=session.TeamControl and session.TeamControl:GetActive(session.Player)or nil
		local root=tutorialRoot(active)
		local startedAt=tonumber(session.TutorialMovementStartedAt)or os.clock()
		local elapsed=os.clock()-startedAt
		local inputActive=(tonumber(session.TutorialMovementInputActiveUntil)or 0)>=os.clock()
		if not inputActive then session.TutorialMovementInputStartedAt=nil end
		if session.TutorialMovementCompleted==true then return end
		local points=session.TutorialMovementPoints
		local index=math.clamp(math.floor(tonumber(session.TutorialMovementPointIndex)or 1),1,type(points)=="table"and math.max(#points,1)or 1)
		local target=type(points)=="table"and points[index]or nil
		if root and typeof(target)=="Vector3"and(root.Position-target).Magnitude<=8.5 then
			local currentCount=math.max(0,index-1)
			local sprintRequired=index>=3
			local playerState=session.PlayerState and session.PlayerState[session.Player]or nil
			local sprinting=(active and active:GetAttribute("VTRSprinting")==true)or(playerState and playerState.SprintActual==true)
			if sprintRequired and not sprinting then
				if session.TutorialMovementSprintPrompted~=true then session.TutorialMovementSprintPrompted=true end
				self:_tutorialPrompt(session,"SPRINT TO THE NEXT MARKER","Sprint",currentCount,5,false,nil,nil,nil,target,math.max(tonumber(session.TutorialMovementHelpLevel)or 0,1),points,index)
				return
			end
			index+=1
			session.TutorialMovementPointIndex=index
			if type(points)=="table"and index>#points then
				session.TutorialMovementCompleted=true
				self:_tutorialPrompt(session,"MOVEMENT COMPLETE","",5,5)
				self:_scheduleTutorialAdvance(session,1,2,1.05)
				return
			end
			session.TutorialMovementLaneTarget=points[index]
			local count=math.clamp(index-1,0,5)
			local message=count>=2 and"SPRINT TO THE NEXT MARKER"or"MOVE INTO SPACE"
			local action=count>=2 and"Sprint"or"Move"
			if count>=2 then session.TutorialMovementSprintPrompted=true end
			self:_tutorialPrompt(session,message,action,count,5,false,nil,nil,nil,session.TutorialMovementLaneTarget,tonumber(session.TutorialMovementHelpLevel)or 0,points,index)
		end
		local help=tonumber(session.TutorialMovementHelpLevel)or 0
		if elapsed>=8 and help<2 then
			session.TutorialMovementHelpLevel=2
			if root and session.World then
				local localPos=session.World.PitchCFrame:PointToObjectSpace(root.Position)
				session.TutorialMovementLaneTarget=type(points)=="table"and points[index]or tutorialWorldPoint(session,Vector3.new(localPos.X,3,localPos.Z-16))
			end
			local count=math.max(0,(tonumber(session.TutorialMovementPointIndex)or 1)-1)
			self:_tutorialPrompt(session,count>=2 and"SPRINT TO THE NEXT MARKER"or"MOVE INTO SPACE",count>=2 and"Sprint"or"Move",count,5,false,nil,nil,nil,session.TutorialMovementLaneTarget,2,session.TutorialMovementPoints,session.TutorialMovementPointIndex)
		elseif elapsed>=4 and help<1 then
			session.TutorialMovementHelpLevel=1
			local count=math.max(0,(tonumber(session.TutorialMovementPointIndex)or 1)-1)
			self:_tutorialPrompt(session,count>=2 and"SPRINT TO THE NEXT MARKER"or"MOVE INTO SPACE",count>=2 and"Sprint"or"Move",count,5,false,nil,nil,nil,session.TutorialMovementLaneTarget,1,session.TutorialMovementPoints,session.TutorialMovementPointIndex)
		end
		return
	end
	if session.TutorialStage==3 then
		local keeper=session.TutorialShootingKeeper or(session.TutorialStageModels and session.TutorialStageModels[2])or getGoalkeeper(session.Teams and session.Teams.Away)
		local goalSign=tonumber(session.TutorialShootingGoalSign)or attackSignForSide(session,"Home")
		if keeper and keeper.Parent and session.World then
			local keeperRoot=tutorialRoot(keeper)
			local keeperBusy=keeper:GetAttribute("VTRGoalkeeperSaving")==true or keeper:GetAttribute("VTRGoalkeeperHolding")==true or keeper:GetAttribute("VTRKeeperDiveAnimationLocked")==true
			if keeperRoot and session.TutorialShotTaken~=true and not keeperBusy then
				local localKeeper=session.World.PitchCFrame:PointToObjectSpace(keeperRoot.Position)
				if localKeeper.Y<0 or localKeeper.Y>18 then
					session.TutorialKeeperGroundCorrectionApplied=true
					placeTutorialGoalkeeper(session,keeper,goalSign,"Stage3IdleRecovery")
				end
			end
			if keeperRoot then keeperRoot.Anchored=false end
			keeper:SetAttribute("position","GK")
			keeper:SetAttribute("IsGoalkeeper",true)
			keeper:SetAttribute("Goalkeeper",true)
			keeper:SetAttribute("VTRGoalkeeper",true)
			keeper:SetAttribute("VTRTutorialFrozen",nil)
			keeper:SetAttribute("AIAssignment","GoalkeeperPosition")
			keeper:SetAttribute("VTRParked",nil)
			keeper:SetAttribute("VTRCinematicParked",nil)
			for _,descendant in keeper:GetDescendants()do
				if descendant:IsA("BasePart")then
					descendant.LocalTransparencyModifier=0
					if descendant.Name~="HumanoidRootPart"then descendant.Transparency=0 end
					descendant.CanTouch=true
				end
			end
		end
		local owner=session.Possession and session.Possession:GetOwner()or nil
		local saved=(session.World and session.World.Ball and session.World.Ball:GetAttribute("VTRGoalkeeperHeld")==true)or(owner~=nil and owner==keeper)or(session.BallService and session.BallService.MotionKind=="Save")
		local now=os.clock()
		local shotStartedAt=tonumber(session.TutorialShotStartedAt)
		if shotStartedAt and session.TutorialShotResolvedAt==nil then
			local elapsed=now-shotStartedAt
			local ball=session.World and session.World.Ball
			local stopped=ball and ball.AssemblyLinearVelocity.Magnitude<=4
			if saved or(elapsed>=.8 and stopped)or elapsed>=2.75 then session.TutorialShotResolvedAt=now end
		end
		local resolvedAt=tonumber(session.TutorialShotResolvedAt)
		if resolvedAt and now-resolvedAt>=(saved and 1.05 or 1.25)and session.TutorialShootingRestarting~=true then
			session.TutorialShootingRestarting=true
			self:_playTutorialRestartTransition(session)
			self:_scheduleTutorialRestart(session,3,.35)
		end
		return
	end
		if session.TutorialStage==4 then
			if session.TutorialAllowAI~=true then return end
			local attackers=session.TutorialDefenseAttackers
			if type(attackers)~="table"or #attackers<=0 then return end
			local now=os.clock()
			local owner=session.Possession and session.Possession:GetOwner()or nil
			local defenders=session.TutorialDefenseDefenders or{}
			local keeper=session.TutorialDefenseKeeper
			if owner and tostring(owner:GetAttribute("VTRTeam")or"")=="Away"then
				session.TutorialDefenseLastAwayOwner=owner
			end
			local possessionWon=owner and table.find(defenders,owner)~=nil and session.TutorialDefenseLastAwayOwner~=nil
			local possessionWonAt=tonumber(session.TutorialDefensePossessionWonAt)
			if possessionWon and not possessionWonAt then
				local tackleAt=tonumber(session.TutorialDefenseTackleAttemptAt)
				session.TutorialDefensePossessionWonAt=now
				session.TutorialDefensePossessionOwner=owner
				session.TutorialDefensePendingSuccessfulTackle=(tackleAt~=nil and now-tackleAt<=2.25)or(session.BallService and session.BallService.MotionKind=="Tackle")
				possessionWonAt=now
				self:_tutorialPrompt(session,session.TutorialDefensePendingSuccessfulTackle and"SUCCESSFUL TACKLE"or"POSSESSION WON","",math.clamp((tonumber(session.TutorialStops)or 0)+1,0,2),2)
			end
			if possessionWonAt and session.TutorialRestarting~=true then
				local possessionOwner=session.TutorialDefensePossessionOwner
				if possessionOwner and possessionOwner.Parent and owner~=possessionOwner then
					self:_tutorialBallTo(session,possessionOwner)
					owner=possessionOwner
				end
				-- Let the user carry the ball after winning it. Keep the attackers from
				-- immediately reclaiming it while the two-second possession lesson plays.
				for _,attacker in attackers do
					if attacker and attacker.Parent then
						if session.Possession then session.Possession:Block(attacker,.25)end
						attacker:SetAttribute("VTRSprinting",false)
						local attackerHumanoid=attacker:FindFirstChildOfClass("Humanoid")
						if attackerHumanoid then attackerHumanoid:Move(Vector3.zero,false)end
						local attackerRoot=tutorialRoot(attacker)
						if attackerRoot then attackerRoot.AssemblyLinearVelocity=Vector3.new(0,attackerRoot.AssemblyLinearVelocity.Y,0)end
					end
				end
				if now-possessionWonAt<TUTORIAL_DEFENSE_POSSESSION_HOLD_SECONDS then return end
				session.TutorialStops=math.clamp((tonumber(session.TutorialStops)or 0)+1,0,2)
				if session.TutorialStops==1 then session.TutorialDefenseStep=3 end
				session.TutorialRestarting=true
				if session.TutorialStops>=2 then
					self:_scheduleTutorialAdvance(session,4,5,.2)
				else
					self:_scheduleTutorialRestart(session,4,.2)
				end
				return
			end
			local saved=(session.World and session.World.Ball and session.World.Ball:GetAttribute("VTRGoalkeeperHeld")==true)or(owner~=nil and owner==keeper)or(session.BallService and session.BallService.MotionKind=="Save")
			if saved and session.TutorialRestarting~=true then
				session.TutorialRestarting=true
				self:_playTutorialRestartTransition(session)
				self:_scheduleTutorialRestart(session,4,1.0)
				return
			end
			if session.TutorialDefenseShotStartedAt and now-session.TutorialDefenseShotStartedAt>=2.25 and session.TutorialRestarting~=true then
				session.TutorialRestarting=true
				self:_playTutorialRestartTransition(session)
				self:_scheduleTutorialRestart(session,4,.55)
				return
			end
			if session.TutorialDefenseShotStartedAt then return end
			local passTarget=session.TutorialDefensePassTarget
			if passTarget and owner==passTarget then
				session.TutorialDefensePassTarget=nil
				session.TutorialDefensePassStartedAt=nil
				passTarget=nil
			end
			if not owner and passTarget and passTarget.Parent then
				if now-(tonumber(session.TutorialDefensePassStartedAt)or now)<1.45 then return end
				self:_tutorialBallTo(session,passTarget)
				owner=passTarget
				session.TutorialDefensePassTarget=nil
				session.TutorialDefensePassStartedAt=nil
			end
			if not owner or tostring(owner:GetAttribute("VTRTeam")or"")~="Away"then
				local index=((tonumber(session.TutorialStops)or 0)%#attackers)+1
			local nextAttacker=attackers[index]or attackers[1]
			if nextAttacker and nextAttacker.Parent then
				self:_tutorialBallTo(session,nextAttacker)
				owner=nextAttacker
			end
		end
		if not owner or not owner.Parent or tostring(owner:GetAttribute("VTRTeam")or"")~="Away"then return end
		local ownerRoot=tutorialRoot(owner)
		local humanoid=owner:FindFirstChildOfClass("Humanoid")
		local goalSign=tonumber(session.TutorialDefenseGoalSign)or attackSignForSide(session,"Away")
		if not ownerRoot or not humanoid or not session.World then return end
			local rectangle,goalBase,inward=tutorialGoalLayout(session,goalSign)
			local lateral=flatUnit(rectangle.Right,session.World.PitchCFrame.RightVector)
			local goalTarget=tutorialPitchHeight(session.World,goalBase+inward*6,2.4)
			local offset=goalTarget-ownerRoot.Position
			local flat=Vector3.new(offset.X,0,offset.Z)
			if (tonumber(session.TutorialStops)or 0)>=1 and (tonumber(session.TutorialDefensePassesThisAttack)or 0)<2 and now>=(tonumber(session.TutorialDefenseNextPassAt)or math.huge)and session.TutorialDefenseShotStartedAt==nil then
				local ownerIndex=table.find(attackers,owner)or 1
				local targetAttacker=attackers[ownerIndex%#attackers+1]
				local targetRoot=tutorialRoot(targetAttacker)
				if targetAttacker and targetRoot and session.BallService then
					local passOffset=targetRoot.Position-ownerRoot.Position
					local released=session.BallService:Kick(owner,"Pass",passOffset,.42,targetAttacker,"Ground",passOffset.Magnitude,targetRoot.Position)
					if released then
						session.TutorialDefensePassesThisAttack=(tonumber(session.TutorialDefensePassesThisAttack)or 0)+1
						session.TutorialDefensePassTarget=targetAttacker
						session.TutorialDefensePassStartedAt=now
						session.TutorialDefenseNextPassAt=now+1.15
						return
					end
				end
			end
		owner:SetAttribute("VTRSprinting",false)
		owner:SetAttribute("VTRTutorialPressing",true)
		if flat.Magnitude>.25 then
			local attackSpeed=(Config.Movement and Config.Movement.WalkSpeed)or 16
			humanoid.WalkSpeed=attackSpeed
			humanoid:Move(flat.Unit,false)
			ownerRoot.AssemblyLinearVelocity=Vector3.new(flat.Unit.X*attackSpeed,ownerRoot.AssemblyLinearVelocity.Y,flat.Unit.Z*attackSpeed)
		end
		for index,attacker in attackers do
			if attacker and attacker.Parent and attacker~=owner then
				local root=tutorialRoot(attacker)
				local supportHumanoid=attacker:FindFirstChildOfClass("Humanoid")
				if root and supportHumanoid then
					local laneX=(index-2)*32
					local ownerDepth=(ownerRoot.Position-goalBase):Dot(inward)
					local supportDepth=math.clamp(ownerDepth-22,36,session.World.Length*.5-36)
					local supportTarget=tutorialPitchHeight(session.World,goalBase+inward*supportDepth+lateral*laneX,3)
					local supportOffset=supportTarget-root.Position
					local supportFlat=Vector3.new(supportOffset.X,0,supportOffset.Z)
					if supportFlat.Magnitude>4 then
					local supportSpeed=(Config.Movement and Config.Movement.WalkSpeed)or 16
						supportHumanoid.WalkSpeed=supportSpeed
						supportHumanoid:Move(supportFlat.Unit,false)
						root.AssemblyLinearVelocity=Vector3.new(supportFlat.Unit.X*supportSpeed,root.AssemblyLinearVelocity.Y,supportFlat.Unit.Z*supportSpeed)
					else
						supportHumanoid:Move(Vector3.zero,false)
						root.AssemblyLinearVelocity=Vector3.new(0,root.AssemblyLinearVelocity.Y,0)
					end
					attacker:SetAttribute("VTRSprinting",false)
					if session.LastPositions then session.LastPositions[attacker]=root.Position end
				end
			end
		end
			local shotReady=session.TutorialDefenseShotStartedAt==nil and flat.Magnitude<=52 and now>=(tonumber(session.TutorialDefenseShotAt)or 0)
			if shotReady and session.BallService then
				session.TutorialDefenseShotAt=now+3
				local lateralOffset=(ownerRoot.Position-goalTarget):Dot(lateral)
				local shotTarget=goalTarget+lateral*math.clamp(lateralOffset,-10,10)
				local released=session.BallService:Kick(owner,"Shot",shotTarget-ownerRoot.Position,.72,nil,nil,nil,shotTarget)
				if released then session.TutorialDefenseShotStartedAt=now end
			end
		if session.LastPositions then session.LastPositions[owner]=ownerRoot.Position end
		return
	end
	if session.TutorialStage~=2 then return end
	local defender=session.TutorialDefender
	local owner=session.Possession and session.Possession:GetOwner()or nil
	if not defender or not defender.Parent then return end
	if owner and(not owner.Parent or tostring(owner:GetAttribute("VTRTeam")or"")~="Home")then return end
	local active=session.TeamControl and session.TeamControl:GetActive(session.Player)or owner
	for _,passer in session.TutorialPassTargets or{}do
		if passer and passer.Parent and passer~=active then
			local passerRoot=tutorialRoot(passer)
			local passerHumanoid=passer:FindFirstChildOfClass("Humanoid")
			if passerHumanoid then passerHumanoid:Move(Vector3.zero,false)end
			if passerRoot then
				passerRoot.AssemblyLinearVelocity=Vector3.new(0,passerRoot.AssemblyLinearVelocity.Y,0)
				passerRoot.AssemblyAngularVelocity=Vector3.zero
				if session.LastPositions then session.LastPositions[passer]=passerRoot.Position end
			end
			passer:SetAttribute("VTRSprinting",false)
		end
	end
	if owner then
		local completedRecord=session.Stats and session.Stats.LastCompletedPass or nil
		local recordAt=completedRecord and tonumber(completedRecord.At)or 0
		local recordedCompletion=session.TutorialPassInFlight==true and completedRecord and recordAt>=(tonumber(session.TutorialPassLaunchedAt)or math.huge)and completedRecord.Passer==session.TutorialPasser and tostring(completedRecord.Team or"")=="Home"
		local completedPass=recordedCompletion or session.TutorialPassInFlight==true and owner~=session.TutorialPasser and tostring(owner:GetAttribute("VTRTeam")or"")=="Home"
		if completedPass then
			session.TutorialPassInFlight=nil
			session.TutorialPasses=(tonumber(session.TutorialPasses)or 0)+1
			session.TutorialPassLaunchedAt=nil
			session.TutorialIntendedReceiver=nil
		end
		if session.TeamControl and session.TeamControl:GetActive(session.Player)~=owner then
			self:_tutorialSetActive(session,owner,"TutorialPassReceiver")
		end
		if completedPass and session.TutorialPasses>=3 then
			self:_tutorialPrompt(session,"PASSING COMPLETE","",3,3)
			self:_scheduleTutorialAdvance(session,2,3,1.6)
		else
			self:_tutorialUpdatePassTarget(session,owner)
		end
	elseif session.TutorialIntendedReceiver and session.TutorialIntendedReceiver.Parent then
		local receiver=session.TutorialIntendedReceiver
		if session.TeamControl and session.TeamControl:GetActive(session.Player)~=receiver then
			local reception=session.TeamControl.Reception
			if reception and reception.ManualSwitchToReceiver then reception:ManualSwitchToReceiver(session.Player,receiver)end
			self:_tutorialSetActive(session,receiver,"TutorialPassReceiver")
		end
	end
	local defenderRoot=tutorialRoot(defender)
	local ownerRoot=tutorialRoot(owner)
	local humanoid=defender:FindFirstChildOfClass("Humanoid")
	if not defenderRoot or not humanoid then return end
	defenderRoot.Anchored=false
	humanoid.AutoRotate=true
	defender:SetAttribute("VTRTutorialPressing",true)
	defender:SetAttribute("VTRSprinting",true)
	local pressureTarget=ownerRoot and ownerRoot.Position or session.World and session.World.Ball and session.World.Ball.Position or nil
	if not pressureTarget then return end
	local offset=pressureTarget-defenderRoot.Position
	local flat=Vector3.new(offset.X,0,offset.Z)
	if flat.Magnitude>.001 then
		local facing=flat.Unit
		defender:PivotTo(CFrame.lookAt(defenderRoot.Position,defenderRoot.Position+facing,session.World and session.World.PitchCFrame.UpVector or Vector3.yAxis))
		defenderRoot=tutorialRoot(defender)or defenderRoot
		defender:SetAttribute("VTRMoveDirection",facing)
	end
	if not owner and flat.Magnitude<=5.6 then
		if session.Possession and session.Possession:Pickup(defender)then
			defenderRoot.AssemblyLinearVelocity=Vector3.zero
			humanoid:Move(Vector3.zero,false)
			return
		end
	elseif owner and flat.Magnitude<=3.3 and os.clock()>=(tonumber(session.TutorialPassDefenderTackleAt)or 0)then
		session.TutorialPassDefenderTackleAt=os.clock()+.7
		if session.BallService and session.BallService:Tackle(defender,false,os.clock())then
			defenderRoot.AssemblyLinearVelocity=Vector3.zero
			humanoid:Move(Vector3.zero,false)
			return
		end
	end
	if flat.Magnitude<=1.1 then
		defenderRoot.AssemblyLinearVelocity=Vector3.zero
		humanoid:Move(Vector3.zero,false)
	elseif flat.Magnitude>.25 then
		local pressSpeed=math.max((Config.Movement and Config.Movement.SprintSpeed)or 24,30)
		humanoid.WalkSpeed=pressSpeed
		humanoid:Move(flat.Unit,false)
		defenderRoot.AssemblyLinearVelocity=Vector3.new(flat.Unit.X*pressSpeed,defenderRoot.AssemblyLinearVelocity.Y,flat.Unit.Z*pressSpeed)
	else
		defender:SetAttribute("VTRSprinting",false)
		humanoid:Move(Vector3.zero,false)
	end
	if session.LastPositions then session.LastPositions[defender]=defenderRoot.Position end
end

function Service:_resetForExtraTimeKickoff(session:any)
	session.PendingReplayRestart=nil
	session.ReplayRestartGate=nil
	session.FinalChance=nil
	session.PendingAIPenalty=nil
	session.PendingGoalRestart=nil
	session.SetPieceAutoSeq=(session.SetPieceAutoSeq or 0)+1
	session.ManualPaused=false
	session.Paused=false
	session.PauseRequester=nil
	session.PauseResumeVotes={}
	session.PauseQueued=false
	session.PauseRequestedBy=nil
	session.PauseQueueVotes={}
	session.HalfTimeTriggered=false
	session.HalfTimeBreak=false
	session.HalfTimeBreakEndsAt=nil
	session.HalfTimeResumeVotes={}
	session.HalfTimeResuming=nil
	if session.SetPieces and session.SetPieces.Cancel then session.SetPieces:Cancel()end
	if session.OutOfBounds and session.OutOfBounds.Reset then session.OutOfBounds:Reset()end
	if session.Goals and session.Goals.Unlock then session.Goals:Unlock()end
	if session.Possession then session.Possession:Reset()end
	if session.TeamControl and session.TeamControl.CancelReception then session.TeamControl:CancelReception("HalfTime")end
	if session.AI and session.AI.SetExternalPhase then session.AI:SetExternalPhase(nil)end
	if session.BallService then
		session.BallService:ClearGoalkeeperHoldState(nil)
		session.BallService.MotionKind="Loose"
		session.BallService.MotionStarted=os.clock()
		session.BallService.ShotPlan=nil
		session.BallService.PassPlan=nil
		session.BallService.PassTargetPoint=nil
		session.BallService.ExpectedReceiver=nil
		session.BallService.PendingCurve=nil
		if session.BallService.Curve then session.BallService.Curve:Stop()end
	end

	local ball=session.World and session.World.Ball
	if ball then
		ball.Anchored=false
		ball.CanCollide=true
		ball.CanTouch=true
		ball.Massless=false
		BallFactoryService.MoveTo(ball, CFrame.new(session.World.PitchCFrame.Position+Vector3.new(0,Config.Ball.Radius+.15,0)))
		ball.AssemblyLinearVelocity=Vector3.zero
		ball.AssemblyAngularVelocity=Vector3.zero
		setServerNetworkOwner(ball)
		for _,attribute in{"VTRPossessionTeam","VTRWorldPaused","VTRPauseSavedVelocity","VTRPauseSavedAngularVelocity","VTRPostGoalPhysicsUntil","VTRPostGoalVelocity","VTRPostGoalAngularVelocity","VTRGoalCalledAt","VTRGoalEntryVelocity","VTRGoalEntryAngularVelocity","VTRGoalEntryPosition","VTRGoalEntryNormal","VTRPenaltyShotActive","VTRGoalkeeperHeld","VTRGoalkeeperTracking","VTRPassTarget","VTRPassStartedAt","VTRPassTeam","VTRPassReceiver","VTRLobTarget","VTRLobPassActive","VTRSetPieceReady","VTRSetPieceKind","VTRSetPieceTeam","VTRCornerTarget"}do
			ball:SetAttribute(attribute,nil)
		end
	end

	for _,model in session.Models or{}do
		for _,attribute in{"VTRGoalkeeperHolding","VTRGoalkeeperHoldingSince","VTRKeeperMustDistributeUntil","VTRGoalkeeperSaving","VTRKeeperDiveAnimationLocked","VTRBlocking","VTRBlockUntil","VTRDribbleMoveUntil","VTRPostSkillVulnerableUntil","VTRStunnedUntil","VTRCannotRecoverBallUntil","VTRReceiverAssist","VTRPreparingReceive","VTRReceiveUntil","VTRReceiveTarget","VTRSetPieceWall","VTRWallJumpUntil","VTRPenaltyGuessSlot","VTRPenaltyGuessPoint","VTRSetPieceTaker","VTRForceIdle","VTRKickoffReady","VTRCornerTaker","VTRThrowInTaker"}do
			model:SetAttribute(attribute,nil)
		end
		ReceiverMovementService.Clear(model)
		local humanoid=model:FindFirstChildOfClass("Humanoid")
		local root=model:FindFirstChild("HumanoidRootPart")::BasePart?
		if humanoid then
			humanoid.PlatformStand=false
			humanoid.Sit=false
			humanoid.AutoRotate=true
			humanoid:Move(Vector3.zero,false)
			humanoid:ChangeState(Enum.HumanoidStateType.Running)
		end
		if root then
			root.Anchored=false
			root.AssemblyLinearVelocity=Vector3.zero
			root.AssemblyAngularVelocity=Vector3.zero
		end
		session.MovementSpeeds[model]=0
	end

	self:_releasePlayersForLive(session)
	self:_stabilizePlayers(session)
	self:_syncPositions(session)
end

function Service:_startWorldCupExtraTime(session:any):boolean
	if not self:_isWorldCupKnockoutTiebreakMatch(session) or not self:_scoreTied(session) or session.ExtraTimeStarted==true then
		return false
	end

	local pacing=session.Format or MatchFormatConfig.Get(session.MatchFormat)
	local extraTimeSeconds=math.max(60,tonumber(pacing and pacing.ExtraTimeSeconds)or 120)
	local midpointBreakSeconds=math.clamp(tonumber(pacing and pacing.ExtraTimeMidpointBreakSeconds)or 7,4,12)
	session.ExtraTimeStarted=true
	session.ExtraTimeActive=true
	session.ExtraTimeCompleted=false
	session.ExtraTimeHalfPauseSeconds=midpointBreakSeconds
	session.Clock=MatchClockService.new(extraTimeSeconds)
	session.Running=false
	session.Phase="EXTRA TIME"
	session.Paused=false
	session.ManualPaused=false
	session.HalfTimeTriggered=false

	self:_resetForExtraTimeKickoff(session)
	broadcast(self.State,session,{Type="ExtraTime",Phase="EXTRA TIME",Ranked=false,Home=session.World.HomeScore.Value,Away=session.World.AwayScore.Value,Duration=extraTimeSeconds,HalfPause=midpointBreakSeconds})
	local tutorialAttemptId=session.TutorialAttemptId
	task.delay(.55,function()
		if session.Ended or not session.ExtraTimeActive or not self:_tutorialSessionCurrent(session,nil,tutorialAttemptId)then return end
		self:_startSetPiece(session,"Kickoff","Home",session.World.PitchCFrame.Position)
	end)

	return true
end

function Service:_takeShootoutPenalty(session:any,side:string,round:number):boolean
	local team=session.Teams and session.Teams[side]
	local taker=team and team[((round-1)%math.max(1,#team))+1]
	local overall=tonumber(taker and taker:GetAttribute("overall"))or 72
	local sho=tonumber(taker and taker:GetAttribute("SHO"))or overall
	local pressure=round>5 and -4 or 0
	local chance=math.clamp(.58+(sho-70)*.006+pressure*.01,.48,.86)
	return math.random()<chance
end

function Service:_startWorldCupPenaltyShootout(session:any):boolean
	if not self:_isWorldCupKnockoutTiebreakMatch(session) or not self:_scoreTied(session) or session.PenaltyShootoutStarted==true then
		return false
	end
	if not self:_ensureTutorialPenaltyCheckpoint(session)then return false end

	session.PenaltyShootoutStarted=true
	session.Running=false
	session.Paused=false
	session.ManualPaused=false
	session.Phase="PENALTY SHOOTOUT"
	self:_setPlayersFrozen(session,true)
	if session.AI and session.AI.SetExternalPhase then session.AI:SetExternalPhase("PENALTY SHOOTOUT")end
	if session.Possession then session.Possession:Reset()end
	if session.World and session.World.Ball then
		session.World.Ball.AssemblyLinearVelocity=Vector3.zero
		session.World.Ball.AssemblyAngularVelocity=Vector3.zero
		session.World.Ball.Anchored=true
		session.World.Ball:SetAttribute("VTRWorldPaused",true)
	end

	local homePens=0
	local awayPens=0
	local rounds={}

	for round=1,5 do
		local homeScored=self:_takeShootoutPenalty(session,"Home",round)
		local awayScored=self:_takeShootoutPenalty(session,"Away",round)
		if homeScored then homePens+=1 end
		if awayScored then awayPens+=1 end
		table.insert(rounds,{Round=round,Home=homeScored,Away=awayScored,HomeTotal=homePens,AwayTotal=awayPens})
		local remaining=5-round
		if homePens>awayPens+remaining or awayPens>homePens+remaining then
			break
		end
	end

	local round=5
	while homePens==awayPens and round<12 do
		round+=1
		local homeScored=self:_takeShootoutPenalty(session,"Home",round)
		local awayScored=self:_takeShootoutPenalty(session,"Away",round)
		if homeScored then homePens+=1 end
		if awayScored then awayPens+=1 end
		table.insert(rounds,{Round=round,Home=homeScored,Away=awayScored,HomeTotal=homePens,AwayTotal=awayPens})
	end

	if homePens==awayPens then
		if math.random()<.5 then homePens+=1 else awayPens+=1 end
	end

	session.PenaltyShootout={Home=homePens,Away=awayPens,Rounds=rounds}
	session.PenaltyShootoutWinner=homePens>awayPens and"Home"or"Away"
	session.World.Ball:SetAttribute("VTRWorldPaused",nil)

	broadcast(self.State,session,{Type="PenaltyShootout",Phase="PENALTY SHOOTOUT",Home=session.World.HomeScore.Value,Away=session.World.AwayScore.Value,PenaltyHome=homePens,PenaltyAway=awayPens,Winner=session.PenaltyShootoutWinner,Rounds=rounds})
	local tutorialAttemptId=session.TutorialAttemptId
	task.delay(4.5,function()
		if not session.Ended and self:_tutorialSessionCurrent(session,nil,tutorialAttemptId)then
			self:EndMatch(session.StepOwner,true)
		end
	end)

	return true
end

function Service:_startRankedPenaltyShootout(session:any):boolean
	if (session.Ranked~=true and not(session.Setup and session.Setup.ManualPenaltyDecider==true))or not self:_scoreTied(session) or session.PenaltyShootoutStarted==true then
		return false
	end
	if not self:_ensureTutorialPenaltyCheckpoint(session)then return false end

	session.PenaltyShootoutStarted=true
	session.Running=false
	session.Paused=false
	session.ManualPaused=false
	session.Phase="PENALTY SHOOTOUT"
	self:_setPlayersFrozen(session,true)
	if session.AI and session.AI.SetExternalPhase then session.AI:SetExternalPhase("PENALTY SHOOTOUT")end
	if session.Possession then session.Possession:Reset()end
	if session.World and session.World.Ball then
		session.World.Ball.AssemblyLinearVelocity=Vector3.zero
		session.World.Ball.AssemblyAngularVelocity=Vector3.zero
		session.World.Ball.Anchored=true
		session.World.Ball:SetAttribute("VTRWorldPaused",nil)
		session.World.Ball:SetAttribute("VTRPenaltyShotActive",nil)
	end

	session.PenaltyShootout={Home=0,Away=0,Rounds={},Attempts={},Ranked=session.Ranked==true,Manual=true}
	session.PenaltyShootoutWinner=nil
	session.RankedShootout={NextAttempt=1,HomeTaken=0,AwayTaken=0,Active=false,ShotStartedAt=0}
	broadcast(self.State,session,{Type="PenaltyShootout",Phase="PENALTY SHOOTOUT",Ranked=true,Manual=true,Home=session.World.HomeScore.Value,Away=session.World.AwayScore.Value,PenaltyHome=0,PenaltyAway=0,Winner=nil,Rounds={}})
	local tutorialAttemptId=session.TutorialAttemptId
	task.delay(1.15,function()
		if not session.Ended and session.PenaltyShootoutStarted==true and session.PenaltyShootoutResolved~=true and self:_tutorialSessionCurrent(session,nil,tutorialAttemptId)then
			self:_beginRankedShootoutAttempt(session)
		end
	end)

	return true
end

function Service:_rankedShootoutTaker(session:any,side:string,taken:number):Model?
	local team=session.Teams and session.Teams[side]or{}
	local choices={}
	for _,model in team do
		if model and model.Parent and tostring(model:GetAttribute("position")or"")~="GK" and model:GetAttribute("VTRSentOff")~=true then
			table.insert(choices,model)
		end
	end
	if #choices==0 then return team[1] end
	return choices[(taken%#choices)+1]
end

function Service:_rankedShootoutCanEnd(session:any):boolean
	local shootout=session.RankedShootout
	local pens=session.PenaltyShootout
	if not shootout or not pens then return false end
	local home=tonumber(pens.Home)or 0
	local away=tonumber(pens.Away)or 0
	local homeTaken=tonumber(shootout.HomeTaken)or 0
	local awayTaken=tonumber(shootout.AwayTaken)or 0
	if homeTaken<5 or awayTaken<5 then
		local homeRemaining=5-homeTaken
		local awayRemaining=5-awayTaken
		return home>away+awayRemaining or away>home+homeRemaining
	end
	return homeTaken==awayTaken and home~=away
end

function Service:_beginRankedShootoutAttempt(session:any)
	local shootout=session.RankedShootout
	local pens=session.PenaltyShootout
	if not shootout or not pens or session.Ended or session.PenaltyShootoutResolved==true then return end
	if self:_rankedShootoutCanEnd(session)then
		pens.Home=tonumber(pens.Home)or 0
		pens.Away=tonumber(pens.Away)or 0
		session.PenaltyShootoutWinner=pens.Home>pens.Away and"Home"or"Away"
		session.PenaltyShootoutResolved=true
		broadcast(self.State,session,{Type="PenaltyShootout",Phase="COMPLETE",Ranked=true,Manual=true,Home=session.World.HomeScore.Value,Away=session.World.AwayScore.Value,PenaltyHome=pens.Home,PenaltyAway=pens.Away,Winner=session.PenaltyShootoutWinner,Rounds=pens.Rounds})
		local tutorialAttemptId=session.TutorialAttemptId
		task.delay(2.2,function()if not session.Ended and self:_tutorialSessionCurrent(session,nil,tutorialAttemptId)then self:EndMatch(session.StepOwner,true)end end)
		return
	end
	local attempt=tonumber(shootout.NextAttempt)or 1
	local side=attempt%2==1 and"Home"or"Away"
	local round=math.floor((attempt+1)/2)
	local takenKey=side=="Home"and"HomeTaken"or"AwayTaken"
	local taker=self:_rankedShootoutTaker(session,side,tonumber(shootout[takenKey])or 0)
	if not taker then
		self:_completeRankedShootoutAttempt(session,side,false,"NoTaker")
		return
	end
	shootout.Active=true
	shootout.ActiveSide=side
	shootout.ActiveRound=round
	shootout.ActiveAttempt=attempt
	shootout.ActiveTaker=taker
	shootout.ShotStartedAt=0
	local goalSign=side=="Home"and-1 or 1
	local defendingSide=side=="Home"and"Away"or"Home"
	local attemptKeeper=getGoalkeeper(session.Teams[defendingSide])
	if attemptKeeper then attemptKeeper:SetAttribute("VTRPenaltyGuessSlot",nil);attemptKeeper:SetAttribute("VTRPenaltyGuessPoint",nil)end
	local spot=session.World.PitchCFrame:PointToWorldSpace(Vector3.new(0,1.15,goalSign*(session.World.Length*.5-12)))
	broadcast(self.State,session,{Type="PenaltyShootout",Phase="ATTEMPT",Ranked=true,Manual=true,ActiveSide=side,Round=round,Attempt=attempt,Taker=taker:GetAttribute("DisplayName")or taker.Name,Home=session.World.HomeScore.Value,Away=session.World.AwayScore.Value,PenaltyHome=pens.Home,PenaltyAway=pens.Away,Winner=nil,Rounds=pens.Rounds})
	self:_startSetPiece(session,"Penalty",side,spot,taker)
end

function Service:_completeRankedShootoutAttempt(session:any,side:string,scored:boolean,reason:string?)
	local shootout=session.RankedShootout
	local pens=session.PenaltyShootout
	if not shootout or not pens or shootout.Active~=true or session.PenaltyShootoutResolved==true then return end
	side=side=="Away"and"Away"or"Home"
	shootout.Active=false
	if side=="Home"then shootout.HomeTaken=(tonumber(shootout.HomeTaken)or 0)+1 else shootout.AwayTaken=(tonumber(shootout.AwayTaken)or 0)+1 end
	if scored then pens[side]=(tonumber(pens[side])or 0)+1 end
	local round=tonumber(shootout.ActiveRound)or math.max(tonumber(shootout.HomeTaken)or 0,tonumber(shootout.AwayTaken)or 0)
	local entry=pens.Rounds[round]or{Round=round,HomeTotal=tonumber(pens.Home)or 0,AwayTotal=tonumber(pens.Away)or 0}
	entry[side]=scored==true
	entry.HomeTotal=tonumber(pens.Home)or 0
	entry.AwayTotal=tonumber(pens.Away)or 0
	entry.Reason=reason
	pens.Rounds[round]=entry
	table.insert(pens.Attempts,{Round=round,Side=side,Scored=scored==true,Reason=reason,HomeTotal=entry.HomeTotal,AwayTotal=entry.AwayTotal})
	shootout.NextAttempt=(tonumber(shootout.ActiveAttempt)or tonumber(shootout.NextAttempt)or 1)+1
	shootout.ShotStartedAt=0
	local defendingSide=side=="Home"and"Away"or"Home"
	local attemptKeeper=getGoalkeeper(session.Teams[defendingSide])
	if attemptKeeper then attemptKeeper:SetAttribute("VTRPenaltyGuessSlot",nil);attemptKeeper:SetAttribute("VTRPenaltyGuessPoint",nil)end
	if session.World and session.World.Ball then
		session.World.Ball:SetAttribute("VTRPenaltyShotActive",nil)
		session.World.Ball:SetAttribute("VTRPostGoalPhysicsUntil",nil)
		session.World.Ball:SetAttribute("VTRWorldPaused",nil)
		session.World.Ball.Anchored=true
		session.World.Ball.AssemblyLinearVelocity=Vector3.zero
		session.World.Ball.AssemblyAngularVelocity=Vector3.zero
	end
	if session.Possession then session.Possession:Reset()end
	if session.OutOfBounds then session.OutOfBounds:Reset()end
	if session.Goals then session.Goals:Unlock()end
	session.Running=false
	session.Phase="PENALTY SHOOTOUT"
	self:_setPlayersFrozen(session,true)
	broadcast(self.State,session,{Type="PenaltyShootout",Phase="RESULT",Ranked=true,Manual=true,ResultSide=side,Scored=scored==true,Reason=reason,Home=session.World.HomeScore.Value,Away=session.World.AwayScore.Value,PenaltyHome=pens.Home,PenaltyAway=pens.Away,Winner=nil,Rounds=pens.Rounds})
	local tutorialAttemptId=session.TutorialAttemptId
	task.delay(1.55,function()
		if not session.Ended and session.PenaltyShootoutStarted==true and session.PenaltyShootoutResolved~=true and self:_tutorialSessionCurrent(session,nil,tutorialAttemptId)then
			self:_beginRankedShootoutAttempt(session)
		end
	end)
end

function Service:_stepRankedPenaltyShootout(session:any)
	local shootout=session.RankedShootout
	if not shootout or shootout.Active~=true or session.PenaltyShootoutResolved==true then return end
	local ball=session.World and session.World.Ball
	local side=tostring(shootout.ActiveSide or"Home")
	local shotStarted=tonumber(shootout.ShotStartedAt)or 0
	local defendingSide=side=="Home"and"Away"or"Home"
	local keeper=getGoalkeeper(session.Teams[defendingSide])
	local owner=session.Possession and session.Possession:GetOwner()or nil
	if owner==keeper or (keeper and keeper:GetAttribute("VTRGoalkeeperHolding")==true)or session.BallService.MotionKind=="Save"then
		self:_completeRankedShootoutAttempt(session,side,false,"Save")
		return
	end
	if not ball then return end
	if shotStarted<=0 and session.BallService and session.BallService.MotionKind=="Shot" and session.BallService:GetLastTouchTeam()==side then
		shotStarted=session.BallService.MotionStarted or os.clock()
		shootout.ShotStartedAt=shotStarted
	end
	if shotStarted<=0 then return end
	local localPosition=session.World.PitchCFrame:PointToObjectSpace(ball.Position)
	local outside=math.abs(localPosition.X)>session.World.Width*.5+2 or math.abs(localPosition.Z)>session.World.Length*.5+2
	local elapsed=os.clock()-shotStarted
	if outside or elapsed>=1 then
		self:_completeRankedShootoutAttempt(session,side,false,"Miss")
	end
end

function Service:_resolveWorldCupKnockoutTiebreak(session:any):boolean
	if not self:_isWorldCupKnockoutTiebreakMatch(session) then
		return false
	end

	if not self:_scoreTied(session) then
		return false
	end

	if session.ExtraTimeStarted~=true then
		return self:_startWorldCupExtraTime(session)
	end

	session.ExtraTimeCompleted=true
	return self:_startWorldCupPenaltyShootout(session)
end

function Service:_penaltyTarget(session:any,shooter:Model,payload:any):(Vector3,string,number)
	local goalSign=tonumber(session.SetPieces and session.SetPieces.RestartGoalSign)or(tostring(shooter:GetAttribute("VTRTeam"))=="Home"and-1 or 1)
	local aim=typeof(payload.AimPosition)=="Vector3"and payload.AimPosition or session.World.Ball.Position
	local slot=PenaltyConfig.NormalizeSlot(payload.PenaltySlot)or PenaltyConfig.SlotFromGoalPoint(session.World.PitchCFrame,session.World.Length,goalSign,aim,session.World.Width)
	local target=PenaltyConfig.PointForSlot(session.World.PitchCFrame,session.World.Length,goalSign,slot,session.World.Width)
	local charge=math.clamp(tonumber(payload.Charge)or .55,0,1)
	shooter:SetAttribute("VTRPenaltySlot",slot)
	shooter:SetAttribute("VTRPenaltyMissHigh",false)
	return target,slot,charge
end

function Service:_setPenaltyKeeperGuess(session:any,defendingSide:string,slot:string?)
	local keeper=getGoalkeeper(session.Teams[defendingSide])
	if not keeper then return end
	local aiOnlyPenalty = session.Setup and session.Setup.WatchMode == true
	if aiOnlyPenalty then
		keeper:SetAttribute("VTRPenaltyUserKeeper", nil)
	end
	local goalSign=tonumber(session.SetPieces and session.SetPieces.RestartGoalSign)or(defendingSide=="Home"and-1 or 1)
	local guess=PenaltyConfig.NormalizeSlot(slot)
	if not guess then
		guess=not aiOnlyPenalty and keeper:GetAttribute("VTRPenaltyUserKeeper")==true and "MIDDLE" or PenaltyConfig.RandomSlot(Random.new())
	end
	keeper:SetAttribute("VTRPenaltyGuessSlot",guess)
	keeper:SetAttribute("VTRPenaltyGuessPoint",PenaltyConfig.PointForSlot(session.World.PitchCFrame,session.World.Length,goalSign,guess,session.World.Width))
end

function Service:_latestPenaltyAim(session:any, taker:Model?): Vector3?
	local source = taker
	local player = nil
	if taker then
		for participant, model in session.TeamControl.Active do
			if model == taker then
				player = participant
				break
			end
		end
	end
	local updated = source and tonumber(source:GetAttribute("VTRPenaltyAimUpdatedAt")) or 0
	if player then
		updated = math.max(updated, tonumber(player:GetAttribute("VTRPenaltyAimUpdatedAt")) or 0)
	end
	if os.clock() - updated > 12 then return nil end
	local x = source and tonumber(source:GetAttribute("VTRPenaltyAimX")) or nil
	local y = source and tonumber(source:GetAttribute("VTRPenaltyAimY")) or nil
	local z = source and tonumber(source:GetAttribute("VTRPenaltyAimZ")) or nil
	if player then
		x = tonumber(player:GetAttribute("VTRPenaltyAimX")) or x
		y = tonumber(player:GetAttribute("VTRPenaltyAimY")) or y
		z = tonumber(player:GetAttribute("VTRPenaltyAimZ")) or z
	end
	if x and y and z then
		return Vector3.new(x, y, z)
	end
	return nil
end

function Service:_releaseAIPenalty(session:any)
	local pending = session.PendingAIPenalty
	local taker = pending and pending.Taker or session.SetPieces and session.SetPieces.RestartTaker
	local aim = self:_latestPenaltyAim(session, taker)
	if aim and taker and taker.Parent then
		local setPieces=session.SetPieces
		local attackingSide=tostring(setPieces and setPieces.RestartTeam or taker:GetAttribute("VTRTeam")or"Away")
		local defendingSide=attackingSide=="Home"and"Away"or"Home"
		local goalSign=tonumber(setPieces and setPieces.RestartGoalSign)or(attackingSide=="Home"and-1 or 1)
		local slot=PenaltyConfig.SlotFromGoalPoint(session.World.PitchCFrame,session.World.Length,goalSign,aim,session.World.Width)
		aim=PenaltyConfig.PointForSlot(session.World.PitchCFrame,session.World.Length,goalSign,slot,session.World.Width)
		taker:SetAttribute("VTRPenaltySlot",slot)
		taker:SetAttribute("VTRPenaltyMissHigh",false)
		local keeper=getGoalkeeper(session.Teams[defendingSide])
		if not keeper or keeper:GetAttribute("VTRPenaltyGuessSlot")==nil then
			self:_setPenaltyKeeperGuess(session,defendingSide,nil)
		end
		session.Possession:ForcePickup(taker)
		local direction = aim - ((taker:FindFirstChild("HumanoidRootPart") :: BasePart).Position)
		session.World.Ball:SetAttribute("VTRPenaltyShotActive",true)
		session.BallService:Kick(taker, "Shot", direction, 1, nil, "Penalty", direction.Magnitude, aim)
		if session.SetPieces and session.SetPieces.ReleaseRestartTaker then session.SetPieces:ReleaseRestartTaker() end
		self:_resumeFinalChanceAfterSetPiece(session)
		session.PendingAIPenalty = nil
		session.OutOfBounds:Reset()
		session.Goals:Unlock()
		session.Phase = "IN PLAY"
		session.AI:SetExternalPhase(nil)
		self:_setPlayersFrozen(session, session.Paused == true)
		if not session.Paused then self:_releasePlayersForLive(session); self:_stabilizePlayers(session) end
		session.Running = true
		self:_syncPositions(session)
		broadcast(self.State, session, {Type = "Phase", Phase = "IN PLAY"})
		return
	end
	local setPieces=session.SetPieces
	local taker=setPieces and setPieces.RestartTaker
	local takerRoot=taker and taker:FindFirstChild("HumanoidRootPart")::BasePart?
	if not taker or not takerRoot then return end
	local attackingSide=tostring(setPieces.RestartTeam or taker:GetAttribute("VTRTeam")or"Away")
	local defendingSide=attackingSide=="Home"and"Away"or"Home"
	local keeper=getGoalkeeper(session.Teams[defendingSide])
	if not keeper or keeper:GetAttribute("VTRPenaltyGuessSlot")==nil then
		self:_setPenaltyKeeperGuess(session,defendingSide,nil)
	end
	local slot=PenaltyConfig.RandomSlot(Random.new())
	local target=PenaltyConfig.PointForSlot(session.World.PitchCFrame,session.World.Length,tonumber(setPieces.RestartGoalSign)or(attackingSide=="Home"and-1 or 1),slot,session.World.Width)
	taker:SetAttribute("VTRPenaltySlot",slot)
	taker:SetAttribute("VTRPenaltyMissHigh",false)
	session.World.Ball.Anchored=false
	setServerNetworkOwner(session.World and session.World.Ball)
	session.Possession:ForcePickup(taker)
	self:_setPieceRunup(session,taker,"Shot")
	session.World.Ball:SetAttribute("VTRPenaltyShotActive",true)
	session.BallService:Kick(taker,"Shot",target-takerRoot.Position,1,nil,"Penalty",(target-takerRoot.Position).Magnitude,target)
	if setPieces.ReleaseRestartTaker then setPieces:ReleaseRestartTaker()end
	self:_resumeFinalChanceAfterSetPiece(session)
	session.PendingAIPenalty=nil
	session.OutOfBounds:Reset();session.Goals:Unlock();session.Phase="IN PLAY";session.AI:SetExternalPhase(nil);self:_setPlayersFrozen(session,session.Paused==true);if not session.Paused then self:_releasePlayersForLive(session);self:_stabilizePlayers(session)end;session.Running=true;self:_syncPositions(session);broadcast(self.State,session,{Type="Phase",Phase="IN PLAY",HoldCutscene=true})
end

function Service:_releaseAIFieldRestart(session:any)
	local setPieces=session.SetPieces
	local taker=setPieces and setPieces.RestartTaker
	local takerRoot=modelRoot(taker)
	if not taker or not takerRoot or not session.World or not session.World.Ball then return end
	session.World.Ball.Anchored=false
	setServerNetworkOwner(session.World and session.World.Ball)
	session.Possession:ForcePickup(taker)
	if session.BallService and session.BallService.Last then session.BallService.Last[taker]={}end
	local mode=setPieces.RestartMode
	local goalSign=tonumber(setPieces.RestartGoalSign)or(tostring(taker:GetAttribute("VTRTeam"))=="Home"and-1 or 1)
	local released=false
	if mode=="DirectShotFreeKick" then
		local goalPosition=session.World.PitchCFrame:PointToWorldSpace(Vector3.new(0,3,goalSign*session.World.Length*.5))
		local freeKickDistance=Vector3.new(goalPosition.X-takerRoot.Position.X,0,goalPosition.Z-takerRoot.Position.Z).Magnitude
		if freeKickDistance<=200 then
			local localTaker=session.World.PitchCFrame:PointToObjectSpace(takerRoot.Position)
			local side=localTaker.X>=0 and -1 or 1
			if math.random()<.5 then side=-side end
			local top=math.random()<.52
			local target=session.World.PitchCFrame:PointToWorldSpace(Vector3.new(side*11,top and 6.2 or 2.45,goalSign*session.World.Length*.5))
			taker:SetAttribute("VTRFreeKickGoalChance",.3)
			taker:SetAttribute("VTRFreeKickGoalChanceUntil",os.clock()+4)
			taker:SetAttribute("VTRFreeKickDirectShot",true)
			taker:SetAttribute("VTRFreeKickShotDistance",freeKickDistance)
			taker:SetAttribute("VTRFreeKickCurve",side*.85)
			taker:SetAttribute("VTRFreeKickLift",top and .75 or -.15)
			if self._setPieceRunup then self:_setPieceRunup(session,taker,"Shot")end
			released=session.BallService:Kick(taker,"Shot",target-takerRoot.Position,.72,nil,nil,nil,target)
			if not released then
				if session.BallService and session.BallService.Last then session.BallService.Last[taker]={}end
				released=session.BallService:Kick(taker,"Shot",target-takerRoot.Position,.72,nil,nil,nil,target)
			end
			if setPieces.ReleaseRestartTaker then setPieces:ReleaseRestartTaker()end
			self:_resumeFinalChanceAfterSetPiece(session)
			session.OutOfBounds:Reset();session.Goals:Unlock();session.Phase="IN PLAY";session.AI:SetExternalPhase(nil);self:_setPlayersFrozen(session,session.Paused==true);if not session.Paused then self:_releasePlayersForLive(session);self:_stabilizePlayers(session)end;session.Running=true;self:_syncPositions(session);broadcast(self.State,session,{Type="Phase",Phase="IN PLAY",HoldCutscene=false})
			return
		end
	end
	local team=tostring(taker:GetAttribute("VTRTeam")or"Home")
	local opponents=session.Teams[team=="Home"and"Away"or"Home"]or{}
	local bestReceiver:Model?=nil
	local bestScore=-math.huge
	local fallbackReceiver:Model?=nil
	local fallbackDistance=math.huge
	for _,candidate in session.Teams[team]or{}do
		if candidate~=taker and candidate:GetAttribute("VTRSentOff")~=true and tostring(candidate:GetAttribute("position")or"")~="GK"then
			local candidateRoot=modelRoot(candidate)
			if candidateRoot then
				local localCandidate=session.World.PitchCFrame:PointToObjectSpace(candidateRoot.Position)
				local localTaker=session.World.PitchCFrame:PointToObjectSpace(takerRoot.Position)
				local distance=(candidateRoot.Position-takerRoot.Position).Magnitude
				local forwardGain=goalSign*(localCandidate.Z-localTaker.Z)
				local nearestOpponent=math.huge
				for _,opponent in opponents do
					local opponentRoot=modelRoot(opponent)
					if opponentRoot then nearestOpponent=math.min(nearestOpponent,(opponentRoot.Position-candidateRoot.Position).Magnitude)end
				end
				local openBonus=math.clamp((nearestOpponent-7)/24,0,1)*34
				local role=tostring(candidate:GetAttribute("position")or"")
				local roleBonus=(role=="ST"or role=="CAM"or role=="CM"or role=="W"or role=="LW"or role=="RW")and 10 or 0
				local shortFreeKickBonus=mode=="DirectShotFreeKick" and distance<58 and 18 or 0
				local score=forwardGain*.18-math.abs(distance-(mode=="DirectShotFreeKick"and 32 or 62))*.22+(tonumber(candidate:GetAttribute("overall"))or 60)*.08+openBonus+roleBonus+shortFreeKickBonus
				if distance>10 and distance<fallbackDistance then
					fallbackDistance=distance
					fallbackReceiver=candidate
				end
				if distance>12 and distance<132 and nearestOpponent>6 and score>bestScore then
					bestScore=score
					bestReceiver=candidate
				end
			end
		end
	end
	bestReceiver=bestReceiver or fallbackReceiver
	local receiverRoot=bestReceiver and modelRoot(bestReceiver)
	if receiverRoot then
		local receiverLocal=session.World.PitchCFrame:PointToObjectSpace(receiverRoot.Position)
		local lead=math.clamp((receiverRoot.Position-takerRoot.Position).Magnitude*.08,3,10)
		local targetLocal=Vector3.new(receiverLocal.X,.15,receiverLocal.Z+goalSign*lead)
		targetLocal=Vector3.new(math.clamp(targetLocal.X,-session.World.Width*.5+8,session.World.Width*.5-8),targetLocal.Y,math.clamp(targetLocal.Z,-session.World.Length*.5+10,session.World.Length*.5-10))
		local target=session.World.PitchCFrame:PointToWorldSpace(targetLocal)
		local offset=target-takerRoot.Position
		local distance=math.max(offset.Magnitude,1)
		local passKind=distance>72 and"Lofted"or"Ground"
		released=session.BallService:Kick(taker,"Pass",offset,math.clamp(distance/(passKind=="Lofted"and 118 or 95),.24,.66),bestReceiver,passKind,distance,target)
		if not released then
			if session.BallService and session.BallService.Last then session.BallService.Last[taker]={}end
			released=session.BallService:Kick(taker,"Pass",offset,.42,bestReceiver,passKind,distance,target)
		end
		if released then
			bestReceiver:SetAttribute("VTRPendingFreeKickReceiveTarget",target)
		end
	end
	if not released then
		if session.BallService and session.BallService.Last then session.BallService.Last[taker]={}end
		released=session.BallService:Clearance(taker,session.World.PitchCFrame:VectorToWorldSpace(Vector3.new(0,0,goalSign)))
	end
	if setPieces.ReleaseRestartTaker then setPieces:ReleaseRestartTaker()end
	self:_resumeFinalChanceAfterSetPiece(session)
	if bestReceiver and bestReceiver.Parent and bestReceiver:GetAttribute("VTRPendingFreeKickReceiveTarget")~=nil then
		local target=bestReceiver:GetAttribute("VTRPendingFreeKickReceiveTarget")
		if typeof(target)=="Vector3"then
			bestReceiver:SetAttribute("VTRReceiveTarget",target)
			bestReceiver:SetAttribute("VTRPreparingReceive",true)
			bestReceiver:SetAttribute("VTRReceiveUntil",os.clock()+4.8)
			bestReceiver:SetAttribute("VTRReceiveLockedAt",os.clock())
			bestReceiver:SetAttribute("AIDebugExpectedPass",true)
			bestReceiver:SetAttribute("AIDebugPassTarget",target)
			bestReceiver:SetAttribute("AIDebugPassKind","FreeKick")
		end
		bestReceiver:SetAttribute("VTRPendingFreeKickReceiveTarget",nil)
	end
	session.OutOfBounds:Reset();session.Goals:Unlock();session.Phase="IN PLAY";session.AI:SetExternalPhase(nil);self:_setPlayersFrozen(session,session.Paused==true);if not session.Paused then self:_releasePlayersForLive(session);self:_stabilizePlayers(session)end;session.Running=true;self:_syncPositions(session);broadcast(self.State,session,{Type="Phase",Phase="IN PLAY",HoldCutscene=false})
end

function Service:_releaseGoalKickClearance(session:any,player:Player?)
	local setPieces=session.SetPieces
	local restartTaker=setPieces and setPieces.RestartTaker
	local active=player and session.TeamControl and session.TeamControl:GetActive(player)or nil
	local taker=(active and active==restartTaker and active)or restartTaker
	if not taker or not taker.Parent then return false end
	local takerRoot=modelRoot(taker)
	if not takerRoot then return false end
	session.World.Ball.Anchored=false
	setServerNetworkOwner(session.World and session.World.Ball)
	session.Possession:ForcePickup(taker)
	local pitch=session.World.PitchCFrame
	local localTaker=pitch:PointToObjectSpace(takerRoot.Position)
	local goalSign=localTaker.Z>=0 and 1 or -1
	local team=tostring(taker:GetAttribute("VTRTeam")or"Home")
	local bestReceiver:Model?=nil
	local bestScore=-math.huge
	local fallback:Model?=nil
	local fallbackScore=-math.huge
	for _,candidate in session.Teams[team]or{}do
		if candidate~=taker and candidate:GetAttribute("VTRSentOff")~=true and tostring(candidate:GetAttribute("position")or"")~="GK"then
			local candidateRoot=modelRoot(candidate)
			if candidateRoot then
				local localCandidate=pitch:PointToObjectSpace(candidateRoot.Position)
				local centerScore=120-math.abs(localCandidate.Z)-math.abs(localCandidate.X)*.38
				local role=tostring(candidate:GetAttribute("position")or"")
				local roleBonus=(role=="CDM"or role=="CM"or role=="CAM"or role=="ST")and 18 or 0
				local rating=(tonumber(candidate:GetAttribute("overall"))or 60)*.08
				local score=centerScore+roleBonus+rating
				if score>fallbackScore then
					fallbackScore=score
					fallback=candidate
				end
				if math.abs(localCandidate.Z)<=session.World.Length*.18 and math.abs(localCandidate.X)<=session.World.Width*.34 and score>bestScore then
					bestScore=score
					bestReceiver=candidate
				end
			end
		end
	end
	bestReceiver=bestReceiver or fallback
	local receiverRoot=bestReceiver and modelRoot(bestReceiver)
	local target:Vector3
	local distance:number
	if receiverRoot then
		local receiverLocal=pitch:PointToObjectSpace(receiverRoot.Position)
		local lead=math.clamp((receiverRoot.Position-takerRoot.Position).Magnitude*.10,8,18)
		local targetLocal=Vector3.new(
			math.clamp(receiverLocal.X,-session.World.Width*.30,session.World.Width*.30),
			3.2,
			math.clamp(receiverLocal.Z-goalSign*lead,-session.World.Length*.12,session.World.Length*.12)
		)
		target=pitch:PointToWorldSpace(targetLocal)
	else
		target=pitch:PointToWorldSpace(Vector3.new(0,3.2,-goalSign*session.World.Length*.06))
	end
	local direction=target-takerRoot.Position
	if direction.Magnitude<1 then direction=pitch:VectorToWorldSpace(Vector3.new(0,0,-goalSign))end
	distance=Vector3.new(direction.X,0,direction.Z).Magnitude
	if session.BallService and session.BallService.Last then session.BallService.Last[taker]={}end
	local shortPass=receiverRoot~=nil and distance<=92
	local passType=shortPass and"Ground"or"Lofted"
	local charge=shortPass and math.clamp(distance/115,.24,.48)or math.clamp(distance/185,.74,.96)
	local released=session.BallService:Kick(taker,"Pass",direction,charge,bestReceiver,passType,distance,target)
	if bestReceiver and released then
		bestReceiver:SetAttribute("VTRReceiveTarget",target)
		bestReceiver:SetAttribute("VTRPreparingReceive",true)
		bestReceiver:SetAttribute("VTRReceiveUntil",os.clock()+5.2)
		bestReceiver:SetAttribute("VTRReceiveLockedAt",os.clock())
	end
	if setPieces and setPieces.ReleaseRestartTaker then setPieces:ReleaseRestartTaker()end
	session.OutOfBounds:Reset();session.Goals:Unlock();session.Phase="IN PLAY";session.AI:SetExternalPhase(nil);self:_setPlayersFrozen(session,session.Paused==true);if not session.Paused then self:_releasePlayersForLive(session);self:_stabilizePlayers(session)end;session.Running=true;self:_syncPositions(session);broadcast(self.State,session,{Type="Phase",Phase="IN PLAY"})
	return true
end

function Service:_releaseAIThrowIn(session:any)
	local setPieces=session.SetPieces
	local taker=setPieces and setPieces.RestartTaker
	local takerRoot=modelRoot(taker)
	if not taker or not takerRoot then return false end
	local team=tostring(taker:GetAttribute("VTRTeam")or"Home")
	local touchSign=session.World.PitchCFrame:PointToObjectSpace(takerRoot.Position).X>=0 and 1 or-1
	local bestTarget:Model?=nil
	local bestDistance=math.huge
	for _,model in session.Teams[team]or{}do
		if model~=taker then
			local root=modelRoot(model)
			if root then
				local distance=(root.Position-takerRoot.Position).Magnitude
				if distance<bestDistance then bestDistance=distance;bestTarget=model end
			end
		end
	end
	local targetRoot=modelRoot(bestTarget)
	local target=targetRoot and targetRoot.Position or takerRoot.Position+session.World.PitchCFrame:VectorToWorldSpace(Vector3.new(-touchSign*24,0,12))
	session.World.Ball.Anchored=false
	setServerNetworkOwner(session.World and session.World.Ball)
	session.Possession:ForcePickup(taker)
	session.BallService:Kick(taker,"Pass",target-takerRoot.Position,.34,bestTarget,"Ground",(target-takerRoot.Position).Magnitude,target)
	if setPieces and setPieces.ReleaseRestartTaker then setPieces:ReleaseRestartTaker()end
	session.OutOfBounds:Reset();session.Goals:Unlock();session.Phase="IN PLAY";session.AI:SetExternalPhase(nil);self:_setPlayersFrozen(session,session.Paused==true);if not session.Paused then self:_releasePlayersForLive(session);self:_stabilizePlayers(session)end;session.Running=true;self:_syncPositions(session);broadcast(self.State,session,{Type="Phase",Phase="IN PLAY"})
	return true
end

local DEBUG_ACTIONS={AITacticsDebug=true,ShootingPracticeTuning=true,DebugCorner=true,DebugFreeKick=true,DebugPenaltyAttack=true,DebugPenaltyDefense=true}
local LIFECYCLE_DIAGNOSTIC_KEYS={"StateConnections","InputConnections","RenderBindings","ActionBindings","TemporaryGuis","TemporaryInstances","Tasks"}
local function latencyBand(seconds:number):string
	if seconds<.08 then return"under80ms"end
	if seconds<.14 then return"80-140ms"end
	if seconds<.22 then return"140-220ms"end
	return"220ms+"
end
local function performanceBand(fps:number):string
	if fps<30 then return"under30"end
	if fps<45 then return"30-44"end
	if fps<60 then return"45-59"end
	return"60+"
end
local function divergenceBand(distance:number):string
	if distance<1 then return"under1"end
	if distance<3 then return"1-3"end
	if distance<6 then return"3-6"end
	return"6+"
end
local function lifecycleDiagnosticTotal(value:any):number
	if type(value)~="table"then return 0 end
	local total=0
	for _,key in LIFECYCLE_DIAGNOSTIC_KEYS do total+=math.clamp(math.floor(tonumber(value[key])or 0),0,128)end
	return total
end
function Service:_debugActionAllowed(session:any,player:Player,actionType:string):boolean
	local now=os.clock()
	session.DebugActionAt=session.DebugActionAt or{}
	local allowed=GameplayDebugPolicy.CanUse(actionType,{OptIn=Workspace:GetAttribute("VTRKickoffDebug")==true,Authorized=DeveloperAccessService.IsAuthorized(player),IsStudio=RunService:IsStudio(),IsPrivateServer=game.PrivateServerId~="",Ranked=session.Ranked==true,WorldCup=worldCupSession(session),ShootingPractice=session.ShootingPractice==true,RateReady=now-(tonumber(session.DebugActionAt[player])or 0)>=.75})
	if allowed then session.DebugActionAt[player]=now;return true end
	if self.Analytics then self.Analytics:TrackOnce(player,tostring(session.World and session.World.Folder.Name or"match")..":"..actionType,"playability_debug_action_rejected",{mode=matchMode(session),actionFamily=actionType})end
	return false
end
function Service:_action(player:Player,payload:any)
	local session=self.Sessions[player]
	if not session or type(payload)~="table"then return end
	local actionType=tostring(payload.Type or"")
	if DEBUG_ACTIONS[actionType]and not self:_debugActionAllowed(session,player,actionType)then return end
	if actionType=="ActionQueueCancelled"or actionType=="MobileActionCancelled"or actionType=="MobileChargeConflictRejected"then
		session.ClientTelemetryAt=session.ClientTelemetryAt or{}
		local now=os.clock();if now-(tonumber(session.ClientTelemetryAt[player])or 0)<.08 then return end;session.ClientTelemetryAt[player]=now
		local eventName=actionType=="ActionQueueCancelled"and"playability_action_queue_cancelled"or actionType=="MobileChargeConflictRejected"and"playability_mobile_charge_conflict_rejected"or"playability_mobile_action_cancelled"
		local family=tostring(payload.ActionFamily or"");if family~="Pass"and family~="Shot"and family~="Clearance"and family~="Ground"and family~="Through"and family~="Lob"then family=""end
		local reason=string.sub(tostring(payload.Reason or"cancelled"),1,32)
		self:_track(session,player,eventName,{cancellationReason=reason,actionFamily=family})
		if actionType=="ActionQueueCancelled"then
			self:_track(session,player,"playability_stale_action_cancelled",{cancellationReason=reason,actionFamily=family})
			if session.TeamControl and session.TeamControl.CancelReceptionQueuedAction then session.TeamControl:CancelReceptionQueuedAction(player,reason,payload.ReceptionContractId,payload.ReceptionRevision) end
		end
		return
	end
	if actionType=="ClientPerformance"then
		if tostring(payload.MatchSessionId or"")~=tostring(session.World and session.World.Folder.Name or"")or session.ClientPerformanceReceived and session.ClientPerformanceReceived[player]then return end
		local fps=tonumber(payload.AverageFPS);local divergence=tonumber(payload.MaxBallDivergence)
		if not fps or fps~=fps or not divergence or divergence~=divergence then return end
		session.ClientPerformanceReceived=session.ClientPerformanceReceived or{};session.ClientPerformanceReceived[player]=true
		fps=math.clamp(fps,1,240);divergence=math.clamp(divergence,0,500)
		local state=session.PlayerState and session.PlayerState[player];if state then state.PerformanceBand=performanceBand(fps)end
		self:_track(session,player,"playability_client_performance",{fpsBand=performanceBand(fps),divergenceBand=divergenceBand(divergence)})
		self:_track(session,player,"playability_ball_divergence",{divergenceBand=divergenceBand(divergence)})
		return
	end
	if actionType=="ClientLifecycleDiagnostics"then
		if tostring(payload.MatchSessionId or"")~=tostring(session.World and session.World.Folder.Name or"")or session.ClientLifecycleReceived and session.ClientLifecycleReceived[player]then return end
		session.ClientLifecycleReceived=session.ClientLifecycleReceived or{};session.ClientLifecycleReceived[player]=true
		local before=lifecycleDiagnosticTotal(payload.Before);local after=lifecycleDiagnosticTotal(payload.After)
		self:_track(session,player,"playability_lifecycle_cleanup",{lifecycleBeforeCount=before,lifecycleAfterCount=after,cleanupResidual=after>0})
		return
	end
	if payload.Type=="RequestMatchState"then
		if session.Ranked~=true then return end
		local sessionId=tostring(session.World and session.World.Folder and session.World.Folder.Name or"")
		if tostring(payload.MatchSessionId or"")~=sessionId then return end
		session.ClientReady[player]=true
		self.State:FireClient(player,rankedStatePayload(session,player,"ClientRequest"))
		if allParticipantsReady(session,"ClientReady")and type(session.ContinueAfterClientReady)=="function"then session.ContinueAfterClientReady()end
		return
	end
	if payload.Type=="ClientReady"then
		if tostring(payload.MatchSessionId or"")~=tostring(session.World and session.World.Folder.Name or"")then return end
		if session.FiveVFive==true or session.Phase=="PRE MATCH"or session.ShootingPractice==true or session.WorldCupTutorial==true then
			session.ClientReady[player]=true
			local state=session.PlayerState and session.PlayerState[player]
			if state then
				local device=tostring(payload.Device or"");state.Device=table.find({"KeyboardMouse","Gamepad","Touch"},device)and device or"Unknown"
				local assist=tostring(payload.ReceiverAssistMode or"");state.ReceiverAssistMode=table.find({"Newcomer","Standard","Manual"},assist)and assist or"Standard"
				local defensive=tostring(payload.DefensiveAutoSwitchMode or"");state.DefensiveAutoSwitchMode=table.find({"Newcomer","Standard","Manual"},defensive)and defensive or"Standard"
				if session.TeamControl and session.TeamControl.SetDefensiveAutoSwitch then session.TeamControl:SetDefensiveAutoSwitch(player,state.DefensiveAutoSwitchMode)end
				local camera=tostring(payload.CameraPreset or"");state.CameraPreset=table.find({"Tactical","Pro","Roblox"},camera)and camera or"Auto"
				local ok,ping=pcall(function()return player:GetNetworkPing()end);state.LatencyBand=ok and latencyBand(math.clamp(tonumber(ping)or 0,0,2))or"Unknown"
			end
			self:_track(session,player,"playability_client_ready",{fullScreenPresentationLayers=math.clamp(math.floor(tonumber(payload.PresentationLayerCount)or 0),0,4)})
		end
		if session.Ranked==true and allParticipantsReady(session,"ClientReady")and type(session.ContinueAfterClientReady)=="function"then session.ContinueAfterClientReady()end
		if session.FiveVFive == true
			and session.Phase == "PRE MATCH"
			and os.clock() >= (tonumber(session.PlayStartupEarliestAt) or math.huge)
			and allParticipantsReady(session, "ClientReady")
			and type(session.StartPlayKickoff) == "function"
		then
			session.StartPlayKickoff(false)
		end
		if session.FiveVFive==true and session.Running==true and session.Phase=="IN PLAY"then
			local ball=session.World and session.World.Ball
			local active=session.TeamControl and session.TeamControl:GetActive(player)or nil
			if active and active.Parent then
				self.State:FireClient(player,{Type="ActivePlayer",Model=active,Name=active:GetAttribute("DisplayName"),Position=active:GetAttribute("position"),Reason="FiveVFiveLive"})
			end
			if ball and ball.Parent then self.State:FireClient(player,{Type="PlayBallReady",Ball=ball,Position=ball.Position})end
			self.State:FireClient(player,{Type="Phase",Phase="IN PLAY"})
			firePlayLiveState(self.State,session,player,"ClientReadyLiveSync")
			local clockPayload=session.Clock and session.Clock:Payload()or nil
			local duration=tonumber(session.Clock and session.Clock.GameDurationSeconds)or 120
			local displaySeconds=session.GoldenGoalActive==true and 0 or math.max(0,duration-(tonumber(clockPayload and clockPayload.GameSeconds)or 0))
			local state=session.PlayerState and session.PlayerState[player]
			self.State:FireClient(player,{Type="Clock",GameSeconds=displaySeconds,Half=clockPayload and clockPayload.Half or 1,AddedMinutes=0,InAddedTime=false,AddedElapsed=0,GoldenGoal=session.GoldenGoalActive==true,GoldenGoalElapsed=session.GoldenGoalActive==true and math.max(0,os.clock()-(tonumber(session.GoldenGoalStartedAt)or os.clock()))or nil,Home=session.World.HomeScore.Value,Away=session.World.AwayScore.Value,Stamina=state and state.Stamina or Config.Stamina.Maximum,Endurance=state and state.Stamina or Config.Stamina.Maximum,SprintActual=state and state.SprintActual==true,SprintLocked=false})
		end
		local function syncRankedLive()
			if session.Ended or session.Ranked~=true or session.Running~=true or session.Phase~="IN PLAY"or player.Parent~=Players then return end
			local active=session.TeamControl and session.TeamControl:GetActive(player)or nil
			self.State:FireClient(player,{Type="RankedLiveState",Ranked=true,MatchSessionId=session.World and session.World.Folder and session.World.Folder.Name,WorldName=session.World and session.World.Folder and session.World.Folder.Name,Ball=session.World and session.World.Ball,Position=session.World and session.World.Ball and session.World.Ball.Position,TeamModels=session.Teams,ActivePlayer=active,PitchCFrame=session.World and session.World.PitchCFrame,PitchWidth=session.World and session.World.Width,PitchLength=session.World and session.World.Length})
			if active and active.Parent then
				self.State:FireClient(player,{Type="ActivePlayer",Model=active,Name=active:GetAttribute("DisplayName"),Position=active:GetAttribute("position"),Reason="RankedLiveSync"})
			end
			self.State:FireClient(player,{Type="Phase",Phase="IN PLAY"})
			local clockPayload=session.Clock and session.Clock:Payload()or{}
			local state=session.PlayerState and session.PlayerState[player]
			self.State:FireClient(player,{Type="Clock",GameSeconds=clockPayload.GameSeconds or 0,Half=clockPayload.Half or 1,AddedMinutes=clockPayload.AddedMinutes or 0,InAddedTime=clockPayload.InAddedTime==true,AddedElapsed=clockPayload.AddedElapsed or 0,Home=session.World.HomeScore.Value,Away=session.World.AwayScore.Value,Stamina=state and state.Stamina or Config.Stamina.Maximum,Endurance=state and state.Stamina or Config.Stamina.Maximum,SprintActual=state and state.SprintActual==true,SprintLocked=false})
		end
		syncRankedLive()
		return
	end
	if payload.Type=="PresentationReady"then
		if tostring(payload.MatchSessionId or"")~=tostring(session.World and session.World.Folder.Name or"")then return end
		if session.PresentationActive==true and session.Phase=="PRE MATCH"then session.PresentationReady[player]=true end
		return
	end
	if payload.Type=="ReplayFinished"then
		self:_ackReplayFinished(session,player,payload.ReplayId)
		return
	end
	if payload.Type=="PrematchSkip"then
		if session.Phase~="PRE MATCH"or session.PrematchSkipped or session.PrematchSkipInProgress then return end
		local unlockAt=tonumber(session.PrematchSkipUnlockAt)or 0
		if os.clock()<unlockAt then
			self.State:FireClient(player,{Type="PrematchSkipLocked",Remaining=math.max(1,math.ceil(unlockAt-os.clock()))})
			return
		end
		local now=os.clock()
		session.PrematchSkipRequestTimes=session.PrematchSkipRequestTimes or{}
		if now-(tonumber(session.PrematchSkipRequestTimes[player])or 0)<.65 then return end
		session.PrematchSkipRequestTimes[player]=now
		session.PrematchSkipVotes=session.PrematchSkipVotes or{}
		session.PrematchSkipVotes[player]=true
		if not session.Ranked then
			self:_skipPrematch(session)
			return
		end
		local ready=true
		local readyCount=0
		local totalCount=0
		for _,participant in session.Players do
			totalCount+=1
			if session.PrematchSkipVotes[participant]then readyCount+=1 else ready=false end
		end
		broadcast(self.State,session,{Type="PrematchSkipQueued",PlayerName=player.Name,Ready=ready,ReadyCount=readyCount,TotalCount=totalCount})
		if ready then self:_skipPrematch(session)end
		return
	end
	if payload.Type=="HalfTimeResume"then
		if not session.HalfTimeBreak then return end
		session.HalfTimeResumeVotes=session.HalfTimeResumeVotes or{}
		session.HalfTimeResumeVotes[player]=true
		local readyCount=0
		for _,participant in session.Players do
			if session.HalfTimeResumeVotes[participant]then readyCount+=1 end
		end
		local ready=VTRSecondHalfNeedsBothReady(readyCount,#session.Players,false)
		broadcast(self.State,session,{Type="HalfTimeResumeVote",PlayerName=player.Name,Ready=ready,ReadyCount=readyCount,PlayerCount=#session.Players})
		if ready then self:_resumeHalfTime(session)end
		return
	end
	if payload.Type=="AITacticsDebug"then
		local side=payload.Side=="Away"and"Away"or"Home"
		local tactics=sanitizeRuntimeTactics(payload.Tactics)
		local formation=tostring(tactics.Formation or"")
		if formation~=""and FormationConfig.Formations[formation]and #(FormationConfig.GetOrder(formation)or{})>=11 then
			session.Formation[side]=FormationService.Build(formation,session.World.Width,session.World.Length)
			if session.AI then
				session.AI.Formations[side]=formation
				if session.AI.Controller and session.AI.Controller.Formations then session.AI.Controller.Formations[side]=formation end
			end
		end
		if session.AI and session.AI.UpdateTactics then session.AI:UpdateTactics(side,tactics)end
		if session.AI and session.AI.ClearTransientPlans then session.AI:ClearTransientPlans(side)end
		for name,value in pairs(tactics.Sliders or{})do
			if type(name)=="string"then workspace:SetAttribute("VTRTactic_"..side.."_"..name,math.clamp(tonumber(value)or 50,0,100))end
		end
		local debug=type(payload.Debug)=="table"and payload.Debug or{}
		for _,group in{"Width","Depth","Press","Passing","Runs","Shape","Keeper"}do
			workspace:SetAttribute("TacticalDebug"..group,debug[group]==true)
		end
		workspace:SetAttribute("TacticalDebug",debug.Width==true or debug.Depth==true or debug.Press==true or debug.Passing==true or debug.Runs==true or debug.Shape==true or debug.Keeper==true)
		self.State:FireClient(player,{Type="AITacticsDebugApplied",Side=side,Tactics=tactics})
		return
	end
	if payload.Type=="ShootingPracticeTuning" and session.ShootingPractice then
		self:_applyShootingPracticeTuning(session,payload.Tuning)
		return
	end
	if payload.Type=="ShootingPracticeReset" and session.ShootingPractice then
		if developmentAccess(player)and not session.Ranked and not worldCupSession(session)then self:_applyShootingPracticeTuning(session,payload.Tuning)end
		self:_resetShootingPractice(session,"MANUAL")
		return
	end
	if payload.Type=="SecondHalfWatchdogReset"then
		self:_watchdogResetSecondHalf(session,player)
		return
	end
	if payload.Type=="HalfTimePresentationReady"then
		if not session.HalfTimeBreak then return end
		session.HalfTimePresentationReady=session.HalfTimePresentationReady or{}
		session.HalfTimePresentationReady[player]=true
		local ready=true
		for _,participant in session.Players do if not session.HalfTimePresentationReady[participant]then ready=false;break end end
		if ready then self:_resumeHalfTime(session)end
		return
	end
	if payload.Type=="CampaignManagerApply"then
		if not session.CampaignAscension or not session.Setup or session.Setup.WatchMode~=true then return end
		local manager=session.CampaignManager
		if type(manager)~="table"then return end
		local now=os.clock()
		if now-(tonumber(manager.LastActionAt)or 0)<.35 then return end
		local changes=type(payload.Changes)=="table"and payload.Changes or{}
		local half=session.Clock and session.Clock:Payload().Half or 1
		local afterHalf=half>=2 or session.HalfTimeBreak==true or session.ExtraTimeStarted==true
		local applied=false
		local recordedAction="Mentality"
		local instructionChanged=false
		local function supportedFormation(name:string):boolean
			if not FormationConfig.Formations[name]then return false end
			return #(FormationConfig.GetOrder(name)or{})>=11
		end
		local formation=tostring(changes.Formation or manager.CurrentFormation or"")
		if formation~=""and supportedFormation(formation)and manager.CurrentFormation~=formation then
			session.Formation.Home=FormationService.Build(formation,session.World.Width,session.World.Length)
			if session.AI then
				session.AI.Formations.Home=formation
				if session.AI.Controller and session.AI.Controller.Formations then session.AI.Controller.Formations.Home=formation end
			end
			manager.CurrentFormation=formation
			applied=true
			recordedAction="Formation"
		end
		local preset=tostring(changes.TacticalPreset or changes.QuickTactic or manager.CurrentTacticalPreset or manager.CurrentQuickTactic or"balanced_control")
		if not AITacticConfig.IsKnown(preset)then preset="balanced_control"end
		local sliders={}
		if type(manager.CurrentSliders)=="table"then
			for _,name in AITacticConfig.SliderNames do
				local value=tonumber(manager.CurrentSliders[name])
				if value then sliders[name]=math.clamp(value,0,100)end
			end
		end
		if type(changes.Sliders)=="table"then
			for _,name in AITacticConfig.SliderNames do
				local value=tonumber(changes.Sliders[name])
				if value and value==value and value~=math.huge and value~=-math.huge then sliders[name]=math.clamp(value,0,100)end
			end
		end
		local mentality=tostring(changes.Mentality or manager.CurrentMentality or"Balanced")
		if mentality=="Defensive"then mentality="Defend"end
		if mentality=="Attacking"then mentality="Attack"end
		if not table.find({"Balanced","Attack","Defend"},mentality)then mentality="Balanced"end
		if mentality=="Defend"then
			sliders.RiskLevel=math.min(tonumber(sliders.RiskLevel)or 35,35)
			sliders.DefensiveDepth=math.min(tonumber(sliders.DefensiveDepth)or 40,40)
			sliders.PressingIntensity=math.min(tonumber(sliders.PressingIntensity)or 45,45)
		elseif mentality=="Attack"then
			sliders.RiskLevel=math.max(tonumber(sliders.RiskLevel)or 70,70)
			sliders.DefensiveDepth=math.max(tonumber(sliders.DefensiveDepth)or 62,62)
			sliders.PressingIntensity=math.max(tonumber(sliders.PressingIntensity)or 68,68)
		end
		local tactics=sanitizeRuntimeTactics({PresetId=preset,Sliders=sliders,Custom=true})
		local tacticChanged=manager.CurrentTacticalPreset~=tactics.PresetId or manager.CurrentMentality~=mentality or manager.CurrentQuickTactic~=changes.QuickTactic
		if not tacticChanged and type(manager.CurrentSliders)=="table"then
			for _,name in {"AttackingWidth","DefensiveDepth","PressingIntensity"}do
				if math.floor((tonumber(manager.CurrentSliders[name])or-1)+.5)~=math.floor((tonumber(tactics.Sliders[name])or-1)+.5)then tacticChanged=true;break end
			end
		else
			tacticChanged=true
		end
		if tacticChanged then
			if session.AI and session.AI.UpdateTactics then session.AI:UpdateTactics("Home",tactics)end
			manager.CurrentTacticalPreset=tactics.PresetId
			manager.CurrentQuickTactic=changes.QuickTactic
			manager.CurrentMentality=mentality
			manager.CurrentSliders={AttackingWidth=tactics.Sliders.AttackingWidth,DefensiveDepth=tactics.Sliders.DefensiveDepth,PressingIntensity=tactics.Sliders.PressingIntensity}
			manager.CurrentTactics=tactics
			applied=true
			if recordedAction~="Formation"then recordedAction="Mentality"end
		end
		if type(changes.PlayerInstructions)=="table"then
			local instructionSnapshot
			instructionChanged,instructionSnapshot=applyLiveInstructions(session.Teams and session.Teams.Home,changes.PlayerInstructions)
			manager.CurrentPlayerInstructions=instructionSnapshot
			if instructionChanged then
				applied=true
				if recordedAction~="Formation"and not tacticChanged then recordedAction="PlayerInstructions"end
			end
		elseif manager.CurrentPlayerInstructions==nil then
			manager.CurrentPlayerInstructions=snapshotLiveInstructions(session.Teams and session.Teams.Home)
		end
		if applied then
			if self.CampaignAscension then
				self.CampaignAscension:RecordManagerInteraction(player,session,recordedAction,{AfterHalf=afterHalf})
			else
				manager.LastActionAt=now
			end
			self.State:FireClient(player,{Type="CampaignManagerState",Manager=table.clone(manager),Objective=session.Setup.AscensionObjective,AppliedTactics=manager.CurrentTactics})
		else
			self:_track(session,player,"playability_manager_input_error",{actionFamily="CampaignManagerApply"})
		end
		return
	end
	if payload.Type=="CampaignManagerAction"then
		if not session.CampaignAscension or not session.Setup or session.Setup.WatchMode~=true then return end
		local manager=session.CampaignManager
		if type(manager)~="table"then return end
		local now=os.clock()
		if now-(tonumber(manager.LastActionAt)or 0)<.35 then return end
		local action=tostring(payload.Action or"")
		local half=session.Clock and session.Clock:Payload().Half or 1
		local afterHalf=half>=2 or session.HalfTimeBreak==true or session.ExtraTimeStarted==true
		local applied=false
		if action=="Mentality"then
			local mentality=tostring(payload.Value or"")
			local aliases={Balanced="Balanced",Attack="High Press",Defend="Low Block",["High Press"]="High Press",["Counter Attack"]="Counter Attack"}
			local identity=aliases[mentality]
			if identity and manager.CurrentMentality~=mentality then
				local tactics=sanitizeRuntimeTactics({Identity=identity})
				if session.AI and session.AI.UpdateTactics then session.AI:UpdateTactics("Home",tactics)end
				manager.CurrentMentality=mentality
				applied=true
			end
		elseif action=="Formation"then
			local formation=tostring(payload.Value or"")
			if FormationConfig.Formations[formation]and #(FormationConfig.GetOrder(formation)or{})>=11 and manager.CurrentFormation~=formation then
				session.Formation.Home=FormationService.Build(formation,session.World.Width,session.World.Length)
				if session.AI then
					session.AI.Formations.Home=formation
					if session.AI.Controller and session.AI.Controller.Formations then session.AI.Controller.Formations.Home=formation end
				end
				manager.CurrentFormation=formation
				applied=true
			end
		elseif action=="HalftimeInstruction"and afterHalf and manager.HalftimeInstructionApplied~=true then
			local instruction=tostring(payload.Value or"Balanced")
			if table.find({"Balanced","Attack","Defend","High Press","Counter Attack"},instruction)then
				local aliases={Balanced="Balanced",Attack="High Press",Defend="Low Block",["High Press"]="High Press",["Counter Attack"]="Counter Attack"}
				local tactics=sanitizeRuntimeTactics({Identity=aliases[instruction]})
				if session.AI and session.AI.UpdateTactics then session.AI:UpdateTactics("Home",tactics)end
				manager.HalftimeInstructionApplied=true
				manager.CurrentHalftimeInstruction=instruction
				applied=true
			end
		end
		if applied then
			local recorded=self.CampaignAscension and self.CampaignAscension:RecordManagerInteraction(player,session,action,{AfterHalf=afterHalf})
			if recorded then self.State:FireClient(player,{Type="CampaignManagerState",Manager=table.clone(manager),Objective=session.Setup.AscensionObjective})end
		else
			self:_track(session,player,"playability_manager_input_error",{actionFamily=action})
		end
		return
	end
	if session.WorldCupTutorial==true and payload.Type=="TutorialReady"then
		self:_handleWorldCupTutorialAction(session,player,payload)
		return
	end
	if session.WorldCupTutorial==true and session.GuidedTutorialFlow==true then
		local stage=tonumber(session.TutorialStage)or 0
		local action=tostring(payload.Type or"")
		local operational=action=="Pause"or action=="Forfeit"
		local allowed=operational
		if stage==1 then
			allowed=allowed or action=="Move"or action=="Sprint"
		elseif stage==2 then
			allowed=allowed or action=="Pass"or action=="Move"or action=="Sprint"
			if action=="Pass"then payload.PassType="Ground"end
		elseif stage==3 then
			allowed=allowed or action=="Shot"or action=="Move"or action=="Sprint"or action=="ShootingFocus"
		elseif stage==4 then
			allowed=allowed or action=="Switch"or action=="Tackle"or action=="Move"or action=="Sprint"
		end
		if not allowed then return end
	elseif session.WorldCupTutorial==true and session.TutorialStage==1 and payload.Type~="Move"and payload.Type~="Sprint"then
		return
	elseif session.WorldCupTutorial==true and session.TutorialStage==2 then
		if payload.Type~="Pass"and payload.Type~="Move"then return end
		if payload.Type=="Pass"then
			payload.ManualAim=nil
			payload.TutorialReceiverAssist=true
			payload.ReceiverAssistMode="Standard"
			payload.AutoSwitch="Standard"
		end
	elseif session.WorldCupTutorial==true and session.TutorialStage==3 and(payload.Type=="Pass"or payload.Type=="CallPass"or payload.Type=="Clearance")then
		return
	end
	if session.ShootingPractice and payload.Type~="Shot"and payload.Type~="Move"and payload.Type~="Sprint"and payload.Type~="ReceiverAssistOverride"and payload.Type~="Pause"and payload.Type~="Forfeit"then
		return
	end
	if session.ShootingPractice and payload.Type=="Shot"then
		payload.PracticeShotTarget=true
	end
	if session.WorldCupTutorial==true and payload.Type=="Shot"then
		payload.Charge=math.clamp(tonumber(payload.Charge)or.58,.35,1)
		payload.GoalTarget=true
		local goalSign=tonumber(session.TutorialShootingGoalSign)or -1
		if session.World then
			local rectangle=GoalModelResolver.ResolveByAttackSign(goalSign,session.World.PitchCFrame,session.World.Width,session.World.Length)
			local aim=typeof(payload.AimPosition)=="Vector3"and payload.AimPosition or nil
			local offset=aim and(aim-rectangle.PlanePoint)or Vector3.zero
			local width=rectangle.RightBound-rectangle.Left
			local horizontal=aim and offset:Dot(rectangle.Right)or(rectangle.Left+width*.5)
			local vertical=aim and offset:Dot(rectangle.Up)or math.max(2.4,(rectangle.Top-rectangle.Bottom)*.38)
			horizontal=math.clamp(horizontal,rectangle.Left+2.1,rectangle.RightBound-2.1)
			vertical=math.clamp(vertical,rectangle.Bottom+1.4,rectangle.Top-1.2)
			payload.AimPosition=rectangle.PlanePoint+rectangle.Right*horizontal+rectangle.Up*vertical
		end
	end
	if session.Setup and session.Setup.WatchMode==true and payload.Type~="Pause"and payload.Type~="Forfeit"and payload.Type~="ManualSubstitution"then return end
	if session.FiveVFive==true and session.LocalPausedPlayers and session.LocalPausedPlayers[player] and payload.Type~="Pause"and payload.Type~="Forfeit"then return end
	if session.Paused and payload.Type~="Pause"and payload.Type~="Forfeit"and payload.Type~="ManualSubstitution"then return end
	if session.SetPieces and session.SetPieces:HandleAction(player,payload)then return end
	if payload.Type=="DebugCorner"then
		if session.Running then local ballLocal=session.World.PitchCFrame:PointToObjectSpace(session.World.Ball.Position);local x=ballLocal.X>=0 and session.World.Width*.5+2 or-session.World.Width*.5-2;local location=session.World.PitchCFrame:PointToWorldSpace(Vector3.new(x,.2,-session.World.Length*.5-2));self:_startSetPiece(session,"Corner","Home",location)end
		return
	end
	if payload.Type=="DebugFreeKick"then
		if session.Running or session.Phase=="IN PLAY"then
			local side=session.PlayerSides[player]or"Home"
			local active=session.TeamControl and session.TeamControl:GetActive(player)or nil
			if active and active:GetAttribute("position")=="GK"then active=nil end
			local sign=side=="Home"and-1 or 1
			local location=session.World.PitchCFrame:PointToWorldSpace(Vector3.new(0,.2,sign*(session.World.Length*.5-132)))
			self:_startSetPiece(session,"FreeKick",side,location,active)
		end
		return
	end
	if payload.Type=="DebugPenaltyAttack"then
		if session.Running or session.Phase=="IN PLAY"then
			local side=session.PlayerSides[player]or"Home"
			local sign=side=="Home"and-1 or 1
			if session.Clock and session.Clock.Payload and (session.Clock:Payload().Half or 1)>=2 then sign=-sign end
			local spot=session.World.PitchCFrame:PointToWorldSpace(Vector3.new(0,.2,sign*(session.World.Length*.5-12)))
			self:_startSetPiece(session,"Penalty",side,spot)
		end
		return
	end
	if payload.Type=="DebugPenaltyDefense"then
		if session.Running or session.Phase=="IN PLAY"then
			local playerSide=session.PlayerSides[player]or"Home"
			local attackingSide=playerSide=="Home"and"Away"or"Home"
			local sign=attackingSide=="Home"and-1 or 1
			if session.Clock and session.Clock.Payload and (session.Clock:Payload().Half or 1)>=2 then sign=-sign end
			local spot=session.World.PitchCFrame:PointToWorldSpace(Vector3.new(0,.2,sign*(session.World.Length*.5-12)))
			self:_startSetPiece(session,"Penalty",attackingSide,spot)
			local keeper=getGoalkeeper(session.Teams[playerSide])
			if keeper then
				session.TeamControl:SetActive(player,keeper,"PenaltyDefense")
				keeper:SetAttribute("VTRPenaltyUserKeeper",true)
				local goalPosition=session.World.PitchCFrame:PointToWorldSpace(Vector3.new(0,3,sign*session.World.Length*.5))
				self.State:FireClient(player,{Type="ActivePlayer",Model=keeper,Name=keeper:GetAttribute("DisplayName"),Position=keeper:GetAttribute("position"),Reason="PenaltyDefense",PenaltyLocation=session.World.Ball.Position,GoalPosition=goalPosition,GoalSign=sign})
			end
			session.PendingAIPenalty={Player=player,AttackingSide=attackingSide,DefendingSide=playerSide,At=os.clock()+2.35}
		end
		return
	end
	if payload.Type=="Pause"then
		if session.FiveVFive==true then
			return
		end
		if payload.Active==true then
			if session.Ranked and session.Running and session.Phase=="IN PLAY"then
				local queueVotes=session.PauseQueueVotes or{}
				session.PauseQueueVotes=queueVotes
				local queued=queueVotes[player]==true
				if queued then queueVotes[player]=nil else queueVotes[player]=true end
				local requester=session.PauseRequestedBy
				if not requester or queueVotes[requester]~=true then requester=nil end
				local allQueued=true
				local participantCount=0
				for _,participant in session.Players do
					participantCount+=1
					if queueVotes[participant]then
						requester=requester or participant
					else
						allQueued=false
					end
				end
				session.PauseQueued=requester~=nil
				session.PauseRequestedBy=requester
				broadcast(self.State,session,{Type="PauseQueue",Queued=not queued,PlayerName=player.Name})
				if not queued and allQueued and participantCount>=2 then
					self:_openPause(session,requester)
				end
			else
				self:_openPause(session,player)
			end
		else
			if session.Paused then
				session.PauseResumeVotes=session.PauseResumeVotes or{}
				session.PauseResumeVotes[player]=true
				local ready=true
				for _,participant in session.Players do
					if not session.PauseResumeVotes[participant] then ready=false;break end
				end
				broadcast(self.State,session,{Type="PauseResumeVote",PlayerName=player.Name,Ready=ready})
				if ready then self:_resumePause(session)end
			else
				local queueVotes=session.PauseQueueVotes or{}
				queueVotes[player]=nil
				session.PauseQueueVotes=queueVotes
				local requester=session.PauseRequestedBy
				if not requester or queueVotes[requester]~=true then requester=nil end
				for _,participant in session.Players do
					if queueVotes[participant]then requester=requester or participant end
				end
				session.PauseQueued=requester~=nil
				session.PauseRequestedBy=requester
				broadcast(self.State,session,{Type="PauseQueue",Queued=false,PlayerName=player.Name})
			end
		end
		return
	end
	if payload.Type=="Forfeit"then
		if session.FiveVFive==true and self:_fiveVFiveTeamSize(session)>1 then
			self:_detachFiveVFivePlayer(session,player,"Leave",true)
			return
		elseif session.Ranked then
			self:_applyRankedForfeit(session,player,"Forfeit")
		else
			local side=session.PlayerSides[player]or"Home";local opponentSide=side=="Home"and"Away"or"Home"
			if opponentSide=="Home"then session.World.HomeScore.Value=math.max(session.World.HomeScore.Value,session.World.AwayScore.Value+3)else session.World.AwayScore.Value=math.max(session.World.AwayScore.Value,session.World.HomeScore.Value+3)end
			session.ForfeitBy=player.UserId
			session.ForfeitReason="Forfeit"
		end
		self:EndMatch(session.StepOwner,true)
		return
	end
	if session.FiveVFive==true then
		if payload.Type=="Pass"then
			local requested=tostring(payload.PassType or"Ground")
			if requested=="Lob"or requested=="Lofted"or requested=="ManualLobbed"then
				payload.PassType="Lofted"
			else
				payload.PassType="Ground"
			end
			payload.ManualAim=true
		elseif payload.Type~="Move"and payload.Type~="Sprint"and payload.Type~="Shot"and payload.Type~="Tackle"and payload.Type~="SlideTackle"and payload.Type~="ReceiverAssistOverride"then
			return
		end
	end
	if payload.Type=="ManualSubstitution"then
		local accepted,message,request=StoppageSubstitutionService.Request(session,player,payload)
		self.State:FireClient(player,{Type=accepted and"SubstitutionQueued"or"SubstitutionCancelled",Message=accepted and"SUBSTITUTION QUEUED FOR THE NEXT STOPPAGE"or string.upper(message),Outgoing=request and request.OutgoingName or payload.OutgoingName,Incoming=request and session.BenchData[request.Side][request.BenchIndex]and(session.BenchData[request.Side][request.BenchIndex].displayName or session.BenchData[request.Side][request.BenchIndex].Name)or nil})
		return
	end
	if payload.Type=="ManualPositionSwap"then
		local side=session.PlayerSides[player]or"Home"
		local modelA=payload.ModelA
		local modelB=payload.ModelB
		if typeof(modelA)~="Instance"or typeof(modelB)~="Instance"or not modelA:IsA("Model")or not modelB:IsA("Model")then return end
		if modelA:GetAttribute("VTRTeam")~=side or modelB:GetAttribute("VTRTeam")~=side then return end
		local posA=tostring(modelA:GetAttribute("position")or"--")
		local posB=tostring(modelB:GetAttribute("position")or"--")
		local indexA=tonumber(modelA:GetAttribute("VTRIndex"))or 0
		local indexB=tonumber(modelB:GetAttribute("VTRIndex"))or 0
		modelA:SetAttribute("position",posB)
		modelB:SetAttribute("position",posA)
		modelA:SetAttribute("VTRIndex",indexB)
		modelB:SetAttribute("VTRIndex",indexA)
		broadcast(self.State,session,{Type="Info",Message="Positions swapped",Important=false})
		if session.TeamControl:GetActive(player)==modelA then self.State:FireClient(player,{Type="ActivePlayer",Model=modelA,Name=modelA:GetAttribute("DisplayName"),Position=modelA:GetAttribute("position"),Reason="PositionSwap"})
		elseif session.TeamControl:GetActive(player)==modelB then self.State:FireClient(player,{Type="ActivePlayer",Model=modelB,Name=modelB:GetAttribute("DisplayName"),Position=modelB:GetAttribute("position"),Reason="PositionSwap"})end
		return
	end
	if payload.Type=="ReceiverAssistOverride"then
		if session.TeamControl and session.TeamControl.SetManualReceiveOverride then
			session.TeamControl:SetManualReceiveOverride(player,payload.Active==true,payload.ReceptionContractId,payload.ReceptionRevision,payload.ReceptionClientTime)
		end
		return
	end
	if payload.Type=="PenaltyGuess"and session.RankedShootout and session.RankedShootout.Active==true then
		local payloadAttempt=tonumber(payload.PenaltyAttempt)
		if payloadAttempt and payloadAttempt~=tonumber(session.RankedShootout.ActiveAttempt)then return end
		local activeSide=tostring(session.RankedShootout.ActiveSide or"")
		local defendingSide=activeSide=="Home"and"Away"or"Home"
		local playerSide=session.PlayerSides[player]or"Home"
		local shotStarted=tonumber(session.RankedShootout.ShotStartedAt)or 0
		if playerSide==defendingSide and(shotStarted<=0 or os.clock()-shotStarted<=.16)then
			local goalSign=tonumber(session.SetPieces and session.SetPieces.RestartGoalSign)or(defendingSide=="Home"and-1 or 1)
			local aim=typeof(payload.AimPosition)=="Vector3"and payload.AimPosition or session.World.Ball.Position
			local slot=PenaltyConfig.NormalizeSlot(payload.PenaltySlot)or PenaltyConfig.SlotFromGoalPoint(session.World.PitchCFrame,session.World.Length,goalSign,aim,session.World.Width)
			self:_setPenaltyKeeperGuess(session,defendingSide,slot)
		end
		return
	end
	if not session.Running and not session.Paused and (session.Phase=="Kickoff"or session.Phase=="FreeKick"or session.Phase=="Penalty"or session.Phase=="GoalKick"or session.Phase=="ThrowIn") then
		local releaseAction=payload.Type=="Pass"or payload.Type=="Shot"or payload.Type=="Clearance"or payload.Type=="PenaltyGuess"
		if releaseAction then
			local restartTeam=session.SetPieces and session.SetPieces.RestartTeam
			local playerSide=session.PlayerSides[player]or"Home"
			local penaltyKeeperAction=session.Phase=="Penalty" and (payload.Type=="PenaltyGuess" or payload.Type=="Shot") and restartTeam and playerSide~=restartTeam
			if restartTeam and playerSide~=restartTeam and not penaltyKeeperAction then
				self.State:FireClient(player,{Type="Info",Message="Opponent set piece. Waiting for their decision.",Important=true})
				return
			end
			if session.Phase=="Kickoff"and payload.Type~="Pass"then
				self.State:FireClient(player,{Type="Info",Message="PASS TO TAKE KICKOFF",Important=true})
				return
			end
			if session.Phase=="Penalty" and payload.Type=="PenaltyGuess" then
				local defendingSide=session.PlayerSides[player]or"Home"
				local goalSign=tonumber(session.SetPieces and session.SetPieces.RestartGoalSign)or(defendingSide=="Home"and-1 or 1)
				local aim=typeof(payload.AimPosition)=="Vector3"and payload.AimPosition or session.World.Ball.Position
				local slot=PenaltyConfig.NormalizeSlot(payload.PenaltySlot)or PenaltyConfig.SlotFromGoalPoint(session.World.PitchCFrame,session.World.Length,goalSign,aim,session.World.Width)
				self:_setPenaltyKeeperGuess(session,defendingSide,slot)
				self.State:FireClient(player,{Type="Info",Message="Keeper dive: "..string.gsub(slot,"_"," "),Important=false})
				return
			end
			if session.Phase=="FreeKick" and session.SetPieces and session.SetPieces.RestartMode=="LongFreeKick" and payload.Type~="Pass" then
				self.State:FireClient(player,{Type="Info",Message="Long free kick: choose a pass target.",Important=true})
				return
			end
			local before=session.BallService.MotionStarted
			local restartMode=session.SetPieces and session.SetPieces.RestartMode or nil
			local restartActive=session.TeamControl:GetActive(player)
			if session.Phase=="FreeKick" and restartMode=="DirectShotFreeKick" then
				restartMode="DirectShotFreeKick"
				payload.Type="Shot"
				payload.GoalTarget=true
				if typeof(payload.AimPosition)~="Vector3" and restartActive and restartActive:FindFirstChild("HumanoidRootPart") then
					local goalSign=tonumber(session.SetPieces and session.SetPieces.RestartGoalSign)or(tostring(restartActive:GetAttribute("VTRTeam"))=="Home"and-1 or 1)
					payload.AimPosition=session.World.PitchCFrame:PointToWorldSpace(Vector3.new(0,3.5,goalSign*session.World.Length*.5))
				end
			end
			if session.Phase=="GoalKick"and payload.Type~="Pass"then
				self:_releaseGoalKickClearance(session,player)
				return
			end
			if session.Phase=="Penalty" and payload.Type=="Shot" and os.clock() < (tonumber(session.PenaltyActionLockedUntil) or 0) then
				self.State:FireClient(player,{Type="Info",Message="WAIT FOR THE WHISTLE",Important=false})
				return
			end
			if session.Phase=="Penalty" and payload.Type=="Shot" and session.SetPieces and session.SetPieces.RestartTaker and restartActive~=session.SetPieces.RestartTaker then
				local defendingSide=session.PlayerSides[player]or"Home"
				local goalSign=tonumber(session.SetPieces.RestartGoalSign)or(defendingSide=="Home"and-1 or 1)
				local aim=typeof(payload.AimPosition)=="Vector3"and payload.AimPosition or session.World.Ball.Position
				local slot=PenaltyConfig.NormalizeSlot(payload.PenaltySlot)or PenaltyConfig.SlotFromGoalPoint(session.World.PitchCFrame,session.World.Length,goalSign,aim,session.World.Width)
				self:_setPenaltyKeeperGuess(session,defendingSide,slot)
				self.State:FireClient(player,{Type="Info",Message="Keeper dive: "..string.gsub(slot,"_"," "),Important=false})
				return
			end
			if restartMode=="DirectShotFreeKick" and restartActive and payload.Type=="Shot" then
				restartActive:SetAttribute("VTRFreeKickCurve",math.clamp(tonumber(payload.FreeKickCurve) or 0,-2.5,2.5))
				restartActive:SetAttribute("VTRFreeKickLift",math.clamp(tonumber(payload.FreeKickLift) or 0,-2.5,2.5))
			end
			if session.Phase=="Penalty" and restartActive and payload.Type=="Shot"then
				local target,slot,charge=self:_penaltyTarget(session,restartActive,payload)
				local defendingSide=tostring(restartActive:GetAttribute("VTRTeam"))=="Home"and"Away"or"Home"
				local keeper=getGoalkeeper(session.Teams[defendingSide])
				if not keeper or keeper:GetAttribute("VTRPenaltyGuessSlot")==nil then self:_setPenaltyKeeperGuess(session,defendingSide,nil)end
				payload.AimPosition=target
				payload.GoalTarget=true
				payload.PenaltySlot=slot
				payload.Charge=charge
			end
			if session.Phase=="FreeKick" or session.Phase=="Penalty" then
				self:_setPieceRunup(session,restartActive,payload.Type)
			end
			if session.Phase=="Penalty" and payload.Type=="Shot"then
				session.World.Ball:SetAttribute("VTRPenaltyShotActive",true)
			end
			if restartMode=="DirectShotFreeKick" and payload.Type=="Shot" then
				self:_jumpFreeKickWall(session)
			end
			local actionBall=syncSessionBall(session)
			if not actionBall then return end
			actionBall.Anchored=false
			session.TeamControl:Handle(player,payload)
			local released=session.BallService.MotionStarted~=before and (session.BallService.MotionKind=="Pass"or session.BallService.MotionKind=="Shot"or session.BallService.MotionKind=="Clearance")
			if released and session.PenaltyShootoutStarted==true and session.PenaltyShootoutResolved~=true and session.RankedShootout and session.Phase=="Penalty" and payload.Type=="Shot"then
				session.RankedShootout.ShotStartedAt=os.clock()
			end
			if not released then
				local active=session.TeamControl:GetActive(player)
				local activeRoot=active and active:FindFirstChild("HumanoidRootPart")::BasePart?
				local aimPosition=typeof(payload.AimPosition)=="Vector3"and payload.AimPosition or nil
				local direction=typeof(payload.Direction)=="Vector3"and payload.Direction or nil
				if active and activeRoot and session.Possession:GetOwner()~=active then session.Possession:ForcePickup(active)end
				if active and activeRoot and payload.Type=="Pass"then
					local target=aimPosition or(direction and activeRoot.Position+direction.Unit*42)or(activeRoot.Position+activeRoot.CFrame.LookVector*42)
					local offset=target-activeRoot.Position
					if offset.Magnitude>1 then session.BallService:Kick(active,"Pass",offset,tonumber(payload.Charge)or .25,nil,"Manual",offset.Magnitude,target)end
				elseif active and activeRoot and payload.Type=="Shot"then
					local target=aimPosition
					local offset=target and(target-activeRoot.Position)or direction
					if offset and offset.Magnitude>.1 then
						if session.FiveVFive==true then session.BallService:Kick(active,"Shot",offset,tonumber(payload.Charge)or .55,nil,nil,nil,target)
						elseif payload.GoalTarget~=true then session.BallService:LowClearance(active,offset,tonumber(payload.Charge)or .45)
						else session.BallService:Kick(active,"Shot",offset,tonumber(payload.Charge)or .55,nil,nil,nil,target)end
					end
				elseif active and payload.Type=="Clearance"then
					local side=tostring(active:GetAttribute("VTRTeam")or"Home");local sign=side=="Home"and-1 or 1
					session.BallService:Clearance(active,session.World.PitchCFrame:VectorToWorldSpace(Vector3.new(0,0,sign)))
				end
				released=session.BallService.MotionStarted~=before and (session.BallService.MotionKind=="Pass"or session.BallService.MotionKind=="Shot"or session.BallService.MotionKind=="Clearance")
			end
			if not released and session.Ranked==true and session.Phase=="Kickoff" and payload.Type=="Pass" then
				released=self:_forceRankedKickoffPass(session,"RankedKickoffPlayerPassFallback")
			end
			if released then
				if session.SetPieces and session.SetPieces.ReleaseRestartTaker then session.SetPieces:ReleaseRestartTaker()end
				if session.Phase=="FreeKick"or session.Phase=="Penalty"then self:_resumeFinalChanceAfterSetPiece(session)end
				session.OutOfBounds:Reset();session.Goals:Unlock();session.Phase="IN PLAY";session.AI:SetExternalPhase(nil);self:_setPlayersFrozen(session,session.Paused==true);if not session.Paused then self:_releasePlayersForLive(session);self:_stabilizePlayers(session);task.delay(.18,function()if not session.Ended and session.Running then self:_releasePlayersForLive(session);self:_stabilizePlayers(session)end end)end;session.Running=true;self:_syncPositions(session);broadcast(self.State,session,{Type="Phase",Phase="IN PLAY",HoldCutscene=(restartMode=="Penalty") and payload.Type=="Shot"})
			else
				session.World.Ball.Anchored=true
			end
		end
		return
	end
	if not session.Running or session.Paused then return end
	if payload.Type=="Pass"or payload.Type=="Shot"or payload.Type=="Clearance"or payload.Type=="CallPass"then
		if not syncSessionBall(session) then return end
	end
	if session.FiveVFive~=true then
		local character=player.Character
		if not character then return end
	end
	if actionType=="Move"and typeof(payload.Direction)=="Vector3"and payload.Direction.Magnitude>.08 then
		self:_track(session,player,"playability_first_move",{})
	elseif actionType=="Pass"then
		self:_track(session,player,"playability_first_pass_attempt",{actionFamily=tostring(payload.PassType or"Ground")})
	elseif actionType=="Shot"then
		self:_track(session,player,"playability_first_shot",{actionFamily="Shot"})
	elseif actionType=="Tackle"or actionType=="SlideTackle"then
		self:_track(session,player,"playability_first_tackle",{actionFamily=actionType})
	end
	if payload.Type=="Sprint"then
		if session.WorldCupTutorial==true then self:_handleWorldCupTutorialAction(session,player,payload)end
		local playerState=session.PlayerState and session.PlayerState[player];if playerState then playerState.SprintRequested=payload.Active==true;playerState.SprintLastSignalAt=os.clock()end
	elseif payload.Type=="Context"then
		local active=session.TeamControl:GetActive(player);local owns=active and session.Possession:GetOwner()==active
		if owns and active then active:SetAttribute("VTRCloseControl",payload.Active==true)end
	elseif payload.Type=="CallPass"then
		local active=session.TeamControl:GetActive(player)
		local owner=session.Possession and session.Possession:GetOwner()or nil
		local keeperOwns=owner and owner:GetAttribute("VTRFiveVFiveAIKeeper")==true and session.World.Ball:GetAttribute("VTRGoalkeeperHeld")==true
		local sameTeam=keeperOwns and active and tostring(owner:GetAttribute("VTRTeam")or"")==tostring(active:GetAttribute("VTRTeam")or"")
		if session.FiveVFive==true and sameTeam and active then
			session.PlayKeeperPassRequest={Receiver=active,Player=player,At=os.clock(),Force=true}
			self.State:FireClient(player,{Type="Info",Message="Pass called.",Important=false})
		else
			self.State:FireClient(player,{Type="Info",Message="Support run requested.",Important=false})
		end
	else
		local motionStarted=tonumber(session.BallService and session.BallService.MotionStarted)or 0
		local passer=session.TeamControl:GetActive(player)
		session.TeamControl:Handle(player,payload)
		local passReleased=actionType=="Pass"and session.BallService and session.BallService.MotionKind=="Pass"and(tonumber(session.BallService.MotionStarted)or 0)>motionStarted
		if actionType=="Pass"and session.Ranked==true and session.RankedKickoffGuardStartedAt~=nil and session.BallService then
			local ball=session.World and session.World.Ball
			local guardPosition=session.RankedKickoffGuardBallPosition
			local moved=ball and typeof(guardPosition)=="Vector3" and (Vector3.new(ball.Position.X-guardPosition.X,0,ball.Position.Z-guardPosition.Z).Magnitude>5) or false
			local motionAdvanced=(tonumber(session.BallService.MotionStarted)or 0)>motionStarted and session.BallService.MotionKind=="Pass"
			local stillDead=not motionAdvanced or (ball and ball.AssemblyLinearVelocity.Magnitude<3 and not moved)
			if stillDead and os.clock()-(tonumber(session.RankedKickoffGuardStartedAt)or 0)<8 then
				self:_forceRankedKickoffPass(session,"RankedKickoffLivePlayerPassFallback")
			end
		end
		if passReleased then
			session.PlayabilityPendingPass={Player=player,Passer=passer,Side=passer and tostring(passer:GetAttribute("VTRTeam")or"")or"",At=os.clock(),ActionFamily=tostring(payload.PassType or"Ground")}
		end
		if session.WorldCupTutorial==true then
			if actionType=="Pass"and session.TutorialStage==2 then
				payload.TutorialPassReleased=passReleased
				payload.TutorialPasserModel=passer
			end
			self:_handleWorldCupTutorialAction(session,player,payload)
			payload.TutorialPassReleased=nil
			payload.TutorialPasserModel=nil
		end
	end
end

function Service:_stepPlayabilityTelemetry(session:any)
	local pending=session.PlayabilityPendingPass
	if pending then
		local owner=session.Possession and session.Possession:GetOwner()or nil
		if owner and owner~=pending.Passer then
			if tostring(owner:GetAttribute("VTRTeam")or"")==pending.Side then self:_track(session,pending.Player,"playability_first_pass_completed",{actionFamily=pending.ActionFamily})end
			session.PlayabilityPendingPass=nil
		elseif os.clock()-(tonumber(pending.At)or 0)>5 then
			session.PlayabilityPendingPass=nil
		end
	end
	local correctionCount=tonumber(session.World and session.World.Ball and session.World.Ball:GetAttribute("VTRHardCorrectionCount"))or 0
	if correctionCount>(tonumber(session.PlayabilityHardCorrectionCount)or 0)then
		session.PlayabilityHardCorrectionCount=correctionCount
		local owner=session.Possession and session.Possession:GetOwner()or nil
		local ownerId=tonumber(owner and owner:GetAttribute("VTRUserId"))or 0
		for _,participant in session.Players do
			if participant.UserId==ownerId then
				local magnitude=tonumber(session.World.Ball:GetAttribute("VTRLastHardCorrectionMagnitude"))or 0
				local divergence=tonumber(session.World.Ball:GetAttribute("VTRDribbleServerDivergence"))or magnitude
				self:_track(session,participant,"playability_ball_hard_correction",{hardCorrectionMagnitudeBand=magnitude<8 and"6-8"or magnitude<12 and"8-12"or"12+",hardCorrectionReason=tostring(session.World.Ball:GetAttribute("VTRLastHardCorrectionReason")or"Unknown"),divergenceBand=divergenceBand(divergence)})
				break
			end
		end
	end
end

function Service:_stepPlayGoalkeeperDistribution(session:any)
	if session.FiveVFive~=true or not session.Possession or not session.BallService then return end
	syncSessionBall(session)
	local owner=session.Possession:GetOwner()
	local now=os.clock()
	local ball=session.World and session.World.Ball
	if not ball or ball:GetAttribute("VTRGoalkeeperHeld")~=true then
		session.PlayKeeperDistributionOwner=nil
		session.PlayKeeperDistributionHeldSince=nil
		return
	end
	if not owner or owner:GetAttribute("VTRFiveVFiveAIKeeper")~=true then
		for _,model in session.Models or{}do
			if model:GetAttribute("VTRFiveVFiveAIKeeper")==true and model:GetAttribute("VTRGoalkeeperHolding")==true then
				session.Possession:ForcePickup(model)
				owner=model
				break
			end
		end
	end
	if not owner or owner:GetAttribute("VTRFiveVFiveAIKeeper")~=true then return end
	if session.PlayKeeperDistributionOwner~=owner then
		session.PlayKeeperDistributionOwner=owner
		session.PlayKeeperDistributionHeldSince=now
	end
	local heldSince=tonumber(owner:GetAttribute("VTRGoalkeeperHoldingSince"))or tonumber(session.PlayKeeperDistributionHeldSince)or now
	local heldDuration=math.max(0,now-heldSince)
	local staleHold=heldDuration>=1.25
	local request=session.PlayKeeperPassRequest
	local requestedReceiver:Model?=nil
	if request and now-(tonumber(request.At)or 0)<=3 then
		local receiver=request.Receiver
		local ownerSide=tostring(owner:GetAttribute("VTRTeam")or"")
		if receiver and receiver.Parent and receiver~=owner and tostring(receiver:GetAttribute("VTRTeam")or"")==ownerSide and tostring(receiver:GetAttribute("position")or"")~="GK"and modelRoot(receiver)then
			requestedReceiver=receiver
		end
	elseif request then
		session.PlayKeeperPassRequest=nil
		request=nil
	end
	local forcePass=requestedReceiver~=nil and request and request.Force==true
	if owner:GetAttribute("VTRGoalkeeperSaving")==true and not staleHold and not forcePass then return end
	local keeperState=tostring(owner:GetAttribute("VTRGoalkeeperState")or"")
	local validState=keeperState=="Held"or keeperState=="HoldBall"or keeperState=="Recovered"
	if not validState and not staleHold and not forcePass then return end
	if now<(tonumber(owner:GetAttribute("VTRNoAutoPassUntil"))or 0)and not staleHold and not forcePass then return end
	if heldDuration<(forcePass and .12 or .35)then return end
	if staleHold or forcePass then
		owner:SetAttribute("VTRGoalkeeperSaving",false)
		owner:SetAttribute("VTRGoalkeeperState","Held")
		owner:SetAttribute("VTRNoAutoPassUntil",nil)
		owner:SetAttribute("VTRKeeperDiveAnimationLocked",nil)
		owner:SetAttribute("VTRCurrentDiveAnimation",nil)
		if session.Animations then session.Animations:StopAction(owner,.06)end
		local humanoid=owner:FindFirstChildOfClass("Humanoid")
		if humanoid then humanoid.PlatformStand=false;humanoid.AutoRotate=true end
	end
	if now-(tonumber(owner:GetAttribute("VTRPlayGKAutoPassAt"))or 0)<(forcePass and .1 or .45)then return end
	local keeperRoot=modelRoot(owner)
	if not keeperRoot then return end
	local side=tostring(owner:GetAttribute("VTRTeam")or"")
	if side~="Home"and side~="Away"then return end
	local closest:Model?=nil
	local closestDistance=math.huge
	if requestedReceiver then
		closest=requestedReceiver
		closestDistance=(modelRoot(requestedReceiver).Position-keeperRoot.Position).Magnitude
	end
	for _,model in session.Models or{}do
		if not closest and model~=owner and tostring(model:GetAttribute("VTRTeam")or"")==side and tostring(model:GetAttribute("position")or"")~="GK"then
			local rootPart=modelRoot(model)
			if rootPart then
				local distance=(rootPart.Position-keeperRoot.Position).Magnitude
				if distance<closestDistance then
					closest=model
					closestDistance=distance
				end
			end
		end
	end
	if not closest then return end
	local targetRoot=modelRoot(closest)
	if not targetRoot then return end
	owner:SetAttribute("VTRPlayGKAutoPassAt",now)
	owner:SetAttribute("VTRNoAutoPassUntil",nil)
	local keeperLocal=session.World.PitchCFrame:PointToObjectSpace(keeperRoot.Position)
	local targetLocal=session.World.PitchCFrame:PointToObjectSpace(targetRoot.Position)
	local pastMid=math.sign(keeperLocal.Z)~=0 and math.sign(targetLocal.Z)~=0 and math.sign(keeperLocal.Z)~=math.sign(targetLocal.Z)
	local lead=targetRoot.AssemblyLinearVelocity*0.18
	local target=targetRoot.Position+lead+Vector3.new(0,pastMid and 3.5 or .4,0)
	local offset=target-keeperRoot.Position
	if offset.Magnitude<1 then return end
	local passKind=pastMid and"Lofted"or"Ground"
	local charge=pastMid and math.clamp(offset.Magnitude/185,.68,.92)or math.clamp(offset.Magnitude/95,.24,.48)
	owner:SetAttribute("VTRKeeperDiveAnimationLocked",nil)
	owner:SetAttribute("VTRCurrentDiveAnimation",nil)
	if session.Animations then session.Animations:StopAction(owner,.04)end
	local released=session.BallService:Kick(owner,"Pass",offset,charge,closest,passKind,offset.Magnitude,target)
	if released then
		session.PlayKeeperPassRequest=nil
		session.PlayKeeperDistributionOwner=nil
		session.PlayKeeperDistributionHeldSince=nil
	end
end

function Service:_stepPlayWallBounce(session:any)
	if session.FiveVFive~=true then return end
	local ball=session.World and session.World.Ball
	if not ball or not ball.Parent then return end
	local current=ball.Position
	local previous=session.PlayWallPreviousBallPosition
	session.PlayWallPreviousBallPosition=current
	if typeof(previous)~="Vector3"then return end
	local delta=current-previous
	if delta.Magnitude<.01 then return end
	local parts=session.PlayBounceWallParts
	if type(parts)~="table"or #parts==0 then
		parts={}
		local layout=session.World and session.World.PlayLobbyLayout
		local root=layout and(instanceFromFullName(layout:GetAttribute("AnalyzedRoot"))or playStreetRoot())or playStreetRoot()
		for _,searchRoot in{root,layout}do
			if not searchRoot then continue end
			if searchRoot:IsA("BasePart")and searchRoot:GetAttribute("VTRPlayBounceWall")==true then table.insert(parts,searchRoot)end
			for _,instance in searchRoot:GetDescendants()do
				if instance:IsA("BasePart")and instance:GetAttribute("VTRPlayBounceWall")==true and not table.find(parts,instance)then
					table.insert(parts,instance)
				end
			end
		end
		session.PlayBounceWallParts=parts
	end
	if #parts==0 then return end
	local params=session.PlayBounceWallRaycast
	if not params then
		params=RaycastParams.new()
		params.FilterType=Enum.RaycastFilterType.Include
		params.FilterDescendantsInstances=parts
		params.IgnoreWater=true
		session.PlayBounceWallRaycast=params
	end
	local radius=math.max(ball.Size.X*.5,Config.Ball.Radius or 1)
	local hit=nil
	if Workspace.Spherecast then
		local ok,result=pcall(function()
			return Workspace:Spherecast(previous,radius,delta,params)
		end)
		if ok then hit=result end
	end
	if not hit then hit=Workspace:Raycast(previous,delta,params)end
	if not hit then return end
	local velocity=ball.AssemblyLinearVelocity
	local normalSpeed=velocity:Dot(hit.Normal)
	if normalSpeed>=.1 then
		local lastBounce=tonumber(session.PlayWallAmplifiedBounceAt)or 0
		if os.clock()-lastBounce>.12 and session.BallService and session.BallService.AmplifyPlayWallBounce and session.BallService:AmplifyPlayWallBounce(hit.Position,hit.Normal,velocity)then
			session.PlayWallAmplifiedBounceAt=os.clock()
			session.PlayWallPreviousBallPosition=ball.Position
		end
		return
	end
	if normalSpeed>=-.1 then return end
	if session.BallService and session.BallService.ResolvePlayWallBounce then
		if session.BallService:ResolvePlayWallBounce(hit.Position,hit.Normal,velocity)then
			session.PlayWallAmplifiedBounceAt=os.clock()
			session.PlayWallPreviousBallPosition=ball.Position
		end
	end
end

function Service:_stepPlayBallBoundarySafety(session:any)
	if session.FiveVFive~=true then return end
	local world=session.World
	local ball=world and world.Ball
	if not ball or not ball.Parent then return end
	if (tonumber(ball:GetAttribute("VTRGoalCalledAt"))or 0)>0
		or (tonumber(ball:GetAttribute("VTRPostGoalPhysicsUntil"))or 0)>os.clock()
	then
		return
	end
	local layout=world.PlayLobbyLayout
	local pitchCFrame,width,length=if layout then playPitchFrame(layout)else world.PitchCFrame,world.Width,world.Length
	local localPoint=pitchCFrame:PointToObjectSpace(ball.Position)
	local finite=localPoint.X==localPoint.X and localPoint.Y==localPoint.Y and localPoint.Z==localPoint.Z
	local escapedSide=finite and math.abs(localPoint.X)>width*.5+8
	local escapedEnd=finite and math.abs(localPoint.Z)>length*.5+24
	local escapedHeight=finite and (localPoint.Y<-8 or localPoint.Y>80)
	if finite and not escapedSide and not escapedEnd and not escapedHeight then return end
	local now=os.clock()
	if now-(tonumber(session.PlayBoundaryRecoveryAt)or 0)<.75 then return end
	session.PlayBoundaryRecoveryAt=now
	local center=layout and playLobbyBallPosition(layout)or pitchCFrame.Position+pitchCFrame.UpVector*(Config.Ball.Radius+.2)
	if not center then return end
	if session.TeamControl and session.TeamControl.CancelReception then session.TeamControl:CancelReception("PlayBoundaryRecovery")end
	if session.Possession then session.Possession:Reset()end
	if session.BallService then
		session.BallService.MotionKind="Loose"
		session.BallService.MotionStarted=now
		session.BallService.ShotPlan=nil
		session.BallService.PassPlan=nil
		session.BallService.PassTargetPoint=nil
		session.BallService.ExpectedReceiver=nil
	end
	BallCollisionService.ApplyPlayBall(ball)
	ball.Anchored=false
	BallFactoryService.MoveTo(ball, CFrame.new(center))
	ball.AssemblyLinearVelocity=Vector3.zero
	ball.AssemblyAngularVelocity=Vector3.zero
	ball:SetAttribute("VTRMotionKind","Loose")
	for _,attribute in{"OwnerModel","OwnerUserId","VTRPossessionTeam","VTRPassTarget","VTRPassStartedAt","VTRPassTeam","VTRPassReceiver","VTRLobTarget","VTRLobPassActive","VTRGoalkeeperHeld","VTRGoalkeeperTracking"}do
		ball:SetAttribute(attribute,nil)
	end
	setServerNetworkOwner(ball)
	if session.Goalkeepers then session.Goalkeepers:Reset()end
	broadcast(self.State,session,{Type="BallRevived",Ball=ball,Position=center,Reason="PlayBoundaryRecovery"})
end

function Service:_stepPlayOneVOneBallInactivity(session:any)
	if session.FiveVFive~=true or self:_fiveVFiveTeamSize(session)>1 or session.Phase~="IN PLAY"or session.Running~=true then return end
	local world=session.World
	local ball=world and world.Ball
	if not ball or not ball.Parent then return end
	local now=os.clock()
	if (tonumber(ball:GetAttribute("VTRGoalCalledAt"))or 0)>0
		or (tonumber(ball:GetAttribute("VTRPostGoalPhysicsUntil"))or 0)>now
	then
		session.PlayBallLastInteractionAt=now
		session.PlayBallResetCountdown=nil
		return
	end
	local actionId=tonumber(ball:GetAttribute("VTRBallActionId"))or 0
	local owner=tostring(ball:GetAttribute("OwnerModel")or"")
	local lastTouch=tostring(ball:GetAttribute("LastTouchPlayer")or"")
	local dribbleTouch=tonumber(ball:GetAttribute("VTRDribbleTouchStartedAt"))or 0
	local activityChanged=session.PlayBallActivityInitialized~=true
		or actionId~=(tonumber(session.PlayBallLastActionId)or 0)
		or owner~=tostring(session.PlayBallLastOwner or"")
		or lastTouch~=tostring(session.PlayBallLastTouch or"")
		or dribbleTouch~=(tonumber(session.PlayBallLastDribbleTouch)or 0)
	session.PlayBallActivityInitialized=true
	session.PlayBallLastActionId=actionId
	session.PlayBallLastOwner=owner
	session.PlayBallLastTouch=lastTouch
	session.PlayBallLastDribbleTouch=dribbleTouch
	if activityChanged then
		session.PlayBallLastInteractionAt=now
		session.PlayBallResetCountdown=nil
		return
	end
	local idleFor=now-(tonumber(session.PlayBallLastInteractionAt)or now)
	if idleFor>=7 and idleFor<10 then
		local countdown=math.clamp(10-math.floor(idleFor),1,3)
		if countdown~=session.PlayBallResetCountdown then
			session.PlayBallResetCountdown=countdown
			broadcast(self.State,session,{Type="PlayBallResetCountdown",Seconds=countdown})
		end
		return
	end
	if idleFor<10 then return end
	local layout=world.PlayLobbyLayout
	local center=layout and playLobbyBallPosition(layout)or world.PitchCFrame.Position+world.PitchCFrame.UpVector*(Config.Ball.Radius+.2)
	if not center then return end
	if session.TeamControl and session.TeamControl.CancelReception then session.TeamControl:CancelReception("PlayInactivityReset")end
	if session.Possession then session.Possession:Reset()end
	if session.BallService then
		session.BallService:StopForRestart()
		session.BallService.MotionKind="Loose"
		session.BallService.MotionStarted=now
		session.BallService.ShotPlan=nil
		session.BallService.PassPlan=nil
		session.BallService.PassTargetPoint=nil
		session.BallService.ExpectedReceiver=nil
	end
	BallCollisionService.ApplyPlayBall(ball)
	ball.Anchored=false
	BallFactoryService.MoveTo(ball, CFrame.new(center))
	ball.AssemblyLinearVelocity=Vector3.zero
	ball.AssemblyAngularVelocity=Vector3.zero
	ball:SetAttribute("VTRMotionKind","Loose")
	for _,attribute in{"OwnerModel","OwnerUserId","VTRPossessionTeam","VTRPassTarget","VTRPassStartedAt","VTRPassTeam","VTRPassReceiver","VTRLobTarget","VTRLobPassActive","VTRGoalkeeperHeld","VTRGoalkeeperTracking"}do
		ball:SetAttribute(attribute,nil)
	end
	setServerNetworkOwner(ball)
	if session.Goalkeepers then session.Goalkeepers:Reset()end
	session.PlayBallLastInteractionAt=now
	session.PlayBallResetCountdown=nil
	session.PlayBallLastOwner=""
	broadcast(self.State,session,{Type="BallRevived",Ball=ball,Position=center,Reason="PlayInactivityReset"})
	broadcast(self.State,session,{Type="PlayBallInactivityReset"})
end

function Service:_stepPlayBallStartupSafety(session:any):boolean
	if session.FiveVFive~=true then return true end
	local world=session.World
	local layout=world and world.PlayLobbyLayout
	local ball=world and world.Ball
	local expected=layout and playLobbyBallPosition(layout)or(world and world.PitchCFrame.Position+Vector3.new(0,Config.Ball.Radius+.2,0))or nil
	if not expected or not ball then return false end
	if not ball.Parent and world.Folder then
		pcall(function()ball.Parent=world.Folder end)
	end
	local now=os.clock()
	local invalid=not ball.Parent
	if not invalid then
		local position=ball.Position
		local finite=position.X==position.X and position.Y==position.Y and position.Z==position.Z
		local pitchCFrame,width,length=if layout then playPitchFrame(layout)else world.PitchCFrame,world.Width,world.Length
		local localPoint=finite and pitchCFrame:PointToObjectSpace(position)or Vector3.new(0,-math.huge,0)
		local startupActive=now<(tonumber(session.PlayBallStartupGuardUntil)or 0)and(tonumber(session.PlayBallStartupStableFrames)or 0)<3
		local outside=startupActive and(math.abs(localPoint.X)>width*.5+4 or math.abs(localPoint.Z)>length*.5+4)
		local badHeight=startupActive and(position.Y<expected.Y-1.25 or position.Y>expected.Y+12)
		local startupMisplaced=startupActive and(position-expected).Magnitude>36
		invalid=not finite or outside or badHeight or startupMisplaced or startupActive and(ball.Anchored or ball.Transparency>=1)
	end
	if invalid then
		if now-(tonumber(session.PlayBallStartupRecoveryAt)or 0)<.3 then return false end
		session.PlayBallStartupRecoveryAt=now
		session.PlayBallStartupStableFrames=0
		reviveMatchBallForKickoff(session,"PlayStartupSafety")
		ball=world.Ball
		local taker=session.PlayKickoffTaker
		local takerRoot=taker and taker.Parent and modelRoot(taker)or nil
		if ball and ball.Parent and takerRoot then
			local startPosition=layout and playLobbyBallPosition(layout)or expected
			local flat=Vector3.new(takerRoot.Position.X-startPosition.X,0,takerRoot.Position.Z-startPosition.Z)
			if flat.Magnitude>.1 then
				ball:SetAttribute("VTRPlayKickoffRollTeam",session.PlayKickoffTeam or"Home")
				BallFactoryService.MoveTo(ball, CFrame.new(startPosition))
				ball.AssemblyLinearVelocity=flat.Unit*math.clamp(flat.Magnitude*1.25,18,30)
				ball.AssemblyAngularVelocity=Vector3.new(flat.Unit.Z,0,-flat.Unit.X)*7
				setServerNetworkOwner(ball)
			end
		end
		session.PlayBallStartupGuardUntil=now+4
		return false
	end
	if now<(tonumber(session.PlayBallStartupGuardUntil)or 0)then
		session.PlayBallStartupStableFrames=(tonumber(session.PlayBallStartupStableFrames)or 0)+1
		if session.PlayBallStartupStableFrames<3 then return false end
	end
	return true
end

function Service:_step(dt:number)
	local seen:any={}
	for _,session in self.Sessions do
		if seen[session]then continue end;seen[session]=true
		if session.Ended then continue end
		if not(session.World and session.World.Ball and session.World.Ball.Parent)then reviveMatchBallForKickoff(session,"AuthorityRecovery")end
		syncSessionBall(session)
		self:_stepRankedKickoffWatchdog(session)
		self:_stepPlayabilityTelemetry(session)
		if session.Paused then
			local requester=session.PauseRequester
			if requester and session.PauseSecondsByPlayer then
				session.PauseSecondsByPlayer[requester]=math.max(0,(session.PauseSecondsByPlayer[requester] or 0)-dt)
			end
			session.PauseTimerAccumulator=(session.PauseTimerAccumulator or 0)+dt
			if session.PauseTimerAccumulator>=.5 then
				session.PauseTimerAccumulator=0
				local remaining=requester and session.PauseSecondsByPlayer and session.PauseSecondsByPlayer[requester] or 0
				broadcast(self.State,session,{Type="PauseTimer",Remaining=math.max(0,math.floor((remaining or 0)+.5))})
			end
			if requester and session.PauseSecondsByPlayer and (session.PauseSecondsByPlayer[requester] or 0)<=0 then self:_resumePause(session)end
			continue
		end
		if session.WorldCupFirstPassPending==true and session.Possession then
			local owner=session.Possession:GetOwner()
			if owner and owner~=session.WorldCupFirstPassPasser and tostring(owner:GetAttribute("VTRTeam")or"")=="Home"then
				session.WorldCupFirstPassPending=false
				if session.World and session.World.Ball then session.World.Ball:SetAttribute("VTRWorldCupFirstPassPending",nil)end
				if session.WorldCupFirstPassPasser and session.WorldCupFirstPassPasser.Parent then session.WorldCupFirstPassPasser:SetAttribute("VTRNoAutoPassUntil",nil)end
				if session.WorldCupTutorial==true and session.GuidedTutorialFlow~=true and session.TutorialStage==2 then
					session.TutorialAllowAI=true
					local defender=session.TutorialDefender
					local defenderRoot=tutorialRoot(defender)
					if defenderRoot then defenderRoot.Anchored=false;defenderRoot.AssemblyLinearVelocity=Vector3.zero;defenderRoot.AssemblyAngularVelocity=Vector3.zero end
					if defender then defender:SetAttribute("aiControlled",false);defender:SetAttribute("controlledByUser",false);defender:SetAttribute("VTRTutorialPressing",true)end
				end
			end
		end
		if session.PendingAIPenalty and not session.Running and session.Phase=="Penalty"and os.clock()>=session.PendingAIPenalty.At then
			self:_releaseAIPenalty(session)
		end
		if session.HalfTimeBreak then
			session.HalfTimeTimerAccumulator=(session.HalfTimeTimerAccumulator or 0)+dt
			if session.HalfTimeTimerAccumulator>=.5 then
				session.HalfTimeTimerAccumulator=0
				local remaining=math.max(0,math.ceil((tonumber(session.HalfTimeBreakEndsAt)or os.clock())-os.clock()))
				broadcast(self.State,session,{Type="HalfTimeTimer",Remaining=remaining})
				if remaining<=0 then self:_resumeHalfTime(session)end
			end
		end
		if session.PendingReplayRestart and session.PendingReplayRestart.Ready==true and self:_allReplayAcks(session)then
			self:_resumeReplayRestart(session,"all participants finished")
		end
		if session.World and session.World.Ball and (tonumber(session.World.Ball:GetAttribute("VTRPostGoalPhysicsUntil"))or 0)>os.clock()then
			local velocity=session.World.Ball:GetAttribute("VTRPostGoalVelocity")
			local angular=session.World.Ball:GetAttribute("VTRPostGoalAngularVelocity")
			session.World.Ball.Anchored=false
			if typeof(velocity)=="Vector3"and session.World.Ball.AssemblyLinearVelocity.Magnitude<1 and os.clock()-(tonumber(session.World.Ball:GetAttribute("VTRGoalCalledAt"))or 0)<1.2 then session.World.Ball.AssemblyLinearVelocity=velocity end
			if typeof(angular)=="Vector3"and session.World.Ball.AssemblyAngularVelocity.Magnitude<1 then session.World.Ball.AssemblyAngularVelocity=angular end
			if session.Grounding then session.Grounding:Step()end
		end
		if session.Paused or session.ManualPaused then
			continue
		end
		if not session.Running then continue end
		if not self:_stepPlayBallStartupSafety(session)then continue end
		self:_stepPlayWallBounce(session)
		self:_stepPlayBallBoundarySafety(session)
		self:_stepPlayOneVOneBallInactivity(session)
		session.Accumulator+=dt
		if session.WorldCupTutorial~=true or session.GuidedTutorialFlow==true then session.Clock:Step(dt)end
		local grantIndex=math.floor((session.Clock:Payload().GameSeconds or 0)/1800)
		if grantIndex>(session.PauseGrantIndex or 0)then
			for _,participant in session.Players do
				session.PauseSecondsByPlayer[participant]=(session.PauseSecondsByPlayer[participant] or 0)+60*(grantIndex-(session.PauseGrantIndex or 0))
			end
			session.PauseGrantIndex=grantIndex
		end
		local activeOwners:any={};local sprintingByModel:any={}
		for _,participant in session.Players do
			local state=session.PlayerState[participant]
			local active=session.TeamControl:GetActive(participant)
			if active and state then
				if state.SprintRequested==true and os.clock()-(tonumber(state.SprintLastSignalAt)or 0)>StaminaConfig.RequestWatchdogSeconds then state.SprintRequested=false end
				activeOwners[active]=participant
			end
		end
		session.StaminaAccumulator=(tonumber(session.StaminaAccumulator)or 0)+dt
		local staminaStep=math.max(.02,tonumber(StaminaConfig.SimulationStepSeconds)or .1)
		if session.StaminaAccumulator>=staminaStep then
			local staminaDt=math.min(session.StaminaAccumulator,.35)
			session.StaminaAccumulator=0
			local now=os.clock()
			for _,model in session.Models do
				local modelRoot=model:FindFirstChild("HumanoidRootPart")::BasePart?
				local participant=activeOwners[model]
				local state=participant and session.PlayerState[participant]or nil
				local userRequested=state and state.SprintRequested==true or false
				model:SetAttribute("VTRUserSprintRequested",userRequested)
				local receptionSprint=model:GetAttribute("VTRPreparingReceive")==true and model:GetAttribute("VTRReceiveRouteSprintRequested")==true
				local requested=if participant then userRequested or receptionSprint else model:GetAttribute("VTRAISprintRequested")==true
				local move=math.clamp(math.max(tonumber(model:GetAttribute("VTRMoveMagnitude"))or 0,receptionSprint and(tonumber(model:GetAttribute("VTRActualLocomotionMagnitude"))or 0)or 0),0,1)
				local speed=modelRoot and Vector3.new(modelRoot.AssemblyLinearVelocity.X,0,modelRoot.AssemblyLinearVelocity.Z).Magnitude or 0
				local frozen=model:GetAttribute("VTRFrozen")==true or model:GetAttribute("VTRForceIdle")==true or model:GetAttribute("VTRSentOff")==true or model:GetAttribute("VTRRedCard")==true
				local stunned=(tonumber(model:GetAttribute("VTRStunnedUntil"))or 0)>now
				local actionLocked=model:GetAttribute("VTRActionSprintLocked")==true or model:GetAttribute("VTRSetPieceTaker")==true
				local phaseAllows=session.Phase=="IN PLAY"or session.Phase=="SHOOTING PRACTICE"
				local reserve,endurance,actual=session.StaminaService:Step(model,staminaDt,{SprintRequested=requested,SprintAllowed=session.Running==true and phaseAllows,MoveMagnitude=move,CurrentSpeed=speed,HasBall=session.Possession:GetOwner()==model,UserControlled=participant~=nil,Frozen=frozen,Stunned=stunned,ActionLocked=actionLocked})
				if state then state.Stamina=reserve;state.Endurance=endurance;state.SprintActual=actual end
			end
		end
		for _,model in session.Models do sprintingByModel[model]=model:GetAttribute("VTRSprinting")==true end
		for _,participant in session.Players do
			local playerState=session.PlayerState[participant];local active=session.TeamControl:GetActive(participant);local humanoid=active and active:FindFirstChildOfClass("Humanoid");if not active or not playerState then continue end
			playerState.Stamina=session.StaminaService:Energy(active);playerState.Endurance=playerState.Stamina;playerState.SprintActual=sprintingByModel[active]==true
			local sprinting=sprintingByModel[active]==true;local moveMagnitude=math.clamp(tonumber(active:GetAttribute("VTRActualLocomotionMagnitude"))or tonumber(active:GetAttribute("VTRMoveMagnitude"))or 0,0,1);local turnDot=math.clamp(tonumber(active:GetAttribute("VTRTurnDot"))or 1,-1,1);local ownsBall=session.Possession:GetOwner()==active
			local stunned=(tonumber(active:GetAttribute("VTRStunnedUntil"))or 0)>os.clock()
			if stunned then moveMagnitude=0;sprinting=false;active:SetAttribute("VTRMoveDirection",Vector3.zero);active:SetAttribute("VTRMoveMagnitude",0);active:SetAttribute("VTRActualLocomotionMagnitude",0);active:SetAttribute("VTRSprinting",false)end
			local resolved=MovementStatsResolver.Resolve(active,{MoveMagnitude=moveMagnitude,Sprinting=sprinting,StaminaRatio=playerState.Stamina/Config.Stamina.Maximum,HasBall=ownsBall,TurnDot=turnDot,TurnPenalty=tonumber(active:GetAttribute("DribbleTurnPenalty"))or 1,UserControlled=true});local target=resolved.TargetSpeed;local current=session.MovementSpeeds[active]or 0;local switchedAt=tonumber(active:GetAttribute("VTRControlSwitchedAt"))or 0
			if stunned then target=0;current=0 end
			local immediateUntil=tonumber(active:GetAttribute("VTRImmediateControlUntil"))or 0
			if os.clock()<immediateUntil and moveMagnitude>.08 then
				-- A receiver/collector responds on the first input frame. Preserve a
				-- tiny amount of acceleration feel without the old sluggish delay.
				current=math.max(current,target*(ownsBall and 1 or .92))
			else local ramp=target>current and resolved.AccelerationRate or resolved.DecelerationRate;current+=math.clamp(target-current,-ramp*dt,ramp*dt)end;session.MovementSpeeds[active]=current
			active:SetAttribute(MovementTuning.DebugAttributes.CurrentSpeed,current);active:SetAttribute(MovementTuning.DebugAttributes.TargetSpeed,target);active:SetAttribute(MovementTuning.DebugAttributes.Stamina,playerState.Stamina);active:SetAttribute(MovementTuning.DebugAttributes.SprintMultiplier,resolved.SprintMultiplier);active:SetAttribute(MovementTuning.DebugAttributes.BallControlModifier,resolved.BallControlModifier);if humanoid then humanoid.WalkSpeed=stunned and 0 or math.max(.1,current);if stunned then humanoid:Move(Vector3.zero,false)end end
		end
		for _,model in session.Models do
			local modelRoot=model:FindFirstChild("HumanoidRootPart")::BasePart?
			if modelRoot then
				local now=os.clock()
				local playUserControlled=session.FiveVFive==true and tonumber(model:GetAttribute("VTRFiveVFiveAssignedUserId"))~=nil
				local rankedUserControlled=session.Ranked==true and tonumber(model:GetAttribute("VTRRankedControlUserId"))~=nil
				local campaignUserControlled=session.Setup and session.Setup.CampaignAscension==true and tonumber(model:GetAttribute("VTRCampaignControlUserId"))~=nil
				if playUserControlled then
					-- Play rigs are driven continuously by the owning participant.
					-- The generic displacement guard caused visible backward snaps
					-- while sprinting; floor enforcement remains active below.
					session.LastPositions[model]=modelRoot.Position
				elseif rankedUserControlled or campaignUserControlled then
					-- Ranked locomotion is client-owned for responsiveness. Retain
					-- a coarse server bound without correcting ordinary replication.
					local last=session.LastPositions[model]
					local displacement=last and(modelRoot.Position-last).Magnitude or 0
					if last and displacement>48 then
						local facing=Vector3.new(modelRoot.CFrame.LookVector.X,0,modelRoot.CFrame.LookVector.Z)
						model:PivotTo(CFrame.lookAt(last,last+(facing.Magnitude>.01 and facing.Unit or Vector3.zAxis)))
						modelRoot.AssemblyLinearVelocity=Vector3.zero
					else
						session.LastPositions[model]=modelRoot.Position
					end
				elseif (tonumber(model:GetAttribute("VTRIntentionalRepositionUntil"))or 0)>now then
					session.LastPositions[model]=modelRoot.Position
				else
					if model:GetAttribute("VTRIntentionalRepositionUntil")~=nil then model:SetAttribute("VTRIntentionalRepositionUntil",nil)end
					local last=session.LastPositions[model]
					local limit=math.max(8,(model:GetAttribute("VTRUserId")and 40 or 48)*math.min(dt+.12,.28))
					if last and(modelRoot.Position-last).Magnitude>limit then
						local facing=Vector3.new(modelRoot.CFrame.LookVector.X,0,modelRoot.CFrame.LookVector.Z)
						model:PivotTo(CFrame.lookAt(last,last+(facing.Magnitude>.01 and facing.Unit or Vector3.zAxis)))
					else
						session.LastPositions[model]=modelRoot.Position
					end
				end
			end
		end
		local clockPayload=session.Clock and session.Clock:Payload()or nil;local gameSeconds=clockPayload and tonumber(clockPayload.GameSeconds)or 0;local currentHalf=clockPayload and clockPayload.Half or 1;if session.AI and session.AI.SetHalf then session.AI:SetHalf(currentHalf)end;if session.Offside and session.Offside.SetHalf and session.OffsideDisabled~=true then session.Offside:SetHalf(currentHalf)end;if session.Goalkeepers and session.Goalkeepers.SetHalf then session.Goalkeepers:SetHalf(currentHalf)end;if session.Stats and session.Stats.RecordPositions then session.Stats:RecordPositions(session.Models,dt,gameSeconds,session.Possession and session.Possession:GetOwner()or nil,session.World and session.World.Ball and session.World.Ball.Position or nil,currentHalf)end;self:_stepPlayGoalkeeperDistribution(session);session.BallService:Step(dt);session.TeamControl:Step(dt);session.Animations:Step(session.Possession:GetOwner());session.Grounding:Step();enforcePlayPitchFloor(session);local tutorialAI=session.WorldCupTutorial and session.GuidedTutorialFlow==true and session.TutorialAllowAI==true and session.TutorialStage~=1;if session.FiveVFive~=true and not session.ShootingPractice and (not session.WorldCupTutorial or tutorialAI) then session.AI:Step(dt)end;self:_stepWorldCupTutorial(session,dt);session.Goalkeepers:Step(dt);session.Goals:Step();if session.Running and session.FiveVFive~=true and not session.ShootingPractice and not session.WorldCupTutorial then session.OutOfBounds:Step()end;if session.FiveVFive~=true and not session.ShootingPractice and not session.WorldCupTutorial then RefereeService.Enforce(session.Models,session.World.PitchCFrame,session.World.Width,session.World.Length)end;if session.LinkDebug then session.LinkDebug:Step(session,dt)end
		if session.WorldCupTutorial and session.GuidedTutorialFlow~=true then
			local owner=session.Possession and session.Possession:GetOwner()or nil
			if session.TutorialStage==2 and not session.TutorialRestarting and owner and tostring(owner:GetAttribute("VTRTeam")or"")=="Away"then
				session.TutorialRestarting=true
				broadcast(self.State,session,{Type="Info",Message="Defender won possession. Restarting passing drill.",Important=true})
				self:_playTutorialRestartTransition(session)
				self:_scheduleTutorialRestart(session,2,.65)
			end
		elseif session.ShootingPractice then
			self:_stepShootingPractice(session,dt)
		elseif session.PenaltyShootoutStarted==true and session.PenaltyShootoutResolved~=true then
			self:_stepRankedPenaltyShootout(session)
		elseif session.Clock:ShouldEndMatch() and session.GoldenGoalActive~=true then
			if session.FiveVFive==true and session.World and session.World.HomeScore and session.World.AwayScore and session.World.HomeScore.Value==session.World.AwayScore.Value and self:_startFiveVFiveGoldenGoal(session)then
				-- PLAY ties continue as golden goal after the two-minute countdown.
			else
			local finalChanceEnd=session.FinalChance and self:_finalChanceShouldEnd(session)or false
			if finalChanceEnd then
				self:_clearFinalChance(session)
				self:EndMatch(session.StepOwner,true)
			elseif session.FinalChance then
				-- Keep the last attack alive until it leaves the final third, a shot dies, or possession changes.
			elseif not self:_startFinalChance(session,"FullTime")then
				self:EndMatch(session.StepOwner,true)
			end
			end
		elseif not session.HalfTimeTriggered and session.Clock:ShouldHalfTime()then
			local finalChanceEnd=session.FinalChance and self:_finalChanceShouldEnd(session)or false
			if finalChanceEnd then
				self:_clearFinalChance(session)
				self:_halfTime(session)
			elseif session.FinalChance then
				-- Keep the first-half last attack alive until it resolves.
			elseif not self:_startFinalChance(session,"HalfTime")then
				self:_halfTime(session)
			end
		elseif session.Accumulator>=.1 then
			session.Accumulator=0
			local clockPayload=session.Clock:Payload()
			local displaySeconds=clockPayload.GameSeconds
			if session.FiveVFive==true then
				local duration=tonumber(session.Clock and session.Clock.GameDurationSeconds)or 300
				displaySeconds=session.GoldenGoalActive==true and 0 or math.max(0,duration-(tonumber(clockPayload.GameSeconds)or 0))
			end
			for _,participant in session.Players do
				local state=session.PlayerState[participant]
				self.State:FireClient(participant,{Type="Clock",GameSeconds=displaySeconds,Half=clockPayload.Half,AddedMinutes=clockPayload.AddedMinutes,InAddedTime=clockPayload.InAddedTime,AddedElapsed=clockPayload.AddedElapsed,GoldenGoal=session.GoldenGoalActive==true,GoldenGoalElapsed=session.GoldenGoalActive==true and math.max(0,os.clock()-(tonumber(session.GoldenGoalStartedAt)or os.clock()))or nil,Home=session.World.HomeScore.Value,Away=session.World.AwayScore.Value,Stamina=state and state.Stamina or Config.Stamina.Maximum,Endurance=state and state.Stamina or Config.Stamina.Maximum,SprintActual=state and state.SprintActual==true,SprintLocked=(session.TeamControl:GetActive(participant)and session.TeamControl:GetActive(participant):GetAttribute("VTRSprintLocked")==true)or false})
			end
		end
	end
end

function Service:_finalChanceCandidate(session:any): string?
	local owner=session.Possession and session.Possession:GetOwner() or nil
	local side=owner and tostring(owner:GetAttribute("VTRTeam")or"")or nil
	if (not side or side=="")and session.BallService and session.BallService.GetLastTouchTeam then
		side=session.BallService:GetLastTouchTeam()
	end
	if not side or side==""then
		side=tostring(session.World.Ball:GetAttribute("VTRLastPossessionTeam")or"")
	end
	if side~="Home"and side~="Away"then return nil end
	local ball=session.World and session.World.Ball
	local ownerRoot=owner and owner:FindFirstChild("HumanoidRootPart")::BasePart?
	local ownerInThird=ownerRoot and isFinalThirdForTeam(session,side,ownerRoot.Position)or false
	local ballInThird=ball and isFinalThirdForTeam(session,side,ball.Position)or false
	return (ownerInThird or ballInThird)and side or nil
end

function Service:_holdFinalChanceForSetPiece(session:any,kind:string,restartTeam:string)
	local chance=session.FinalChance
	if not chance then return end
	chance.SetPieceActive=true
	chance.SetPieceKind=kind
	chance.SetPieceTeam=restartTeam
	chance.SetPiecePausedAt=os.clock()
end

function Service:_resumeFinalChanceAfterSetPiece(session:any)
	local chance=session.FinalChance
	if not chance or chance.SetPieceActive~=true then return end
	local pausedAt=tonumber(chance.SetPiecePausedAt)or os.clock()
	local startedAt=tonumber(chance.StartedAt)or os.clock()
	chance.StartedAt=startedAt+math.max(0,os.clock()-pausedAt)
	chance.SetPieceActive=nil
	chance.SetPieceKind=nil
	chance.SetPieceTeam=nil
	chance.SetPiecePausedAt=nil
	chance.RestartReleasedAt=os.clock()
end

function Service:_startFinalChance(session:any,target:string?): boolean
	local side=self:_finalChanceCandidate(session)
	if not side then return false end
	local owner=session.Possession and session.Possession:GetOwner() or nil
	local motionKind=session.BallService and session.BallService.MotionKind or ""
	session.FinalChance={
		Team=side,
		Target=target or"FullTime",
		StartedAt=os.clock(),
		StartedOwner=owner,
		StartedMotionKind=motionKind,
		StartedMotionAt=session.BallService and session.BallService.MotionStarted or 0,
		ShotSeen=motionKind=="Shot",
	}
	broadcast(self.State,session,{Type="FinalChance",Active=true,Team=side})
	return true
end

function Service:_finalChanceShouldEnd(session:any): (boolean,string?)
	local chance=session.FinalChance
	if not chance then return false,nil end
	if chance.SetPieceActive==true then
		return false,nil
	end
	if os.clock()-(tonumber(chance.StartedAt)or os.clock())>=math.max(3,tonumber(session.Format and session.Format.FinalChanceSeconds)or 10)then
		return true,"timeout"
	end
	local side=tostring(chance.Team or "")
	local ball=session.World and session.World.Ball
	local ballService=session.BallService
	local motionKind=ballService and tostring(ballService.MotionKind or "")or""
	if motionKind=="Shot"then
		chance.ShotSeen=true
		return false,nil
	end
	if chance.ShotSeen==true then
		return true,"shot_stopped"
	end
	local owner=session.Possession and session.Possession:GetOwner() or nil
	if owner then
		local ownerSide=tostring(owner:GetAttribute("VTRTeam")or"")
		if ownerSide~=side then
			return true,"possession_changed"
		end
	end
	if motionKind=="Save"or motionKind=="KeeperClaim"or motionKind=="Tackle"then
		return true,"possession_changed"
	end
	if ball and not isFinalThirdForTeam(session,side,ball.Position)then
		return true,"left_final_third"
	end
	return false,nil
end

function Service:_clearFinalChance(session:any)
	if not session.FinalChance then return end
	session.FinalChance=nil
	broadcast(self.State,session,{Type="FinalChance",Active=false})
end

function Service:_finalWhistleFreeze(session:any)
	session.Phase="FULL TIME"
	session.Running=false
	session.ManualPaused=false
	session.Paused=false
	if session.AI and session.AI.SetDisabled then
		session.AI:SetDisabled(true)
	elseif session.AI and session.AI.SetExternalPhase then
		session.AI:SetExternalPhase("FULL TIME")
	end
	if session.Possession then session.Possession:Reset()end
	if session.TeamControl and session.TeamControl.CancelReception then session.TeamControl:CancelReception("FullTime")end
	self:_setPlayersFrozen(session,true)
	if session.World and session.World.Ball then
		session.World.Ball.AssemblyLinearVelocity=Vector3.zero
		session.World.Ball.AssemblyAngularVelocity=Vector3.zero
		session.World.Ball.Anchored=true
		session.World.Ball:SetAttribute("VTRWorldPaused",true)
		session.World.Ball:SetAttribute("VTRMotionKind","FullTime")
	end
	broadcast(self.State,session,{Type="Phase",Phase="FULL TIME",HoldCutscene=true})
end

function Service:_applyRankedForfeit(session:any,player:Player,reason:string?)
	if not session or session.Ended or not session.Ranked then return false end
	self:_forceEndPrematchForResult(session,reason or"Leave")
	local side=session.PlayerSides and session.PlayerSides[player] or "Home"
	local opponentSide=side=="Home" and "Away" or "Home"
	if opponentSide=="Home" then
		session.World.HomeScore.Value=math.max(session.World.HomeScore.Value,session.World.AwayScore.Value+3)
	else
		session.World.AwayScore.Value=math.max(session.World.AwayScore.Value,session.World.HomeScore.Value+3)
	end
	session.ForfeitBy=player.UserId
	session.ForfeitReason=reason or "Leave"
	session.RankedForceLossUserId=player.UserId
	for _,participant in session.Players or{}do
		if participant==player then
			participant:SetAttribute("VTRRankedResult","Loss")
			participant:SetAttribute("VTRRankedForfeitLoss",true)
		else
			participant:SetAttribute("VTRRankedResult","Win")
			participant:SetAttribute("VTRRankedForfeitWin",true)
		end
	end
	return true
end

function Service:_applyWorldCupForfeit(session:any,player:Player,reason:string?)
	if not session or session.Ended or session.PrivateWorldCupMatch~=true then return false end
	session.World.AwayScore.Value=math.max(session.World.AwayScore.Value,session.World.HomeScore.Value+3)
	session.ForfeitBy=player.UserId
	session.ForfeitReason=reason or "Leave"
	return true
end

function Service:_markWorldCupResultOutbox(session:any)
	local setup=session and session.Setup
	if not session or type(setup)~="table"or(setup.WorldCup~=true and session.PrivateWorldCupMatch~=true)then return end
	local homeScore=tonumber(session.World and session.World.HomeScore and session.World.HomeScore.Value)
	local awayScore=tonumber(session.World and session.World.AwayScore and session.World.AwayScore.Value)
	if homeScore==nil or awayScore==nil then return end
	local pendingId=tostring(setup.WorldCupPendingMatchId or session.WorldCupPendingMatch and session.WorldCupPendingMatch.Id or "")
	for _,participant in session.Players or{session.Player}do
		if participant and participant.Parent==Players then
			participant:SetAttribute("VTRWorldCupResultPending",true)
			participant:SetAttribute("VTRWorldCupResultHomeScore",homeScore)
			participant:SetAttribute("VTRWorldCupResultAwayScore",awayScore)
			participant:SetAttribute("VTRWorldCupResultPendingId",pendingId)
			participant:SetAttribute("VTRWorldCupResultAt",os.time())
		end
	end
end

function Service:EndMatch(player:Player,showResult:boolean):boolean
	local session=self.Sessions[player]
	if not session then return false end
	if session.Ended then return false end
	if showResult and session.Setup and session.Setup.ManualPenaltyDecider==true and session.ExtraTimeStarted==true and session.PenaltyShootoutResolved~=true and self:_scoreTied(session) and not session.ForfeitBy then
		return self:_startRankedPenaltyShootout(session)
	end
	if showResult and session.WorldCupTutorial~=true and session.PenaltyShootoutResolved~=true and self:_resolveWorldCupKnockoutTiebreak(session)then
		return true
	end
	if showResult and session.Ranked==true and session.FiveVFive~=true and session.PenaltyShootoutResolved~=true and self:_scoreTied(session) and not session.ForfeitBy and not session.RankedForceLossUserId then
		return self:_startRankedPenaltyShootout(session)
	end
	if session.TeamControl and session.TeamControl.CancelReception then session.TeamControl:CancelReception(showResult and "FullTime" or "MatchInterrupted") end
	for _,connection in session.Connections or{}do if connection and connection.Disconnect then connection:Disconnect()end end
	self:_clearFinalChance(session)
	session.Ended=true;session.Running=false;if session.SetPieces then session.SetPieces:Cancel()end
	if session.FiveVFive==true then self:_releaseFiveVFiveMatch(session)end
	self:_markWorldCupResultOutbox(session)
	if session.OnWorldCupCompleted then
		local ok,err=pcall(session.OnWorldCupCompleted,session)
		if not ok then warn("[VTR WORLDCUP RESULT] completion hook failed: "..tostring(err))end
	end
	if showResult then self:_finalWhistleFreeze(session)end
	if showResult then
		local gameSeconds=session.Clock:Payload().GameSeconds
		local rewards={}
		if session.OnBeforeResult then
			local ok,result=pcall(session.OnBeforeResult,session)
			if ok and type(result)=="table"then rewards=result elseif not ok then warn("[VTR MATCH RESULT] OnBeforeResult failed: "..tostring(result))end
		end
		local rankedPackChoices=rankedPackChoices()
		local resultStats=session.Stats:Serialize(session.World.HomeScore.Value,session.World.AwayScore.Value,gameSeconds)
		for _,participant in session.Players do
			local side=session.PlayerSides[participant]or"Home"
			local homeScore=session.World.HomeScore.Value
			local awayScore=session.World.AwayScore.Value
			local result="Draw"
			if session.RankedForceLossUserId==participant.UserId or session.ForfeitBy==participant.UserId then
				result="ForfeitLoss"
			elseif session.ForfeitBy then
				result="ForfeitWin"
			elseif homeScore==awayScore and session.PenaltyShootoutWinner then
				result=(side==session.PenaltyShootoutWinner)and"Win"or"Loss"
			elseif homeScore~=awayScore then
				local sideWon=(side=="Home"and homeScore>awayScore)or(side=="Away"and awayScore>homeScore)
				result=sideWon and"Win"or"Loss"
			end
			local receptionDiagnostics=session.TeamControl and session.TeamControl.GetReceptionDiagnostics and session.TeamControl:GetReceptionDiagnostics()or nil
			local receptionSummary=receptionDiagnostics and receptionDiagnostics.Summary or{}
			self:_track(session,participant,"playability_match_complete",{result=result,stageDuration=os.clock()-(tonumber(session.StartedAt)or os.clock()),receptionsAttempted=tonumber(receptionSummary.Attempted)or 0,receptionsIntended=tonumber(receptionSummary.IntendedCompletions)or 0,receptionsAlternate=tonumber(receptionSummary.AlternateCompletions)or 0,receptionInterceptions=tonumber(receptionSummary.Interceptions)or 0,receptionOverrides=tonumber(receptionSummary.Overrides)or 0,receptionAverageTransferETA=tonumber(receptionSummary.AverageTransferETA)or 0})
			if participant.Parent==Players then
				local shouldReturnToOrigin=(session.PrivateRankedMatch==true or session.PrivateAICampaignMatch==true or session.FiveVFive==true) and session.ReturnPlaceId
				if shouldReturnToOrigin then
					self.PostMatchReturns[participant]={PlaceId=session.ReturnPlaceId,IssuedAt=os.clock()}
				elseif self.PostMatchReturns then
					self.PostMatchReturns[participant]=nil
				end
			if session.Ranked then
				participant:SetAttribute("VTRRankedMatchEnding",true)
				participant:SetAttribute("VTRRankedQueueLockedUntil",os.clock()+10)
			end
				local rewardPayload=rewards and rewards[participant.UserId]or nil
				local winPackPayload=nil
				local winPackEligible=(session.Ranked==true or session.FiveVFive==true) and(result=="Win"or result=="ForfeitWin")
				if winPackEligible then
					rewardPayload=rewardPayload or{}
					local grantCallback=session.Ranked==true and session.RankedWinPackGrant or session.PlayWinPackGrant
					if grantCallback and rewardPayload.PackGranted~=true then
						local ok,packReward=pcall(grantCallback,session,participant,rewardPayload)
						if ok and type(packReward)=="table"then
							winPackPayload=packReward
							for key,value in packReward do
								rewardPayload[key]=value
							end
						end
					end
					winPackPayload=winPackPayload or rewardPayload
					rewardPayload.PackChoices=rewardPayload.PackChoices or rankedPackChoices
					local definition=rewardPayload.PackId and Catalog.Packs[tostring(rewardPayload.PackId)]or nil
					rewardPayload.PackName=definition and definition.Name or rewardPayload.PackName or rewardPayload.Pack or"VOLTRA PACK"
					rewardPayload.Pack=rewardPayload.PackName
					rewardPayload.Rarity=definition and packRarity(definition) or rewardPayload.Rarity or"Rare"
				end
				if session.FiveVFive==true and self.FiveVFiveQueue and self.FiveVFiveQueue.RecordPlayMatchResult then
					pcall(function()
						self.FiveVFiveQueue:RecordPlayMatchResult(participant,result,side,resultStats)
					end)
				end
				local pacing=session.Ranked==true and MatchFormatConfig.Ranked or session.Format
				self.State:FireClient(participant,{Type="MatchEnded",Ranked=session.Ranked,FiveVFive=session.FiveVFive==true,LocalSide=side,Result=result,Forfeit=session.ForfeitBy~=nil,ForfeitReason=session.ForfeitReason,RankedLossUserId=session.RankedForceLossUserId,Home=homeScore,Away=awayScore,PenaltyShootout=session.PenaltyShootout,PenaltyShootoutWinner=session.PenaltyShootoutWinner,ExtraTime=session.ExtraTimeStarted==true,Stats=resultStats,Reward=rewardPayload,RankedWinPack=winPackPayload,ResultDelay=math.clamp(tonumber(pacing and pacing.FinalWhistleFreezeSeconds)or 1.25,1,1.5),PostMatchSummarySeconds=math.clamp(tonumber(pacing and pacing.PostMatchSummarySeconds)or 2.4,1.5,3),NextMatchInputSeconds=math.max(4,tonumber(pacing and pacing.NextMatchInputSeconds)or 8)})
			end
		end
		if session.OnRankedEnded then task.defer(function()local ok,err=pcall(session.OnRankedEnded,session);if not ok then warn("[VTR MATCH RESULT] OnRankedEnded failed: "..tostring(err))end end)end
		if session.OnCompleted then task.defer(function()local ok,err=pcall(session.OnCompleted,session);if not ok then warn("[VTR MATCH RESULT] OnCompleted failed: "..tostring(err))end end)end
		task.delay(POST_MATCH_WORLD_CLEANUP_DELAY,function()
			for _,participant in session.Players or{player}do
				if self.Sessions[participant]~=session then continue end
				local character=participant.Character;local state=session.PlayerState and session.PlayerState[participant]
				if character then local accountRoot=character:FindFirstChild("HumanoidRootPart")::BasePart?;if accountRoot then accountRoot.Anchored=false end;character:SetAttribute("VTRParked",nil);character:SetAttribute("VTRCinematicParked",nil);character:SetAttribute("VTRSession",nil);character:SetAttribute("VTRSprinting",nil);character:PivotTo(safeReturnCFrame(state));local humanoid=character:FindFirstChildOfClass("Humanoid");if humanoid then humanoid.WalkSpeed=state and state.PreviousSpeed or 16;humanoid.JumpPower=state and state.PreviousJump or 50;humanoid.AutoRotate=true;humanoid.PlatformStand=false;humanoid.Sit=false;humanoid.Health=math.max(1,humanoid.MaxHealth);humanoid.PlatformStand=false;humanoid.Sit=false;humanoid.Health=math.max(1,humanoid.MaxHealth) end end
				CharacterVisibilityService.ShowPlayer(participant,"PlayQueue");CharacterVisibilityService.ShowPlayer(participant,"PlayLobby");CharacterVisibilityService.ShowPlayer(participant,"PlayMatch")
				session.TeamControl:Destroy(participant);if self.Sessions[participant]==session then self.Sessions[participant]=nil end;if participant.Parent==Players and self.Sessions[participant]==nil then participant:SetAttribute("VTRInMatch",false)end
			end
			if session.LinkDebug then session.LinkDebug:Destroy()end;if session.AI then session.AI:Destroy()end;if session.Animations then session.Animations:Destroy()end;if session.OfficialAnimations then session.OfficialAnimations:Destroy()end;restoreStandVisuals(session.World);if session.World and session.World.Folder and session.World.Folder.Parent then session.World.Folder:Destroy()end
		end)
		return true
	end
	for _,participant in session.Players or{player}do
		if self.Sessions[participant]~=session then continue end
		local character=participant.Character;local state=session.PlayerState and session.PlayerState[participant]
		if character then local accountRoot=character:FindFirstChild("HumanoidRootPart")::BasePart?;if accountRoot then accountRoot.Anchored=false end;character:SetAttribute("VTRParked",nil);character:SetAttribute("VTRCinematicParked",nil);character:SetAttribute("VTRSession",nil);character:SetAttribute("VTRSprinting",nil);character:PivotTo(safeReturnCFrame(state));local humanoid=character:FindFirstChildOfClass("Humanoid");if humanoid then humanoid.WalkSpeed=state and state.PreviousSpeed or 16;humanoid.JumpPower=state and state.PreviousJump or 50;humanoid.AutoRotate=true;humanoid.PlatformStand=false;humanoid.Sit=false;humanoid.Health=math.max(1,humanoid.MaxHealth);humanoid.PlatformStand=false;humanoid.Sit=false;humanoid.Health=math.max(1,humanoid.MaxHealth) end end
		CharacterVisibilityService.ShowPlayer(participant,"PlayQueue");CharacterVisibilityService.ShowPlayer(participant,"PlayLobby");CharacterVisibilityService.ShowPlayer(participant,"PlayMatch")
		session.TeamControl:Destroy(participant);if self.Sessions[participant]==session then self.Sessions[participant]=nil end;if self.Sessions[participant]==nil then participant:SetAttribute("VTRInMatch",false)end
	end
	if session.LinkDebug then session.LinkDebug:Destroy()end;if session.AI then session.AI:Destroy()end;if session.Animations then session.Animations:Destroy()end;if session.OfficialAnimations then session.OfficialAnimations:Destroy()end;restoreStandVisuals(session.World);if session.World.Folder.Parent then session.World.Folder:Destroy()end
	return true
end
function Service:ReturnToMenu(player:Player):boolean
	local pendingReturn=self.PostMatchReturns and self.PostMatchReturns[player]
	if pendingReturn then
		self.PostMatchReturns[player]=nil
		if player:GetAttribute("VTRRankedTeleporting")==true then return true end
		player:SetAttribute("VTRRankedTeleporting",true)
		local ok,err=pcall(function()
			TeleportService:TeleportAsync(tonumber(pendingReturn.PlaceId)or game.PlaceId,{player})
		end)
		if not ok then
			player:SetAttribute("VTRRankedTeleporting",nil)
			warn("[VTR RANKED RETURN] "..tostring(err))
		end
		return ok
	end
	local session=self.Sessions[player]
	if session and (session.PrivateRankedMatch==true or session.PrivateAICampaignMatch==true or session.FiveVFive==true) and session.ReturnPlaceId then
		local returnPlaceId=session.ReturnPlaceId
		self:EndMatch(player,false)
		if self.PostMatchReturns then
			self.PostMatchReturns[player]={PlaceId=returnPlaceId,IssuedAt=os.clock()}
		end
		return self:ReturnToMenu(player)
	end
	return self:EndMatch(player,false)
end

function Service:PlayerRemoving(player:Player)
	if self.PostMatchReturns then self.PostMatchReturns[player]=nil end
	player:SetAttribute("VTRRankedTeleporting",nil)
	player:SetAttribute("VTRRankedQueueLockedUntil",os.clock()+10)
	local session=self.Sessions[player]
	if not session then return end
	if not session.Ended then self:_track(session,player,"playability_abandoned",{abandonmentStage=tostring(session.Phase or"Unknown")})end
	if not session.Ended and session.Setup and session.Setup.ClubFoundationTutorial==true then
		self:EndMatch(player,false)
		return
	end
	if session.FiveVFive==true and not session.Ended then
		if self:_fiveVFiveTeamSize(session)<=1 then
			local side=session.PlayerSides and session.PlayerSides[player]or"Home"
			local opponentSide=side=="Home"and"Away"or"Home"
			if opponentSide=="Home"then session.World.HomeScore.Value=math.max(session.World.HomeScore.Value,session.World.AwayScore.Value+3)else session.World.AwayScore.Value=math.max(session.World.AwayScore.Value,session.World.HomeScore.Value+3)end
			session.ForfeitBy=player.UserId
			session.ForfeitReason="Leave"
			self:EndMatch(session.StepOwner,true)
		else
			self:_detachFiveVFivePlayer(session,player,"Leave",false)
		end
		return
	end
	if not session.Ended and session.Ranked then
		self:_applyRankedForfeit(session,player,"Leave")
		self:EndMatch(session.StepOwner,true)
	elseif not session.Ended and session.PrivateWorldCupMatch==true then
		self:_applyWorldCupForfeit(session,player,"Leave")
		self:EndMatch(session.StepOwner,true)
	else
		self:EndMatch(player,false)
	end
end
return Service

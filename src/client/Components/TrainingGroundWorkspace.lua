--!strict
local ReplicatedStorage=game:GetService("ReplicatedStorage")
local TweenService=game:GetService("TweenService")
local RunService=game:GetService("RunService")
local Theme=require(ReplicatedStorage.VTR.Shared.Theme)
local Visual=require(script.Parent.ClubVisualComponents)
local Button=require(script.Parent.Button)
local Workspace={}
local MODES={"SINGLE","SELECTED","POSITION","FIRST TEAM"}
local POSITIONS={"GK","DEF","MID","ATT"}
local DURATIONS={2,4,8,12}

local function timestamp():number return DateTime.now().UnixTimestampMillis/1000 end

local function timeRemaining(seconds:number):string
	local remaining=math.max(0,math.ceil(seconds))
	local hours=math.floor(remaining/3600)
	local minutes=math.floor(remaining%3600/60)
	local secs=remaining%60
	if hours>0 then return string.format("%dH %02dM %02dS",hours,minutes,secs)end
	if minutes>0 then return string.format("%dM %02dS",minutes,secs)end
	return string.format("%dS",secs)
end

function Workspace.new(parent:Instance,props:any):Frame
	local mobile=props.Mobile==true
	local root=Instance.new("Frame");root.Name="TrainingGroundWorkspace";root.BackgroundColor3=Color3.fromRGB(13,43,27);root.BorderSizePixel=0;root.Size=UDim2.new(1,0,0,mobile and 1180 or 700);root.ClipsDescendants=true;root.Parent=parent
	local selectedCoach=(props.Staff or{})[1];local modeIndex=4;local positionIndex=1;local durationIndex=2;local intensity="Normal";local selected:{[string]:boolean}={}
	local progressConnection:RBXScriptConnection?=nil
	local function stopProgress()if progressConnection then progressConnection:Disconnect();progressConnection=nil end end
	root.Destroying:Connect(stopProgress)
	local function playerPosition(player:any):string local value=string.upper(tostring(player.Position or""));if value=="GK"then return"GK"elseif table.find({"LB","CB","RB","LWB","RWB"},value)then return"DEF"elseif table.find({"CDM","CM","CAM","LM","RM"},value)then return"MID"else return"ATT"end end
	local function targetIds():any
		local result={};for _,player in props.Players or{}do local id=tostring(player.CardInstanceId or"");local include=MODES[modeIndex]=="FIRST TEAM"or MODES[modeIndex]=="POSITION"and playerPosition(player)==POSITIONS[positionIndex]or(MODES[modeIndex]=="SINGLE"or MODES[modeIndex]=="SELECTED")and selected[id];if include and id~=""then table.insert(result,id)end end
		if MODES[modeIndex]=="SINGLE"and #result>1 then while #result>1 do table.remove(result)end end
		return result
	end
	local render:()->()
	render=function()
		stopProgress()
		for _,child in root:GetChildren()do child:Destroy()end
		local corner=Instance.new("UICorner");corner.CornerRadius=UDim.new(0,12);corner.Parent=root
		Visual.Label(root,"TRAINING CENTRE",UDim2.fromOffset(20,14),UDim2.new(1,-40,0,30),20,Theme.Colors.White,Theme.Fonts.Display)
		Visual.Label(root,"ASSIGN ONE PLAYER, A CUSTOM GROUP, A POSITION UNIT OR THE FIRST TEAM  •  PROGRESS CONTINUES OFFLINE",UDim2.fromOffset(20,48),UDim2.new(1,-40,0,18),8,Theme.Colors.Electric,Theme.Fonts.Strong)
		local staff=Instance.new("ScrollingFrame");staff.Name="TrainingCoachSelector";staff.BackgroundTransparency=1;staff.BorderSizePixel=0;staff.Position=UDim2.fromOffset(18,82);staff.Size=UDim2.new(1,-36,0,54);staff.AutomaticCanvasSize=Enum.AutomaticSize.X;staff.CanvasSize=UDim2.new();staff.ScrollBarThickness=0;staff.Parent=root
		local staffLayout=Instance.new("UIListLayout");staffLayout.FillDirection=Enum.FillDirection.Horizontal;staffLayout.Padding=UDim.new(0,8);staffLayout.Parent=staff
		for _,coach in props.Staff or{}do local choice=Button.new({Text=coach.Name.."  •  "..coach.Specialisation,Variant=selectedCoach and selectedCoach.CoachId==coach.CoachId and"Primary"or"Secondary",Size=UDim2.fromOffset(210,42),OnActivated=function()selectedCoach=coach;render()end});choice.Parent=staff end
		if not selectedCoach then Visual.Label(root,"HIRE A COACH FROM THE SHORTLIST TO OPEN A TRAINING BLOCK.",UDim2.fromOffset(20,90),UDim2.new(1,-40,0,42),11,Theme.Colors.Warning,Theme.Fonts.Display).TextXAlignment=Enum.TextXAlignment.Center end
		local controlSize=mobile and UDim2.new(.5,-27,0,38)or nil
		local mode=Button.new({Text="GROUP  •  "..MODES[modeIndex],Variant="Secondary",Size=controlSize or UDim2.fromOffset(190,38),OnActivated=function()modeIndex=modeIndex%#MODES+1;selected={};render()end});mode.Position=UDim2.fromOffset(18,152);mode.Parent=root
		local position=Button.new({Text="UNIT  •  "..POSITIONS[positionIndex],Variant=MODES[modeIndex]=="POSITION"and"Primary"or"Secondary",Size=controlSize or UDim2.fromOffset(140,38),OnActivated=function()positionIndex=positionIndex%#POSITIONS+1;render()end});position.Position=mobile and UDim2.new(.5,9,0,152)or UDim2.fromOffset(216,152);position.Parent=root
		local duration=Button.new({Text="DURATION  •  "..tostring(DURATIONS[durationIndex]).."H",Variant="Secondary",Size=controlSize or UDim2.fromOffset(150,38),OnActivated=function()durationIndex=durationIndex%#DURATIONS+1;render()end});duration.Position=mobile and UDim2.fromOffset(18,198)or UDim2.fromOffset(364,152);duration.Parent=root
		local load=Button.new({Text="LOAD  •  "..string.upper(intensity),Variant="Secondary",Size=controlSize or UDim2.fromOffset(140,38),OnActivated=function()intensity=intensity=="Light"and"Normal"or intensity=="Normal"and"High"or"Light";render()end});load.Position=mobile and UDim2.new(.5,9,0,198)or UDim2.fromOffset(522,152);load.Parent=root
		local players=Instance.new("ScrollingFrame");players.Name="TrainingPlayerSelector";players.BackgroundColor3=Color3.fromRGB(8,29,18);players.BackgroundTransparency=.16;players.BorderSizePixel=0;players.Position=mobile and UDim2.fromOffset(18,252)or UDim2.fromOffset(18,208);players.Size=mobile and UDim2.new(1,-36,0,258)or UDim2.new(.62,-26,0,258);players.AutomaticCanvasSize=Enum.AutomaticSize.Y;players.CanvasSize=UDim2.new();players.ScrollBarThickness=3;players.ScrollBarImageColor3=Theme.Colors.Electric;players.Parent=root
		local grid=Instance.new("UIGridLayout");grid.CellSize=mobile and UDim2.new(1,-8,0,54)or UDim2.new(.5,-8,0,54);grid.CellPadding=UDim2.fromOffset(8,8);grid.Parent=players
		for _,player in props.Players or{}do local id=tostring(player.CardInstanceId or"");local auto=MODES[modeIndex]=="FIRST TEAM"or MODES[modeIndex]=="POSITION"and playerPosition(player)==POSITIONS[positionIndex];local active=auto or selected[id]==true;local pick=Button.new({Text=(active and"✓  "or"")..tostring(player.Name).."  •  "..tostring(player.Position).."  "..tostring(player.Fitness or 100).." FIT",Variant=active and"Primary"or"Secondary",Size=UDim2.fromScale(1,1),OnActivated=function()if MODES[modeIndex]=="SINGLE"then selected={};selected[id]=true elseif MODES[modeIndex]=="SELECTED"then selected[id]=not selected[id]end;render()end});pick.Parent=players end
		local summary=Visual.TicketSurface(root,mobile and UDim2.new(1,-36,0,258)or UDim2.new(.38,-10,0,258),Theme.Colors.Electric);summary.Position=mobile and UDim2.fromOffset(18,526)or UDim2.new(.62,4,0,208)
		local ids=targetIds();local capacity=selectedCoach and tonumber(selectedCoach.Capacity)or 1;local efficiency=selectedCoach and math.clamp((tonumber(selectedCoach.Rating)or 70)/85*math.min(1,capacity/math.max(1,#ids)),.18,1.2)or 0
		Visual.Label(summary,"SESSION PLAN",UDim2.fromOffset(16,14),UDim2.new(1,-32,0,24),14,Theme.Colors.White,Theme.Fonts.Display)
		local detail=(selectedCoach and(selectedCoach.Name.."\n"..selectedCoach.Specialisation)or"NO COACH SELECTED").."\n\n"..tostring(#ids).." PLAYERS  •  "..math.floor(efficiency*100).."% EFFICIENCY\n"..tostring(DURATIONS[durationIndex]).." HOURS  •  "..string.upper(intensity).." LOAD\n\nLarger groups spread the coach's attention. Fitness is spent when the session completes; Recovery sessions restore it."
		local detailLabel=Visual.Label(summary,detail,UDim2.fromOffset(16,47),UDim2.new(1,-32,0,140),8,Theme.Colors.Silver,Theme.Fonts.Strong);detailLabel.TextWrapped=true
		local start=Button.new({Text="START TRAINING",Variant="Primary",Size=UDim2.new(1,-32,0,38),OnActivated=function()if selectedCoach and #ids>0 then props.OnSchedule(selectedCoach,ids,{AssignmentMode=MODES[modeIndex],Position=POSITIONS[positionIndex],DurationHours=DURATIONS[durationIndex],Intensity=intensity})end end});start.Position=UDim2.fromOffset(16,202);start.Parent=summary
		local sessions=props.Sessions or{};local current=sessions[1]
		local progress=Visual.TicketSurface(root,mobile and UDim2.new(1,-36,0,174)or UDim2.new(.62,-26,0,174),Theme.Colors.Warning);progress.Position=mobile and UDim2.fromOffset(18,800)or UDim2.fromOffset(18,486);progress.Name="TrainingProgressSection"
		Visual.Label(progress,"ACTIVE / RECENT SESSION",UDim2.fromOffset(16,12),UDim2.new(1,-32,0,22),12,Theme.Colors.White,Theme.Fonts.Display)
		if current then
			Visual.Label(progress,tostring(current.CoachName or current.CoachId).."  •  "..tostring(current.Focus).."  •  "..tostring(#(current.PlayerIds or{})).." PLAYERS",UDim2.fromOffset(16,40),UDim2.new(1,-32,0,18),8,Theme.Colors.Silver,Theme.Fonts.Strong)
			local track=Instance.new("Frame");track.Name="TrainingProgressTrack";track.BackgroundColor3=Color3.fromRGB(45,66,54);track.BorderSizePixel=0;track.Position=UDim2.fromOffset(16,71);track.Size=UDim2.new(1,-32,0,18);track.ClipsDescendants=true;track.Parent=progress
			local trackCorner=Instance.new("UICorner");trackCorner.CornerRadius=UDim.new(1,0);trackCorner.Parent=track
			local fill=Instance.new("Frame");fill.Name="TrainingProgressFill";fill.BackgroundColor3=Theme.Colors.Electric;fill.BorderSizePixel=0;fill.Size=UDim2.new(0,0,1,0);fill.ZIndex=2;fill.Parent=track
			local fillCorner=Instance.new("UICorner");fillCorner.CornerRadius=UDim.new(1,0);fillCorner.Parent=fill
			local percent=Visual.Label(track,"0%",UDim2.new(),UDim2.fromScale(1,1),8,Theme.Colors.White,Theme.Fonts.Strong);percent.Name="TrainingProgressPercent";percent.TextXAlignment=Enum.TextXAlignment.Center;percent.TextYAlignment=Enum.TextYAlignment.Center;percent.ZIndex=3
			local status=Visual.Label(progress,"",UDim2.fromOffset(16,101),UDim2.new(1,-32,0,18),8,current.Processed and Theme.Colors.Electric or Theme.Colors.Warning,Theme.Fonts.Strong);status.Name="TrainingTimeRemaining"
			local started=tonumber(current.StartedAt)
			local finishes=tonumber(current.CompletesAt)
			local fallbackProgress=math.clamp(tonumber(current.Progress)or(current.Processed and 1 or 0),0,1)
			local completionRefreshRequested=false
			local function updateProgress()
				if not root.Parent then stopProgress();return end
				local now=timestamp()
				local ratio=fallbackProgress
				if started and finishes and finishes>started then ratio=math.clamp((now-started)/(finishes-started),0,1)end
				if current.Processed then ratio=1 end
				local pct=math.floor(ratio*100+.5)
				fill.Size=UDim2.new(ratio,0,1,0)
				percent.Text=tostring(pct).."%"
				if current.Processed then
					status.Text="SESSION COMPLETE  •  "..tostring(#(current.Results or{})).." PLAYER REPORTS"
				elseif finishes and now<finishes then
					status.Text=timeRemaining(finishes-now).." REMAINING  •  "..tostring(pct).."% COMPLETE"
				else
					status.Text="SESSION FINISHED  •  LOADING PLAYER REPORTS"
					if not completionRefreshRequested and props.OnRefresh then completionRefreshRequested=true;task.defer(props.OnRefresh)end
				end
			end
			updateProgress()
			if not current.Processed then progressConnection=RunService.Heartbeat:Connect(updateProgress)end
			if current.Processed then TweenService:Create(fill,TweenInfo.new(.7,Enum.EasingStyle.Quint),{BackgroundColor3=Theme.Colors.White}):Play() end
			local first=current.Results and current.Results[1];if first then Visual.Label(progress,"IMPROVED  "..tostring(first.Name).."  •  "..tostring(first.Stat).." +"..tostring(first.Gain),UDim2.fromOffset(16,130),UDim2.new(1,-32,0,18),9,Theme.Colors.Electric,Theme.Fonts.Display)end
		else Visual.Label(progress,"NO TRAINING SESSION HAS BEEN SCHEDULED.",UDim2.fromOffset(16,70),UDim2.new(1,-32,0,24),9,Theme.Colors.Muted,Theme.Fonts.Strong)end
		local recovery=Visual.TicketSurface(root,mobile and UDim2.new(1,-36,0,174)or UDim2.new(.38,-10,0,174),Theme.Colors.Electric);recovery.Position=mobile and UDim2.fromOffset(18,990)or UDim2.new(.62,4,0,486)
		Visual.Label(recovery,"REST UTILITIES",UDim2.fromOffset(16,12),UDim2.new(1,-32,0,22),12,Theme.Colors.White,Theme.Fonts.Display)
		Visual.Label(recovery,tostring(props.FitnessRecoveryCount or 0).." SECOND WIND ITEMS\nApply to the selected player after a demanding session.",UDim2.fromOffset(16,42),UDim2.new(1,-32,0,48),8,Theme.Colors.Silver,Theme.Fonts.Strong).TextWrapped=true
		local restIds=targetIds();local rest=Button.new({Text="REST SELECTED PLAYER",Variant="Secondary",Size=UDim2.new(1,-32,0,38),OnActivated=function()if restIds[1]then props.OnRest(restIds[1])end end});rest.Position=UDim2.fromOffset(16,112);rest.Parent=recovery
	end
	render();return root
end
return Workspace

--!strict

local ReplicatedStorage=game:GetService("ReplicatedStorage")
local Theme=require(ReplicatedStorage.VTR.Shared.Theme)
local PageBase=require(script.Parent.PageBase)
local Button=require(script.Parent.Parent.Components.Button)
local Visual=require(script.Parent.Parent.Components.ClubVisualComponents)
local CalendarView=require(script.Parent.Parent.Components.ClubCalendarView)
local MatchdayTakeover=require(script.Parent.Parent.Components.ClubMatchdayTakeover)
local OfficialSquadWorkspace=require(script.Parent.Parent.Components.OfficialSquadWorkspace)
local PlayerManagementWorkspace=require(script.Parent.Parent.Components.PlayerManagementWorkspace)
local WorldNewsWorkspace=require(script.Parent.Parent.Components.WorldNewsWorkspace)
local ClubArchiveWorkspace=require(script.Parent.Parent.Components.ClubArchiveWorkspace)
local TrainingGroundWorkspace=require(script.Parent.Parent.Components.TrainingGroundWorkspace)
local CoachMarketWorkspace=require(script.Parent.Parent.Components.CoachMarketWorkspace)
local ClubExpectationsWorkspace=require(script.Parent.Parent.Components.ClubExpectationsWorkspace)
local ClubFinanceWorkspace=require(script.Parent.Parent.Components.ClubFinanceWorkspace)
local NexusSurface=require(script.Parent.Parent.Components.NexusSurface)
local LiveTicker=require(script.Parent.Parent.Components.LiveTicker)
local ResponsiveLayoutService=require(script.Parent.Parent.Services.ResponsiveLayoutService)
local WorkspaceLifecycle=require(script.Parent.Parent.Services.WorkspaceLifecycle)
local DefaultService:any?=nil
local Shell={}
local TABS={"HOME","SQUAD","EXPECTATIONS","FINANCES","TRAINING","MARKET","COMPETITIONS","CLUB"}
local NAVIGATION={
	{Name="HOME",Items={{Key="DASHBOARD",Label="DASHBOARD",Route="HOME"},{Key="CALENDAR",Label="CALENDAR",Route="HOME",Anchor="ClubCalendarView"},{Key="NEWS",Label="NEWS DESK",Route="HOME",Anchor="WorldNewsWorkspace"}}},
	{Name="TEAM",Items={{Key="SQUAD",Label="SQUAD",Route="SQUAD"},{Key="TRAINING",Label="TRAINING",Route="TRAINING"},{Key="COMPETITIONS",Label="COMPETITIONS",Route="COMPETITIONS"}}},
	{Name="CLUB",Items={{Key="EXPECTATIONS",Label="EXPECTATIONS",Route="EXPECTATIONS"},{Key="FINANCES",Label="FINANCES",Route="FINANCES"},{Key="MARKET",Label="MARKET",Route="MARKET"},{Key="OVERVIEW",Label="OVERVIEW",Route="CLUB"}}},
}

local function navigationGroup(route:string):any
	for _,category in NAVIGATION do for _,item in category.Items do if item.Route==route then return category end end end
	return NAVIGATION[1]
end

local function defaultSubKey(route:string):string
	if route=="HOME"then return"DASHBOARD"end
	for _,category in NAVIGATION do for _,item in category.Items do if item.Route==route then return item.Key end end end
	return"DASHBOARD"
end

function Shell.new(context:any):Frame
	local service=context.CampaignService
	if not service then DefaultService=DefaultService or require(script.Parent.Parent.Services.CampaignService);service=DefaultService end
	local group,scroll=PageBase.new("Campaign",1100)
	PageBase.intentional(group,true)
	group:SetAttribute("VTRWorkspaceComposition","ClubOperations")
	local state:any?=nil
	local requestedTab=string.upper(tostring(context.InitialTab or"HOME"));if requestedTab=="HQ"then requestedTab="HOME"end
	local tab=table.find(TABS,requestedTab)and requestedTab or"HOME"
	local subKey=defaultSubKey(tab)
	local selectedId:string?=nil
	local playerData:any?=nil
	local busy=false
	local alive=true
	local focusAnchor:string?=nil
	local focusedTask:any?=context.InitialFocusedTask
	local revealedMatchdays:{[string]:boolean}={}
	local content=Instance.new("Frame");content.Name="ClubModeComposition";content.BackgroundTransparency=1;content.Size=UDim2.new(1,0,0,0);content.AutomaticSize=Enum.AutomaticSize.Y;content.Parent=scroll
	local layout=Instance.new("UIListLayout");layout.Padding=UDim.new(0,12);layout.SortOrder=Enum.SortOrder.LayoutOrder;layout.Parent=content
	local render:()->()
	local function mobile():boolean local width=tonumber(context.ViewportWidth)or scroll.AbsoluteSize.X;return width>0 and width<720 end
	local function toast(message:string,kind:string?)context.Toast({Title="CLUB MODE",Message=message,Kind=kind or"Info"})end
	local function refresh()
		if busy then return end;busy=true
		task.spawn(function()local response=service:GetState();if not alive then return end;busy=false;if response.Success then state=response.Data else toast(response.Message,"Error")end;render()end)
	end
	local function perform(callback:()->any)
		if busy then return end;busy=true
		task.spawn(function()local response=callback();if not alive then return end;busy=false;toast(response.Message,response.Success and"Success"or"Error");local loaded=service:GetState();if loaded.Success then state=loaded.Data end;if selectedId then local player=service:GetPlayerWorkspace(selectedId);playerData=player.Success and player.Data or nil end;render()end)
	end
	local function focusTaskSection()
		local anchorName=focusAnchor
		if not anchorName then return end
		task.defer(function()
			for _=1,3 do task.wait() end
			if not alive then return end
			local anchor=content:FindFirstChild(anchorName,true)
			if anchor and anchor:IsA("GuiObject")then local relative=anchor.AbsolutePosition.Y-content.AbsolutePosition.Y;local maximum=math.max(0,scroll.AbsoluteCanvasSize.Y-scroll.AbsoluteWindowSize.Y);scroll.CanvasPosition=Vector2.new(0,math.clamp(relative-12,0,maximum));anchor:SetAttribute("VTRTaskFocusReached",true)end
			if focusAnchor==anchorName then focusAnchor=nil end
		end)
	end
	local function resolveFocusedTask():any?
		if not focusedTask or not state or not state.Management then return focusedTask end
		local month=state.Management.CalendarMonth or{}
		for _,collection in{month.CurrentTasks or{},month.SelectedEvents or{}}do
			for _,candidate in collection do
				if tostring(candidate.TaskId or"")==tostring(focusedTask.TaskId or"")and tonumber(candidate.Day)==tonumber(focusedTask.Day)then focusedTask=candidate;return candidate end
			end
		end
		return focusedTask
	end
	local function renderTaskBriefing(parent:Instance)
		local taskInfo=resolveFocusedTask()
		if not taskInfo or taskInfo.IsTask~=true then return end
		local height=mobile()and 154 or 130
		local card=Visual.TicketSurface(parent,UDim2.new(1,0,0,height),taskInfo.Completed and Theme.Colors.Electric or Theme.Colors.Warning);card.Name="CalendarTaskBriefing";card.LayoutOrder=-800
		local progress=taskInfo.TaskKind~="Acknowledge"and("  •  "..tostring(taskInfo.ProgressCurrent or 0).."/"..tostring(taskInfo.ProgressRequired or 1).." COMPLETE")or""
		local destination=string.upper(tostring(taskInfo.DestinationLabel or taskInfo.Navigate or"CLUB"))
		local status=taskInfo.Completed and"✓ CHECKLIST COMPLETE"or taskInfo.TaskKind=="Acknowledge"and(taskInfo.CanAcknowledge and("INFORMATION REVIEW  •  OPEN "..destination.."  •  CHECKS ON OPEN")or("BLOCKED  •  "..string.upper(tostring(taskInfo.BlockedReason or"AVAILABLE ON ITS SCHEDULED DAY"))))or"ACTION REQUIRED"..progress.."  •  OPEN "..destination
		Visual.Label(card,"DAY "..tostring(taskInfo.Day or"–").."  //  "..string.upper(tostring(taskInfo.Title or"CLUB TASK")),UDim2.fromOffset(20,12),UDim2.new(1,-40,0,24),14,Theme.Colors.White,Theme.Fonts.Display)
		Visual.Label(card,status,UDim2.fromOffset(20,40),UDim2.new(1,-40,0,18),8,taskInfo.Completed and Theme.Colors.Electric or Theme.Colors.Warning,Theme.Fonts.Strong)
		local detail=tostring(taskInfo.Briefing or"Open the linked section and complete this club preparation task.")
		if taskInfo.TaskId=="review_budget"and state.Management.Finance then local finance=state.Management.Finance;detail=detail.."  CURRENT SNAPSHOT: BALANCE "..tostring(finance.ClubBalance or 0)..", TRANSFER BUDGET "..tostring(finance.TransferBudget or 0)..", WAGES "..tostring(finance.WageCost or 0).."."end
		local briefing=Visual.Label(card,detail,UDim2.fromOffset(20,64),UDim2.new(1,-40,0,height-76),mobile()and 8 or 9,Theme.Colors.Silver,Theme.Fonts.Body);briefing.TextWrapped=true;briefing.TextYAlignment=Enum.TextYAlignment.Top
	end
	local function openCalendarEvent(event:any)
		local target=string.upper(tostring(event.Navigate or"HOME"));if target=="HQ"then target="HOME"end
		if not table.find(TABS,target)then target="HOME"end
		focusedTask=event
		tab=target;subKey=defaultSubKey(target);selectedId=nil;playerData=nil;focusAnchor=tostring(event.Anchor or"");render()
		if event.IsTask and event.CanAcknowledge and not event.Completed then perform(function()return service:AcknowledgeCalendarTask(tostring(event.TaskId or""),tonumber(event.Day))end)end
	end
	local function loadPlayer(cardId:string)
		selectedId=cardId;busy=true;render()
		task.spawn(function()local response=service:GetPlayerWorkspace(cardId);if not alive then return end;busy=false;if response.Success then playerData=response.Data else selectedId=nil;toast(response.Message,"Error")end;render()end)
	end
	local function selectNavigation(item:any)
		tab=tostring(item.Route or"HOME");subKey=tostring(item.Key or defaultSubKey(tab));selectedId=nil;playerData=nil;focusedTask=nil;focusAnchor=type(item.Anchor)=="string"and item.Anchor~=""and item.Anchor or nil;scroll.CanvasPosition=Vector2.zero;render()
	end
	local function heading()
		local root=NexusSurface.CutCornerSurface({Name="ClubModeHeading",Size=UDim2.new(1,0,0,180),Accent=Theme.Colors.Electric,Transparency=.16});root.Parent=content
		root.LayoutOrder=-1000
		local activeCategory=navigationGroup(tab);root:SetAttribute("VTRActiveMainCategory",activeCategory.Name)
		Visual.Label(root,"RUN THE CLUB  //  OPERATIONS DESK",UDim2.fromOffset(18,8),UDim2.new(1,-36,0,16),10,Theme.Colors.Electric,Theme.Fonts.Strong)
		Visual.Label(root,"FIRST-TEAM OPERATIONS",UDim2.fromOffset(18,27),UDim2.new(1,-36,0,36),mobile()and 23 or 30,Theme.Colors.White,Theme.Fonts.Display)
		local month=state and state.Management and state.Management.CalendarMonth
		Visual.Label(root,month and os.date("!%A  %d  %B  %Y",month.CurrentTimestamp):upper()or"LOADING CLUB CALENDAR",UDim2.fromOffset(18,67),UDim2.new(1,-36,0,20),10,Theme.Colors.Silver,Theme.Fonts.Strong)
		local tabs=Instance.new("ScrollingFrame");tabs.Name="ClubMainNavigation";tabs.BackgroundTransparency=1;tabs.BorderSizePixel=0;tabs.Position=UDim2.fromOffset(18,94);tabs.Size=UDim2.new(1,-36,0,36);tabs.AutomaticCanvasSize=Enum.AutomaticSize.X;tabs.CanvasSize=UDim2.new();tabs.ScrollBarThickness=0;tabs.Parent=root
		local list=Instance.new("UIListLayout");list.FillDirection=Enum.FillDirection.Horizontal;list.Padding=UDim.new(0,7);list.SortOrder=Enum.SortOrder.LayoutOrder;list.Parent=tabs
		for index,category in NAVIGATION do local first=category.Items[1];local button=Button.new({Text=category.Name,Variant=activeCategory==category and"Primary"or"Secondary",Size=UDim2.fromOffset(mobile()and 104 or 154,36),OnActivated=function()selectNavigation(first)end});button.Name="ClubMainTab"..category.Name;button.LayoutOrder=index;button:SetAttribute("VTRNavigationLevel","Main");button.Parent=tabs end
		local subtabs=Instance.new("ScrollingFrame");subtabs.Name="ClubSubNavigation";subtabs.BackgroundTransparency=1;subtabs.BorderSizePixel=0;subtabs.Position=UDim2.fromOffset(18,138);subtabs.Size=UDim2.new(1,-36,0,32);subtabs.AutomaticCanvasSize=Enum.AutomaticSize.X;subtabs.CanvasSize=UDim2.new();subtabs.ScrollBarThickness=0;subtabs.Parent=root
		local sublist=Instance.new("UIListLayout");sublist.FillDirection=Enum.FillDirection.Horizontal;sublist.Padding=UDim.new(0,7);sublist.SortOrder=Enum.SortOrder.LayoutOrder;sublist.Parent=subtabs
		for index,item in activeCategory.Items do local button=Button.new({Text=item.Label,Variant=subKey==item.Key and"Primary"or"Secondary",Size=UDim2.fromOffset(mobile()and 112 or 142,32),OnActivated=function()selectNavigation(item)end});button.Name="ClubSubTab"..item.Key;button.LayoutOrder=index;button:SetAttribute("VTRNavigationLevel","Sub");button:SetAttribute("VTRRoute",item.Route);button.Parent=subtabs end
	end
	local function statusTicker()
		local ticker=LiveTicker.new({"BOARD CHANNEL ACTIVE","SCOUT NETWORK LIVE","SQUAD REGISTRATION LINKED"})
		ticker.LayoutOrder=-900;ticker.Parent=content
	end
	local function setupStrip(parent:Instance)
		local day=state.Management.CalendarMonth.CurrentDay or 1
		local ticket=Visual.TicketSurface(parent,UDim2.new(1,0,0,128),day>=7 and Theme.Colors.Warning or Theme.Colors.Electric);ticket.Name="SeasonPreparationStrip"
		Visual.Label(ticket,"SEASON PREPARATION  •  DAY "..tostring(day).."/7",UDim2.fromOffset(22,14),UDim2.new(1,-44,0,20),10,Theme.Colors.Electric,Theme.Fonts.Strong)
		local text=day==1 and"Board welcome • League choice • Expectations • Budget"or day==2 and"Coach shortlist • Hiring • Training identity"or day==3 and"Register official 22 • Roles • Captain • Contracts"or day==4 and"Scout assignments • Watchlist • Transfer needs"or day==5 and"Training • Player messages • Mood • Academy"or day==6 and"Choose preseason • Matchday squad • Opponent analysis"or"MATCHDAY • Rival reveal ready"
		local detail=Visual.Label(ticket,text,UDim2.fromOffset(22,43),UDim2.new(1,-44,0,44),mobile()and 8 or 10,Theme.Colors.White,Theme.Fonts.Display);detail.TextWrapped=true
		for index=1,7 do local node=Instance.new("Frame");node.BackgroundColor3=index<=day and Theme.Colors.Electric or Color3.fromRGB(52,59,55);node.BorderSizePixel=0;node.Position=UDim2.new((index-1)/7,22+(index-1)*2,0,98);node.Size=UDim2.new(1/7,-26,0,9);node.Parent=ticket end
	end
	local function renderHome(parent:Instance)
		setupStrip(parent)
		local management=state.Management
		local matchday=state.Matchday
		if matchday and matchday.Active==true then
			MatchdayTakeover.new(parent,{Matchday=matchday,Mobile=mobile(),OnPlay=function()perform(function()return service:StartFixture("Manual")end)end,OnCoach=function()perform(function()return service:StartFixture("Manage")end)end})
			local revealKey=tostring(matchday.RevealKey or matchday.FixtureId or matchday.Day or"matchday")
			if not context.DisableMatchdayReveal and not revealedMatchdays[revealKey]then revealedMatchdays[revealKey]=true;task.defer(function()if alive and group.Parent then MatchdayTakeover.Reveal(group,matchday)end end)end
		else CalendarView.new(parent,{Month=management.CalendarMonth,Mobile=mobile(),OnAdvance=function()perform(function()return service:AdvanceDay()end)end,OnSelectDay=function(day:number)perform(function()return service:SelectCalendarDay(day)end)end,OnEvent=openCalendarEvent})end
		WorldNewsWorkspace.new(parent,{Stories=management.WorldNews,Mobile=mobile(),OnUpvote=function(story:any)perform(function()return service:UpvoteNews(tostring(story.StableId or""))end)end})
	end
	local function renderExpectations(parent:Instance)ClubExpectationsWorkspace.new(parent,{Expectations=state.Management.Expectations,Mobile=mobile()})end
	local function renderFinances(parent:Instance)ClubFinanceWorkspace.new(parent,{Finance=state.Management.Finance,Mobile=mobile()})end
	local function renderTraining(parent:Instance)
		local management=state.Management;local coaching=management.Coaching or{}
		CoachMarketWorkspace.new(parent,{Coaching=coaching,Mobile=mobile(),OnHire=function(coach:any,payment:string)perform(function()return service:HireCoach(coach.CoachId,payment)end)end})
		TrainingGroundWorkspace.new(parent,{Staff=coaching.Staff,Players=management.OfficialSquad.Players,Sessions=coaching.Sessions,Mobile=mobile(),FitnessRecoveryCount=management.UtilityInventory and management.UtilityInventory.fitness_recovery or 0,OnSchedule=function(coach:any,ids:any,options:any)perform(function()return service:ScheduleTraining(coach.CoachId,coach.Specialisation,tostring(options.Intensity or"Normal"),ids,options)end)end,OnRest=function(cardId:string)perform(function()return service:UseClubUtility("fitness_recovery",cardId)end)end,OnRefresh=refresh})
	end
	local function renderSquad(parent:Instance)
		if selectedId and playerData then
			local back=Button.new({Text="← OFFICIAL 22",Variant="Secondary",Size=UDim2.fromOffset(154,36),OnActivated=function()selectedId=nil;playerData=nil;render()end});back.Parent=parent
			PlayerManagementWorkspace.new(parent,{Player=playerData,OnConversation=function(topic:string)perform(function()return service:StartConversation(selectedId::string,topic)end)end,OnRole=function(role:string)perform(function()return service:SetSquadRole(selectedId::string,role)end)end,OnCaptain=function()perform(function()return service:SetCaptain(selectedId::string)end)end,OnStartNegotiation=function()perform(function()return service:StartContractNegotiation(selectedId::string)end)end,OnContractConversation=function(response:string)perform(function()return service:ContinueContractConversation(selectedId::string,response)end)end,OnContractOffer=function(offer:any)perform(function()return service:SubmitContractOffer(selectedId::string,offer)end)end,OnCancelNegotiation=function()perform(function()return service:CancelContractNegotiation(selectedId::string)end)end,OnSignContract=function()perform(function()return service:SignContract(selectedId::string)end)end,OnBooster=function(id:string)perform(function()return service:ApplyIndividualBooster(selectedId::string,id)end)end})
		else OfficialSquadWorkspace.new(parent,{Squad=state.Management.OfficialSquad,OnAutoRegister=function()perform(function()return service:AutoRegisterOfficialSquad()end)end,OnGetPacks=function()context.Navigate("Store")end,OnPlayer=loadPlayer})end
	end
	local function renderMarket(parent:Instance)
		local network=state.Management.ScoutingNetwork
		local map=Visual.CutCornerSurface(parent,UDim2.new(1,0,0,310),Color3.fromRGB(48,164,220));map.Name="ScoutingNetworkSection"
		Visual.Label(map,"WORLD SCOUTING NETWORK",UDim2.fromOffset(18,14),UDim2.new(1,-36,0,30),20,Theme.Colors.White,Theme.Fonts.Display)
		Visual.Label(map,"TRAVEL PATHS  •  PASSPORT DOSSIERS  •  "..tostring(#(network.Assignments or{})).."/3 ASSIGNMENTS",UDim2.fromOffset(18,49),UDim2.new(1,-36,0,18),8,Theme.Colors.Electric,Theme.Fonts.Strong)
		for index,scout in network.Scouts or{}do local card=Visual.DossierCard(map,UDim2.new(.31,-6,0,132),Color3.fromRGB(48,164,220));card.Position=UDim2.new((index-1)*.33,18,0,83);Visual.Label(card,scout.Name,UDim2.fromOffset(14,10),UDim2.new(1,-28,0,22),11,Theme.Colors.White,Theme.Fonts.Display);Visual.Label(card,scout.Region.."  •  QUALITY "..tostring(scout.Quality),UDim2.fromOffset(14,38),UDim2.new(1,-28,0,18),7,Theme.Colors.Electric,Theme.Fonts.Strong);local assign=Button.new({Text="ASSIGN 7 DAYS",Variant="Primary",Size=UDim2.new(1,-28,0,34),OnActivated=function()perform(function()return service:AssignScout({ScoutId=scout.ScoutId,Region=scout.Region,Position="Any",AgeRange="18-24",Duration=7,PriorityAttribute="Overall",BudgetRange="Flexible"})end)end});assign.Position=UDim2.fromOffset(14,79);assign.Parent=card end
		for _,report in network.Reports or{}do local dossier=Visual.DossierCard(parent,UDim2.new(1,0,0,100+#(report.Candidates or{})*38),Theme.Colors.Warning);Visual.Label(dossier,"SCOUT REPORT  •  "..string.upper(report.Assignment.Region),UDim2.fromOffset(18,12),UDim2.new(1,-36,0,24),13,Theme.Colors.White,Theme.Fonts.Display);local y=48;for _,candidate in report.Candidates or{}do local rating=candidate.Overall and tostring(candidate.Overall)or tostring(candidate.OverallRange.Minimum).."-"..tostring(candidate.OverallRange.Maximum);Visual.Label(dossier,candidate.Name.."  "..candidate.Position.."  •  JOINING "..tostring(candidate.JoiningLikelihood).."%  •  "..rating.." OVR",UDim2.fromOffset(18,y),UDim2.new(1,-36,0,24),8,Theme.Colors.Silver,Theme.Fonts.Strong);y+=36 end end
	end
	local function renderCompetitions(parent:Instance)
		local preseason=state.Management.Preseason
		local taskInfo=resolveFocusedTask()
		local taskId=tostring(taskInfo and taskInfo.TaskId or"")
		local preseasonState=preseason.State or{}
		local selectedOption=preseason.Options and preseason.Options[tostring(preseasonState.TournamentId or"")]or nil
		local tour=Visual.TicketSurface(parent,UDim2.new(1,0,0,preseasonState.Selected and 136 or 128),taskId=="choose_preseason"and Theme.Colors.Electric or Theme.Colors.Warning);tour.Name="PreseasonTournamentSection"
		tour:SetAttribute("VTRCompetitionTask",taskId=="choose_preseason"and"choose_preseason"or"")
		Visual.Label(tour,taskId=="choose_preseason"and"TASK DESTINATION  •  PRESEASON TOUR SELECTION"or"PRESEASON PROGRAMME",UDim2.fromOffset(20,12),UDim2.new(1,-40,0,18),8,Theme.Colors.Electric,Theme.Fonts.Strong)
		Visual.Label(tour,preseasonState.Selected and string.upper(tostring(selectedOption and selectedOption.Name or preseasonState.TournamentId or"TOUR CONFIRMED"))or"CHOOSE YOUR PRESEASON TOURNAMENT",UDim2.fromOffset(20,39),UDim2.new(1,-40,0,32),20,Theme.Colors.White,Theme.Fonts.Display)
		local tourDetail=preseasonState.Selected and("LOCKED  •  "..tostring(#(preseasonState.Fixtures or{})).." FIXTURES  •  "..tostring(selectedOption and selectedOption.Difficulty or"--").." DIFFICULTY  •  "..tostring(selectedOption and selectedOption.TrainingCredits or 0).." TRAINING CREDITS  •  "..tostring(selectedOption and selectedOption.Coins or 0).." COINS")or"Compare difficulty, three-match schedule, training-credit reward, and coin reward below. Your choice locks the programme."
		Visual.Label(tour,tourDetail,UDim2.fromOffset(20,78),UDim2.new(1,-40,0,40),8,Theme.Colors.Silver,Theme.Fonts.Strong).TextWrapped=true
		if not preseasonState.Selected then for _,option in{preseason.Options.regional,preseason.Options.continental,preseason.Options.elite}do local card=Visual.TicketSurface(parent,UDim2.new(1,0,0,106),Theme.Colors.Electric);card.Name="PreseasonOption"..tostring(option.TournamentId);Visual.Label(card,option.Name,UDim2.fromOffset(18,12),UDim2.new(1,-190,0,26),15,Theme.Colors.White,Theme.Fonts.Display);Visual.Label(card,option.Difficulty.."  •  EXACTLY 3 MATCHES  •  "..tostring(option.TrainingCredits).." TRAINING CREDITS  •  "..tostring(option.Coins).." COINS",UDim2.fromOffset(18,47),UDim2.new(1,-190,0,22),8,Theme.Colors.Silver,Theme.Fonts.Strong);local choose=Button.new({Text="CHOOSE TOUR",Variant="Primary",Size=UDim2.fromOffset(150,38),OnActivated=function()perform(function()return service:SelectPreseason(option.TournamentId)end)end});choose.Position=UDim2.new(1,-168,0,33);choose.Parent=card end end
		local nextFixture=state.CurrentFixture
		if not nextFixture then for _,fixture in preseasonState.Fixtures or{}do if fixture.Played~=true then nextFixture=fixture break end end end
		local opponent=nextFixture and(nextFixture.OpponentTeamName or nextFixture.Opponent)or(preseasonState.Selected and"PRESEASON COMPLETE"or"TOUR NOT SELECTED")
		local tactic=nextFixture and tostring(nextFixture.TacticLabel or"Balanced")or"Awaiting fixture"
		local star=nextFixture and tostring(nextFixture.StarPlayerName or"Scout report pending")or"No opponent assigned"
		local kickoff=nextFixture and tonumber(nextFixture.Day)and("DAY "..tostring(nextFixture.Day))or state.CurrentFixture and"CURRENT MATCHDAY"or"NOT SCHEDULED"
		local reveal=Visual.TicketSurface(parent,UDim2.new(1,0,0,214),taskId=="analyse_opponent"and Theme.Colors.Electric or Theme.Colors.Warning);reveal.Name="RivalRevealSection"
		reveal:SetAttribute("VTRCompetitionTask",taskId=="analyse_opponent"and"analyse_opponent"or"")
		Visual.Label(reveal,taskId=="analyse_opponent"and"TASK DESTINATION  •  OPPONENT SCOUT REPORT"or"NEXT FIXTURE INTELLIGENCE",UDim2.fromOffset(22,12),UDim2.new(1,-44,0,18),8,Theme.Colors.Electric,Theme.Fonts.Strong)
		Visual.Label(reveal,string.upper(tostring(opponent)),UDim2.fromOffset(22,38),UDim2.new(1,-44,0,36),22,Theme.Colors.White,Theme.Fonts.Display)
		Visual.Label(reveal,"KICKOFF  "..kickoff.."  •  EXPECTED TACTIC  "..string.upper(tactic).."  •  KEY OPPONENT  "..string.upper(star),UDim2.fromOffset(22,79),UDim2.new(1,-44,0,36),8,Theme.Colors.Silver,Theme.Fonts.Strong).TextWrapped=true
		local scoutSummary=nextFixture and tostring(nextFixture.ScoutSummary or"Review the opponent identity, protect against their primary threat, and prepare a match plan before kickoff.")or(preseasonState.Selected and"All scheduled preseason fixtures have been completed."or"Choose a preseason tournament first. The selected tour will generate the opponent and scout report required for analysis.")
		Visual.Label(reveal,scoutSummary,UDim2.fromOffset(22,119),UDim2.new(1,-44,0,42),8,Theme.Colors.Silver,Theme.Fonts.Body).TextWrapped=true
		if state.Matchday and state.Matchday.Active==true then for index,option in{{"PLAY","Manual"},{"MANAGE","Manage"},{"SPECTATE","Spectate"},{"QUICK SIM","QuickSim"}}do local button=Button.new({Text=option[1],Variant=index==1 and"Primary"or"Secondary",Size=UDim2.fromOffset(126,34),OnActivated=function()perform(function()return service:StartFixture(option[2])end)end});button.Position=UDim2.fromOffset(22+(index-1)*136,168);button.Parent=reveal end end
	end
	local function renderClub(parent:Instance)
		local management=state.Management
		local league=Visual.TicketSurface(parent,UDim2.new(1,0,0,280),Theme.Colors.Electric);league.Name="LeagueSelectionSection"
		Visual.Label(league,"SEASON LEAGUE SELECTION",UDim2.fromOffset(18,14),UDim2.new(1,-36,0,26),17,Theme.Colors.White,Theme.Fonts.Display)
		local x,y=18,56
		for index,item in management.Leagues or{}do local choose=Button.new({Text=item.Country,Variant=management.LeagueSelection.LeagueId==item.Id and"Primary"or"Secondary",Size=UDim2.fromOffset(145,36),OnActivated=function()perform(function()return service:SelectWorldLeague(item.Id)end)end});choose.Position=UDim2.fromOffset(x,y);choose.Parent=league;x+=154;if index==4 then x=18;y+=46 end end
		local selectedLeague=management.League;local leagueDetail=Visual.Label(league,tostring(selectedLeague.FixtureCount or"--").." FIXTURES  •  "..tostring(selectedLeague.Difficulty or"--").." DIFFICULTY  •  AVG "..tostring(selectedLeague.AverageOverall or"--").." OVR  •  "..tostring(selectedLeague.ContinentalPlaces or"--").." CONTINENTAL PLACES  •  "..tostring(selectedLeague.DomesticCups or"--").." DOMESTIC CUP(S)\n"..tostring(selectedLeague.TransferWindows or"").."  •  "..tostring(selectedLeague.RegistrationRules or""),UDim2.fromOffset(18,190),UDim2.new(1,-230,0,62),8,Theme.Colors.Silver,Theme.Fonts.Strong);leagueDetail.TextWrapped=true
		if not state.ActiveSeason and management.LeagueSelection.LeagueId~=""then local start=Button.new({Text="OPEN SEASON",Variant="Primary",Size=UDim2.fromOffset(180,40),OnActivated=function()perform(function()return service:StartSeason()end)end});start.Position=UDim2.new(1,-198,0,205);start.Parent=league end
		local academy=management.Academy.LatestReport
		if academy then local report=Visual.AcademyReportPage(parent,UDim2.new(1,0,0,160),Color3.fromRGB(80,153,210));report.Name="AcademyReportSection";Visual.Label(report,"MONTHLY ACADEMY REPORT  •  MONTH "..tostring(academy.Month),UDim2.fromOffset(18,14),UDim2.new(1,-36,0,24),15,Theme.Colors.White,Theme.Fonts.Display);local page=academy.Pages and academy.Pages[1];if page then Visual.Label(report,page.Name.."  •  AGE "..tostring(page.Age).."  •  "..page.Position.."  •  "..tostring(page.Overall).." OVR  ↑"..tostring(page.MonthlyOverallChange),UDim2.fromOffset(18,50),UDim2.new(1,-36,0,24),10,Theme.Colors.Electric,Theme.Fonts.Strong);local comparison=Visual.Label(report,page.StyleComparisonDisclaimer.."\n"..page.StyleComparison.."  •  POTENTIAL "..page.PotentialEstimate.."  •  "..page.PromotionRecommendation,UDim2.fromOffset(18,82),UDim2.new(1,-36,0,58),8,Theme.Colors.Silver,Theme.Fonts.Strong);comparison.TextWrapped=true end end
		ClubArchiveWorkspace.new(parent,{Seasons=state.History,Alumni=management.ClubAlumni,Recruitment=management.RecruitmentArchive,Trophies=management.TrophyHistory})
	end
	render=function()
		for _,child in content:GetChildren()do if child~=layout then child:Destroy()end end;heading();statusTicker()
		if not state then local loading=Visual.CutCornerSurface(content,UDim2.new(1,0,0,160),Theme.Colors.Electric);Visual.Label(loading,busy and"LOADING CLUB OPERATIONS"or"CLUB DATA UNAVAILABLE",UDim2.fromOffset(18,24),UDim2.new(1,-36,0,30),18,Theme.Colors.White,Theme.Fonts.Display);if not busy then local retry=Button.new({Text="RETRY",Variant="Primary",Size=UDim2.fromOffset(130,38),OnActivated=refresh});retry.Position=UDim2.fromOffset(18,82);retry.Parent=loading end;return end
		renderTaskBriefing(content)
		if tab=="HOME"then renderHome(content)elseif tab=="SQUAD"then renderSquad(content)elseif tab=="EXPECTATIONS"then renderExpectations(content)elseif tab=="FINANCES"then renderFinances(content)elseif tab=="TRAINING"then renderTraining(content)elseif tab=="MARKET"then renderMarket(content)elseif tab=="COMPETITIONS"then renderCompetitions(content)else renderClub(content)end;focusTaskSection()
	end
	ResponsiveLayoutService.BindToRootAttributes(group,function(profile)context.ViewportWidth=profile.UsableSize.X;if alive and state then render()end end)
	WorkspaceLifecycle.Bind(group,{Shown=function()group:SetAttribute("VTRWorkspaceActive",true)end,Hidden=function()group:SetAttribute("VTRWorkspaceActive",false)end,Destroyed=function()alive=false end})
	group.Destroying:Connect(function()alive=false end);task.defer(function()render();refresh()end);return group
end

return Shell

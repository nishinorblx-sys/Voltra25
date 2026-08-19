--!strict

local StarterPlayer=game:GetService("StarterPlayer")
local CoreGui=game:GetService("CoreGui")
local Tests={}

local function expect(condition:any,message:string)if not condition then error(message,2)end end

local function fakeState():any
	local cells={}
	for day=1,30 do table.insert(cells,{Day=day,Date=day,Weekday=(day-1)%7,Current=day==1,Future=day>1,Selectable=day<=1,TransferWindow=true,TransferWindowBoundary=day==1 or day==28,Events=day==1 and{{Kind="TransferWindow",Title="TRANSFER WINDOW OPENS"},{Kind="Management",Title="Board welcome"}}or day==28 and{{Kind="TransferDeadline",Title="TRANSFER DEADLINE • CLOSES 23:59"}}or{}})end
	local stories={}
	for index=1,10 do table.insert(stories,{StableId="ui-news:"..index,Category=index==1 and"MAIN HEADLINE"or"SHORT REPORT",Reporter="REPORTER "..index,Headline="MEANINGFUL WORLD STORY "..index,Summary="World football summary for responsive layout verification.",Timestamp=os.time(),Kind="ShortReport"})end
	local players={}
	local appearance={skinTone="Brown",faceShape="Oval",eyeType="Focused",eyebrowType="Straight",noseType="Straight",mouthType="Neutral",hairStyle="BuzzCut",hairColor="Black",facialHair="None",facialHairColor="None",bodyBuild="Balanced",heightClass="Average",portraitExpression="Focused",specialPortrait=false,accessoryType="None",accessoryColor="Black",avatarVersion="R6",cardPose="Standard",celebrationStyle="Calm",walkStyle="Balanced"}
	for index=1,22 do table.insert(players,{CardInstanceId="ui-player:"..index,Name="PLAYER "..index,PortraitSeed=index,Appearance=appearance,Position=index<=2 and"GK"or index<=9 and"CB"or index<=16 and"CM"or"ST",Overall=65+index,Rarity="Gold",Mood={Score=(index%5-2)*20},Contract={MatchesRemaining=20,WeeklyWage=1200},Promise={Role=index==1 and"Club Star"or"Role Player",ExpectedStartRate=.38},Agent={Archetype="Career Planner",Difficulty=2},Fitness=70+index%25,Sharpness=72,Form="Good",BoosterState={Active={}},Relationship={ManagerTrust=55,ManagerSessionsThisWeek=0},IsCaptain=index==1})end
	local leagues={{Id="england",Country="ENGLAND",Name="VOLTRA ENGLAND PREMIER",FixtureCount=18,Difficulty="High",AverageOverall=82,ContinentalPlaces=4,DomesticCups=2,TransferWindows="Days 1-28",RegistrationRules="Official 22"}}
	return{
		Placement={Completed=true},ActiveSeason=nil,CurrentFixture=nil,History={},
		Management={
			CalendarMonth={CurrentDay=1,CurrentTimestamp=os.time(),Year=2026,Month=8,Cells=cells,SelectedDay=1,SelectedEvents={{Title="TRANSFER WINDOW OPENS",Kind="TransferWindow",Day=1},{Title="Board welcome",Kind="Management",TaskKind="Acknowledge",Briefing="Read the board welcome.",Day=1,IsTask=true,TaskId="board_welcome",Completed=false,CanAcknowledge=true,Navigate="HQ",Anchor="SeasonPreparationStrip",ProgressCurrent=0,ProgressRequired=1},{Title="Choose league",Kind="Management",TaskKind="League",Briefing="Choose a league.",Day=1,IsTask=true,TaskId="choose_league",Completed=true,Navigate="CLUB",Anchor="LeagueSelectionSection",ProgressCurrent=1,ProgressRequired=1}},TransferWindowOpen=true,TransferWindow={Open=true,CloseDay=28,NextOpenDay=150,BoundaryDateLabel="28 AUGUST 2026",NextOpenDateLabel="28 DECEMBER 2026"},CanAdvance=false,RequiredTaskCount=4,CompletedTaskCount=1},
			WorldNews=stories,OfficialSquad={Players=players,Count=22,Required=22,RegistrationComplete=true,RegistrationWindowOpen=true,OwnedPlayerCount=22,AcademyAvailable=3,NeededFor22=0,CanCompleteWithAcademy=false,RequiresPack=false,CaptainId="ui-player:1",RoleAssignmentCount=3,RoleAssignmentRequired=3},
			ScoutingNetwork={Assignments={},Reports={},MaximumAssignments=3,Regions={"Europe","South America","Africa","Asia","North America"},Durations={3,7,14,21,28},AgeRanges={"16-18","18-21","22-25","26-30"},Positions={"Any","GK","LB","CB","RB","CM","CAM","LW","RW","ST"},TransferWindow={Open=true,CloseDay=28,NextOpenDay=150},Scouts={{ScoutId="mina",Name="MINA KOVAC",Region="Europe",Quality=2},{ScoutId="joao",Name="JOAO LIMA",Region="South America",Quality=3},{ScoutId="amara",Name="AMARA DIALLO",Region="Africa",Quality=4}}},
			Preseason={State={Selected=false},Options={regional={TournamentId="regional",Name="REGIONAL INVITATIONAL",Difficulty="Easy",TrainingCredits=18,Coins=900},continental={TournamentId="continental",Name="CONTINENTAL SERIES",Difficulty="Medium",TrainingCredits=24,Coins=1400},elite={TournamentId="elite",Name="ELITE CHAMPIONS TOUR",Difficulty="Hard",TrainingCredits=30,Coins=2000}}},
			League=leagues[1],Leagues=leagues,LeagueSelection={LeagueId=""},Coaching={TrainingCredits=120,Staff={},Shortlist={}},
			Academy={Capacity=3,NextIntakeDay=31,LatestReport={Month=1,Pages={{YouthId="academy:1:1",Name="YOUTH ONE",Age=16,Position="CM",Overall=58,PortraitSeed=301,Appearance=appearance,Trend="Rising",RecommendedFocus="Passing",PotentialEstimate="78-88",PromotionRecommendation="Continue development"},{YouthId="academy:1:2",Name="YOUTH TWO",Age=17,Position="CB",Overall=55,PortraitSeed=302,Appearance=appearance,Trend="Stable",RecommendedFocus="Defending",PotentialEstimate="75-87",PromotionRecommendation="Continue development"},{YouthId="academy:1:3",Name="YOUTH THREE",Age=15,Position="ST",Overall=60,PortraitSeed=303,Appearance=appearance,Trend="Rising",RecommendedFocus="Finishing",PotentialEstimate="80-91",PromotionRecommendation="Continue development"}}}},
			ClubAlumni={},RecruitmentArchive={},TrophyHistory={},
		},
	}
end

function Tests.Run():any
	local results={Passed=0,Failed=0,Failures={},Names={}}
	local function test(name:string,callback:()->())local ok,message=pcall(callback);table.insert(results.Names,name);if ok then results.Passed+=1 else results.Failed+=1;table.insert(results.Failures,name..": "..tostring(message))end end
	local sizes={{1366,768},{1920,1080},{2560,1080},{3440,1440},{390,844},{844,390},{1024,1366},{1280,720}}
	for _,size in sizes do
		test("responsive club shell "..size[1].."x"..size[2],function()
			local screen=Instance.new("ScreenGui");screen.Name="ClubModeUITest";screen.IgnoreGuiInset=true;screen.Parent=CoreGui
			local fake:any={}
			function fake:GetState():any return{Success=true,Message="Loaded",Data=fakeState()}end
			local page=require(StarterPlayer.StarterPlayerScripts.VTRClient.Pages.CampaignPage).new({CampaignService=fake,ViewportWidth=size[1],Toast=function()end,Navigate=function()end})
			page.Size=UDim2.fromOffset(size[1],size[2]);page.Visible=true;page.Parent=screen;task.wait()
			local composition=page:FindFirstChild("ClubModeComposition",true)
			expect(composition~=nil,"Composition shell is missing")
			local homeButton=nil;local refreshButton=nil;for _,item in page:GetDescendants()do if item:IsA("TextButton")then if item.Text=="HOME"or item.Text=="Home"then homeButton=item elseif item.Text=="Refresh Data"then refreshButton=item end end end
			expect(homeButton~=nil and refreshButton==nil,"Club navigation did not replace HQ with HOME or still exposes Refresh Data")
			local heading=page:FindFirstChild("ClubModeHeading",true);local mainNav=page:FindFirstChild("ClubMainNavigation",true);local subNav=page:FindFirstChild("ClubSubNavigation",true)
			local mainHome=page:FindFirstChild("ClubMainTabHOME",true);local mainTeam=page:FindFirstChild("ClubMainTabTEAM",true);local mainClub=page:FindFirstChild("ClubMainTabCLUB",true)
			expect(heading~=nil and mainNav~=nil and subNav~=nil,"Grouped Club Mode navigation is missing")
			expect(mainHome~=nil and mainTeam~=nil and mainClub~=nil and mainHome.LayoutOrder==1 and mainTeam.LayoutOrder==2 and mainClub.LayoutOrder==3,"HOME, TEAM, and CLUB are not the three ordered main categories")
			expect(mainHome.AbsolutePosition.X<mainTeam.AbsolutePosition.X and mainTeam.AbsolutePosition.X<mainClub.AbsolutePosition.X,"HOME is not visually first in the main navigation")
			expect(page:FindFirstChild("ClubSubTabDASHBOARD",true)~=nil and page:FindFirstChild("ClubSubTabCALENDAR",true)~=nil and page:FindFirstChild("ClubSubTabNEWS",true)~=nil,"HOME subcategories are missing")
			expect(page:FindFirstChild("ContextActionRail",true)==nil,"Duplicate WORKSPACE action rail is still rendered")
			local selectedDateEvents=page:FindFirstChild("SelectedDateEvents",true)
			expect(selectedDateEvents~=nil,"Selected-date event panel is missing")
			expect(heading.AbsolutePosition.Y<=selectedDateEvents.AbsolutePosition.Y,"RUN THE CLUB header is not the first section")
			local taskButton=page:FindFirstChild("ClubCalendarTaskButton",true)
			expect(taskButton~=nil and taskButton:IsA("TextButton") and taskButton:GetAttribute("VTRTaskId")~=""and taskButton:GetAttribute("VTRTaskDay")==1,"Calendar checklist task button is missing its task contract")
			local advanceButton=page:FindFirstChild("AdvanceDayButton",true)
			expect(advanceButton~=nil and advanceButton:GetAttribute("VTRDisabled")==true,"Advance Day is not visibly locked by pending tasks")
			local lastCalendarBottom=0
			for _,item in page:GetDescendants()do if item.Name=="CalendarCell"then lastCalendarBottom=math.max(lastCalendarBottom,item.AbsolutePosition.Y+item.AbsoluteSize.Y)end end
			expect(selectedDateEvents.AbsolutePosition.Y>lastCalendarBottom,"Selected-date panel overlaps the calendar grid")
			expect(mainTeam:IsA("TextButton")and mainTeam:GetAttribute("VTRNavigationLevel")=="Main","TEAM category is not an accessible navigation action")
			local host=Instance.new("Frame");host.Name="OfficialSquadTestHost";host.BackgroundTransparency=1;host.Size=UDim2.new(1,0,1,0);host.Parent=page
			require(StarterPlayer.StarterPlayerScripts.VTRClient.Components.OfficialSquadWorkspace).new(host,{Squad=fakeState().Management.OfficialSquad,OnAutoRegister=function()end,OnPlayer=function()end});task.wait()
			local rows=0
			for _,item in page:GetDescendants()do if item.Name=="OfficialSquadPlayerCard"then rows+=1 end;if item:IsA("TextLabel")or item:IsA("TextButton")then expect(not string.find(item.Text,"PLAY PLACEMENT",1,true),"Placement CTA remains");expect(not string.find(item.Text,"CLUB PROJECT",1,true),"Club Project UI remains")end end
			expect(rows==22,"All 22 official players are not reachable")
			expect(page:FindFirstChild("InteractiveFormationPitch",true)==nil,"Starting XI pitch is still the default squad workspace")
		local firstRow=page:FindFirstChild("OfficialSquadPlayerCard",true)
		expect(firstRow~=nil and firstRow:FindFirstChildWhichIsA("ViewportFrame",true)~=nil,"Official player has no face portrait")
		expect(firstRow:FindFirstChild("MoodIndicator",true)~=nil,"Official player has no mood indicator")
			screen:Destroy()
		end)
	end
	test("team and club categories expose focused subcategories",function()
		local screen=Instance.new("ScreenGui");screen.Name="ClubGroupedNavigationUITest";screen.IgnoreGuiInset=true;screen.Parent=CoreGui
		local fake:any={};function fake:GetState():any return{Success=true,Message="Loaded",Data=fakeState()}end
		local teamPage=require(StarterPlayer.StarterPlayerScripts.VTRClient.Pages.CampaignPage).new({CampaignService=fake,ViewportWidth=1200,InitialTab="SQUAD",Toast=function()end,Navigate=function()end})
		teamPage.Size=UDim2.fromOffset(1200,900);teamPage.Visible=true;teamPage.Parent=screen;task.wait()
		for _,key in{"SQUAD","TRAINING","COMPETITIONS"}do expect(teamPage:FindFirstChild("ClubSubTab"..key,true)~=nil,"TEAM is missing the "..key.." subcategory")end
		expect(teamPage:FindFirstChild("ContextActionRail",true)==nil,"TEAM still renders the duplicate workspace rail")
		teamPage:Destroy()
		local clubPage=require(StarterPlayer.StarterPlayerScripts.VTRClient.Pages.CampaignPage).new({CampaignService=fake,ViewportWidth=1200,InitialTab="EXPECTATIONS",Toast=function()end,Navigate=function()end})
		clubPage.Size=UDim2.fromOffset(1200,900);clubPage.Visible=true;clubPage.Parent=screen;task.wait()
		for _,key in{"EXPECTATIONS","FINANCES","MARKET","OVERVIEW"}do expect(clubPage:FindFirstChild("ClubSubTab"..key,true)~=nil,"CLUB is missing the "..key.." subcategory")end
		local heading=clubPage:FindFirstChild("ClubModeHeading",true);local expectations=clubPage:FindFirstChild("BoardExpectationsSection",true)
		expect(heading~=nil and expectations~=nil and heading.AbsolutePosition.Y<expectations.AbsolutePosition.Y,"RUN THE CLUB does not remain above the selected Club section")
		screen:Destroy()
	end)
	test("scouting board configures searches and gates returned-player signings",function()
		local screen=Instance.new("ScreenGui");screen.Name="ScoutingBoardUITest";screen.IgnoreGuiInset=true;screen.Parent=CoreGui
		local host=Instance.new("Frame");host.BackgroundTransparency=1;host.Size=UDim2.fromOffset(1100,1200);host.Parent=screen
		local network=fakeState().Management.ScoutingNetwork
		network.TransferWindow={Open=false,CloseDay=178,NextOpenDay=150}
		network.Assignments={{AssignmentId="active:1",ScoutId="mina",ScoutName="MINA KOVAC",Quality=2,Region="Europe",AgeRange="18-21",Position="CM",Duration=7,StartedDay=29,ReturnDay=36,Status="Travelling"}}
		network.Reports={{ReportId="report:1",Assignment={Region="Africa",AgeRange="22-25",Position="ST"},ReturnedDay=29,Candidates={{CandidateId="candidate:meet",Name="A. KONE",Position="ST",Region="Africa",Age=23,Overall=75,JoiningLikelihood=68,Status="Scouted"},{CandidateId="candidate:agreement",Name="S. DIALLO",Position="ST",Region="Africa",Age=24,Overall=78,JoiningLikelihood=64,Status="Agreement",Negotiation={Status="Agreement",AgreedOffer={WeeklyWage=2200,LengthMatches=36,PromisedRole="Important Player",SigningBonus=5500,TransferFee=42000,AgentFee=1800}}}}}}
		local board=require(StarterPlayer.StarterPlayerScripts.VTRClient.Components.ScoutingBoardWorkspace).new(host,{Network=network,Mobile=false,OnAssign=function()end,OnMeet=function()end,OnOffer=function()end,OnSign=function()end});task.wait()
		expect(board:FindFirstChild("ScoutingNetworkSection",true)~=nil,"Scouting assignment board is missing")
		for index=1,3 do expect(board:FindFirstChild("ScoutOption"..index,true)~=nil,"The scouting board does not expose all three scout choices")end
		for _,selector in{"ScoutingREGIONSelector","ScoutingDURATIONSelector","ScoutingAGERANGESelector","ScoutingPOSITIONOPTIONALSelector"}do expect(board:FindFirstChild(selector,true)~=nil,"Scouting search is missing selector "..selector)end
		expect(board:FindFirstChild("DispatchScoutButton",true)~=nil and board:FindFirstChild("ReturnedScoutReport",true)~=nil and board:FindFirstChild("MeetScoutedCandidateButton",true)~=nil,"Scouting dispatch or returned-player meeting flow is missing")
		local sign=board:FindFirstChild("SignScoutedCandidateButton",true)
		expect(sign~=nil and sign:IsA("TextButton") and sign:GetAttribute("VTRDisabled")==true and sign.Text=="WINDOW CLOSED","A returned player can appear signable outside the transfer window")
		local mobileHost=Instance.new("Frame");mobileHost.BackgroundTransparency=1;mobileHost.Size=UDim2.fromOffset(360,1500);mobileHost.Position=UDim2.fromOffset(1120,0);mobileHost.Parent=screen
		local mobileBoard=require(StarterPlayer.StarterPlayerScripts.VTRClient.Components.ScoutingBoardWorkspace).new(mobileHost,{Network=network,Mobile=true,OnAssign=function()end,OnMeet=function()end,OnOffer=function()end,OnSign=function()end});task.wait()
		for _,selector in{"ScoutingREGIONSelector","ScoutingDURATIONSelector","ScoutingAGERANGESelector","ScoutingPOSITIONOPTIONALSelector"}do local control=mobileBoard:FindFirstChild(selector,true);expect(control~=nil and control.AbsolutePosition.X+control.AbsoluteSize.X<=mobileHost.AbsolutePosition.X+mobileHost.AbsoluteSize.X,"Mobile scouting selector overflows: "..selector)end
		screen:Destroy()
	end)
	test("newsroom uses editorial tiles desk filters article detail and player viewports",function()
		local screen=Instance.new("ScreenGui");screen.Name="WorldNewsBoardUITest";screen.IgnoreGuiInset=true;screen.Parent=CoreGui
		local host=Instance.new("Frame");host.BackgroundTransparency=1;host.Size=UDim2.fromOffset(1200,900);host.Parent=screen
		local player=fakeState().Management.OfficialSquad.Players[1]
		local portrait={playerId=player.CardInstanceId,displayName=player.Name,bestPosition=player.Position,overall=player.Overall,portraitSeed=player.PortraitSeed,appearance=player.Appearance}
		local stories={}
		for index=1,9 do
			local scope=index<=3 and"Club"or index<=6 and"Nation"or"Global"
			local previewKind=index==1 and"Interview"or index==2 and"PlayerShowcase"or index==3 and"Transfer"or index%3==0 and"Trophy"or"Match"
			local designVariant=index==4 and"CrestClash"or index==5 and"SquadSplit"or"StarDuel"
			local graphicData=previewKind=="Match"and{Competition="ENGLAND LEAGUE",Status="FULL TIME",DateLabel="MATCHDAY 3",Home={Name="NOVA ATHLETIC",BadgeImage="rbxassetid://0",BadgeIdentity={PrimaryColor="245BFF",SecondaryColor="F5F7F2",AccentColor="FFCB45",BadgeShape="Crest",BadgeSymbol="Falcon"}},Away={Name="METRO STORM",BadgeIdentity={PrimaryColor="D91E36",SecondaryColor="F5F7F2",AccentColor="111111",BadgeShape="Hex",BadgeSymbol="Tornado",BadgeText="MS",BadgePattern="Vertical Stripes",LogoVersion=2,IdentitySource="SemanticClub"}},HomeScore=2,AwayScore=1,HomePlayers={"ALEX VALE","MICAH REED","LUIS RAY","NOAH FINN"},AwayPlayers={"JAY STORM","THEO MARS","OMAR WEST","LEO DAWN"},HomeStar="ALEX VALE",AwayStar="JAY STORM",DesignVariant=designVariant}or previewKind=="Transfer"and{Status="AGREEMENT",PlayerName="PLAYER 1",From={Name="NOVA ATHLETIC"},To={Name="METRO STORM"},FeeLabel="42.0M COINS"}or nil
			table.insert(stories,{StableId="newsroom:"..index,TypeId=string.lower(scope)..".player_interview.feature",Scope=scope,Category=index==1 and"WORLD INTERVIEW"or"MATCH REPORT",Reporter="VOLTRA NEWS",Headline="DETAILED FOOTBALL HEADLINE "..index,CardTitle="SIMPLE STORY TITLE "..index,Summary="The concise report summary is shown here.",Detail="This longer article explanation records the simulated event and gives the player the full context requested.",Quote=index==1 and"We earned the moment together."or nil,Day=3,Priority=10-index,PreviewKind=previewKind,Player=index<=2 and portrait or nil,PlayerStats=index==2 and{Appearances=8,Goals=6,Assists=3,AverageRating=8.4,CurrentStreak=4}or nil,GraphicData=graphicData})
		end
		local component=require(StarterPlayer.StarterPlayerScripts.VTRClient.Components.WorldNewsWorkspace)
		local board=component.new(host,{Stories=stories,Mobile=false});task.wait()
		expect(board.Name=="WorldNewsWorkspace"and board:FindFirstChild("NewsBoard")~=nil,"Editorial newsroom shell is missing")
		for _,scope in{"All","Club","Nation","Global"}do local tab=board:FindFirstChild("News"..scope.."Tab",true);expect(tab~=nil and tab:IsA("TextButton")and tab:GetAttribute("VTRNewsScope")==scope,"News desk filter is missing: "..scope)end
		local cards={}
		local playerViewports=0
		for _,item in board:GetDescendants()do if item.Name=="NewsStoryCard"then
			table.insert(cards,item);expect(item:IsA("TextButton")and item:GetAttribute("VTRStoryId")~="","News tile is not an accessible story action")
			local viewport=item:FindFirstChildWhichIsA("ViewportFrame",true)
			local kind=tostring(item:GetAttribute("VTRNewsType")or"")
			if viewport then playerViewports+=1;expect(viewport:GetAttribute("VTRPlayerNewsViewport")==true and (viewport:GetAttribute("VTRPreviewKind")=="Interview"or viewport:GetAttribute("VTRPreviewKind")=="PlayerShowcase"),"A non-player story created a ViewportFrame")
			else local graphic=item:FindFirstChild("NewsGraphicPreview",true);expect(graphic~=nil and graphic:GetAttribute("VTRDesignedNewsGraphic")==true,"Non-player story is missing its designed 2D graphic")end
		end end
		expect(#cards==9,"The editorial grid did not render every available report")
		expect(playerViewports==2,"ViewportFrames are not restricted to the interview and player-showcase stories")
		local fixtureCard=nil;local transferCard=nil;local fixtureVariants={};local imageLogos=0;local generatedLogos=0
		for _,card in cards do
			if card:GetAttribute("VTRPreviewKind")=="Match"then
				fixtureCard=fixtureCard or card
				local graphic=card:FindFirstChild("NewsGraphicPreview",true);local variant=graphic and graphic:GetAttribute("VTRFixtureDesignVariant")
				fixtureVariants[tostring(variant)]=true
				local fixtureBadges=0;for _,item in card:GetDescendants()do if item.Name=="NewsTeamBadge"then fixtureBadges+=1;expect(item:GetAttribute("VTRTeamLogo")==true,"Fixture badge is not using the team-logo renderer");if item:GetAttribute("VTRTeamLogoSource")=="Image"then imageLogos+=1;expect(item:FindFirstChild("NewsTeamLogoImage")~=nil,"Uploaded team logo was not rendered")elseif item:GetAttribute("VTRTeamLogoSource")=="Generated"then generatedLogos+=1;expect(item:FindFirstChild("GeneratedBadge")~=nil,"Team without a logo did not receive its generated crest")else error("Fixture team logo has no source",2)end end end
				expect(fixtureBadges==2 and card:FindFirstChild("FixtureScore",true)~=nil and card:FindFirstChildWhichIsA("ViewportFrame",true)==nil,"Fixture news does not show its two club badges, score, and designed poster")
			elseif card:GetAttribute("VTRPreviewKind")=="Transfer"then transferCard=card end
		end
		expect(fixtureCard~=nil and fixtureVariants.CrestClash and fixtureVariants.SquadSplit and fixtureVariants.StarDuel,"The fixture feed did not render all three crest-clash, split-squad, and star-duel poster families")
		expect(imageLogos>0 and generatedLogos>0,"Fixture designs did not cover both uploaded team logos and generated team crests")
		expect(board:FindFirstChild("ClubMonogram",true)~=nil and board:FindFirstChild("LogoStripe",true)~=nil,"Generated fixture crests are missing their team monogram or identity pattern")
		expect(board:FindFirstChild("FixturePlayerBust",true)==nil and board:FindFirstChild("PlayerHead",true)==nil and board:FindFirstChild("PlayerKit",true)==nil,"Fixture posters still contain the removed player-character silhouettes")
		expect(board:FindFirstChild("FixtureStadiumBand",true)~=nil,"The night fixture treatment is missing its stadium presentation")
		for _,card in cards do if card:GetAttribute("VTRPreviewKind")=="Match"then local graphic=card:FindFirstChild("NewsGraphicPreview",true);expect(graphic and graphic:GetAttribute("VTRFixtureLogoOnly")==true,"A fixture poster is not marked as a logo-only design")end end
		expect(transferCard~=nil,"Transfer design test story is missing")
		local transferBadges=0;for _,item in transferCard:GetDescendants()do if item.Name=="NewsTeamBadge"then transferBadges+=1 end end
		expect(transferBadges==2 and transferCard:FindFirstChild("TransferArrow",true)~=nil and transferCard:FindFirstChild("TransferFee",true)~=nil and transferCard:FindFirstChildWhichIsA("ViewportFrame",true)==nil,"Transfer news is missing its designed clubs, direction, or fee")
		local featured=board:FindFirstChild("NewsStoryCard",true);expect(featured~=nil,"Featured story is missing")
		local interviewModel=featured:FindFirstChild("NewsPreviewWorld",true)and featured:FindFirstChild("NewsPreviewWorld",true):FindFirstChildWhichIsA("Model")
		expect(interviewModel~=nil and string.find(interviewModel.Name,"CardPortraitPlayer_",1,true)~=nil,"Interview preview does not use the actual player model")
		expect(board:FindFirstChild("PlayerSeasonStats",true)~=nil,"Player showcase does not show current-season statistics over the posed player")
		local open=featured:FindFirstChild("OpenArticle");expect(open~=nil and open:IsA("BindableEvent"),"News tile has no article-open contract");open:Fire();task.wait()
		local detail=board:FindFirstChild("NewsStoryDetail");expect(detail~=nil and detail:FindFirstChild("ArticleHeadline",true)~=nil and detail:FindFirstChild("ArticleDetail",true)~=nil and detail:FindFirstChild("ArticlePreview",true)~=nil,"Clicking a news tile does not open the detailed article treatment")
		expect(detail:FindFirstChild("ArticleBody",true)~=nil and detail:FindFirstChild("UpvoteNewsArticleButton",true)~=nil,"Detailed article is not scrollable or has no upvote action")
		local close=detail:FindFirstChild("CloseNewsArticleButton",true);expect(close~=nil and close:IsA("TextButton"),"Detailed article cannot be closed")

		local mobileHost=Instance.new("Frame");mobileHost.BackgroundTransparency=1;mobileHost.Size=UDim2.fromOffset(390,950);mobileHost.Position=UDim2.fromOffset(1210,0);mobileHost.Parent=screen
		local mobileBoard=component.new(mobileHost,{Stories=stories,Mobile=true});task.wait()
		local mobileCards={};for _,item in mobileBoard:GetDescendants()do if item.Name=="NewsStoryCard"then table.insert(mobileCards,item)end end
		table.sort(mobileCards,function(a,b)return a.AbsolutePosition.Y<b.AbsolutePosition.Y end)
		expect(#mobileCards==9 and mobileCards[1].AbsolutePosition.Y+mobileCards[1].AbsoluteSize.Y<mobileCards[2].AbsolutePosition.Y,"Mobile news tiles overlap instead of using a readable single-column feed")
		screen:Destroy()
	end)
	test("calendar renders live action progress for the day-three captain task",function()
		local screen=Instance.new("ScreenGui");screen.Name="ClubTaskProgressUITest";screen.IgnoreGuiInset=true;screen.Parent=CoreGui
		local host=Instance.new("Frame");host.BackgroundTransparency=1;host.Size=UDim2.fromOffset(1200,760);host.Parent=screen
		local state=fakeState();local month=state.Management.CalendarMonth
		month.Cells[8].Events={{Kind="Fixture",Title="MATCHDAY 1",Matchday=1,Opponent="NOVA ATHLETIC",Played=true,HomeScore=2,AwayScore=1,HomeBadgeIdentity={PrimaryColor="B7FF1A",SecondaryColor="050505",AccentColor="D9D9D9",BadgeShape="Shield",BadgeSymbol="Volt V"},OpponentBadgeIdentity={PrimaryColor="245BFF",SecondaryColor="F5F7F2",AccentColor="FFCB45",BadgeShape="Crest",BadgeSymbol="Falcon"}}}
		month.SelectedEvents={{Title="Choose captain",Kind="Management",TaskKind="Captain",Day=3,IsTask=true,TaskId="choose_captain",Completed=false,CanAcknowledge=false,Navigate="SQUAD",Anchor="OfficialSquadWorkspace",ProgressCurrent=0,ProgressRequired=1}}
		local view=require(StarterPlayer.StarterPlayerScripts.VTRClient.Components.ClubCalendarView).new(host,{Month=month,Mobile=false,OnAdvance=function()end,OnSelectDay=function()end,OnEvent=function()end});task.wait()
		local captain:any=nil
		local boundaryCells=0;local exactWindowDate=false;local matchdayLabel=false
		for _,item in view:GetDescendants()do if item:IsA("TextButton")and item:GetAttribute("VTRTaskId")=="choose_captain"then captain=item end;if item:IsA("TextButton")and item:GetAttribute("VTRTransferWindowBoundary")==true then boundaryCells+=1 end;if item:IsA("TextLabel")and string.find(item.Text,"CLOSES 28 AUGUST 2026",1,true)then exactWindowDate=true end;if item:IsA("TextLabel")and item.Text=="MATCHDAY 1"then matchdayLabel=true end end
		expect(captain~=nil and string.find(captain.Text,"0/1",1,true)~=nil and captain:GetAttribute("VTRProgressRequired")==1,"Captain checklist does not render persisted progress")
		expect(boundaryCells==2 and exactWindowDate,"Calendar does not visibly identify transfer-window boundaries and the exact closing date")
		expect(view:FindFirstChild("CalendarHomeLogo",true)~=nil and view:FindFirstChild("CalendarOpponentLogo",true)~=nil and matchdayLabel,"Known calendar fixture does not render both team logos, matchday number, and the result")
		local lockedCell=nil;for _,item in view:GetDescendants()do if item.Name=="CalendarCell"and item:GetAttribute("VTRCalendarLocked")==true then lockedCell=item break end end;expect(lockedCell~=nil and lockedCell:IsA("TextButton")and lockedCell.Active==false,"Future calendar dates are not visibly and interactively locked")
		screen:Destroy()
	end)
	test("competition tasks render distinct accurate destinations",function()
		local screen=Instance.new("ScreenGui");screen.Name="CompetitionTaskDestinationUITest";screen.IgnoreGuiInset=true;screen.Parent=CoreGui
		local function renderTask(state:any,taskInfo:any):any
			state.Management.CalendarMonth.CurrentDay=6;state.Management.CalendarMonth.SelectedDay=6;state.Management.CalendarMonth.CurrentTasks={taskInfo};state.Management.CalendarMonth.SelectedEvents={taskInfo}
			local fake:any={};function fake:GetState():any return{Success=true,Message="Loaded",Data=state}end
			local page=require(StarterPlayer.StarterPlayerScripts.VTRClient.Pages.CampaignPage).new({CampaignService=fake,ViewportWidth=1200,InitialTab="COMPETITIONS",InitialFocusedTask=taskInfo,Toast=function()end,Navigate=function()end})
			page.Size=UDim2.fromOffset(1200,900);page.Visible=true;page.Parent=screen
			for _=1,20 do if page:FindFirstChild("RivalRevealSection",true)then break end;task.wait()end
			return page
		end
		local analysisState=fakeState();analysisState.Management.Preseason.State={Selected=true,TournamentId="regional",Fixtures={{FixtureId="preseason:regional:1",Day=7,Opponent="NOVA ATHLETIC",TacticLabel="Aggressive high press",StarPlayerName="L. MORENO",ScoutSummary="Attack the space behind both fullbacks.",Played=false}}}
		local analysisTask={Title="Analyse opponent",Kind="Management",TaskKind="Acknowledge",Briefing="Review the opponent.",Day=6,IsTask=true,TaskId="analyse_opponent",Completed=false,CanAcknowledge=true,Navigate="COMPETITIONS",Anchor="RivalRevealSection",DestinationLabel="OPPONENT SCOUT REPORT",ProgressCurrent=0,ProgressRequired=1}
		local analysisPage=renderTask(analysisState,analysisTask)
		local reveal=analysisPage:FindFirstChild("RivalRevealSection",true);local tour=analysisPage:FindFirstChild("PreseasonTournamentSection",true)
		expect(reveal~=nil and reveal:GetAttribute("VTRCompetitionTask")=="analyse_opponent","Opponent task did not reach its scout-report destination")
		expect(tour~=nil,"Selected preseason destination disappeared after the tour was locked")
		local analysisText="";for _,item in reveal:GetDescendants()do if item:IsA("TextLabel")then analysisText..=" "..item.Text end end
		expect(string.find(analysisText,"NOVA ATHLETIC",1,true)~=nil and string.find(analysisText,"AGGRESSIVE HIGH PRESS",1,true)~=nil and string.find(analysisText,"L. MORENO",1,true)~=nil,"Opponent task repeats generic competition copy instead of fixture intelligence")
		local formationDots=0;local strengthDots=0;local weaknessDots=0;for _,item in reveal:GetDescendants()do if item.Name=="OpponentFormationDot"then formationDots+=1 elseif item.Name=="OpponentStrengthDot"then strengthDots+=1 elseif item.Name=="OpponentWeaknessDot"then weaknessDots+=1 end end
		expect(reveal:FindFirstChild("OpponentTeamLogo",true)~=nil and reveal:FindFirstChild("OpponentKeyPlayerFace",true)~=nil and formationDots==11 and strengthDots==3 and weaknessDots==3,"Opponent report is missing its team logo, key-player face, formation, or three strengths and weaknesses")
		analysisPage:Destroy()
		local tourState=fakeState();local tourTask={Title="Choose preseason tournament",Kind="Management",TaskKind="Preseason",Briefing="Choose a tour.",Day=6,IsTask=true,TaskId="choose_preseason",Completed=false,CanAcknowledge=false,Navigate="COMPETITIONS",Anchor="PreseasonTournamentSection",DestinationLabel="PRESEASON TOUR SELECTION",ProgressCurrent=0,ProgressRequired=1}
		local tourPage=renderTask(tourState,tourTask);local selection=tourPage:FindFirstChild("PreseasonTournamentSection",true)
		expect(selection~=nil and selection:GetAttribute("VTRCompetitionTask")=="choose_preseason","Preseason task did not reach tour selection")
		local selectionText="";for _,item in selection:GetDescendants()do if item:IsA("TextLabel")then selectionText..=" "..item.Text end end
		expect(string.find(selectionText,"CHOOSE YOUR PRESEASON TOURNAMENT",1,true)~=nil,"Preseason task does not describe its actual action")
		screen:Destroy()
	end)
	test("academy report renders three actionable face cards without a season timeline",function()
		local screen=Instance.new("ScreenGui");screen.Name="AcademyReportUITest";screen.IgnoreGuiInset=true;screen.Parent=CoreGui
		local host=Instance.new("Frame");host.BackgroundTransparency=1;host.Size=UDim2.fromOffset(1200,700);host.Parent=screen
		local report=require(StarterPlayer.StarterPlayerScripts.VTRClient.Components.AcademyReportWorkspace).new(host,{Academy=fakeState().Management.Academy,Mobile=false,OnCallUp=function()end,OnRelease=function()end});task.wait()
		local cards=0;local faces=0;local callUps=0;local releases=0;for _,item in report:GetDescendants()do if item.Name=="AcademyProspectCard"then cards+=1 elseif item.Name=="AcademyFaceIcon"then faces+=1 elseif item.Name=="AcademyCallUpButton"then callUps+=1 elseif item.Name=="AcademyReleaseButton"then releases+=1 end end
		expect(cards==3 and faces==3 and callUps==3 and releases==3,"Academy report is not a three-player actionable face list")
		local archive=require(StarterPlayer.StarterPlayerScripts.VTRClient.Components.ClubArchiveWorkspace).new(host,{Alumni={},Recruitment={},Trophies={}})
		local hasTimeline=false;for _,item in archive:GetDescendants()do if item:IsA("TextLabel")and string.find(item.Text,"SEASON TIMELINE",1,true)then hasTimeline=true break end end;expect(not hasTimeline,"Removed season timeline still renders")
		screen:Destroy()
	end)
	test("official squad registration offers academy signings or player packs",function()
		local screen=Instance.new("ScreenGui");screen.Name="OfficialSquadRegistrationUITest";screen.IgnoreGuiInset=true;screen.Parent=CoreGui
		local host=Instance.new("Frame");host.BackgroundTransparency=1;host.Size=UDim2.fromOffset(1200,760);host.Parent=screen
		local component=require(StarterPlayer.StarterPlayerScripts.VTRClient.Components.OfficialSquadWorkspace)
		local academyState={Players={},Count=0,Required=22,RegistrationComplete=false,OwnedPlayerCount=19,AcademyAvailable=3,NeededFor22=3,CanCompleteWithAcademy=true,RequiresPack=false}
		local academy=component.new(host,{Squad=academyState,OnAutoRegister=function()end,OnGetPacks=function()end,OnPlayer=function()end});task.wait()
		local academyAction=academy:FindFirstChild("OfficialSquadRegistrationAction",true)
		expect(academyAction~=nil and academyAction:IsA("TextButton") and academyAction.Text=="SIGN 3 ACADEMY & REGISTER" and academyAction:GetAttribute("VTRRegistrationAction")=="Academy","Academy registration action is not explicit")
		academy:Destroy()
		local packState={Players={},Count=18,Required=22,RegistrationComplete=false,OwnedPlayerCount=18,AcademyAvailable=0,NeededFor22=4,CanCompleteWithAcademy=false,RequiresPack=true}
		local packs=component.new(host,{Squad=packState,OnAutoRegister=function()end,OnGetPacks=function()end,OnPlayer=function()end});task.wait()
		local packAction=packs:FindFirstChild("OfficialSquadRegistrationAction",true)
		expect(packAction~=nil and packAction:IsA("TextButton") and packAction.Text=="OPEN PLAYER PACKS" and packAction:GetAttribute("VTRRegistrationAction")=="Packs","Pack recovery action is missing from an underfilled squad")
		packs:Destroy()
		local registered=fakeState().Management.OfficialSquad
		registered.Players[2].CardInstanceId="academy:legacy:goalkeeper";registered.Players[2].Name="ACADEMY KEEPER";registered.Players[2].PortraitSeed="academy:legacy:seed";registered.Players[2].Appearance={}
		local opened=""
		local roster=component.new(host,{Squad=registered,OnAutoRegister=function()end,OnGetPacks=function()end,OnPlayer=function(cardId:string)opened=cardId end});task.wait()
		local rows={};local academyRow=nil;for _,item in roster:GetDescendants()do if item.Name=="OfficialSquadPlayerCard"then table.insert(rows,item);if item:GetAttribute("VTRCardInstanceId")=="academy:legacy:goalkeeper"then academyRow=item end end end
		expect(#rows==22,"A malformed promoted goalkeeper stopped the roster before defenders, midfielders, and attackers rendered")
		expect(roster:FindFirstChild("OfficialSquadPortraitFallback",true)~=nil,"Legacy academy portrait did not receive a safe roster fallback")
		expect(academyRow~=nil and academyRow:GetAttribute("VTRPlayerAction")=="OpenDossier","Promoted academy player has no dossier action")
		local open=academyRow:FindFirstChild("OpenPlayerDossier");expect(open~=nil and open:IsA("BindableEvent"),"Academy row click contract is missing");open:Fire();task.wait();expect(opened=="academy:legacy:goalkeeper","Academy row did not open its player-management workspace")
		screen:Destroy()
	end)
	test("coach shortlist renders every card and tolerates legacy portrait data",function()
		local screen=Instance.new("ScreenGui");screen.Name="CoachShortlistUITest";screen.IgnoreGuiInset=true;screen.Parent=CoreGui
		local host=Instance.new("Frame");host.BackgroundTransparency=1;host.Size=UDim2.fromOffset(1200,760);host.Parent=screen
		local shortlist={}
		for index=1,30 do table.insert(shortlist,{CoachId="ui-coach:"..index,Name="COACH "..index,Nationality="ENGLAND",Rating=70+index%20,StarRating=math.clamp(math.ceil(index/6),1,5),Specialisation="Passing",Capacity=5,DevelopmentStyle="Pattern play",Cost=20,FinanceCost=4500,PositiveTrait="Combination play",Limitation="Small groups preferred",PortraitSeed=9000+index,Face=index==1 and{SkinTone=2,HairStyle=3,Expression="Focused"}or{skinTone="Brown",faceShape="Oval",eyeType="Focused",eyebrowType="Straight",noseType="Straight",mouthType="Focused",hairStyle="BuzzCut",hairColor="Black",facialHair="None",facialHairColor="Black",bodyBuild="Balanced",heightClass="Average",portraitExpression="Focused",specialPortrait=false,accessoryType="None",accessoryColor="Black",avatarVersion="R6",cardPose="CalmPortrait",celebrationStyle="Calm",walkStyle="Balanced"}})end
		local section=require(StarterPlayer.StarterPlayerScripts.VTRClient.Components.CoachMarketWorkspace).new(host,{Coaching={TrainingCredits=120,MaximumStaff=6,Staff={},Shortlist=shortlist},Mobile=false,OnHire=function()end});task.wait()
		local cards={};for _,item in section:GetDescendants()do if string.find(item.Name,"CoachCard",1,true)==1 then
			table.insert(cards,item);expect(item:GetAttribute("VTRCoachCardReady")==true,"Coach card construction stopped before its controls rendered")
			local portrait=item:FindFirstChild("CoachPortrait",true);expect(portrait~=nil or item:FindFirstChild("CoachPortraitFallback",true)~=nil,"Coach card has no portrait or safe fallback")
			if portrait then expect(portrait:GetAttribute("VTRPortraitRole")=="Coach"and portrait:FindFirstChild("CoachTie",true)~=nil and portrait:FindFirstChild("CoachLeftLapel",true)~=nil,"Coach portrait still uses the player jersey instead of formalwear")end
			local stars=item:FindFirstChild("CoachStarRating",true);expect(stars~=nil and stars:IsA("TextLabel")and stars.TextSize>=13,"Coach star rating is still too small")
			expect(item:FindFirstChild("CutCornerAccent",true)==nil,"Coach card still renders the orange corner block")
		end end
		expect(#cards==30,"Coach shortlist did not render all 30 candidates")
		local first=section:FindFirstChild("CoachCard1",true);local second=section:FindFirstChild("CoachCard2",true)
		expect(first~=nil and second~=nil and first.AbsoluteSize.X>0 and first.AbsoluteSize.Y>0 and second.AbsolutePosition.X>first.AbsolutePosition.X,"Desktop coach shortlist grid collapsed or overlapped")
		screen:Destroy()
	end)
	test("training session shows a live countdown and loading progress bar",function()
		local screen=Instance.new("ScreenGui");screen.Name="TrainingProgressUITest";screen.IgnoreGuiInset=true;screen.Parent=CoreGui
		local host=Instance.new("Frame");host.BackgroundTransparency=1;host.Size=UDim2.fromOffset(1200,760);host.Parent=screen
		local player=fakeState().Management.OfficialSquad.Players[1];local now=os.time()
		local session={SessionId="ui-training",CoachId="ui-coach",CoachName="TEST COACH",Focus="Passing",PlayerIds={player.CardInstanceId},StartedAt=now-2,CompletesAt=now+2,Progress=.5,Processed=false}
		local view=require(StarterPlayer.StarterPlayerScripts.VTRClient.Components.TrainingGroundWorkspace).new(host,{Staff={},Players={player},Sessions={session},FitnessRecoveryCount=0,Mobile=false,OnSchedule=function()end,OnRest=function()end,OnRefresh=function()end});task.wait()
		local fill=view:FindFirstChild("TrainingProgressFill",true);local status=view:FindFirstChild("TrainingTimeRemaining",true);local percent=view:FindFirstChild("TrainingProgressPercent",true)
		expect(fill~=nil and status~=nil and percent~=nil,"Training progress controls are missing")
		expect(status:IsA("TextLabel")and string.find(status.Text,"REMAINING",1,true)~=nil and string.find(status.Text,"ONLINE OR OFFLINE",1,true)==nil,"Training session does not show its countdown time")
		local before=fill.Size.X.Scale;task.wait(.2);expect(fill.Size.X.Scale>before,"Training progress bar does not advance while the session is active")
		screen:Destroy()
	end)
	test("player messages use chat bubbles avatars and spaced quick replies",function()
		local screen=Instance.new("ScreenGui");screen.Name="PlayerMessagesUITest";screen.IgnoreGuiInset=true;screen.Parent=CoreGui
		local host=Instance.new("Frame");host.BackgroundTransparency=1;host.Size=UDim2.fromOffset(1100,1400);host.Parent=screen
		local player=fakeState().Management.OfficialSquad.Players[1]
		player.Relationship={History={{Day=1,Manager="Your recent form has lifted the team.",Player="I appreciate that, boss."}},Relationship={ManagerSessionsThisWeek=0},Mood={State="Happy",Emoji="🙂",Modifier=1}}
		player.RolePromise=player.Promise
		player.ContractMatches=player.Contract.MatchesRemaining
		player.ContractNegotiation={Agent=player.Agent,Contract=player.Contract,MaximumRounds=4,Negotiation={Status="AgentNegotiation",Round=1,PlayerAcceptance=70,AgentAcceptance=45,AgentMessage="Agent has revised the contract.",Desired={PromisedRole="Important Player",WeeklyWage=1900,LengthMatches=30,SigningBonus=4500,AppearanceBonus=240,ReleaseClause=145000,PerformanceBonus=480,AgentFee=2200,QualificationBonus=0},CounterOffer={PromisedRole="Important Player",WeeklyWage=1900,LengthMatches=30,SigningBonus=4500,AppearanceBonus=240,ReleaseClause=145000,PerformanceBonus=480,AgentFee=2200,QualificationBonus=0},CounterChanges={{Key="PromisedRole",Label="ROLE PROMISE",Kind="Role",Direction="+",Delta=1,From="Role Player",To="Important Player"},{Key="WeeklyWage",Label="WAGE",Kind="Money",Direction="+",Delta=190,From=1710,To=1900},{Key="ReleaseClause",Label="RELEASE CLAUSE",Kind="Money",Direction="-",Delta=10000,From=155000,To=145000}}}}
		player.Boosters={Definitions={physical={Name="PHYSICAL"},defending={Name="DEFENDING"},fitness_protection={Name="FITNESS PROTECTION"}},Inventory={physical=1,defending=1,fitness_protection=1},PlayerState={Active={}}}
		local workspace=require(StarterPlayer.StarterPlayerScripts.VTRClient.Components.PlayerManagementWorkspace).new(host,{Player=player,OnConversation=function()end,OnRole=function()end,OnCaptain=function()end,OnStartNegotiation=function()end,OnContractConversation=function()end,OnContractOffer=function()end,OnCancelNegotiation=function()end,OnSignContract=function()end,OnBooster=function()end})
		task.wait()
		local captainAction=workspace:FindFirstChild("SetCaptainButton",true)
		expect(captainAction~=nil and captainAction:IsA("TextButton")and captainAction:GetAttribute("VTRCaptainSelected")==true,"Player dossier does not expose persisted captain selection")
		local contract=workspace:FindFirstChild("ContractNegotiationSection",true)
		local development=workspace:FindFirstChild("PlayerDevelopmentSection",true)
		expect(contract~=nil and development~=nil,"Contract and development sections are not separated")
		local counter=contract:FindFirstChild("AgentCounterPanel",true);local counterText=contract:FindFirstChild("AgentCounterChanges",true);local cancel=contract:FindFirstChild("CancelContractNegotiationButton",true)
		expect(counter~=nil and counter.Visible==true and counterText~=nil and counterText:IsA("TextLabel")and string.find(counterText.Text,"+ 190",1,true)~=nil and string.find(counterText.Text,"- 10,000",1,true)~=nil,"Agent revision does not show signed yellow counter demands")
		expect(cancel~=nil and cancel:IsA("TextButton"),"Agent counteroffer cannot be cancelled")
		local expectedTerms={PromisedRole=true,WeeklyWage=true,LengthMatches=true,SigningBonus=true,AppearanceBonus=true,ReleaseClause=true,PerformanceBonus=true,AgentFee=true}
		local termCount=0
		local termCards={}
		for _,item in contract:GetDescendants()do if item.Name=="ContractTermCard"then local key=tostring(item:GetAttribute("VTRContractTerm")or"");expect(expectedTerms[key]==true,"Unexpected contract category "..key);if key=="WeeklyWage"then expect(item:GetAttribute("VTRContractValue")==1900,"Editable terms did not start from the agent's revised contract")end;expectedTerms[key]=nil;termCount+=1;table.insert(termCards,item) elseif item:IsA("TextButton")then expect(item:GetAttribute("VTRBoosterId")==nil,"Development booster leaked into contract negotiation")end end
		expect(termCount==8 and next(expectedTerms)==nil,"Contract negotiation does not expose all eight real terms")
		for first=1,#termCards-1 do for second=first+1,#termCards do local a,b=termCards[first],termCards[second];local overlapX=a.AbsolutePosition.X<b.AbsolutePosition.X+b.AbsoluteSize.X and b.AbsolutePosition.X<a.AbsolutePosition.X+a.AbsoluteSize.X;local overlapY=a.AbsolutePosition.Y<b.AbsolutePosition.Y+b.AbsoluteSize.Y and b.AbsolutePosition.Y<a.AbsolutePosition.Y+a.AbsoluteSize.Y;expect(not(overlapX and overlapY),"Contract term controls overlap")end end
		expect(development.AbsolutePosition.Y>=contract.AbsolutePosition.Y+contract.AbsoluteSize.Y,"Player Development overlaps contract negotiation")
		for _,boosterId in{"physical","defending","fitness_protection"}do local found=false;for _,item in development:GetDescendants()do if item:IsA("TextButton")and item:GetAttribute("VTRBoosterId")==boosterId then found=true break end end;expect(found,boosterId.." is missing from Player Development")end
		local rows=0
		local avatars=0
		for _,item in workspace:GetDescendants()do if item.Name=="ChatMessageRow"then rows+=1 elseif item.Name=="ChatAvatar"then avatars+=1 end end
		expect(rows==2 and avatars==2,"Conversation history did not render paired chat bubbles with speaker avatars")
		local replies=workspace:FindFirstChild("QuickReplyGrid",true)
		expect(replies~=nil,"Quick-reply tray is missing")
		local buttons={}
		for _,item in replies:GetChildren()do if item:IsA("TextButton")then table.insert(buttons,item);expect(item.AbsoluteSize.Y>=40,"Quick-reply target is below the accessibility height")end end
		expect(#buttons==6,"Quick-reply tray does not expose all six conversation options")
		for first=1,#buttons-1 do for second=first+1,#buttons do local a,b=buttons[first],buttons[second];local overlapX=a.AbsolutePosition.X<b.AbsolutePosition.X+b.AbsoluteSize.X and b.AbsolutePosition.X<a.AbsolutePosition.X+a.AbsoluteSize.X;local overlapY=a.AbsolutePosition.Y<b.AbsolutePosition.Y+b.AbsoluteSize.Y and b.AbsolutePosition.Y<a.AbsolutePosition.Y+a.AbsoluteSize.Y;expect(not(overlapX and overlapY),"Quick-reply buttons overlap")end end
		screen:Destroy()
	end)
	test("matchday replaces the calendar with both elevens and play or coach actions",function()
		local screen=Instance.new("ScreenGui");screen.Name="ClubMatchdayUITest";screen.IgnoreGuiInset=true;screen.Parent=CoreGui
		local state=fakeState();local homeXI={};local awayXI={}
		for index=1,11 do table.insert(homeXI,{Number=index,PlayerId="home:"..index,Name="HOME PLAYER "..index,ShortName="H. PLAYER "..index,Position=index==1 and"GK"or index<6 and"DEF"or index<9 and"MID"or"ST",Overall=70+index});table.insert(awayXI,{Number=index,PlayerId="away:"..index,Name="AWAY PLAYER "..index,ShortName="A. PLAYER "..index,Position=index==1 and"GK"or index<6 and"DEF"or index<9 and"MID"or"ST",Overall=71+index})end
		local badge={PrimaryColor="B7FF1A",SecondaryColor="050505",AccentColor="D9D9D9",BadgePreset="Modern",BadgeShape="Shield",BadgeSymbol="Volt V",BadgeColorBehavior="Tri Color"}
		state.Matchday={Active=true,Day=7,RevealKey="7:ui-fixture",FixtureId="ui-fixture",Competition="CLUB LEAGUE",Home={Name="VOLTRA UNITED",Formation="4-3-3",Overall=81,BadgeIdentity=badge,StartingXI=homeXI},Away={Name="NOVA ATHLETIC",Formation="4-2-3-1",Overall=84,BadgeIdentity=badge,StartingXI=awayXI}}
		state.Management.CalendarMonth.CurrentDay=7
		local fake:any={};function fake:GetState():any return{Success=true,Message="Loaded",Data=state}end
		local page=require(StarterPlayer.StarterPlayerScripts.VTRClient.Pages.CampaignPage).new({CampaignService=fake,ViewportWidth=1200,DisableMatchdayReveal=true,Toast=function()end,Navigate=function()end})
		page.Size=UDim2.fromOffset(1200,900);page.Visible=true;page.Parent=screen
		for _=1,20 do if page:FindFirstChild("ClubMatchdayTakeover",true)then break end;task.wait()end
		local takeover=page:FindFirstChild("ClubMatchdayTakeover",true)
		expect(takeover~=nil and takeover:GetAttribute("VTRCalendarReplaced")==true,"Matchday did not replace the HQ calendar")
		expect(page:FindFirstChild("ClubCalendarView",true)==nil,"Calendar remains visible during matchday")
		local home=takeover:FindFirstChild("HOMEStartingXI",true);local away=takeover:FindFirstChild("AWAYStartingXI",true)
		expect(home~=nil and home:GetAttribute("VTRPlayerCount")==11 and away~=nil and away:GetAttribute("VTRPlayerCount")==11,"Both confirmed elevens are not shown")
		local play=takeover:FindFirstChild("PlayMatchButton",true);local coach=takeover:FindFirstChild("CoachMatchButton",true);local matchup=takeover:FindFirstChild("MatchdayMatchupButton",true)
		expect(play~=nil and play:GetAttribute("VTRMatchAction")=="Manual" and coach~=nil and coach:GetAttribute("VTRMatchAction")=="Manage","Play and Coach actions are not wired to their match modes")
		expect(matchup~=nil and matchup:IsA("TextButton") and matchup:GetAttribute("VTRMatchAction")=="Manual","Large Team vs Team matchup is not interactive")
		local mobileHost=Instance.new("Frame");mobileHost.Name="MobileMatchdayHost";mobileHost.BackgroundTransparency=1;mobileHost.Size=UDim2.fromOffset(360,1100);mobileHost.Parent=screen
		local mobile=require(StarterPlayer.StarterPlayerScripts.VTRClient.Components.ClubMatchdayTakeover).new(mobileHost,{Matchday=state.Matchday,Mobile=true,OnPlay=function()end,OnCoach=function()end});task.wait()
		local mobileHome=mobile:FindFirstChild("HOMEStartingXI",true);local mobileAway=mobile:FindFirstChild("AWAYStartingXI",true);local mobilePlay=mobile:FindFirstChild("PlayMatchButton",true);local mobileCoach=mobile:FindFirstChild("CoachMatchButton",true)
		expect(mobileHome.AbsolutePosition.Y+mobileHome.AbsoluteSize.Y<mobileAway.AbsolutePosition.Y,"Mobile starting elevens overlap")
		expect(mobileAway.AbsolutePosition.Y+mobileAway.AbsoluteSize.Y<mobilePlay.AbsolutePosition.Y and mobilePlay.AbsolutePosition.Y+mobilePlay.AbsoluteSize.Y<mobileCoach.AbsolutePosition.Y,"Mobile roster and match actions overlap")
		expect(mobileCoach.AbsolutePosition.Y+mobileCoach.AbsoluteSize.Y<=mobile.AbsolutePosition.Y+mobile.AbsoluteSize.Y,"Mobile Coach action falls outside the takeover")
		screen:Destroy()
	end)
	return results
end

return Tests

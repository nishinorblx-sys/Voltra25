local Players = game:GetService("Players")

local function vtrClientRoot()
	local current = script

	while current do
		if current.Name == "VTRClient" or current.Name == "Client" then
			return current
		end

		current = current.Parent
	end

	local player = Players.LocalPlayer
	local playerScripts = player and player:FindFirstChild("PlayerScripts")
	local found = playerScripts and (playerScripts:FindFirstChild("VTRClient") or playerScripts:FindFirstChild("Client"))

	return found or script.Parent
end
--!strict
local PackRouletteAlignmentService = require(vtrClientRoot():WaitForChild("Services"):WaitForChild("PackRouletteAlignmentService"))
local ReplicatedStorage=game:GetService("ReplicatedStorage")
local TweenService=game:GetService("TweenService")
local Theme=require(ReplicatedStorage.VTR.Shared.Theme)
local Panel=require(script.Parent.Parent.Components.Panel)
local Button=require(script.Parent.Parent.Components.Button)
local ClubIdentityEditor=require(script.Parent.Parent.Components.ClubIdentityEditor)
local KitPreview=require(script.Parent.Parent.Components.KitPreview)
local BadgePreview=require(script.Parent.Parent.Components.BadgePreview)
local LaunchService=require(script.Parent.Parent.Services.LaunchService)
local ClubDynastyService=require(script.Parent.Parent.Services.ClubDynastyService)
local Controller={};Controller.__index=Controller

local function label(parent:Instance,value:string,y:number,size:number,color:Color3,font:Enum.Font,height:number?):TextLabel local result=Instance.new("TextLabel");result.BackgroundTransparency=1;result.Position=UDim2.fromOffset(34,y);result.Size=UDim2.new(1,-68,0,height or 34);result.Text=value;result.TextColor3=color;result.TextSize=size;result.Font=font;result.TextWrapped=true;result.TextXAlignment=Enum.TextXAlignment.Left;result.Parent=parent;return result end
local function input(parent:Instance,placeholder:string,value:string,y:number):TextBox local box=Instance.new("TextBox");box.BackgroundColor3=Theme.Colors.Gunmetal;box.BorderSizePixel=0;box.Position=UDim2.fromOffset(34,y);box.Size=UDim2.new(1,-68,0,52);box.PlaceholderText=placeholder;box.Text=value;box.TextColor3=Theme.Colors.White;box.PlaceholderColor3=Theme.Colors.Muted;box.TextSize=14;box.Font=Theme.Fonts.Strong;box.ClearTextOnFocus=false;box.Parent=parent;local corner=Instance.new("UICorner");corner.CornerRadius=UDim.new(0,Theme.Radius.Medium);corner.Parent=box;return box end
local function rejectInput(box:TextBox,message:string)
	local originalPosition=box.Position
	box.TextColor3=Theme.Colors.Danger
	box.PlaceholderText=string.upper(message)
	local stroke=box:FindFirstChild("ValidationStroke")or Instance.new("UIStroke")
	stroke.Name="ValidationStroke";stroke.Color=Theme.Colors.Danger;stroke.Thickness=2;stroke.Transparency=0;stroke.Parent=box
	local shifts={-10,10,-7,7,0}
	for index,shift in ipairs(shifts)do
		task.delay((index-1)*.045,function()
			if box.Parent then TweenService:Create(box,TweenInfo.new(.04),{Position=originalPosition+UDim2.fromOffset(shift,0),BackgroundColor3=Color3.fromHex("3A1016")}):Play()end
		end)
	end
	task.delay(.45,function()
		if not box.Parent then return end
		TweenService:Create(box,TweenInfo.new(.18),{Position=originalPosition,BackgroundColor3=Theme.Colors.Gunmetal}):Play()
		TweenService:Create(stroke,TweenInfo.new(.22),{Transparency=1}):Play()
		box.TextColor3=Theme.Colors.White
	end)
end

function Controller.new(root:Frame,flow:any,progression:any)
	local saved=progression.Onboarding or{};local stage=1
	local tutorial=type(saved.Tutorial)=="table"and saved.Tutorial or{}
	local phase=tostring(tutorial.Phase or"")
	if phase=="DivisionIntroduction"or saved.DivisionIntroduced or saved.DivisionIntroductionAcknowledged then stage=12 elseif phase=="TransferChoice"or saved.StarterTransferCompleted or saved.StarterTransferSelected or saved.ClubFoundationMatchCompleted then stage=11 elseif saved.SquadFilled and saved.TacticalIdentityConfigured and(phase=="Movement"or phase=="Passing"or phase=="Shooting"or phase=="Defending"or phase=="FullMatch"or phase=="PenaltyShootout")then stage=10 elseif saved.SquadFilled and saved.TacticalIdentityConfigured then stage=10 elseif saved.TacticalIdentityConfigured then stage=9 elseif saved.StarterPackOpened then stage=8 elseif saved.StarterPackClaimed then stage=7 elseif saved.IdentityConfigured then stage=6 elseif saved.Abbreviation and saved.Abbreviation~=""then stage=4 elseif saved.ClubName and saved.ClubName~=""then stage=3 end
	return setmetatable({Root=root,Flow=flow,Progression=progression,Stage=stage,ClubName=saved.ClubName or"",Abbreviation=saved.Abbreviation or"",Identity=saved,Reveals={}},Controller)
end
function Controller:_request(action:string,payload:any?,field:TextBox?,fieldMessage:string?):any local response=LaunchService:Request(action,payload);if not response.Success then if field then rejectInput(field,fieldMessage or response.Message or"Not allowed")else self.Flow:Error("SETUP INTERRUPTED",response.Message)end;return nil end;return response end
function Controller:Start(onComplete:()->())
	self.OnComplete=onComplete;self.Overlay=Instance.new("Frame");self.Overlay.Name="FirstTimeFlow";self.Overlay.BackgroundColor3=Theme.Colors.Black;self.Overlay.BorderSizePixel=0;self.Overlay.Size=UDim2.fromScale(1,1);self.Overlay.ZIndex=70;self.Overlay.Parent=self.Root
	local player=Players.LocalPlayer
	local function resumeFoundation()
		if player:GetAttribute("VTRClubFoundationMatchCompleted")~=true or player:GetAttribute("VTRInMatch")==true or self.Stage>10 then return end
		self.Stage=11
		local screen=self.Root:FindFirstAncestorOfClass("ScreenGui")
		if screen then screen.Enabled=true end
		self.Root.Visible=true;self.Overlay.Visible=true;self:_render()
	end
	self.FoundationConnections={player:GetAttributeChangedSignal("VTRClubFoundationMatchCompleted"):Connect(resumeFoundation),player:GetAttributeChangedSignal("VTRInMatch"):Connect(resumeFoundation)}
	self:_render()
end
function Controller:_clear()for _,child in self.Overlay:GetChildren()do child:Destroy()end end
function Controller:_base(kicker:string,titleText:string,description:string):Frame
	self:_clear();local panel=Panel.new({Name="OnboardingPanel",Size=UDim2.fromOffset(780,500)});panel.AnchorPoint=Vector2.new(.5,.5);panel.Position=UDim2.fromScale(.5,.52);panel.ZIndex=71;panel.Parent=self.Overlay
	label(panel,"CLUB FOUNDATION  /  STEP "..self.Stage.." OF 12  /  "..kicker,26,9,Theme.Colors.Electric,Theme.Fonts.Strong);label(panel,titleText,59,28,Theme.Colors.White,Theme.Fonts.Display,44);label(panel,description,108,10,Theme.Colors.Muted,Theme.Fonts.Body,45)
	local track=Instance.new("Frame");track.BackgroundColor3=Theme.Colors.Gunmetal;track.BorderSizePixel=0;track.Position=UDim2.fromOffset(34,165);track.Size=UDim2.new(1,-68,0,5);track.Parent=panel;local fill=Instance.new("Frame");fill.BackgroundColor3=Theme.Colors.White;fill.BorderSizePixel=0;fill.Size=UDim2.fromScale(self.Stage/12,1);fill.Parent=track;return panel
end
function Controller:_button(parent:Instance,value:string,x:number,y:number,callback:()->(),primary:boolean?,width:number?):TextButton local button=Button.new({Text=value,Variant=primary and"Primary"or"Secondary",Size=UDim2.fromOffset(width or 205,48),OnActivated=callback});button.Position=UDim2.fromOffset(x,y);button.ZIndex=72;button.Parent=parent;return button end
function Controller:_back(panel:Frame)if self.Stage>1 and self.Stage<7 then self:_button(panel,"BACK",34,424,function()self.Stage=math.max(1,self.Stage-1);if self.Stage==5 then self.Stage=4 end;self:_render()end,false,150)end end
function Controller:_next(panel:Frame,value:string,callback:()->())self:_button(panel,value,540,424,callback,true,205)end

function Controller:_render()
	if self.Stage==1 then local p=self:_base("WELCOME","WELCOME TO VTR 25","Create a unique fictional club identity, unlock your starter squad and activate your launch objectives.");label(p,"LEVEL 1  /  0 XP  /  2,500 COINS  /  100 BOLTS",220,13,Theme.Colors.Silver,Theme.Fonts.Strong);self:_next(p,"START",function()self.Stage=2;self:_render()end)
	elseif self.Stage==2 then local p=self:_base("CLUB NAME","NAME YOUR CLUB","Use 3-20 letters, numbers, spaces or hyphens. Keep it clean and club-ready.");local box=input(p,"CLUB NAME",self.ClubName,215);self:_back(p);self:_next(p,"CONTINUE",function()self.ClubName=box.Text;local response=self:_request("SetClubName",{Name=self.ClubName},box,"Name not allowed");if response then self.ClubName=response.Data and response.Data.Name or string.upper(self.ClubName);self.Stage=3;self:_render()end end)
	elseif self.Stage==3 then local p=self:_base("ABBREVIATION","CHOOSE YOUR CLUB TAG","Enter 2-4 uppercase letters for scoreboards, cards and club navigation.");local box=input(p,"VTR",self.Abbreviation,215);box.MaxVisibleGraphemes=4;self:_back(p);self:_next(p,"CONTINUE",function()self.Abbreviation=string.upper(box.Text);local response=self:_request("SetAbbreviation",{Value=self.Abbreviation},box,"Tag not allowed");if response then self.Abbreviation=response.Data and response.Data.Tag or self.Abbreviation;self.Stage=4;self:_render()end end)
	elseif self.Stage==4 then local p=self:_base("IDENTITY STUDIO","DESIGN YOUR CLUB","Choose three colors, a kit construction, badge shape, symbol and automatic recoloring behavior.");self:_button(p,"OPEN IDENTITY STUDIO",34,225,function()
		self.Identity.Name=self.ClubName;self.Identity.Abbreviation=self.Abbreviation;ClubIdentityEditor.open(self.Overlay,self.Identity,{SaveLabel="CONFIRM CLUB DESIGN",OnSave=function(state:any)local response=self:_request("SetIdentityDesign",state);if not response then return false end;self.Identity=state;self.Stage=6;self:_render();return true end})
	end,true,300);self:_back(p)
	elseif self.Stage==5 then self.Stage=4;self:_render()
	elseif self.Stage==6 then local p=self:_base("CONFIRMATION","YOUR CLUB IS READY","Review the generated identity before claiming the one-time starter pack.");local identity=self.Identity;identity.Name=self.ClubName;identity.Abbreviation=self.Abbreviation;local kit=KitPreview.new(p,identity,UDim2.fromOffset(220,220));kit.Position=UDim2.fromOffset(34,190);local badge=BadgePreview.new(p,identity,UDim2.fromOffset(120,120));badge.Position=UDim2.fromOffset(285,225);local name=label(p,self.ClubName.."  ["..self.Abbreviation.."]",215,20,Theme.Colors.White,Theme.Fonts.Display);name.Position=UDim2.fromOffset(430,215);local meta=label(p,string.upper(identity.KitStyle or"SOLID").."\n"..string.upper(identity.BadgeShape or"SHIELD").." / "..string.upper(identity.BadgeSymbol or"LIGHTNING"),258,10,Theme.Colors.Electric,Theme.Fonts.Strong,55);meta.Position=UDim2.fromOffset(430,258);self:_button(p,"EDIT DESIGN",34,424,function()self.Stage=4;self:_render()end,false,180);self:_next(p,"CLAIM STARTER PACK",function()if self:_request("ClaimStarterPack")then self.Stage=7;self:_render()end end)
	elseif self.Stage==7 then local p=self:_base("STARTER PACK","FOUNDERS STARTER PACK","Open 18 unique starter cards and build your strongest valid XI by position.");label(p,"UNOPENED  /  18 STARTER CARDS",226,14,Theme.Colors.White,Theme.Fonts.Strong);self:_next(p,"OPEN PACK",function()local response=self:_request("OpenStarterPack");if response then self.Reveals=response.Data or{};self.Overlay.Visible=false;self.Flow:PackOpening("FOUNDERS STARTER PACK",function()self.Overlay.Visible=true;self.Stage=8;self:_render()end,self.Reveals)end end)
	elseif self.Stage==8 then local p=self:_base("TACTICAL IDENTITY","CHOOSE HOW YOUR CLUB PLAYS","Set the default football identity used by your team and future opponent preparation.");local choices={{"BALANCED","Balanced"},{"PRESSING","Pressing"},{"COUNTER","Counter"}};for index,choice in choices do self:_button(p,choice[1],34+(index-1)*225,225,function()if self:_request("SaveTeamTactics",{Identity=choice[2]})then self.Stage=9;self:_render()end end,index==1,205)end
	elseif self.Stage==9 then local p=self:_base("SQUAD CONFIRMATION","YOUR FIRST XI IS READY","Your starter cards are owned, the best valid XI is filled, and club objectives are active.");label(p,math.max(#self.Reveals,18).." CARDS ADDED  /  11 STARTERS SELECTED",215,14,Theme.Colors.White,Theme.Fonts.Strong);for index,card in self.Reveals do if index<=5 then label(p,card.Rating.."  "..card.Position.."  "..card.Name,252+(index-1)*27,10,Theme.Colors.Silver,Theme.Fonts.Strong,20)end end;self:_next(p,"START GUIDED MATCH",function()self.Stage=10;self:_render()end)
	elseif self.Stage==10 then local phase=tostring(type(self.Identity.Tutorial)=="table"and self.Identity.Tutorial.Phase or"Movement");local names={Movement="Movement",Passing="Passing",Shooting="Shooting",Defending="Defending",FullMatch="Second Half Match",PenaltyShootout="Penalty Shootout"};local fresh=phase=="Movement"and(type(self.Identity.Tutorial)~="table"or tostring(self.Identity.Tutorial.AttemptId or"")=="");local p=self:_base("GUIDED MATCH",fresh and"LEARN, THEN COMPETE"or"CONTINUE TUTORIAL",phase=="FullMatch"and"Resume a fresh second-half tutorial match at 1-1 and 45:00."or phase=="PenaltyShootout"and"Restart the tutorial shootout safely from the first penalty."or"Resume the saved drill from its beginning. Earlier completed phases will not replay.");label(p,"SAVED PHASE  /  "..string.upper(names[phase]or"Movement"),215,12,Theme.Colors.White,Theme.Fonts.Strong);label(p,"A WINNER IS REQUIRED  /  EXTRA TIME AND MANUAL PENALTIES",250,12,Theme.Colors.Electric,Theme.Fonts.Strong);self:_next(p,fresh and"ENTER MATCH"or"CONTINUE TUTORIAL",function()local response=ClubDynastyService:StartFoundationTutorial();if not response.Success then self.Flow:Error("MATCH UNAVAILABLE",response.Message)elseif response.Data and response.Data.Completed then self.Stage=11;self:_render()else self.Overlay.Visible=false end end)
	elseif self.Stage==11 then local p=self:_base("STARTER TRANSFER","MAKE YOUR FIRST SIGNING","Choose one server-generated player. The selected card is granted once and stored with a durable receipt.");local response=ClubDynastyService:GetStarterTransfer();local options=response.Success and response.Data and response.Data.Options or{};for index,option in options do if index<=3 then self:_button(p,tostring(option.Overall).."  "..option.Position.."  "..option.Name,34+(index-1)*225,225,function()local selected=ClubDynastyService:SelectStarterTransfer(option.OptionId);if selected.Success then self.Stage=12;self:_render()else self.Flow:Error("TRANSFER FAILED",selected.Message)end end,index==1,205)end end;if #options==0 then label(p,response.Message or"Transfer options unavailable.",230,12,Theme.Colors.Danger,Theme.Fonts.Strong)end
	else local p=self:_base("DIVISION 10","ACADEMY CIRCUIT AWAITS","Your club begins in Division 10. Finish first or second for automatic promotion, third or fourth for a playoff, and avoid the survival places.");for index,objective in self.Progression.Objectives do if index<=4 then label(p,string.upper(objective.Cadence).."  /  "..objective.Title,205+(index-1)*40,11,Theme.Colors.White,Theme.Fonts.Strong,22)end end;self:_next(p,"ENTER CLUB",function()if self:_request("AcknowledgeDivisionIntroduction")and self:_request("CompleteOnboarding")then for _,connection in self.FoundationConnections or{}do connection:Disconnect()end;self.FoundationConnections={};self.Overlay:Destroy();self.OnComplete()end end)end
end
local function vtrFindRouletteGuiObjects(root)
	local scroller
	local container

	if typeof(root) ~= "Instance" then
		return nil, nil
	end

	for _, obj in ipairs(root:GetDescendants()) do
		if obj:IsA("ScrollingFrame") then
			local n = string.lower(obj.Name)
			if string.find(n, "roulette") or string.find(n, "spin") or string.find(n, "reward") or string.find(n, "pack") then
				scroller = obj
				break
			end
			scroller = scroller or obj
		end
	end

	if scroller then
		for _, obj in ipairs(scroller:GetDescendants()) do
			if obj:IsA("GuiObject") then
				local hasPack = obj:GetAttribute("PackId") or obj:GetAttribute("PackName")
				local n = string.lower(obj.Name)
				if hasPack or string.find(n, "pack") or string.find(n, "card") or string.find(n, "item") then
					container = obj.Parent
					break
				end
			end
		end
	end

	return scroller, container
end

local function vtrForceRouletteWinningCenter(root, winningPack, winningIndex)
	if not winningPack then
		return
	end

	task.defer(function()
		local scroller, container = vtrFindRouletteGuiObjects(root)
		if scroller and container then
			PackRouletteAlignmentService.ForceWinningCenter(scroller, container, winningPack, winningIndex)
			task.wait(0.05)
			PackRouletteAlignmentService.ForceWinningCenter(scroller, container, winningPack, winningIndex)
		end
	end)
end

return Controller

--!strict
local ReplicatedStorage=game:GetService("ReplicatedStorage")
local Theme=require(ReplicatedStorage.VTR.Shared.Theme)
local Visual=require(script.Parent.ClubVisualComponents)
local Button=require(script.Parent.Button)
local PlayerPortrait=require(script.Parent.PlayerPortrait)
local Workspace={}

local SKIN_TONES={"Brown","DeepBrown","Ebony","Fair","Golden","LightWarm","MediumBrown","OliveLight","Sand","Tan","WarmTan"}
local HAIR_STYLES={"BuzzCut","CurlyShort","Fade","SidePart","ShortMessy","Afro","Braids","CrewCut","SlickBack","WavyShort"}

local function legacyChoice(options:{string},modern:any,legacy:any,fallback:string):string
	if type(modern)=="string"and table.find(options,modern)then return modern end
	local index=tonumber(legacy)
	if index then return options[(math.max(1,math.floor(index))-1)%#options+1]end
	return fallback
end

local function portraitAppearance(coach:any,index:number):any
	local source=type(coach.Face)=="table"and coach.Face or{}
	return{
		skinTone=legacyChoice(SKIN_TONES,source.skinTone,source.SkinTone,"Brown"),
		faceShape=tostring(source.faceShape or"Oval"),eyeType=tostring(source.eyeType or"Focused"),eyebrowType=tostring(source.eyebrowType or"Straight"),noseType=tostring(source.noseType or"Straight"),mouthType=tostring(source.mouthType or source.Expression or"Focused"),
		hairStyle=legacyChoice(HAIR_STYLES,source.hairStyle,source.HairStyle,"BuzzCut"),hairColor=tostring(source.hairColor or"Black"),facialHair=tostring(source.facialHair or"None"),facialHairColor=tostring(source.facialHairColor or source.hairColor or"Black"),
		bodyBuild=tostring(source.bodyBuild or"Balanced"),heightClass=tostring(source.heightClass or"Average"),portraitExpression=tostring(source.portraitExpression or source.Expression or"Focused"),specialPortrait=source.specialPortrait==true,
		accessoryType=tostring(source.accessoryType or"None"),accessoryColor=tostring(source.accessoryColor or"Black"),avatarVersion="R6",cardPose=tostring(source.cardPose or(index%2==0 and"ThreeQuarterBust"or"CalmPortrait")),celebrationStyle=tostring(source.celebrationStyle or"Calm"),walkStyle=tostring(source.walkStyle or"Balanced"),
	}
end

local function initials(name:string):string
	local result=""
	for word in string.gmatch(name,"%S+")do result..=string.sub(word,1,1)if#result>=2 then break end end
	return result~=""and result or"CO"
end

local function addPortrait(card:Frame,coach:any,index:number)
	local name=tostring(coach.Name or"COACH")
	local ok,portrait=pcall(function()
		return PlayerPortrait.new({Parent=card,Player={Name=name,displayName=name,appearance=portraitAppearance(coach,index),portraitSeed=tonumber(coach.PortraitSeed)or(8800+index*97),PortraitRole="Coach",PortraitKit={Primary="18202A",Secondary="0B1016",Accent="B9FF38"}},Size=UDim2.fromOffset(58,58),Circular=true})
	end)
	if ok and portrait then portrait.Position=UDim2.fromOffset(12,12);portrait.Name="CoachPortrait";return end
	local fallback=Instance.new("Frame");fallback.Name="CoachPortraitFallback";fallback.BackgroundColor3=Color3.fromRGB(35,42,38);fallback.BorderSizePixel=0;fallback.Position=UDim2.fromOffset(12,12);fallback.Size=UDim2.fromOffset(58,58);fallback.Parent=card
	local corner=Instance.new("UICorner");corner.CornerRadius=UDim.new(1,0);corner.Parent=fallback
	local label=Visual.Label(fallback,initials(name),UDim2.new(),UDim2.fromScale(1,1),16,Theme.Colors.Warning,Theme.Fonts.Display);label.TextXAlignment=Enum.TextXAlignment.Center;label.TextYAlignment=Enum.TextYAlignment.Center
end

function Workspace.new(parent:Instance,props:any):Frame
	local data=props.Coaching or{};local mobile=props.Mobile==true
	local root=Visual.CutCornerSurface(parent,UDim2.new(1,0,0,610),Theme.Colors.Warning);root.Name="CoachingStaffSection"
	Visual.Label(root,"COACH SHORTLIST",UDim2.fromOffset(20,14),UDim2.new(1,-40,0,30),20,Theme.Colors.White,Theme.Fonts.Display)
	Visual.Label(root,tostring(#(data.Shortlist or{})).." VERIFIED COACHES  •  "..tostring(#(data.Staff or{})).."/"..tostring(data.MaximumStaff or 6).." EMPLOYED  •  "..tostring(data.TrainingCredits or 0).." TRAINING CREDITS",UDim2.fromOffset(20,48),UDim2.new(1,-40,0,18),8,Theme.Colors.Electric,Theme.Fonts.Strong)
	local list=Instance.new("ScrollingFrame");list.Name="CoachShortlist";list.BackgroundTransparency=1;list.BorderSizePixel=0;list.Position=UDim2.fromOffset(18,82);list.Size=UDim2.new(1,-36,1,-102);list.AutomaticCanvasSize=Enum.AutomaticSize.Y;list.CanvasSize=UDim2.new();list.ScrollBarThickness=3;list.ScrollBarImageColor3=Theme.Colors.Warning;list.Parent=root
	local layout=Instance.new("UIGridLayout");layout.CellSize=mobile and UDim2.new(1,-8,0,218)or UDim2.new(.333,-10,0,218);layout.CellPadding=UDim2.fromOffset(10,10);layout.SortOrder=Enum.SortOrder.LayoutOrder;layout.Parent=list
	for index,coach in data.Shortlist or{}do
		local card=Visual.CoachCard(list,UDim2.fromOffset(1,218),Theme.Colors.Warning);card.Name="CoachCard"..tostring(index);card.LayoutOrder=index;card:SetAttribute("VTRCoachId",tostring(coach.CoachId or""))
		addPortrait(card,coach,index)
		Visual.Label(card,tostring(coach.Name or"COACH"),UDim2.fromOffset(80,12),UDim2.new(1,-92,0,22),10,Theme.Colors.White,Theme.Fonts.Display)
		Visual.Label(card,tostring(coach.Nationality or"INTERNATIONAL"),UDim2.fromOffset(80,35),UDim2.new(1,-92,0,14),7,Theme.Colors.Electric,Theme.Fonts.Strong)
		local stars=Visual.Label(card,string.rep("★ ",math.clamp(tonumber(coach.StarRating)or 1,1,5)),UDim2.fromOffset(80,48),UDim2.new(1,-92,0,20),13,Theme.Colors.Warning,Theme.Fonts.Display);stars.Name="CoachStarRating";stars:SetAttribute("VTRStarCount",math.clamp(tonumber(coach.StarRating)or 1,1,5))
		local detail=Visual.Label(card,string.upper(tostring(coach.Specialisation or"GENERAL")).."  •  "..tostring(coach.Rating or"—").." RATING\n"..tostring(coach.DevelopmentStyle or"Balanced coaching").."  •  CAPACITY "..tostring(coach.Capacity or"—").."\n+ "..tostring(coach.PositiveTrait or"Development focus").."  /  − "..tostring(coach.Limitation or"No listed limitation"),UDim2.fromOffset(12,80),UDim2.new(1,-24,0,62),7,Theme.Colors.Silver,Theme.Fonts.Strong);detail.TextWrapped=true
		local employed=false;for _,member in data.Staff or{}do if member.CoachId==coach.CoachId then employed=true break end end
		local credit=Button.new({Text=employed and"EMPLOYED"or tostring(coach.Cost).." CREDITS",Variant=employed and"Secondary"or"Primary",Size=UDim2.new(.5,-17,0,34),OnActivated=function()if not employed then props.OnHire(coach,"TrainingCredits")end end});credit.Position=UDim2.fromOffset(12,166);credit.Parent=card
		local finance=Button.new({Text=tostring(coach.FinanceCost).." COINS",Variant="Secondary",Size=UDim2.new(.5,-17,0,34),OnActivated=function()if not employed then props.OnHire(coach,"Finance")end end});finance.Position=UDim2.new(.5,5,0,166);finance.Parent=card
		card:SetAttribute("VTRCoachCardReady",true)
	end
	return root
end
return Workspace

--!strict
local ReplicatedStorage=game:GetService("ReplicatedStorage")
local Theme=require(ReplicatedStorage.VTR.Shared.Theme)
local Visual=require(script.Parent.ClubVisualComponents)
local Button=require(script.Parent.Button)
local PlayerPortrait=require(script.Parent.PlayerPortrait)
local Workspace={}

function Workspace.new(parent:Instance,props:any):Frame
	local data=props.Coaching or{};local mobile=props.Mobile==true
	local root=Visual.CutCornerSurface(parent,UDim2.new(1,0,0,610),Theme.Colors.Warning);root.Name="CoachingStaffSection"
	Visual.Label(root,"COACH SHORTLIST",UDim2.fromOffset(20,14),UDim2.new(1,-40,0,30),20,Theme.Colors.White,Theme.Fonts.Display)
	Visual.Label(root,tostring(#(data.Shortlist or{})).." VERIFIED COACHES  •  "..tostring(#(data.Staff or{})).."/"..tostring(data.MaximumStaff or 6).." EMPLOYED  •  "..tostring(data.TrainingCredits or 0).." TRAINING CREDITS",UDim2.fromOffset(20,48),UDim2.new(1,-40,0,18),8,Theme.Colors.Electric,Theme.Fonts.Strong)
	local list=Instance.new("ScrollingFrame");list.Name="CoachShortlist";list.BackgroundTransparency=1;list.BorderSizePixel=0;list.Position=UDim2.fromOffset(18,82);list.Size=UDim2.new(1,-36,1,-102);list.AutomaticCanvasSize=Enum.AutomaticSize.Y;list.CanvasSize=UDim2.new();list.ScrollBarThickness=3;list.ScrollBarImageColor3=Theme.Colors.Warning;list.Parent=root
	local layout=Instance.new("UIGridLayout");layout.CellSize=mobile and UDim2.new(1,-8,0,218)or UDim2.new(.333,-10,0,218);layout.CellPadding=UDim2.fromOffset(10,10);layout.Parent=list
	for index,coach in data.Shortlist or{}do
		local card=Visual.CoachCard(list,UDim2.new(1,0,1,0),Theme.Colors.Warning);card.Name="CoachCard"..tostring(index)
		local portrait=PlayerPortrait.new({Parent=card,Player={Name=coach.Name,displayName=coach.Name,appearance=coach.Face or{},portraitSeed=coach.PortraitSeed},Size=UDim2.fromOffset(58,58),Circular=true});portrait.Position=UDim2.fromOffset(12,12)
		Visual.Label(card,coach.Name,UDim2.fromOffset(80,12),UDim2.new(1,-92,0,22),10,Theme.Colors.White,Theme.Fonts.Display)
		Visual.Label(card,coach.Nationality.."  •  "..string.rep("★",tonumber(coach.StarRating)or 1),UDim2.fromOffset(80,38),UDim2.new(1,-92,0,18),7,Theme.Colors.Electric,Theme.Fonts.Strong)
		local detail=Visual.Label(card,string.upper(coach.Specialisation).."  •  "..tostring(coach.Rating).." RATING\n"..coach.DevelopmentStyle.."  •  CAPACITY "..tostring(coach.Capacity).."\n+ "..coach.PositiveTrait.."  /  − "..coach.Limitation,UDim2.fromOffset(12,80),UDim2.new(1,-24,0,62),7,Theme.Colors.Silver,Theme.Fonts.Strong);detail.TextWrapped=true
		local employed=false;for _,member in data.Staff or{}do if member.CoachId==coach.CoachId then employed=true break end end
		local credit=Button.new({Text=employed and"EMPLOYED"or tostring(coach.Cost).." CREDITS",Variant=employed and"Secondary"or"Primary",Size=UDim2.new(.5,-17,0,34),OnActivated=function()if not employed then props.OnHire(coach,"TrainingCredits")end end});credit.Position=UDim2.fromOffset(12,166);credit.Parent=card
		local finance=Button.new({Text=tostring(coach.FinanceCost).." COINS",Variant="Secondary",Size=UDim2.new(.5,-17,0,34),OnActivated=function()if not employed then props.OnHire(coach,"Finance")end end});finance.Position=UDim2.new(.5,5,0,166);finance.Parent=card
	end
	return root
end
return Workspace

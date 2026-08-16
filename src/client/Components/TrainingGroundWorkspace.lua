--!strict

local ReplicatedStorage=game:GetService("ReplicatedStorage")
local Theme=require(ReplicatedStorage.VTR.Shared.Theme)
local Visual=require(script.Parent.ClubVisualComponents)
local Button=require(script.Parent.Button)
local Workspace={}

function Workspace.new(parent:Instance,props:any):Frame
	local root=Instance.new("Frame");root.Name="TrainingGroundWorkspace";root.BackgroundColor3=Color3.fromRGB(13,43,27);root.BorderSizePixel=0;root.Size=UDim2.new(1,0,0,280);root.ClipsDescendants=true;root.Parent=parent
	local corner=Instance.new("UICorner");corner.CornerRadius=UDim.new(0,12);corner.Parent=root
	for index=1,3 do local line=Instance.new("Frame");line.BackgroundColor3=Color3.fromRGB(100,148,116);line.BackgroundTransparency=.45;line.BorderSizePixel=0;line.Position=UDim2.new(index/4,0,0,64);line.Size=UDim2.new(0,1,1,-84);line.Parent=root end
	Visual.Label(root,"TACTICAL TRAINING GROUND",UDim2.fromOffset(18,13),UDim2.new(1,-36,0,26),17,Theme.Colors.White,Theme.Fonts.Display)
	Visual.Label(root,"COACH  •  FOCUS  •  INTENSITY  •  PLAYER GROUP  •  PROJECTED LOAD",UDim2.fromOffset(18,42),UDim2.new(1,-36,0,18),8,Theme.Colors.Electric,Theme.Fonts.Strong)
	for index,coach in props.Staff or{}do
		local zone=Visual.CoachCard(root,UDim2.new(.24,-8,0,168),Theme.Colors.Electric);zone.Position=UDim2.new((index-1)*.25,18,0,82)
		Visual.Label(zone,coach.Name,UDim2.fromOffset(12,9),UDim2.new(1,-24,0,19),9,Theme.Colors.White,Theme.Fonts.Display)
		Visual.Label(zone,coach.Specialisation.."\nCAPACITY "..tostring(coach.Capacity).."\nFITNESS COST  −6\nSHARPNESS  +6\nINJURY RISK  LOW",UDim2.fromOffset(12,34),UDim2.new(1,-24,0,80),7,Theme.Colors.Silver,Theme.Fonts.Strong).TextWrapped=true
		local schedule=Button.new({Text="AUTO-ASSIGN",Variant="Primary",Size=UDim2.new(1,-24,0,32),OnActivated=function()props.OnSchedule(coach)end});schedule.Position=UDim2.fromOffset(12,124);schedule.Parent=zone
	end
	if #(props.Staff or{})==0 then local locked=Visual.Label(root,"Hire a coach to unlock training zones. Recommended scheduling remains one click away.",UDim2.fromOffset(24,108),UDim2.new(1,-48,0,70),13,Theme.Colors.Silver,Theme.Fonts.Display);locked.TextWrapped=true;locked.TextXAlignment=Enum.TextXAlignment.Center end
	return root
end

return Workspace

--!strict

local ReplicatedStorage=game:GetService("ReplicatedStorage")
local Theme=require(ReplicatedStorage.VTR.Shared.Theme)
local Visual=require(script.Parent.ClubVisualComponents)
local Workspace={}

local function trophyViewport(parent:Instance,position:UDim2,unlocked:boolean):ViewportFrame
	local viewport=Instance.new("ViewportFrame");viewport.Name="TrophyPlinthViewport";viewport.BackgroundColor3=Color3.fromRGB(10,13,12);viewport.BorderSizePixel=0;viewport.Position=position;viewport.Size=UDim2.fromOffset(138,146);viewport.Ambient=Color3.fromRGB(135,135,125);viewport.LightColor=Color3.fromRGB(255,244,190);viewport.LightDirection=Vector3.new(-1,-1,-1);viewport.Parent=parent
	local corner=Instance.new("UICorner");corner.CornerRadius=UDim.new(0,10);corner.Parent=viewport
	local world=Instance.new("WorldModel");world.Parent=viewport
	local model=Instance.new("Model");model.Name=unlocked and"ClubTrophy"or"LockedTrophy";model.Parent=world
	local cup=Instance.new("Part");cup.Anchored=true;cup.Shape=Enum.PartType.Ball;cup.Size=Vector3.new(2.2,2.7,1.5);cup.Color=unlocked and Color3.fromRGB(230,188,61)or Color3.fromRGB(38,42,40);cup.Material=unlocked and Enum.Material.Metal or Enum.Material.SmoothPlastic;cup.CFrame=CFrame.new(0,1.2,0);cup.Parent=model
	local stem=Instance.new("Part");stem.Anchored=true;stem.Size=Vector3.new(.45,1.7,.45);stem.Color=cup.Color;stem.Material=cup.Material;stem.CFrame=CFrame.new(0,-.6,0);stem.Parent=model
	local base=Instance.new("Part");base.Anchored=true;base.Size=Vector3.new(2.1,.55,1.5);base.Color=unlocked and Color3.fromRGB(55,47,29)or Color3.fromRGB(28,31,29);base.CFrame=CFrame.new(0,-1.55,0);base.Parent=model
	local camera=Instance.new("Camera");camera.CFrame=CFrame.lookAt(Vector3.new(0,1,8),Vector3.new(0,0,0));camera.FieldOfView=32;camera.Parent=viewport;viewport.CurrentCamera=camera
	return viewport
end

function Workspace.new(parent:Instance,props:any):Frame
	local root=Instance.new("Frame");root.Name="ClubArchiveWorkspace";root.BackgroundTransparency=1;root.Size=UDim2.new(1,0,0,510);root.Parent=parent
	local timeline=Visual.CutCornerSurface(root,UDim2.new(1,0,0,122),Color3.fromRGB(150,126,220))
	Visual.Label(timeline,"SEASON TIMELINE",UDim2.fromOffset(18,12),UDim2.new(1,-36,0,20),13,Theme.Colors.White,Theme.Fonts.Display)
	local seasons=props.Seasons or{}
	for index=1,math.max(1,math.min(8,#seasons))do local season=seasons[index]or{};local node=Instance.new("Frame");node.BackgroundColor3=index==1 and Theme.Colors.Electric or Color3.fromRGB(44,49,46);node.BorderSizePixel=0;node.Position=UDim2.new((index-1)/8,18+(index-1)*2,0,48);node.Size=UDim2.new(1/8,-22,0,54);node.Parent=timeline;local corner=Instance.new("UICorner");corner.CornerRadius=UDim.new(0,8);corner.Parent=node;local label=Visual.Label(node,tostring(season.SeasonNumber or"—").."\n"..string.upper(tostring(season.Status or"NEXT")),UDim2.fromOffset(4,4),UDim2.new(1,-8,1,-8),7,index==1 and Theme.Colors.Black or Theme.Colors.White,Theme.Fonts.Strong);label.TextWrapped=true;label.TextXAlignment=Enum.TextXAlignment.Center end
	local alumni=Visual.CutCornerSurface(root,UDim2.new(.49,-6,0,178),Theme.Colors.Electric);alumni.Position=UDim2.fromOffset(0,136)
	Visual.Label(alumni,"CLUB ALUMNI",UDim2.fromOffset(16,12),UDim2.new(1,-32,0,22),13,Theme.Colors.White,Theme.Fonts.Display)
	local y=44
	for index,item in props.Alumni or{}do if index<=3 then Visual.Label(alumni,string.upper(tostring(item.PlayerName)).."  →  "..string.upper(tostring(item.Destination)),UDim2.fromOffset(16,y),UDim2.new(1,-32,0,28),8,Theme.Colors.Silver,Theme.Fonts.Strong);y+=34 end end
	if #(props.Alumni or{})==0 then Visual.Label(alumni,"Portraits and career paths unlock when a first-team player becomes Club Alumni.",UDim2.fromOffset(16,50),UDim2.new(1,-32,0,70),8,Theme.Colors.Muted,Theme.Fonts.Body).TextWrapped=true end
	local recruitment=Visual.TicketSurface(root,UDim2.new(.51,-6,0,178),Theme.Colors.Warning);recruitment.Position=UDim2.new(.49,6,0,136)
	Visual.Label(recruitment,"RECRUITMENT ARCHIVE",UDim2.fromOffset(16,12),UDim2.new(1,-32,0,22),13,Theme.Colors.White,Theme.Fonts.Display)
	y=44
	for index,item in props.Recruitment or{}do if index<=3 then Visual.Label(recruitment,string.upper(tostring(item.PlayerName or"SCOUTED PLAYER")).."  •  "..tostring(item.Fee or 0).."  •  "..tostring(item.Outcome or"WATCHED"),UDim2.fromOffset(16,y),UDim2.new(1,-32,0,28),8,Theme.Colors.Silver,Theme.Fonts.Strong);y+=34 end end
	if #(props.Recruitment or{})==0 then Visual.Label(recruitment,"Scout dossier cards, map stamps and transfer tickets will appear after completed approaches.",UDim2.fromOffset(16,50),UDim2.new(1,-32,0,70),8,Theme.Colors.Muted,Theme.Fonts.Body).TextWrapped=true end
	local room=Visual.CutCornerSurface(root,UDim2.new(1,0,0,182),Color3.fromRGB(230,188,61));room.Position=UDim2.fromOffset(0,328)
	Visual.Label(room,"TROPHY ROOM",UDim2.fromOffset(18,12),UDim2.new(1,-36,0,22),13,Theme.Colors.White,Theme.Fonts.Display)
	local trophies=props.Trophies or{}
	for index=1,5 do local unlocked=trophies[index]~=nil;local viewport=trophyViewport(room,UDim2.fromOffset(18+(index-1)*150,34),unlocked);Visual.Label(viewport,unlocked and string.upper(tostring(trophies[index].Competition or"TROPHY"))or"LOCKED",UDim2.fromOffset(6,120),UDim2.new(1,-12,0,20),7,unlocked and Theme.Colors.Electric or Theme.Colors.Muted,Theme.Fonts.Strong).TextXAlignment=Enum.TextXAlignment.Center end
	return root
end

return Workspace

--!strict
local ReplicatedStorage=game:GetService("ReplicatedStorage")
local Theme=require(ReplicatedStorage.VTR.Shared.Theme)
local Visual=require(script.Parent.ClubVisualComponents)
local Workspace={}

function Workspace.new(parent:Instance,props:any):Frame
	local data=props.Expectations or{};local mobile=props.Mobile==true
	local root=Visual.CutCornerSurface(parent,UDim2.new(1,0,0,mobile and 830 or 430),Theme.Colors.Warning);root.Name="BoardExpectationsSection"
	Visual.Label(root,"BOARD EXPECTATIONS",UDim2.fromOffset(22,16),UDim2.new(1,-44,0,30),21,Theme.Colors.White,Theme.Fonts.Display)
	Visual.Label(root,"LIVE TARGET MODEL  •  SQUAD OVR VS SELECTED LEAGUE OVR",UDim2.fromOffset(22,50),UDim2.new(1,-44,0,18),8,Theme.Colors.Electric,Theme.Fonts.Strong)
	local hero=Visual.TicketSurface(root,UDim2.new(1,-44,0,mobile and 164 or 112),Theme.Colors.Electric);hero.Position=UDim2.fromOffset(22,82)
	Visual.Label(hero,tostring(data.Tier or"SQUAD ASSESSMENT"),UDim2.fromOffset(18,14),UDim2.new(1,-36,0,30),18,Theme.Colors.White,Theme.Fonts.Display)
	local gap=tonumber(data.OverallGap)or 0
	local comparison=Visual.Label(hero,"SQUAD  "..tostring(data.SquadOverall or 0).." OVR  •  LEAGUE  "..tostring(data.LeagueOverall or 0).." OVR  •  GAP  "..(gap>=0 and"+"or"")..tostring(gap).."  •  BOARD CONFIDENCE  "..tostring(data.BoardConfidence or 0).."%",UDim2.fromOffset(18,53),UDim2.new(1,-36,0,mobile and 36 or 20),9,Theme.Colors.Electric,Theme.Fonts.Strong);comparison.TextWrapped=true
	local explanation=Visual.Label(hero,tostring(data.Explanation or"Board targets respond to the club's competitive level."),UDim2.fromOffset(18,mobile and 96 or 77),UDim2.new(1,-36,0,mobile and 50 or 24),8,Theme.Colors.Silver,Theme.Fonts.Body);explanation.TextWrapped=true
	for index,objective in data.Objectives or{}do
		local card=Visual.TicketSurface(root,mobile and UDim2.new(1,-44,0,118)or UDim2.new(.25,-18,0,150),objective.Complete and Theme.Colors.Electric or Theme.Colors.Warning);card.Position=mobile and UDim2.fromOffset(22,266+(index-1)*128)or UDim2.new((index-1)*.25,22+(index-1)*6,0,214)
		Visual.Label(card,objective.Complete and"✓ COMPLETE"or"IN PROGRESS",UDim2.fromOffset(12,11),UDim2.new(1,-24,0,16),7,objective.Complete and Theme.Colors.Electric or Theme.Colors.Warning,Theme.Fonts.Strong)
		local title=Visual.Label(card,tostring(objective.Title),UDim2.fromOffset(12,34),UDim2.new(1,-24,0,38),11,Theme.Colors.White,Theme.Fonts.Display);title.TextWrapped=true
		local detail=tostring(objective.Detail or(tostring(objective.Current or 0).." / "..tostring(objective.Required or 1)))
		local body=Visual.Label(card,detail,UDim2.fromOffset(12,82),UDim2.new(1,-24,0,45),8,Theme.Colors.Silver,Theme.Fonts.Strong);body.TextWrapped=true
	end
	Visual.Label(root,"SEASON TARGET  •  POSITION "..tostring(data.TargetPosition or"–").." OR HIGHER  •  "..tostring(data.TargetWinRate or 0).."% TARGET WIN RATE",UDim2.fromOffset(22,mobile and 788 or 386),UDim2.new(1,-44,0,20),9,Theme.Colors.Electric,Theme.Fonts.Strong)
	return root
end
return Workspace

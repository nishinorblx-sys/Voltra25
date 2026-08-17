--!strict
local ReplicatedStorage=game:GetService("ReplicatedStorage")
local Theme=require(ReplicatedStorage.VTR.Shared.Theme)
local Visual=require(script.Parent.ClubVisualComponents)
local Workspace={}
local function money(value:any):string local amount=math.floor(tonumber(value)or 0);local sign=amount<0 and"−"or"";amount=math.abs(amount);local text=tostring(amount);while true do local updated,count=text:gsub("^(%d+)(%d%d%d)","%1,%2");text=updated;if count==0 then break end end;return sign..text end
local function total(values:any):number local result=0;for _,value in values or{}do result+=tonumber(value)or 0 end;return result end

function Workspace.new(parent:Instance,props:any):Frame
	local data=props.Finance or{};local income=data.Income or{};local expenses=data.Expenses or{};local mobile=props.Mobile==true
	local root=Visual.CutCornerSurface(parent,UDim2.new(1,0,0,mobile and 1420 or 760),Theme.Colors.Electric);root.Name="ClubFinancesSection"
	Visual.Label(root,"CLUB FINANCES",UDim2.fromOffset(22,16),UDim2.new(1,-44,0,30),22,Theme.Colors.White,Theme.Fonts.Display)
	Visual.Label(root,"OPERATING LEDGER  •  ACTUAL CASH FLOW  •  EXPECTED BALANCE TRACK",UDim2.fromOffset(22,51),UDim2.new(1,-44,0,18),8,Theme.Colors.Electric,Theme.Fonts.Strong)
	local metrics={{"CLUB BALANCE",data.ClubBalance},{"TOTAL INCOME",data.TotalIncome},{"TOTAL EXPENSES",-(tonumber(data.TotalExpenses)or 0)},{"NET BALANCE",data.NetBalance}}
	for index,item in metrics do local card=Visual.TicketSurface(root,mobile and UDim2.new(.5,-28,0,92)or UDim2.new(.25,-18,0,92),(tonumber(item[2])or 0)<0 and Theme.Colors.Warning or Theme.Colors.Electric);card.Position=mobile and UDim2.new((index-1)%2*.5,22+((index-1)%2)*6,0,83+math.floor((index-1)/2)*104)or UDim2.new((index-1)*.25,22+(index-1)*6,0,83);Visual.Label(card,item[1],UDim2.fromOffset(12,11),UDim2.new(1,-24,0,16),7,Theme.Colors.Muted,Theme.Fonts.Strong);Visual.Label(card,money(item[2]),UDim2.fromOffset(12,36),UDim2.new(1,-24,0,34),mobile and 14 or 18,(tonumber(item[2])or 0)<0 and Theme.Colors.Warning or Theme.Colors.White,Theme.Fonts.Display)end
	local chart=Visual.TicketSurface(root,mobile and UDim2.new(1,-44,0,250)or UDim2.new(.62,-28,0,250),Theme.Colors.Electric);chart.Position=mobile and UDim2.fromOffset(22,303)or UDim2.fromOffset(22,194);chart.Name="FinanceGrowthGraph"
	Visual.Label(chart,"BALANCE GROWTH VS EXPECTED",UDim2.fromOffset(16,12),UDim2.new(1,-32,0,20),11,Theme.Colors.White,Theme.Fonts.Display)
	Visual.Label(chart,"ACTUAL  ■  /  EXPECTED  —",UDim2.fromOffset(16,36),UDim2.new(1,-32,0,16),7,Theme.Colors.Electric,Theme.Fonts.Strong)
	local history=data.History or{};local maximum=math.max(1,tonumber(data.ClubBalance)or 1,tonumber(data.ExpectedBalance)or 1)
	for _,point in history do maximum=math.max(maximum,tonumber(point.Balance)or 0,tonumber(point.Expected)or 0)end
	local count=math.max(1,#history)
	for index,point in history do
		local column=Instance.new("Frame");column.BackgroundTransparency=1;column.Position=UDim2.new((index-1)/count,18+(index-1)*3,0,66);column.Size=UDim2.new(1/count,-8,0,158);column.Parent=chart
		local actual=Instance.new("Frame");actual.AnchorPoint=Vector2.new(0,1);actual.Position=UDim2.new(.12,0,1,-16);actual.Size=UDim2.new(.44,0,math.clamp((tonumber(point.Balance)or 0)/maximum,0,1),0);actual.BackgroundColor3=Theme.Colors.Electric;actual.BorderSizePixel=0;actual.Parent=column
		local expected=Instance.new("Frame");expected.AnchorPoint=Vector2.new(0,1);expected.Position=UDim2.new(.62,0,1,-16);expected.Size=UDim2.new(.22,0,math.clamp((tonumber(point.Expected)or 0)/maximum,0,1),0);expected.BackgroundColor3=Theme.Colors.Silver;expected.BorderSizePixel=0;expected.Parent=column
		Visual.Label(column,"D"..tostring(point.Day or index),UDim2.new(0,0,1,-12),UDim2.new(1,0,0,12),6,Theme.Colors.Muted,Theme.Fonts.Strong).TextXAlignment=Enum.TextXAlignment.Center
	end
	if #history==0 then Visual.Label(chart,"FINANCIAL HISTORY STARTS WHEN CLUB MODE RECORDS THE FIRST DAY.",UDim2.fromOffset(18,110),UDim2.new(1,-36,0,30),9,Theme.Colors.Muted,Theme.Fonts.Strong).TextXAlignment=Enum.TextXAlignment.Center end
	local analysis=Visual.TicketSurface(root,mobile and UDim2.new(1,-44,0,250)or UDim2.new(.38,-16,0,250),Theme.Colors.Warning);analysis.Position=mobile and UDim2.fromOffset(22,569)or UDim2.new(.62,6,0,194)
	Visual.Label(analysis,"FINANCIAL ANALYSIS",UDim2.fromOffset(16,12),UDim2.new(1,-32,0,20),11,Theme.Colors.White,Theme.Fonts.Display)
	local variance=(tonumber(data.ClubBalance)or 0)-(tonumber(data.ExpectedBalance)or 0)
	Visual.Label(analysis,(variance>=0 and"ABOVE"or"BELOW").." EXPECTED  "..money(variance),UDim2.fromOffset(16,42),UDim2.new(1,-32,0,24),13,variance>=0 and Theme.Colors.Electric or Theme.Colors.Warning,Theme.Fonts.Display)
	local note="TRANSFER BUDGET  "..money(data.TransferBudget).."\nCURRENT WAGES  "..money(data.WageCost).."\nINCOME SHARE  "..tostring(data.TotalIncome and math.floor((tonumber(data.TotalIncome)or 0)/math.max(1,total(income))*100)or 0).."% RECORDED\n\nProjected balance is analytical only; it never grants or removes coins."
	local noteLabel=Visual.Label(analysis,note,UDim2.fromOffset(16,76),UDim2.new(1,-32,0,150),8,Theme.Colors.Silver,Theme.Fonts.Strong);noteLabel.TextWrapped=true
	local function ledgerPanel(title:string,values:any,x:number,accent:Color3)
		local panel=Visual.TicketSurface(root,mobile and UDim2.new(1,-44,0,270)or UDim2.new(.5,-28,0,260),accent);panel.Position=mobile and UDim2.fromOffset(22,x>.1 and 1122 or 835)or UDim2.new(x,22+(x>.1 and 6 or 0),0,466);Visual.Label(panel,title,UDim2.fromOffset(16,12),UDim2.new(1,-32,0,24),14,Theme.Colors.White,Theme.Fonts.Display)
		local y=48;for name,value in values do Visual.Label(panel,string.upper(tostring(name:gsub("([a-z])([A-Z])","%1 %2"))),UDim2.fromOffset(16,y),UDim2.new(.64,0,0,18),8,Theme.Colors.Silver,Theme.Fonts.Strong);local amount=Visual.Label(panel,money(value),UDim2.new(.66,0,0,y),UDim2.new(.3,-16,0,18),9,accent,Theme.Fonts.Display);amount.TextXAlignment=Enum.TextXAlignment.Right;y+=25 end
	end
	ledgerPanel("INCOME SOURCES",income,0,Theme.Colors.Electric);ledgerPanel("CLUB EXPENSES",expenses,.5,Theme.Colors.Warning)
	return root
end
return Workspace

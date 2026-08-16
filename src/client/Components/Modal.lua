--!strict
local ReplicatedStorage=game:GetService("ReplicatedStorage")
local GuiService=game:GetService("GuiService")
local TweenService=game:GetService("TweenService")
local Theme=require(ReplicatedStorage.VTR.Shared.Theme)
local NexusSurface=require(script.Parent.NexusSurface)
local Button=require(script.Parent.Button)
local UIMotionService=require(script.Parent.Parent.Services.UIMotionService)
local ResponsiveLayoutService=require(script.Parent.Parent.Services.ResponsiveLayoutService)
local Modal={}

local function text(parent:Instance,value:string,position:UDim2,size:UDim2,textSize:number,color:Color3,font:Enum.Font)
	local label=Instance.new("TextLabel");label.BackgroundTransparency=1;label.Position=position;label.Size=size;label.Text=value;label.TextColor3=color;label.TextSize=textSize;label.Font=font;label.TextXAlignment=Enum.TextXAlignment.Left;label.TextWrapped=true;label.ZIndex=42;label.Parent=parent;return label
end

local function rejectField(input:TextBox,message:string)
	local originalPosition=input.Position
	input.TextColor3=Theme.Colors.Danger
	input.PlaceholderText=string.upper(message)
	local stroke=input:FindFirstChild("ValidationStroke")or Instance.new("UIStroke")
	stroke.Name="ValidationStroke";stroke.Color=Theme.Colors.Danger;stroke.Thickness=2;stroke.Transparency=0;stroke.Parent=input
	if not UIMotionService.IsReduced()then
		local shifts={-8,8,-5,5,0}
		for index,shift in ipairs(shifts)do
			task.delay((index-1)*.045,function()
				if input.Parent then TweenService:Create(input,TweenInfo.new(.04),{Position=originalPosition+UDim2.fromOffset(shift,0),BackgroundColor3=Color3.fromHex("3A1016")}):Play()end
			end)
		end
	end
	task.delay(.45,function()
		if not input.Parent then return end
		TweenService:Create(input,TweenInfo.new(.18),{Position=originalPosition,BackgroundColor3=Theme.Colors.Gunmetal}):Play()
		TweenService:Create(stroke,TweenInfo.new(.2),{Transparency=1}):Play()
		input.TextColor3=Theme.Colors.White
	end)
end

function Modal.open(parent:Instance,props:any)
	local previousSelection=GuiService.SelectedObject
	local existing=parent:FindFirstChild("ModalOverlay")
	if existing then existing.Name="ModalOverlayExiting";local closeEvent=existing:FindFirstChild("Close");if closeEvent and closeEvent:IsA("BindableEvent")then closeEvent:Fire(false)else existing:Destroy()end end
	local overlay=Instance.new("Frame");overlay.Name="ModalOverlay";overlay.BackgroundColor3=Theme.Colors.Black;overlay.BackgroundTransparency=1;overlay.BorderSizePixel=0;overlay.Size=UDim2.fromScale(1,1);overlay.ZIndex=120;overlay.Active=true;overlay.Selectable=false;overlay.Parent=parent
	local shield=Instance.new("TextButton");shield.Name="ModalInputShield";shield.BackgroundTransparency=1;shield.BorderSizePixel=0;shield.Size=UDim2.fromScale(1,1);shield.Text="";shield.AutoButtonColor=false;shield.Selectable=false;shield.Modal=true;shield.Active=true;shield.ZIndex=120;shield.Parent=overlay
	local hasFields=props.Fields and #props.Fields>0
	local profile=ResponsiveLayoutService.GetProfile(parent)
	local narrow=profile.IsNarrow or profile.Name=="PhonePortrait"or profile.Name=="PhoneLandscape"
	local preferredHeight=hasFields and(narrow and 430 or 350)or(narrow and 320 or 270)
	local panel=NexusSurface.CutCornerSurface({Name="Modal",Size=ResponsiveLayoutService.ModalSize(parent,500,preferredHeight),ClipsDescendants=true,Accent=Theme.Colors.DiagnosticCyan,ZIndex=121});panel.AnchorPoint=Vector2.new(.5,.5);panel.Position=UDim2.fromScale(.5,.5);panel.Parent=overlay
	local panelScale=Instance.new("UIScale");panelScale.Name="ModalScale";panelScale.Scale=UIMotionService.IsReduced()and 1 or Theme.Animation.ModalScale;panelScale.Parent=panel
	UIMotionService.Tween(overlay,"entrance",{BackgroundTransparency=.18},"Modal")
	UIMotionService.Tween(panelScale,"entrance",{Scale=1},"Modal")
	text(panel,props.Kicker or "VOLTRA NEXUS  //  ACTION",UDim2.fromOffset(24,18),UDim2.new(1,-48,0,20),10,Theme.Colors.DiagnosticCyan,Theme.Fonts.Strong).ZIndex=122
	text(panel,props.Title or "CONFIRM ACTION",UDim2.fromOffset(24,48),UDim2.new(1,-48,0,36),22,Theme.Colors.White,Theme.Fonts.Display).ZIndex=122
	text(panel,props.Meta or "",UDim2.fromOffset(24,84),UDim2.new(1,-48,0,20),8,Theme.Colors.Electric,Theme.Fonts.Strong).ZIndex=122
	text(panel,props.Description or "Continue with this action?",UDim2.fromOffset(24,108),UDim2.new(1,-48,0,hasFields and(narrow and 58 or 42)or 70),10,Theme.Colors.Muted,Theme.Fonts.Body).ZIndex=122
	local fieldValues={}
	if hasFields then
		for index,field in props.Fields do
			local input=Instance.new("TextBox");input.Name=field.Key;input.BackgroundColor3=Theme.Colors.Gunmetal;input.BorderSizePixel=0;input.Position=narrow and UDim2.fromOffset(24,176+(index-1)*54)or UDim2.fromOffset(24+(index-1)*224,168);input.Size=narrow and UDim2.new(1,-48,0,46)or UDim2.fromOffset(210,46);input.PlaceholderText=field.Placeholder;input.Text=field.Default or "";input.TextColor3=Theme.Colors.White;input.PlaceholderColor3=Theme.Colors.Muted;input.TextSize=11;input.Font=Theme.Fonts.Strong;input.ClearTextOnFocus=false;input.ZIndex=122;input.Parent=panel
			local corner=Instance.new("UICorner");corner.CornerRadius=UDim.new(0,Theme.Radius.Medium);corner.Parent=input;fieldValues[field.Key]=input
		end
	end
	local buttonY=hasFields and(narrow and math.max(286,176+#props.Fields*54+12)or 278)or(narrow and 232 or 200)
	local closing=false
	local function close(cancelled:boolean?)
		if closing then return end
		closing=true
		shield.Active=false
		UIMotionService.Tween(panelScale,"exit",{Scale=UIMotionService.IsReduced()and 1 or Theme.Animation.ModalScale},"Exit")
		UIMotionService.Tween(overlay,"exit",{BackgroundTransparency=1},"Modal",function()
			if overlay.Parent then overlay:Destroy()end
			GuiService.SelectedObject=previousSelection and previousSelection.Parent and previousSelection or nil
		end)
		if cancelled and props.OnCancel then props.OnCancel()end
	end
	local closeEvent=Instance.new("BindableEvent");closeEvent.Name="Close";closeEvent.Parent=overlay;closeEvent.Event:Connect(close)
	local cancel=Button.new({Text=props.CancelLabel or "BACK",Variant="Secondary",Size=narrow and UDim2.new(1,-48,0,42)or nil,OnActivated=function()close(true)end});cancel.Position=UDim2.fromOffset(24,buttonY);cancel.ZIndex=122;cancel.Parent=panel
	local confirm=Button.new({Text=props.ConfirmLabel or "CONFIRM",Variant="Primary",OnActivated=function()
		if props.OnConfirm then
			local values={};for key,input in fieldValues do values[key]=input.Text end
			if props.CloseBeforeConfirm==true then
				close(false)
				task.defer(function()
					local ok, err=pcall(props.OnConfirm,values)
					if not ok then warn("[VTR Modal] Confirm failed: "..tostring(err))end
				end)
				return
			end
			local result=props.OnConfirm(values)
			if type(result)=="table"and result.Success==false then
				local message=tostring(result.Message or result.Error or"Not allowed")
				local lower=string.lower(message)
				local field=(string.find(lower,"tag",1,true)or string.find(lower,"abbreviation",1,true))and fieldValues.Tag or fieldValues.Name or fieldValues[props.ErrorField or""]
				if field then rejectField(field,string.find(lower,"tag",1,true)and"Tag not allowed"or"Name not allowed")end
				return
			elseif result==false then
				return
			end
		end
		close(false)
	end});confirm.Size=narrow and UDim2.new(1,-48,0,44)or confirm.Size;confirm.Position=narrow and UDim2.fromOffset(24,buttonY+50)or UDim2.new(1,-200,0,buttonY);confirm.ZIndex=122;confirm.Parent=panel
	cancel.NextSelectionRight=confirm;confirm.NextSelectionLeft=cancel
	task.defer(function() GuiService.SelectedObject=nil end)
	return overlay
end
return Modal

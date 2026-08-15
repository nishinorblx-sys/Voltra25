local ReplicatedStorage=game:GetService("ReplicatedStorage")

local BallCurveService=require(script.Parent.Parent.Gameplay.BallCurveService)
local StoppageSubstitutionService=require(script.Parent.Parent.Gameplay.StoppageSubstitutionService)
local DeviceGameplayConfig=require(ReplicatedStorage.VTR.Shared.DeviceGameplayConfig)

local Tests={}

local function expect(condition:any,message:string)
	if not condition then error(message,2)end
end

local function playerModel(name:string):Model
	local model=Instance.new("Model")
	model.Name=name
	model:SetAttribute("VTRTeam","Home")
	model:SetAttribute("DisplayName",name)
	model:SetAttribute("Curve",78)
	return model
end

function Tests.Run():any
	local results={Passed=0,Failed=0,Failures={},Names={}}
	local function test(name:string,callback:()->())
		local ok,message=pcall(callback)
		table.insert(results.Names,name)
		if ok then results.Passed+=1 else results.Failed+=1;table.insert(results.Failures,name..": "..tostring(message))end
	end

	test("substitution remains queued while play is live",function()
		local requester=Instance.new("Folder")
		local outgoing=playerModel("STARTER")
		local session={PlayerSides={[requester]="Home"},BenchData={Home={{displayName="SUBSTITUTE"}},Away={}},UsedBench={Home={},Away={}},PendingSubstitutions={Home={},Away={}}}
		local accepted=StoppageSubstitutionService.Request(session,requester::any,{BenchIndex=1,OutgoingModel=outgoing,OutgoingName="STARTER"})
		expect(accepted==true,"Valid substitution was not queued")
		expect(outgoing:GetAttribute("DisplayName")=="STARTER","Queued substitution changed the live player immediately")
		expect(StoppageSubstitutionService.IsBenchPending(session,"Home",1),"Bench player was not marked pending")
		outgoing:Destroy();requester:Destroy()
	end)

	test("stoppage consumes queued substitutions exactly once",function()
		local requester=Instance.new("Folder")
		local outgoing=playerModel("STARTER")
		local session={PlayerSides={[requester]="Home"},BenchData={Home={{displayName="SUBSTITUTE"}},Away={}},UsedBench={Home={},Away={}},PendingSubstitutions={Home={},Away={}}}
		StoppageSubstitutionService.Request(session,requester::any,{BenchIndex=1,OutgoingModel=outgoing})
		local pending=StoppageSubstitutionService.TakeAll(session)
		expect(#pending==1 and pending[1].Outgoing==outgoing,"Stoppage did not receive the queued change")
		expect(#StoppageSubstitutionService.TakeAll(session)==0,"Queued change could run twice")
		expect(not StoppageSubstitutionService.IsBenchPending(session,"Home",1),"Consumed substitute remained pending")
		outgoing:Destroy();requester:Destroy()
	end)

	test("restored finesse curve uses the previous force model",function()
		local ball=Instance.new("Part")
		ball.AssemblyLinearVelocity=Vector3.new(0,4,-82)
		local model=playerModel("FINESSE")
		model:SetAttribute("VTRFinesseShot",true)
		model:SetAttribute("PreferredFoot","Right")
		local curve=BallCurveService.new(ball)
		curve:StartShot(model,Vector3.new(0,0,-1),.9,Vector3.new(12,4,-90))
		expect(curve.Active~=nil,"Finesse shot no longer starts the previous curve force")
		expect(curve.Active.Kind~="TargetedFinesse","Guided finesse solver is still active")
		ball:Destroy();model:Destroy()
	end)

	test("camera presets use a higher downward angle",function()
		expect(DeviceGameplayConfig.Camera.Desktop.Height==126,"Desktop camera height was not raised")
		expect(DeviceGameplayConfig.Camera.Gamepad.Height==26,"Gamepad camera height was not raised")
		expect(DeviceGameplayConfig.Camera.Mobile.Height==24,"Mobile camera height was not raised")
	end)

	return results
end

return Tests

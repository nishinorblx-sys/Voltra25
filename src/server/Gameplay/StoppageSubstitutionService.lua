local Service={}

local function queues(session:any):any
	session.PendingSubstitutions=session.PendingSubstitutions or{Home={},Away={}}
	session.PendingSubstitutions.Home=session.PendingSubstitutions.Home or{}
	session.PendingSubstitutions.Away=session.PendingSubstitutions.Away or{}
	return session.PendingSubstitutions
end

function Service.IsBenchPending(session:any,side:string,benchIndex:number):boolean
	for _,request in queues(session)[side]or{}do
		if request.BenchIndex==benchIndex then return true end
	end
	return false
end

function Service.Request(session:any,player:Player,payload:any):(boolean,string,any?)
	local side=session.PlayerSides and session.PlayerSides[player]or"Home"
	local benchIndex=math.floor(tonumber(payload.BenchIndex)or 0)
	local outgoing=payload.OutgoingModel
	if side~="Home"and side~="Away"then return false,"Invalid team."end
	if benchIndex<1 or not outgoing or typeof(outgoing)~="Instance"or not outgoing:IsA("Model")then return false,"Invalid substitution."end
	if outgoing:GetAttribute("VTRTeam")~=side or outgoing:GetAttribute("VTRSentOff")==true then return false,"That player cannot be substituted."end
	if session.UsedBench and session.UsedBench[side]and session.UsedBench[side][benchIndex]then return false,"That substitute has already been used."end
	local incoming=session.BenchData and session.BenchData[side]and session.BenchData[side][benchIndex]
	if not incoming then return false,"Substitute unavailable."end
	local sideQueue=queues(session)[side]
	for _,request in sideQueue do
		if request.BenchIndex==benchIndex and request.Outgoing~=outgoing then return false,"That substitute is already queued."end
	end
	for _,request in sideQueue do
		if request.Outgoing==outgoing then
			request.BenchIndex=benchIndex
			request.OutgoingName=tostring(payload.OutgoingName or outgoing:GetAttribute("DisplayName")or outgoing.Name)
			request.QueuedAt=os.clock()
			return true,"Substitution updated.",request
		end
	end
	local request={Player=player,Side=side,BenchIndex=benchIndex,Outgoing=outgoing,OutgoingName=tostring(payload.OutgoingName or outgoing:GetAttribute("DisplayName")or outgoing.Name),QueuedAt=os.clock()}
	table.insert(sideQueue,request)
	return true,"Substitution queued.",request
end

function Service.TakeAll(session:any):{any}
	local pending=queues(session)
	local result={}
	for _,side in{"Home","Away"}do
		for _,request in pending[side]do table.insert(result,request)end
		pending[side]={}
	end
	return result
end

return Service

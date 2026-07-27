--!strict
local Controller = {}
Controller.__index = Controller

function Controller.new(remote: RemoteEvent, camera: any, hud: any, active: Model)
	return setmetatable({
		Remote = remote,
		Camera = camera,
		HUD = hud,
		Active = active,
		ActiveInitialized = false,
		MoveClock = 0,
		LastMoveDirection = nil,
		LastMoveSentAt = 0,
	}, Controller)
end

function Controller:SetActive(model: Model, name: string?, position: string?)
	if self.Active == model and self.ActiveInitialized then return end
	self.Active = model
	self.ActiveInitialized = true
	self.LastMoveDirection = nil
	self.LastMoveSentAt = 0
	self.Camera:SetActive(model)
	self.HUD:SetActivePlayer(name or model:GetAttribute("DisplayName") or "PLAYER", position or model:GetAttribute("position") or "", model)
end

function Controller:SetSwitchTarget(_model: Model?)
	-- Visual switch targeting is owned by PlayerIndicatorController.
end

function Controller:Update(dt: number, input: Vector2, letRunReception: boolean?)
	self.MoveClock += dt
	if self.MoveClock >= 0.033 then
		self.MoveClock -= 0.033
		local direction=self.Camera:Movement(input)
		local previous=self.LastMoveDirection
		local now=os.clock()
		local changed=typeof(previous)~="Vector3"or(direction-previous).Magnitude>.012
		if not changed and now-self.LastMoveSentAt<.12 then return end
		local contractId = self.Active:GetAttribute("VTRReceptionContractId")
		local revision = self.Active:GetAttribute("VTRReceptionRevision")
		self.LastMoveDirection=direction
		self.LastMoveSentAt=now
		self.Remote:FireServer({Type = "Move", Direction = direction, ReceptionContractId = contractId, ReceptionRevision = revision, ReceptionClientTime = contractId ~= nil and workspace:GetServerTimeNow() or nil, LetRunReception = letRunReception == true})
	end
end

function Controller:Destroy()
end

return Controller

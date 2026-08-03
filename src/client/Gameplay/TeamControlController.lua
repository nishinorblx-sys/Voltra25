--!strict
local Players = game:GetService("Players")

local Controller = {}
Controller.__index = Controller

function Controller.new(remote: RemoteEvent, camera: any, hud: any, active: Model, rankedMode: boolean?)
	return setmetatable({
		Remote = remote,
		Camera = camera,
		HUD = hud,
		Active = active,
		RankedMode = rankedMode == true,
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
	local direction = self.Camera:Movement(input)
	local rankedLocal = self.RankedMode
		and tonumber(self.Active:GetAttribute("VTRRankedControlUserId")) == Players.LocalPlayer.UserId
	if rankedLocal then
		local humanoid = self.Active:FindFirstChildOfClass("Humanoid")
		if humanoid then
			humanoid.AutoRotate = true
			humanoid:Move(direction, false)
		end
	end
	if self.MoveClock >= 0.033 then
		local playMode = self.Active:GetAttribute("VTRFiveVFive") == true
		self.MoveClock -= 0.033
		local previous=self.LastMoveDirection
		local now=os.clock()
		local changed=typeof(previous)~="Vector3"or(direction-previous).Magnitude>(rankedLocal and .008 or .012)
		local keepAlive=rankedLocal and .1 or(playMode and .12 or .033)
		if not changed and now-self.LastMoveSentAt<keepAlive then return end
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

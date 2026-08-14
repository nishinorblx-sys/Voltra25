--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.VTR.Shared.GameplayConfig)

local Service = {}
Service.__index = Service

function Service.new(ball: BasePart, pitchCFrame: CFrame, width: number, length: number, ballService: any, onRestart: (string, string, Vector3) -> ())
	return setmetatable({Ball = ball, PitchCFrame = pitchCFrame, Width = width, Length = length, BallService = ballService, OnRestart = onRestart, Locked = false, Pending = nil, Half = 1, PreviousLocalPosition = nil}, Service)
end

function Service:Reset()
	self.Locked = false
	self.Pending=nil
	self.PreviousLocalPosition=nil
end

function Service:SetHalf(half: number?)
	self.Half = half or 1
end

function Service:GetLastExit(): any
	return self.LastExit
end

function Service:_restartLocation(localPosition: Vector3, outsideSide: boolean): Vector3
	local halfWidth = self.Width / 2
	local halfLength = self.Length / 2
	local x = math.clamp(localPosition.X, -halfWidth, halfWidth)
	local z = math.clamp(localPosition.Z, -halfLength, halfLength)
	if outsideSide then
		x = (localPosition.X >= 0 and 1 or -1) * halfWidth
		z = math.clamp(localPosition.Z, -halfLength + 2, halfLength - 2)
	else
		z = (localPosition.Z >= 0 and 1 or -1) * halfLength
		x = math.clamp(localPosition.X, -halfWidth + 2, halfWidth - 2)
	end
	return self.PitchCFrame:PointToWorldSpace(Vector3.new(x, Config.Ball.Radius + 0.08, z))
end

function Service:Step()
	if self.Locked then
		if self.Pending and os.clock()>=self.Pending.At then local pending=self.Pending;self.Pending=nil;self.OnRestart(pending.Kind,pending.Team,pending.Location)end
		return
	end
	local localPosition = self.PitchCFrame:PointToObjectSpace(self.Ball.Position)
	local outsideSide = math.abs(localPosition.X) > self.Width / 2
	local outsideGoalLine = math.abs(localPosition.Z) > self.Length / 2
	local wallMargin = math.max(0, tonumber(self.WallBoundaryMargin) or 0)
	if wallMargin > 0 and not outsideSide and not outsideGoalLine then
		local previous = self.PreviousLocalPosition
		local velocity = self.PitchCFrame:VectorToObjectSpace(self.Ball.AssemblyLinearVelocity)
		local nearSide = math.abs(localPosition.X) >= self.Width / 2 - wallMargin
		local nearGoalLine = math.abs(localPosition.Z) >= self.Length / 2 - wallMargin
		local sideSign = localPosition.X >= 0 and 1 or -1
		local goalSign = localPosition.Z >= 0 and 1 or -1
		local sideBouncedIn = nearSide and (velocity.X * sideSign < -0.25 or previous and math.abs(previous.X) > math.abs(localPosition.X) + 0.05)
		local goalBouncedIn = nearGoalLine and (velocity.Z * goalSign < -0.25 or previous and math.abs(previous.Z) > math.abs(localPosition.Z) + 0.05)
		if goalBouncedIn then
			outsideGoalLine = true
			localPosition = Vector3.new(localPosition.X, localPosition.Y, goalSign * (self.Length / 2 + 0.25))
		elseif sideBouncedIn then
			outsideSide = true
			localPosition = Vector3.new(sideSign * (self.Width / 2 + 0.25), localPosition.Y, localPosition.Z)
		end
	end
	if not outsideSide and not outsideGoalLine then
		self.PreviousLocalPosition = localPosition
		return
	end
	self.Locked = true
	local lastTeam = self.BallService:GetLastTouchTeam()
	local velocity = self.Ball.AssemblyLinearVelocity
	local restartLocation = self:_restartLocation(localPosition, outsideSide)
	self.LastExit = {Location = restartLocation, RawLocation = self.Ball.Position, Direction = velocity.Magnitude > 0.1 and velocity.Unit or Vector3.zero, LastTouchTeam = lastTeam, LastTouchPlayer = self.BallService:GetLastTouchPlayer()}
	local restartTeam = lastTeam == "Home" and "Away" or "Home"
	if outsideSide and math.abs(localPosition.Z) <= self.Length / 2 + 5 then
		self.Pending={Kind="ThrowIn",Team=restartTeam,Location=restartLocation,At=os.clock()+2}
		return
	end
	local insideGoal = math.abs(localPosition.X) <= math.min(Config.Pitch.GoalWidth, self.Width * 0.28) / 2 and localPosition.Y <= Config.Pitch.GoalHeight
	if insideGoal then
		self.Locked = false
		return
	end
	local attacking
	if (self.Half or 1) >= 2 then
		attacking = localPosition.Z < 0 and "Away" or "Home"
	else
		attacking = localPosition.Z < 0 and "Home" or "Away"
	end
	local defending = attacking == "Home" and "Away" or "Home"
	if lastTeam == defending then
		self.Pending={Kind="Corner",Team=attacking,Location=restartLocation,At=os.clock()+2}
	else
		self.Pending={Kind="GoalKick",Team=defending,Location=restartLocation,At=os.clock()+2}
	end
end

return Service

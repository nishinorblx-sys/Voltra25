--!strict

local FinesseShotTrajectory = {}

export type Plan = {
	Kind: string,
	Origin: Vector3,
	Target: Vector3,
	Forward: Vector3,
	Outward: Vector3,
	HorizontalDistance: number,
	Duration: number,
	Amplitude: number,
	BaseVelocity: Vector3,
	MaximumLateralVelocity: number,
	CurveStat: number,
	Charge: number,
	FootSign: number,
	PracticeCurve: number,
	Spin: number,
	TargetTolerance: number,
	ActionId: string?,
	ServiceKind: string?,
	Interrupted: boolean?,
	InterruptionReason: string?,
}

local function finite(value: number): boolean
	return value == value and value > -math.huge and value < math.huge
end

local function finiteVector(value: Vector3): boolean
	return finite(value.X) and finite(value.Y) and finite(value.Z)
end

local function clamp01(value: number): number
	return math.clamp(value, 0, 1)
end

function FinesseShotTrajectory.ResolveFootSign(shotFoot: any, preferredFoot: any): number
	local explicit = tostring(shotFoot or "")
	if explicit == "Left" then return -1 end
	if explicit == "Right" then return 1 end
	return tostring(preferredFoot or "") == "Left" and -1 or 1
end

function FinesseShotTrajectory.BuildPlan(input: {[string]: any}): Plan?
	local origin = input.Origin
	local target = input.Target
	local baseVelocity = input.BaseVelocity
	if typeof(origin) ~= "Vector3" or typeof(target) ~= "Vector3" or typeof(baseVelocity) ~= "Vector3" then return nil end
	if not finiteVector(origin) or not finiteVector(target) or not finiteVector(baseVelocity) then return nil end
	local delta = target - origin
	local horizontal = Vector3.new(delta.X, 0, delta.Z)
	local horizontalDistance = horizontal.Magnitude
	if horizontalDistance < 8 then return nil end
	local forward = horizontal.Unit
	local horizontalVelocity = Vector3.new(baseVelocity.X, 0, baseVelocity.Z)
	local forwardSpeed = horizontalVelocity:Dot(forward)
	if not finite(forwardSpeed) or forwardSpeed <= 4 then return nil end
	local duration = horizontalDistance / forwardSpeed
	if not finite(duration) or duration < 0.18 or duration > 3.25 then return nil end
	local footSign = tonumber(input.FootSign) or 1
	footSign = footSign < 0 and -1 or 1
	local outward = forward:Cross(Vector3.yAxis) * -footSign
	if outward.Magnitude < 0.05 then return nil end
	outward = outward.Unit
	local curveStat = math.clamp(tonumber(input.CurveStat) or 60, 1, 99)
	local curveAlpha = clamp01((curveStat - 1) / 98)
	local charge = clamp01(tonumber(input.Charge) or 0.65)
	local practiceCurveRaw = math.clamp(tonumber(input.PracticeCurve) or 0, 0, 100)
	local practiceCurve = practiceCurveRaw / 100
	local practiceShotCurve = math.clamp(tonumber(input.PracticeShotCurve) or 1, 0.45, 1.75)
	local distanceAlpha = clamp01((horizontalDistance - 35) / 110)
	local baseAmplitude = 3.2 + distanceAlpha * 8.8
	local statScale = 0.72 + curveAlpha * 0.58
	local chargeScale = 0.74 + charge * 0.38
	local practiceScale = 1 + practiceCurve * 0.58
	local amplitude = baseAmplitude * statScale * chargeScale * practiceScale * practiceShotCurve
	local hardCap = 14 + practiceCurve * 5.5
	amplitude = math.clamp(amplitude, 1.75, hardCap)
	local maxBallSpeed = math.max(tonumber(input.MaxBallSpeed) or math.huge, 1)
	local baseSpeed = baseVelocity.Magnitude
	local speedBudget = math.sqrt(math.max(maxBallSpeed * maxBallSpeed - baseSpeed * baseSpeed, 0))
	local velocityCap = speedBudget > 0 and speedBudget or math.max(maxBallSpeed * 0.08, 1.5)
	local amplitudeCap = velocityCap * duration / math.pi
	amplitude = math.min(amplitude, amplitudeCap)
	if amplitude < 0.35 then return nil end
	local maximumLateralVelocity = amplitude * math.pi / duration
	local spinMagnitude = math.clamp(18 + curveAlpha * 34 + amplitude / math.max(duration, 0.1) * 0.72, 18, 65)
	local spin = spinMagnitude * -footSign
	local plan: Plan = {
		Kind = "TargetedFinesse",
		Origin = origin,
		Target = target,
		Forward = forward,
		Outward = outward,
		HorizontalDistance = horizontalDistance,
		Duration = duration,
		Amplitude = amplitude,
		BaseVelocity = baseVelocity,
		MaximumLateralVelocity = maximumLateralVelocity,
		CurveStat = curveStat,
		Charge = charge,
		FootSign = footSign,
		PracticeCurve = practiceCurveRaw,
		Spin = spin,
		TargetTolerance = tonumber(input.TargetTolerance) or 1.25,
		ActionId = input.ActionId,
		ServiceKind = input.ServiceKind,
	}
	return FinesseShotTrajectory.ValidatePlan(plan) and plan or nil
end

function FinesseShotTrajectory.ValidatePlan(plan: any): boolean
	if type(plan) ~= "table" then return false end
	if plan.Kind ~= "TargetedFinesse" then return false end
	for _, key in {"Origin", "Target", "Forward", "Outward", "BaseVelocity"} do
		local value = plan[key]
		if typeof(value) ~= "Vector3" or not finiteVector(value) then return false end
	end
	for _, key in {"HorizontalDistance", "Duration", "Amplitude", "MaximumLateralVelocity", "CurveStat", "Charge", "FootSign", "PracticeCurve", "Spin", "TargetTolerance"} do
		local value = tonumber(plan[key])
		if value == nil or not finite(value) then return false end
	end
	if plan.HorizontalDistance <= 0 or plan.Duration <= 0 or plan.Amplitude < 0 or plan.MaximumLateralVelocity < 0 then return false end
	if math.abs(plan.Forward.Magnitude - 1) > 0.02 or math.abs(plan.Outward.Magnitude - 1) > 0.02 then return false end
	if math.abs(plan.Forward:Dot(plan.Outward)) > 0.02 then return false end
	return true
end

function FinesseShotTrajectory.SampleOffset(plan: Plan, age: number): Vector3
	local u = clamp01(age / math.max(plan.Duration, 0.001))
	local s = math.sin(math.pi * u)
	return plan.Outward * (plan.Amplitude * s * s)
end

function FinesseShotTrajectory.SampleLateralVelocity(plan: Plan, age: number): Vector3
	local u = clamp01(age / math.max(plan.Duration, 0.001))
	return plan.Outward * (plan.Amplitude * math.pi / math.max(plan.Duration, 0.001) * math.sin(2 * math.pi * u))
end

function FinesseShotTrajectory.SamplePoint(plan: Plan, age: number, gravity: number?): Vector3
	local t = math.clamp(age, 0, plan.Duration)
	local g = gravity or 29.5
	local base = plan.Origin + plan.BaseVelocity * t + Vector3.yAxis * (-0.5 * g * t * t)
	return base + FinesseShotTrajectory.SampleOffset(plan, t)
end

function FinesseShotTrajectory.SampleVelocity(plan: Plan, age: number, gravity: number?): Vector3
	local t = math.clamp(age, 0, plan.Duration)
	local g = gravity or 29.5
	return plan.BaseVelocity + Vector3.yAxis * (-g * t) + FinesseShotTrajectory.SampleLateralVelocity(plan, t)
end

function FinesseShotTrajectory.MarkInterrupted(plan: Plan, reason: string?): Plan
	plan.Interrupted = true
	plan.InterruptionReason = reason or "Interrupted"
	return plan
end

return table.freeze(FinesseShotTrajectory)

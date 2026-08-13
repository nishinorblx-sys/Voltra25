--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.VTR.Shared
local FinesseShotTrajectory = require(Shared.FinesseShotTrajectory)
local Physics = require(Shared.BallPhysicsConfig)

local Tests = {}

local GRAVITY = 29.5

local function expect(condition: any, message: string)
	if not condition then error(message, 2) end
end

local function approxVector(a: Vector3, b: Vector3, tolerance: number): boolean
	return (a - b).Magnitude <= tolerance
end

local function ballisticVelocity(origin: Vector3, target: Vector3, preferredSpeed: number): Vector3?
	local delta = target - origin
	local horizontal = Vector3.new(delta.X, 0, delta.Z)
	local distance = horizontal.Magnitude
	if distance < .1 then return nil end
	local height = delta.Y
	local minimumSpeed = math.sqrt(math.max(1, GRAVITY * (height + math.sqrt(height * height + distance * distance))))
	local speed = math.clamp(math.max(preferredSpeed, minimumSpeed * 1.015), 40, Physics.MAX_BALL_SPEED)
	local speed2 = speed * speed
	local discriminant = speed2 * speed2 - GRAVITY * (GRAVITY * distance * distance + 2 * height * speed2)
	if discriminant < 0 then return nil end
	local angle = math.atan((speed2 - math.sqrt(discriminant)) / (GRAVITY * distance))
	return horizontal.Unit * (math.cos(angle) * speed) + Vector3.yAxis * (math.sin(angle) * speed)
end

local function makePlan(distance: number, height: number, charge: number, curve: number, practice: number, footSign: number, serviceKind: string?): any
	local origin = Vector3.new(0, 2, 0)
	local target = Vector3.new(7.5, 2 + height, distance)
	local preferredSpeed = 92 + charge * 58
	local baseVelocity = ballisticVelocity(origin, target, preferredSpeed)
	expect(baseVelocity ~= nil, "ballistic solve failed")
	return FinesseShotTrajectory.BuildPlan({
		Origin = origin,
		Target = target,
		BaseVelocity = baseVelocity,
		MaxBallSpeed = Physics.MAX_BALL_SPEED,
		CurveStat = curve,
		Charge = charge,
		FootSign = footSign,
		PracticeCurve = practice,
		PracticeShotCurve = 1,
		TargetTolerance = 1.25,
		ServiceKind = serviceKind or "Normal",
		ActionId = "test",
	})
end

local function runPathAssertions(plan: any, dt: number)
	expect(FinesseShotTrajectory.ValidatePlan(plan), "invalid plan")
	expect(approxVector(FinesseShotTrajectory.SamplePoint(plan, 0, GRAVITY), plan.Origin, .0001), "path does not start at origin")
	expect(approxVector(FinesseShotTrajectory.SamplePoint(plan, plan.Duration, GRAVITY), plan.Target, .0001), "path does not end at target")
	expect(FinesseShotTrajectory.SampleOffset(plan, 0).Magnitude <= .0001, "offset starts nonzero")
	expect(FinesseShotTrajectory.SampleOffset(plan, plan.Duration).Magnitude <= .0001, "offset ends nonzero")
	expect(FinesseShotTrajectory.SampleLateralVelocity(plan, 0).Magnitude <= .0001, "lateral velocity starts nonzero")
	expect(FinesseShotTrajectory.SampleLateralVelocity(plan, plan.Duration).Magnitude <= .0001, "lateral velocity ends nonzero")
	local maxOffset = 0
	local maxOffsetAge = 0
	local maxControlledSpeed = plan.BaseVelocity.Magnitude
	local age = 0
	while age <= plan.Duration do
		local offset = FinesseShotTrajectory.SampleOffset(plan, age)
		local side = offset:Dot(plan.Outward)
		expect(side >= -.0001, "curve crossed to the wrong side")
		if side > maxOffset then
			maxOffset = side
			maxOffsetAge = age
		end
		local lateralVelocity = FinesseShotTrajectory.SampleLateralVelocity(plan, age)
		local controlledSpeed = (plan.BaseVelocity + lateralVelocity).Magnitude
		maxControlledSpeed = math.max(maxControlledSpeed, controlledSpeed)
		expect(controlledSpeed <= Physics.MAX_BALL_SPEED + .001, "controlled speed exceeded max")
		age += dt
	end
	expect(maxOffsetAge < plan.Duration - dt * .5, "maximum offset occurred at endpoint")
	expect(maxOffset >= math.min(plan.Amplitude, 2) - .05, "curve never became visible")
	local endpoint = FinesseShotTrajectory.SamplePoint(plan, plan.Duration, GRAVITY)
	expect((endpoint - plan.Target).Magnitude <= 1.25, "endpoint error exceeded tolerance")
	expect(math.abs((endpoint - plan.Target):Dot(plan.Outward)) <= .5, "cross-track endpoint error exceeded tolerance")
	return maxOffset, maxControlledSpeed
end

function Tests.Run(): any
	local results = {Passed = 0, Failed = 0, Failures = {}, Names = {}, Metrics = {}}
	local function test(name: string, callback: () -> ())
		local ok, message = pcall(callback)
		table.insert(results.Names, name)
		if ok then results.Passed += 1 else results.Failed += 1 table.insert(results.Failures, name .. ": " .. tostring(message)) end
	end

	test("targeted finesse matrix remains target bound", function()
		local distances = {35, 55, 80, 110, 145}
		local heights = {.6, 3.8, 7.2}
		local charges = {.35, .65, .95}
		local curves = {40, 70, 95}
		local practices = {0, 25, 50, 100}
		local steps = {1 / 30, 1 / 60, 1 / 120}
		local maximumBendByDistance = {}
		local maximumSpeed = 0
		local maximumSpin = 0
		for _, distance in distances do
			for _, height in heights do
				for _, charge in charges do
					for _, curve in curves do
						for _, practice in practices do
							for _, dt in steps do
								for _, footSign in {1, -1} do
									local plan = makePlan(distance, height, charge, curve, practice, footSign)
									expect(plan ~= nil, "plan failed")
									local maxOffset, maxSpeed = runPathAssertions(plan, dt)
									maximumBendByDistance[distance] = math.max(maximumBendByDistance[distance] or 0, maxOffset)
									maximumSpeed = math.max(maximumSpeed, maxSpeed)
									maximumSpin = math.max(maximumSpin, math.abs(plan.Spin))
								end
							end
						end
					end
				end
			end
		end
		results.Metrics.MaximumBendByDistance = maximumBendByDistance
		results.Metrics.MaximumControlledSpeed = maximumSpeed
		results.Metrics.MaximumSpin = maximumSpin
	end)

	test("left and right foot plans mirror", function()
		local right = makePlan(80, 3.8, .65, 70, 50, 1)
		local left = makePlan(80, 3.8, .65, 70, 50, -1)
		expect(right ~= nil and left ~= nil, "mirror plans failed")
		expect(right.Outward:Dot(left.Outward) < -.999, "feet did not mirror outward axis")
		local t = right.Duration * .5
		expect(math.abs(FinesseShotTrajectory.SampleOffset(right, t):Magnitude - FinesseShotTrajectory.SampleOffset(left, t):Magnitude) <= .001, "mirror amplitudes differ")
	end)

	test("amplitude increases with curve stat and practice curve", function()
		local low = makePlan(80, 3.8, .65, 40, 0, 1)
		local mid = makePlan(80, 3.8, .65, 70, 0, 1)
		local high = makePlan(80, 3.8, .65, 95, 0, 1)
		expect(low ~= nil and mid ~= nil and high ~= nil, "curve stat plans failed")
		expect(low.Amplitude < mid.Amplitude and mid.Amplitude < high.Amplitude, "curve stat amplitude not monotonic")
		local p0 = makePlan(80, 3.8, .65, 70, 0, 1)
		local p25 = makePlan(80, 3.8, .65, 70, 25, 1)
		local p50 = makePlan(80, 3.8, .65, 70, 50, 1)
		local p100 = makePlan(80, 3.8, .65, 70, 100, 1)
		expect(p0 ~= nil and p25 ~= nil and p50 ~= nil and p100 ~= nil, "practice plans failed")
		expect(p0.Amplitude < p25.Amplitude and p25.Amplitude < p50.Amplitude and p50.Amplitude < p100.Amplitude, "practice amplitude not monotonic")
	end)

	test("short and long curves stay inside tuning bounds", function()
		local short = makePlan(35, .6, .65, 95, 0, 1)
		local long = makePlan(145, 3.8, .65, 95, 0, 1)
		local practiceMax = makePlan(145, 3.8, .95, 95, 100, 1)
		expect(short ~= nil and long ~= nil and practiceMax ~= nil, "tuning plans failed")
		expect(short.Amplitude <= 5.2, "short shot got long-shot curve")
		expect(long.Amplitude >= 8 and long.Amplitude <= 14.2, "long shot escaped gameplay curve bounds")
		expect(practiceMax.Amplitude <= 19.6, "practice max escaped hard curve cap")
	end)

	test("accuracy and overhit targets remain preserved", function()
		local origin = Vector3.new(0, 2, 0)
		local intended = Vector3.new(0, 6, 90)
		local executed = intended + Vector3.new(9, 4, 18)
		local baseVelocity = ballisticVelocity(origin, executed, 145)
		expect(baseVelocity ~= nil, "overhit solve failed")
		local plan = FinesseShotTrajectory.BuildPlan({
			Origin = origin,
			Target = executed,
			BaseVelocity = baseVelocity,
			MaxBallSpeed = Physics.MAX_BALL_SPEED,
			CurveStat = 95,
			Charge = .95,
			FootSign = 1,
			PracticeCurve = 50,
		})
		expect(plan ~= nil, "overhit plan failed")
		expect(approxVector(FinesseShotTrajectory.SamplePoint(plan, plan.Duration, GRAVITY), executed, .0001), "executed target was secretly corrected")
	end)

	test("invalid targets fail safely", function()
		local origin = Vector3.new(0, 2, 0)
		local target = Vector3.new(0, 2, -35)
		local plan = FinesseShotTrajectory.BuildPlan({
			Origin = origin,
			Target = target,
			BaseVelocity = Vector3.new(0, 18, 80),
			MaxBallSpeed = Physics.MAX_BALL_SPEED,
			CurveStat = 70,
			Charge = .65,
			FootSign = 1,
		})
		expect(plan == nil, "behind-ball target did not fail safely")
	end)

	test("normal and ranked inputs produce equivalent plans", function()
		local normal = makePlan(110, 3.8, .65, 70, 25, 1, "Normal")
		local ranked = makePlan(110, 3.8, .65, 70, 25, 1, "Ranked")
		expect(normal ~= nil and ranked ~= nil, "equivalent plans failed")
		expect(math.abs(normal.Amplitude - ranked.Amplitude) <= .0001, "normal and ranked amplitude drifted")
		expect(math.abs(normal.Duration - ranked.Duration) <= .0001, "normal and ranked duration drifted")
		expect(approxVector(normal.Outward, ranked.Outward, .0001), "normal and ranked direction drifted")
	end)

	test("interrupted plans do not validate as active work", function()
		local plan = makePlan(80, 3.8, .65, 70, 0, 1)
		expect(plan ~= nil, "interrupt plan failed")
		FinesseShotTrajectory.MarkInterrupted(plan, "Block")
		expect(plan.Interrupted == true and plan.InterruptionReason == "Block", "interrupt state not recorded")
	end)

	return results
end

return Tests

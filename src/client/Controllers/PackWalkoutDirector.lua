--!strict

local ContextActionService = game:GetService("ContextActionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local PackOpeningConfig = require(ReplicatedStorage.VTR.Shared.PackOpeningConfig)
local PackWalkoutScene = require(script.Parent.Parent.Components.PackWalkoutScene)
local PackOpeningAudioService = require(script.Parent.Parent.Services.PackOpeningAudioService)

local Director = {}
Director.__index = Director

local ACTION = "VTRPackWalkoutSkip"

function Director.new(parent: Instance, props: any)
	local selection = PackOpeningConfig.SelectPresentation(props.Reveals, props)
	return setmetatable({
		Parent = parent,
		Props = props,
		Selection = selection,
		Scene = nil,
		Audio = nil,
		Connections = {},
		Tasks = {},
		Cancelled = false,
		Completed = false,
		ResultsShown = false,
		CleanedUp = false,
		StartedAt = 0,
		SkipStartedAt = nil,
		SkipAvailableAt = 0,
		Phase = "Preparing",
		RunToken = 0,
	}, Director)
end

function Director:_isActive(token: number?, phase: string?): boolean
	if self.Completed or self.CleanedUp then return false end
	if token ~= nil and token ~= self.RunToken then return false end
	if phase ~= nil and self.Phase ~= phase then return false end
	if not self.Scene or self.Scene.Destroyed or not self.Scene.Overlay or not self.Scene.Overlay.Parent then return false end
	return true
end

function Director:_schedule(seconds: number, phase: string?, callback: () -> ())
	local token = self.RunToken
	task.delay(math.max(0, seconds), function()
		if not self:_isActive(token, phase) then return end
		callback()
	end)
end

function Director:_complete()
	if self.Completed then return end
	self.Completed = true
	self:Cleanup(true)
	if self.Props.OnComplete then self.Props.OnComplete() end
end

function Director:_showResults()
	if self.ResultsShown or not self.Scene or self.Scene.Destroyed or self.CleanedUp then return end
	self.ResultsShown = true
	self.Phase = "Results"
	if self.Audio then self.Audio:Play("ResultsOpen") end
	local ok = pcall(function() self.Scene:ShowResults(function()
		self:_complete()
	end) end)
	if not ok then self:_complete() end
end

function Director:_wait(seconds: number): boolean
	local untilTime = os.clock() + math.max(0, seconds)
	while os.clock() < untilTime do
		if self.Cancelled or self.CleanedUp or not self:_isActive(self.RunToken) then return false end
		task.wait(math.min(0.05, untilTime - os.clock()))
	end
	return not self.Cancelled and not self.CleanedUp
end

function Director:_skip()
	if self.Completed or self.ResultsShown then return end
	self.Audio:Play("Skip")
	self.Cancelled = true
	if self.Scene then
		self.Scene:SetPhase("Results")
	end
	task.defer(function()
		if self.CleanedUp or self.Completed then return end
		self.Cancelled = false
		self:_showResults()
	end)
end

function Director:_bindSkip()
	self.SkipAvailableAt = os.clock() + (tonumber(PackOpeningConfig.Input.SkipAvailableAfter) or 0.85)
	ContextActionService:BindAction(ACTION, function(_, state)
		if self.Completed or self.ResultsShown then return Enum.ContextActionResult.Sink end
		if os.clock() < self.SkipAvailableAt then return Enum.ContextActionResult.Sink end
		if state == Enum.UserInputState.Begin then
			self.SkipStartedAt = os.clock()
			task.spawn(function()
				while self.SkipStartedAt and not self.Completed and not self.ResultsShown do
					local alpha = math.clamp((os.clock() - self.SkipStartedAt) / (tonumber(PackOpeningConfig.Input.HoldToSkipSeconds) or 0.48), 0, 1)
					if self.Scene then self.Scene:SetSkipProgress(alpha) end
					if alpha >= 1 then
						self.SkipStartedAt = nil
						self:_skip()
						break
					end
					task.wait(0.04)
				end
				if self.Scene and not self.ResultsShown then self.Scene:SetSkipProgress(0) end
			end)
		elseif state == Enum.UserInputState.End or state == Enum.UserInputState.Cancel then
			self.SkipStartedAt = nil
			if self.Scene and not self.ResultsShown then self.Scene:SetSkipProgress(0) end
		end
		return Enum.ContextActionResult.Sink
	end, false, Enum.KeyCode.Space, Enum.KeyCode.Return, Enum.KeyCode.ButtonA, Enum.UserInputType.MouseButton1, Enum.UserInputType.Touch)
end

function Director:_runPhase(phase: any): boolean
	local name = tostring(phase.Name)
	local duration = tonumber(phase.Duration) or 0
	self.Phase = name
	if self.Scene then self.Scene:SetPhase(name) end
	if name == "Preparing" then
		self.Audio:Preload()
		self.Audio:DuckMenu()
		self.Audio:Play("AmbientHum")
	elseif name == "Blackout" then
		if self.Scene then self.Scene:Blackout() end
	elseif name == "RoomWake" or name == "TunnelIgnition" then
		self.Audio:Play("TunnelIgnition")
		if self.Scene then self.Scene:RoomWake() end
	elseif name == "CapsuleEntrance" or name == "PackEntrance" then
		self.Audio:Play("LightTick")
		if self.Scene then self.Scene:EnterPack() end
	elseif name == "RarityTakeover" then
		self.Audio:Play("ClueHit")
		if self.Scene then self.Scene:RarityTakeover() end
	elseif name == "PortalCharge" or name == "EnergyCharge" then
		self.Audio:Play("EnergyChargeLoop")
		if self.Scene then self.Scene:PortalCharge(tonumber(self.Selection.Profile.Intensity) or 0.5) end
	elseif name == "ClueSequence" then
		local clues = self.Selection.Profile.Clues or {}
		if self.Selection.Profile.Walkout ~= true and #clues > 3 then
			clues = { clues[1], clues[2], clues[3] }
		end
		local minimumPerClue = self.Selection.ReducedMotion and 0.14 or 0.22
		local per = #clues > 0 and math.max(duration / #clues, minimumPerClue) or duration
		for _, clue in clues do
			if self.Cancelled then return false end
			self.Audio:Play("ClueHit")
			if self.Scene then self.Scene:ShowClue(clue) end
			if not self:_wait(per) then return false end
		end
		return true
	elseif name == "Rupture" or name == "PackRupture" then
		self.Audio:Stop("EnergyChargeLoop")
		self.Audio:Play("PackCrack")
		self.Audio:Play("PackBurst")
		if self.Scene then self.Scene:HideCluePanel();self.Scene:Rupture() end
	elseif name == "Silhouette" then
		self.Audio:Play("SilhouetteRise")
		if self.Scene then self.Scene:RevealSilhouette() end
	elseif name == "Walkout" then
		self.Audio:Play("CrowdSwell")
		local finished = false
		local lastStep = -1
		if self.Scene then
			self.Scene.OnWalkoutStep = function(alpha: number)
				local step = math.floor(alpha * 6)
				if step ~= lastStep then
					lastStep = step
					self.Audio:Play("Footstep", { PitchVariation = 0.035 })
				end
			end
			self.Scene:StartWalkout(function()
				if self.Scene then self.Scene.OnWalkoutStep = nil end
				finished = true
			end)
		else
			finished = true
		end
		while not finished and not self.Cancelled do
			task.wait(0.04)
		end
		if self.Scene then self.Scene.OnWalkoutStep = nil end
		return not self.Cancelled
	elseif name == "Celebration" then
		self.Audio:Play("WalkoutImpact")
		if self.Scene then
			self.Scene:Celebrate()
			local finished = false
			local orbitDuration = duration > 0 and duration or (self.Selection.ReducedMotion and 0.95 or 2.6)
			local orbitTurns = self.Selection.ReducedMotion and 0 or 0.45
			self.Scene:OrbitPlayer(orbitTurns, orbitDuration, function()
				finished = true
			end)
			while not finished and not self.Cancelled do
				task.wait(0.04)
			end
			return not self.Cancelled
		end
	elseif name == "CardMaterialize" then
		self.Audio:Play("CardShine")
		if self.Scene then self.Scene:MaterializeCard() end
	elseif name == "RatingReveal" then
		self.Audio:Play("RatingTick")
		if self.Scene then self.Scene:RevealRating() end
		self:_schedule(math.max(0.05, duration - 0.12), "RatingReveal", function()
			self.Audio:Play("RatingFinalHit")
		end)
	elseif name == "NameReveal" then
		self.Audio:Play("NameReveal")
		if self.Scene then self.Scene:RevealName() end
	elseif name == "RemainingCards" then
		self.Audio:Play("CardShine")
		if self.Scene then self.Scene:ShowRemaining() end
	elseif name == "HeroHold" then
		if self.Scene then self.Scene:SetHeroLighting() end
	elseif name == "Results" then
		self.Audio:Stop("AmbientHum")
		self:_showResults()
		return false
	end
	return self:_wait(duration)
end

function Director:Play(): CanvasGroup
	local screenGui = self.Parent:FindFirstAncestorOfClass("ScreenGui")
	local previous = self.Parent:FindFirstChild("PremiumPackOpening")
		or (screenGui and screenGui:FindFirstChild("PremiumPackOpening"))
	if previous then previous:Destroy() end
	self.StartedAt = os.clock()
	self.RunToken += 1
	self.Audio = PackOpeningAudioService.new(self.Parent, self.Selection.ReducedMotion)
	local sceneOk, sceneOrError = pcall(function() return PackWalkoutScene.new(self.Parent, self.Props, self.Selection) end)
	if not sceneOk then
		if self.Audio then self.Audio:Cleanup() end
		self.CleanedUp = true
		error(sceneOrError, 0)
	end
	self.Scene = sceneOrError
	table.insert(self.Connections, self.Scene.Overlay.Destroying:Connect(function()
		if not self.Completed then
			self:Cleanup(false)
		end
	end))
	self:_bindSkip()
	task.spawn(function()
		local token = self.RunToken
		local ok = pcall(function()
			for _, phase in PackOpeningConfig.PhaseTimeline(self.Selection) do
				if not self:_isActive(token) then break end
				if not self:_runPhase(phase) then break end
			end
			if self:_isActive(token) and not self.ResultsShown then self:_showResults() end
		end)
		if not ok and self:_isActive(token) then
			self:_showResults()
		end
	end)
	return self.Scene.Overlay
end

function Director:Cleanup(destroyOverlay: boolean?)
	if self.CleanedUp then return end
	self.CleanedUp = true
	self.RunToken += 1
	self.Cancelled = true
	ContextActionService:UnbindAction(ACTION)
	for _, connection in self.Connections do
		connection:Disconnect()
	end
	self.Connections = {}
	if self.Audio then self.Audio:Cleanup() end
	if self.Scene then self.Scene:Destroy() end
end

return Director

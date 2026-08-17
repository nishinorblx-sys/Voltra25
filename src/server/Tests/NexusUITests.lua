--!strict

local StarterPlayer = game:GetService("StarterPlayer")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Theme = require(ReplicatedStorage.VTR.Shared.Theme)
local NexusUIConfig = require(ReplicatedStorage.VTR.Shared.NexusUIConfig)
local ResponsiveLayoutService = require(StarterPlayer.StarterPlayerScripts.VTRClient.Services.ResponsiveLayoutService)
local Surface = require(StarterPlayer.StarterPlayerScripts.VTRClient.Components.NexusSurface)
local Telemetry = require(StarterPlayer.StarterPlayerScripts.VTRClient.Components.NexusTelemetry)
local Metrics = require(StarterPlayer.StarterPlayerScripts.VTRClient.Components.NexusMetrics)
local PageBase = require(StarterPlayer.StarterPlayerScripts.VTRClient.Pages.PageBase)
local WorkspaceLifecycle = require(StarterPlayer.StarterPlayerScripts.VTRClient.Services.WorkspaceLifecycle)
local BackgroundEffects = require(StarterPlayer.StarterPlayerScripts.VTRClient.Components.BackgroundEffects)

local Tests = {}

local function expect(condition: any, message: string)
	if not condition then error(message, 2) end
end

function Tests.Run(): any
	local results = {Passed = 0, Failed = 0, Failures = {}, Names = {}}
	local function test(name: string, callback: () -> ())
		local ok, message = pcall(callback)
		table.insert(results.Names, name)
		if ok then results.Passed += 1 else results.Failed += 1 table.insert(results.Failures, name .. ": " .. tostring(message)) end
	end

	test("Nexus theme exposes operational tokens", function()
		expect(Theme.Layout.SidebarWidth >= 68 and Theme.Layout.SidebarWidth <= 76, "desktop command dock is outside the required width")
		expect(Theme.Type.Body >= 14, "body typography is below the readable floor")
		expect(Theme.Nexus.MaxAmbientNodes <= 8, "ambient node budget is unbounded")
		expect(Theme.Nexus.MaxConcurrentTweens <= 32, "central tween budget is unbounded")
		expect(#NexusUIConfig.Tactics.Tabs == 4 and NexusUIConfig.Tactics.BehaviorRowHeight >= 90, "tactics workspace is not separated into accessible sections")
	end)

	test("Nexus primitives build without route dependencies", function()
		local host = Instance.new("Frame")
		for _, item in {
			Surface.CutCornerSurface({}), Surface.PrismSurface({}), Surface.GlassTelemetrySurface({}), Surface.TicketSurface({}), Surface.HexDataCell({}), Surface.DossierCard({}),
			Telemetry.DataRail(), Telemetry.DiagonalRibbon(), Telemetry.TelemetryLine(), Telemetry.ScanSweep(), Telemetry.HolographicDivider(), Telemetry.PulseNode(), Telemetry.OrbitIndicator(),
			Metrics.CircularMetric(.75, "FORM"), Metrics.SegmentedMetricRing(.5, 8), Metrics.IconMetric("XI", "11", "READY"), Metrics.StatusChip("ONLINE", "Info"),
		} do
			item.Parent = host
			expect(item:GetAttribute("VTRNexusSurface") == true or item.Name ~= "NexusSurface", "surface contract is missing")
		end
		host:Destroy()
	end)

	test("responsive profiles choose intentional navigation", function()
		local cases = {
			{Vector2.new(1920, 1080), false, "Dock"},
			{Vector2.new(1366, 768), false, "Dock"},
			{Vector2.new(390, 844), true, "Bottom"},
			{Vector2.new(844, 390), true, "Bottom"},
			{Vector2.new(1024, 1366), true, "Rail"},
		}
		for _, case in cases do
			local profile = ResponsiveLayoutService.ResolveProfile(case[1], case[2])
			expect(profile.NavigationMode == case[3], tostring(case[1]) .. " resolved to " .. profile.NavigationMode)
			expect(profile.ContentPadding >= 14, "content padding fell below the safe floor")
		end
	end)

	test("intentional pages bypass generic stacking", function()
		local page = PageBase.new("NexusTest", 600)
		PageBase.intentional(page, true)
		expect(page:GetAttribute("VTRIntentionalComposition") == true, "intentional composition attribute is missing")
		expect(page:FindFirstChild("Mounted") ~= nil and page:FindFirstChild("Destroyed") ~= nil, "workspace lifecycle events are incomplete")
		page:Destroy()
	end)

	test("workspace lifecycle handlers stop cleanly", function()
		local page = PageBase.new("LifecycleTest", 400)
		local shown = false
		local hidden = false
		WorkspaceLifecycle.Bind(page, {Shown = function() shown = true end, Hidden = function() hidden = true end})
		local shownEvent = page:FindFirstChild("Shown") :: BindableEvent
		local hiddenEvent = page:FindFirstChild("Hidden") :: BindableEvent
		shownEvent:Fire()
		hiddenEvent:Fire()
		expect(shown and hidden, "workspace lifecycle did not dispatch")
		page:Destroy()
	end)

	test("priority Nexus modules are available", function()
		expect(StarterPlayer.StarterPlayerScripts.VTRClient.Pages:FindFirstChild("UltimateTeamPage") ~= nil, "UltimateTeamPage is missing")
		for _, module in {
			StarterPlayer.StarterPlayerScripts.VTRClient.Components.PlayerDetailsModal,
			StarterPlayer.StarterPlayerScripts.VTRClient.Components.Modal,
		} do
			local ok, result = pcall(require, module)
			expect(ok and type(result) == "table", module.Name .. " failed to load: " .. tostring(result))
		end
	end)

	test("ambient background remains bounded and route-aware", function()
		local screen = Instance.new("ScreenGui")
		local root = Instance.new("Frame")
		root.Name = "Root"
		root.Size = UDim2.fromOffset(1280, 720)
		root.Parent = screen
		local background = BackgroundEffects.new(root)
		root:SetAttribute("VTRActiveRoute", "Club")
		task.wait()
		local nodes = 0
		local lines = 0
		for _, item in background:GetDescendants() do
			if string.find(item.Name, "FormationNode", 1, true) then nodes += 1 end
			if string.find(item.Name, "RouteVector", 1, true) then lines += 1 end
		end
		expect(nodes <= Theme.Nexus.MaxAmbientNodes, "ambient nodes exceeded the configured budget")
		expect(lines <= Theme.Nexus.MaxTelemetryLines, "telemetry lines exceeded the configured budget")
		local routeCode = background:FindFirstChild("RouteCode")
		expect(routeCode and routeCode:IsA("TextLabel") and routeCode.Text == "CLUB//OPS", "route motif did not update")
		background.Visible = false
		screen:Destroy()
	end)

	return results
end

return Tests

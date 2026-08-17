--!strict

local Config = {
	Name = "VOLTRA NEXUS",
	Motion = {
		Fast = 0.12,
		Standard = 0.22,
		Workspace = 0.28,
		Emphasis = 0.36,
		Ambient = 8,
	},
	Breakpoints = {
		Phone = 620,
		Tablet = 1100,
		Wide = 1500,
	},
	Tactics = {
		Tabs = {"LINEUP", "FORMATION", "IDENTITY", "BEHAVIOR"},
		PreferredWidth = 1120,
		PreferredHeight = 700,
		NarrowBreakpoint = 760,
		BehaviorRowHeight = 96,
		MinimumControlHeight = 40,
	},
	RouteMotifs = {
		Campaign = {Code = "CLUB//OPS", Accent = "Electric", Density = 0.78},
		Club = {Code = "CLUB//OPS", Accent = "Electric", Density = 0.78},
		UltimateTeam = {Code = "SQUAD//XI", Accent = "SignalGreen", Density = 0.9},
		Inventory = {Code = "ASSET//BANK", Accent = "DiagnosticCyan", Density = 0.64},
		Store = {Code = "MARKET//LIVE", Accent = "Warning", Density = 0.72},
		Play = {Code = "MATCH//READY", Accent = "Electric", Density = 0.58},
		Settings = {Code = "SYSTEM//CFG", Accent = "DiagnosticCyan", Density = 0.46},
	},
}

return table.freeze(Config)

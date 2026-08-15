--!strict

local Config = {}

Config.DataVersion = 1
Config.ProfileVersion = 18
Config.RouteAliases = table.freeze({
	Home = "Play",
	Campaign = "Club",
	Dynasty = "Club",
	WorldCup = "Compete",
	Clubs = "Club",
})
Config.ClubTabs = table.freeze({ "Overview", "League", "Fixtures", "Development", "Scouting", "Academy", "Facilities", "Trophy Room", "History" })
Config.CompetitionOrder = table.freeze({ "continental_crown", "global_ranked", "club_cup", "global_club_finals", "global_nations_cup" })
Config.AcademyCycleSeconds = 30 * 24 * 60 * 60
Config.AcademyNames = table.freeze({
	"Ari Vale", "Bo Kestrel", "Cato Voss", "Dani Sol", "Emil Rook", "Faye Arden", "Gio Lumen", "Hale Nova",
	"Ivo March", "Jae Orin", "Kai Rune", "Lio Storm", "Mika Crest", "Nico Ash", "Oli Vega", "Pax River",
	"Rae Flint", "Sami North", "Tavi Knox", "Uma Grey", "Vero Lane", "Wren Fox", "Yuri Reed", "Zion Hart",
})
Config.AcademyNations = table.freeze({ "England", "France", "Spain", "Germany", "Italy", "Portugal", "Netherlands", "Brazil", "Argentina", "Japan", "Nigeria", "United States" })
Config.AcademyPositions = table.freeze({ "GK", "LB", "CB", "RB", "CDM", "CM", "CAM", "LW", "RW", "ST" })
Config.DevelopmentArchetypes = table.freeze({ "Anchor", "Creator", "Finisher", "Press Leader", "Progressor", "Wide Threat" })

function Config.NormalizeRoute(route: any): string
	local value = tostring(route or "Play")
	return Config.RouteAliases[value] or value
end

function Config.CreateState(): any
	return {
		Version = Config.DataVersion,
		Reputation = 0,
		ClubLevel = 1,
		CurrentSeasonKey = "",
		Qualifications = {},
		Competitions = {
			club_cup = nil,
			continental_crown = nil,
			global_club_finals = nil,
		},
		CompetitionHistory = {},
		TrophyRoom = {},
		ClubRecords = {
			Matches = 0, Wins = 0, Draws = 0, Losses = 0, GoalsFor = 0, GoalsAgainst = 0, CleanSheets = 0,
			BiggestWin = nil, BiggestLoss = nil, LongestUnbeatenRun = 0, LongestWinningRun = 0, CurrentUnbeatenRun = 0,
			CurrentWinningRun = 0, HighestDivision = 1, LeagueTitles = 0, CupTitles = 0, ContinentalTitles = 0,
			GlobalTitles = 0, NationsTitles = 0, RankedHonors = 0, MasteryHonors = 0, TopScorer = nil, TopAssister = nil, MostAppearances = nil, BestGoalkeeper = nil,
			PlayerStats = {},
		},
		Rivalry = { ClubId = "", ClubName = "", Matches = 0, Wins = 0, Draws = 0, Losses = 0, GoalsFor = 0, GoalsAgainst = 0, BiggestWin = nil, CurrentStreak = 0 },
		Academy = { CycleKey = "", IntakeId = "", GeneratedAt = 0, ExpiresAt = 0, Options = {}, SignedOptionId = "", SignReceipt = "", History = {} },
		StarterTransfer = { ChoiceId = "", GeneratedAt = 0, Options = {}, SelectedOptionId = "", GrantReceipt = "" },
		DailyFootballBoard = { DayKey = "", Items = {}, Acknowledged = {} },
		Tokens = { Continental = 0 },
		ResultLedger = {},
		RewardReceipts = {},
		PendingPresentation = {},
		Migration = { Version = 0, MigratedAt = 0, LegacyWorldCupHistoryLinked = false, LegacyAscensionLinked = false },
	}
end

return table.freeze(Config)

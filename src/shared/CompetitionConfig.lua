--!strict

local Config = {}

Config.DataVersion = 1
Config.PendingLifetime = 20 * 60
Config.HistoryLimit = 40
Config.Definitions = {
	club_league = {
		Id = "club_league", DisplayName = "CLUB LEAGUE", TeamType = "Club", Format = "League", ParticipantCount = 8,
		EntryRequirements = { ClubFoundation = true }, LeaguePhaseFixtureCount = 7, DirectQualificationRange = { 1, 2 },
		PlayoffRange = { 3, 4 }, EliminationRange = {}, KnockoutRounds = { "Promotion Playoff", "Survival Playoff" },
		RequireWinnerByStage = { promotion_playoff = true, survival_playoff = true }, ExtraTimeByStage = { promotion_playoff = true, survival_playoff = true },
		PenaltiesByStage = { promotion_playoff = true, survival_playoff = true }, MatchLengthByStage = {}, DifficultyByStage = {},
		SquadRestrictions = {}, SimulationAllowedByStage = { league = true }, PresentationTheme = "club_league",
		RewardTable = {}, TrophyId = "club_league_title", TokenCurrency = nil, AvailabilityRule = { Enabled = true },
	},
	club_cup = {
		Id = "club_cup", DisplayName = "CLUB CUP", TeamType = "Club", Format = "Knockout", ParticipantCount = 8,
		EntryRequirements = { MinimumDivisionIndex = 3 }, LeaguePhaseFixtureCount = 0, DirectQualificationRange = {}, PlayoffRange = {}, EliminationRange = {},
		KnockoutRounds = { "Quarterfinal", "Semifinal", "Final" }, RequireWinnerByStage = { quarterfinal = true, semifinal = true, final = true },
		ExtraTimeByStage = { quarterfinal = true, semifinal = true, final = true }, PenaltiesByStage = { quarterfinal = true, semifinal = true, final = true },
		MatchLengthByStage = { quarterfinal = 5, semifinal = 5, final = 6 }, DifficultyByStage = { quarterfinal = "Professional", semifinal = "World Class", final = "World Class" },
		SquadRestrictions = {}, SimulationAllowedByStage = { quarterfinal = true, semifinal = true, final = false }, PresentationTheme = "club_cup",
		RewardTable = { Match = { Coins = 900, XP = 140 }, Champion = { Coins = 4500, XP = 650, Reputation = 250, CosmeticId = "club_cup_winners_trim" } },
		TrophyId = "club_cup", TokenCurrency = nil, AvailabilityRule = { Enabled = true },
	},
	continental_crown = {
		Id = "continental_crown", DisplayName = "CONTINENTAL CROWN", TeamType = "Club", Format = "LeagueKnockout", ParticipantCount = 24,
		EntryRequirements = { Qualification = "continental_crown" }, LeaguePhaseFixtureCount = 6, DirectQualificationRange = { 1, 4 }, PlayoffRange = { 5, 12 }, EliminationRange = { 13, 24 },
		KnockoutRounds = { "Playoff", "Quarterfinal", "Semifinal", "Final" }, RequireWinnerByStage = { playoff = true, quarterfinal = true, semifinal = true, final = true },
		ExtraTimeByStage = { playoff = true, quarterfinal = true, semifinal = true, final = true }, PenaltiesByStage = { playoff = true, quarterfinal = true, semifinal = true, final = true },
		MatchLengthByStage = { league_phase = 5, playoff = 5, quarterfinal = 6, semifinal = 6, final = 6 }, DifficultyByStage = { league_phase = "World Class", playoff = "World Class", quarterfinal = "World Class", semifinal = "Ultimate", final = "Ultimate" },
		SquadRestrictions = {}, SimulationAllowedByStage = { league_phase = true, playoff = false, quarterfinal = false, semifinal = false, final = false }, PresentationTheme = "continental_night",
		RewardTable = { Match = { Coins = 1400, XP = 210, Continental = 10 }, Champion = { Coins = 9000, XP = 1400, Reputation = 650, Continental = 250, CosmeticId = "continental_crown_badge_effect", StadiumId = "continental_crown_tifo", PackId = "champion_pack" } },
		TrophyId = "continental_crown", TokenCurrency = "Continental", AvailabilityRule = { Enabled = true },
	},
	global_club_finals = {
		Id = "global_club_finals", DisplayName = "GLOBAL CLUB FINALS", TeamType = "Club", Format = "Knockout", ParticipantCount = 8,
		EntryRequirements = { Qualification = "global_club_finals" }, LeaguePhaseFixtureCount = 0, DirectQualificationRange = {}, PlayoffRange = {}, EliminationRange = {},
		KnockoutRounds = { "Quarterfinal", "Semifinal", "Final" }, RequireWinnerByStage = { quarterfinal = true, semifinal = true, final = true },
		ExtraTimeByStage = { quarterfinal = true, semifinal = true, final = true }, PenaltiesByStage = { quarterfinal = true, semifinal = true, final = true },
		MatchLengthByStage = { quarterfinal = 6, semifinal = 6, final = 6 }, DifficultyByStage = { quarterfinal = "World Class", semifinal = "Ultimate", final = "Ultimate" },
		SquadRestrictions = {}, SimulationAllowedByStage = { quarterfinal = false, semifinal = false, final = false }, PresentationTheme = "global_club_final",
		RewardTable = { Match = { Coins = 1800, XP = 260 }, Champion = { Coins = 12500, XP = 1800, Reputation = 1000, CosmeticId = "global_club_champion_badge", StadiumId = "global_club_centerpiece" } },
		TrophyId = "global_club_finals", TokenCurrency = nil, AvailabilityRule = { Enabled = true },
	},
	global_ranked = {
		Id = "global_ranked", DisplayName = "GLOBAL RANKED", TeamType = "Club", Format = "Ranked", ParticipantCount = 2,
		EntryRequirements = { CompeteUnlocked = true }, LeaguePhaseFixtureCount = 0, DirectQualificationRange = {}, PlayoffRange = {}, EliminationRange = {}, KnockoutRounds = {},
		RequireWinnerByStage = {}, ExtraTimeByStage = {}, PenaltiesByStage = {}, MatchLengthByStage = {}, DifficultyByStage = {}, SquadRestrictions = {},
		SimulationAllowedByStage = {}, PresentationTheme = "global_ranked", RewardTable = {}, TrophyId = "global_ranked_season", TokenCurrency = nil, AvailabilityRule = { Enabled = true },
	},
	global_nations_cup = {
		Id = "global_nations_cup", DisplayName = "GLOBAL NATIONS CUP", TeamType = "Nation", Format = "GroupsKnockout", ParticipantCount = 32,
		EntryRequirements = { EventActive = true }, LeaguePhaseFixtureCount = 3, DirectQualificationRange = { 1, 2 }, PlayoffRange = {}, EliminationRange = { 3, 4 },
		KnockoutRounds = { "Round of 16", "Quarterfinal", "Semifinal", "Final" }, RequireWinnerByStage = { round_of_16 = true, quarterfinal = true, semifinal = true, final = true },
		ExtraTimeByStage = { round_of_16 = true, quarterfinal = true, semifinal = true, final = true }, PenaltiesByStage = { round_of_16 = true, quarterfinal = true, semifinal = true, final = true },
		MatchLengthByStage = { group = 5, round_of_16 = 5, quarterfinal = 5, semifinal = 6, final = 6 }, DifficultyByStage = { group = "Professional", round_of_16 = "World Class", quarterfinal = "World Class", semifinal = "Ultimate", final = "Ultimate" },
		SquadRestrictions = { NationEligible = true }, SimulationAllowedByStage = { group = true, round_of_16 = true, quarterfinal = true, semifinal = true, final = true },
		PresentationTheme = "global_nations", RewardTable = {}, TrophyId = "global_nations_cup", TokenCurrency = nil,
		AvailabilityRule = { Enabled = false, StartsAt = 0, EndsAt = 0, EventName = "GLOBAL NATIONS CUP", ThemeId = "global_nations", AllowedCountries = {}, SimulationSpeedEntitlement = "world_cup_2x_speed" },
	},
}

function Config.Get(id: any): any?
	return Config.Definitions[tostring(id or "")]
end

function Config.StageKey(stage: any): string
	return string.lower(tostring(stage or "")):gsub("[^%w]+", "_"):gsub("^_+", ""):gsub("_+$", "")
end

return table.freeze(Config)

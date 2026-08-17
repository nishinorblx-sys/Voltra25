--!strict

local Catalog = {}

local FORMATS = {
	{ Id = "bulletin", Name = "Bulletin" },
	{ Id = "feature", Name = "Feature" },
	{ Id = "analysis", Name = "Analysis" },
}

local TOPICS = {
	Club = {
		{ Id = "operations", PreviewKind = "Club" }, { Id = "squad", PreviewKind = "Squad" },
		{ Id = "training", PreviewKind = "Training" }, { Id = "tactics", PreviewKind = "Tactics" },
		{ Id = "captain", PreviewKind = "Interview" }, { Id = "player_voice", PreviewKind = "Interview" },
		{ Id = "fixture", PreviewKind = "Match" }, { Id = "result", PreviewKind = "Match" },
		{ Id = "academy", PreviewKind = "Academy" }, { Id = "scouting", PreviewKind = "Scouting" },
		{ Id = "contracts", PreviewKind = "Contract" }, { Id = "finance", PreviewKind = "Finance" },
	},
	Nation = {
		{ Id = "league_result", PreviewKind = "Match" }, { Id = "league_table", PreviewKind = "Table" },
		{ Id = "title_race", PreviewKind = "Match" }, { Id = "relegation_race", PreviewKind = "Table" },
		{ Id = "player_interview", PreviewKind = "Interview" }, { Id = "manager_interview", PreviewKind = "Interview" },
		{ Id = "transaction", PreviewKind = "Transfer" }, { Id = "registration", PreviewKind = "Governance" },
		{ Id = "competition_policy", PreviewKind = "Governance" }, { Id = "fixture_policy", PreviewKind = "Governance" },
		{ Id = "refereeing", PreviewKind = "Governance" }, { Id = "broadcast", PreviewKind = "Broadcast" },
		{ Id = "youth_pathway", PreviewKind = "Academy" }, { Id = "supporter_report", PreviewKind = "Stadium" },
	},
	Global = {
		{ Id = "major_result", PreviewKind = "Match" }, { Id = "high_stakes_fixture", PreviewKind = "Match" },
		{ Id = "continental_table", PreviewKind = "Table" }, { Id = "big_transfer", PreviewKind = "Transfer" },
		{ Id = "transfer_talks", PreviewKind = "Transfer" }, { Id = "player_interview", PreviewKind = "Interview" },
		{ Id = "player_showcase", PreviewKind = "PlayerShowcase" },
		{ Id = "manager_interview", PreviewKind = "Interview" }, { Id = "trophy_winner", PreviewKind = "Trophy" },
		{ Id = "golden_boot", PreviewKind = "Award" }, { Id = "clean_sheet", PreviewKind = "Award" },
		{ Id = "tactical_trend", PreviewKind = "Tactics" }, { Id = "academy_breakthrough", PreviewKind = "Academy" },
		{ Id = "record_watch", PreviewKind = "Data" }, { Id = "derby_week", PreviewKind = "Stadium" },
		{ Id = "continental_draw", PreviewKind = "Trophy" }, { Id = "world_rankings", PreviewKind = "Data" },
	},
}

local definitions = {}
local byId = {}
for scope, topics in TOPICS do
	for _, topic in topics do
		for _, format in FORMATS do
			local id = string.lower(scope) .. "." .. topic.Id .. "." .. format.Id
			local definition = {
				Id = id,
				Scope = scope,
				Topic = topic.Id,
				Format = format.Id,
				FormatName = format.Name,
				PreviewKind = topic.PreviewKind,
			}
			table.insert(definitions, definition)
			byId[id] = definition
		end
	end
end

function Catalog.TypeId(scope: string, topic: string, day: number, salt: number?): string
	local format = FORMATS[((math.max(1, math.floor(day)) + (salt or 0) - 1) % #FORMATS) + 1]
	local id = string.lower(scope) .. "." .. topic .. "." .. format.Id
	return byId[id] and id or string.lower(scope) .. ".operations.bulletin"
end

Catalog.Definitions = definitions
Catalog.ById = byId
Catalog.Count = #definitions
Catalog.ScopeCounts = {
	Club = #TOPICS.Club * #FORMATS,
	Nation = #TOPICS.Nation * #FORMATS,
	Global = #TOPICS.Global * #FORMATS,
}

return table.freeze(Catalog)

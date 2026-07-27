--!strict

local Config = {}

Config.Definitions = table.freeze({
	{Id = "play_matches", Title = "PLAY 10 MATCHES", Stat = "Matches", Target = 10, RewardText = "XP 500"},
	{Id = "play_goals", Title = "SCORE 15 GOALS", Stat = "Goals", Target = 15, RewardText = "XP 750"},
	{Id = "play_wins", Title = "WIN 5 MATCHES", Stat = "Wins", Target = 5, RewardText = "XP 1,000"},
})

Config.WeekSeconds = 7 * 24 * 60 * 60

function Config.EmptyStats(): any
	return {Matches = 0, Wins = 0, Goals = 0}
end

function Config.Summary(stats: any?, secondsUntilReset: number?): any
	stats = type(stats) == "table" and stats or Config.EmptyStats()
	local objectives = {}
	for _, definition in Config.Definitions do
		local current = math.max(0, math.floor(tonumber(stats[definition.Stat]) or 0))
		local target = math.max(1, math.floor(tonumber(definition.Target) or 1))
		table.insert(objectives, {
			Id = definition.Id,
			Title = definition.Title,
			Progress = math.min(current, target),
			RawProgress = current,
			Target = target,
			Ratio = math.clamp(current / target, 0, 1),
			RewardText = definition.RewardText,
			Complete = current >= target,
		})
	end
	return {
		SecondsUntilReset = math.max(0, math.floor(tonumber(secondsUntilReset) or 0)),
		Objectives = objectives,
		Stats = {
			Matches = math.max(0, math.floor(tonumber(stats.Matches) or 0)),
			Wins = math.max(0, math.floor(tonumber(stats.Wins) or 0)),
			Goals = math.max(0, math.floor(tonumber(stats.Goals) or 0)),
		},
	}
end

return Config

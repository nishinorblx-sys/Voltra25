--!strict

local Calendar = {}

Calendar.Version = 2
Calendar.SeasonLength = 365
Calendar.PreseasonDays = { 7, 10, 13 }
Calendar.LeagueStartDay = 16
Calendar.LeagueInterval = 7
Calendar.WorldLeagueRounds = 18

function Calendar.SeasonIndex(day: number): number
	return math.max(1, math.floor((math.max(1, day) - 1) / Calendar.SeasonLength) + 1)
end

function Calendar.SeasonBase(dayOrSeason: number, isSeasonIndex: boolean?): number
	local season = isSeasonIndex and math.max(1, math.floor(dayOrSeason)) or Calendar.SeasonIndex(dayOrSeason)
	return (season - 1) * Calendar.SeasonLength
end

function Calendar.SeasonDay(day: number): number
	return math.max(1, day) - Calendar.SeasonBase(day)
end

function Calendar.PreseasonDay(index: number, seasonIndex: number?): number
	local value = Calendar.PreseasonDays[math.clamp(math.floor(index), 1, #Calendar.PreseasonDays)]
	return Calendar.SeasonBase(seasonIndex or 1, true) + value
end

function Calendar.LeagueDay(round: number, seasonIndex: number?): number
	return Calendar.SeasonBase(seasonIndex or 1, true) + Calendar.LeagueStartDay + (math.max(1, math.floor(round)) - 1) * Calendar.LeagueInterval
end

function Calendar.TrophyDay(seasonIndex: number?): number
	return Calendar.LeagueDay(Calendar.WorldLeagueRounds, seasonIndex) + 1
end

function Calendar.Phase(day: number): string
	local seasonDay = Calendar.SeasonDay(day)
	if seasonDay < Calendar.PreseasonDays[1] then return "Setup" end
	if seasonDay < Calendar.LeagueStartDay then return "Preseason" end
	if seasonDay <= Calendar.TrophyDay(Calendar.SeasonIndex(day)) - Calendar.SeasonBase(day) then return "League" end
	return "Offseason"
end

function Calendar.IsPreseasonDay(day: number): boolean
	local seasonDay = Calendar.SeasonDay(day)
	for _, scheduled in Calendar.PreseasonDays do if seasonDay == scheduled then return true end end
	return false
end

function Calendar.LeagueRound(day: number): number?
	local seasonDay = Calendar.SeasonDay(day)
	local offset = seasonDay - Calendar.LeagueStartDay
	if offset < 0 or offset % Calendar.LeagueInterval ~= 0 then return nil end
	local round = math.floor(offset / Calendar.LeagueInterval) + 1
	return round <= Calendar.WorldLeagueRounds and round or nil
end

return Calendar

--!strict

local Pipeline = {}

local function merge(target: any, source: any)
	if type(source) ~= "table" then return end
	for userId, reward in source do target[userId] = reward end
end

function Pipeline.AddBefore(session: any, id: string, handler: (any) -> any)
	session.ResultPipeline = type(session.ResultPipeline) == "table" and session.ResultPipeline or { Before = {}, Completed = {} }
	if session.ResultPipeline.Before[id] then return end
	if type(session.OnBeforeResult) == "function" and not session.ResultPipeline.LegacyBefore then
		session.ResultPipeline.LegacyBefore = session.OnBeforeResult
	end
	session.ResultPipeline.Before[id] = handler
	session.OnBeforeResult = function(ended: any)
		local rewards = {}
		if session.ResultPipeline.LegacyBefore then local ok, result = pcall(session.ResultPipeline.LegacyBefore, ended);if ok then merge(rewards, result) end end
		local keys = {}
		for key in session.ResultPipeline.Before do table.insert(keys, key) end
		table.sort(keys)
		for _, key in keys do local ok, result = pcall(session.ResultPipeline.Before[key], ended);if ok then merge(rewards, result) end end
		return rewards
	end
end

function Pipeline.AddCompleted(session: any, id: string, handler: (any) -> ())
	session.ResultPipeline = type(session.ResultPipeline) == "table" and session.ResultPipeline or { Before = {}, Completed = {} }
	if session.ResultPipeline.Completed[id] then return end
	if type(session.OnCompleted) == "function" and not session.ResultPipeline.LegacyCompleted then
		session.ResultPipeline.LegacyCompleted = session.OnCompleted
	end
	session.ResultPipeline.Completed[id] = handler
	session.OnCompleted = function(ended: any)
		if session.ResultPipeline.LegacyCompleted then pcall(session.ResultPipeline.LegacyCompleted, ended) end
		local keys = {}
		for key in session.ResultPipeline.Completed do table.insert(keys, key) end
		table.sort(keys)
		for _, key in keys do pcall(session.ResultPipeline.Completed[key], ended) end
	end
end

local function playerSummary(value: any): any
	return { PlayerId = value.PlayerId, CardInstanceId = value.CardInstanceId, Name = value.Name, Position = value.Position, Goals = value.Goals, Assists = value.Assists, Appearances = value.Appearances, CleanSheets = value.CleanSheets, Saves = value.Saves }
end

local function leads(candidate: any, current: any?, primary: string, secondary: string): boolean
	if not current then return true end
	local first = tonumber(candidate[primary]) or 0
	local other = tonumber(current[primary]) or 0
	if first ~= other then return first > other end
	local nextFirst = tonumber(candidate[secondary]) or 0
	local nextOther = tonumber(current[secondary]) or 0
	if nextFirst ~= nextOther then return nextFirst > nextOther end
	return tostring(candidate.Name) < tostring(current.Name)
end

function Pipeline.UpdateClubPlayerRecords(records: any, stats: any, userSide: string, cleanSheet: boolean)
	if type(records) ~= "table" or type(stats) ~= "table" or type(stats.PlayerRatings) ~= "table" then return end
	records.PlayerStats = type(records.PlayerStats) == "table" and records.PlayerStats or {}
	for _, entry in stats.PlayerRatings do
		if tostring(entry.Team or "Home") ~= userSide then continue end
		local key = tostring(entry.cardInstanceId or entry.playerId or entry.Name or "")
		if key == "" then continue end
		local career = records.PlayerStats[key]
		if type(career) ~= "table" then
			career = { PlayerId = entry.playerId, CardInstanceId = entry.cardInstanceId, Name = entry.Name, Position = entry.Position, Goals = 0, Assists = 0, Appearances = 0, CleanSheets = 0, Saves = 0 }
			records.PlayerStats[key] = career
		end
		career.Name = tostring(entry.Name or career.Name or "Unknown") career.Position = tostring(entry.Position or career.Position or "")
		career.Goals = (tonumber(career.Goals) or 0) + math.max(0, math.floor(tonumber(entry.Goals) or 0))
		career.Assists = (tonumber(career.Assists) or 0) + math.max(0, math.floor(tonumber(entry.Assists) or 0))
		career.Appearances = (tonumber(career.Appearances) or 0) + 1
		career.Saves = (tonumber(career.Saves) or 0) + math.max(0, math.floor(tonumber(entry.Saves) or 0))
		if string.upper(career.Position) == "GK" and cleanSheet then career.CleanSheets = (tonumber(career.CleanSheets) or 0) + 1 end
	end
	local scorer, assister, appearances, goalkeeper = nil, nil, nil, nil
	for _, career in records.PlayerStats do
		if leads(career, scorer, "Goals", "Assists") then scorer = career end
		if leads(career, assister, "Assists", "Goals") then assister = career end
		if leads(career, appearances, "Appearances", "Goals") then appearances = career end
		if string.upper(tostring(career.Position or "")) == "GK" and leads(career, goalkeeper, "CleanSheets", "Saves") then goalkeeper = career end
	end
	records.TopScorer = scorer and playerSummary(scorer) or nil
	records.TopAssister = assister and playerSummary(assister) or nil
	records.MostAppearances = appearances and playerSummary(appearances) or nil
	records.BestGoalkeeper = goalkeeper and playerSummary(goalkeeper) or nil
end

return Pipeline

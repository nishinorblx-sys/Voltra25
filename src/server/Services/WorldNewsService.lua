--!strict

local Service = {}

local TEMPLATES = {
	{ Category = "MAIN HEADLINE", Reporter = "MARA VOSS", Headline = "NOVA ATHLETIC SET THE EARLY PACE", Summary = "A controlled performance moved Nova Athletic into the leading group.", Kind = "MainHeadline" },
	{ Category = "TRANSFER TICKER", Reporter = "ELI TURNER", Headline = "RACING VOLT OPEN TALKS FOR A CREATIVE MIDFIELDER", Summary = "The clubs remain apart on valuation, but negotiations are active.", Kind = "TransferTicker" },
	{ Category = "INTERVIEW", Reporter = "SANA REYES", Headline = "COACH DEMANDS COURAGE IN POSSESSION", Summary = "The manager wants quicker decisions before the next major fixture.", Kind = "InterviewQuote", Quote = "We have to play forward when the moment appears." },
	{ Category = "MATCH POSTER", Reporter = "VOLTRA WORLD", Headline = "UNION AURORA VS METRO STORM", Summary = "Two unbeaten clubs meet under the lights this weekend.", Kind = "MatchPoster" },
	{ Category = "STAT GRAPHIC", Reporter = "DATA DESK", Headline = "PRESSING INTENSITY RISES ACROSS THE LEAGUE", Summary = "High turnovers have increased through the opening matchdays.", Kind = "StatGraphic" },
	{ Category = "BREAKING NEWS", Reporter = "NOAH PARK", Headline = "AURORA CAPTAIN RULED OUT", Summary = "The defender will miss the next fixture with a minor injury.", Kind = "BreakingNews" },
	{ Category = "SHORT REPORT", Reporter = "INES COSTA", Headline = "THREE CLUBS REMAIN UNBEATEN", Summary = "The title picture is already developing into a close contest.", Kind = "ShortReport" },
	{ Category = "PLAYER SPOTLIGHT", Reporter = "DANI OKORO", Headline = "KAI VEGA EMERGES AS THE LEAGUE'S CREATIVE HUB", Summary = "The midfielder leads the competition for chances created.", Kind = "PlayerSpotlight" },
	{ Category = "TABLE UPDATE", Reporter = "VOLTRA TABLE", Headline = "GOAL DIFFERENCE SEPARATES THE TOP FOUR", Summary = "Fine margins are shaping the early standings.", Kind = "TableUpdate" },
	{ Category = "ACADEMY", Reporter = "YOUTH DESK", Headline = "NORTHSTAR ACADEMY REACHES DEVELOPMENT FINAL", Summary = "Several prospects impressed scouts during the semifinal.", Kind = "AcademyStory" },
	{ Category = "CONTRACT", Reporter = "MARA VOSS", Headline = "KEY FORWARD ENTERS FINAL CONTRACT YEAR", Summary = "The player's representatives expect talks after the next fixture.", Kind = "ContractSituation" },
	{ Category = "RECORDS", Reporter = "DATA DESK", Headline = "CLEAN-SHEET RECORD COMES UNDER PRESSURE", Summary = "The current run is now within two matches of the competition record.", Kind = "Record" },
}

function Service.Generate(profile: any, day: number)
	local existing = {}
	for _, story in profile.ClubMode.WorldNews do existing[story.StableId] = true end
	for index, template in TEMPLATES do
		local cycle = math.floor((day - 1) / 7)
		local stableId = "world:" .. tostring(cycle) .. ":" .. tostring(index)
		if not existing[stableId] then
			local story = table.clone(template)
			story.StableId = stableId
			story.Timestamp = profile.ClubMode.ClubCalendar.StartTimestamp + (day - 1) * 86400
			story.ReporterPortrait = "reporter:" .. tostring(index)
			story.RelatedEntityIds = { "world_club_" .. tostring(index) }
			story.Reliability = template.Kind == "TransferTicker" and 68 or 100
			table.insert(profile.ClubMode.WorldNews, 1, story)
		end
	end
	while #profile.ClubMode.WorldNews > 40 do table.remove(profile.ClubMode.WorldNews) end
end

function Service.Public(profile: any): any
	Service.Generate(profile, profile.ClubMode.ClubCalendar.CurrentDay)
	local result = {}
	for index = 1, math.min(20, #profile.ClubMode.WorldNews) do table.insert(result, profile.ClubMode.WorldNews[index]) end
	return result
end

return Service

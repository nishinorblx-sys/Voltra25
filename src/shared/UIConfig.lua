--!strict

local UIConfig = {}

UIConfig.Navigation = {
	{ Id = "Play", Label = "PLAY", Icon = "P", Order = 1 },
	{ Id = "UltimateTeam", Label = "SQUAD", Icon = "XI", Order = 2 },
	{ Id = "Club", Label = "CLUB", Icon = "C", Order = 3 },
	{ Id = "Compete", Label = "COMPETE", Icon = "V", Order = 4 },
	{ Id = "Store", Label = "STORE", Icon = "S", Order = 5 },
}

UIConfig.Home = {
	Kicker = "CLUB DYNASTY",
	Subtitle = "Build a club, climb ten divisions, and qualify for the world stage.",
	Featured = {
		Tag = "CLUB DEVELOPMENT",
		Title = "YOUR CLUB\nYOUR LEGACY",
		Description = "Continue your league season, develop academy talent, and fill the trophy room.",
		Action = "ENTER CLUB",
		Target = "Club",
	},
}

UIConfig.Pages = {
	UltimateTeam = { Kicker = "VTR X", Title = "SQUAD", Subtitle = "Build your XI, manage club depth, and open sealed packs." },
	AILab = { Kicker = "STUDIO ONLY", Title = "AI LAB", Subtitle = "Author reusable Home and Away AI playstyles in a paused AI-vs-AI match." },
	Inventory = { Kicker = "YOUR COLLECTION", Title = "INVENTORY", Subtitle = "Packs, owned players and club items." },
	Store = { Kicker = "VOLTRA MARKET", Title = "STORE", Subtitle = "Buy coins with Robux placeholders, then spend coins on sealed player packs." },
	WorldCup = { Kicker = "LIVE EVENT", Title = "GLOBAL NATIONS CUP", Subtitle = "Represent a nation in a limited-time group and knockout event." },
	Club = { Kicker = "CLUB DYNASTY", Title = "CLUB", Subtitle = "League, academy, transfers, objectives, history, and trophies." },
	Compete = { Kicker = "GLOBAL STAGE", Title = "COMPETE", Subtitle = "Enter club cups, continental competition, global finals, Ranked, and live events." },
	Campaign = { Kicker = "CLUB DEVELOPMENT", Title = "CLUB LEAGUE", Subtitle = "Earn promotion, develop a favorite player, and build a global contender." },
	Dynasty = { Kicker = "BUILD YOUR CLUB", Title = "CLUB", Subtitle = "Grow your squad, rise through the Club League, and compete globally." },
	Play = { Kicker = "ONLINE MODE", Title = "PLAY", Subtitle = "Use your My Player build in 1v1, 2v2, 3v3, 4v4, and 5v5 lobbies." },
	MyPlayer = { Kicker = "PLAY MODE", Title = "MY PLAYER", Subtitle = "Build your Voltra footballer for online PLAY lobbies." },
	Career = { Kicker = "PLAYER STORY", Title = "MY CAREER", Subtitle = "Live as one footballer through selection, training, match days and long-term development." },
	FiveVFive = { Kicker = "ONLINE MODE", Title = "5V5", Subtitle = "Queue ten players, teleport together, and play assigned 70 OVR outfield slots with AI goalkeepers." },
	Ranked = { Kicker = "7-WIN TOURNAMENT", Title = "RANKED", Subtitle = "Enter with your current squad. Seven wins earns a Legendary Pack; three losses ends the run." },
}

UIConfig.PlayModes = {
	{ Title = "CLUB LEAGUE", Description = "Guide your club through ten deterministic divisions.", Tag = "DIVISION 10", Target = "Club" },
	{ Title = "COMPETITIONS", Description = "Earn qualification and chase continental and global trophies.", Tag = "CLUB PATH", Target = "Compete" },
}

return table.freeze(UIConfig)

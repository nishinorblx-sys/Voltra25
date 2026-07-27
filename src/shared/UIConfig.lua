--!strict

local UIConfig = {}

UIConfig.Navigation = {
	{ Id = "Play", Label = "PLAY", Icon = "P", Order = 1 },
	{ Id = "UltimateTeam", Label = "SQUAD", Icon = "XI", Order = 2 },
	{ Id = "WorldCup", Label = "WORLD CUP", Icon = "WC", Order = 3 },
	{ Id = "Dynasty", Label = "DYNASTY", Icon = "D", Order = 4 },
	{ Id = "Store", Label = "STORE", Icon = "S", Order = 5 },
}

UIConfig.Home = {
	Kicker = "VTR LITE",
	Subtitle = "Develop your club through Ascension, then take it into Ranked.",
	Featured = {
		Tag = "CLUB DEVELOPMENT",
		Title = "VOLTRA\nASCENSION",
		Description = "Earn promotion, develop a favorite player, and scout the signing your squad needs.",
		Action = "CONTINUE ASCENSION",
		Target = "Campaign",
	},
}

UIConfig.Pages = {
	UltimateTeam = { Kicker = "VTR X", Title = "SQUAD", Subtitle = "Build your XI, manage club depth, and open sealed packs." },
	AILab = { Kicker = "STUDIO ONLY", Title = "AI LAB", Subtitle = "Author reusable Home and Away AI playstyles in a paused AI-vs-AI match." },
	Inventory = { Kicker = "YOUR COLLECTION", Title = "INVENTORY", Subtitle = "Packs, owned players and club items." },
	Store = { Kicker = "VOLTRA MARKET", Title = "STORE", Subtitle = "Buy coins with Robux placeholders, then spend coins on sealed player packs." },
	WorldCup = { Kicker = "NATIONAL STAGE", Title = "WORLD CUP", Subtitle = "Pick a nation, draw groups, qualify, and chase the trophy." },
	Campaign = { Kicker = "CLUB DEVELOPMENT", Title = "VOLTRA ASCENSION", Subtitle = "Earn promotion, develop a favorite player, and build a club worth taking into Ranked." },
	Dynasty = { Kicker = "BUILD YOUR CLUB", Title = "DYNASTY", Subtitle = "Grow your squad, rise through Ascension, and compete in global Ranked." },
	Play = { Kicker = "ONLINE MODE", Title = "PLAY", Subtitle = "Use your My Player build in 1v1, 2v2, 3v3, 4v4, and 5v5 lobbies." },
	MyPlayer = { Kicker = "PLAY MODE", Title = "MY PLAYER", Subtitle = "Build your Voltra footballer for online PLAY lobbies." },
	Career = { Kicker = "PLAYER STORY", Title = "MY CAREER", Subtitle = "Live as one footballer through selection, training, match days and long-term development." },
	FiveVFive = { Kicker = "ONLINE MODE", Title = "5V5", Subtitle = "Queue ten players, teleport together, and play assigned 70 OVR outfield slots with AI goalkeepers." },
	Ranked = { Kicker = "7-WIN TOURNAMENT", Title = "RANKED", Subtitle = "Enter with your current squad. Seven wins earns a Legendary Pack; three losses ends the run." },
}

UIConfig.PlayModes = {
	{ Title = "ACADEMY CIRCUIT", Description = "Begin your deterministic club-development path.", Tag = "DIVISION 1", Target = "Campaign" },
	{ Title = "VOLTRA MASTERS", Description = "Win the summit division and unlock Mastery Contracts.", Tag = "DIVISION 6", Target = "Campaign" },
}

return table.freeze(UIConfig)

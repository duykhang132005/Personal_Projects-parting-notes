--!strict
-- Parting Notes (Roblox): the first 5 adventure stages, used as the tutorial.
-- Paths, scenery, lives, gold, delays and waves are copied from js/levels.js:
--   1 Lawn Approach, 2 Lobby Threshold, 3 Backstage Hall, 4 Elevator Bank, 5 Stage Curtain.
-- Waves use the same scaling as the web game (scaleWaves).
-- Tutorial addition: the web game first shows Jazz notes on stage 6 and Folk notes on
-- stage 9. To teach them inside the 5-stage tutorial, a few notes in the later waves of
-- stages 4 and 5 are marked Jazz or Folk. Counts and timing stay the same.

local Levels = {}

Levels.Cols = 12
Levels.Rows = 10

-- Wave entries are { type, style, count }.
local function w(gap: number, entries: { { any } })
	return { SpawnGap = gap, Entries = entries }
end

Levels.Stages = {
	{
		Id = "approach",
		Name = "Lawn Approach",
		Blurb = "Cross the grass and sidewalk toward the hall doors. Learn the choir.",
		Lives = 20,
		Gold = 130,
		BetweenDelay = 5,
		Theme = "lawn",
		PathCells = {
			{ 0, 4 }, { 1, 4 }, { 2, 4 }, { 3, 4 }, { 4, 4 }, { 5, 4 },
			{ 6, 4 }, { 7, 4 }, { 8, 4 }, { 9, 4 }, { 10, 4 }, { 11, 4 },
		},
		Scenery = { { 2, 2 }, { 8, 7 }, { 5, 1 }, { 9, 2 } },
		Waves = {
			w(1.0, { { "quarter", "normal", 5 } }),
			w(0.85, { { "eighth", "normal", 6 }, { "quarter", "normal", 3 } }),
			w(0.8, { { "quarter", "normal", 7 } }),
			w(0.85, { { "half", "normal", 1 }, { "quarter", "normal", 5 } }),
			w(0.7, { { "eighth", "normal", 8 }, { "quarter", "normal", 4 } }),
			w(0.75, { { "half", "normal", 2 }, { "eighth", "normal", 6 } }),
		},
	},
	{
		Id = "entrance",
		Name = "Lobby Threshold",
		Blurb = "Through the facade and into the lobby. Cover the corners.",
		Lives = 18,
		Gold = 115,
		BetweenDelay = 4.5,
		Theme = "lobby",
		PathCells = {
			{ 0, 2 }, { 1, 2 }, { 2, 2 }, { 3, 2 }, { 3, 3 }, { 3, 4 }, { 3, 5 }, { 3, 6 }, { 3, 7 },
			{ 4, 7 }, { 5, 7 }, { 6, 7 }, { 7, 7 }, { 8, 7 }, { 8, 6 }, { 8, 5 }, { 8, 4 }, { 8, 3 },
			{ 9, 3 }, { 10, 3 }, { 11, 3 },
		},
		Scenery = { { 1, 5 }, { 5, 3 }, { 6, 5 }, { 10, 6 }, { 2, 8 } },
		Waves = {
			w(0.945, { { "quarter", "normal", 5 } }),
			w(0.735, { { "eighth", "normal", 7 }, { "quarter", "normal", 3 } }),
			w(0.6825, { { "quarter", "normal", 7 }, { "eighth", "normal", 5 } }),
			w(0.7875, { { "half", "normal", 2 }, { "quarter", "normal", 5 } }),
			w(0.5775, { { "eighth", "normal", 10 }, { "quarter", "normal", 5 } }),
			w(0.6825, { { "half", "normal", 3 }, { "eighth", "normal", 7 } }),
			w(0.63, { { "quarter", "normal", 9 }, { "half", "normal", 3 } }),
			w(0.5775, { { "whole", "normal", 1 }, { "eighth", "normal", 7 } }),
		},
	},
	{
		Id = "hallway",
		Name = "Backstage Hall",
		Blurb = "A winding interior corridor. Altos earn their keep.",
		Lives = 16,
		Gold = 110,
		BetweenDelay = 4,
		Theme = "hall",
		PathCells = {
			{ 0, 5 }, { 1, 5 }, { 2, 5 }, { 2, 4 }, { 2, 3 }, { 3, 3 }, { 4, 3 }, { 5, 3 }, { 5, 4 }, { 5, 5 }, { 5, 6 }, { 5, 7 },
			{ 6, 7 }, { 7, 7 }, { 8, 7 }, { 8, 6 }, { 8, 5 }, { 8, 4 }, { 9, 4 }, { 10, 4 }, { 11, 4 },
		},
		Scenery = { { 1, 1 }, { 3, 6 }, { 6, 2 }, { 7, 4 }, { 10, 7 }, { 4, 8 } },
		Waves = {
			w(0.9, { { "quarter", "normal", 6 } }),
			w(0.7, { { "eighth", "normal", 8 }, { "quarter", "normal", 4 } }),
			w(0.65, { { "quarter", "normal", 8 }, { "eighth", "normal", 6 } }),
			w(0.75, { { "half", "normal", 2 }, { "quarter", "normal", 6 } }),
			w(0.55, { { "eighth", "normal", 12 }, { "quarter", "normal", 6 } }),
			w(0.65, { { "half", "normal", 3 }, { "eighth", "normal", 8 } }),
			w(0.6, { { "quarter", "normal", 10 }, { "half", "normal", 3 } }),
			w(0.55, { { "whole", "normal", 1 }, { "eighth", "normal", 8 } }),
		},
	},
	{
		Id = "elevator",
		Name = "Elevator Bank",
		Blurb = "Up through the elevator lobby. Bring Bass for the long holds.",
		Lives = 15,
		Gold = 110,
		BetweenDelay = 3.5,
		Theme = "elevator",
		PathCells = {
			{ 0, 1 }, { 1, 1 }, { 2, 1 }, { 3, 1 }, { 4, 1 }, { 4, 2 }, { 4, 3 }, { 4, 4 }, { 4, 5 }, { 4, 6 }, { 4, 7 }, { 4, 8 },
			{ 5, 8 }, { 6, 8 }, { 7, 8 }, { 7, 7 }, { 7, 6 }, { 7, 5 }, { 7, 4 }, { 7, 3 }, { 8, 3 }, { 9, 3 }, { 10, 3 }, { 11, 3 },
		},
		Scenery = { { 2, 4 }, { 2, 7 }, { 6, 2 }, { 6, 5 }, { 9, 6 }, { 10, 1 }, { 1, 8 } },
		Waves = {
			w(0.65, { { "eighth", "normal", 9 }, { "quarter", "normal", 5 } }),
			w(0.55, { { "quarter", "normal", 9 }, { "eighth", "normal", 7 } }),
			w(0.6, { { "half", "normal", 3 }, { "quarter", "normal", 7 } }),
			w(0.5, { { "eighth", "normal", 13 }, { "half", "normal", 3 } }),
			w(0.55, { { "whole", "normal", 1 }, { "quarter", "normal", 7 } }),
			w(0.5, { { "half", "normal", 4 }, { "eighth", "normal", 8 }, { "eighth", "jazz", 3 } }),
			w(0.48, { { "whole", "normal", 1 }, { "half", "normal", 3 }, { "eighth", "normal", 9 } }),
			w(0.45, { { "whole", "normal", 2 }, { "half", "folk", 2 }, { "half", "normal", 2 }, { "eighth", "normal", 11 } }),
			w(0.42, { { "eighth", "jazz", 4 }, { "eighth", "normal", 10 }, { "quarter", "normal", 9 }, { "half", "folk", 2 }, { "half", "normal", 2 } }),
		},
	},
	{
		Id = "finale",
		Name = "Stage Curtain",
		Blurb = "Down the aisle to the stage. Every voice on for the closing number.",
		Lives = 12,
		Gold = 120,
		BetweenDelay = 3,
		Theme = "stage",
		PathCells = {
			{ 0, 4 }, { 1, 4 }, { 2, 4 }, { 3, 4 }, { 3, 5 }, { 3, 6 }, { 4, 6 }, { 5, 6 }, { 6, 6 }, { 6, 5 }, { 6, 4 }, { 6, 3 },
			{ 7, 3 }, { 8, 3 }, { 9, 3 }, { 9, 4 }, { 9, 5 }, { 9, 6 }, { 9, 7 }, { 10, 7 }, { 11, 7 },
		},
		Scenery = { { 1, 1 }, { 2, 8 }, { 5, 1 }, { 8, 8 }, { 10, 1 }, { 4, 3 }, { 7, 7 }, { 1, 7 } },
		Waves = {
			w(0.65, { { "eighth", "normal", 10 }, { "quarter", "normal", 6 } }),
			w(0.55, { { "quarter", "normal", 10 }, { "eighth", "normal", 8 } }),
			w(0.6, { { "half", "normal", 3 }, { "quarter", "normal", 8 } }),
			w(0.5, { { "eighth", "normal", 10 }, { "eighth", "jazz", 4 }, { "half", "normal", 3 } }),
			w(0.55, { { "whole", "normal", 1 }, { "quarter", "normal", 8 } }),
			w(0.5, { { "half", "folk", 2 }, { "half", "normal", 2 }, { "eighth", "normal", 12 } }),
			w(0.48, { { "whole", "normal", 1 }, { "half", "normal", 3 }, { "eighth", "jazz", 4 }, { "eighth", "normal", 6 } }),
			w(0.45, { { "whole", "normal", 2 }, { "half", "folk", 2 }, { "half", "normal", 2 }, { "eighth", "normal", 12 } }),
			w(0.42, { { "eighth", "normal", 16 }, { "quarter", "jazz", 4 }, { "quarter", "normal", 6 }, { "half", "normal", 4 } }),
			w(0.4, { { "whole", "normal", 3 }, { "half", "folk", 3 }, { "half", "normal", 2 }, { "eighth", "jazz", 6 }, { "eighth", "normal", 8 } }),
		},
	},
}

-- Which singers can be bought once a stage is reached (tutorial unlocks).
-- Alto joins at stage 2, Tenor at stage 3. Andy unlocks after clearing stage 5.
Levels.SingerUnlockStage = {
	soprano = 1,
	bass = 1,
	alto = 2,
	tenor = 3,
}

-- Tutorial coach tips. Advance is an event name the client watches for, or nil for Next only.
-- Events: placed, started, speed2, selected, targeted, sold, upgraded, andy.
Levels.Tutorial = {
	[1] = {
		{ Text = "Welcome to the choir! Pick Soprano (1) or Bass (4) in the shop, then click the floor. The ring is green where a singer can stand.", Advance = "placed" },
		{ Text = "Press Start at the bottom right, or Space, to send in the first wave of notes.", Advance = "started" },
		{ Text = "During a wave, press the round button or Space again to switch between 1x and 2x speed.", Advance = "speed2" },
		{ Text = "Bass reaches the whole board with slow, heavy notes. Soprano sings faster in a smaller circle. Mix them!", Advance = nil },
	},
	[2] = {
		{ Text = "Alto joins the choir! Alto deals steady damage and earns +1 gold on every defeat, and nearby singers hit harder inside Alto's golden aura.", Advance = "placed_alto" },
		{ Text = "Click a placed singer to open its panel. The targeting buttons choose Front, Back, Closest or Highest.", Advance = "targeted" },
		{ Text = "Sell in the singer panel returns 50% of everything spent on that singer.", Advance = "sold" },
	},
	[3] = {
		{ Text = "Tenor joins the choir! Tenor's notes burst in a warm splash that hits every note nearby.", Advance = "placed_tenor" },
		{ Text = "Each singer has two upgrade paths. Buy an upgrade on either path.", Advance = "upgraded" },
		{ Text = "Crosspaths: a path can reach tier 3 only if the other path stays at 2 or less, so plan for 3/2 or 2/3.", Advance = nil },
	},
	[4] = {
		{ Text = "Jazz notes shimmer in purple and gold. Each hit on a Jazz note is capped at 10 damage, so fast or multi-hit singers like Soprano and Tenor shine.", Advance = nil },
		{ Text = "Folk notes are armored brown. Hits below 20 damage do nothing, so bring heavy hitters like Bass, or an Alto aura to boost your singers.", Advance = nil },
	},
	[5] = {
		{ Text = "Finale! Use all four voices, both upgrade paths, and what you learned about Jazz and Folk.", Advance = nil },
		{ Text = "Clear Stage Curtain to welcome Choir Andy, the conductor, into your choir.", Advance = nil },
	},
}

-- Environment palettes and scenery style per theme.
Levels.Themes = {
	lawn = {
		Floor = Color3.fromHex("#5a9a4a"), FloorAlt = Color3.fromHex("#529043"), Ground = Color3.fromHex("#3d6b3a"),
		Path = Color3.fromHex("#c9b38a"), PathEdge = Color3.fromHex("#b0aa9c"), PathMaterial = "Cobblestone",
		FloorMaterial = "Grass", Scenery = "garden", Exit = "hall",
	},
	lobby = {
		Floor = Color3.fromHex("#8b6340"), FloorAlt = Color3.fromHex("#7d5838"), Ground = Color3.fromHex("#4a3e34"),
		Path = Color3.fromHex("#a51c30"), PathEdge = Color3.fromHex("#c9a227"), PathMaterial = "Fabric",
		FloorMaterial = "WoodPlanks", Scenery = "lobby", Exit = "doors",
	},
	hall = {
		Floor = Color3.fromHex("#5a4a3e"), FloorAlt = Color3.fromHex("#524438"), Ground = Color3.fromHex("#3a2e28"),
		Path = Color3.fromHex("#6a5544"), PathEdge = Color3.fromHex("#c9a227"), PathMaterial = "Wood",
		FloorMaterial = "WoodPlanks", Scenery = "backstage", Exit = "doors",
	},
	elevator = {
		Floor = Color3.fromHex("#4a5058"), FloorAlt = Color3.fromHex("#444a52"), Ground = Color3.fromHex("#1e242c"),
		Path = Color3.fromHex("#6a727c"), PathEdge = Color3.fromHex("#b4c8dc"), PathMaterial = "Metal",
		FloorMaterial = "Marble", Scenery = "elevator", Exit = "elevator",
	},
	stage = {
		Floor = Color3.fromHex("#3a2230"), FloorAlt = Color3.fromHex("#34202c"), Ground = Color3.fromHex("#1a0c14"),
		Path = Color3.fromHex("#8b2942"), PathEdge = Color3.fromHex("#c9a227"), PathMaterial = "Fabric",
		FloorMaterial = "Carpet", Scenery = "stage", Exit = "stage",
	},
}

return Levels

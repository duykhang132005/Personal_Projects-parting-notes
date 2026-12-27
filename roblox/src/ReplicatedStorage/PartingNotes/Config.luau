--!strict
-- Parting Notes (Roblox, Checkpoint 2): shared numbers and helpers.
-- Mirrors the web game (js/towers.js, js/enemies.js, js/levels.js). Stage layouts and waves
-- live in Levels.luau; placement, crosspath and Jazz/Folk rules live in Rules.luau.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local folder = ReplicatedStorage:WaitForChild("PartingNotes")
local Levels = require(folder:WaitForChild("Levels"))
local Rules = require(folder:WaitForChild("Rules"))

local Config = {}

Config.Levels = Levels
Config.Rules = Rules

-- Background music. Leave ids empty and the game stays silent with no errors.
-- To add music: in Studio open View > Asset Manager, import the stage loop (assets/approach.mp3
-- is the Lawn Approach loop), copy its asset id, and paste it as "rbxassetid://1234567890".
-- A stage with an empty id keeps playing whatever loop is already playing.
Config.BGM_ASSET_IDS = {
	approach = "",
	entrance = "",
	hallway = "",
	elevator = "",
	finale = "",
}
Config.BGM_ASSET_ID = Config.BGM_ASSET_IDS.approach -- Checkpoint 1 name, kept for convenience
Config.BGM_VOLUME = 0.5

-- Optional Roblox clothing for the R15 singers. Leave empty to use the built-in choir look.
-- To re-skin: paste a Shirt or Pants asset id as "rbxassetid://1234567890".
-- SplashImageId: optional 2D splash art or sprite shown on Auditions roll cards.
-- Paste an image id as "rbxassetid://1234567890". Empty uses a live 3D portrait of the R15 singer.
Config.APPEARANCE = {
	soprano = { ShirtId = "", PantsId = "", SplashImageId = "" },
	alto = { ShirtId = "", PantsId = "", SplashImageId = "" },
	tenor = { ShirtId = "", PantsId = "", SplashImageId = "" },
	bass = { ShirtId = "", PantsId = "", SplashImageId = "" },
	andy = { ShirtId = "", PantsId = "", SplashImageId = "" },
	baritone = { ShirtId = "", PantsId = "", SplashImageId = "" },
	countertenor = { ShirtId = "", PantsId = "", SplashImageId = "" },
	accompanist = { ShirtId = "", PantsId = "", SplashImageId = "" },
	primadonna = { ShirtId = "", PantsId = "", SplashImageId = "" },
}

-- The web board is 12 x 10 tiles of 64 pixels. Here one tile is 4 studs.
Config.Cols = 12
Config.Rows = 10
Config.Tile = 4
local STUDS_PER_PIXEL = Config.Tile / 64

function Config.Px(pixels: number): number
	return pixels * STUDS_PER_PIXEL
end

Config.SellRefund = 0.5

-- Board heights (studs). The floor top is at y = 0.
Config.LawnTop = 0
Config.PathTop = 0.25
Config.PathWidth = 3.2
Config.SingerRadius = 1.3
Config.SceneryRadius = 1.7

Config.Board = {
	Cols = Config.Cols,
	Rows = Config.Rows,
	Tile = Config.Tile,
	PathWidth = Config.PathWidth,
	SingerRadius = Config.SingerRadius,
	SceneryRadius = Config.SceneryRadius,
}

function Config.CellToWorld(col: number, row: number): Vector3
	local x, z = Rules.CellToWorld(Config.Board, col, row)
	return Vector3.new(x, Config.LawnTop, z)
end

function Config.Bounds(): (number, number, number, number)
	local halfW = Config.Cols * Config.Tile / 2
	local halfD = Config.Rows * Config.Tile / 2
	return -halfW, halfW, -halfD, halfD
end

-- Waypoints the notes walk: from just off the board before the first path cell, through
-- every path cell center, to just past the board after the last path cell.
function Config.Waypoints(stage: any): { Vector3 }
	local cells = stage.PathCells
	local pts: { Vector3 } = {}
	for _, cell in cells do
		table.insert(pts, Config.CellToWorld(cell[1], cell[2]) + Vector3.new(0, Config.PathTop, 0))
	end
	local function extend(a: Vector3, b: Vector3): Vector3
		local d = a - b
		if d.Magnitude < 0.001 then
			d = -Vector3.xAxis
		end
		return a + d.Unit * Config.Tile * 0.9
	end
	local first = extend(pts[1], pts[2])
	local last = extend(pts[#pts], pts[#pts - 1])
	table.insert(pts, 1, first)
	table.insert(pts, last)
	return pts
end

-- Enemy notes. Mirrors TYPES in js/enemies.js (hp, speed in px/s, gold, color).
Config.Notes = {
	eighth = { Name = "Eighth", Hp = 20, Speed = Config.Px(90), Gold = 4, Color = Color3.fromHex("#e8c547"), Size = 1.25, Flag = true },
	quarter = { Name = "Quarter", Hp = 40, Speed = Config.Px(60), Gold = 6, Color = Color3.fromHex("#1a1f16"), Size = 1.4, Flag = false },
	half = { Name = "Half", Hp = 100, Speed = Config.Px(40), Gold = 12, Color = Color3.fromHex("#2f5d8c"), Size = 1.6, Flag = false },
	whole = { Name = "Whole", Hp = 200, Speed = Config.Px(28), Gold = 20, Color = Color3.fromHex("#8b2942"), Size = 1.9, Flag = false },
}

Config.Styles = {
	normal = { Name = "" },
	jazz = { Name = "Jazz", Tint = Color3.fromRGB(150, 80, 200), Sparkle = Color3.fromHex("#e8c547") },
	folk = { Name = "Folk", Tint = Color3.fromRGB(122, 84, 50) },
}

Config.LeftCosts = { 30, 65, 120 }
Config.RightCosts = { 35, 75, 135 }

-- Singers, from DEFS in js/towers.js. Ranges and speeds are converted from web pixels.
Config.Singers = {
	soprano = {
		Id = "soprano", Name = "Soprano", Cost = 55, Hotkey = "1",
		Range = Config.Px(140), FireRate = 0.7, Damage = 16,
		Color = Color3.fromHex("#a51c30"), ProjectileSpeed = Config.Px(380), DefaultTargeting = "Front",
		LeftLabel = "Breath", LeftUpgrades = { "Breath Control", "Passing Tone", "Melody" },
		RightLabel = "Tone", RightUpgrades = { "Echo", "Cascade", "Vibrato" },
		LeftText = { "+25 range. Echoes jump further.", "+30 range. Echoes jump further.", "+40 range. Echoes prefer a different kind of note." },
		RightText = { "Echo: +4 damage, hits echo to 1 nearby note.", "Cascade: +6 damage, echoes reach 2 notes.", "Vibrato: +10 damage, echoes reach 3 notes." },
		Role = "Solo lead. Fast single notes; the Tone path adds echo bounces.",
	},
	alto = {
		Id = "alto", Name = "Alto", Cost = 75, Hotkey = "2",
		Range = Config.Px(110), FireRate = 1.0, Damage = 6,
		Color = Color3.fromHex("#2f7d6d"), ProjectileSpeed = Config.Px(300), DefaultTargeting = "Front",
		AuraRange = Config.Px(200), AuraDamageBonus = 0.25, GoldPerKill = 1,
		LeftLabel = "Support", LeftUpgrades = { "Breath Support", "Blend", "Harmony" },
		RightLabel = "Edge", RightUpgrades = { "Articulate", "Pierce", "Morale Boost" },
		LeftText = { "+20 range, wider aura.", "Blend: +25 range, aura also speeds neighbors up 10%.", "Harmony: aura raises the Jazz cap and helps against Folk." },
		RightText = { "Articulate: +3 damage, +2 gold per defeat.", "Pierce: +4 damage, stronger aura.", "Morale Boost: +8 damage, strongest aura." },
		Role = "Steady chip damage, bonus gold per defeat, and a damage aura for nearby singers.",
	},
	tenor = {
		Id = "tenor", Name = "Tenor", Cost = 75, Hotkey = "3",
		Range = Config.Px(125), FireRate = 1.25, Damage = 20,
		Color = Color3.fromHex("#d08a2a"), ProjectileSpeed = Config.Px(340), DefaultTargeting = "Closest",
		Splash = Config.Px(58),
		LeftLabel = "Vowels", LeftUpgrades = { "Tall Vowels", "Open Vowels", "Project" },
		RightLabel = "Line", RightUpgrades = { "Clear Cut", "Countermelody", "Crescendo" },
		LeftText = { "+22 range.", "Open Vowels: +28 range, wider splash.", "Project: +35 range, splash slows notes." },
		RightText = { "Clear Cut: +5 damage, wider splash.", "Countermelody: +7 damage, bonus vs clusters.", "Crescendo: +12 damage, every 4th splash is amplified." },
		Role = "Area splash damage that hits every note near the target.",
	},
	bass = {
		Id = "bass", Name = "Bass", Cost = 100, Hotkey = "4",
		Range = math.huge, FireRate = 1.6, Damage = 48,
		Color = Color3.fromHex("#1a1a1e"), ProjectileSpeed = Config.Px(520), DefaultTargeting = "Highest",
		LeftLabel = "Tempo", LeftUpgrades = { "On Beat", "Precise Rhythm", "Steady Tempo" },
		RightLabel = "Weight", RightUpgrades = { "Downbeat", "Drone", "Fermata" },
		LeftText = { "Sings 20% faster.", "Sings faster again.", "Steady Tempo: faster still, shots carry to 1 more note." },
		RightText = { "Downbeat: +12 damage.", "Drone: +16 damage, hits slow notes.", "Fermata: +27 damage, stronger slow, bonus vs Whole notes." },
		Role = "Reaches the whole board. Slow, heavy shots that break Folk armor.",
	},
	andy = {
		Id = "andy", Name = "Andy", Cost = 190, Hotkey = "5",
		Range = Config.Px(250), FireRate = 2.2, Damage = 25,
		Color = Color3.fromHex("#1a1a1e"), ProjectileSpeed = Config.Px(420), DefaultTargeting = "Front",
		CueRadius = Config.Px(80), CueStunDuration = 0.6,
		LeftLabel = "Cue", LeftUpgrades = { "Cue Reach", "Wider Cue", "Full House" },
		RightLabel = "Baton", RightUpgrades = { "Baton Tap", "Downbeat", "Curtain Call" },
		LeftText = { "+20 range, wider cue.", "+25 range, wider cue.", "Full House: +30 range, widest cue." },
		RightText = { "Baton Tap: +3 damage.", "+4 damage.", "Curtain Call: +6 damage, longer cue freeze." },
		Role = "Conductor support sniper. Each cue freezes notes in place.",
	},
	baritone = {
		Id = "baritone", Name = "Baritone", Cost = 85, Hotkey = "",
		Range = Config.Px(130), FireRate = 1.35, Damage = 30,
		Color = Color3.fromRGB(110, 40, 60), ProjectileSpeed = Config.Px(400), DefaultTargeting = "Front",
		LeftLabel = "Chest", LeftUpgrades = { "Deep Chest", "Open Throat", "Resonant Hall" },
		RightLabel = "Weight", RightUpgrades = { "Heavy Step", "Grounded Tone", "Foundation" },
		LeftText = { "+20 range.", "+25 range, +4 damage.", "Resonant Hall: +30 range, hits splash nearby notes." },
		RightText = { "+8 damage, hits slow notes briefly.", "Grounded Tone: +12 damage, stronger slow.", "Foundation: +18 damage, long slow, knocks Folk notes back." },
		Role = "Sturdy mid-range anchor. Heavy hits that slow notes, and knock Folk notes back.",
	},
	countertenor = {
		Id = "countertenor", Name = "Countertenor", Cost = 115, Hotkey = "",
		Range = Config.Px(170), FireRate = 0.55, Damage = 6,
		Color = Color3.fromRGB(106, 62, 160), ProjectileSpeed = Config.Px(460), DefaultTargeting = "Front",
		Trill = 3,
		LeftLabel = "Range", LeftUpgrades = { "High Range", "Clear Air", "Bell Tone" },
		RightLabel = "Trill", RightUpgrades = { "Quick Trill", "Ornament", "Coloratura" },
		LeftText = { "+20 range.", "+25 range.", "Bell Tone: +35 range, trills carry to 1 more note." },
		RightText = { "+2 damage per trill note.", "Ornament: +2 damage, trills become 4 notes.", "Coloratura: +3 damage, trills become 5 notes." },
		Role = "Rapid-fire high-range specialist. Fast 3-note trills shred Jazz notes.",
	},
	accompanist = {
		Id = "accompanist", Name = "Accompanist", Cost = 130, Hotkey = "",
		Range = Config.Px(120), FireRate = 1.1, Damage = 8,
		Color = Color3.fromRGB(40, 150, 170), ProjectileSpeed = Config.Px(360), DefaultTargeting = "Closest",
		AuraRange = Config.Px(170), AuraFireRateBonus = 0.2,
		LeftLabel = "Tempo", LeftUpgrades = { "Steady Tempo", "Allegro", "Vivace" },
		RightLabel = "Chords", RightUpgrades = { "Full Chords", "Arpeggio", "Grand Finale" },
		LeftText = { "Tempo aura +25% fire rate, wider aura.", "Allegro: tempo aura +30% fire rate.", "Vivace: tempo aura +35% fire rate, widest aura." },
		RightText = { "+4 damage.", "Arpeggio: +5 damage, chords splash.", "Grand Finale: +8 damage, wider splash." },
		Role = "Tempo support at a miniature piano. Nearby singers fire faster.",
	},
	primadonna = {
		Id = "primadonna", Name = "Prima Donna", Cost = 180, Hotkey = "",
		Range = Config.Px(230), FireRate = 1.9, Damage = 34,
		Color = Color3.fromRGB(150, 20, 50), ProjectileSpeed = Config.Px(380), DefaultTargeting = "Highest",
		Splash = Config.Px(64),
		LeftLabel = "Presence", LeftUpgrades = { "Stage Presence", "Grand Entrance", "Star Power" },
		RightLabel = "Crescendo", RightUpgrades = { "Swelling Phrase", "Climax", "Ovations" },
		LeftText = { "+25 range.", "+30 range, wider blast.", "Star Power: +40 range, blasts slow notes." },
		RightText = { "+10 damage.", "Climax: +14 damage, blasts briefly stun notes.", "Ovations: +22 damage, wider blast, longer stun." },
		Role = "Concert hall diva. Huge range and sweeping crescendo blasts.",
	},
}

Config.ShopOrder = { "soprano", "alto", "tenor", "bass", "andy" }
Config.AllVoices = { "soprano", "alto", "tenor", "bass", "andy", "baritone", "countertenor", "accompanist", "primadonna" }

Config.TargetModes = { "Front", "Back", "Closest", "Highest" }

-- Combat stats for a singer with left (range path) and right (damage path) tiers.
-- Mirrors combatStats() in js/towers.js.
function Config.Stats(voice: string, left: number, right: number): any
	local def: any = Config.Singers[voice]
	local s: { [string]: any } = {
		Range = def.Range,
		FireRate = def.FireRate,
		Damage = def.Damage,
		Splash = def.Splash or 0,
		ChainJumps = 0,
		ChainRange = 0,
		ChainScale = 0.65,
		ChainPreferDifferent = false,
		AuraRange = def.AuraRange or 0,
		AuraDamageBonus = def.AuraDamageBonus or 0,
		AuraFireRateBonus = def.AuraFireRateBonus or 0,
		JazzCapBonus = 0,
		FolkAssist = 0,
		GoldPerKill = def.GoldPerKill or 0,
		ProjectileSpeed = def.ProjectileSpeed,
		HitSlowDuration = 0,
		HitSlowMult = 1,
		SplashSlowDuration = 0,
		SplashSlowMult = 1,
		ClusterMin = 0,
		ClusterMult = 1,
		Crescendo = false,
		HeavyBonusMult = 1,
		CueRadius = def.CueRadius or 0,
		CueStunDuration = def.CueStunDuration or 0,
		Trill = def.Trill or 1,
		KnockbackFolk = 0,
		StunDuration = 0,
	}
	local px = Config.Px

	-- Left path
	if voice == "bass" then
		if left >= 1 then s.FireRate *= 0.8 end
		if left >= 2 then s.FireRate *= 0.75 end
		if left >= 3 then
			s.FireRate *= 0.7
			s.ChainJumps = math.max(s.ChainJumps, 1)
			s.ChainRange = math.max(s.ChainRange, px(90))
			s.ChainScale = math.min(s.ChainScale, 0.55)
		end
	elseif voice == "soprano" then
		if left >= 1 then s.Range += px(25) end
		if left >= 2 then s.Range += px(30) end
		if left >= 3 then
			s.Range += px(40)
			s.ChainPreferDifferent = true
		end
	elseif voice == "alto" then
		if left >= 1 then
			s.Range += px(20)
			s.AuraRange += px(25)
		end
		if left >= 2 then
			s.Range += px(25)
			s.AuraRange += px(30)
			s.AuraFireRateBonus = 0.1
		end
		if left >= 3 then
			s.Range += px(30)
			s.AuraRange += px(35)
			s.JazzCapBonus = 3
			s.FolkAssist = 6
		end
	elseif voice == "tenor" then
		if left >= 1 then s.Range += px(22) end
		if left >= 2 then
			s.Range += px(28)
			s.Splash += px(8)
		end
		if left >= 3 then
			s.Range += px(35)
			s.Splash += px(10)
			s.SplashSlowDuration = 1.2
			s.SplashSlowMult = 0.65
		end
	elseif voice == "andy" then
		if left >= 1 then
			s.Range += px(20)
			s.CueRadius += px(8)
		end
		if left >= 2 then
			s.Range += px(25)
			s.CueRadius += px(10)
		end
		if left >= 3 then
			s.Range += px(30)
			s.CueRadius += px(14)
		end
	elseif voice == "baritone" then
		if left >= 1 then s.Range += px(20) end
		if left >= 2 then
			s.Range += px(25)
			s.Damage += 4
		end
		if left >= 3 then
			s.Range += px(30)
			s.Splash = math.max(s.Splash, px(40))
		end
	elseif voice == "countertenor" then
		if left >= 1 then s.Range += px(20) end
		if left >= 2 then s.Range += px(25) end
		if left >= 3 then
			s.Range += px(35)
			s.ChainJumps = math.max(s.ChainJumps, 1)
			s.ChainRange = math.max(s.ChainRange, px(90))
		end
	elseif voice == "accompanist" then
		if left >= 1 then
			s.AuraFireRateBonus = 0.25
			s.AuraRange += px(20)
		end
		if left >= 2 then s.AuraFireRateBonus = 0.3 end
		if left >= 3 then
			s.AuraFireRateBonus = 0.35
			s.AuraRange += px(30)
		end
	elseif voice == "primadonna" then
		if left >= 1 then s.Range += px(25) end
		if left >= 2 then
			s.Range += px(30)
			s.Splash += px(10)
		end
		if left >= 3 then
			s.Range += px(40)
			s.SplashSlowDuration = 1.0
			s.SplashSlowMult = 0.6
		end
	end

	-- Right path
	if voice == "soprano" then
		if right >= 1 then
			s.Damage += 4
			s.ChainJumps = math.max(s.ChainJumps, 1)
			s.ChainRange = math.max(s.ChainRange, px(100))
			s.ChainScale = 0.65
		end
		if right >= 2 then
			s.Damage += 6
			s.ChainJumps = math.max(s.ChainJumps, 2)
			s.ChainRange = math.max(s.ChainRange, px(110))
			s.ChainScale = 0.7
		end
		if right >= 3 then
			s.Damage += 10
			s.ChainJumps = math.max(s.ChainJumps, 3)
			s.ChainRange = math.max(s.ChainRange, px(125))
			s.ChainScale = 0.75
		end
		if right >= 1 then
			if left >= 1 then s.ChainRange += px(10) end
			if left >= 2 then s.ChainRange += px(20) end
			if left >= 3 then s.ChainRange += px(25) end
		end
	elseif voice == "alto" then
		if right >= 1 then
			s.Damage += 3
			s.GoldPerKill = 2
		end
		if right >= 2 then
			s.Damage += 4
			s.AuraDamageBonus += 0.12
		end
		if right >= 3 then
			s.Damage += 8
			s.AuraDamageBonus += 0.18
		end
	elseif voice == "tenor" then
		if right >= 1 then
			s.Damage += 5
			s.Splash += px(8)
		end
		if right >= 2 then
			s.Damage += 7
			s.Splash += px(10)
			s.ClusterMin = 3
			s.ClusterMult = 1.25
		end
		if right >= 3 then
			s.Damage += 12
			s.Splash += px(14)
			s.Crescendo = true
		end
	elseif voice == "bass" then
		if right >= 1 then s.Damage += 12 end
		if right >= 2 then
			s.Damage += 16
			s.HitSlowDuration = 0.9
			s.HitSlowMult = 0.7
		end
		if right >= 3 then
			s.Damage += 27
			s.HitSlowDuration = 1.5
			s.HitSlowMult = 0.55
			s.HeavyBonusMult = 1.35
		end
	elseif voice == "andy" then
		if right >= 1 then s.Damage += 3 end
		if right >= 2 then s.Damage += 4 end
		if right >= 3 then
			s.Damage += 6
			s.CueStunDuration += 0.12
			s.CueRadius += px(8)
		end
	elseif voice == "baritone" then
		if right >= 1 then
			s.Damage += 8
			s.HitSlowDuration = 0.6
			s.HitSlowMult = 0.75
		end
		if right >= 2 then
			s.Damage += 12
			s.HitSlowDuration = 1.0
			s.HitSlowMult = 0.65
		end
		if right >= 3 then
			s.Damage += 18
			s.HitSlowDuration = 1.4
			s.HitSlowMult = 0.55
			s.KnockbackFolk = px(30)
		end
	elseif voice == "countertenor" then
		if right >= 1 then s.Damage += 2 end
		if right >= 2 then
			s.Damage += 2
			s.Trill = 4
		end
		if right >= 3 then
			s.Damage += 3
			s.Trill = 5
		end
	elseif voice == "accompanist" then
		if right >= 1 then s.Damage += 4 end
		if right >= 2 then
			s.Damage += 5
			s.Splash = math.max(s.Splash, px(36))
		end
		if right >= 3 then
			s.Damage += 8
			s.Splash = math.max(s.Splash, px(50))
		end
	elseif voice == "primadonna" then
		if right >= 1 then s.Damage += 10 end
		if right >= 2 then
			s.Damage += 14
			s.StunDuration = 0.35
		end
		if right >= 3 then
			s.Damage += 22
			s.Splash += px(12)
			s.StunDuration = 0.6
		end
	end
	return s
end

function Config.UpgradeCost(path: string, currentTier: number): number?
	local costs = if path == "left" then Config.LeftCosts else Config.RightCosts
	return costs[currentTier + 1]
end

-- Warm concert-hall / choir palette, from css/styles.css.
Config.Palette = {
	GrassDeep = Color3.fromHex("#3d6b3a"),
	Grass = Color3.fromHex("#5a9a4a"),
	GrassAlt = Color3.fromHex("#529043"),
	Meadow = Color3.fromHex("#6aaa58"),
	Ink = Color3.fromHex("#1a1f16"),
	Cream = Color3.fromHex("#f3efe4"),
	CreamSoft = Color3.fromHex("#e8e0d0"),
	PanelEdge = Color3.fromHex("#c4b89a"),
	Accent = Color3.fromHex("#2f5d8c"),
	Crimson = Color3.fromHex("#a51c30"),
	Wine = Color3.fromHex("#8b2942"),
	WineDeep = Color3.fromHex("#5c1a2c"),
	Danger = Color3.fromHex("#b3402e"),
	Gold = Color3.fromHex("#e8c547"),
	GoldLight = Color3.fromHex("#f0d56a"),
	GoldMuted = Color3.fromHex("#c9a227"),
	Parchment = Color3.fromHex("#e4d8c0"),
	Path = Color3.fromHex("#c9b38a"),
	PathEdge = Color3.fromHex("#b0aa9c"),
	Wood = Color3.fromHex("#5c3a1e"),
	Bark = Color3.fromHex("#3d2418"),
	Leaf = Color3.fromHex("#3d6b2e"),
	LeafLight = Color3.fromHex("#9ccc7a"),
	Stone = Color3.fromHex("#8a8578"),
	StoneLight = Color3.fromHex("#b0aa9c"),
	Valid = Color3.fromHex("#6fcf5a"),
	Invalid = Color3.fromHex("#e0483a"),
	Jazz = Color3.fromRGB(150, 80, 200),
	Folk = Color3.fromRGB(122, 84, 50),
	Emerald = Color3.fromHex("#2f7d6d"),
	Amber = Color3.fromHex("#d08a2a"),
	Ice = Color3.fromRGB(150, 215, 255),
}

-- Optional custom 2D splash image (for example "rbxassetid://1234567890"). Empty uses the live 3D splash.
Config.SPLASH_IMAGE_ID = ""

return Config

--!strict
-- Parting Notes (Roblox, Checkpoint 2): shared numbers and helpers.
-- Mirrors the web game (js/towers.js, js/enemies.js, js/levels.js). Stage layouts and waves
-- live in Levels.luau; placement, crosspath and Jazz/Folk rules live in Rules.luau.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local folder = ReplicatedStorage:WaitForChild("PartingNotes")
local Levels = require(folder:WaitForChild("Levels"))
local Rules = require(folder:WaitForChild("Rules"))
local Music = require(folder:WaitForChild("Music"))

local Config = {}

Config.Levels = Levels
Config.Rules = Rules

-- Background music. Leave ids empty and the game stays silent with no errors.
-- To add music: in Studio open View > Asset Manager, import the stage loop (assets/approach.mp3
-- is the Lawn Approach loop), copy its asset id, and paste it as "rbxassetid://1234567890".
-- A stage with an empty id keeps playing whatever loop is already playing.
Config.Music = Music
Config.BGM_ASSET_IDS = {}
for key, info in Music.Tracks do
	Config.BGM_ASSET_IDS[key] = info.AssetId
end
Config.BGM_ASSET_ID = Config.BGM_ASSET_IDS.approach -- Checkpoint 1 name, kept for convenience
Config.BGM_VOLUME = 0.5
-- Menu music (Fair Harvard) sits softer in the background than stage music.
Config.MENU_BGM_VOLUME_MULT = 0.72

-- Settings: effective BGM volume = Master * Music * (menu multiplier on menu screens).
function Config.EffectiveBgmVolume(master: number, music: number, isMenu: boolean): number
	local m = math.clamp(master, 0, 1)
	local v = math.clamp(music, 0, 1)
	local menuMult = if isMenu then (Config.MENU_BGM_VOLUME_MULT or 0.72) else 1
	return m * v * menuMult
end

-- Settings: FX density by quality. FX Off disables every troop/hit effect.
Config.FX_QUALITY_SCALE = { High = 1, Medium = 0.55, Low = 0.2 }
Config.FX_FLOAT_CAP = { High = 40, Medium = 28, Low = 10 }

function Config.FxScale(fxOn: boolean, quality: string): number
	if not fxOn then
		return 0
	end
	return Config.FX_QUALITY_SCALE[quality] or 1
end

function Config.EffectiveSfxVolume(master: number, fxOn: boolean): number
	if not fxOn then
		return 0
	end
	return math.clamp(master, 0, 1) * 0.55
end

function Config.FxFloatCap(fxOn: boolean, quality: string): number
	if not fxOn then
		return 0
	end
	return Config.FX_FLOAT_CAP[quality] or 40
end

-- Remaining HP text above notes: "current/max" in whole numbers.
function Config.FormatNoteHp(hp: number, maxHp: number): string
	return tostring(math.max(0, math.ceil(hp))) .. "/" .. tostring(math.max(1, math.ceil(maxHp)))
end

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
-- Looks for the 31 added collectible characters. Fields: Skin, HairColor, HairStyle, EyeColor,
-- Outfit, Accent, HatStyle, Glasses, PropType, OutfitAccent, and SplashImageId (optional 2D art).
	mezzo = { ShirtId = "", PantsId = "", SplashImageId = "", Skin = Color3.fromRGB(236, 200, 168), HairColor = Color3.fromRGB(40, 30, 26), HairStyle = "long", EyeColor = Color3.fromRGB(38, 26, 22), Outfit = Color3.fromRGB(120, 50, 110), Accent = Color3.fromRGB(222, 180, 80), HatStyle = "", Glasses = "", PropType = "score", OutfitAccent = "stole" },
	frosh = { ShirtId = "", PantsId = "", SplashImageId = "", Skin = Color3.fromRGB(214, 170, 134), HairColor = Color3.fromRGB(200, 170, 100), HairStyle = "short", EyeColor = Color3.fromRGB(50, 120, 80), Outfit = Color3.fromRGB(60, 110, 170), Accent = Color3.fromRGB(230, 230, 225), HatStyle = "cap", Glasses = "", PropType = "", OutfitAccent = "" },
	scholar = { ShirtId = "", PantsId = "", SplashImageId = "", Skin = Color3.fromRGB(160, 110, 80), HairColor = Color3.fromRGB(180, 180, 180), HairStyle = "short", EyeColor = Color3.fromRGB(90, 90, 100), Outfit = Color3.fromRGB(30, 30, 40), Accent = Color3.fromRGB(222, 180, 80), HatStyle = "", Glasses = "round", PropType = "book", OutfitAccent = "bowtie" },
	boysoprano = { ShirtId = "", PantsId = "", SplashImageId = "", Skin = Color3.fromRGB(110, 74, 52), HairColor = Color3.fromRGB(92, 52, 30), HairStyle = "short", EyeColor = Color3.fromRGB(70, 110, 170), Outfit = Color3.fromRGB(200, 200, 210), Accent = Color3.fromRGB(230, 230, 225), HatStyle = "", Glasses = "", PropType = "book", OutfitAccent = "" },
	pageturner = { ShirtId = "", PantsId = "", SplashImageId = "", Skin = Color3.fromRGB(245, 215, 190), HairColor = Color3.fromRGB(120, 40, 30), HairStyle = "ponytail", EyeColor = Color3.fromRGB(110, 80, 40), Outfit = Color3.fromRGB(80, 80, 90), Accent = Color3.fromRGB(222, 180, 80), HatStyle = "headband", Glasses = "", PropType = "score", OutfitAccent = "" },
	librarian = { ShirtId = "", PantsId = "", SplashImageId = "", Skin = Color3.fromRGB(190, 140, 104), HairColor = Color3.fromRGB(230, 230, 225), HairStyle = "bun", EyeColor = Color3.fromRGB(38, 26, 22), Outfit = Color3.fromRGB(90, 70, 50), Accent = Color3.fromRGB(230, 230, 225), HatStyle = "", Glasses = "round", PropType = "book", OutfitAccent = "scarf" },
	balladeer = { ShirtId = "", PantsId = "", SplashImageId = "", Skin = Color3.fromRGB(236, 200, 168), HairColor = Color3.fromRGB(150, 110, 60), HairStyle = "long", EyeColor = Color3.fromRGB(50, 120, 80), Outfit = Color3.fromRGB(70, 110, 60), Accent = Color3.fromRGB(222, 180, 80), HatStyle = "flower", Glasses = "", PropType = "lute", OutfitAccent = "" },
	madrigal = { ShirtId = "", PantsId = "", SplashImageId = "", Skin = Color3.fromRGB(214, 170, 134), HairColor = Color3.fromRGB(20, 18, 18), HairStyle = "curly", EyeColor = Color3.fromRGB(90, 90, 100), Outfit = Color3.fromRGB(140, 40, 60), Accent = Color3.fromRGB(230, 230, 225), HatStyle = "beret", Glasses = "", PropType = "lute", OutfitAccent = "" },
	sectionleader = { ShirtId = "", PantsId = "", SplashImageId = "", Skin = Color3.fromRGB(160, 110, 80), HairColor = Color3.fromRGB(40, 30, 26), HairStyle = "short", EyeColor = Color3.fromRGB(70, 110, 170), Outfit = Color3.fromRGB(40, 60, 110), Accent = Color3.fromRGB(222, 180, 80), HatStyle = "", Glasses = "", PropType = "baton", OutfitAccent = "stole" },
	scat = { ShirtId = "", PantsId = "", SplashImageId = "", Skin = Color3.fromRGB(110, 74, 52), HairColor = Color3.fromRGB(200, 170, 100), HairStyle = "mohawk", EyeColor = Color3.fromRGB(110, 80, 40), Outfit = Color3.fromRGB(40, 40, 50), Accent = Color3.fromRGB(230, 230, 225), HatStyle = "", Glasses = "sun", PropType = "mic", OutfitAccent = "" },
	clarinetist = { ShirtId = "", PantsId = "", SplashImageId = "", Skin = Color3.fromRGB(245, 215, 190), HairColor = Color3.fromRGB(180, 180, 180), HairStyle = "short", EyeColor = Color3.fromRGB(38, 26, 22), Outfit = Color3.fromRGB(20, 20, 24), Accent = Color3.fromRGB(222, 180, 80), HatStyle = "", Glasses = "", PropType = "clarinet", OutfitAccent = "bowtie" },
	flutist = { ShirtId = "", PantsId = "", SplashImageId = "", Skin = Color3.fromRGB(190, 140, 104), HairColor = Color3.fromRGB(92, 52, 30), HairStyle = "ponytail", EyeColor = Color3.fromRGB(50, 120, 80), Outfit = Color3.fromRGB(150, 190, 210), Accent = Color3.fromRGB(230, 230, 225), HatStyle = "", Glasses = "", PropType = "flute", OutfitAccent = "" },
	lyrictenor = { ShirtId = "", PantsId = "", SplashImageId = "", Skin = Color3.fromRGB(236, 200, 168), HairColor = Color3.fromRGB(120, 40, 30), HairStyle = "short", EyeColor = Color3.fromRGB(90, 90, 100), Outfit = Color3.fromRGB(180, 120, 40), Accent = Color3.fromRGB(222, 180, 80), HatStyle = "", Glasses = "", PropType = "score", OutfitAccent = "bowtie" },
	beatboxer = { ShirtId = "", PantsId = "", SplashImageId = "", Skin = Color3.fromRGB(214, 170, 134), HairColor = Color3.fromRGB(230, 230, 225), HairStyle = "short", EyeColor = Color3.fromRGB(70, 110, 170), Outfit = Color3.fromRGB(50, 50, 60), Accent = Color3.fromRGB(230, 230, 225), HatStyle = "headphones", Glasses = "", PropType = "beatbox", OutfitAccent = "" },
	falsettist = { ShirtId = "", PantsId = "", SplashImageId = "", Skin = Color3.fromRGB(160, 110, 80), HairColor = Color3.fromRGB(150, 110, 60), HairStyle = "curly", EyeColor = Color3.fromRGB(110, 80, 40), Outfit = Color3.fromRGB(170, 90, 170), Accent = Color3.fromRGB(222, 180, 80), HatStyle = "", Glasses = "", PropType = "mic", OutfitAccent = "scarf" },
	gospel = { ShirtId = "", PantsId = "", SplashImageId = "", Skin = Color3.fromRGB(110, 74, 52), HairColor = Color3.fromRGB(20, 18, 18), HairStyle = "curly", EyeColor = Color3.fromRGB(38, 26, 22), Outfit = Color3.fromRGB(110, 30, 120), Accent = Color3.fromRGB(230, 230, 225), HatStyle = "", Glasses = "", PropType = "mic", OutfitAccent = "stole" },
	barbershop = { ShirtId = "", PantsId = "", SplashImageId = "", Skin = Color3.fromRGB(245, 215, 190), HairColor = Color3.fromRGB(40, 30, 26), HairStyle = "short", EyeColor = Color3.fromRGB(50, 120, 80), Outfit = Color3.fromRGB(200, 60, 70), Accent = Color3.fromRGB(222, 180, 80), HatStyle = "bow", Glasses = "", PropType = "", OutfitAccent = "bowtie" },
	cellist = { ShirtId = "", PantsId = "", SplashImageId = "", Skin = Color3.fromRGB(190, 140, 104), HairColor = Color3.fromRGB(200, 170, 100), HairStyle = "bun", EyeColor = Color3.fromRGB(90, 90, 100), Outfit = Color3.fromRGB(40, 30, 30), Accent = Color3.fromRGB(230, 230, 225), HatStyle = "", Glasses = "", PropType = "cello", OutfitAccent = "" },
	violinist = { ShirtId = "", PantsId = "", SplashImageId = "", Skin = Color3.fromRGB(236, 200, 168), HairColor = Color3.fromRGB(180, 180, 180), HairStyle = "ponytail", EyeColor = Color3.fromRGB(70, 110, 170), Outfit = Color3.fromRGB(30, 30, 36), Accent = Color3.fromRGB(222, 180, 80), HatStyle = "", Glasses = "", PropType = "violin", OutfitAccent = "" },
	trumpeter = { ShirtId = "", PantsId = "", SplashImageId = "", Skin = Color3.fromRGB(214, 170, 134), HairColor = Color3.fromRGB(92, 52, 30), HairStyle = "short", EyeColor = Color3.fromRGB(110, 80, 40), Outfit = Color3.fromRGB(170, 40, 40), Accent = Color3.fromRGB(230, 230, 225), HatStyle = "cap", Glasses = "", PropType = "trumpet", OutfitAccent = "" },
	stagemanager = { ShirtId = "", PantsId = "", SplashImageId = "", Skin = Color3.fromRGB(160, 110, 80), HairColor = Color3.fromRGB(120, 40, 30), HairStyle = "short", EyeColor = Color3.fromRGB(38, 26, 22), Outfit = Color3.fromRGB(30, 30, 30), Accent = Color3.fromRGB(222, 180, 80), HatStyle = "headphones", Glasses = "", PropType = "clipboard", OutfitAccent = "" },
	profundo = { ShirtId = "", PantsId = "", SplashImageId = "", Skin = Color3.fromRGB(110, 74, 52), HairColor = Color3.fromRGB(230, 230, 225), HairStyle = "bald", EyeColor = Color3.fromRGB(50, 120, 80), Outfit = Color3.fromRGB(20, 20, 30), Accent = Color3.fromRGB(230, 230, 225), HatStyle = "", Glasses = "", PropType = "scroll", OutfitAccent = "stole" },
	cantor = { ShirtId = "", PantsId = "", SplashImageId = "", Skin = Color3.fromRGB(245, 215, 190), HairColor = Color3.fromRGB(150, 110, 60), HairStyle = "short", EyeColor = Color3.fromRGB(90, 90, 100), Outfit = Color3.fromRGB(90, 70, 50), Accent = Color3.fromRGB(222, 180, 80), HatStyle = "hood", Glasses = "", PropType = "scroll", OutfitAccent = "" },
	organist = { ShirtId = "", PantsId = "", SplashImageId = "", Skin = Color3.fromRGB(190, 140, 104), HairColor = Color3.fromRGB(20, 18, 18), HairStyle = "short", EyeColor = Color3.fromRGB(70, 110, 170), Outfit = Color3.fromRGB(40, 36, 50), Accent = Color3.fromRGB(230, 230, 225), HatStyle = "", Glasses = "round", PropType = "organ", OutfitAccent = "" },
	harpsichordist = { ShirtId = "", PantsId = "", SplashImageId = "", Skin = Color3.fromRGB(236, 200, 168), HairColor = Color3.fromRGB(40, 30, 26), HairStyle = "curly", EyeColor = Color3.fromRGB(110, 80, 40), Outfit = Color3.fromRGB(120, 30, 40), Accent = Color3.fromRGB(222, 180, 80), HatStyle = "", Glasses = "", PropType = "harpsichord", OutfitAccent = "bowtie" },
	harpist = { ShirtId = "", PantsId = "", SplashImageId = "", Skin = Color3.fromRGB(214, 170, 134), HairColor = Color3.fromRGB(200, 170, 100), HairStyle = "long", EyeColor = Color3.fromRGB(38, 26, 22), Outfit = Color3.fromRGB(200, 170, 190), Accent = Color3.fromRGB(230, 230, 225), HatStyle = "flower", Glasses = "", PropType = "harp", OutfitAccent = "" },
	hornist = { ShirtId = "", PantsId = "", SplashImageId = "", Skin = Color3.fromRGB(160, 110, 80), HairColor = Color3.fromRGB(180, 180, 180), HairStyle = "short", EyeColor = Color3.fromRGB(50, 120, 80), Outfit = Color3.fromRGB(60, 80, 50), Accent = Color3.fromRGB(222, 180, 80), HatStyle = "", Glasses = "", PropType = "horn", OutfitAccent = "" },
	timpanist = { ShirtId = "", PantsId = "", SplashImageId = "", Skin = Color3.fromRGB(110, 74, 52), HairColor = Color3.fromRGB(92, 52, 30), HairStyle = "short", EyeColor = Color3.fromRGB(90, 90, 100), Outfit = Color3.fromRGB(80, 40, 30), Accent = Color3.fromRGB(230, 230, 225), HatStyle = "", Glasses = "", PropType = "timpani", OutfitAccent = "" },
	concertmaster = { ShirtId = "", PantsId = "", SplashImageId = "", Skin = Color3.fromRGB(245, 215, 190), HairColor = Color3.fromRGB(120, 40, 30), HairStyle = "long", EyeColor = Color3.fromRGB(70, 110, 170), Outfit = Color3.fromRGB(20, 20, 24), Accent = Color3.fromRGB(222, 180, 80), HatStyle = "", Glasses = "", PropType = "violin", OutfitAccent = "rose" },
	choirmaster = { ShirtId = "", PantsId = "", SplashImageId = "", Skin = Color3.fromRGB(190, 140, 104), HairColor = Color3.fromRGB(230, 230, 225), HairStyle = "short", EyeColor = Color3.fromRGB(110, 80, 40), Outfit = Color3.fromRGB(30, 30, 50), Accent = Color3.fromRGB(230, 230, 225), HatStyle = "", Glasses = "round", PropType = "baton", OutfitAccent = "stole" },
	grandorganist = { ShirtId = "", PantsId = "", SplashImageId = "", Skin = Color3.fromRGB(236, 200, 168), HairColor = Color3.fromRGB(150, 110, 60), HairStyle = "short", EyeColor = Color3.fromRGB(38, 26, 22), Outfit = Color3.fromRGB(60, 20, 80), Accent = Color3.fromRGB(222, 180, 80), HatStyle = "crown", Glasses = "", PropType = "organ", OutfitAccent = "stole" },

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

function Config.BoardFor(colsOrStage: any?, rowsArg: number?): any
	if typeof(colsOrStage) == "table" then
		local c = colsOrStage.Cols or Config.Cols
		local r = colsOrStage.Rows or Config.Rows
		if c == Config.Cols and r == Config.Rows then
			return Config.Board
		end
		return {
			Cols = c,
			Rows = r,
			Tile = Config.Tile,
			PathWidth = Config.PathWidth,
			SingerRadius = Config.SingerRadius,
			SceneryRadius = Config.SceneryRadius,
		}
	elseif typeof(colsOrStage) == "number" then
		local c = colsOrStage
		local r = rowsArg or Config.Rows
		if c == Config.Cols and r == Config.Rows then
			return Config.Board
		end
		return {
			Cols = c,
			Rows = r,
			Tile = Config.Tile,
			PathWidth = Config.PathWidth,
			SingerRadius = Config.SingerRadius,
			SceneryRadius = Config.SceneryRadius,
		}
	end
	return Config.Board
end

function Config.CellToWorld(col: number, row: number, colsOrStage: any?, rowsArg: number?): Vector3
	local board = Config.BoardFor(colsOrStage, rowsArg)
	local x, z = Rules.CellToWorld(board, col, row)
	return Vector3.new(x, Config.LawnTop, z)
end

function Config.WorldToCell(x: number, z: number, colsOrStage: any?, rowsArg: number?): (number, number)
	local board = Config.BoardFor(colsOrStage, rowsArg)
	local col = math.floor(x / board.Tile + (board.Cols - 1) / 2 + 0.5)
	local row = math.floor((board.Rows - 1) / 2 - z / board.Tile + 0.5)
	return col, row
end

function Config.Bounds(colsOrStage: any?, rowsArg: number?): (number, number, number, number)
	local board = Config.BoardFor(colsOrStage, rowsArg)
	local halfW = board.Cols * board.Tile / 2
	local halfD = board.Rows * board.Tile / 2
	return -halfW, halfW, -halfD, halfD
end

function Config.InBounds(x: number, z: number, colsOrStage: any?, rowsArg: number?): boolean
	local minX, maxX, minZ, maxZ = Config.Bounds(colsOrStage, rowsArg)
	return x >= minX and x <= maxX and z >= minZ and z <= maxZ
end

-- Waypoints the notes walk: from just off the board before the first path cell, through
-- every path cell center, to just past the board after the last path cell.
function Config.Waypoints(stage: any): { Vector3 }
	local cells = stage.PathCells
	local pts: { Vector3 } = {}
	for _, cell in cells do
		table.insert(pts, Config.CellToWorld(cell[1], cell[2], stage) + Vector3.new(0, Config.PathTop, 0))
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
	rest = { Name = "Rest", Hp = 85, Speed = Config.Px(46), Gold = 14, Color = Color3.fromHex("#2fa876"), Size = 1.5, Flag = false, Trait = "healer", HealInterval = 1.8, HealRadius = 6, HealFraction = 0.12 },
	divisi = { Name = "Divisi", Hp = 110, Speed = Config.Px(48), Gold = 16, Color = Color3.fromHex("#6c4cd4"), Size = 1.65, Flag = false, Trait = "splitter", SplitKind = "eighth", SplitCount = 2, SplitCountHard = 3 },
	crescendo = { Name = "Crescendo", Hp = 65, Speed = Config.Px(54), Gold = 10, Color = Color3.fromHex("#f08c24"), Size = 1.4, Flag = false, Trait = "accelerator", SpeedStart = 0.75, SpeedMax = 2.1, RampTime = 8.0 },
	ghost = { Name = "Ghost", Hp = 55, Speed = Config.Px(74), Gold = 12, Color = Color3.fromHex("#b8ecf5"), Size = 1.35, Flag = true, Trait = "stealth" },
	fermata = { Name = "Fermata", Hp = 160, Speed = Config.Px(40), Gold = 18, Color = Color3.fromHex("#d4a428"), Size = 1.7, Flag = false, Trait = "fermata", CycleTime = 4.5, PauseTime = 1.5, SurgeTime = 1.2, ShieldMult = 0.5, SurgeMult = 1.35 },
	syncopated = { Name = "Syncopated", Hp = 70, Speed = Config.Px(58), Gold = 12, Color = Color3.fromHex("#e04a8c"), Size = 1.4, Flag = true, Trait = "syncopated", DashTime = 0.45, RestTime = 0.35, DashMult = 2.2 },
	boss_symphony = { Name = "Dissonant Symphony", Hp = 1400, Speed = Config.Px(22), Gold = 150, Color = Color3.fromHex("#701222"), Size = 2.6, Flag = false, Trait = "boss", Boss = true, SilenceInterval = 7.0, SilenceRadius = 14, SilenceDuration = 1.8 },
}

Config.Styles = {
	normal = { Name = "" },
	jazz = { Name = "Jazz", Tint = Color3.fromRGB(150, 80, 200), Sparkle = Color3.fromHex("#e8c547") },
	folk = { Name = "Folk", Tint = Color3.fromRGB(122, 84, 50) },
}

Config.RarityUpgradeCosts = {
	ensemble = { Left = { 40, 100, 240 }, Right = { 45, 115, 270 } },
	soloist = { Left = { 50, 130, 310 }, Right = { 55, 150, 350 } },
	principal = { Left = { 65, 170, 410 }, Right = { 75, 195, 460 } },
	maestro = { Left = { 80, 220, 550 }, Right = { 90, 250, 620 } },
}
Config.LeftCosts = Config.RarityUpgradeCosts.ensemble.Left
Config.RightCosts = Config.RarityUpgradeCosts.ensemble.Right

-- Singers, from DEFS in js/towers.js. Ranges and speeds are converted from web pixels.
Config.Singers = {
	soprano = {
		Id = "soprano", Name = "Soprano", Cost = 55, Hotkey = "1",
		Range = Config.Px(140), FireRate = 0.7, Damage = 16,
		Color = Color3.fromHex("#a51c30"), ProjectileSpeed = Config.Px(380), DefaultTargeting = "Front",
		LeftLabel = "Breath", LeftUpgrades = { "Breath Control", "Passing Tone", "Melody" },
		RightLabel = "Tone", RightUpgrades = { "Echo", "Cascade", "Vibrato" },
		LeftText = { "+25 range. Reveals Ghost notes in range.", "+30 range. Echoes jump further.", "+40 range. Echoes prefer a different kind of note." },
		RightText = { "Echo: +4 damage, hits echo to 1 nearby note.", "Cascade: +6 damage, echoes reach 2 notes.", "Vibrato: +10 damage, echoes reach 3 notes." },
		Role = "Solo lead. Fast single notes; the Tone path adds echo bounces.",
	},
	alto = {
		Id = "alto", Name = "Alto", Cost = 75, Hotkey = "2",
		Range = Config.Px(110), FireRate = 1.0, Damage = 6,
		Color = Color3.fromHex("#2f7d6d"), ProjectileSpeed = Config.Px(300), DefaultTargeting = "Front",
		AuraRange = Config.Px(200), AuraDamageBonus = 0.25, GoldPerKill = 1,
		LeftLabel = "Support", LeftUpgrades = { "Sight-Reading", "Blend", "Harmony" },
		RightLabel = "Edge", RightUpgrades = { "Articulate", "Pierce", "Morale Boost" },
		LeftText = { "Sight-Reading: +20 range, wider aura. Reveals Ghost notes in range.", "Blend: +25 range, aura also speeds neighbors up 10%.", "Harmony: aura raises the Jazz cap and helps against Folk." },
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
		Range = Config.Px(170), FireRate = 0.55, Damage = 10,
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


-- 31 collectible characters added to reach 40. Each has an Archetype whose upgrade
-- effects are applied by the generic branch at the end of Config.Stats.
local NEW_CHARACTERS: { [string]: any } = {
	mezzo = { Id = "mezzo", Name = "Mezzo-Soprano", Cost = 60, Hotkey = "", Range = Config.Px(130), FireRate = 0.75, Damage = 13, ProjectileSpeed = Config.Px(360), DefaultTargeting = "Front", Archetype = "single", LeftLabel = "Breath", LeftUpgrades = { "Breath", "Long Line", "Soaring Phrase" }, RightLabel = "Tone", RightUpgrades = { "Clear Tone", "Full Voice", "Ringing Tone" }, LeftText = { "+20 range.", "+25 range.", "+35 range, sings 10% faster." }, RightText = { "+4 damage.", "+6 damage.", "+10 damage, hits echo to 1 nearby note." }, LeftFx = { { Range = 20 }, { Range = 25 }, { Range = 35, FireRateMult = 0.9 } }, RightFx = { { Damage = 4 }, { Damage = 6 }, { Damage = 10, ChainJumps = 1, ChainRange = 100 } } },
	frosh = { Id = "frosh", Name = "Frosh Singer", Cost = 40, Hotkey = "", Range = Config.Px(110), FireRate = 0.85, Damage = 10, ProjectileSpeed = Config.Px(360), DefaultTargeting = "Front", Archetype = "single", LeftLabel = "Breath", LeftUpgrades = { "Breath", "Long Line", "Soaring Phrase" }, RightLabel = "Tone", RightUpgrades = { "Clear Tone", "Full Voice", "Ringing Tone" }, LeftText = { "+20 range.", "+25 range.", "+35 range, sings 10% faster." }, RightText = { "+4 damage.", "+6 damage.", "+10 damage, hits echo to 1 nearby note." }, LeftFx = { { Range = 20 }, { Range = 25 }, { Range = 35, FireRateMult = 0.9 } }, RightFx = { { Damage = 4 }, { Damage = 6 }, { Damage = 10, ChainJumps = 1, ChainRange = 100 } } },
	scholar = { Id = "scholar", Name = "Choral Scholar", Cost = 50, Hotkey = "", Range = Config.Px(125), FireRate = 0.75, Damage = 12, ProjectileSpeed = Config.Px(360), DefaultTargeting = "Front", Archetype = "single", LeftLabel = "Breath", LeftUpgrades = { "Breath", "Long Line", "Soaring Phrase" }, RightLabel = "Tone", RightUpgrades = { "Clear Tone", "Full Voice", "Ringing Tone" }, LeftText = { "+20 range.", "+25 range.", "+35 range, sings 10% faster." }, RightText = { "+4 damage.", "+6 damage.", "+10 damage, hits echo to 1 nearby note." }, LeftFx = { { Range = 20 }, { Range = 25 }, { Range = 35, FireRateMult = 0.9 } }, RightFx = { { Damage = 4 }, { Damage = 6 }, { Damage = 10, ChainJumps = 1, ChainRange = 100 } } },
	boysoprano = { Id = "boysoprano", Name = "Boy Soprano", Cost = 50, Hotkey = "", Range = Config.Px(150), FireRate = 0.65, Damage = 10, ProjectileSpeed = Config.Px(360), DefaultTargeting = "Front", Archetype = "rapid", Trill = 2, LeftLabel = "Agility", LeftUpgrades = { "Quick Breath", "Light Touch", "Fleet Voice" }, RightLabel = "Runs", RightUpgrades = { "Double Note", "Fast Passage", "Brilliant Run" }, LeftText = { "+20 range.", "+25 range, sings 10% faster.", "+30 range, sings 15% faster." }, RightText = { "+1 damage per note.", "+2 damage, +1 note per burst.", "+2 damage per note." }, LeftFx = { { Range = 20 }, { Range = 25, FireRateMult = 0.9 }, { Range = 30, FireRateMult = 0.85 } }, RightFx = { { Damage = 1 }, { Damage = 2, Trill = 1 }, { Damage = 2 } } },
	pageturner = { Id = "pageturner", Name = "Page Turner", Cost = 65, Hotkey = "", Range = Config.Px(100), FireRate = 1.1, Damage = 6, ProjectileSpeed = Config.Px(360), DefaultTargeting = "Front", Archetype = "gold", GoldPerKill = 1, LeftLabel = "Focus", LeftUpgrades = { "Sharp Eyes", "Quick Hands", "Perfect Timing" }, RightLabel = "Tips", RightUpgrades = { "Tip Jar", "Encore Tips", "Full House Tips" }, LeftText = { "+20 range.", "+20 range, sings 10% faster.", "+25 range, sings 15% faster." }, RightText = { "+1 gold per defeat.", "+2 gold per defeat, +2 damage.", "+3 gold per defeat, +3 damage." }, LeftFx = { { Range = 20 }, { Range = 20, FireRateMult = 0.9 }, { Range = 25, FireRateMult = 0.85 } }, RightFx = { { GoldPerKill = 1 }, { GoldPerKill = 2, Damage = 2 }, { GoldPerKill = 3, Damage = 3 } } },
	librarian = { Id = "librarian", Name = "Music Librarian", Cost = 70, Hotkey = "", Range = Config.Px(120), FireRate = 1.15, Damage = 9, ProjectileSpeed = Config.Px(360), DefaultTargeting = "Front", Archetype = "slow", LeftLabel = "Reach", LeftUpgrades = { "Held Note", "Long Hold", "Suspended Note" }, RightLabel = "Ritardando", RightUpgrades = { "Dragging Beat", "Slow March", "Deep Ritardando" }, LeftText = { "+20 range.", "+25 range.", "+30 range, hits slow notes." }, RightText = { "Hits slow notes.", "+4 damage, stronger slow.", "+8 damage, long strong slow." }, LeftFx = { { Range = 20 }, { Range = 25 }, { Range = 30, HitSlowDuration = 0.8, HitSlowMult = 0.75 } }, RightFx = { { HitSlowDuration = 0.8, HitSlowMult = 0.7 }, { Damage = 4, HitSlowDuration = 1.2, HitSlowMult = 0.6 }, { Damage = 8, HitSlowDuration = 1.8, HitSlowMult = 0.5 } } },
	balladeer = { Id = "balladeer", Name = "Folk Balladeer", Cost = 70, Hotkey = "", Range = Config.Px(135), FireRate = 0.85, Damage = 15, ProjectileSpeed = Config.Px(360), DefaultTargeting = "Front", Archetype = "single", LeftLabel = "Breath", LeftUpgrades = { "Breath", "Long Line", "Soaring Phrase" }, RightLabel = "Tone", RightUpgrades = { "Clear Tone", "Full Voice", "Ringing Tone" }, LeftText = { "+20 range.", "+25 range.", "+35 range, sings 10% faster." }, RightText = { "+4 damage.", "+6 damage.", "+10 damage, hits echo to 1 nearby note." }, LeftFx = { { Range = 20 }, { Range = 25 }, { Range = 35, FireRateMult = 0.9 } }, RightFx = { { Damage = 4 }, { Damage = 6 }, { Damage = 10, ChainJumps = 1, ChainRange = 100 } } },
	madrigal = { Id = "madrigal", Name = "Madrigal Singer", Cost = 75, Hotkey = "", Range = Config.Px(115), FireRate = 1.2, Damage = 11, ProjectileSpeed = Config.Px(360), DefaultTargeting = "Front", Archetype = "splash", Splash = Config.Px(40), LeftLabel = "Spread", LeftUpgrades = { "Wide Sound", "Open Sound", "Hall Sound" }, RightLabel = "Power", RightUpgrades = { "Louder Chord", "Full Chord", "Thunder Chord" }, LeftText = { "+20 range.", "+25 range, wider blast.", "+30 range, wider blast." }, RightText = { "+5 damage, wider blast.", "+8 damage.", "+12 damage, blasts slow notes." }, LeftFx = { { Range = 20 }, { Range = 25, Splash = 8 }, { Range = 30, Splash = 10 } }, RightFx = { { Damage = 5, Splash = 6 }, { Damage = 8 }, { Damage = 12, SplashSlowDuration = 1.0, SplashSlowMult = 0.65 } } },
	sectionleader = { Id = "sectionleader", Name = "Section Leader", Cost = 80, Hotkey = "", Range = Config.Px(110), FireRate = 1.3, Damage = 7, ProjectileSpeed = Config.Px(360), DefaultTargeting = "Front", Archetype = "aura", AuraRange = Config.Px(150), AuraDamageBonus = 0.15, LeftLabel = "Support", LeftUpgrades = { "Warm Up", "Blend In", "Section Sound" }, RightLabel = "Lead", RightUpgrades = { "Encourage", "Inspire", "Lead the Section" }, LeftText = { "Wider aura.", "Wider aura, +15 range.", "Widest aura, aura also speeds neighbors up 10%." }, RightText = { "Stronger aura.", "+3 damage, stronger aura.", "+5 damage, strongest aura." }, LeftFx = { { AuraRange = 25 }, { AuraRange = 30, Range = 15 }, { AuraRange = 40, AuraFireRateBonus = 0.1 } }, RightFx = { { AuraDamageBonus = 0.08 }, { Damage = 3, AuraDamageBonus = 0.1 }, { Damage = 5, AuraDamageBonus = 0.12 } } },
	scat = { Id = "scat", Name = "Scat Singer", Cost = 65, Hotkey = "", Range = Config.Px(120), FireRate = 0.55, Damage = 10, ProjectileSpeed = Config.Px(360), DefaultTargeting = "Front", Archetype = "rapid", Trill = 2, LeftLabel = "Agility", LeftUpgrades = { "Quick Breath", "Light Touch", "Fleet Voice" }, RightLabel = "Runs", RightUpgrades = { "Double Note", "Fast Passage", "Brilliant Run" }, LeftText = { "+20 range.", "+25 range, sings 10% faster.", "+30 range, sings 15% faster." }, RightText = { "+1 damage per note.", "+2 damage, +1 note per burst.", "+2 damage per note." }, LeftFx = { { Range = 20 }, { Range = 25, FireRateMult = 0.9 }, { Range = 30, FireRateMult = 0.85 } }, RightFx = { { Damage = 1 }, { Damage = 2, Trill = 1 }, { Damage = 2 } } },
	clarinetist = { Id = "clarinetist", Name = "Clarinetist", Cost = 70, Hotkey = "", Range = Config.Px(130), FireRate = 0.75, Damage = 13, ProjectileSpeed = Config.Px(360), DefaultTargeting = "Front", Archetype = "single", LeftLabel = "Breath", LeftUpgrades = { "Breath", "Long Line", "Soaring Phrase" }, RightLabel = "Tone", RightUpgrades = { "Clear Tone", "Full Voice", "Ringing Tone" }, LeftText = { "+20 range.", "+25 range.", "+35 range, sings 10% faster." }, RightText = { "+4 damage.", "+6 damage.", "+10 damage, hits echo to 1 nearby note." }, LeftFx = { { Range = 20 }, { Range = 25 }, { Range = 35, FireRateMult = 0.9 } }, RightFx = { { Damage = 4 }, { Damage = 6 }, { Damage = 10, ChainJumps = 1, ChainRange = 100 } } },
	flutist = { Id = "flutist", Name = "Flute Soloist", Cost = 75, Hotkey = "", Range = Config.Px(145), FireRate = 0.6, Damage = 10, ProjectileSpeed = Config.Px(360), DefaultTargeting = "Front", Archetype = "rapid", Trill = 2, LeftLabel = "Agility", LeftUpgrades = { "Quick Breath", "Light Touch", "Fleet Voice" }, RightLabel = "Runs", RightUpgrades = { "Double Note", "Fast Passage", "Brilliant Run" }, LeftText = { "+20 range.", "+25 range, sings 10% faster.", "+30 range, sings 15% faster." }, RightText = { "+1 damage per note.", "+2 damage, +1 note per burst.", "+2 damage per note." }, LeftFx = { { Range = 20 }, { Range = 25, FireRateMult = 0.9 }, { Range = 30, FireRateMult = 0.85 } }, RightFx = { { Damage = 1 }, { Damage = 2, Trill = 1 }, { Damage = 2 } } },
	lyrictenor = { Id = "lyrictenor", Name = "Lyric Tenor", Cost = 90, Hotkey = "", Range = Config.Px(150), FireRate = 0.95, Damage = 17, ProjectileSpeed = Config.Px(360), DefaultTargeting = "Front", Archetype = "single", LeftLabel = "Breath", LeftUpgrades = { "Breath", "Long Line", "Soaring Phrase" }, RightLabel = "Tone", RightUpgrades = { "Clear Tone", "Full Voice", "Ringing Tone" }, LeftText = { "+20 range.", "+25 range.", "+35 range, sings 10% faster." }, RightText = { "+4 damage.", "+6 damage.", "+10 damage, hits echo to 1 nearby note." }, LeftFx = { { Range = 20 }, { Range = 25 }, { Range = 35, FireRateMult = 0.9 } }, RightFx = { { Damage = 4 }, { Damage = 6 }, { Damage = 10, ChainJumps = 1, ChainRange = 100 } } },
	beatboxer = { Id = "beatboxer", Name = "Beatboxer", Cost = 95, Hotkey = "", Range = Config.Px(105), FireRate = 0.6, Damage = 10, ProjectileSpeed = Config.Px(360), DefaultTargeting = "Front", Archetype = "rapid", Trill = 2, LeftLabel = "Agility", LeftUpgrades = { "Quick Breath", "Light Touch", "Fleet Voice" }, RightLabel = "Runs", RightUpgrades = { "Double Note", "Fast Passage", "Brilliant Run" }, LeftText = { "+20 range.", "+25 range, sings 10% faster.", "+30 range, sings 15% faster." }, RightText = { "+2 damage per note.", "+2 damage, +1 note per burst.", "+3 damage, +1 note per burst." }, LeftFx = { { Range = 20 }, { Range = 25, FireRateMult = 0.9 }, { Range = 30, FireRateMult = 0.85 } }, RightFx = { { Damage = 2 }, { Damage = 2, Trill = 1 }, { Damage = 3, Trill = 1 } } },
	falsettist = { Id = "falsettist", Name = "Falsettist", Cost = 100, Hotkey = "", Range = Config.Px(165), FireRate = 0.85, Damage = 10, ProjectileSpeed = Config.Px(360), DefaultTargeting = "Front", Archetype = "rapid", Trill = 3, LeftLabel = "Agility", LeftUpgrades = { "Quick Breath", "Light Touch", "Fleet Voice" }, RightLabel = "Runs", RightUpgrades = { "Double Note", "Fast Passage", "Brilliant Run" }, LeftText = { "+20 range.", "+25 range, sings 10% faster.", "+30 range, sings 15% faster." }, RightText = { "+2 damage per note.", "+2 damage, +1 note per burst.", "+3 damage, +1 note per burst." }, LeftFx = { { Range = 20 }, { Range = 25, FireRateMult = 0.9 }, { Range = 30, FireRateMult = 0.85 } }, RightFx = { { Damage = 2 }, { Damage = 2, Trill = 1 }, { Damage = 3, Trill = 1 } } },
	gospel = { Id = "gospel", Name = "Gospel Belter", Cost = 105, Hotkey = "", Range = Config.Px(120), FireRate = 1.45, Damage = 17, ProjectileSpeed = Config.Px(360), DefaultTargeting = "Front", Archetype = "splash", Splash = Config.Px(55), LeftLabel = "Spread", LeftUpgrades = { "Wide Sound", "Open Sound", "Hall Sound" }, RightLabel = "Power", RightUpgrades = { "Louder Chord", "Full Chord", "Thunder Chord" }, LeftText = { "+20 range.", "+25 range, wider blast.", "+30 range, wider blast." }, RightText = { "+5 damage, wider blast.", "+8 damage.", "+12 damage, blasts slow notes." }, LeftFx = { { Range = 20 }, { Range = 25, Splash = 8 }, { Range = 30, Splash = 10 } }, RightFx = { { Damage = 5, Splash = 6 }, { Damage = 8 }, { Damage = 12, SplashSlowDuration = 1.0, SplashSlowMult = 0.65 } } },
	barbershop = { Id = "barbershop", Name = "Barbershop Lead", Cost = 95, Hotkey = "", Range = Config.Px(125), FireRate = 1.05, Damage = 13, ProjectileSpeed = Config.Px(360), DefaultTargeting = "Front", Archetype = "chain", LeftLabel = "Tone", LeftUpgrades = { "Bright Tone", "Carrying Tone", "Ringing Chord" }, RightLabel = "Harmony", RightUpgrades = { "Harmony Echo", "Chord Echo", "Full Chord Echo" }, LeftText = { "+20 range.", "+25 range.", "+30 range, echoes jump further." }, RightText = { "+3 damage, hits echo to 1 nearby note.", "+4 damage, echoes reach 2 notes.", "+6 damage, echoes reach 3 notes." }, LeftFx = { { Range = 20 }, { Range = 25 }, { Range = 30 } }, RightFx = { { Damage = 3, ChainJumps = 1, ChainRange = 100 }, { Damage = 4, ChainJumps = 2, ChainRange = 110 }, { Damage = 6, ChainJumps = 3, ChainRange = 125 } } },
	cellist = { Id = "cellist", Name = "Concert Cellist", Cost = 110, Hotkey = "", Range = Config.Px(160), FireRate = 1.55, Damage = 26, ProjectileSpeed = Config.Px(360), DefaultTargeting = "Highest", Archetype = "heavy", LeftLabel = "Tempo", LeftUpgrades = { "Steady Beat", "Strong Beat", "Driving Beat" }, RightLabel = "Weight", RightUpgrades = { "Heavy Blow", "Crushing Blow", "Armor Breaker" }, LeftText = { "Sings 15% faster.", "Sings 15% faster again.", "Faster still, shots carry to 1 more note." }, RightText = { "+10 damage.", "+14 damage, hits slow notes.", "+20 damage, stronger slow, knocks Folk notes back." }, LeftFx = { { FireRateMult = 0.85 }, { FireRateMult = 0.85 }, { FireRateMult = 0.85, ChainJumps = 1, ChainRange = 90 } }, RightFx = { { Damage = 10 }, { Damage = 14, HitSlowDuration = 0.9, HitSlowMult = 0.7 }, { Damage = 20, HitSlowDuration = 1.3, HitSlowMult = 0.55, KnockbackFolk = 30 } } },
	violinist = { Id = "violinist", Name = "First Violinist", Cost = 100, Hotkey = "", Range = Config.Px(150), FireRate = 0.65, Damage = 10, ProjectileSpeed = Config.Px(360), DefaultTargeting = "Front", Archetype = "rapid", Trill = 2, LeftLabel = "Agility", LeftUpgrades = { "Quick Breath", "Light Touch", "Fleet Voice" }, RightLabel = "Runs", RightUpgrades = { "Double Note", "Fast Passage", "Brilliant Run" }, LeftText = { "+20 range.", "+25 range, sings 10% faster.", "+30 range, sings 15% faster." }, RightText = { "+2 damage per note.", "+2 damage, +1 note per burst.", "+3 damage, +1 note per burst." }, LeftFx = { { Range = 20 }, { Range = 25, FireRateMult = 0.9 }, { Range = 30, FireRateMult = 0.85 } }, RightFx = { { Damage = 2 }, { Damage = 2, Trill = 1 }, { Damage = 3, Trill = 1 } } },
	trumpeter = { Id = "trumpeter", Name = "Brass Trumpeter", Cost = 110, Hotkey = "", Range = math.huge, FireRate = 1.9, Damage = 32, ProjectileSpeed = Config.Px(420), DefaultTargeting = "Highest", Archetype = "heavy", LeftLabel = "Tempo", LeftUpgrades = { "Steady Beat", "Strong Beat", "Driving Beat" }, RightLabel = "Weight", RightUpgrades = { "Heavy Blow", "Crushing Blow", "Armor Breaker" }, LeftText = { "Sings 15% faster.", "Sings 15% faster again.", "Faster still, shots carry to 1 more note." }, RightText = { "+10 damage.", "+14 damage, hits slow notes.", "+20 damage, stronger slow, knocks Folk notes back." }, LeftFx = { { FireRateMult = 0.85 }, { FireRateMult = 0.85 }, { FireRateMult = 0.85, ChainJumps = 1, ChainRange = 90 } }, RightFx = { { Damage = 10 }, { Damage = 14, HitSlowDuration = 0.9, HitSlowMult = 0.7 }, { Damage = 20, HitSlowDuration = 1.3, HitSlowMult = 0.55, KnockbackFolk = 30 } } },
	stagemanager = { Id = "stagemanager", Name = "Stage Manager", Cost = 90, Hotkey = "", Range = Config.Px(115), FireRate = 1.25, Damage = 6, ProjectileSpeed = Config.Px(360), DefaultTargeting = "Front", Archetype = "tempo", AuraRange = Config.Px(150), AuraFireRateBonus = 0.12, LeftLabel = "Cues", LeftUpgrades = { "Cue Lights", "Quick Change", "Show Time" }, RightLabel = "Calls", RightUpgrades = { "Stage Cue", "Blackout Hit", "Final Cue" }, LeftText = { "Tempo aura +20% fire rate, wider aura.", "Tempo aura stronger.", "Tempo aura strongest, widest aura." }, RightText = { "+3 damage.", "+4 damage, hits slow notes.", "+6 damage, stronger slow." }, LeftFx = { { AuraFireRateBonus = 0.08, AuraRange = 20 }, { AuraFireRateBonus = 0.08 }, { AuraFireRateBonus = 0.1, AuraRange = 30 } }, RightFx = { { Damage = 3 }, { Damage = 4, HitSlowDuration = 0.6, HitSlowMult = 0.75 }, { Damage = 6, HitSlowDuration = 1.0, HitSlowMult = 0.65 } } },
	profundo = { Id = "profundo", Name = "Basso Profundo", Cost = 140, Hotkey = "", Range = math.huge, FireRate = 2.1, Damage = 48, ProjectileSpeed = Config.Px(420), DefaultTargeting = "Highest", Archetype = "heavy", LeftLabel = "Tempo", LeftUpgrades = { "Steady Beat", "Strong Beat", "Driving Beat" }, RightLabel = "Weight", RightUpgrades = { "Heavy Blow", "Crushing Blow", "Armor Breaker" }, LeftText = { "Sings 15% faster.", "Sings 15% faster again.", "Faster still, shots carry to 1 more note." }, RightText = { "+10 damage.", "+14 damage, hits slow notes.", "+20 damage, stronger slow, knocks Folk notes back." }, LeftFx = { { FireRateMult = 0.85 }, { FireRateMult = 0.85 }, { FireRateMult = 0.85, ChainJumps = 1, ChainRange = 90 } }, RightFx = { { Damage = 10 }, { Damage = 14, HitSlowDuration = 0.9, HitSlowMult = 0.7 }, { Damage = 20, HitSlowDuration = 1.3, HitSlowMult = 0.55, KnockbackFolk = 30 } } },
	cantor = { Id = "cantor", Name = "Gregorian Cantor", Cost = 130, Hotkey = "", Range = Config.Px(140), FireRate = 1.65, Damage = 16, ProjectileSpeed = Config.Px(360), DefaultTargeting = "Front", Archetype = "slow", LeftLabel = "Reach", LeftUpgrades = { "Held Note", "Long Hold", "Suspended Note" }, RightLabel = "Ritardando", RightUpgrades = { "Dragging Beat", "Slow March", "Deep Ritardando" }, LeftText = { "+20 range.", "+25 range.", "+30 range, hits slow notes." }, RightText = { "Hits slow notes.", "+4 damage, stronger slow.", "+8 damage, long strong slow." }, LeftFx = { { Range = 20 }, { Range = 25 }, { Range = 30, HitSlowDuration = 0.8, HitSlowMult = 0.75 } }, RightFx = { { HitSlowDuration = 0.8, HitSlowMult = 0.7 }, { Damage = 4, HitSlowDuration = 1.2, HitSlowMult = 0.6 }, { Damage = 8, HitSlowDuration = 1.8, HitSlowMult = 0.5 } } },
	organist = { Id = "organist", Name = "Choir Organist", Cost = 145, Hotkey = "", Range = Config.Px(150), FireRate = 1.35, Damage = 14, ProjectileSpeed = Config.Px(360), DefaultTargeting = "Front", Archetype = "splash", Splash = Config.Px(60), LeftLabel = "Spread", LeftUpgrades = { "Wide Sound", "Open Sound", "Hall Sound" }, RightLabel = "Power", RightUpgrades = { "Louder Chord", "Full Chord", "Thunder Chord" }, LeftText = { "+20 range.", "+25 range, wider blast.", "+30 range, wider blast." }, RightText = { "+5 damage, wider blast.", "+8 damage.", "+12 damage, blasts slow notes." }, LeftFx = { { Range = 20 }, { Range = 25, Splash = 8 }, { Range = 30, Splash = 10 } }, RightFx = { { Damage = 5, Splash = 6 }, { Damage = 8 }, { Damage = 12, SplashSlowDuration = 1.0, SplashSlowMult = 0.65 } } },
	harpsichordist = { Id = "harpsichordist", Name = "Harpsichordist", Cost = 135, Hotkey = "", Range = Config.Px(140), FireRate = 0.9, Damage = 10, ProjectileSpeed = Config.Px(360), DefaultTargeting = "Front", Archetype = "rapid", Trill = 3, LeftLabel = "Agility", LeftUpgrades = { "Quick Breath", "Light Touch", "Fleet Voice" }, RightLabel = "Runs", RightUpgrades = { "Double Note", "Fast Passage", "Brilliant Run" }, LeftText = { "+20 range.", "+25 range, sings 10% faster.", "+30 range, sings 15% faster." }, RightText = { "+2 damage per note.", "+2 damage, +1 note per burst.", "+3 damage, +1 note per burst." }, LeftFx = { { Range = 20 }, { Range = 25, FireRateMult = 0.9 }, { Range = 30, FireRateMult = 0.85 } }, RightFx = { { Damage = 2 }, { Damage = 2, Trill = 1 }, { Damage = 3, Trill = 1 } } },
	harpist = { Id = "harpist", Name = "Concert Harpist", Cost = 135, Hotkey = "", Range = Config.Px(155), FireRate = 0.95, Damage = 11, ProjectileSpeed = Config.Px(360), DefaultTargeting = "Front", Archetype = "chain", LeftLabel = "Tone", LeftUpgrades = { "Bright Tone", "Carrying Tone", "Ringing Chord" }, RightLabel = "Harmony", RightUpgrades = { "Harmony Echo", "Chord Echo", "Full Chord Echo" }, LeftText = { "+20 range.", "+25 range.", "+30 range, echoes jump further." }, RightText = { "+3 damage, hits echo to 1 nearby note.", "+4 damage, echoes reach 2 notes.", "+6 damage, echoes reach 3 notes." }, LeftFx = { { Range = 20 }, { Range = 25 }, { Range = 30 } }, RightFx = { { Damage = 3, ChainJumps = 1, ChainRange = 100 }, { Damage = 4, ChainJumps = 2, ChainRange = 110 }, { Damage = 6, ChainJumps = 3, ChainRange = 125 } } },
	hornist = { Id = "hornist", Name = "French Hornist", Cost = 140, Hotkey = "", Range = Config.Px(170), FireRate = 1.7, Damage = 28, ProjectileSpeed = Config.Px(360), DefaultTargeting = "Highest", Archetype = "heavy", LeftLabel = "Tempo", LeftUpgrades = { "Steady Beat", "Strong Beat", "Driving Beat" }, RightLabel = "Weight", RightUpgrades = { "Heavy Blow", "Crushing Blow", "Armor Breaker" }, LeftText = { "Sings 15% faster.", "Sings 15% faster again.", "Faster still, shots carry to 1 more note." }, RightText = { "+10 damage.", "+14 damage, hits slow notes.", "+20 damage, stronger slow, knocks Folk notes back." }, LeftFx = { { FireRateMult = 0.85 }, { FireRateMult = 0.85 }, { FireRateMult = 0.85, ChainJumps = 1, ChainRange = 90 } }, RightFx = { { Damage = 10 }, { Damage = 14, HitSlowDuration = 0.9, HitSlowMult = 0.7 }, { Damage = 20, HitSlowDuration = 1.3, HitSlowMult = 0.55, KnockbackFolk = 30 } } },
	timpanist = { Id = "timpanist", Name = "Timpanist", Cost = 150, Hotkey = "", Range = Config.Px(130), FireRate = 1.85, Damage = 18, ProjectileSpeed = Config.Px(360), DefaultTargeting = "Front", Archetype = "splash", Splash = Config.Px(75), LeftLabel = "Spread", LeftUpgrades = { "Wide Sound", "Open Sound", "Hall Sound" }, RightLabel = "Power", RightUpgrades = { "Louder Chord", "Full Chord", "Thunder Chord" }, LeftText = { "+20 range.", "+25 range, wider blast.", "+30 range, wider blast." }, RightText = { "+5 damage, wider blast.", "+8 damage.", "+12 damage, blasts slow notes." }, LeftFx = { { Range = 20 }, { Range = 25, Splash = 8 }, { Range = 30, Splash = 10 } }, RightFx = { { Damage = 5, Splash = 6 }, { Damage = 8 }, { Damage = 12, SplashSlowDuration = 1.0, SplashSlowMult = 0.65 } } },
	concertmaster = { Id = "concertmaster", Name = "Concertmaster", Cost = 200, Hotkey = "", Range = Config.Px(190), FireRate = 0.9, Damage = 10, ProjectileSpeed = Config.Px(360), DefaultTargeting = "Front", Archetype = "rapid", Trill = 3, LeftLabel = "Agility", LeftUpgrades = { "Quick Breath", "Light Touch", "Fleet Voice" }, RightLabel = "Runs", RightUpgrades = { "Double Note", "Fast Passage", "Brilliant Run" }, LeftText = { "+20 range.", "+25 range, sings 10% faster.", "+30 range, sings 15% faster." }, RightText = { "+2 damage per note.", "+2 damage, +1 note per burst.", "+3 damage, +1 note per burst." }, LeftFx = { { Range = 20 }, { Range = 25, FireRateMult = 0.9 }, { Range = 30, FireRateMult = 0.85 } }, RightFx = { { Damage = 2 }, { Damage = 2, Trill = 1 }, { Damage = 3, Trill = 1 } } },
	choirmaster = { Id = "choirmaster", Name = "Choirmaster", Cost = 210, Hotkey = "", Range = Config.Px(160), FireRate = 1.55, Damage = 10, ProjectileSpeed = Config.Px(360), DefaultTargeting = "Front", Archetype = "aura", AuraRange = Config.Px(220), AuraDamageBonus = 0.3, LeftLabel = "Support", LeftUpgrades = { "Warm Up", "Blend In", "Section Sound" }, RightLabel = "Lead", RightUpgrades = { "Encourage", "Inspire", "Lead the Section" }, LeftText = { "Wider aura.", "Wider aura, +15 range.", "Widest aura, aura also speeds neighbors up 10%." }, RightText = { "Stronger aura.", "+3 damage, stronger aura.", "+5 damage, strongest aura." }, LeftFx = { { AuraRange = 25 }, { AuraRange = 30, Range = 15 }, { AuraRange = 40, AuraFireRateBonus = 0.1 } }, RightFx = { { AuraDamageBonus = 0.08 }, { Damage = 3, AuraDamageBonus = 0.1 }, { Damage = 5, AuraDamageBonus = 0.12 } } },
	grandorganist = { Id = "grandorganist", Name = "Grand Organist", Cost = 220, Hotkey = "", Range = math.huge, FireRate = 2.0, Damage = 28, ProjectileSpeed = Config.Px(420), DefaultTargeting = "Front", Archetype = "splash", Splash = Config.Px(70), LeftLabel = "Spread", LeftUpgrades = { "Wide Sound", "Open Sound", "Hall Sound" }, RightLabel = "Power", RightUpgrades = { "Louder Chord", "Full Chord", "Thunder Chord" }, LeftText = { "+20 range.", "+25 range, wider blast.", "+30 range, wider blast." }, RightText = { "+5 damage, wider blast.", "+8 damage.", "+12 damage, blasts slow notes." }, LeftFx = { { Range = 20 }, { Range = 25, Splash = 8 }, { Range = 30, Splash = 10 } }, RightFx = { { Damage = 5, Splash = 6 }, { Damage = 8 }, { Damage = 12, SplashSlowDuration = 1.0, SplashSlowMult = 0.65 } } },
}
for id, def in NEW_CHARACTERS do
	local look = Config.APPEARANCE[id]
	def.Color = if look and look.Outfit then look.Outfit else Color3.fromRGB(120, 60, 80)
	Config.Singers[id] = def
end

Config.ShopOrder = { "soprano", "alto", "tenor", "bass", "andy" }
Config.AllVoices = { "soprano", "alto", "tenor", "bass", "andy", "baritone", "countertenor", "accompanist", "primadonna", "mezzo", "frosh", "scholar", "boysoprano", "pageturner", "librarian", "balladeer", "madrigal", "sectionleader", "scat", "clarinetist", "flutist", "lyrictenor", "beatboxer", "falsettist", "gospel", "barbershop", "cellist", "violinist", "trumpeter", "stagemanager", "profundo", "cantor", "organist", "harpsichordist", "harpist", "hornist", "timpanist", "concertmaster", "choirmaster", "grandorganist" }

Config.TargetModes = { "Front", "Back", "Closest", "Highest" }


-- Applies one tier of generic upgrade effects (used by the 31 added characters).
local function applyFx(s: { [string]: any }, fx: { [string]: any }?)
	if not fx then
		return
	end
	local px = Config.Px
	if fx.Range then s.Range += px(fx.Range) end
	if fx.Damage then s.Damage += fx.Damage end
	if fx.FireRateMult then s.FireRate *= fx.FireRateMult end
	if fx.Splash then s.Splash = math.max(s.Splash, 0) + px(fx.Splash) end
	if fx.Trill then s.Trill += fx.Trill end
	if fx.ChainJumps then
		s.ChainJumps = math.max(s.ChainJumps, fx.ChainJumps)
		s.ChainRange = math.max(s.ChainRange, px(fx.ChainRange or 100))
	end
	if fx.AuraRange then s.AuraRange += px(fx.AuraRange) end
	if fx.AuraDamageBonus then s.AuraDamageBonus += fx.AuraDamageBonus end
	if fx.AuraFireRateBonus then s.AuraFireRateBonus += fx.AuraFireRateBonus end
	if fx.GoldPerKill then s.GoldPerKill += fx.GoldPerKill end
	if fx.HitSlowDuration then
		s.HitSlowDuration = math.max(s.HitSlowDuration, fx.HitSlowDuration)
		s.HitSlowMult = math.min(s.HitSlowMult, fx.HitSlowMult or 1)
	end
	if fx.SplashSlowDuration then
		s.SplashSlowDuration = math.max(s.SplashSlowDuration, fx.SplashSlowDuration)
		s.SplashSlowMult = math.min(s.SplashSlowMult, fx.SplashSlowMult or 1)
	end
	if fx.KnockbackFolk then s.KnockbackFolk = math.max(s.KnockbackFolk, px(fx.KnockbackFolk)) end
	if fx.StunDuration then s.StunDuration = math.max(s.StunDuration, fx.StunDuration) end
end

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
		RevealGhost = false,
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

	-- Added characters: apply each bought tier's effects from their LeftFx / RightFx tables.
	if def.LeftFx or def.RightFx then
		for tier = 1, left do
			applyFx(s, def.LeftFx and def.LeftFx[tier])
		end
		for tier = 1, right do
			applyFx(s, def.RightFx and def.RightFx[tier])
		end
	end
	-- Starter Ghost-reveal upgrades: Soprano Breath Control and Alto Sight-Reading (left path tier 1).
	if (voice == "soprano" or voice == "alto") and left >= 1 then
		s.RevealGhost = true
	end
	return s
end

function Config.UpgradeCostsFor(rarity: string?): { Left: { number }, Right: { number } }
	local key = if rarity and Config.RarityUpgradeCosts[rarity] then rarity else "ensemble"
	return Config.RarityUpgradeCosts[key]
end

function Config.UpgradeCost(path: string, currentTier: number, rarity: string?): number?
	local tableFor = Config.UpgradeCostsFor(rarity)
	local costs = if path == "left" then tableFor.Left else tableFor.Right
	return costs[currentTier + 1]
end

-- Difficulty modes. CostMult scales placement and upgrade costs (rounded to 5).
-- WaveDelta adds or removes waves; MinWaves keeps Easy from dropping below 4.
Config.Difficulties = {
	{ Id = "easy", Name = "Easy", HpMult = 0.85, CostMult = 0.90, WaveDelta = -2, MinWaves = 4, SpeedMult = 0.95, TicketBonus = 0 },
	{ Id = "normal", Name = "Normal", HpMult = 1.0, CostMult = 1.0, WaveDelta = 0, MinWaves = 4, SpeedMult = 1.0, TicketBonus = 0 },
	{ Id = "hard", Name = "Hard", HpMult = 1.45, CostMult = 1.30, WaveDelta = 4, MinWaves = 4, SpeedMult = 1.08, TicketBonus = 50 },
	{ Id = "maestro", Name = "Maestro", HpMult = 1.90, CostMult = 1.55, WaveDelta = 8, MinWaves = 4, SpeedMult = 1.15, TicketBonus = 150 },
}
Config.DefaultDifficulty = "normal"

-- Map difficulty tiers for story campaigns (stack underneath Run Difficulty).
Config.MapTiers = {
	easy = { Id = "easy", Name = "Easy", HpMult = 1.0, SpeedMult = 1.0, StartGold = 165, Lives = 20, ClearTicketBonus = 100, Color = Color3.fromRGB(58, 152, 86) },
	medium = { Id = "medium", Name = "Medium", HpMult = 1.25, SpeedMult = 1.06, StartGold = 155, Lives = 18, ClearTicketBonus = 125, Color = Color3.fromRGB(206, 146, 38) },
	hard = { Id = "hard", Name = "Hard", HpMult = 1.55, SpeedMult = 1.12, StartGold = 150, Lives = 15, ClearTicketBonus = 150, Color = Color3.fromRGB(186, 56, 58) },
	insane = { Id = "insane", Name = "Insane", HpMult = 2.0, SpeedMult = 1.20, StartGold = 145, Lives = 12, ClearTicketBonus = 225, Color = Color3.fromRGB(134, 48, 176) },
}

-- Match-clear Audition Ticket rewards indexed by [mapTier][runDifficulty].
Config.MatchTicketTable = {
	easy = { easy = 75, normal = 100, hard = 125, maestro = 150 },
	medium = { easy = 100, normal = 125, hard = 150, maestro = 185 },
	hard = { easy = 125, normal = 150, hard = 185, maestro = 225 },
	insane = { easy = 175, normal = 225, hard = 275, maestro = 325 },
}

-- One-time gift of Audition Tickets the first time the final tutorial stage (Stage 5) is cleared.
Config.TUTORIAL_CLEAR_TICKET_GIFT = 450

function Config.MatchTicketReward(mapTierId: any, difficultyId: any): number
	local tierKey = if typeof(mapTierId) == "string" and Config.MatchTicketTable[mapTierId] then mapTierId else "easy"
	local diffKey = Config.Difficulty(difficultyId).Id
	local row = Config.MatchTicketTable[tierKey]
	return row[diffKey] or row.normal or 100
end

function Config.MapTier(id: any): any
	if typeof(id) == "string" and Config.MapTiers[id] then
		return Config.MapTiers[id]
	end
	return nil
end

function Config.Difficulty(id: any): any
	for _, d in Config.Difficulties do
		if d.Id == id then
			return d
		end
	end
	return Config.Difficulties[2]
end

function Config.ScaledCost(base: number, difficultyId: any, discountMult: number?): number
	local mult = Config.Difficulty(difficultyId).CostMult * (discountMult or 1)
	return math.max(5, math.floor(base * mult / 5 + 0.5) * 5)
end

-- Active BTD6-style cooldown abilities unlocked while a matching singer is placed.
Config.Abilities = {
	{ Id = "cutoff", Name = "Cutoff!", Cooldown = 30, Voices = { "andy", "choirmaster" }, FreezeDuration = 2.5, FireRateBoost = 0.30, BoostDuration = 4.0, Color = Color3.fromRGB(138, 212, 232), Summary = "Freeze all notes 2.5s; +30% fire rate for 4s." },
	{ Id = "high_c", Name = "High C Shatter", Cooldown = 35, Voices = { "primadonna" }, Damage = 140, Color = Color3.fromRGB(240, 213, 106), Summary = "Break Fermata shields; 140 true damage to all notes." },
	{ Id = "toccata", Name = "Toccata", Cooldown = 32, Voices = { "grandorganist", "organist" }, ZoneCount = 3, Duration = 5.0, PulseInterval = 0.5, PulseDamage = 26, Radius = 5.5, Color = Color3.fromRGB(190, 96, 235), Summary = "3 organ chord zones pulse AoE damage for 5s." },
}

function Config.Ability(id: any): any
	for _, ab in Config.Abilities do
		if ab.Id == id then
			return ab
		end
	end
	return nil
end

-- Distinct character passives and synergies.
Config.SightReadingRadius = 10
Config.SightReadingDiscount = 0.90
Config.Passives = {
	-- Existing 9 passives (kept intact; Choirmaster also grants a Maestro choir-wide speed conduct).
	barbershop = { Id = "quartet", Name = "Quartet Synergy", Text = "+10% attack speed per unique nearby singer (max +40%)." },
	madrigal = { Id = "quartet", Name = "Quartet Synergy", Text = "+10% attack speed per unique nearby singer (max +40%)." },
	beatboxer = { Id = "tempo_lock", Name = "Tempo Lock", Text = "Every 4th hit knocks target back 1.2 studs along the path." },
	librarian = { Id = "sight_reading", Name = "Sight-Reading", Text = "Reveals Ghost notes in range; nearby upgrades cost 10% less." },
	pageturner = { Id = "sight_reading", Name = "Sight-Reading", Text = "Reveals Ghost notes in range; nearby upgrades cost 10% less." },
	stagemanager = { Id = "sight_reading", Name = "Sight-Reading", Text = "Reveals Ghost notes in range; nearby upgrades cost 10% less." },
	choirmaster = { Id = "reveal", Name = "Sight-Reading", Text = "Reveals Ghost notes in range and conducts nearby singers within 10 studs (+15% attack speed)." },
	timpanist = { Id = "drumroll", Name = "Drumroll", Text = "+12% attack speed per consecutive shot on the same note (max +60%)." },
	cellist = { Id = "drumroll", Name = "Drumroll", Text = "+12% attack speed per consecutive shot on the same note (max +60%)." },
	-- 13 signature specialties.
	mezzo = { Id = "legato", Name = "Legato", Text = "Consecutive hits on the same note build up to 3 stacks (+15% chain reach each; 2+ stacks grant 1 chain jump)." },
	scholar = { Id = "analysis", Name = "Analysis", Text = "Every 2nd consecutive hit exposes the note for 3.5s (+15% damage from all singers)." },
	boysoprano = { Id = "descant", Name = "Descant", Text = "Trill shots fan out to prioritize different nearby notes in range when available." },
	balladeer = { Id = "storytelling", Name = "Storytelling", Text = "Marks hit notes for 4s; hits on a marked note apply a 15% slow for 1.5s." },
	clarinetist = { Id = "register_break", Name = "Register Break", Text = "Every 3rd attack pierces to hit 1 additional nearby note for 75% damage." },
	flutist = { Id = "flutter_tongue", Name = "Flutter Tongue", Text = "Every 5th attack immediately fires a rapid bonus note for 75% damage." },
	scat = { Id = "improvisation", Name = "Improvisation", Text = "Alternates every 4 shots between +20% range and +20% attack speed." },
	gospel = { Id = "call_and_response", Name = "Call and Response", Text = "When 3 or more notes are in splash range of the target, splash radius widens by +35%." },
	violinist = { Id = "tremolo", Name = "Tremolo", Text = "Sustained attacks ramp attack speed by +10% per shot (up to +60%, resets after 2.5s idle)." },
	harpist = { Id = "glissando", Name = "Glissando", Text = "Chain bounces prioritize notes not hit in the last 2s and deal +20% bonus damage on fresh targets." },
	cantor = { Id = "chant", Name = "Chant", Text = "Consecutive hits on a slowed note extend its slow by +0.7s (max 4.5s) and deal +20% damage." },
	hornist = { Id = "muted_horn", Name = "Muted Horn", Text = "Every 3rd attack deals +25% damage and slows the target by 30% for 2.0s." },
	grandorganist = { Id = "pedal_point", Name = "Pedal Point", Text = "Every 3rd attack spawns a 3.5s resonant organ zone (50% damage every 0.7s, max 1 active)." },
	-- 9 remaining collectibles.
	frosh = { Id = "freshman_hustle", Name = "Freshman Hustle", Text = "Budget opener: earns +1 bonus gold on every defeat it lands." },
	sectionleader = { Id = "cue_the_section", Name = "Cue the Section", Text = "Nearby Ensemble-rarity singers within 8 studs attack 10% faster." },
	lyrictenor = { Id = "bel_canto", Name = "Bel Canto", Text = "Deals +25% bonus damage to notes above 75% HP." },
	falsettist = { Id = "head_voice", Name = "Head Voice", Text = "Deals +50% bonus damage to Fermata shields and Folk notes." },
	trumpeter = { Id = "fanfare", Name = "Fanfare", Text = "Deals +35% bonus damage to Boss and heavy notes (120+ max HP)." },
	profundo = { Id = "sub_bass", Name = "Sub-Bass", Text = "Deals +35% damage to Boss and heavy notes and pushes hit notes back 0.9 studs (1.4s cooldown)." },
	organist = { Id = "diapason", Name = "Diapason", Text = "Splash hits deal +25% bonus damage to slowed notes; unlocks Toccata." },
	harpsichordist = { Id = "baroque_ornament", Name = "Baroque Ornament", Text = "Every 4th attack is an ornamental flourish dealing 1.8x damage." },
	concertmaster = { Id = "virtuoso_lead", Name = "Virtuoso Lead", Text = "Nearby singers within 10 studs attack 15% faster; every 4th attack deals 1.75x damage." },
}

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

-- Audition Ticket bundles sold for Robux through Developer Products.
-- ProductId is 0 until the product exists: create each Developer Product on
-- Creator Hub (Creations > Parting Notes > Monetization > Developer Products),
-- then paste its numeric ID into ProductId below. While ProductId is 0 the shop
-- shows Coming soon and the server ignores purchase requests.
Config.TicketProducts = {
	{ Id = "tickets_small", Name = "Pocket of Tickets", Tickets = 150, Robux = 49, ProductId = 3754777379 },
	{ Id = "tickets_medium", Name = "Satchel of Tickets", Tickets = 500, Robux = 149, ProductId = 3754777785 },
	{ Id = "tickets_large", Name = "Trunk of Tickets", Tickets = 1200, Robux = 299, ProductId = 3754778424 },
	{ Id = "tickets_mega", Name = "Grand Audition Chest", Tickets = 3000, Robux = 599, ProductId = 3754780534 },
}

Config.TICKETS_NOT_LINKED = "Robux packs are not linked to Developer Product IDs yet. Set ProductId in Config.luau after creating them in Creator Hub."

-- Badge IDs: Creator Hub > Creations > Parting Notes > Engagement > Badges.
-- Paste each numeric badge ID below. A value of 0 disables that badge.
Config.Badges = {
	TutorialComplete = { Id = 735926942782285, Name = "Tutorial Complete", Description = "Complete all 5 Tutorial stages." },
	CarolActI = { Id = 2120495476456090, Name = "A Christmas Carol: Act I", Description = "Complete every movement in Christmas Carol Act I." },
	CarolActII = { Id = 2447381681079037, Name = "A Christmas Carol: Act II", Description = "Complete every movement in Christmas Carol Act II." },
	ChoristerLevel3 = { Id = 3843793315590260, Name = "Level 3 Chorister", Description = "Raise any chorister to level 3 or higher." },
	ChoristerLevel5 = { Id = 4208792876257189, Name = "Level 5 Chorister", Description = "Raise any chorister to the maximum level, 5." },
	AllOriginalChoristers = { Id = 0, Name = "Full Original Choir", Description = "Own all 40 original choristers." },
}

-- Fixed list of the original 40 choristers for AllOriginalChoristers.
Config.OriginalChoristers = {
	"soprano", "alto", "tenor", "bass", "baritone",
	"countertenor", "accompanist", "andy", "primadonna", "mezzo",
	"frosh", "scholar", "boysoprano", "pageturner", "librarian",
	"balladeer", "madrigal", "sectionleader", "scat", "clarinetist",
	"flutist", "lyrictenor", "beatboxer", "falsettist", "gospel",
	"barbershop", "cellist", "violinist", "trumpeter", "stagemanager",
	"profundo", "cantor", "organist", "harpsichordist", "harpist",
	"hornist", "timpanist", "concertmaster", "choirmaster", "grandorganist",
}

function Config.IsValidRobloxId(id: any): boolean
	return typeof(id) == "number" and id > 0 and id < math.huge and id == math.floor(id)
end

function Config.TicketPackById(packId: string): any
	for _, pack in Config.TicketProducts do
		if pack.Id == packId then
			return pack
		end
	end
	return nil
end

function Config.TicketPackByProductId(productId: any): any
	if not Config.IsValidRobloxId(productId) then
		return nil
	end
	for _, pack in Config.TicketProducts do
		if pack.ProductId == productId then
			return pack
		end
	end
	return nil
end

-- Enemy Dictionary: Trait and Weakness/Counter for every enemy note, both note styles, and the boss.
-- Order is the display order in the Dictionary modal.
Config.EnemyDictionary = {
	{ Id = "eighth", Kind = "note", Trait = "Fast and light. Arrives in big groups.", Weakness = "Any singer. Tenor splash and Soprano echoes clear crowds fast." },
	{ Id = "quarter", Kind = "note", Trait = "Balanced speed and health. The backbone of most waves.", Weakness = "Any singer. Alto's aura adds 25% damage for neighbors." },
	{ Id = "half", Kind = "note", Trait = "Slow but sturdy, with solid health.", Weakness = "Bass heavy shots, or focus several singers on it." },
	{ Id = "whole", Kind = "note", Trait = "Very slow and very tough.", Weakness = "Bass, whose Fermata upgrade adds a bonus vs Whole notes." },
	{ Id = "ghost", Kind = "note", Trait = "Hidden and fast. Cannot be targeted until revealed.", Weakness = "Alto Sight-Reading (left path tier 1, the signature Ghost counter) or Soprano Breath Control (left path tier 1), or Sight-Reading singers: Music Librarian, Page Turner, Stage Manager, Choirmaster." },
	{ Id = "fermata", Kind = "note", Trait = "Pauses on a hold, taking half damage, then surges ahead faster.", Weakness = "Hit it while it moves. Slow effects and Bass heavy shots help." },
	{ Id = "rest", Kind = "note", Trait = "Heals nearby notes every 1.8 seconds.", Weakness = "Defeat it first. High single-target damage like Bass or Tenor." },
	{ Id = "divisi", Kind = "note", Trait = "Splits into 2 Eighth notes when defeated (3 on Hard and up).", Weakness = "Tenor splash or Soprano echoes to catch the split notes." },
	{ Id = "crescendo", Kind = "note", Trait = "Starts slow and speeds up the longer it lives, up to 2.1x.", Weakness = "Slow effects and early damage before it ramps up." },
	{ Id = "syncopated", Kind = "note", Trait = "Dashes at 2.2x speed, then pauses, over and over.", Weakness = "Slow effects, and singers with long range or whole-board Bass." },
	{ Id = "style_jazz", Kind = "style", Name = "Jazz Style", Color = Color3.fromRGB(150, 80, 200), Trait = "Jazz notes resist damage unless enough different singers hit them.", Weakness = "Mix voices. Alto's Harmony upgrade raises the Jazz cap." },
	{ Id = "style_folk", Kind = "style", Name = "Folk Style", Color = Color3.fromRGB(122, 84, 50), Trait = "Folk notes wear armor that softens weaker hits.", Weakness = "Bass heavy shots break Folk armor. Alto's Harmony helps too." },
	{ Id = "boss_symphony", Kind = "boss", Trait = "Boss. Huge health, and periodically silences nearby singers so they stop singing and revealing.", Weakness = "Spread singers out so one silence cannot stop them all. Stack upgraded damage." },
}

Config.GHOST_TUTORIAL_TEXT = "Ghost notes are hidden and cannot be targeted until revealed. Upgrade Alto with Sight-Reading (Support path, tier 1), or Soprano with Breath Control (Breath path, tier 1), to reveal Ghosts in range. Sight-Reading singers (Music Librarian, Page Turner, Stage Manager, Choirmaster) also reveal them."

-- Choir Andy companion dialogue for the tutorial stages (playtest 1 to 5). Edit lines freely.
Config.TutorialDialogue = {
	Speaker = "Choir Andy",
	Badge = "Choir Companion",
	HomeWelcome = {
		"Welcome to Parting Notes! I am Choir Andy, your rehearsal companion.",
		"Click the glowing center stage podium, Play Story, to start the 5-stage Tutorial first. Auditions, Roster, Dictionary, Guide, and A Christmas Carol unlock as soon as you finish Stage 5.",
		"Clearing all 5 tutorial stages also earns you a +450 Audition Tickets gift so you can roll your first singers!",
	},
	Stages = {
		[1] = {
			"Welcome to the choir! I am Andy, and I will guide you through your first concert.",
			"Audio starts muted. If you would like music and sound effects, open Settings and choose Unmute All. This is optional.",
			"See the glowing blue Spawn Beacon? That is where the notes come in. Follow the track to the crimson Home Base Gate. That is what we defend!",
			"Pick a singer from the shop, place them beside the track, then press Start to begin the round.",
		},
		[2] = {
			"Nice work! Click a placed singer to open its panel and upgrade it along the Left or Right path.",
			"Between rounds, press the round button or Space to switch to 2x speed and keep the music moving.",
		},
		[3] = {
			"The notes are getting tougher now: Rests heal, and Divisi split when defeated.",
			"Open the Enemy Dictionary on the Home bar anytime to check every note's traits and weaknesses.",
		},
		[4] = {
			"Careful! Ghost notes are hidden and cannot be targeted until someone reveals them.",
			"Upgrade Alto with Sight-Reading (Support path, tier 1), or Soprano with Breath Control (Breath path, tier 1), to reveal Ghosts in range.",
			"Sight-Reading singers from Auditions (Music Librarian, Page Turner, Stage Manager, Choirmaster) also reveal Ghost notes.",
		},
		[5] = {
			"The Finale! Bring every voice, both upgrade paths, and all you learned about Jazz, Folk, and Ghosts.",
			"Clear Stage Curtain and I will join your choir. A special gift of Audition Tickets is waiting too!",
		},
	},
	VictoryGift = {
		"Bravo! Tutorial Complete! Here is your gift: +450 Audition Tickets.",
		"Head to Auditions to roll the gacha and welcome new singers to your choir!",
	},
}

return Config

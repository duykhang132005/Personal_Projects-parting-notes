-- Parting Notes (Roblox, Checkpoint 2): authoritative server.
-- Loads one of the first 5 stages, builds its 3D environment at runtime, and runs waves,
-- notes (including Jazz and Folk), all 5 singers with both upgrade paths, auras, splash,
-- slows, cues, gold, lives, selling, stage progression and the Choir Andy unlock.
-- The client only draws the HUD and sends requests; every rule is checked here.

local Players = game:GetService("Players")
local MarketplaceService = game:GetService("MarketplaceService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Lighting = game:GetService("Lighting")
local Workspace = game:GetService("Workspace")

local pnFolder = ReplicatedStorage:WaitForChild("PartingNotes")
local Config = require(pnFolder:WaitForChild("Config"))
local Levels = require(pnFolder:WaitForChild("Levels"))
local Rules = require(pnFolder:WaitForChild("Rules"))
local SingerModels = require(pnFolder:WaitForChild("SingerModels"))
local NoteModels = require(pnFolder:WaitForChild("NoteModels"))
local Cosmetics = require(pnFolder:WaitForChild("Cosmetics"))
local Gacha = require(pnFolder:WaitForChild("Gacha"))
local P = Config.Palette

Players.CharacterAutoLoads = false

--------------------------------------------------------------------------------
-- Small builders
--------------------------------------------------------------------------------

local function part(props: { [string]: any }, parent: Instance?): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Material = Enum.Material.SmoothPlastic
	for key, value in props do
		(p :: any)[key] = value
	end
	p.Parent = parent
	return p
end

local function uprightCylinder(props: { [string]: any }, parent: Instance?): Part
	local height = props.Height or 1
	local diameter = props.Diameter or 1
	props.Height = nil
	props.Diameter = nil
	props.Shape = Enum.PartType.Cylinder
	props.Size = Vector3.new(height, diameter, diameter)
	local cf = props.CFrame or CFrame.new(props.Position or Vector3.zero)
	props.CFrame = nil
	props.Position = nil
	local p = part(props, parent)
	p.CFrame = cf * CFrame.Angles(0, 0, math.rad(90))
	return p
end

local function ball(props: { [string]: any }, parent: Instance?): Part
	props.Shape = Enum.PartType.Ball
	return part(props, parent)
end

local function materialOf(name: string): Enum.Material
	local ok, m = pcall(function()
		return (Enum.Material :: any)[name]
	end)
	if ok and m then
		return m
	end
	return Enum.Material.SmoothPlastic
end

--------------------------------------------------------------------------------
-- Remotes
--------------------------------------------------------------------------------

local remotes = Instance.new("Folder")
remotes.Name = "Remotes"
local REMOTE_EVENTS = {
	"PlaceSinger",
	"UpgradeSinger",
	"SetTargetMode",
	"SellSinger",
	"StartOrToggleSpeed",
	"RestartGame",
	"SelectSinger",
	"SelectStage",
	"SetUnlockAll",
	"TutorialEvent",
	"PullAudition",
	"EquipLoadout",
	"TriggerAbility",
	"StateUpdate",
	"BuyTickets",
	"EnterEndless",
	"BuyCosmetic",
	"EquipCosmetic",
	"SetFavoriteSinger",
	"SetAudioMuted",
	"SetShowDetails",
	"BadgeEarned",
}
for _, name in REMOTE_EVENTS do
	local ev = Instance.new("RemoteEvent")
	ev.Name = name
	ev.Parent = remotes
end
local getState = Instance.new("RemoteFunction")
getState.Name = "GetState"
getState.Parent = remotes
remotes.Parent = ReplicatedStorage

local function remote(name: string): RemoteEvent
	return remotes:FindFirstChild(name) :: RemoteEvent
end

--------------------------------------------------------------------------------
-- World
--------------------------------------------------------------------------------

local world = Instance.new("Folder")
world.Name = "Stage"
local notesFolder = Instance.new("Folder")
notesFolder.Name = "Notes"
local singersFolder = Instance.new("Folder")
singersFolder.Name = "Singers"
local shotsFolder = Instance.new("Folder")
shotsFolder.Name = "Shots"
local fxFolder = Instance.new("Folder")
fxFolder.Name = "Effects"

local function buildLighting(theme: any?)
	local lt = if theme and theme.Lighting then theme.Lighting else nil
	Lighting.ClockTime = if lt and lt.ClockTime then lt.ClockTime else 16.4
	Lighting.Brightness = if lt and lt.Brightness then lt.Brightness else 2.6
	Lighting.Ambient = if lt and lt.Ambient then lt.Ambient else Color3.fromRGB(120, 100, 80)
	Lighting.OutdoorAmbient = if lt and lt.OutdoorAmbient then lt.OutdoorAmbient else Color3.fromRGB(150, 125, 95)
	Lighting.ColorShift_Top = if lt and lt.ColorShift_Top then lt.ColorShift_Top else Color3.fromRGB(255, 214, 150)
	Lighting.ColorShift_Bottom = Color3.fromRGB(90, 60, 40)
	Lighting.EnvironmentDiffuseScale = 0.6
	Lighting.EnvironmentSpecularScale = 0.4
	Lighting.GlobalShadows = true
	local atmosphere = Lighting:FindFirstChildOfClass("Atmosphere")
	if not atmosphere then
		atmosphere = Instance.new("Atmosphere")
		atmosphere.Haze = 1.2
		atmosphere.Decay = Color3.fromRGB(190, 140, 100)
		atmosphere.Parent = Lighting
	end
	if atmosphere then
		atmosphere.Density = if lt and lt.AtmosDensity then lt.AtmosDensity else 0.28
		atmosphere.Color = if lt and lt.AtmosColor then lt.AtmosColor else Color3.fromRGB(255, 226, 180)
	end
end

local function buildTree(at: Vector3, scale: number)
	part({ Name = "Trunk", Size = Vector3.new(0.9, 4, 0.9) * scale, Position = at + Vector3.new(0, 2 * scale, 0), Color = P.Bark, Material = Enum.Material.Wood }, world)
	ball({ Name = "Leaves", Size = Vector3.new(4.2, 3.6, 4.2) * scale, Position = at + Vector3.new(0, 5 * scale, 0), Color = P.Leaf, Material = Enum.Material.Grass }, world)
	ball({ Name = "LeavesLight", Size = Vector3.new(2.6, 2.2, 2.6) * scale, Position = at + Vector3.new(0.8 * scale, 6 * scale, -0.5 * scale), Color = P.LeafLight, Material = Enum.Material.Grass }, world)
end

local function buildBush(at: Vector3)
	ball({ Name = "Bush", Size = Vector3.new(3.2, 2.2, 3.2), Position = at + Vector3.new(0, 0.9, 0), Color = P.Leaf, Material = Enum.Material.Grass }, world)
	ball({ Name = "BushTop", Size = Vector3.new(2, 1.6, 2), Position = at + Vector3.new(0.5, 1.7, 0.3), Color = P.LeafLight, Material = Enum.Material.Grass }, world)
end

local function buildPlant(at: Vector3)
	uprightCylinder({ Name = "Planter", Height = 1.2, Diameter = 1.8, CFrame = CFrame.new(at + Vector3.new(0, 0.6, 0)), Color = P.WineDeep, Material = Enum.Material.SmoothPlastic }, world)
	ball({ Name = "Plant", Size = Vector3.new(2.6, 2.8, 2.6), Position = at + Vector3.new(0, 2.4, 0), Color = P.Leaf, Material = Enum.Material.Grass }, world)
end

local function buildCrate(at: Vector3)
	part({ Name = "Crate", Size = Vector3.new(2.6, 2.4, 2.6), Position = at + Vector3.new(0, 1.2, 0), Color = Color3.fromRGB(120, 84, 50), Material = Enum.Material.WoodPlanks }, world)
	part({ Name = "CrateBand", Size = Vector3.new(2.7, 0.25, 2.7), Position = at + Vector3.new(0, 1.2, 0), Color = P.GoldMuted, Material = Enum.Material.Metal }, world)
end

local function buildBench(at: Vector3)
	part({ Name = "BenchSeat", Size = Vector3.new(3.2, 0.3, 1.2), Position = at + Vector3.new(0, 1.1, 0), Color = P.Wine, Material = Enum.Material.Fabric }, world)
	part({ Name = "BenchBack", Size = Vector3.new(3.2, 1.2, 0.25), Position = at + Vector3.new(0, 1.8, 0.5), Color = P.WineDeep, Material = Enum.Material.Fabric }, world)
	for _, sx in { -1, 1 } do
		part({ Name = "BenchLeg", Size = Vector3.new(0.2, 1.1, 1.0), Position = at + Vector3.new(sx * 1.3, 0.55, 0), Color = P.GoldMuted, Material = Enum.Material.Metal }, world)
	end
end

local function buildRack(at: Vector3)
	part({ Name = "RackRail", Size = Vector3.new(3.2, 0.12, 0.12), Position = at + Vector3.new(0, 4.2, 0), Color = Color3.fromRGB(160, 160, 170), Material = Enum.Material.Metal }, world)
	for _, sx in { -1, 1 } do
		part({ Name = "RackPost", Size = Vector3.new(0.12, 4.2, 0.12), Position = at + Vector3.new(sx * 1.5, 2.1, 0), Color = Color3.fromRGB(160, 160, 170), Material = Enum.Material.Metal }, world)
	end
	local colors = { P.Crimson, P.Ink, P.Wine, Color3.fromRGB(40, 50, 80) }
	for i = 1, 4 do
		part({ Name = "Costume", Size = Vector3.new(0.6, 2.6, 0.3), Position = at + Vector3.new(-1.2 + (i - 1) * 0.8, 2.8, 0), Color = colors[i], Material = Enum.Material.Fabric }, world)
	end
end

local function buildSnowPine(at: Vector3, scale: number)
	part({ Name = "SnowTrunk", Size = Vector3.new(0.7, 3.0, 0.7) * scale, Position = at + Vector3.new(0, 1.5 * scale, 0), Color = P.Bark, Material = Enum.Material.Wood, CanQuery = false, CanCollide = false }, world)
	for tier = 0, 2 do
		local w = (3.0 - tier * 0.7) * scale
		part({ Name = "SnowPine", Size = Vector3.new(w, 1.2 * scale, w), Position = at + Vector3.new(0, (2.6 + tier * 1.1) * scale, 0), Color = Color3.fromRGB(38, 76, 54), Material = Enum.Material.Grass, CanQuery = false, CanCollide = false }, world)
		part({ Name = "SnowCap", Size = Vector3.new(w * 0.88, 0.25 * scale, w * 0.88), Position = at + Vector3.new(0, (3.25 + tier * 1.1) * scale, 0), Color = Color3.fromRGB(235, 242, 248), Material = Enum.Material.Snow, CanQuery = false, CanCollide = false }, world)
	end
end

local function buildVictorianLamp(at: Vector3, glowColor: Color3)
	uprightCylinder({ Name = "GasPost", Height = 4.6, Diameter = 0.32, CFrame = CFrame.new(at + Vector3.new(0, 2.3, 0)), Color = Color3.fromRGB(30, 34, 38), Material = Enum.Material.Metal, CanQuery = false, CanCollide = false }, world)
	part({ Name = "GasLantern", Size = Vector3.new(0.85, 1.0, 0.85), Position = at + Vector3.new(0, 5.0, 0), Color = glowColor, Material = Enum.Material.Neon, CanQuery = false, CanCollide = false }, world)
	part({ Name = "GasCap", Size = Vector3.new(1.1, 0.24, 1.1), Position = at + Vector3.new(0, 5.6, 0), Color = Color3.fromRGB(28, 30, 34), Material = Enum.Material.Metal, CanQuery = false, CanCollide = false }, world)
end

local function buildCarolScenery(kind: string, at: Vector3, index: number)
	local p = function(name: string, size: Vector3, offset: Vector3, color: Color3, mat: Enum.Material)
		part({ Name = name, Size = size, Position = at + offset, Color = color, Material = mat, CanQuery = false, CanCollide = false }, world)
	end
	if kind == "carol_square" or kind == "carol_country" then
		if index % 3 == 0 then
			buildVictorianLamp(at, Color3.fromRGB(255, 220, 140))
		elseif index % 2 == 1 then
			buildSnowPine(at, 0.95)
		else
			p("FrostedHedge", Vector3.new(2.8, 1.5, 1.6), Vector3.new(0, 0.75, 0), Color3.fromRGB(46, 82, 58), Enum.Material.Grass)
			p("HedgeSnow", Vector3.new(2.6, 0.28, 1.4), Vector3.new(0, 1.6, 0), Color3.fromRGB(236, 242, 248), Enum.Material.Snow)
		end
	elseif kind == "carol_office" then
		if index % 2 == 1 then
			p("LedgerDesk", Vector3.new(2.6, 2.2, 1.5), Vector3.new(0, 1.1, 0), Color3.fromRGB(102, 72, 46), Enum.Material.Wood)
			p("LedgerBook", Vector3.new(1.2, 0.22, 0.9), Vector3.new(0, 2.3, 0), Color3.fromRGB(236, 226, 200), Enum.Material.SmoothPlastic)
		else
			p("CoalBrazier", Vector3.new(1.4, 1.2, 1.4), Vector3.new(0, 0.6, 0), Color3.fromRGB(46, 48, 52), Enum.Material.Metal)
			p("CoalEmber", Vector3.new(0.85, 0.35, 0.85), Vector3.new(0, 1.3, 0), Color3.fromRGB(255, 118, 48), Enum.Material.Neon)
		end
	elseif kind == "carol_alley" or kind == "carol_doorstep" then
		if index % 2 == 1 then
			buildVictorianLamp(at, Color3.fromRGB(255, 210, 128))
		else
			p("HollyBarrel", Vector3.new(1.6, 1.8, 1.6), Vector3.new(0, 0.9, 0), Color3.fromRGB(118, 84, 54), Enum.Material.Wood)
			p("BarrelSnow", Vector3.new(1.5, 0.25, 1.5), Vector3.new(0, 1.9, 0), Color3.fromRGB(235, 242, 248), Enum.Material.Snow)
		end
	elseif kind == "carol_marley" or kind == "carol_corridor" then
		if index % 2 == 1 then
			p("ChainPillar", Vector3.new(1.2, 3.2, 1.2), Vector3.new(0, 1.6, 0), Color3.fromRGB(54, 62, 64), Enum.Material.Metal)
			p("SpectralPadlock", Vector3.new(1.0, 1.1, 0.45), Vector3.new(0, 3.8, 0), Color3.fromRGB(122, 238, 178), Enum.Material.Neon)
		else
			buildVictorianLamp(at, Color3.fromRGB(130, 238, 182))
		end
	elseif kind == "carol_bedchamber" or kind == "carol_hearth" then
		if index % 2 == 1 then
			p("OakStand", Vector3.new(1.6, 1.8, 1.6), Vector3.new(0, 0.9, 0), Color3.fromRGB(114, 72, 46), Enum.Material.Wood)
			p("GoldenCandle", Vector3.new(0.45, 1.1, 0.45), Vector3.new(0, 2.35, 0), Color3.fromRGB(255, 224, 130), Enum.Material.Neon)
		else
			p("HearthUrn", Vector3.new(1.8, 1.3, 1.8), Vector3.new(0, 0.65, 0), Color3.fromRGB(154, 114, 52), Enum.Material.Metal)
			p("EvergreenSprig", Vector3.new(2.0, 1.2, 2.0), Vector3.new(0, 1.8, 0), Color3.fromRGB(40, 96, 58), Enum.Material.Grass)
		end
	elseif kind == "carol_school" then
		if index % 2 == 1 then
			p("SchoolDesk", Vector3.new(2.8, 1.5, 1.2), Vector3.new(0, 0.75, 0), Color3.fromRGB(126, 92, 60), Enum.Material.Wood)
			p("SchoolBench", Vector3.new(2.6, 0.75, 0.65), Vector3.new(0, 0.38, 1.0), Color3.fromRGB(108, 76, 48), Enum.Material.Wood)
		else
			p("Chalkboard", Vector3.new(2.6, 2.4, 0.35), Vector3.new(0, 1.6, 0), Color3.fromRGB(36, 46, 42), Enum.Material.Slate)
			p("ChalkFrame", Vector3.new(2.8, 0.2, 0.5), Vector3.new(0, 0.4, 0), Color3.fromRGB(130, 94, 58), Enum.Material.Wood)
		end
	elseif kind == "carol_carriage" then
		if index % 2 == 1 then
			buildVictorianLamp(at, Color3.fromRGB(255, 224, 152))
		else
			p("HallPillar", Vector3.new(1.5, 3.4, 1.5), Vector3.new(0, 1.7, 0), Color3.fromRGB(224, 214, 194), Enum.Material.Marble)
			p("HollyWreath", Vector3.new(1.7, 0.45, 1.7), Vector3.new(0, 3.5, 0), Color3.fromRGB(42, 106, 60), Enum.Material.Grass)
		end
	elseif kind == "carol_fezziwig" then
		if index % 2 == 1 then
			p("BanquetTable", Vector3.new(2.8, 1.5, 1.6), Vector3.new(0, 0.75, 0), Color3.fromRGB(168, 42, 52), Enum.Material.Fabric)
			p("FestivePunch", Vector3.new(0.8, 0.6, 0.8), Vector3.new(0, 1.8, 0), Color3.fromRGB(240, 200, 96), Enum.Material.Metal)
		else
			buildVictorianLamp(at, Color3.fromRGB(255, 214, 120))
		end
	elseif kind == "carol_parlor" then
		if at.X < 0 then
			p("ParlorTable", Vector3.new(1.8, 1.5, 1.8), Vector3.new(0, 0.75, 0), Color3.fromRGB(118, 76, 52), Enum.Material.Wood)
			p("WarmCandle", Vector3.new(0.4, 0.9, 0.4), Vector3.new(0, 1.95, 0), Color3.fromRGB(255, 212, 124), Enum.Material.Neon)
		else
			p("GoldVaultBox", Vector3.new(2.0, 1.4, 1.6), Vector3.new(0, 0.7, 0), Color3.fromRGB(64, 68, 76), Enum.Material.Metal)
			p("GoldStack", Vector3.new(1.2, 0.55, 0.9), Vector3.new(0, 1.65, 0), Color3.fromRGB(232, 192, 74), Enum.Material.Metal)
		end
	elseif kind == "carol_market" then
		if index % 2 == 1 then
			p("BakeryStall", Vector3.new(2.8, 1.6, 1.8), Vector3.new(0, 0.8, 0), Color3.fromRGB(142, 92, 58), Enum.Material.Wood)
			p("StallAwning", Vector3.new(3.0, 0.45, 2.0), Vector3.new(0, 2.6, 0), Color3.fromRGB(184, 42, 50), Enum.Material.Fabric)
		else
			buildVictorianLamp(at, Color3.fromRGB(255, 206, 108))
		end
	elseif kind == "carol_rooftops" then
		if index % 2 == 1 then
			p("BrickChimney", Vector3.new(2.0, 3.0, 2.0), Vector3.new(0, 1.5, 0), Color3.fromRGB(132, 70, 56), Enum.Material.Brick)
			p("ChimneySnow", Vector3.new(2.2, 0.35, 2.2), Vector3.new(0, 3.15, 0), Color3.fromRGB(232, 240, 248), Enum.Material.Snow)
		else
			p("AtticDormer", Vector3.new(2.2, 2.0, 1.6), Vector3.new(0, 1.0, 0), Color3.fromRGB(78, 86, 98), Enum.Material.Slate)
			p("AtticGlow", Vector3.new(1.1, 1.0, 0.3), Vector3.new(0, 1.1, 0.8), Color3.fromRGB(255, 218, 132), Enum.Material.Neon)
		end
	elseif kind == "carol_fred_parlor" then
		if index % 3 == 0 then
			p("GrandPiano", Vector3.new(2.8, 1.8, 2.2), Vector3.new(0, 0.9, 0), Color3.fromRGB(34, 24, 22), Enum.Material.Wood)
			p("PianoKeys", Vector3.new(2.2, 0.18, 0.5), Vector3.new(0, 1.35, 1.0), Color3.fromRGB(244, 242, 234), Enum.Material.SmoothPlastic)
		elseif index % 2 == 1 then
			p("GameTable", Vector3.new(2.2, 1.5, 2.2), Vector3.new(0, 0.75, 0), Color3.fromRGB(132, 82, 48), Enum.Material.Wood)
			p("HollyBough", Vector3.new(1.6, 0.45, 1.6), Vector3.new(0, 1.72, 0), Color3.fromRGB(38, 108, 56), Enum.Material.Grass)
		else
			buildVictorianLamp(at, Color3.fromRGB(255, 220, 136))
		end
	elseif kind == "carol_cratchit" then
		if index % 2 == 1 then
			p("GooseTable", Vector3.new(2.8, 1.4, 1.8), Vector3.new(0, 0.7, 0), Color3.fromRGB(122, 80, 50), Enum.Material.Wood)
			p("RoastPlatter", Vector3.new(1.4, 0.55, 1.0), Vector3.new(0, 1.68, 0), Color3.fromRGB(196, 126, 62), Enum.Material.SmoothPlastic)
		else
			p("BrickStove", Vector3.new(2.2, 2.2, 1.8), Vector3.new(0, 1.1, 0), Color3.fromRGB(136, 70, 54), Enum.Material.Brick)
			p("TinyCrutch", Vector3.new(0.24, 2.0, 0.24), Vector3.new(1.15, 1.0, 0.4), Color3.fromRGB(116, 78, 44), Enum.Material.Wood)
		end
	elseif kind == "carol_village" then
		if index % 3 == 0 then
			buildVictorianLamp(at, Color3.fromRGB(204, 222, 255))
		elseif index % 2 == 1 then
			buildSnowPine(at, 0.95)
		else
			p("SnowWall", Vector3.new(2.8, 1.3, 1.0), Vector3.new(0, 0.65, 0), Color3.fromRGB(98, 108, 124), Enum.Material.Cobblestone)
			p("SnowWallCap", Vector3.new(2.7, 0.3, 0.95), Vector3.new(0, 1.45, 0), Color3.fromRGB(232, 240, 250), Enum.Material.Snow)
		end
	elseif kind == "carol_clocktower" then
		if index % 2 == 1 then
			p("BrassGear", Vector3.new(2.4, 0.55, 2.4), Vector3.new(0, 0.45, 0), Color3.fromRGB(206, 166, 68), Enum.Material.Metal)
			p("GearHub", Vector3.new(0.9, 1.4, 0.9), Vector3.new(0, 1.0, 0), Color3.fromRGB(142, 110, 44), Enum.Material.Metal)
		else
			p("ClockPillar", Vector3.new(1.8, 3.6, 1.8), Vector3.new(0, 1.8, 0), Color3.fromRGB(78, 84, 98), Enum.Material.Slate)
			p("ClockSnow", Vector3.new(1.9, 0.32, 1.9), Vector3.new(0, 3.76, 0), Color3.fromRGB(230, 238, 248), Enum.Material.Snow)
		end
	elseif kind == "carol_future_arch" then
		if index % 2 == 1 then
			p("ShadowStatue", Vector3.new(1.4, 3.4, 1.4), Vector3.new(0, 1.7, 0), Color3.fromRGB(36, 38, 48), Enum.Material.Slate)
			p("ShadowHood", Vector3.new(1.1, 1.0, 1.1), Vector3.new(0, 3.7, 0), Color3.fromRGB(26, 28, 36), Enum.Material.Fabric)
		else
			buildVictorianLamp(at, Color3.fromRGB(168, 134, 232))
		end
	elseif kind == "carol_exchange" then
		if index % 2 == 1 then
			p("PawnCrate", Vector3.new(2.2, 1.6, 1.8), Vector3.new(0, 0.8, 0), Color3.fromRGB(86, 66, 52), Enum.Material.Wood)
			p("OilLantern", Vector3.new(0.55, 0.8, 0.55), Vector3.new(0, 2.0, 0), Color3.fromRGB(234, 178, 92), Enum.Material.Neon)
		else
			p("IronBollard", Vector3.new(1.0, 2.4, 1.0), Vector3.new(0, 1.2, 0), Color3.fromRGB(48, 52, 60), Enum.Material.Metal)
		end
	elseif kind == "carol_tim_hearth" then
		if index % 2 == 1 then
			p("EmptyStool", Vector3.new(1.4, 1.0, 1.4), Vector3.new(0, 0.5, 0), Color3.fromRGB(106, 78, 56), Enum.Material.Wood)
			p("DimCandle", Vector3.new(0.32, 0.75, 0.32), Vector3.new(0, 1.38, 0), Color3.fromRGB(224, 198, 148), Enum.Material.Neon)
		else
			p("TwilightChair", Vector3.new(1.6, 2.0, 1.5), Vector3.new(0, 1.0, 0), Color3.fromRGB(82, 66, 72), Enum.Material.Wood)
		end
	elseif kind == "carol_graveyard" then
		if index % 3 == 0 then
			p("BareOakTrunk", Vector3.new(0.85, 3.8, 0.85), Vector3.new(0, 1.9, 0), Color3.fromRGB(58, 50, 46), Enum.Material.Wood)
			p("BareOakBranch", Vector3.new(2.8, 0.45, 0.5), Vector3.new(0, 3.4, 0), Color3.fromRGB(58, 50, 46), Enum.Material.Wood)
		else
			p("Headstone", Vector3.new(1.6, 2.3, 0.6), Vector3.new(0, 1.15, 0), Color3.fromRGB(114, 124, 134), Enum.Material.Cobblestone)
			p("GraveMoss", Vector3.new(1.4, 0.35, 0.7), Vector3.new(0, 0.25, 0), Color3.fromRGB(62, 92, 74), Enum.Material.Grass)
		end
	elseif kind == "carol_three_spirits" then
		local sigilColors = { Color3.fromRGB(246, 206, 92), Color3.fromRGB(86, 214, 146), Color3.fromRGB(168, 114, 232) }
		local sc = sigilColors[(index % 3) + 1]
		p("SpiritSigil", Vector3.new(2.4, 0.22, 2.4), Vector3.new(0, 0.17, 0), sc, Enum.Material.Neon)
		p("SpiritStone", Vector3.new(1.4, 2.6, 0.7), Vector3.new(0, 1.48, 0), Color3.fromRGB(98, 106, 122), Enum.Material.Slate)
	elseif kind == "carol_poverty" then
		if index % 2 == 1 then
			p("ArchPillar", Vector3.new(1.6, 3.2, 1.6), Vector3.new(0, 1.6, 0), Color3.fromRGB(92, 90, 98), Enum.Material.Cobblestone)
			p("DawnSnow", Vector3.new(1.7, 0.3, 1.7), Vector3.new(0, 3.35, 0), Color3.fromRGB(242, 224, 208), Enum.Material.Snow)
		else
			buildVictorianLamp(at, Color3.fromRGB(248, 198, 134))
		end
	elseif kind == "carol_morning_room" then
		if index % 2 == 1 then
			p("MorningBedpost", Vector3.new(1.4, 3.2, 1.4), Vector3.new(0, 1.6, 0), Color3.fromRGB(132, 84, 48), Enum.Material.Wood)
			p("MorningBell", Vector3.new(0.9, 0.9, 0.9), Vector3.new(0, 3.55, 0), Color3.fromRGB(242, 204, 84), Enum.Material.Metal)
		else
			p("SunlitShutter", Vector3.new(2.2, 2.4, 0.5), Vector3.new(0, 1.2, 0), Color3.fromRGB(168, 118, 72), Enum.Material.Wood)
		end
	elseif kind == "carol_poulterer" then
		if index % 2 == 1 then
			p("TurkeyCart", Vector3.new(2.6, 1.4, 1.8), Vector3.new(0, 0.7, 0), Color3.fromRGB(146, 94, 54), Enum.Material.Wood)
			p("PrizeTurkey", Vector3.new(1.5, 0.9, 1.2), Vector3.new(0, 1.85, 0), Color3.fromRGB(214, 146, 76), Enum.Material.SmoothPlastic)
		else
			buildVictorianLamp(at, Color3.fromRGB(255, 228, 142))
		end
	elseif kind == "carol_feast" then
		if index % 3 == 0 then
			p("GoldenBellStand", Vector3.new(1.6, 2.8, 1.6), Vector3.new(0, 1.4, 0), Color3.fromRGB(162, 46, 54), Enum.Material.Wood)
			p("GoldenBell", Vector3.new(1.2, 1.2, 1.2), Vector3.new(0, 3.2, 0), Color3.fromRGB(246, 208, 86), Enum.Material.Metal)
		elseif index % 2 == 1 then
			buildSnowPine(at, 1.0)
		else
			buildVictorianLamp(at, Color3.fromRGB(255, 226, 138))
		end
	elseif kind == "carol_cathedral" then
		if index % 3 == 0 then
			p("CathedralPillar", Vector3.new(1.8, 4.2, 1.8), Vector3.new(0, 2.1, 0), Color3.fromRGB(216, 222, 232), Enum.Material.Limestone)
			p("GarlandGold", Vector3.new(2.0, 0.45, 2.0), Vector3.new(0, 3.9, 0), Color3.fromRGB(246, 210, 92), Enum.Material.Neon)
		elseif index % 2 == 1 then
			buildSnowPine(at, 1.1)
		else
			buildVictorianLamp(at, Color3.fromRGB(255, 232, 152))
		end
	else -- carol_finale
		if index % 3 == 0 then
			p("SnowmanBase", Vector3.new(1.7, 1.4, 1.7), Vector3.new(0, 0.7, 0), Color3.fromRGB(240, 246, 252), Enum.Material.Snow)
			p("SnowmanHead", Vector3.new(1.1, 1.0, 1.1), Vector3.new(0, 1.9, 0), Color3.fromRGB(240, 246, 252), Enum.Material.Snow)
			p("SnowmanHat", Vector3.new(0.95, 0.65, 0.95), Vector3.new(0, 2.7, 0), Color3.fromRGB(34, 34, 38), Enum.Material.Fabric)
		elseif index % 2 == 1 then
			buildSnowPine(at, 1.05)
		else
			buildVictorianLamp(at, Color3.fromRGB(255, 222, 134))
		end
	end
end

local function buildScenery(kind: string, at: Vector3, index: number)
	if string.sub(kind, 1, 6) == "carol_" then
		buildCarolScenery(kind, at, index)
	elseif kind == "garden" then
		if index % 2 == 1 then buildTree(at, 1) else buildBush(at) end
	elseif kind == "lobby" then
		if index % 2 == 1 then buildPlant(at) else buildBench(at) end
	elseif kind == "backstage" then
		if index % 2 == 1 then buildRack(at) else buildCrate(at) end
	elseif kind == "elevator" then
		if index % 2 == 1 then buildPlant(at) else buildBench(at) end
	else
		buildBench(at)
	end
end

-- Exit architecture at the end of the path: hall facade, doors, elevator, or the stage.
local function buildExit(theme: any, exitPoint: Vector3, dir: Vector3, stageArg: any?)
	local _, maxX = Config.Bounds(stageArg)
	local base = Vector3.new(maxX + 4.2, 0, exitPoint.Z)
	local hall = Instance.new("Model")
	hall.Name = "Exit"
	if theme.Exit == "hall" then
		part({ Name = "Facade", Size = Vector3.new(3, 16, 30), Position = base + Vector3.new(1.5, 8, 0), Color = P.StoneLight, Material = Enum.Material.Limestone }, hall)
	elseif theme.Exit == "elevator" then
		part({ Name = "ElevatorWall", Size = Vector3.new(2, 14, 26), Position = base + Vector3.new(1, 7, 0), Color = Color3.fromRGB(70, 76, 86), Material = Enum.Material.Metal }, hall)
		for _, sx in { -1, 1 } do
			part({ Name = "ElevatorDoor", Size = Vector3.new(0.4, 9, 3.2), Position = base + Vector3.new(-0.2, 4.5, sx * 1.7), Color = Color3.fromRGB(170, 176, 186), Material = Enum.Material.Metal, Reflectance = 0.3 }, hall)
		end
		part({ Name = "ElevatorLight", Size = Vector3.new(0.3, 0.6, 2), Position = base + Vector3.new(-0.2, 10, 0), Color = P.GoldLight, Material = Enum.Material.Neon }, hall)
		hall.Parent = world
		return
	elseif theme.Exit == "stage" then
		part({ Name = "StageBack", Size = Vector3.new(3, 18, 32), Position = base + Vector3.new(1.5, 9, 0), Color = P.WineDeep, Material = Enum.Material.Fabric }, hall)
		part({ Name = "StageFloor", Size = Vector3.new(6, 1.2, 22), Position = base + Vector3.new(-1, 0.6, 0), Color = Color3.fromRGB(92, 60, 36), Material = Enum.Material.Wood }, hall)
	else
		part({ Name = "DoorWall", Size = Vector3.new(2.5, 14, 28), Position = base + Vector3.new(1.25, 7, 0), Color = if theme.Exit == "doors" then Color3.fromRGB(110, 84, 62) else P.StoneLight, Material = Enum.Material.Wood }, hall)
	end
	part({ Name = "Doorway", Size = Vector3.new(1.2, 8, 7), Position = base + Vector3.new(0.2, 4, 0), Color = P.WineDeep }, hall)
	part({ Name = "Curtain", Size = Vector3.new(0.4, 7.4, 6.2), Position = base + Vector3.new(-0.3, 3.7, 0), Color = P.Crimson, Material = Enum.Material.Fabric }, hall)
	part({ Name = "Valance", Size = Vector3.new(0.8, 0.9, 7.2), Position = base + Vector3.new(-0.4, 7.6, 0), Color = P.GoldMuted, Material = Enum.Material.Metal }, hall)
	for _, side in { -1, 1 } do
		uprightCylinder({ Name = "Column", Height = 11, Diameter = 1.8, CFrame = CFrame.new(base + Vector3.new(-0.6, 5.5, side * 5.6)), Color = P.Cream, Material = Enum.Material.Marble }, hall)
	end
	hall.Parent = world
	local _ = dir
end


-- Huge outer surround so the angled camera never shows empty space past the map, at any
-- aspect ratio. The playable 12x10 board, waypoints and placement rules are unchanged.
local OUTER_EXTENT = 260 -- studs beyond each board edge

local function outerPart(props: { [string]: any }): Part
	props.CanQuery = false
	props.CanTouch = false
	return part(props, world)
end

local function buildSurround(theme: any, minX: number, maxX: number, minZ: number, maxZ: number)
	local width = maxX - minX
	local depth = maxZ - minZ
	local extent = if width > 60 or depth > 50 then 360 else OUTER_EXTENT
	local span = math.max(width, depth) + extent * 2
	local outdoor = theme.Scenery == "garden" or theme.Outdoor == true

	-- Seamless outer floor in the stage's ground color, slightly below the board floor.
	outerPart({ Name = "OuterSurround", Size = Vector3.new(span, 2, span), Position = Vector3.new(0, -1.8, 0), Color = theme.Ground, Material = materialOf(theme.FloorMaterial) })

	if outdoor then
		-- Distant tree clusters and a low stone fence around the courtyard.
		local fenceR = math.max(46, math.max(width, depth) * 0.62)
		for i = 0, 39 do
			local a = i * math.pi * 2 / 40
			local x, z = math.cos(a) * fenceR * 1.25, math.sin(a) * fenceR
			outerPart({ Name = "StoneFence", Size = Vector3.new(7.5, 1.6, 1.2), CFrame = CFrame.new(x, 0, z) * CFrame.Angles(0, -a + math.pi / 2, 0), Color = P.Stone, Material = Enum.Material.Slate })
		end
		for ring = 1, 3 do
			local radius = math.max(60, math.max(width, depth) * 0.78) + ring * 48
			local count = 14 + ring * 6
			for i = 0, count - 1 do
				local a = (i + ring * 0.37) * math.pi * 2 / count
				local x, z = math.cos(a) * radius * 1.2, math.sin(a) * radius
				local scale = 1.4 + ((i + ring) % 3) * 0.4
				outerPart({ Name = "OuterTrunk", Size = Vector3.new(1.2, 5, 1.2) * scale, Position = Vector3.new(x, 2.5 * scale - 0.8, z), Color = P.Bark, Material = Enum.Material.Wood })
				local leaves = outerPart({ Name = "OuterLeaves", Size = Vector3.new(6, 5, 6) * scale, Position = Vector3.new(x, 6.2 * scale - 0.8, z), Color = if (i + ring) % 2 == 0 then P.Leaf else P.LeafLight, Material = Enum.Material.Grass })
				leaves.Shape = Enum.PartType.Ball
			end
		end
		return
	end

	-- Indoor stages: extend the floor look and ring the hall with tall outer walls.
	local wallColor = theme.Ground:Lerp(theme.Floor, 0.35)
	local wallH = 26
	local wallR = 70
	local wallMat = if theme.Scenery == "elevator" then Enum.Material.Marble else Enum.Material.Wood
	outerPart({ Name = "OuterWallBack", Size = Vector3.new(wallR * 2 + 4, wallH, 4), Position = Vector3.new(0, wallH / 2 - 0.8, -wallR), Color = wallColor, Material = wallMat })
	outerPart({ Name = "OuterWallFront", Size = Vector3.new(wallR * 2 + 4, wallH, 4), Position = Vector3.new(0, wallH / 2 - 0.8, wallR), Color = wallColor, Material = wallMat })
	outerPart({ Name = "OuterWallLeft", Size = Vector3.new(4, wallH, wallR * 2 + 4), Position = Vector3.new(-wallR, wallH / 2 - 0.8, 0), Color = wallColor, Material = wallMat })
	outerPart({ Name = "OuterWallRight", Size = Vector3.new(4, wallH, wallR * 2 + 4), Position = Vector3.new(wallR, wallH / 2 - 0.8, 0), Color = wallColor, Material = wallMat })
	-- Wainscot band and gold trim on the outer walls.
	for _, w in { { Vector3.new(wallR * 2, 0.5, 4.4), Vector3.new(0, 6.2, -wallR) }, { Vector3.new(wallR * 2, 0.5, 4.4), Vector3.new(0, 6.2, wallR) }, { Vector3.new(4.4, 0.5, wallR * 2), Vector3.new(-wallR, 6.2, 0) }, { Vector3.new(4.4, 0.5, wallR * 2), Vector3.new(wallR, 6.2, 0) } } do
		outerPart({ Name = "OuterWallTrim", Size = w[1], Position = w[2], Color = P.GoldMuted, Material = Enum.Material.Metal })
	end

	-- Beyond the walls, continue the floor so gaps never show the skybox.
	if theme.Scenery == "backstage" then
		-- Theater wings: dark curtains along the outer walls.
		for _, sx in { -1, 1 } do
			outerPart({ Name = "WingCurtain", Size = Vector3.new(1.2, 18, wallR * 1.6), Position = Vector3.new(sx * (wallR - 3), 8.2, 0), Color = P.WineDeep, Material = Enum.Material.Fabric })
		end
	elseif theme.Scenery == "elevator" then
		-- Elevator doors repeated along the back wall.
		for i = -3, 3 do
			outerPart({ Name = "OuterElevatorDoor", Size = Vector3.new(7, 12, 0.6), Position = Vector3.new(i * 16, 5.2, -wallR + 2.4), Color = Color3.fromRGB(170, 176, 186), Material = Enum.Material.Metal })
		end
	elseif theme.Scenery == "stage" then
		-- Concert hall seating: rows of seat blocks on both sides of the aisle.
		for _, sx in { -1, 1 } do
			for row = 0, 7 do
				outerPart({ Name = "OuterSeats", Size = Vector3.new(22, 2.2, 2.4), Position = Vector3.new(sx * 44, 0.3, minZ - 6 + row * 5.5), Color = P.Wine, Material = Enum.Material.Fabric })
			end
		end
	else
		-- Lobby: columns along the outer walls.
		for i = -3, 3 do
			for _, sz in { -1, 1 } do
				local col = outerPart({ Name = "OuterColumn", Size = Vector3.new(16, 2.2, 2.2), CFrame = CFrame.new(i * 16, 7.2, sz * (wallR - 4)) * CFrame.Angles(0, 0, math.rad(90)), Color = P.Cream, Material = Enum.Material.Marble })
				col.Shape = Enum.PartType.Cylinder
			end
		end
	end
end


-- 3D map detail: clear vertical layers, raised path edging, and themed perimeter props.
-- Everything here is decorative: anchored, non-colliding, and ignored by raycasts.
local function decoPart(props: { [string]: any }): Part
	props.CanQuery = false
	props.CanTouch = false
	props.CanCollide = false
	if props.CastShadow == nil then
		props.CastShadow = true
	end
	return part(props, world)
end

local function decoBall(props: { [string]: any }): Part
	props.Shape = Enum.PartType.Ball
	return decoPart(props)
end

local function decoCylinder(name: string, at: Vector3, height: number, diameter: number, color: Color3, material: Enum.Material): Part
	local p = decoPart({ Name = name, Shape = Enum.PartType.Cylinder, Size = Vector3.new(height, diameter, diameter), Color = color, Material = material })
	p.CFrame = CFrame.new(at) * CFrame.Angles(0, 0, math.rad(90))
	return p
end

local function lampLight(parent: BasePart, color: Color3, brightness: number, range: number)
	local light = Instance.new("PointLight")
	light.Color = color
	light.Brightness = brightness
	light.Range = range
	light.Shadows = true
	light.Parent = parent
end

-- Raised edging along both sides of every path segment, plus posts at the turns.
local PATH_TRIM = {
	garden = { Color = Color3.fromRGB(214, 206, 188), Material = Enum.Material.Limestone, Height = 0.42, Width = 0.55, Post = Color3.fromRGB(196, 188, 170) },
	lobby = { Color = Color3.fromRGB(196, 150, 52), Material = Enum.Material.Metal, Height = 0.42, Width = 0.32, Post = Color3.fromRGB(214, 170, 70) },
	backstage = { Color = Color3.fromRGB(150, 152, 158), Material = Enum.Material.Metal, Height = 0.4, Width = 0.5, Post = Color3.fromRGB(40, 40, 44) },
	elevator = { Color = Color3.fromRGB(184, 146, 78), Material = Enum.Material.Metal, Height = 0.38, Width = 0.4, Post = Color3.fromRGB(200, 164, 92) },
	stage = { Color = Color3.fromRGB(206, 162, 60), Material = Enum.Material.Metal, Height = 0.38, Width = 0.34, Post = Color3.fromRGB(222, 180, 80) },
}

local function carolTrimFor(kind: string): any
	if kind == "carol_marley" or kind == "carol_corridor" then
		return { Color = Color3.fromRGB(116, 214, 162), Material = Enum.Material.Metal, Height = 0.46, Width = 0.42, Post = Color3.fromRGB(68, 92, 82) }
	elseif kind == "carol_future_arch" or kind == "carol_graveyard" or kind == "carol_three_spirits" then
		return { Color = Color3.fromRGB(158, 134, 206), Material = Enum.Material.Metal, Height = 0.46, Width = 0.44, Post = Color3.fromRGB(56, 52, 74) }
	elseif kind == "carol_rooftops" or kind == "carol_clocktower" then
		return { Color = Color3.fromRGB(220, 228, 238), Material = Enum.Material.Limestone, Height = 0.46, Width = 0.46, Post = Color3.fromRGB(132, 74, 58) }
	elseif kind == "carol_square" or kind == "carol_alley" or kind == "carol_doorstep" or kind == "carol_country" or kind == "carol_market" or kind == "carol_finale" or kind == "carol_village" or kind == "carol_exchange" or kind == "carol_poverty" or kind == "carol_poulterer" or kind == "carol_feast" or kind == "carol_cathedral" then
		return { Color = Color3.fromRGB(218, 224, 232), Material = Enum.Material.Limestone, Height = 0.46, Width = 0.50, Post = Color3.fromRGB(48, 54, 62) }
	end
	return { Color = Color3.fromRGB(212, 170, 68), Material = Enum.Material.Metal, Height = 0.44, Width = 0.36, Post = Color3.fromRGB(190, 148, 56) }
end

local function buildPathDetail(kind: string, waypoints: { Vector3 })
	local trim = PATH_TRIM[kind] or (if string.sub(kind, 1, 6) == "carol_" then carolTrimFor(kind) else PATH_TRIM.lobby)
	local half = Config.PathWidth / 2
	for i = 1, #waypoints - 1 do
		local a, b = waypoints[i], waypoints[i + 1]
		local dir = (b - a)
		local len = dir.Magnitude
		if len > 0.01 then
			local mid = (a + b) / 2
			local cf = CFrame.lookAt(Vector3.new(mid.X, 0, mid.Z), Vector3.new(b.X, 0, b.Z))
			local segPathTop = Config.PathTop + 0.02 + (i % 2) * 0.02
			local curbTop = math.max(trim.Height, 0.44) + (i % 2) * 0.03
			local curbSizeY = curbTop + 0.04
			for _, side in { -1, 1 } do
				local curb = decoPart({
					Name = "PathCurb",
					Size = Vector3.new(trim.Width, curbSizeY, len + 0.3),
					Color = trim.Color,
					Material = trim.Material,
				})
				curb.CFrame = cf * CFrame.new(side * (half + trim.Width / 2 + 0.05), curbTop - curbSizeY / 2, 0)
			end
			if kind == "garden" then
				-- Alternating paver slabs give the walkway visible stone joints, cleanly above Path top.
				local slabs = math.max(1, math.floor(len / 2))
				for k = 0, slabs - 1 do
					if k % 2 == 0 then
						local t = (k + 0.5) / slabs
						local p = a:Lerp(b, t)
						local slab = decoPart({ Name = "Paver", Size = Vector3.new(Config.PathWidth - 0.3, 0.06, math.min(1.7, len / slabs - 0.15)), Color = Color3.fromRGB(222, 206, 172), Material = Enum.Material.Cobblestone, CastShadow = false })
						slab.CFrame = CFrame.lookAt(Vector3.new(p.X, 0, p.Z), Vector3.new(b.X, 0, b.Z)) + Vector3.new(0, segPathTop + 0.04, 0)
					end
				end
			elseif kind == "lobby" then
				-- Brass stair rods across the carpet runner, cleanly above Path top.
				local rods = math.max(1, math.floor(len / 3))
				for k = 1, rods - 1 do
					local p = a:Lerp(b, k / rods)
					local rod = decoPart({ Name = "StairRod", Size = Vector3.new(Config.PathWidth + 0.2, 0.1, 0.14), Color = trim.Color, Material = Enum.Material.Metal, CastShadow = false })
					rod.CFrame = CFrame.lookAt(Vector3.new(p.X, 0, p.Z), Vector3.new(b.X, 0, b.Z)) + Vector3.new(0, segPathTop + 0.06, 0)
				end
			end
		end
	end
	for i = 2, #waypoints - 1 do
		local p = waypoints[i]
		local prev = (waypoints[i] - waypoints[i - 1]).Unit
		local nextDir = (waypoints[i + 1] - waypoints[i]).Unit
		if (prev - nextDir).Magnitude > 0.01 then
			-- Outside corner of the turn.
			local outward = (prev - nextDir)
			if outward.Magnitude < 0.01 then
				outward = Vector3.new(1, 0, 0)
			end
			outward = outward.Unit
			local at = Vector3.new(p.X, 0, p.Z) + outward * (half + 0.7)
			if kind == "garden" then
				decoCylinder("CornerBollard", at + Vector3.new(0, 0.55, 0), 1.1, 0.7, trim.Post, Enum.Material.Limestone)
				decoBall({ Name = "BollardCap", Size = Vector3.new(0.8, 0.8, 0.8), Position = at + Vector3.new(0, 1.15, 0), Color = trim.Post, Material = Enum.Material.Limestone })
			else
				decoCylinder("CornerPost", at + Vector3.new(0, 0.6, 0), 1.2, 0.45, trim.Post, Enum.Material.Metal)
				decoBall({ Name = "PostCap", Size = Vector3.new(0.6, 0.6, 0.6), Position = at + Vector3.new(0, 1.25, 0), Color = P.GoldLight, Material = Enum.Material.Metal })
			end
		end
	end
end

local function leafyTree(at: Vector3, scale: number, seed: number)
	decoCylinder("TreeRoots", at + Vector3.new(0, 0.15, 0), 0.3, 1.8 * scale, Color3.fromRGB(70, 46, 28), Enum.Material.Wood)
	decoCylinder("TreeTrunk", at + Vector3.new(0, 2.2 * scale, 0), 4.2 * scale, 0.9 * scale, P.Bark, Enum.Material.Wood)
	local greens = { Color3.fromRGB(46, 104, 44), Color3.fromRGB(62, 128, 52), Color3.fromRGB(92, 156, 70), Color3.fromRGB(120, 176, 84) }
	local clusters = {
		Vector3.new(0, 5.2, 0),
		Vector3.new(1.3, 5.8, 0.4),
		Vector3.new(-1.1, 5.9, -0.6),
		Vector3.new(0.2, 6.9, -0.2),
	}
	for i, off in clusters do
		local size = (if i == 1 then 4.4 elseif i == 4 then 3.0 else 3.2) * scale
		decoBall({ Name = "TreeLeaves", Size = Vector3.new(size, size * 0.85, size), Position = at + off * scale, Color = greens[(i + seed) % #greens + 1], Material = Enum.Material.LeafyGrass })
	end
end

local function hedge(at: Vector3, length: number, alongX: boolean)
	decoPart({ Name = "Hedge", Size = if alongX then Vector3.new(length, 1.8, 1.4) else Vector3.new(1.4, 1.8, length), Position = at + Vector3.new(0, 0.9, 0), Color = Color3.fromRGB(40, 92, 40), Material = Enum.Material.LeafyGrass })
	decoPart({ Name = "HedgeTop", Size = if alongX then Vector3.new(length - 0.4, 0.4, 1.0) else Vector3.new(1.0, 0.4, length - 0.4), Position = at + Vector3.new(0, 1.9, 0), Color = Color3.fromRGB(70, 124, 56), Material = Enum.Material.LeafyGrass })
end

local function flowerBed(at: Vector3, alongX: boolean, seed: number)
	decoPart({ Name = "FlowerBed", Size = if alongX then Vector3.new(5, 0.7, 1.8) else Vector3.new(1.8, 0.7, 5), Position = at + Vector3.new(0, 0.35, 0), Color = Color3.fromRGB(142, 72, 50), Material = Enum.Material.Brick })
	decoPart({ Name = "FlowerSoil", Size = if alongX then Vector3.new(4.5, 0.2, 1.4) else Vector3.new(1.4, 0.2, 4.5), Position = at + Vector3.new(0, 0.75, 0), Color = Color3.fromRGB(62, 42, 28), Material = Enum.Material.Ground })
	local blooms = { Color3.fromRGB(230, 80, 110), Color3.fromRGB(245, 210, 80), Color3.fromRGB(240, 240, 230), Color3.fromRGB(170, 100, 210) }
	for i = 0, 4 do
		local off = -1.8 + i * 0.9
		local pos = at + (if alongX then Vector3.new(off, 1.05, (i % 2) * 0.4 - 0.2) else Vector3.new((i % 2) * 0.4 - 0.2, 1.05, off))
		decoBall({ Name = "Blossom", Size = Vector3.new(0.7, 0.6, 0.7), Position = pos, Color = blooms[(i + seed) % #blooms + 1], Material = Enum.Material.SmoothPlastic })
	end
end

local function lampPost(at: Vector3)
	decoCylinder("LampBase", at + Vector3.new(0, 0.25, 0), 0.5, 1.2, Color3.fromRGB(30, 32, 34), Enum.Material.Metal)
	decoCylinder("LampPost", at + Vector3.new(0, 3.4, 0), 6, 0.35, Color3.fromRGB(30, 32, 34), Enum.Material.Metal)
	local glass = decoPart({ Name = "LampGlass", Size = Vector3.new(1.1, 1.4, 1.1), Position = at + Vector3.new(0, 6.8, 0), Color = Color3.fromRGB(255, 214, 130), Material = Enum.Material.Neon })
	decoPart({ Name = "LampCap", Size = Vector3.new(1.4, 0.3, 1.4), Position = at + Vector3.new(0, 7.6, 0), Color = Color3.fromRGB(30, 32, 34), Material = Enum.Material.Metal })
	lampLight(glass, Color3.fromRGB(255, 206, 130), 1.6, 14)
end

local function parkBench(at: Vector3, yaw: number)
	local cf = CFrame.new(at) * CFrame.Angles(0, yaw, 0)
	for i = 0, 2 do
		local slat = decoPart({ Name = "BenchSlat", Size = Vector3.new(3.6, 0.18, 0.36), Color = Color3.fromRGB(120, 78, 42), Material = Enum.Material.Wood })
		slat.CFrame = cf * CFrame.new(0, 1.15, -0.4 + i * 0.4)
	end
	for i = 0, 1 do
		local back = decoPart({ Name = "BenchBackSlat", Size = Vector3.new(3.6, 0.32, 0.16), Color = Color3.fromRGB(120, 78, 42), Material = Enum.Material.Wood })
		back.CFrame = cf * CFrame.new(0, 1.7 + i * 0.45, 0.55)
	end
	for _, sx in { -1, 1 } do
		local leg = decoPart({ Name = "BenchIron", Size = Vector3.new(0.18, 1.1, 1.2), Color = Color3.fromRGB(30, 32, 34), Material = Enum.Material.Metal })
		leg.CFrame = cf * CFrame.new(sx * 1.5, 0.55, 0)
	end
end

-- Chunky retaining border around the playable field, sitting on the sunken surround.
local function buildBorder(kind: string, minX: number, maxX: number, minZ: number, maxZ: number, exitZ: number)
	local width = maxX - minX
	local depth = maxZ - minZ
	local gap = 0.6
	local thick = 1.4
	local h = 1.3
	local y = -0.8 + h / 2
	local style = {
		garden = { Body = Color3.fromRGB(150, 78, 56), Material = Enum.Material.Brick, Cap = Color3.fromRGB(222, 214, 196), CapMaterial = Enum.Material.Limestone },
		lobby = { Body = Color3.fromRGB(214, 206, 194), Material = Enum.Material.Marble, Cap = Color3.fromRGB(196, 150, 52), CapMaterial = Enum.Material.Metal },
		backstage = { Body = Color3.fromRGB(36, 34, 36), Material = Enum.Material.Concrete, Cap = Color3.fromRGB(150, 152, 158), CapMaterial = Enum.Material.Metal },
		elevator = { Body = Color3.fromRGB(60, 66, 76), Material = Enum.Material.Slate, Cap = Color3.fromRGB(184, 146, 78), CapMaterial = Enum.Material.Metal },
		stage = { Body = Color3.fromRGB(70, 30, 40), Material = Enum.Material.Wood, Cap = Color3.fromRGB(206, 162, 60), CapMaterial = Enum.Material.Metal },
	}
	local carolStyle = if string.sub(kind, 1, 6) == "carol_" then (if kind == "carol_marley" or kind == "carol_corridor" then { Body = Color3.fromRGB(44, 52, 52), Material = Enum.Material.Slate, Cap = Color3.fromRGB(122, 218, 168), CapMaterial = Enum.Material.Metal } elseif kind == "carol_rooftops" then { Body = Color3.fromRGB(128, 68, 54), Material = Enum.Material.Brick, Cap = Color3.fromRGB(230, 236, 244), CapMaterial = Enum.Material.Limestone } else { Body = Color3.fromRGB(84, 64, 52), Material = Enum.Material.Brick, Cap = Color3.fromRGB(218, 184, 96), CapMaterial = Enum.Material.Metal }) else nil
	local s = style[kind] or carolStyle or style.lobby
	local sides = {
		{ Size = Vector3.new(width + (gap + thick) * 2, h, thick), Pos = Vector3.new(0, y, minZ - gap - thick / 2) },
		{ Size = Vector3.new(width + (gap + thick) * 2, h, thick), Pos = Vector3.new(0, y, maxZ + gap + thick / 2) },
		{ Size = Vector3.new(thick, h, depth + gap * 2), Pos = Vector3.new(minX - gap - thick / 2, y, 0) },
		{ Size = Vector3.new(thick, h, depth + gap * 2), Pos = Vector3.new(maxX + gap + thick / 2, y, 0) },
	}
	for i, side in sides do
		local capBump = if i >= 3 then 0.02 else 0
		decoPart({ Name = "Border" .. i, Size = side.Size, Position = side.Pos, Color = s.Body, Material = s.Material })
		decoPart({ Name = "BorderCap" .. i, Size = side.Size * Vector3.new(1, 0, 1) + Vector3.new(0.3, 0.28, 0.3), Position = side.Pos + Vector3.new(0, h / 2 + 0.14 + capBump, 0), Color = s.Cap, Material = s.CapMaterial })
	end

	if kind == "garden" then
		-- Wrought-iron fence on top of the wall, with brick gate piers at the entrance and exit.
		local iron = Color3.fromRGB(28, 30, 32)
		local fenceY = -0.8 + h + 0.28
		local function fenceRun(from: Vector3, to: Vector3)
			local len = (to - from).Magnitude
			local mid = (from + to) / 2
			local cf = CFrame.lookAt(Vector3.new(mid.X, fenceY, mid.Z), Vector3.new(to.X, fenceY, to.Z))
			for _, ry in { 0.5, 1.5 } do
				local rail = decoPart({ Name = "FenceRail", Size = Vector3.new(0.1, 0.1, len), Color = iron, Material = Enum.Material.Metal })
				rail.CFrame = cf + Vector3.new(0, ry, 0)
			end
			local n = math.floor(len / 1.2)
			for k = 0, n do
				local bar = decoPart({ Name = "FenceBar", Size = Vector3.new(0.1, 1.7, 0.1), Color = iron, Material = Enum.Material.Metal })
				bar.CFrame = cf * CFrame.new(0, 0.85, -len / 2 + k * len / math.max(n, 1))
			end
		end
		local ox = (gap + thick / 2)
		fenceRun(Vector3.new(minX - ox, 0, minZ - ox), Vector3.new(maxX + ox, 0, minZ - ox))
		fenceRun(Vector3.new(minX - ox, 0, maxZ + ox), Vector3.new(maxX + ox, 0, maxZ + ox))
		fenceRun(Vector3.new(minX - ox, 0, minZ - ox), Vector3.new(minX - ox, 0, maxZ + ox))
		-- East side: leave the exit gate open.
		fenceRun(Vector3.new(maxX + ox, 0, minZ - ox), Vector3.new(maxX + ox, 0, exitZ - 4))
		fenceRun(Vector3.new(maxX + ox, 0, exitZ + 4), Vector3.new(maxX + ox, 0, maxZ + ox))
		for _, gz in { exitZ - 4.4, exitZ + 4.4 } do
			decoPart({ Name = "GatePier", Size = Vector3.new(2, 3.6, 2), Position = Vector3.new(maxX + ox, -0.8 + 1.8, gz), Color = Color3.fromRGB(150, 78, 56), Material = Enum.Material.Brick })
			decoPart({ Name = "GatePierCap", Size = Vector3.new(2.4, 0.4, 2.4), Position = Vector3.new(maxX + ox, -0.8 + 3.8, gz), Color = Color3.fromRGB(222, 214, 196), Material = Enum.Material.Limestone })
		end
	end
end

local function buildStageDetail(kind: string, stage: any, minX: number, maxX: number, minZ: number, maxZ: number)
	local waypoints = Config.Waypoints(stage)
	local exitZ = waypoints[#waypoints].Z
	buildPathDetail(kind, waypoints)
	buildBorder(kind, minX, maxX, minZ, maxZ, exitZ)
	local base = -0.8 -- top of the sunken outer surround

	if kind == "garden" then
		for i, t in { { minX - 9, minZ - 8, 1.3 }, { minX + 6, minZ - 9, 1.1 }, { maxX - 12, minZ - 9, 1.4 }, { minX - 10, maxZ + 8, 1.2 }, { minX + 12, maxZ + 9, 1.3 }, { maxX - 8, maxZ + 8, 1.1 }, { minX - 11, 0, 1.2 } } do
			leafyTree(Vector3.new(t[1], base, t[2]), t[3], i)
		end
		hedge(Vector3.new(minX + 14, base, minZ - 5), 12, true)
		hedge(Vector3.new(minX + 4, base, maxZ + 5), 10, true)
		hedge(Vector3.new(minX - 5, base, minZ + 10), 8, false)
		flowerBed(Vector3.new(maxX - 4, base, minZ - 5), true, 1)
		flowerBed(Vector3.new(maxX - 2, base, maxZ + 5), true, 2)
		for _, l in { { minX - 5, minZ - 5 }, { maxX + 5, minZ - 5 }, { minX - 5, maxZ + 5 }, { maxX + 5, maxZ + 5 }, { minX + 20, minZ - 5 }, { minX + 20, maxZ + 5 } } do
			lampPost(Vector3.new(l[1], base, l[2]))
		end
		parkBench(Vector3.new(minX + 26, base, minZ - 5.5), 0)
		parkBench(Vector3.new(minX + 26, base, maxZ + 5.5), math.pi)
		-- Grand stone steps up to the concert hall entrance.
		for i = 0, 2 do
			decoPart({ Name = "HallStep", Size = Vector3.new(1.6, 0.4 + i * 0.4, 14 - i * 1.5), Position = Vector3.new(maxX + 3.2 + i * 1.6, base + (0.4 + i * 0.4) / 2 + 0.8 - i * 0.0, exitZ), Color = Color3.fromRGB(214, 206, 188), Material = Enum.Material.Limestone })
		end
	elseif kind == "lobby" then
		-- Inlaid marble border strips just inside the board edge.
		local inlay = Color3.fromRGB(40, 30, 26)
		decoPart({ Name = "InlayN", Size = Vector3.new(maxX - minX, 0.04, 0.5), Position = Vector3.new(0, 0.02, minZ + 1), Color = inlay, Material = Enum.Material.Marble, CastShadow = false })
		decoPart({ Name = "InlayS", Size = Vector3.new(maxX - minX, 0.04, 0.5), Position = Vector3.new(0, 0.02, maxZ - 1), Color = inlay, Material = Enum.Material.Marble, CastShadow = false })
		-- Fluted columns with plinths and capitals along the back wall.
		for i = -3, 3 do
			local x = i * 7
			local z = minZ - 5.5
			decoPart({ Name = "ColumnPlinth", Size = Vector3.new(2.6, 0.8, 2.6), Position = Vector3.new(x, base + 0.4, z), Color = Color3.fromRGB(226, 220, 208), Material = Enum.Material.Marble })
			decoCylinder("FlutedColumn", Vector3.new(x, base + 6, z), 10.4, 1.8, Color3.fromRGB(236, 230, 218), Enum.Material.Marble)
			decoPart({ Name = "ColumnCapital", Size = Vector3.new(2.6, 0.7, 2.6), Position = Vector3.new(x, base + 11.5, z), Color = Color3.fromRGB(226, 220, 208), Material = Enum.Material.Marble })
		end
		-- Brass stanchions with velvet ropes near the entrance side.
		for k = 0, 3 do
			local z = maxZ + 4 + k * 0
			local x = minX + 4 + k * 5
			decoCylinder("StanchionBase", Vector3.new(x, base + 0.1, z), 0.2, 1.1, P.GoldMuted, Enum.Material.Metal)
			decoCylinder("Stanchion", Vector3.new(x, base + 1.6, z), 3, 0.25, P.GoldMuted, Enum.Material.Metal)
			decoBall({ Name = "StanchionTop", Size = Vector3.new(0.5, 0.5, 0.5), Position = Vector3.new(x, base + 3.2, z), Color = P.GoldLight, Material = Enum.Material.Metal })
			if k < 3 then
				local rope = decoPart({ Name = "VelvetRope", Size = Vector3.new(4.6, 0.22, 0.22), Position = Vector3.new(x + 2.5, base + 2.6, z), Color = P.Crimson, Material = Enum.Material.Fabric })
				rope.Parent = world
			end
		end
		-- Ticket booth and framed posters on the side.
		decoPart({ Name = "TicketBooth", Size = Vector3.new(5, 6, 4), Position = Vector3.new(minX - 7, base + 3, maxZ - 6), Color = Color3.fromRGB(92, 56, 32), Material = Enum.Material.Wood })
		decoPart({ Name = "TicketWindow", Size = Vector3.new(0.2, 2.4, 2.6), Position = Vector3.new(minX - 4.4, base + 3.8, maxZ - 6), Color = Color3.fromRGB(200, 220, 230), Material = Enum.Material.Glass, Transparency = 0.4 })
		decoPart({ Name = "TicketCounter", Size = Vector3.new(1, 0.3, 4.4), Position = Vector3.new(minX - 4.2, base + 2.6, maxZ - 6), Color = P.GoldMuted, Material = Enum.Material.Metal })
		for i, z in { minZ + 6, 0, maxZ - 8 } do
			decoPart({ Name = "PosterFrame", Size = Vector3.new(0.3, 5, 3.6), Position = Vector3.new(minX - 3.9, 5.5, z), Color = P.GoldMuted, Material = Enum.Material.Metal })
			decoPart({ Name = "Poster", Size = Vector3.new(0.1, 4.4, 3), Position = Vector3.new(minX - 3.7, 5.5, z), Color = if i % 2 == 0 then P.Wine else Color3.fromRGB(40, 50, 80), Material = Enum.Material.SmoothPlastic })
		end
		for _, z in { minZ - 1.9, } do
			for i = -2, 2 do
				local sconce = decoPart({ Name = "Sconce", Size = Vector3.new(0.5, 0.9, 0.5), Position = Vector3.new(i * 10, 7, z), Color = Color3.fromRGB(255, 214, 130), Material = Enum.Material.Neon })
				lampLight(sconce, Color3.fromRGB(255, 206, 140), 1.2, 12)
			end
		end
	elseif kind == "backstage" then
		-- Flight cases with silver corner hardware.
		for i, c in { { minX - 7, minZ + 4 }, { minX - 7, minZ + 8 }, { minX - 7, maxZ - 4 }, { maxX + 14, minZ + 2 } } do
			local x, z = c[1], c[2]
			decoPart({ Name = "FlightCase", Size = Vector3.new(3.4, 2.6, 2.6), Position = Vector3.new(x, base + 1.3 + (if i == 2 then 2.6 else 0), z), Color = Color3.fromRGB(24, 24, 26), Material = Enum.Material.SmoothPlastic })
			for _, sx in { -1, 1 } do
				for _, sy in { -1, 1 } do
					decoPart({ Name = "CaseCorner", Size = Vector3.new(0.5, 0.5, 2.7), Position = Vector3.new(x + sx * 1.5, base + 1.3 + sy * 1.05 + (if i == 2 then 2.6 else 0), z), Color = Color3.fromRGB(190, 192, 198), Material = Enum.Material.Metal })
				end
			end
		end
		-- Music stands with sheet music.
		for _, m in { { minX + 8, maxZ + 5 }, { minX + 20, maxZ + 5 }, { minX + 32, maxZ + 5 } } do
			decoCylinder("StandPole", Vector3.new(m[1], base + 1.8, m[2]), 3.6, 0.15, Color3.fromRGB(30, 30, 32), Enum.Material.Metal)
			local desk = decoPart({ Name = "StandDesk", Size = Vector3.new(1.8, 0.1, 1.2), Color = Color3.fromRGB(30, 30, 32), Material = Enum.Material.Metal })
			desk.CFrame = CFrame.new(m[1], base + 3.7, m[2]) * CFrame.Angles(math.rad(-20), 0, 0)
			local sheet = decoPart({ Name = "SheetMusic", Size = Vector3.new(1.5, 0.04, 1), Color = P.Cream, Material = Enum.Material.SmoothPlastic })
			sheet.CFrame = desk.CFrame * CFrame.new(0, 0.08, 0)
		end
		-- Upright piano.
		decoPart({ Name = "Piano", Size = Vector3.new(5, 4.2, 2.2), Position = Vector3.new(maxX - 10, base + 2.1, minZ - 6), Color = Color3.fromRGB(20, 18, 18), Material = Enum.Material.Wood })
		decoPart({ Name = "PianoKeys", Size = Vector3.new(4.4, 0.2, 0.8), Position = Vector3.new(maxX - 10, base + 2.6, minZ - 4.6), Color = P.Cream, Material = Enum.Material.SmoothPlastic })
		-- Overhead lighting truss with warm cans along the back edge.
		decoPart({ Name = "Truss", Size = Vector3.new(maxX - minX + 10, 0.6, 0.6), Position = Vector3.new(0, 13, minZ - 4), Color = Color3.fromRGB(30, 30, 32), Material = Enum.Material.Metal })
		for i = -3, 3 do
			local can = decoCylinder("StageCan", Vector3.new(i * 7, 12.2, minZ - 4), 1.2, 0.9, Color3.fromRGB(40, 40, 44), Enum.Material.Metal)
			local lens = decoPart({ Name = "CanLens", Size = Vector3.new(0.7, 0.1, 0.7), Position = Vector3.new(i * 7, 11.55, minZ - 4), Color = Color3.fromRGB(255, 200, 120), Material = Enum.Material.Neon })
			lampLight(lens, Color3.fromRGB(255, 200, 130), 1, 16)
			local _ = can
		end
	elseif kind == "elevator" then
		-- Recessed elevator bays along the back.
		for i = -2, 2 do
			local x = i * 11
			local z = minZ - 6
			decoPart({ Name = "ElevatorBay", Size = Vector3.new(8, 12, 1.2), Position = Vector3.new(x, base + 6, z - 0.6), Color = Color3.fromRGB(52, 58, 68), Material = Enum.Material.DiamondPlate })
			for _, sx in { -1, 1 } do
				decoPart({ Name = "BayDoor", Size = Vector3.new(3.2, 9, 0.3), Position = Vector3.new(x + sx * 1.65, base + 4.5, z + 0.1), Color = Color3.fromRGB(176, 182, 192), Material = Enum.Material.Metal, Reflectance = 0.25 })
			end
			decoPart({ Name = "BayFrame", Size = Vector3.new(8.4, 0.5, 0.6), Position = Vector3.new(x, base + 9.3, z + 0.2), Color = Color3.fromRGB(184, 146, 78), Material = Enum.Material.Metal })
			decoPart({ Name = "FloorIndicator", Size = Vector3.new(2.2, 0.9, 0.2), Position = Vector3.new(x, base + 10.4, z + 0.2), Color = Color3.fromRGB(255, 184, 80), Material = Enum.Material.Neon })
			if i < 2 then
				decoCylinder("CallPillar", Vector3.new(x + 5.5, base + 1.8, z + 1.5), 3.6, 0.7, Color3.fromRGB(184, 146, 78), Enum.Material.Metal)
				decoPart({ Name = "CallButton", Size = Vector3.new(0.3, 0.3, 0.1), Position = Vector3.new(x + 5.5, base + 3.0, z + 1.9), Color = P.GoldLight, Material = Enum.Material.Neon })
			end
		end
		-- Palms in chunky planters and waiting benches on the sides.
		for _, p in { { minX - 7, maxZ - 2 }, { minX - 7, minZ + 8 }, { maxX + 14, maxZ - 4 } } do
			decoPart({ Name = "PalmPlanter", Size = Vector3.new(2.6, 1.8, 2.6), Position = Vector3.new(p[1], base + 0.9, p[2]), Color = Color3.fromRGB(70, 74, 82), Material = Enum.Material.Concrete })
			decoCylinder("PalmTrunk", Vector3.new(p[1], base + 4, p[2]), 4.5, 0.6, Color3.fromRGB(110, 80, 50), Enum.Material.Wood)
			for k = 0, 5 do
				local a = k * math.pi / 3
				local frond = decoPart({ Name = "PalmFrond", Size = Vector3.new(3.2, 0.15, 0.8), Color = Color3.fromRGB(52, 120, 60), Material = Enum.Material.LeafyGrass })
				frond.CFrame = CFrame.new(p[1], base + 6.3, p[2]) * CFrame.Angles(0, a, 0) * CFrame.new(1.6, 0, 0) * CFrame.Angles(0, 0, math.rad(-18))
			end
		end
		for _, b in { { maxX + 14, 2 }, { maxX + 14, 8 } } do
			decoPart({ Name = "WaitingBench", Size = Vector3.new(1.8, 0.5, 5), Position = Vector3.new(b[1], base + 1.2, b[2]), Color = Color3.fromRGB(60, 50, 46), Material = Enum.Material.Leather })
			decoPart({ Name = "BenchBase", Size = Vector3.new(1.4, 1, 4.4), Position = Vector3.new(b[1], base + 0.5, b[2]), Color = Color3.fromRGB(150, 152, 158), Material = Enum.Material.Metal })
		end
	elseif kind == "stage" then
		-- Stage 5: oak stage feel, footlights, proscenium curtains, risers, podium, seating.
		for i = 0, 11 do
			local x = minX + 2 + i * 4
			local foot = decoPart({ Name = "Footlight", Size = Vector3.new(1.2, 0.5, 0.8), Position = Vector3.new(x, base + 0.25, maxZ + 3.2), Color = Color3.fromRGB(255, 206, 120), Material = Enum.Material.Neon })
			if i % 3 == 0 then
				lampLight(foot, Color3.fromRGB(255, 200, 120), 1, 12)
			end
		end
		decoPart({ Name = "ApronTrim", Size = Vector3.new(maxX - minX + 2, 0.3, 0.5), Position = Vector3.new(0, base + 0.15, maxZ + 2.2), Color = Color3.fromRGB(206, 162, 60), Material = Enum.Material.Metal })
		-- Proscenium curtains and arch behind the back edge.
		for i = -10, 10 do
			decoPart({ Name = "ProsceniumPleat", Size = Vector3.new(2.3, 16, if i % 2 == 0 then 1.4 else 0.9), Position = Vector3.new(i * 2.4, base + 8, minZ - 6), Color = if i % 2 == 0 then Color3.fromRGB(112, 18, 36) else Color3.fromRGB(82, 12, 26), Material = Enum.Material.Fabric })
		end
		decoPart({ Name = "ProsceniumArch", Size = Vector3.new(54, 2.2, 2.4), Position = Vector3.new(0, base + 16.5, minZ - 5.6), Color = Color3.fromRGB(92, 58, 30), Material = Enum.Material.Wood })
		decoPart({ Name = "ArchTrim", Size = Vector3.new(54, 0.4, 2.6), Position = Vector3.new(0, base + 15.2, minZ - 5.6), Color = P.GoldLight, Material = Enum.Material.Metal })
		for _, sx in { -1, 1 } do
			decoPart({ Name = "TieBack", Size = Vector3.new(1.2, 0.5, 2), Position = Vector3.new(sx * 22, base + 6, minZ - 5), Color = P.GoldLight, Material = Enum.Material.Fabric })
		end
		-- Tiered choir risers and conductor podium near the goal, outside the board.
		for i = 0, 2 do
			decoPart({ Name = "ChoirRiser", Size = Vector3.new(3, 0.6 + i * 0.6, 16 - i * 3), Position = Vector3.new(maxX + 9 + i * 3, base + (0.6 + i * 0.6) / 2, exitZ), Color = Color3.fromRGB(110, 72, 40), Material = Enum.Material.WoodPlanks })
		end
		decoCylinder("Podium", Vector3.new(maxX + 5.5, base + 0.5, exitZ + 9), 1, 3, Color3.fromRGB(70, 44, 26), Enum.Material.Wood)
		decoPart({ Name = "MusicStandTop", Size = Vector3.new(1.6, 0.1, 1.1), Position = Vector3.new(maxX + 5.5, base + 3.2, exitZ + 9), Color = Color3.fromRGB(30, 28, 28), Material = Enum.Material.Metal })
		-- Stepped velvet seating rows in the auditorium, in front of the stage.
		for _, sx in { -1, 1 } do
			for row = 0, 6 do
				local z = maxZ + 8 + row * 5
				decoPart({ Name = "SeatRow", Size = Vector3.new(24, 1.6 + row * 0.35, 2.2), Position = Vector3.new(sx * 20, base + (1.6 + row * 0.35) / 2, z), Color = Color3.fromRGB(120, 24, 44), Material = Enum.Material.Fabric })
				decoPart({ Name = "SeatBack", Size = Vector3.new(24, 1.8, 0.5), Position = Vector3.new(sx * 20, base + 1.6 + row * 0.35 + 0.6, z + 1.1), Color = Color3.fromRGB(92, 16, 34), Material = Enum.Material.Fabric })
			end
		end
	elseif string.sub(kind, 1, 6) == "carol_" then
		-- Victorian streetlamps / candles ringing the 3x Carol stage perimeter (all CanQuery=false).
		local glow = if kind == "carol_marley" or kind == "carol_corridor" then Color3.fromRGB(126, 240, 182) else Color3.fromRGB(255, 218, 134)
		for _, lx in { minX - 5, minX + 24, 0, maxX - 24, maxX + 5 } do
			for _, lz in { minZ - 5, maxZ + 5 } do
				decoCylinder("CarolLampPost", Vector3.new(lx, base + 2.6, lz), 5.2, 0.36, Color3.fromRGB(30, 34, 38), Enum.Material.Metal)
				local bulb = decoPart({ Name = "CarolLampGlass", Size = Vector3.new(0.9, 1.0, 0.9), Position = Vector3.new(lx, base + 5.6, lz), Color = glow, Material = Enum.Material.Neon })
				if lx == 0 then
					lampLight(bulb, glow, 1.4, 24)
				end
			end
		end
		-- Signature perimeter set piece per Carol Act I story beat.
		if kind == "carol_square" or kind == "carol_country" or kind == "carol_finale" then
			for _, px in { minX - 10, minX + 16, maxX - 16, maxX + 10 } do
				decoCylinder("CarolPineTrunk", Vector3.new(px, base + 2.4, minZ - 10), 4.8, 1.0, P.Bark, Enum.Material.Wood)
				decoBall({ Name = "CarolPineCrown", Size = Vector3.new(6.5, 6.0, 6.5), Position = Vector3.new(px, base + 6.5, minZ - 10), Color = Color3.fromRGB(38, 78, 56), Material = Enum.Material.Grass })
				decoBall({ Name = "CarolPineSnow", Size = Vector3.new(5.4, 2.0, 5.4), Position = Vector3.new(px, base + 8.8, minZ - 10), Color = Color3.fromRGB(238, 244, 250), Material = Enum.Material.Snow })
			end
			if kind == "carol_finale" then
				-- Glowing Victorian cottages along the northern lane for the Act I Finale.
				for _, cx in { -28, 0, 28 } do
					decoPart({ Name = "CarolCottage", Size = Vector3.new(12, 8, 8), Position = Vector3.new(cx, base + 4, minZ - 13), Color = Color3.fromRGB(142, 86, 66), Material = Enum.Material.Brick })
					decoPart({ Name = "CottageRoof", Size = Vector3.new(13, 1.8, 9), Position = Vector3.new(cx, base + 8.8, minZ - 13), Color = Color3.fromRGB(236, 242, 248), Material = Enum.Material.Snow })
					decoPart({ Name = "CottageWindow", Size = Vector3.new(3.2, 2.4, 0.4), Position = Vector3.new(cx, base + 4.4, minZ - 8.9), Color = Color3.fromRGB(255, 218, 126), Material = Enum.Material.Neon })
				end
			end
		elseif kind == "carol_marley" or kind == "carol_corridor" then
			-- Spectral floating chain arches behind the stage.
			for _, cx in { -30, -10, 10, 30 } do
				decoPart({ Name = "GhostDoor", Size = Vector3.new(5.5, 9.0, 1.0), Position = Vector3.new(cx, base + 4.5, minZ - 4.5), Color = Color3.fromRGB(48, 52, 58), Material = Enum.Material.Metal })
				decoPart({ Name = "GhostLock", Size = Vector3.new(1.5, 1.8, 0.6), Position = Vector3.new(cx, base + 4.8, minZ - 3.9), Color = Color3.fromRGB(122, 240, 180), Material = Enum.Material.Neon })
			end
		elseif kind == "carol_bedchamber" or kind == "carol_hearth" or kind == "carol_fezziwig" or kind == "carol_parlor" then
			-- Grand Victorian hearth / chandelier centerpiece along the back wall.
			decoPart({ Name = "VictorianHearth", Size = Vector3.new(12, 8.5, 2.8), Position = Vector3.new(0, base + 4.25, minZ - 5.2), Color = Color3.fromRGB(116, 74, 54), Material = Enum.Material.Brick })
			decoPart({ Name = "HearthFire", Size = Vector3.new(5.4, 3.6, 1.2), Position = Vector3.new(0, base + 2.2, minZ - 3.9), Color = Color3.fromRGB(255, 152, 56), Material = Enum.Material.Neon })
			decoPart({ Name = "HearthMantel", Size = Vector3.new(13.2, 0.9, 3.4), Position = Vector3.new(0, base + 8.6, minZ - 5.0), Color = Color3.fromRGB(214, 174, 78), Material = Enum.Material.Wood })
		elseif kind == "carol_market" then
			-- Festive market stalls along the upper avenue.
			for _, sx in { -32, -10, 12, 34 } do
				decoPart({ Name = "MarketStall", Size = Vector3.new(9, 4.5, 4.5), Position = Vector3.new(sx, base + 2.25, minZ - 9), Color = Color3.fromRGB(136, 86, 52), Material = Enum.Material.Wood })
				decoPart({ Name = "MarketCanopy", Size = Vector3.new(9.6, 0.8, 5.2), Position = Vector3.new(sx, base + 5.6, minZ - 9), Color = if sx < 0 then Color3.fromRGB(184, 42, 50) else Color3.fromRGB(40, 112, 64), Material = Enum.Material.Fabric })
			end
		elseif kind == "carol_rooftops" then
			-- Brick rooftop chimneys silhouetted along the starry ridge.
			for _, rx in { -36, -12, 12, 36 } do
				decoPart({ Name = "RidgeChimney", Size = Vector3.new(4.2, 9.5, 4.2), Position = Vector3.new(rx, base + 4.75, minZ - 9.5), Color = Color3.fromRGB(128, 66, 54), Material = Enum.Material.Brick })
				decoPart({ Name = "RidgeSnow", Size = Vector3.new(4.6, 0.6, 4.6), Position = Vector3.new(rx, base + 9.7, minZ - 9.5), Color = Color3.fromRGB(234, 242, 250), Material = Enum.Material.Snow })
			end
		elseif kind == "carol_clocktower" then
			-- Towering stone clocktower and illuminated midnight clockface behind the board.
			decoPart({ Name = "ClockTowerBase", Size = Vector3.new(14, 24, 10), Position = Vector3.new(0, base + 12, minZ - 12), Color = Color3.fromRGB(70, 76, 90), Material = Enum.Material.Slate })
			decoPart({ Name = "ClockFace", Size = Vector3.new(7.5, 7.5, 0.6), Position = Vector3.new(0, base + 17, minZ - 6.8), Color = Color3.fromRGB(252, 236, 178), Material = Enum.Material.Neon })
			decoPart({ Name = "ClockSpire", Size = Vector3.new(9, 7, 9), Position = Vector3.new(0, base + 27.5, minZ - 12), Color = Color3.fromRGB(48, 52, 64), Material = Enum.Material.Metal })
		elseif kind == "carol_future_arch" or kind == "carol_graveyard" or kind == "carol_three_spirits" then
			-- Dark iron archway and monument headstones beyond the north border.
			for _, sx in { -16, 16 } do
				decoPart({ Name = "IronArchPillar", Size = Vector3.new(3.2, 13, 3.2), Position = Vector3.new(sx, base + 6.5, minZ - 10), Color = Color3.fromRGB(42, 44, 56), Material = Enum.Material.Slate })
			end
			decoPart({ Name = "IronArchBeam", Size = Vector3.new(36, 2.2, 3.4), Position = Vector3.new(0, base + 13.5, minZ - 10), Color = Color3.fromRGB(36, 38, 48), Material = Enum.Material.Metal })
			if kind == "carol_three_spirits" then
				decoPart({ Name = "ScroogeHeadstone", Size = Vector3.new(6.5, 9.5, 2.2), Position = Vector3.new(0, base + 4.75, minZ - 12), Color = Color3.fromRGB(98, 106, 122), Material = Enum.Material.Slate })
				local sCols = { Color3.fromRGB(246, 206, 92), Color3.fromRGB(86, 214, 146), Color3.fromRGB(168, 114, 232) }
				for si, sx in { -11, 0, 11 } do
					decoBall({ Name = "SpiritOrb", Size = Vector3.new(2.8, 2.8, 2.8), Position = Vector3.new(sx, base + 10.5, minZ - 8.5), Color = sCols[si], Material = Enum.Material.Neon })
				end
			end
		elseif kind == "carol_cathedral" then
			-- Act II Finale: starlit cathedral facade, choral riser stage, and Northern Star.
			decoPart({ Name = "CathedralNave", Size = Vector3.new(44, 18, 8), Position = Vector3.new(0, base + 9, minZ - 13), Color = Color3.fromRGB(198, 206, 222), Material = Enum.Material.Limestone })
			for _, sx in { -22, 22 } do
				decoPart({ Name = "CathedralSpire", Size = Vector3.new(7, 26, 7), Position = Vector3.new(sx, base + 13, minZ - 13), Color = Color3.fromRGB(184, 194, 212), Material = Enum.Material.Limestone })
			end
			decoPart({ Name = "RoseWindow", Size = Vector3.new(6.8, 6.8, 0.6), Position = Vector3.new(0, base + 11.5, minZ - 8.8), Color = Color3.fromRGB(255, 226, 140), Material = Enum.Material.Neon })
			decoBall({ Name = "NorthernStar", Size = Vector3.new(4.2, 4.2, 4.2), Position = Vector3.new(0, base + 24, minZ - 13), Color = Color3.fromRGB(255, 242, 186), Material = Enum.Material.Neon })
			for r = 1, 3 do
				decoPart({ Name = "FinaleRiser" .. r, Size = Vector3.new(26, 0.7, 2.2), Position = Vector3.new(0, base + r * 0.75, minZ - 6 - r * 1.6), Color = Color3.fromRGB(132, 40, 48), Material = Enum.Material.Wood })
			end
		elseif kind == "carol_poulterer" or kind == "carol_feast" then
			-- Sunlit poulterer's shopfront / festive Christmas feast hall with golden bells.
			for _, sx in { -28, 0, 28 } do
				decoPart({ Name = "FeastHall", Size = Vector3.new(13, 8.5, 5), Position = Vector3.new(sx, base + 4.25, minZ - 10), Color = Color3.fromRGB(154, 72, 60), Material = Enum.Material.Brick })
				decoPart({ Name = "FeastRoof", Size = Vector3.new(14, 1.5, 6), Position = Vector3.new(sx, base + 9.2, minZ - 10), Color = Color3.fromRGB(240, 246, 252), Material = Enum.Material.Snow })
				decoBall({ Name = "FeastBell", Size = Vector3.new(2.0, 2.0, 2.0), Position = Vector3.new(sx, base + 7.2, minZ - 7.1), Color = Color3.fromRGB(248, 210, 88), Material = Enum.Material.Metal })
			end
		else
			-- Victorian brick facades / carriage archway along the back streetfront.
			for _, bx in { -30, 0, 30 } do
				decoPart({ Name = "StreetFacade", Size = Vector3.new(14, 9, 4), Position = Vector3.new(bx, base + 4.5, minZ - 10), Color = Color3.fromRGB(122, 82, 64), Material = Enum.Material.Brick })
				decoPart({ Name = "FacadeWindow", Size = Vector3.new(3.6, 3.0, 0.4), Position = Vector3.new(bx, base + 5.0, minZ - 7.9), Color = Color3.fromRGB(255, 214, 132), Material = Enum.Material.Neon })
			end
		end
	end
end

-- Track landmarks: a spawn beacon at the first waypoint and a Home Base gate at the last,
-- built on every map. All parts are anchored, non-colliding, and lifted above the path top.
local LANDMARK_BASE_Y = Config.PathTop + 0.06

local function flatDir(from: Vector3, to: Vector3): Vector3
	local d = Vector3.new(to.X - from.X, 0, to.Z - from.Z)
	if d.Magnitude < 0.001 then
		return Vector3.xAxis
	end
	return d.Unit
end

local function buildTrackStartBeacon(waypoints: { Vector3 })
	local start = waypoints[1]
	local dir = flatDir(start, waypoints[2])
	local beacon = Instance.new("Model")
	beacon.Name = "TrackStartBeacon"
	local cf = CFrame.lookAt(Vector3.new(start.X, LANDMARK_BASE_Y, start.Z), Vector3.new(start.X, LANDMARK_BASE_Y, start.Z) + dir)
	local ring = uprightCylinder({
		Name = "BeaconRing",
		Height = 0.12,
		Diameter = Config.PathWidth + 1.6,
		CFrame = cf * CFrame.new(0, 0.06, 0),
		Color = Color3.fromRGB(120, 220, 255),
		Material = Enum.Material.Neon,
		Transparency = 0.15,
	}, beacon)
	local light = Instance.new("PointLight")
	light.Name = "BeaconLight"
	light.Color = Color3.fromRGB(150, 225, 255)
	light.Brightness = 2.2
	light.Range = 16
	light.Parent = ring
	-- Soft upward light beam, thin so it never hides the board from above.
	local beam = uprightCylinder({
		Name = "BeaconBeam",
		Height = 9,
		Diameter = 1.1,
		CFrame = cf * CFrame.new(0, 4.5, 0),
		Color = Color3.fromRGB(160, 230, 255),
		Material = Enum.Material.Neon,
		Transparency = 0.72,
	}, beacon)
	pcall(function()
		local sparkle = Instance.new("ParticleEmitter")
		sparkle.Name = "BeaconSparkle"
		sparkle.Color = ColorSequence.new(Color3.fromRGB(190, 240, 255))
		sparkle.LightEmission = 1
		sparkle.Rate = 6
		sparkle.Lifetime = NumberRange.new(1.2, 1.8)
		sparkle.Speed = NumberRange.new(1.5, 2.5)
		sparkle.Size = NumberSequence.new(0.35)
		sparkle.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.2), NumberSequenceKeypoint.new(1, 1) })
		sparkle.Parent = beam
	end)
	-- Chevron arrows on the path pointing down the track.
	for i = 0, 1 do
		for _, side in { -1, 1 } do
			local arm = part({
				Name = "BeaconChevron",
				Size = Vector3.new(0.45, 0.08, 1.7),
				Color = Color3.fromRGB(255, 226, 120),
				Material = Enum.Material.Neon,
			}, beacon)
			arm.CFrame = cf * CFrame.new(side * 0.55, 0.17, 1.6 + i * 1.5) * CFrame.Angles(0, side * math.rad(40), 0)
		end
	end
	beacon.Parent = world
end

local function buildHomeBaseGate(waypoints: { Vector3 })
	local last = waypoints[#waypoints]
	local dir = flatDir(waypoints[#waypoints - 1], last)
	local gate = Instance.new("Model")
	gate.Name = "HomeBaseGate"
	local cf = CFrame.lookAt(Vector3.new(last.X, LANDMARK_BASE_Y, last.Z), Vector3.new(last.X, LANDMARK_BASE_Y, last.Z) + dir)
	local crimson = P.Crimson
	local gold = P.GoldLight
	local halfSpan = Config.PathWidth / 2 + 1.1
	part({
		Name = "GateThreshold",
		Size = Vector3.new(halfSpan * 2 + 1.2, 0.1, 2.2),
		CFrame = cf * CFrame.new(0, 0.05, 0),
		Color = gold,
		Material = Enum.Material.Marble,
	}, gate)
	for _, side in { -1, 1 } do
		uprightCylinder({
			Name = "GatePillar",
			Height = 7.2,
			Diameter = 1.3,
			CFrame = cf * CFrame.new(side * halfSpan, 3.6, 0),
			Color = crimson,
			Material = Enum.Material.Marble,
		}, gate)
		uprightCylinder({
			Name = "GatePillarCap",
			Height = 0.4,
			Diameter = 1.7,
			CFrame = cf * CFrame.new(side * halfSpan, 7.4, 0),
			Color = gold,
			Material = Enum.Material.Metal,
		}, gate)
		local lantern = part({
			Name = "GateLantern",
			Size = Vector3.new(0.7, 0.9, 0.7),
			CFrame = cf * CFrame.new(side * halfSpan, 8.05, 0),
			Color = Color3.fromRGB(255, 214, 130),
			Material = Enum.Material.Neon,
		}, gate)
		local glow = Instance.new("PointLight")
		glow.Name = "GateLanternLight"
		glow.Color = Color3.fromRGB(255, 214, 130)
		glow.Brightness = 1.6
		glow.Range = 10
		glow.Parent = lantern
	end
	part({
		Name = "GateLintel",
		Size = Vector3.new(halfSpan * 2 + 1.8, 0.9, 1.2),
		CFrame = cf * CFrame.new(0, 8.0, 0),
		Color = gold,
		Material = Enum.Material.Metal,
	}, gate)
	-- Double stage doors set just past the gate, behind the banner line.
	for _, side in { -1, 1 } do
		part({
			Name = "GateDoor",
			Size = Vector3.new(halfSpan - 0.4, 6.2, 0.3),
			CFrame = cf * CFrame.new(side * (halfSpan - 0.4) / 2, 3.1, 0.9),
			Color = Color3.fromRGB(92, 52, 30),
			Material = Enum.Material.Wood,
		}, gate)
	end
	local banner = part({
		Name = "GateBanner",
		Size = Vector3.new(halfSpan * 2 - 0.6, 2.6, 0.12),
		CFrame = cf * CFrame.new(0, 6.2, -0.5),
		Color = crimson,
		Material = Enum.Material.Fabric,
	}, gate)
	for _, face in { Enum.NormalId.Front, Enum.NormalId.Back } do
		local gui = Instance.new("SurfaceGui")
		gui.Name = "GateBannerText"
		gui.Face = face
		gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
		gui.PixelsPerStud = 40
		gui.LightInfluence = 0
		local text = Instance.new("TextLabel")
		text.Size = UDim2.fromScale(1, 1)
		text.BackgroundTransparency = 1
		text.Font = Enum.Font.GothamBold
		text.TextScaled = true
		text.TextColor3 = gold
		text.Text = "HOME BASE"
		text.Parent = gui
		gui.Parent = banner
	end
	gate.Parent = world
end

-- Banner-matched perimeter landmarks. Every prop sits outside the playable board,
-- is anchored, non-colliding, and ignored by raycasts. Keyed by Levels.BannerSlugForStage.
local function buildBannerScenery(slug: string, stageIndex: number, minX: number, maxX: number, minZ: number, maxZ: number, indoor: boolean)
	local folder = Instance.new("Folder")
	folder.Name = "BannerScenery"
	folder:SetAttribute("BannerSlug", slug)
	folder:SetAttribute("StageIndex", stageIndex)
	folder.Parent = world
	local base = -0.8
	local backZ = if indoor then minZ - 8 else minZ - 6.5
	local leftX = minX - 9
	local rightX = maxX + 5.5

	local function put(props: { [string]: any }): BasePart
		local className = props.Class or "Part"
		props.Class = nil
		local p = Instance.new(className) :: BasePart
		p.Anchored = true
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.TopSurface = Enum.SurfaceType.Smooth
		p.BottomSurface = Enum.SurfaceType.Smooth
		p.Material = Enum.Material.SmoothPlastic
		for key, value in props do
			(p :: any)[key] = value
		end
		p.Parent = folder
		return p
	end

	local function box(name: string, size: Vector3, pos: Vector3, color: Color3, mat: Enum.Material?, cf: CFrame?): BasePart
		local props: { [string]: any } = { Name = name, Size = size, Color = color, Material = mat or Enum.Material.SmoothPlastic }
		if cf then
			props.CFrame = cf
		else
			props.Position = pos
		end
		return put(props)
	end

	local function ball(name: string, size: Vector3, pos: Vector3, color: Color3, mat: Enum.Material?): BasePart
		return put({ Name = name, Shape = Enum.PartType.Ball, Size = size, Position = pos, Color = color, Material = mat or Enum.Material.SmoothPlastic })
	end

	local function cyl(name: string, pos: Vector3, height: number, diameter: number, color: Color3, mat: Enum.Material?): BasePart
		local p = put({ Name = name, Shape = Enum.PartType.Cylinder, Size = Vector3.new(height, diameter, diameter), Color = color, Material = mat or Enum.Material.SmoothPlastic })
		p.CFrame = CFrame.new(pos) * CFrame.Angles(0, 0, math.rad(90))
		return p
	end

	-- Flat disc facing the camera side (+Z), used for clock faces and floor dials.
	local function disc(name: string, pos: Vector3, thickness: number, diameter: number, color: Color3, mat: Enum.Material?): BasePart
		local p = put({ Name = name, Shape = Enum.PartType.Cylinder, Size = Vector3.new(thickness, diameter, diameter), Color = color, Material = mat or Enum.Material.SmoothPlastic })
		p.CFrame = CFrame.new(pos) * CFrame.Angles(0, math.rad(90), 0)
		return p
	end

	local function glow(parent: BasePart, color: Color3, brightness: number, range: number)
		local light = Instance.new("PointLight")
		light.Color = color
		light.Brightness = brightness
		light.Range = range
		light.Shadows = false
		light:SetAttribute("BannerFx", true)
		light.Parent = parent
	end

	local function sparkle(parent: BasePart, color: Color3)
		local s = Instance.new("Sparkles")
		s.SparkleColor = color
		s:SetAttribute("BannerFx", true)
		s.Parent = parent
	end

	local brick = Color3.fromRGB(168, 62, 48)
	local brickDark = Color3.fromRGB(132, 46, 38)
	local ivy = Color3.fromRGB(62, 132, 52)
	local cream = Color3.fromRGB(246, 238, 214)
	local gold = Color3.fromRGB(226, 178, 64)
	local goldLight = Color3.fromRGB(248, 214, 110)
	local iron = Color3.fromRGB(32, 36, 40)
	local snow = Color3.fromRGB(238, 244, 250)
	local warm = Color3.fromRGB(255, 206, 110)
	local mahogany = Color3.fromRGB(104, 58, 34)
	local crimson = Color3.fromRGB(150, 24, 42)

	local function ticks(name: string, center: Vector3, radius: number, count: number, color: Color3)
		for i = 0, count - 1 do
			local a = i * math.pi * 2 / count
			local tick = box(name, Vector3.new(0.22, 0.7, 0.16), Vector3.zero, color, Enum.Material.SmoothPlastic)
			tick.CFrame = CFrame.new(center + Vector3.new(math.sin(a) * radius, math.cos(a) * radius, 0)) * CFrame.Angles(0, 0, -a)
		end
	end

	if slug == "lawn" then
		-- Brick clock-tower hall behind the far edge of the lawn.
		local tx = 6
		box("ClockHall", Vector3.new(30, 12, 7), Vector3.new(tx, base + 6, backZ - 3), brick, Enum.Material.Brick)
		box("ClockHallRoof", Vector3.new(32, 1.4, 8.4), Vector3.new(tx, base + 12.6, backZ - 3), Color3.fromRGB(150, 52, 44), Enum.Material.Slate)
		for _, wx in { -8, -3, 3, 8 } do
			box("ClockHallWindow", Vector3.new(2.4, 4.2, 0.3), Vector3.new(tx + wx, base + 6.2, backZ + 0.7), Color3.fromRGB(150, 196, 226), Enum.Material.Glass)
		end
		box("ClockTower", Vector3.new(8, 24, 8), Vector3.new(tx, base + 12, backZ - 3), brick, Enum.Material.Brick)
		box("ClockTowerBand", Vector3.new(8.8, 0.8, 8.8), Vector3.new(tx, base + 16.2, backZ - 3), cream, Enum.Material.Limestone)
		box("ClockTowerBand2", Vector3.new(8.8, 0.8, 8.8), Vector3.new(tx, base + 23.2, backZ - 3), cream, Enum.Material.Limestone)
		disc("ClockFace", Vector3.new(tx, base + 19.8, backZ + 1.2), 0.4, 5.2, cream, Enum.Material.SmoothPlastic)
		ticks("ClockTick", Vector3.new(tx, base + 19.8, backZ + 1.5), 2.0, 12, iron)
		box("ClockHand", Vector3.new(0.25, 1.8, 0.14), Vector3.new(tx, base + 20.5, backZ + 1.5), iron)
		local roof = put({ Class = "WedgePart", Name = "ClockTowerRoof", Size = Vector3.new(9, 5, 4.6), Color = Color3.fromRGB(176, 48, 42), Material = Enum.Material.Slate })
		roof.CFrame = CFrame.new(tx, base + 26.5, backZ - 1.9)
		local roof2 = put({ Class = "WedgePart", Name = "ClockTowerRoof", Size = Vector3.new(9, 5, 4.6), Color = Color3.fromRGB(176, 48, 42), Material = Enum.Material.Slate })
		roof2.CFrame = CFrame.new(tx, base + 26.5, backZ - 4.1) * CFrame.Angles(0, math.pi, 0)
		-- Ivy-draped crimson brick entrance arch on the west approach, with iron gate piers.
		local az = 2
		for _, sz in { -1, 1 } do
			box("ArchPier", Vector3.new(3.2, 9, 3.2), Vector3.new(leftX - 2, base + 4.5, az + sz * 5), brick, Enum.Material.Brick)
			box("ArchPierCap", Vector3.new(3.8, 0.6, 3.8), Vector3.new(leftX - 2, base + 9.3, az + sz * 5), cream, Enum.Material.Limestone)
			box("GatePierIron", Vector3.new(0.5, 6, 0.5), Vector3.new(leftX + 0.2, base + 3, az + sz * 3.2), iron, Enum.Material.Metal)
		end
		for i = -4, 4 do
			local a = i / 4 * math.rad(80)
			local seg = box("ArchCrown", Vector3.new(3.2, 1.6, 2.2), Vector3.zero, brickDark, Enum.Material.Brick)
			seg.CFrame = CFrame.new(leftX - 2, base + 9.6 + math.cos(a) * 3.2, az + math.sin(a) * 5.2) * CFrame.Angles(-a, 0, 0)
		end
		for i = 0, 9 do
			local a = i / 9 * math.pi
			ball("ArchIvy", Vector3.new(1.6, 1.3, 1.6), Vector3.new(leftX - 0.6, base + 9.4 + math.sin(a) * 3.6, az - 5.4 + math.cos(a) * 0 + (i / 9) * 10.8 - 5.4), ivy, Enum.Material.Grass)
		end
		for _, sz in { -1, 1 } do
			for k = 0, 3 do
				ball("PierIvy", Vector3.new(1.3, 1.1, 1.3), Vector3.new(leftX - 0.4, base + 1.5 + k * 2, az + sz * 5 + 1.2), ivy, Enum.Material.Grass)
			end
		end
		for k = 0, 5 do
			box("IronGateBar", Vector3.new(0.18, 5.2, 0.18), Vector3.new(leftX + 0.2, base + 2.6, az - 2.6 + k * 1.04), iron, Enum.Material.Metal)
		end
		-- Manicured hedges and colorful flowerbeds.
		for _, h in { { minX + 8, maxZ + 5.5, 10 }, { minX + 26, maxZ + 5.5, 8 }, { maxX - 8, minZ - 5.5, 9 } } do
			box("BannerHedge", Vector3.new(h[3], 1.8, 2), Vector3.new(h[1], base + 0.9, h[2]), Color3.fromRGB(48, 112, 48), Enum.Material.Grass)
			ball("HedgeTop", Vector3.new(h[3] * 0.9, 1.2, 2.2), Vector3.new(h[1], base + 1.9, h[2]), Color3.fromRGB(70, 140, 60), Enum.Material.Grass)
		end
		local petals = { Color3.fromRGB(236, 84, 110), Color3.fromRGB(250, 206, 70), Color3.fromRGB(240, 240, 246), Color3.fromRGB(176, 110, 220) }
		for i, f in { { minX - 5.5, maxZ + 6 }, { maxX + 5.5, maxZ + 6 }, { minX + 16, minZ - 5.5 }, { maxX - 18, maxZ + 6 } } do
			box("BannerFlowerBed", Vector3.new(5, 0.5, 2.2), Vector3.new(f[1], base + 0.25, f[2]), Color3.fromRGB(92, 62, 40), Enum.Material.Ground)
			for k = 0, 3 do
				ball("BannerFlower", Vector3.new(0.9, 0.8, 0.9), Vector3.new(f[1] - 1.8 + k * 1.2, base + 0.8, f[2]), petals[(i + k) % 4 + 1], Enum.Material.SmoothPlastic)
			end
		end
	elseif slug == "lobby" then
		-- Mahogany wall arches along the back.
		for i = -2, 2 do
			local x = i * 11
			for _, sx in { -1, 1 } do
				box("MahoganyPier", Vector3.new(2.2, 13, 2.2), Vector3.new(x + sx * 4.4, base + 6.5, backZ), mahogany, Enum.Material.Wood)
			end
			for k = -3, 3 do
				local a = k / 3 * math.rad(78)
				local seg = box("MahoganyArch", Vector3.new(2.4, 1.5, 2.2), Vector3.zero, mahogany, Enum.Material.Wood)
				seg.CFrame = CFrame.new(x + math.sin(a) * 4.4, base + 13 + math.cos(a) * 2.6, backZ) * CFrame.Angles(0, 0, -a)
			end
			box("ArchPanel", Vector3.new(6.6, 12, 0.4), Vector3.new(x, base + 6, backZ - 1.2), Color3.fromRGB(214, 170, 112), Enum.Material.SmoothPlastic)
		end
		-- Grand golden chandelier suspended high behind the back edge.
		local cy = base + 24
		cyl("ChandelierChain", Vector3.new(0, cy + 4, backZ + 3), 6, 0.3, gold, Enum.Material.Metal)
		cyl("ChandelierRing", Vector3.new(0, cy, backZ + 3), 0.8, 9, gold, Enum.Material.Metal)
		cyl("ChandelierRingLower", Vector3.new(0, cy - 2.2, backZ + 3), 0.6, 6, goldLight, Enum.Material.Metal)
		local core = ball("ChandelierGlow", Vector3.new(2.4, 2.4, 2.4), Vector3.new(0, cy - 1, backZ + 3), warm, Enum.Material.Neon)
		glow(core, warm, 2, 30)
		sparkle(core, goldLight)
		for i = 0, 9 do
			local a = i * math.pi * 2 / 10
			local px, pz = math.cos(a) * 4.2, math.sin(a) * 4.2
			box("ChandelierCandle", Vector3.new(0.4, 1.4, 0.4), Vector3.new(px, cy + 1.1, backZ + 3 + pz), cream)
			ball("ChandelierFlame", Vector3.new(0.7, 0.9, 0.7), Vector3.new(px, cy + 2.2, backZ + 3 + pz), warm, Enum.Material.Neon)
			ball("ChandelierDrop", Vector3.new(0.5, 0.8, 0.5), Vector3.new(px * 0.7, cy - 3.2, backZ + 3 + pz * 0.7), Color3.fromRGB(255, 236, 170), Enum.Material.Glass)
		end
		-- Brass stanchions with draped crimson velvet ropes along the side edges.
		local function stanchionRun(points: { { number } })
			for i, pt in points do
				cyl("BrassStanchionBase", Vector3.new(pt[1], base + 0.12, pt[2]), 0.24, 1.3, gold, Enum.Material.Metal)
				cyl("BrassStanchion", Vector3.new(pt[1], base + 1.8, pt[2]), 3.2, 0.32, gold, Enum.Material.Metal)
				ball("BrassStanchionTop", Vector3.new(0.7, 0.7, 0.7), Vector3.new(pt[1], base + 3.6, pt[2]), goldLight, Enum.Material.Metal)
				local nxt = points[i + 1]
				if nxt then
					local a = Vector3.new(pt[1], base + 3.2, pt[2])
					local b = Vector3.new(nxt[1], base + 3.2, nxt[2])
					local mid = (a + b) / 2 - Vector3.new(0, 0.9, 0)
					local rope = box("VelvetRopeDrape", Vector3.new(0.34, 0.34, (b - a).Magnitude * 0.55), Vector3.zero, crimson, Enum.Material.Fabric)
					rope.CFrame = CFrame.lookAt(mid, b)
					local rope2 = box("VelvetRopeDrape", Vector3.new(0.34, 0.34, (b - a).Magnitude * 0.55), Vector3.zero, crimson, Enum.Material.Fabric)
					rope2.CFrame = CFrame.lookAt(mid, a)
				end
			end
		end
		stanchionRun({ { leftX, minZ + 4 }, { leftX, minZ + 12 }, { leftX, maxZ - 4 } })
		stanchionRun({ { minX + 6, maxZ + 5.5 }, { minX + 14, maxZ + 5.5 }, { minX + 22, maxZ + 5.5 } })
	elseif slug == "hall" then
		-- Warm wood backstage walls with panel lines.
		box("BackstageWoodWall", Vector3.new(maxX - minX + 16, 18, 1.2), Vector3.new(0, base + 9, backZ - 2), Color3.fromRGB(176, 112, 58), Enum.Material.Wood)
		box("BackstageWainscot", Vector3.new(maxX - minX + 16, 5, 1.5), Vector3.new(0, base + 2.5, backZ - 1.8), Color3.fromRGB(132, 78, 40), Enum.Material.Wood)
		for x = minX - 4, maxX + 4, 6 do
			box("WoodPanelLine", Vector3.new(0.25, 11, 0.2), Vector3.new(x, base + 11, backZ - 1.3), Color3.fromRGB(120, 70, 36), Enum.Material.Wood)
		end
		-- Crimson backstage doors with oval windows.
		for _, dx in { minX + 8, 0, maxX - 8 } do
			box("BackstageDoorFrame", Vector3.new(6.2, 11, 0.6), Vector3.new(dx, base + 5.5, backZ - 1.2), Color3.fromRGB(112, 66, 34), Enum.Material.Wood)
			box("BackstageDoor", Vector3.new(5, 10, 0.5), Vector3.new(dx, base + 5, backZ - 0.9), Color3.fromRGB(178, 36, 40), Enum.Material.Wood)
			disc("DoorOvalWindow", Vector3.new(dx, base + 7.2, backZ - 0.6), 0.2, 2, Color3.fromRGB(150, 200, 226), Enum.Material.Glass)
			ball("DoorKnob", Vector3.new(0.5, 0.5, 0.5), Vector3.new(dx + 1.8, base + 4.6, backZ - 0.5), gold, Enum.Material.Metal)
		end
		-- Glowing golden wall sconces.
		for _, sx in { minX + 16, minX + 26, maxX - 26, maxX - 16 } do
			box("SconceBracket", Vector3.new(0.4, 1.2, 0.8), Vector3.new(sx, base + 11, backZ - 1), Color3.fromRGB(70, 52, 30), Enum.Material.Metal)
			local lamp = box("GoldenSconce", Vector3.new(1, 1.6, 1), Vector3.new(sx, base + 12, backZ - 0.4), warm, Enum.Material.Neon)
			box("SconceCap", Vector3.new(1.4, 0.4, 1.3), Vector3.new(sx, base + 13, backZ - 0.4), gold, Enum.Material.Metal)
			glow(lamp, warm, 1.4, 16)
		end
		-- Gold treble-clef wall plaques (curve of balls plus a stem, no text).
		for _, px in { minX + 22, maxX - 22 } do
			box("NotePlaque", Vector3.new(4.4, 6, 0.3), Vector3.new(px, base + 12.5, backZ - 1.1), Color3.fromRGB(120, 72, 38), Enum.Material.Wood)
			box("ClefStem", Vector3.new(0.35, 4.4, 0.25), Vector3.new(px + 0.2, base + 12.6, backZ - 0.8), goldLight, Enum.Material.Metal)
			for k = 0, 7 do
				local a = k / 7 * math.pi * 1.6
				ball("ClefCurl", Vector3.new(0.55, 0.55, 0.3), Vector3.new(px + math.cos(a) * 1.1, base + 11.6 + math.sin(a) * 1.0, backZ - 0.8), goldLight, Enum.Material.Metal)
			end
		end
		-- Wooden music stands with blank cream sheet music along the sides.
		for _, m in { { leftX, minZ + 8 }, { leftX, maxZ - 6 }, { rightX, minZ + 10 }, { rightX + 0, maxZ - 4 } } do
			cyl("BannerStandPole", Vector3.new(m[1], base + 2, m[2]), 4, 0.22, Color3.fromRGB(112, 68, 36), Enum.Material.Wood)
			for k = 0, 2 do
				local leg = box("StandLeg", Vector3.new(0.2, 0.2, 1.6), Vector3.zero, Color3.fromRGB(112, 68, 36), Enum.Material.Wood)
				leg.CFrame = CFrame.new(m[1], base + 0.3, m[2]) * CFrame.Angles(0, k * math.pi * 2 / 3, 0) * CFrame.new(0, 0, 0.7)
			end
			local desk = box("BannerStandDesk", Vector3.new(2.6, 0.16, 1.8), Vector3.zero, Color3.fromRGB(124, 76, 40), Enum.Material.Wood)
			desk.CFrame = CFrame.new(m[1], base + 4.2, m[2]) * CFrame.Angles(math.rad(-18), 0, 0)
			local sheet = box("BlankSheetMusic", Vector3.new(2.1, 0.05, 1.5), Vector3.zero, cream, Enum.Material.SmoothPlastic)
			sheet.CFrame = desk.CFrame * CFrame.new(0, 0.11, 0)
		end
	elseif slug == "elevator" then
		-- Art-deco sky-blue marble wall with brass geometric trim.
		local sky = Color3.fromRGB(92, 156, 206)
		local marble = Color3.fromRGB(214, 222, 230)
		box("DecoWall", Vector3.new(maxX - minX + 18, 20, 1.2), Vector3.new(0, base + 10, backZ - 2), sky, Enum.Material.Marble)
		for x = minX - 6, maxX + 6, 8 do
			box("DecoMarblePanel", Vector3.new(3.2, 18, 0.3), Vector3.new(x + 4, base + 9.5, backZ - 1.3), marble, Enum.Material.Marble)
			box("DecoBrassLine", Vector3.new(0.3, 19, 0.35), Vector3.new(x, base + 9.5, backZ - 1.2), gold, Enum.Material.Metal)
		end
		box("DecoBrassRail", Vector3.new(maxX - minX + 18, 0.4, 0.4), Vector3.new(0, base + 15.5, backZ - 1.1), gold, Enum.Material.Metal)
		box("DecoBrassRailLow", Vector3.new(maxX - minX + 18, 0.4, 0.4), Vector3.new(0, base + 3, backZ - 1.1), gold, Enum.Material.Metal)
		for _, cx in { minX + 2, maxX - 2 } do
			local chev = box("DecoChevron", Vector3.new(4, 0.35, 0.35), Vector3.zero, goldLight, Enum.Material.Metal)
			chev.CFrame = CFrame.new(cx, base + 17.5, backZ - 1.1) * CFrame.Angles(0, 0, math.rad(30))
			local chev2 = box("DecoChevron", Vector3.new(4, 0.35, 0.35), Vector3.zero, goldLight, Enum.Material.Metal)
			chev2.CFrame = CFrame.new(cx + 3.2, base + 17.5, backZ - 1.1) * CFrame.Angles(0, 0, math.rad(-30))
		end
		-- Golden elevator door alcoves topped with circular brass dials (tick marks only).
		for _, dx in { -16, 0, 16 } do
			box("ElevatorAlcove", Vector3.new(9, 13, 1), Vector3.new(dx, base + 6.5, backZ - 1), Color3.fromRGB(70, 120, 170), Enum.Material.Marble)
			box("AlcoveFrameL", Vector3.new(0.6, 12, 0.8), Vector3.new(dx - 4.2, base + 6, backZ - 0.5), gold, Enum.Material.Metal)
			box("AlcoveFrameR", Vector3.new(0.6, 12, 0.8), Vector3.new(dx + 4.2, base + 6, backZ - 0.5), gold, Enum.Material.Metal)
			box("AlcoveFrameTop", Vector3.new(9, 0.6, 0.8), Vector3.new(dx, base + 12, backZ - 0.5), gold, Enum.Material.Metal)
			for _, sx in { -1, 1 } do
				box("GoldenElevatorDoor", Vector3.new(3.6, 10.6, 0.4), Vector3.new(dx + sx * 1.85, base + 5.3, backZ - 0.4), goldLight, Enum.Material.Metal)
				local groove = box("DoorGroove", Vector3.new(0.18, 7, 0.12), Vector3.zero, gold, Enum.Material.Metal)
				groove.CFrame = CFrame.new(dx + sx * 1.85, base + 5.3, backZ - 0.15) * CFrame.Angles(0, 0, math.rad(sx * 25))
			end
			disc("DialRim", Vector3.new(dx, base + 15, backZ - 0.8), 0.4, 4.4, gold, Enum.Material.Metal)
			disc("DialFace", Vector3.new(dx, base + 15, backZ - 0.5), 0.3, 3.6, Color3.fromRGB(28, 44, 70), Enum.Material.SmoothPlastic)
			ticks("DialTick", Vector3.new(dx, base + 15, backZ - 0.3), 1.35, 12, goldLight)
			local needle = box("DialNeedle", Vector3.new(0.2, 1.3, 0.12), Vector3.zero, warm, Enum.Material.Neon)
			needle.CFrame = CFrame.new(dx + 0.3, base + 15.4, backZ - 0.3) * CFrame.Angles(0, 0, math.rad(-35))
		end
		-- Planters with brass rims on the sides.
		for _, p in { { leftX, maxZ - 2 }, { rightX, minZ + 6 } } do
			cyl("DecoPlanter", Vector3.new(p[1], base + 1.1, p[2]), 2.2, 2.8, marble, Enum.Material.Marble)
			cyl("DecoPlanterRim", Vector3.new(p[1], base + 2.2, p[2]), 0.3, 3.1, gold, Enum.Material.Metal)
			ball("DecoPlant", Vector3.new(3.2, 3.4, 3.2), Vector3.new(p[1], base + 3.8, p[2]), Color3.fromRGB(58, 140, 70), Enum.Material.Grass)
		end
	elseif slug == "stage" then
		-- Gathered crimson velvet curtains framing the wings.
		for _, sx in { -1, 1 } do
			for k = 0, 4 do
				local x = sx * (maxX + 4 + k * 0.2)
				local z = minZ + 2 + k * 3.2
				if sx < 0 then
					x = minX - 4.5 - k * 0.3
				else
					x = maxX + 4.2 + k * 0.3
				end
				cyl("WingCurtainFold", Vector3.new(x, base + 9, z), 18, 2.6, if k % 2 == 0 then crimson else Color3.fromRGB(112, 16, 32), Enum.Material.Fabric)
			end
			cyl("CurtainTie", Vector3.new(if sx < 0 then minX - 4.6 else maxX + 4.4, base + 6, minZ + 8), 0.6, 3.4, gold, Enum.Material.Fabric)
			for t = 0, 2 do
				box("CurtainTassel", Vector3.new(0.5, 2.2, 0.5), Vector3.new(if sx < 0 then minX - 4.6 else maxX + 4.4, base + 4.4, minZ + 7 + t * 1), goldLight, Enum.Material.Fabric)
			end
		end
		-- Golden organ pipes along the upstage backdrop.
		box("OrganCase", Vector3.new(40, 4, 3), Vector3.new(0, base + 2, backZ - 1), Color3.fromRGB(96, 58, 30), Enum.Material.Wood)
		for i = -12, 12 do
			local h = 10 + (12 - math.abs(i)) * 0.9
			local pipe = cyl("OrganPipe", Vector3.new(i * 1.5, base + 4 + h / 2, backZ), h, 1.2, if i % 2 == 0 then goldLight else gold, Enum.Material.Metal)
			pipe.Reflectance = 0.15
			ball("OrganPipeTop", Vector3.new(1.2, 0.8, 1.2), Vector3.new(i * 1.5, base + 4 + h, backZ), goldLight, Enum.Material.Metal)
		end
		box("OrganCrown", Vector3.new(14, 1, 1.6), Vector3.new(0, base + 26.2, backZ), Color3.fromRGB(110, 66, 34), Enum.Material.Wood)
		-- Warm footlights along the front lip.
		for i = 0, 13 do
			local x = minX + 1 + i * ((maxX - minX - 2) / 13)
			local f = ball("BannerFootlight", Vector3.new(0.9, 0.9, 0.9), Vector3.new(x, base + 0.6, maxZ + 4.2), warm, Enum.Material.Neon)
			if i % 4 == 0 then
				glow(f, warm, 1.2, 12)
			end
		end
		-- Angled golden spotlight lamps behind the back corners, with soft cones.
		for _, sx in { -1, 1 } do
			local lx = sx * (maxX - 4)
			box("SpotlightHousing", Vector3.new(2.2, 2.2, 3), Vector3.new(lx, base + 20, backZ - 2), gold, Enum.Material.Metal)
			local lens = disc("SpotlightLens", Vector3.new(lx, base + 19.4, backZ - 0.4), 0.2, 1.8, Color3.fromRGB(255, 236, 180), Enum.Material.Neon)
			glow(lens, warm, 1.6, 20)
			local cone = cyl("SpotlightCone", Vector3.new(lx - sx * 4, base + 11, backZ + 4), 16, 5, Color3.fromRGB(255, 226, 150), Enum.Material.Neon)
			cone.Transparency = 0.82
			cone.CastShadow = false
			cone.CFrame = CFrame.new(lx - sx * 4, base + 11, backZ + 4) * CFrame.Angles(math.rad(28), 0, math.rad(sx * 18)) * CFrame.Angles(0, 0, math.rad(90))
		end
	elseif slug == "carol_streets" then
		-- Snow-capped Victorian cottages with warm windows around the snowy perimeter.
		local walls = { Color3.fromRGB(176, 92, 70), Color3.fromRGB(150, 104, 78), Color3.fromRGB(190, 120, 84), Color3.fromRGB(138, 86, 92) }
		local spots = {}
		for i, x in { minX + 4, minX + 20, maxX - 20, maxX - 4 } do
			table.insert(spots, { x, backZ, 0, i })
		end
		table.insert(spots, { leftX - 2, minZ + 8, 1, 2 })
		table.insert(spots, { leftX - 2, maxZ - 6, 1, 4 })
		table.insert(spots, { maxX + 12, minZ + 10, 1, 3 })
		for _, s in spots do
			local x, z = s[1], s[2]
			local yaw = if s[3] == 1 then math.rad(90) else 0
			local cf = CFrame.new(x, 0, z) * CFrame.Angles(0, yaw, 0)
			local w = if s[3] == 1 then 11 else 13
			box("CottageWall", Vector3.new(w, 8, 6), Vector3.zero, walls[s[4]], Enum.Material.Brick, cf * CFrame.new(0, base + 4, 0))
			for _, sx in { -1, 1 } do
				local r = put({ Class = "WedgePart", Name = "CottageRoof", Size = Vector3.new(w + 1.4, 4.2, 3.6), Color = Color3.fromRGB(92, 62, 58), Material = Enum.Material.Slate })
				r.CFrame = cf * CFrame.new(0, base + 10.1, sx * 1.8) * CFrame.Angles(0, if sx > 0 then 0 else math.pi, 0)
				local rs = put({ Class = "WedgePart", Name = "CottageRoofSnow", Size = Vector3.new(w + 1.8, 1.2, 3.8), Color = snow, Material = Enum.Material.Snow })
				rs.CFrame = cf * CFrame.new(0, base + 11.6, sx * 1.8) * CFrame.Angles(0, if sx > 0 then 0 else math.pi, 0)
			end
			box("CottageDoor", Vector3.new(2.2, 4, 0.3), Vector3.zero, Color3.fromRGB(120, 40, 36), Enum.Material.Wood, cf * CFrame.new(0, base + 2, 3.1))
			box("CottageDoorSnow", Vector3.new(2.8, 0.4, 0.8), Vector3.zero, snow, Enum.Material.Snow, cf * CFrame.new(0, base + 4.2, 3.2))
			for _, sx in { -1, 1 } do
				local win = box("CottageGlowWindow", Vector3.new(2.2, 2.4, 0.3), Vector3.zero, warm, Enum.Material.Neon, cf * CFrame.new(sx * 3.6, base + 4.8, 3.1))
				if sx > 0 and s[4] % 2 == 0 then
					glow(win, warm, 1, 12)
				end
				box("WindowSnowBox", Vector3.new(2.6, 0.5, 0.6), Vector3.zero, Color3.fromRGB(46, 96, 56), Enum.Material.Grass, cf * CFrame.new(sx * 3.6, base + 3.4, 3.3))
			end
			box("CottageChimney", Vector3.new(1.4, 3, 1.4), Vector3.zero, brickDark, Enum.Material.Brick, cf * CFrame.new(w * 0.3, base + 12.4, 0))
		end
		-- Vintage gas streetlamps and snowdrifts.
		for _, l in { { minX - 5, minZ - 6 }, { maxX + 5, minZ - 6 }, { minX - 5, maxZ + 5 }, { maxX + 5, maxZ + 5 }, { leftX, 0 } } do
			cyl("GasLampPost", Vector3.new(l[1], base + 3, l[2]), 6, 0.36, iron, Enum.Material.Metal)
			local g = box("GasLampGlow", Vector3.new(1.1, 1.4, 1.1), Vector3.new(l[1], base + 6.6, l[2]), warm, Enum.Material.Neon)
			box("GasLampCap", Vector3.new(1.5, 0.4, 1.5), Vector3.new(l[1], base + 7.5, l[2]), iron, Enum.Material.Metal)
			if l[2] < 0 then
				glow(g, warm, 1.3, 16)
			end
		end
		for _, d in { { minX + 10, maxZ + 6, 6 }, { maxX - 12, maxZ + 6.5, 7 }, { leftX, maxZ - 14, 5 }, { maxX + 12, maxZ - 2, 5 } } do
			ball("Snowdrift", Vector3.new(d[3], 1.8, d[3] * 0.6), Vector3.new(d[1], base + 0.4, d[2]), snow, Enum.Material.Snow)
		end
	elseif slug == "carol_manor" then
		-- Victorian study: hearth, bookshelves, frosted windows, desk.
		box("StudyWall", Vector3.new(maxX - minX + 14, 16, 1), Vector3.new(0, base + 8, backZ - 3), Color3.fromRGB(118, 70, 52), Enum.Material.Wood)
		box("StudyHearth", Vector3.new(12, 10, 3), Vector3.new(-14, base + 5, backZ), Color3.fromRGB(150, 132, 116), Enum.Material.Limestone)
		box("HearthOpening", Vector3.new(7, 5.6, 0.6), Vector3.new(-14, base + 3, backZ + 1.6), Color3.fromRGB(40, 24, 20), Enum.Material.Slate)
		local fire = box("HearthAmberFire", Vector3.new(5.4, 3.8, 0.5), Vector3.new(-14, base + 2.2, backZ + 1.9), Color3.fromRGB(255, 150, 48), Enum.Material.Neon)
		glow(fire, Color3.fromRGB(255, 150, 60), 2, 22)
		box("StudyMantel", Vector3.new(13.6, 0.9, 3.8), Vector3.new(-14, base + 10.4, backZ + 0.2), Color3.fromRGB(92, 56, 32), Enum.Material.Wood)
		disc("MantelWreath", Vector3.new(-14, base + 13.4, backZ - 1.2), 0.5, 4, Color3.fromRGB(40, 104, 52), Enum.Material.Grass)
		local books = { Color3.fromRGB(166, 42, 48), Color3.fromRGB(42, 92, 150), Color3.fromRGB(46, 120, 72), Color3.fromRGB(214, 170, 64), Color3.fromRGB(110, 62, 130) }
		for _, sx in { -34, 16, 32 } do
			box("StudyBookshelf", Vector3.new(11, 14, 2.4), Vector3.new(sx, base + 7, backZ - 0.6), Color3.fromRGB(86, 52, 30), Enum.Material.Wood)
			for shelf = 0, 3 do
				box("ShelfBoard", Vector3.new(10.4, 0.3, 2.6), Vector3.new(sx, base + 1.6 + shelf * 3.2, backZ - 0.4), Color3.fromRGB(112, 70, 40), Enum.Material.Wood)
				for b = 0, 7 do
					local h = 2 + ((b + shelf) % 3) * 0.3
					box("ShelfBook", Vector3.new(1, h, 1.6), Vector3.new(sx - 4.4 + b * 1.25, base + 1.75 + shelf * 3.2 + h / 2, backZ + 0.2), books[(b + shelf) % 5 + 1], Enum.Material.SmoothPlastic)
				end
			end
		end
		for _, wx in { 2, 44 } do
			if wx < maxX + 4 then
				box("FrostedWindowFrame", Vector3.new(7, 11, 0.6), Vector3.new(wx, base + 9, backZ - 2.2), Color3.fromRGB(92, 58, 36), Enum.Material.Wood)
				local pane = box("FrostedWindow", Vector3.new(6, 10, 0.4), Vector3.new(wx, base + 9, backZ - 1.9), Color3.fromRGB(150, 196, 236), Enum.Material.Glass)
				pane.Transparency = 0.15
				glow(pane, Color3.fromRGB(150, 196, 240), 0.8, 14)
				box("WindowMuntin", Vector3.new(0.25, 10, 0.2), Vector3.new(wx, base + 9, backZ - 1.6), cream)
				box("WindowMuntinH", Vector3.new(6, 0.25, 0.2), Vector3.new(wx, base + 9, backZ - 1.6), cream)
				box("WindowCurtainL", Vector3.new(1.6, 11, 0.5), Vector3.new(wx - 3.8, base + 9, backZ - 1.6), Color3.fromRGB(36, 110, 96), Enum.Material.Fabric)
				box("WindowCurtainR", Vector3.new(1.6, 11, 0.5), Vector3.new(wx + 3.8, base + 9, backZ - 1.6), Color3.fromRGB(36, 110, 96), Enum.Material.Fabric)
			end
		end
		-- Oak study desk with brass lamp and emerald-gold accents, on the left side.
		box("StudyDesk", Vector3.new(4, 0.5, 9), Vector3.new(leftX, base + 3.4, 2), Color3.fromRGB(124, 78, 42), Enum.Material.Wood)
		for _, sz in { -1, 1 } do
			box("DeskPedestal", Vector3.new(3.4, 3.2, 2.6), Vector3.new(leftX, base + 1.6, 2 + sz * 3), Color3.fromRGB(104, 64, 34), Enum.Material.Wood)
			box("DeskAccent", Vector3.new(3.5, 0.2, 2.7), Vector3.new(leftX, base + 2.6, 2 + sz * 3), Color3.fromRGB(36, 140, 90), Enum.Material.Neon)
		end
		box("DeskLedger", Vector3.new(2, 0.3, 2.6), Vector3.new(leftX, base + 3.8, 3.4), Color3.fromRGB(40, 110, 80), Enum.Material.SmoothPlastic)
		cyl("DeskLampBase", Vector3.new(leftX, base + 3.8, -0.6), 0.3, 1.2, gold, Enum.Material.Metal)
		cyl("DeskLampStem", Vector3.new(leftX, base + 4.8, -0.6), 1.8, 0.2, gold, Enum.Material.Metal)
		local shade = cyl("DeskLampShade", Vector3.new(leftX, base + 6, -0.6), 1.2, 2.2, Color3.fromRGB(255, 196, 96), Enum.Material.Neon)
		glow(shade, warm, 1.2, 12)
		box("DeskChair", Vector3.new(2.4, 0.4, 2.4), Vector3.new(leftX - 3.2, base + 2, 2), Color3.fromRGB(140, 40, 44), Enum.Material.Fabric)
		box("DeskChairBack", Vector3.new(0.4, 3, 2.4), Vector3.new(leftX - 4.2, base + 3.6, 2), Color3.fromRGB(104, 64, 34), Enum.Material.Wood)
	elseif slug == "carol_past" then
		-- Golden ballroom arches with holly garlands and crimson bows.
		box("BallroomWall", Vector3.new(maxX - minX + 14, 18, 1), Vector3.new(0, base + 9, backZ - 3), Color3.fromRGB(196, 142, 78), Enum.Material.Wood)
		for i = -3, 3 do
			local x = i * 13
			for _, sx in { -1, 1 } do
				cyl("BallroomColumn", Vector3.new(x + sx * 5.2, base + 7, backZ), 14, 1.6, gold, Enum.Material.Metal)
			end
			for k = -4, 4 do
				local a = k / 4 * math.rad(84)
				local seg = box("BallroomArch", Vector3.new(2.2, 1.4, 1.6), Vector3.zero, goldLight, Enum.Material.Metal)
				seg.CFrame = CFrame.new(x + math.sin(a) * 5.2, base + 14 + math.cos(a) * 3, backZ) * CFrame.Angles(0, 0, -a)
			end
			if i % 2 == 0 then
				box("BallroomWindowFrame", Vector3.new(6, 10, 0.5), Vector3.new(x, base + 7.5, backZ - 2.2), gold, Enum.Material.Metal)
				local win = box("BallroomWindow", Vector3.new(5, 9, 0.4), Vector3.new(x, base + 7.5, backZ - 1.9), Color3.fromRGB(255, 224, 150), Enum.Material.Neon)
				if i == 0 then
					glow(win, warm, 1.2, 20)
				end
			end
		end
		-- Holly garland swags across the arches.
		for i = -3, 2 do
			local x0 = i * 13
			for k = 0, 6 do
				local t = k / 6
				local x = x0 + t * 13
				local sag = math.sin(t * math.pi) * 1.8
				ball("HollyGarland", Vector3.new(1.5, 1.2, 1.2), Vector3.new(x, base + 15.6 - sag, backZ + 1.2), Color3.fromRGB(36, 112, 54), Enum.Material.Grass)
				if k % 3 == 1 then
					ball("HollyBerry", Vector3.new(0.5, 0.5, 0.5), Vector3.new(x, base + 15.2 - sag, backZ + 1.8), Color3.fromRGB(190, 30, 40), Enum.Material.SmoothPlastic)
				end
			end
			box("RibbonBow", Vector3.new(2.2, 1.2, 0.6), Vector3.new(x0, base + 15.8, backZ + 1.6), Color3.fromRGB(190, 30, 46), Enum.Material.Fabric)
			box("RibbonTail", Vector3.new(0.6, 2, 0.4), Vector3.new(x0 - 0.5, base + 14.4, backZ + 1.6), Color3.fromRGB(190, 30, 46), Enum.Material.Fabric)
		end
		-- Fairy-light lantern strands overhead, behind the back edge.
		for strand = 0, 1 do
			local z = backZ + 5 + strand * 3
			for k = 0, 16 do
				local t = k / 16
				local x = minX - 4 + t * (maxX - minX + 8)
				local sag = math.sin(t * math.pi * 4) * 0.8
				local bulb = ball("FairyLight", Vector3.new(0.6, 0.6, 0.6), Vector3.new(x, base + 19 - math.abs(sag), z), if k % 2 == 0 then warm else Color3.fromRGB(255, 236, 170), Enum.Material.Neon)
				if k == 8 and strand == 0 then
					glow(bulb, warm, 1.2, 18)
					sparkle(bulb, goldLight)
				end
			end
		end
		for _, lx in { leftX, rightX } do
			cyl("BallroomSideLamp", Vector3.new(lx, base + 3, 0), 6, 0.4, gold, Enum.Material.Metal)
			local l = box("BallroomLantern", Vector3.new(1.2, 1.6, 1.2), Vector3.new(lx, base + 6.8, 0), warm, Enum.Material.Neon)
			glow(l, warm, 1, 14)
		end
	elseif slug == "carol_present" then
		-- Winter market stalls with striped awnings, wreaths, and ornaments.
		local awnings = { Color3.fromRGB(190, 40, 48), Color3.fromRGB(40, 120, 70) }
		local stalls = { { minX + 8, backZ }, { minX + 30, backZ }, { maxX - 8, backZ } }
		for i, s in stalls do
			local x, z = s[1], s[2]
			box("MarketStallBody", Vector3.new(14, 5, 6), Vector3.new(x, base + 2.5, z), Color3.fromRGB(124, 78, 44), Enum.Material.Wood)
			box("MarketCounter", Vector3.new(14.4, 0.5, 2), Vector3.new(x, base + 5.2, z + 3), Color3.fromRGB(150, 98, 56), Enum.Material.Wood)
			for _, sx in { -1, 1 } do
				box("StallPost", Vector3.new(0.5, 9, 0.5), Vector3.new(x + sx * 6.6, base + 4.5, z + 3.2), Color3.fromRGB(96, 60, 34), Enum.Material.Wood)
			end
			for k = 0, 6 do
				box("StallAwning", Vector3.new(2.1, 0.4, 7.4), Vector3.new(x - 6.3 + k * 2.1, base + 9.2, z + 0.6), if k % 2 == 0 then awnings[i % 2 + 1] else cream, Enum.Material.Fabric)
			end
			box("StallRoofSnow", Vector3.new(15, 1, 6.6), Vector3.new(x, base + 9.8, z - 0.4), snow, Enum.Material.Snow)
			disc("StallWreath", Vector3.new(x, base + 7.6, z + 3.4), 0.4, 3, Color3.fromRGB(36, 104, 52), Enum.Material.Grass)
			ball("WreathBow", Vector3.new(0.8, 0.8, 0.5), Vector3.new(x, base + 6.3, z + 3.7), Color3.fromRGB(190, 30, 46), Enum.Material.Fabric)
			for k = 0, 5 do
				ball("StallOrnament", Vector3.new(0.7, 0.7, 0.7), Vector3.new(x - 5 + k * 2, base + 8.4, z + 4.2), if k % 2 == 0 then Color3.fromRGB(200, 36, 48) else goldLight, Enum.Material.Neon)
			end
			for k = 0, 2 do
				box("StallGoods", Vector3.new(1.6, 1.2, 1.2), Vector3.new(x - 3.6 + k * 3.6, base + 6, z + 3), Color3.fromRGB(214, 150, 70), Enum.Material.Wood)
			end
			local lamp = ball("StallLight", Vector3.new(0.6, 0.6, 0.6), Vector3.new(x, base + 8.6, z + 4.4), warm, Enum.Material.Neon)
			if i == 2 then
				glow(lamp, warm, 1.2, 16)
			end
		end
		-- Cottage hearth facade beside snow-dusted pines.
		local hx = maxX - 30
		box("CottageHearthWall", Vector3.new(14, 10, 5), Vector3.new(hx, base + 5, backZ - 1), Color3.fromRGB(206, 176, 132), Enum.Material.Brick)
		for _, sx in { -1, 1 } do
			local r = put({ Class = "WedgePart", Name = "HearthRoof", Size = Vector3.new(15.4, 4.6, 3.4), Color = snow, Material = Enum.Material.Snow })
			r.CFrame = CFrame.new(hx, base + 12.3, backZ - 1 + sx * 1.7) * CFrame.Angles(0, if sx > 0 then 0 else math.pi, 0)
		end
		box("HearthDoorFrame", Vector3.new(6, 7.4, 0.5), Vector3.new(hx, base + 3.7, backZ + 1.6), Color3.fromRGB(110, 70, 40), Enum.Material.Wood)
		box("HearthDoorGlow", Vector3.new(4.6, 6, 0.4), Vector3.new(hx, base + 3, backZ + 1.9), Color3.fromRGB(255, 140, 50), Enum.Material.Neon)
		local hf = box("HearthDoorFire", Vector3.new(3, 2.6, 0.3), Vector3.new(hx, base + 1.6, backZ + 2.1), Color3.fromRGB(255, 196, 80), Enum.Material.Neon)
		glow(hf, Color3.fromRGB(255, 150, 60), 1.8, 20)
		disc("HearthWreath", Vector3.new(hx, base + 8.6, backZ + 1.8), 0.4, 2.6, Color3.fromRGB(36, 104, 52), Enum.Material.Grass)
		for _, px in { leftX - 1, minX + 19, maxX + 12 } do
			local pz = if px > maxX then minZ + 4 else (if px < minX then maxZ - 8 else backZ - 5)
			cyl("PresentPineTrunk", Vector3.new(px, base + 1.5, pz), 3, 1, Color3.fromRGB(84, 56, 34), Enum.Material.Wood)
			for tier = 0, 2 do
				local w = 6 - tier * 1.4
				ball("PresentPine", Vector3.new(w, w * 0.8, w), Vector3.new(px, base + 3.6 + tier * 2.2, pz), Color3.fromRGB(38, 96, 58), Enum.Material.Grass)
				ball("PresentPineSnow", Vector3.new(w * 0.8, 0.9, w * 0.8), Vector3.new(px, base + 4.6 + tier * 2.2, pz), snow, Enum.Material.Snow)
			end
		end
	elseif slug == "carol_future" then
		-- Sunrise glow band along the far horizon.
		local band = box("SunriseGlowBand", Vector3.new(maxX - minX + 60, 5, 0.6), Vector3.new(0, base + 5, backZ - 14), Color3.fromRGB(255, 176, 110), Enum.Material.Neon)
		band.Transparency = 0.25
		band.CastShadow = false
		local band2 = box("SunriseGlowUpper", Vector3.new(maxX - minX + 60, 6, 0.5), Vector3.new(0, base + 10, backZ - 14.4), Color3.fromRGB(214, 130, 170), Enum.Material.Neon)
		band2.Transparency = 0.55
		band2.CastShadow = false
		ball("SunriseSun", Vector3.new(7, 7, 7), Vector3.new(10, base + 6, backZ - 13), Color3.fromRGB(255, 226, 150), Enum.Material.Neon)
		-- Curved wrought-iron churchyard archway.
		local ironV = Color3.fromRGB(46, 40, 64)
		for _, sx in { -1, 1 } do
			box("ChurchArchPillar", Vector3.new(2.6, 12, 2.6), Vector3.new(sx * 9, base + 6, backZ), Color3.fromRGB(92, 84, 112), Enum.Material.Slate)
			box("ChurchArchPillarCap", Vector3.new(3.2, 0.6, 3.2), Vector3.new(sx * 9, base + 12.3, backZ), ironV, Enum.Material.Metal)
			for k = 0, 3 do
				ball("ArchBlossom", Vector3.new(1.2, 1.2, 1.2), Vector3.new(sx * (9 - k * 0.4), base + 4 + k * 2.4, backZ + 1.4), Color3.fromRGB(150, 110, 200), Enum.Material.Grass)
			end
		end
		for k = 0, 10 do
			local a = k / 10 * math.pi
			local seg = box("ChurchArchCurve", Vector3.new(2.4, 0.7, 0.7), Vector3.zero, ironV, Enum.Material.Metal)
			seg.CFrame = CFrame.new(math.cos(a) * 9, base + 12.6 + math.sin(a) * 5, backZ) * CFrame.Angles(0, 0, a + math.pi / 2)
		end
		ball("ArchFinial", Vector3.new(1.4, 1.8, 1.4), Vector3.new(0, base + 18.4, backZ), ironV, Enum.Material.Metal)
		for _, sx in { -1, 1 } do
			for k = 0, 4 do
				box("ChurchGateBar", Vector3.new(0.2, 7, 0.2), Vector3.new(sx * (1.2 + k * 1.5), base + 3.5, backZ + 0.4), ironV, Enum.Material.Metal)
			end
		end
		-- Lavender lantern posts.
		local lav = Color3.fromRGB(196, 140, 255)
		for _, l in { { -20, backZ + 2 }, { 20, backZ + 2 }, { leftX, minZ + 6 }, { rightX, maxZ - 8 }, { minX + 10, maxZ + 6 }, { maxX - 10, maxZ + 6 } } do
			local post = box("LanternPost", Vector3.new(0.4, 8, 0.4), Vector3.zero, ironV, Enum.Material.Metal)
			post.CFrame = CFrame.new(l[1], base + 4, l[2])
			local arm = box("LanternArm", Vector3.new(2.2, 0.3, 0.3), Vector3.zero, ironV, Enum.Material.Metal)
			arm.CFrame = CFrame.new(l[1] + 0.9, base + 7.8, l[2])
			ball("LanternScroll", Vector3.new(0.8, 0.8, 0.8), Vector3.new(l[1], base + 8.4, l[2]), ironV, Enum.Material.Metal)
			local lamp = box("LavenderLantern", Vector3.new(1.2, 1.6, 1.2), Vector3.new(l[1] + 1.8, base + 6.8, l[2]), lav, Enum.Material.Neon)
			box("LanternCap", Vector3.new(1.6, 0.4, 1.6), Vector3.new(l[1] + 1.8, base + 7.8, l[2]), ironV, Enum.Material.Metal)
			if l[2] < 0 then
				glow(lamp, lav, 1.4, 16)
			end
		end
		-- Rounded cartoon stone markers along the outer border.
		local stone = Color3.fromRGB(120, 116, 146)
		for i, m in { { minX + 2, maxZ + 6 }, { minX + 22, maxZ + 6.5 }, { maxX - 24, maxZ + 6 }, { leftX - 1, maxZ - 2 }, { maxX + 12, minZ + 14 }, { minX - 6, minZ - 7 } } do
			local h = 3 + (i % 3) * 0.6
			box("StoneMarker", Vector3.new(2.6, h, 1), Vector3.new(m[1], base + h / 2, m[2]), stone, Enum.Material.Slate)
			cyl("StoneMarkerTop", Vector3.new(m[1], base + h, m[2]), 1, 2.6, stone, Enum.Material.Slate).CFrame = CFrame.new(m[1], base + h, m[2]) * CFrame.Angles(math.rad(90), 0, 0)
			box("StoneMarkerSnow", Vector3.new(2.8, 0.5, 1.3), Vector3.new(m[1], base + h + 1.1, m[2]), snow, Enum.Material.Snow)
		end
	end

	-- Camera framing: the back margin only shows low props, and the left margin of
	-- large boards falls off wide screens. Tall signature landmarks move to the right
	-- margin, away from the Home Base gate, and back-row props slide closer to the board.
	local waypoints = Config.Waypoints(Levels.Stages[stageIndex])
	local exitZ = waypoints[#waypoints].Z
	local backLimit = minZ - 4.2
	local tallNames: { [string]: boolean } = {}
	local tallList: { string } = {}
	if slug == "lawn" then
		tallList = { "ClockHall", "ClockHallRoof", "ClockHallWindow", "ClockTower", "ClockTowerBand", "ClockTowerBand2", "ClockFace", "ClockTick", "ClockHand", "ClockTowerRoof" }
	elseif slug == "lobby" then
		tallList = { "ChandelierChain", "ChandelierRing", "ChandelierRingLower", "ChandelierGlow", "ChandelierCandle", "ChandelierFlame", "ChandelierDrop" }
	elseif slug == "stage" then
		tallList = { "OrganCase", "OrganPipe", "OrganPipeTop", "OrganCrown" }
	elseif slug == "carol_future" then
		tallList = { "ChurchArchPillar", "ChurchArchPillarCap", "ArchBlossom", "ChurchArchCurve", "ArchFinial", "ChurchGateBar" }
	elseif slug == "carol_manor" then
		tallList = { "StudyDesk", "DeskPedestal", "DeskAccent", "DeskLedger", "DeskLampBase", "DeskLampStem", "DeskLampShade", "DeskChair", "DeskChairBack" }
	end
	for _, n in tallList do
		tallNames[n] = true
	end
	local tallParts = {}
	for _, d in folder:GetChildren() do
		if d:IsA("BasePart") then
			if tallNames[d.Name] then
				table.insert(tallParts, d)
			elseif d.CFrame.Position.Z < backLimit and d.CFrame.Position.Z > minZ - 30 then
				d.CFrame = d.CFrame + Vector3.new(0, 0, backLimit - (if indoor then minZ - 8 else minZ - 6.5))
			end
		end
	end
	if #tallParts > 0 then
		local anchorZ = if math.abs((minZ + 9) - exitZ) >= math.abs((maxZ - 9) - exitZ) then minZ + 9 else maxZ - 9
		local anchorX = maxX + 6.5
		local cx, cz, count = 0, 0, 0
		for _, d in tallParts do
			cx += d.CFrame.Position.X
			cz += d.CFrame.Position.Z
			count += 1
		end
		cx /= count
		cz /= count
		-- Rotate a quarter turn so facades that faced +Z now face -X, toward the board.
		local rot = CFrame.Angles(0, math.rad(90), 0)
		local origin = Vector3.new(cx, 0, cz)
		local target = Vector3.new(anchorX, 0, anchorZ)
		for _, d in tallParts do
			local rel = d.CFrame.Position - origin
			local turned = rot * rel
			d.CFrame = CFrame.new(target + turned) * rot * d.CFrame.Rotation
		end
		-- Scale tall groups down a little if they would spill past the right wall.
		for _, d in tallParts do
			if d.CFrame.Position.X < maxX + 1.5 then
				d.CFrame = d.CFrame + Vector3.new((maxX + 1.5) - d.CFrame.Position.X, 0, 0)
			end
		end
	end
	-- Lawn arch was built on the far left; bring it to the visible left margin.
	if slug == "lawn" then
		for _, d in folder:GetChildren() do
			if d:IsA("BasePart") and d.CFrame.Position.X < minX - 7 then
				d.CFrame = d.CFrame + Vector3.new((minX - 5.2) - leftX, 0, 0)
			end
		end
	end
	-- Side props beyond the right wall or far left are pulled into the visible margin.
	for _, d in folder:GetChildren() do
		if d:IsA("BasePart") and not tallNames[d.Name] then
			if d.CFrame.Position.X > maxX + 8 then
				d.CFrame = d.CFrame - Vector3.new(d.CFrame.Position.X - (maxX + 5.5), 0, 0)
			elseif d.CFrame.Position.X < minX - 6.5 and d.CFrame.Position.Z > minZ - 1 then
				d.CFrame = d.CFrame + Vector3.new((minX - 5) - d.CFrame.Position.X, 0, 0)
			end
			if d.CFrame.Position.Z > maxZ + 4.5 then
				d.CFrame = d.CFrame - Vector3.new(0, 0, d.CFrame.Position.Z - (maxZ + 3.2))
			end
		end
	end

	-- Final guard: slide any landmark whose footprint crosses the board edge back outside.
	local pad = 0.3
	for _, d in folder:GetChildren() do
		if d:IsA("BasePart") then
			local cf, sz = d.CFrame, d.Size
			local minx, maxx, minz, maxz = math.huge, -math.huge, math.huge, -math.huge
			for _, cx in { -0.5, 0.5 } do
				for _, cy in { -0.5, 0.5 } do
					for _, cz in { -0.5, 0.5 } do
						local w = cf * Vector3.new(cx * sz.X, cy * sz.Y, cz * sz.Z)
						minx = math.min(minx, w.X)
						maxx = math.max(maxx, w.X)
						minz = math.min(minz, w.Z)
						maxz = math.max(maxz, w.Z)
					end
				end
			end
			if maxx > minX + 0.01 and minx < maxX - 0.01 and maxz > minZ + 0.01 and minz < maxZ - 0.01 then
				local pushRight = (maxX + pad) - minx
				local pushLeft = maxx - (minX - pad)
				local pushBack = maxz - (minZ - pad)
				local pushFront = (maxZ + pad) - minz
				local best = math.min(pushRight, pushLeft, pushBack, pushFront)
				if best == pushBack then
					d.CFrame = d.CFrame - Vector3.new(0, 0, pushBack)
				elseif best == pushRight then
					d.CFrame = d.CFrame + Vector3.new(pushRight, 0, 0)
				elseif best == pushLeft then
					d.CFrame = d.CFrame - Vector3.new(pushLeft, 0, 0)
				else
					d.CFrame = d.CFrame + Vector3.new(0, 0, pushFront)
				end
			end
		end
	end
end

local function buildWorld(stageIndex: number)
	for _, child in Workspace:GetChildren() do
		if child:IsA("SpawnLocation") or (child:IsA("BasePart") and child.Name == "Baseplate") then
			child:Destroy()
		end
	end
	-- Keep the dynamic folders alive across stage switches.
	for _, folder in { notesFolder, singersFolder, shotsFolder, fxFolder } do
		folder.Parent = nil
	end
	world:ClearAllChildren()

	local stage = Levels.Stages[stageIndex]
	local theme = Levels.Themes[stage.Theme]
	local board = Config.BoardFor(stage)
	local minX, maxX, minZ, maxZ = Config.Bounds(stage)
	local width = maxX - minX
	local depth = maxZ - minZ
	buildLighting(theme)

	-- Raised platform side: the board sits 0.8 studs above OuterSurround (top -0.80).
	-- Ground sits deep below OuterSurround (top -1.60) and FloorBase sits below Floor (top -0.25) so no ground layers are coplanar.
	local platformColor = theme.Ground:Lerp(Color3.new(0, 0, 0), 0.25)
	part({ Name = "Ground", Size = Vector3.new(width + 60, 2, depth + 60), Position = Vector3.new(0, -2.6, 0), Color = theme.Ground, Material = materialOf(theme.FloorMaterial) }, world)
	part({ Name = "FloorBase", Size = Vector3.new(width + 1.2, 0.8, depth + 1.2), Position = Vector3.new(0, -0.65, 0), Color = platformColor, Material = Enum.Material.Concrete }, world)
	local floorMaterial = materialOf(theme.FloorMaterial)
	if theme.Scenery == "lobby" then
		floorMaterial = Enum.Material.Marble
	elseif theme.Scenery == "elevator" then
		floorMaterial = Enum.Material.Slate
	elseif theme.Scenery == "stage" then
		floorMaterial = Enum.Material.WoodPlanks
	end
	for col = 0, board.Cols - 1 do
		for row = 0, board.Rows - 1 do
			local c = Config.CellToWorld(col, row, stage)
			part({ Name = "Floor", Size = Vector3.new(Config.Tile, 0.2, Config.Tile), Position = Vector3.new(c.X, -0.1, c.Z), Color = if (col + row) % 2 == 0 then theme.Floor else theme.FloorAlt, Material = floorMaterial }, world)
		end
	end

	-- Path segments between waypoints, with round joints at corners.
	-- Alternating segment top Y and distinct PathEdge / PathJoint heights eliminate corner z-fighting.
	local waypoints = Config.Waypoints(stage)
	for i = 1, #waypoints - 1 do
		local a, b = waypoints[i], waypoints[i + 1]
		local mid = (a + b) / 2
		local len = (b - a).Magnitude
		local cf = CFrame.lookAt(Vector3.new(mid.X, 0, mid.Z), Vector3.new(b.X, 0, b.Z))
		local edgeTop = 0.12 + (i % 2) * 0.03
		local pathTopY = Config.PathTop + 0.02 + (i % 2) * 0.02
		part({ Name = "PathEdge", Size = Vector3.new(Config.PathWidth + 0.6, edgeTop, len + 0.6), CFrame = cf + Vector3.new(0, edgeTop / 2, 0), Color = theme.PathEdge, Material = materialOf(theme.PathMaterial) }, world)
		part({ Name = "Path", Size = Vector3.new(Config.PathWidth, pathTopY, len), CFrame = cf + Vector3.new(0, pathTopY / 2, 0), Color = theme.Path, Material = materialOf(theme.PathMaterial) }, world)
	end
	for i = 2, #waypoints - 1 do
		local p = waypoints[i]
		local jointTopY = Config.PathTop + 0.005
		uprightCylinder({ Name = "PathJoint", Height = jointTopY, Diameter = Config.PathWidth, CFrame = CFrame.new(p.X, jointTopY / 2, p.Z), Color = theme.Path, Material = materialOf(theme.PathMaterial) }, world)
	end

	for i, cell in stage.Scenery do
		buildScenery(theme.Scenery, Config.CellToWorld(cell[1], cell[2], stage), i)
	end

	if theme.Scenery == "garden" or theme.Outdoor == true then
		for _, t in { { minX - 5, minZ - 4, 1.2 }, { minX + 8, minZ - 6, 1 }, { maxX - 10, minZ - 6, 1.3 }, { minX - 6, maxZ + 4, 1.1 }, { minX + 14, maxZ + 6, 1.2 }, { maxX - 6, maxZ + 6, 1 } } do
			buildTree(Vector3.new(t[1], -0.8, t[2]), t[3])
		end
	else
		-- Walls around indoor stages.
		local wallColor = theme.Ground:Lerp(theme.Floor, 0.35)
		-- Pushed back and left so the banner-matched perimeter landmarks have room in view.
		part({ Name = "WallBack", Size = Vector3.new(width + 40, 12, 2), Position = Vector3.new(0, 6, minZ - 20), Color = wallColor, Material = Enum.Material.Wood }, world)
		part({ Name = "WallLeft", Size = Vector3.new(2, 12, depth + 40), Position = Vector3.new(minX - 17, 6, 0), Color = wallColor, Material = Enum.Material.Wood }, world)
		part({ Name = "WallRight", Size = Vector3.new(2, 12, depth + 8), Position = Vector3.new(maxX + 9, 6, 0), Color = wallColor, Material = Enum.Material.Wood }, world)
		part({ Name = "TrimBack", Size = Vector3.new(width + 8, 0.4, 2.2), Position = Vector3.new(0, 4.5, minZ - 3), Color = P.GoldMuted, Material = Enum.Material.Metal }, world)
	end

	local last = waypoints[#waypoints]
	local prev = waypoints[#waypoints - 1]
	buildExit(theme, last, (last - prev).Unit, stage)
	buildTrackStartBeacon(waypoints)
	buildHomeBaseGate(waypoints)

	buildSurround(theme, minX, maxX, minZ, maxZ)
	buildStageDetail(theme.Scenery, stage, minX, maxX, minZ, maxZ)
	buildBannerScenery(Levels.BannerSlugForStage(stageIndex), stageIndex, minX, maxX, minZ, maxZ, not (theme.Scenery == "garden" or theme.Outdoor == true))

	notesFolder.Parent = world
	singersFolder.Parent = world
	shotsFolder.Parent = world
	fxFolder.Parent = world
	world.Parent = Workspace
end

--------------------------------------------------------------------------------
-- Game state
--------------------------------------------------------------------------------

local PD: { [string]: any } = {}

local game_ = {
	StageIndex = 1,
	Gold = 130,
	Lives = 20,
	Phase = "ready", -- ready, spawning, between, won, lost
	WaveIndex = 1,
	Started = false,
	Queue = {} :: { { string } },
	SpawnGap = 1,
	SpawnTimer = 0,
	BetweenTimer = 0,
	AutoNext = false,
	Speed = 1,
	Notes = {} :: { any },
	Singers = {} :: { any },
	Shots = {} :: { any },
	Effects = {} :: { any },
	ToccataZones = {} :: { any },
	AbilityCooldowns = {} :: { [string]: number },
	CutoffBoostTimer = 0,
	MatchClock = 0,
	SelectedId = nil :: number?,
	NextId = 1,
	Toast = "",
	ToastSeq = 0,
	Dirty = true,
	UnlockedStage = 1,
	UnlockedCarolAct1 = 1,
	-- Act II Movement 17 stays locked until Act I Movement 16 is cleared.
	UnlockedCarolAct2 = Levels.CarolAct2Start - 1,
	Cleared = {} :: { [number]: boolean },
	AndyUnlocked = false,
	UnlockAll = false,
	AndyJustUnlocked = false,
	TutorialSeq = 0,
	TutorialEvents = {} :: { string },
	AudioMuted = true,
	AudioInitialized = false,
	ShowDetails = false,
	Profile = Gacha.NewProfile(),
	WaveClearSeq = 0,
	WaveClearGold = 0,
	WaveClearTickets = 0,
	TutorialGiftTickets = 0,
	ClearTicketKind = "",
	ClearTicketReward = 0,
	Endless = false,
	EndlessRound = 0,
	StoryWaves = 0,
	PullSeq = 0,
	PullResults = {} :: { any },
	OwnedCosmetics = Cosmetics.NewOwned(),
	EquippedCosmetics = Cosmetics.NewEquipped(),
	FavoriteSinger = "soprano",
	BestEndlessRound = 0,
}

local stage = Levels.Stages[1]
local difficultyId = Config.DefaultDifficulty
local waves: { any } = stage.Waves
local function difficulty(): any
	return Config.Difficulty(difficultyId)
end
local function mapTier(): any
	return Config.MapTier(stage.MapTier)
end
local function stageBoard(): any
	return Config.BoardFor(stage)
end
local function tutorialDone(): boolean
	return game_.UnlockAll or Rules.TutorialComplete(game_.Cleared, Levels.PlaytestCount)
end

local function isStageUnlocked(index: number): boolean
	if game_.UnlockAll then
		return true
	end
	local st = Levels.Stages[index]
	if not st then
		return false
	end
	if st.Campaign == "carol_act1" then
		return tutorialDone() and (st.MovementNumber or 1) <= game_.UnlockedCarolAct1
	end
	if st.Campaign == "carol_act2" then
		return tutorialDone() and index <= game_.UnlockedCarolAct2
	end
	return index <= game_.UnlockedStage
end
local function refreshWaves()
	waves = Levels.WavesFor(stage, difficulty())
end
local waypoints = Config.Waypoints(stage)
local segmentLengths: { number } = {}
local pathLength = 0

local function rebuildPath()
	stage = Levels.Stages[game_.StageIndex]
	refreshWaves()
	waypoints = Config.Waypoints(stage)
	segmentLengths = {}
	pathLength = 0
	for i = 1, #waypoints - 1 do
		local len = (waypoints[i + 1] - waypoints[i]).Magnitude
		segmentLengths[i] = len
		pathLength += len
	end
end

local function pointAt(distance: number): (Vector3, Vector3)
	local d = math.clamp(distance, 0, pathLength)
	for i = 1, #segmentLengths do
		local len = segmentLengths[i]
		if d <= len or i == #segmentLengths then
			local dir = (waypoints[i + 1] - waypoints[i]).Unit
			return waypoints[i] + dir * math.min(d, len), dir
		end
		d -= len
	end
	return waypoints[#waypoints], Vector3.xAxis
end

local function toast(message: string)
	game_.Toast = message
	game_.ToastSeq += 1
	game_.Dirty = true
end

local function tutorialEvent(name: string)
	table.insert(game_.TutorialEvents, name)
	game_.TutorialSeq += 1
	game_.Dirty = true
end

local function newId(): number
	local id = game_.NextId
	game_.NextId += 1
	return id
end

local function isPlaying(): boolean
	return game_.Phase ~= "won" and game_.Phase ~= "lost"
end

--------------------------------------------------------------------------------
-- Effects
--------------------------------------------------------------------------------

local function ringEffect(at: Vector3, radius: number, color: Color3, life: number)
	local ring = uprightCylinder({ Name = "Ring", Height = 0.08, Diameter = 0.6, CFrame = CFrame.new(at.X, 0.45, at.Z), Color = color, Material = Enum.Material.Neon, Transparency = 0.25, CanQuery = false }, fxFolder)
	ring:SetAttribute("FxRing", true)
	table.insert(game_.Effects, { Part = ring, Life = life, MaxLife = life, Radius = radius })
end

local function updateEffects(dt: number, rawDt: number)
	for i = #game_.Effects, 1, -1 do
		local fx = game_.Effects[i]
		fx.Life -= dt
		if fx.Life <= 0 then
			fx.Part:Destroy()
			table.remove(game_.Effects, i)
		else
			local progress = 1 - fx.Life / fx.MaxLife
		if fx.Float then
			fx.Part.Position += Vector3.new(0, rawDt * 2.2, 0)
			continue
		end
			local d = 0.6 + (fx.Radius * 2 - 0.6) * progress
			fx.Part.Size = Vector3.new(0.08, d, d)
			fx.Part.Transparency = 0.25 + 0.7 * progress
		end
	end
end

local function floatText(at: Vector3, text: string, color: Color3)
	local anchor = part({ Name = "Float", Size = Vector3.new(0.2, 0.2, 0.2), Position = at + Vector3.new(0, 3, 0), Transparency = 1, CanQuery = false }, fxFolder)
	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromOffset(70, 26)
	gui.AlwaysOnTop = true
	gui.Parent = anchor
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.GothamBold
	label.TextScaled = true
	label.TextColor3 = color
	label.TextStrokeTransparency = 0.4
	label.Text = text
	label.Parent = gui
	table.insert(game_.Effects, { Part = anchor, Life = 0.7, MaxLife = 0.7, Radius = 0.3, Float = true })
end

--------------------------------------------------------------------------------
-- Notes
--------------------------------------------------------------------------------

local function buildNoteModel(def: any, style: string, id: number): (Model, BasePart, Frame, BillboardGui, TextLabel)
	local kind = "quarter"
	for key, noteDef in Config.Notes :: any do
		if noteDef == def then
			kind = key
			break
		end
	end
	local model, head = NoteModels.Create(kind, style, { Id = id, Display = false })
	local trait = def.Trait
	local s = def.Size

	local gui = Instance.new("BillboardGui")
	gui.Name = "HpBar"
	gui.Size = UDim2.fromOffset(if trait == "boss" then 96 else 64, if trait == "boss" then 30 else 24)
	gui.StudsOffset = Vector3.new(0, s * 2.9 + 0.6, 0)
	gui.AlwaysOnTop = true
	gui.LightInfluence = 0
	gui.Enabled = true
	gui.Parent = head
	-- Remaining HP number above every active note, readable from the top-down camera.
	local hpText = Instance.new("TextLabel")
	hpText.Name = "HpText"
	hpText.Size = UDim2.new(1, 0, 0, if trait == "boss" then 20 else 16)
	hpText.BackgroundTransparency = 1
	hpText.Font = Enum.Font.GothamBold
	hpText.TextScaled = true
	hpText.TextColor3 = Color3.fromRGB(255, 250, 236)
	hpText.TextStrokeColor3 = Color3.fromRGB(20, 12, 8)
	hpText.TextStrokeTransparency = 0.15
	hpText.Text = ""
	hpText.Parent = gui
	local back = Instance.new("Frame")
	back.Name = "HpBack"
	back.AnchorPoint = Vector2.new(0, 1)
	back.Position = UDim2.fromScale(0, 1)
	back.Size = UDim2.new(1, 0, 0, if trait == "boss" then 8 else 6)
	back.BackgroundColor3 = Color3.fromRGB(30, 20, 14)
	back.BorderSizePixel = 0
	back.Parent = gui
	local fill = Instance.new("Frame")
	fill.Name = "Fill"
	fill.Size = UDim2.fromScale(1, 1)
	fill.BackgroundColor3 = Color3.fromRGB(111, 207, 90)
	fill.BorderSizePixel = 0
	fill.Parent = back

	return model, head, fill, gui, hpText
end

-- Formats remaining HP as "current/max" using whole numbers.
local function formatNoteHp(hp: number, maxHp: number): string
	return tostring(math.max(0, math.ceil(hp))) .. "/" .. tostring(math.max(1, math.ceil(maxHp)))
end

local function refreshNoteHp(note: any)
	local frac = math.clamp(note.Hp / math.max(1, note.MaxHp), 0, 1)
	note.HpFill.Size = UDim2.fromScale(frac, 1)
	note.HpFill.BackgroundColor3 = if frac > 0.5 then Color3.fromRGB(111, 207, 90) elseif frac > 0.25 then P.Gold else P.Danger
	if note.HpText then
		note.HpText.Text = formatNoteHp(note.Hp, note.MaxHp)
	end
end

local function spawnNote(kind: string, style: string, startDistance: number?)
	local def = Config.Notes[kind]
	if not def then
		return
	end
	local id = newId()
	local model, root, fill, gui, hpText = buildNoteModel(def, style, id)
	local tier = mapTier()
	local hpMult = difficulty().HpMult * (if tier then tier.HpMult else 1)
	if game_.Endless then
		hpMult *= Rules.EndlessScaling(game_.EndlessRound).HpMult
	end
	local hp = math.max(1, math.floor(def.Hp * hpMult + 0.5))
	local dist0 = math.clamp(startDistance or 0, 0, math.max(0, pathLength - 0.1))
	local note = {
		Id = id,
		Kind = kind,
		Def = def,
		Style = style,
		Hp = hp,
		MaxHp = hp,
		Distance = dist0,
		Alive = true,
		Leaked = false,
		SlowTimer = 0,
		SlowMult = 1,
		StunTimer = 0,
		ExposedTimer = 0,
		StoryMarkTimer = 0,
		SubBassCooldown = 0,
		Age = 0,
		HealTimer = 0,
		CycleTimer = 0,
		FermataPaused = false,
		FermataTimer = 0,
		FermataSurge = 0,
		BeatTimer = 0,
		Revealed = def.Trait ~= "stealth",
		Phase66Done = false,
		Phase33Done = false,
		SilenceTimer = 0,
		Model = model,
		Root = root,
		HpFill = fill,
		HpGui = gui,
		HpText = hpText,
		HitSeq = 0,
	}
	refreshNoteHp(note)
	note.HpGui.Enabled = note.Revealed
	local pos = pointAt(dist0)
	model:PivotTo(CFrame.new(pos + Vector3.new(0, def.Size * 0.5 + 0.1, 0)))
	model.Parent = notesFolder
	table.insert(game_.Notes, note)
	if def.Boss then
		game_.Dirty = true
	end
end

local function applySlow(note: any, duration: number, mult: number)
	if note.SlowTimer <= 0 then
		note.SlowTimer = duration
		note.SlowMult = mult
		return
	end
	note.SlowMult = math.min(note.SlowMult, mult)
	note.SlowTimer = math.max(note.SlowTimer, duration)
end

local function applyStun(note: any, duration: number)
	note.StunTimer = math.max(note.StunTimer, duration)
end

local function flatDist(a: Vector3, b: Vector3): number
	return math.sqrt((a.X - b.X) ^ 2 + (a.Z - b.Z) ^ 2)
end

local function isRevealVoice(voice: string): boolean
	local passive = (Config.Passives :: any)[voice]
	return passive ~= nil and (passive.Id == "sight_reading" or passive.Id == "reveal")
end

local function isNoteRevealed(note: any): boolean
	if note.Def.Trait ~= "stealth" then
		return true
	end
	local np = note.Root.CFrame.Position
	for _, singer in game_.Singers do
		local reveals = isRevealVoice(singer.Voice) or singer.RevealGhost == true or (singer.Stats ~= nil and singer.Stats.RevealGhost == true)
		if (singer.SilenceTimer or 0) <= 0 and reveals then
			if flatDist(np, singer.Position) <= singer.Stats.Range then
				return true
			end
		end
	end
	return false
end

local function updateNotes(dt: number)
	for _, note in game_.Notes do
		if note.Alive then
			local def = note.Def
			local trait = def.Trait
			note.Age += dt
			if (note.ExposedTimer or 0) > 0 then
				note.ExposedTimer = math.max(0, note.ExposedTimer - dt)
			end
			if (note.StoryMarkTimer or 0) > 0 then
				note.StoryMarkTimer = math.max(0, note.StoryMarkTimer - dt)
			end
			if (note.SubBassCooldown or 0) > 0 then
				note.SubBassCooldown = math.max(0, note.SubBassCooldown - dt)
			end

			local frozen = false
			if note.StunTimer > 0 then
				note.StunTimer -= dt
				frozen = true
			end

			-- Ghost stealth visibility toggle
			if trait == "stealth" then
				local rev = isNoteRevealed(note)
				if rev ~= note.Revealed then
					note.Revealed = rev
					note.HpGui.Enabled = rev
					local t = if rev then 0.15 else 0.55
					for _, d in note.Model:GetDescendants() do
						if d:IsA("BasePart") then
							d.Transparency = t
						end
					end
				end
			end

			-- Rest note healer pulse
			if trait == "healer" and not frozen then
				note.HealTimer += dt
				if note.HealTimer >= (def.HealInterval or 1.8) then
					note.HealTimer = 0
					local np = note.Root.CFrame.Position
					local radius = def.HealRadius or 6
					local frac = def.HealFraction or 0.12
					ringEffect(np, radius, Color3.fromHex("#2fa876"), 0.4)
					for _, other in game_.Notes do
						if other.Alive and (other.Root.CFrame.Position - np).Magnitude <= radius then
							local heal = math.max(1, math.floor(other.MaxHp * frac + 0.5))
							other.Hp = math.min(other.MaxHp, other.Hp + heal)
							refreshNoteHp(other)
						end
					end
				end
			end

			-- Fermata armored pause & surge cycle
			local speedMult = 1
			if trait == "fermata" and not frozen then
				if note.FermataPaused then
					note.FermataTimer -= dt
					speedMult = 0
					if note.FermataTimer <= 0 then
						note.FermataPaused = false
						note.FermataSurge = def.SurgeTime or 1.2
						local ring = note.Model:FindFirstChild("FermataRing")
						if ring and ring:IsA("BasePart") then
							ring.Transparency = 0.85
						end
					end
				else
					if note.FermataSurge > 0 then
						note.FermataSurge -= dt
						speedMult = def.SurgeMult or 1.35
					end
					note.CycleTimer += dt
					if note.CycleTimer >= (def.CycleTime or 4.5) then
						note.CycleTimer = 0
						note.FermataPaused = true
						note.FermataTimer = def.PauseTime or 1.5
						speedMult = 0
						local ring = note.Model:FindFirstChild("FermataRing")
						if ring and ring:IsA("BasePart") then
							ring.Transparency = 0.1
						end
					end
				end
			elseif trait == "accelerator" then
				local alpha = math.clamp(note.Age / (def.RampTime or 8.0), 0, 1)
				speedMult = (def.SpeedStart or 0.75) + ((def.SpeedMax or 2.1) - (def.SpeedStart or 0.75)) * alpha
			elseif trait == "syncopated" then
				local dashT = def.DashTime or 0.45
				local restT = def.RestTime or 0.35
				note.BeatTimer = (note.BeatTimer + dt) % (dashT + restT)
				speedMult = if note.BeatTimer < dashT then (def.DashMult or 2.2) else 0.05
			elseif trait == "boss" and not frozen then
				note.SilenceTimer += dt
				if note.SilenceTimer >= (def.SilenceInterval or 7.0) then
					note.SilenceTimer = 0
					local np = note.Root.CFrame.Position
					local bestSinger: any = nil
					local bestD = def.SilenceRadius or 14
					for _, singer in game_.Singers do
						if (singer.SilenceTimer or 0) <= 0 then
							local d = flatDist(np, singer.Position)
							if d <= bestD then
								bestD = d
								bestSinger = singer
							end
						end
					end
					if bestSinger then
						bestSinger.SilenceTimer = def.SilenceDuration or 1.8
						ringEffect(bestSinger.Position + Vector3.new(0, 1.5, 0), 2.8, Color3.fromRGB(110, 40, 150), 0.5)
						floatText(bestSinger.Position + Vector3.new(0, 3.6, 0), "SILENCE", Color3.fromRGB(190, 120, 255))
						game_.Dirty = true
					end
				end
			end

			local tier = mapTier()
			local speedScale = difficulty().SpeedMult * (if tier then tier.SpeedMult else 1)
			if game_.Endless then
				speedScale *= Rules.EndlessScaling(game_.EndlessRound).SpeedMult
			end
			local speed = def.Speed * speedScale * speedMult
			if note.SlowTimer > 0 then
				note.SlowTimer -= dt
				if note.SlowTimer <= 0 then
					note.SlowTimer = 0
					note.SlowMult = 1
				else
					speed *= note.SlowMult
				end
			end
			if not frozen then
				note.Distance += speed * dt
			end
			if note.Distance >= pathLength then
				note.Alive = false
				note.Leaked = true
			else
				local pos, dir = pointAt(note.Distance)
				local bob = if frozen or speedMult == 0 then 0 else math.sin(note.Distance * 1.6 + note.Id) * 0.12
				local at = pos + Vector3.new(0, def.Size * 0.5 + 0.1 + bob, 0)
				note.Model:PivotTo(CFrame.lookAt(at, at + dir))
			end
		end
	end
end

local function notePosition(note: any): Vector3
	return note.Root.CFrame.Position
end

-- Alto gold bonus: every living Alto adds its goldPerKill to each defeat.
local function altoGoldBonus(): number
	local n = 0
	for _, singer in game_.Singers do
		if singer.Voice == "alto" then
			n += singer.Stats.GoldPerKill
		end
	end
	return n
end

-- Harmony assists from Altos whose aura covers the attacking singer.
local function harmonyAssists(from: any): (number, number)
	local jazz, folk = 0, 0
	if not from then
		return jazz, folk
	end
	for _, other in game_.Singers do
		if other.Voice == "alto" and other.Stats.AuraRange > 0 and (other.Stats.JazzCapBonus > 0 or other.Stats.FolkAssist > 0) then
			local a, b = from.Position, other.Position
			if math.sqrt((a.X - b.X) ^ 2 + (a.Z - b.Z) ^ 2) <= other.Stats.AuraRange then
				jazz = math.max(jazz, other.Stats.JazzCapBonus)
				folk = math.max(folk, other.Stats.FolkAssist)
			end
		end
	end
	return jazz, folk
end

-- Finds the placed troop that owns an activated ability so its damage is credited.
local function abilityOwner(voices: { string }): any
	for _, voice in voices do
		for _, singer in game_.Singers do
			if singer.Voice == voice then
				return singer
			end
		end
	end
	return nil
end

-- Applies damage with Jazz/Folk/Fermata filtering. Returns true if damage landed.
local function damageNote(note: any, amount: number, from: any, ignoreFilters: boolean?): boolean
	if not note.Alive then
		return false
	end
	local filtered = amount
	if not ignoreFilters then
		local jazz, folk = harmonyAssists(from)
		filtered = Rules.FilterDamage(note.Style, amount, { JazzCapBonus = jazz, FolkAssist = folk })
		if note.Style == "jazz" and amount > Rules.JazzCap + jazz then
			floatText(notePosition(note), "CAP", P.GoldLight)
		elseif note.Style == "folk" and filtered <= 0 and amount > 0 then
			floatText(notePosition(note), "BLOCK", Color3.fromRGB(196, 150, 100))
			return false
		end
		if note.FermataPaused then
			filtered *= (note.Def.ShieldMult or 0.5)
		end
	end
	if (note.ExposedTimer or 0) > 0 then
		filtered *= 1.15
	end
	if filtered <= 0 then
		return false
	end
	local hpBefore = note.Hp
	note.Hp -= filtered
	local dealt = math.min(filtered, math.max(0, hpBefore))
	if from and dealt > 0 then
		from.DamageDealt = (from.DamageDealt or 0) + dealt
	end
	if dealt > 0 then
		-- Replicated hit info so each client can draw its own FX-settings-aware damage popup.
		note.HitSeq = (note.HitSeq or 0) + 1
		note.Model:SetAttribute("LastHit", dealt)
		note.Model:SetAttribute("HitBy", if from then from.Id else 0)
		note.Model:SetAttribute("HitSeq", note.HitSeq)
	end
	if note.Hp <= 0 then
		note.Alive = false
		local killGold = note.Def.Gold + altoGoldBonus()
		if from and from.Voice == "frosh" then
			killGold += 1
		end
		if game_.Endless then
			killGold = Rules.EndlessKillGold(killGold, game_.EndlessRound)
		end
		game_.Gold += killGold
		if note.Def.Trait == "splitter" then
			local hard = difficultyId == "hard" or difficultyId == "maestro"
			local count = if hard then (note.Def.SplitCountHard or 3) else (note.Def.SplitCount or 2)
			for i = 1, count do
				spawnNote(note.Def.SplitKind or "eighth", "normal", math.max(0, note.Distance - 0.5 + (i - 1) * 0.4))
			end
		end
		game_.Dirty = true
	else
		note.HpGui.Enabled = note.Revealed
		refreshNoteHp(note)
		local frac = math.clamp(note.Hp / note.MaxHp, 0, 1)
		if note.Def.Boss then
			if not note.Phase66Done and frac <= 0.66 then
				note.Phase66Done = true
				spawnNote("eighth", "normal", math.max(0, note.Distance - 0.4))
				spawnNote("eighth", "normal", note.Distance)
				spawnNote("divisi", "normal", math.max(0, note.Distance + 0.4))
				ringEffect(notePosition(note), 4.5, P.Crimson, 0.45)
			elseif not note.Phase33Done and frac <= 0.33 then
				note.Phase33Done = true
				spawnNote("eighth", "normal", math.max(0, note.Distance - 0.4))
				spawnNote("eighth", "normal", note.Distance)
				spawnNote("divisi", "normal", math.max(0, note.Distance + 0.4))
				ringEffect(notePosition(note), 5.0, P.GoldLight, 0.45)
			end
			game_.Dirty = true
		end
	end
	return true
end

local function sweepNotes()
	for i = #game_.Notes, 1, -1 do
		local note = game_.Notes[i]
		if not note.Alive then
			if note.Leaked then
				game_.Lives = math.max(0, game_.Lives - 1)
			end
			note.Model:Destroy()
			table.remove(game_.Notes, i)
			game_.Dirty = true
		end
	end
end

local function livingNotes(): number
	local count = 0
	for _, note in game_.Notes do
		if note.Alive then
			count += 1
		end
	end
	return count
end

--------------------------------------------------------------------------------
-- Shots
--------------------------------------------------------------------------------

local function spawnShot(from: Vector3, target: any, shot: { [string]: any })
	local color = shot.Color
	local glow = if shot.Kind == "bass" or shot.Kind == "andy" then P.GoldLight else color:Lerp(Color3.new(1, 1, 1), 0.35)
	if shot.Kind == "andy" then
		glow = P.Ice
	end
	local p = ball({ Name = "Shot", Size = Vector3.new(0.55, 0.55, 0.55), Position = from, Color = glow, Material = Enum.Material.Neon, CanQuery = false }, shotsFolder)
	p:SetAttribute("Voice", shot.Kind or "tenor")
	p:SetAttribute("FromId", if shot.From then shot.From.Id else 0)
	shot.Part = p
	shot.Target = target
	shot.Aim = notePosition(target)
	table.insert(game_.Shots, shot)
end


local function nearestOther(from: Vector3, seen: { [any]: boolean }, range: number, preferDifferent: boolean, fromNote: any): any
	local best = nil
	local bestD = range
	local bestDiff = nil
	local bestDiffD = range
	for _, note in game_.Notes do
		if note.Alive and note.Revealed and not seen[note] then
			local d = (notePosition(note) - from).Magnitude
			if d <= bestD then
				bestD = d
				best = note
			end
			if preferDifferent and fromNote and note.Def ~= fromNote.Def and d <= bestDiffD then
				bestDiffD = d
				bestDiff = note
			end
		end
	end
	if preferDifferent and bestDiff then
		return bestDiff
	end
	return best
end

local function isHeavy(note: any): boolean
	return note.Def.Name == "Whole"
end

local function hitDamageFor(shot: any, note: any): number
	local dmg = shot.Damage
	if (shot.HeavyBonusMult or 1) > 1 and isHeavy(note) then
		dmg *= shot.HeavyBonusMult
	end
	local from = shot.From
	if from then
		local v = from.Voice
		if v == "lyrictenor" and note.MaxHp > 0 and (note.Hp / note.MaxHp) > 0.75 then
			dmg *= 1.25
		elseif v == "falsettist" and (note.FermataPaused or note.Def.Trait == "fermata" or note.Style == "folk") then
			dmg *= 1.5
		elseif (v == "trumpeter" or v == "profundo") and (note.Def.Boss or note.MaxHp >= 120 or isHeavy(note)) then
			dmg *= 1.35
		elseif v == "organist" and (note.SlowTimer or 0) > 0 then
			dmg *= 1.25
		elseif v == "cantor" and (note.SlowTimer or 0) > 0 then
			dmg *= 1.20
		end
	end
	return dmg
end

local function shotArrived(shot: any)
	local hit = shot.Target
	local hitAlive = hit.Alive and hit.Model.Parent ~= nil
	local impact = if hitAlive then notePosition(hit) else shot.Aim
	local from = shot.From
	local damagedCount = 0

	if (shot.Splash or 0) > 0 then
		local splashRadius = shot.Splash
		-- Gospel Belter Call and Response: widen splash by +35% when 3+ notes are in range.
		if from and from.Voice == "gospel" then
			local nearby = 0
			for _, note in game_.Notes do
				if note.Alive and (notePosition(note) - impact).Magnitude <= splashRadius then
					nearby += 1
				end
			end
			if nearby >= 3 then
				splashRadius *= 1.35
			end
		end
		ringEffect(impact, splashRadius, P.Amber, 0.3)
		local inSplash = {}
		for _, note in game_.Notes do
			if note.Alive and (notePosition(note) - impact).Magnitude <= splashRadius then
				table.insert(inSplash, note)
			end
		end
		local mult = 1
		if (shot.ClusterMin or 0) > 0 and #inSplash >= shot.ClusterMin then
			mult = shot.ClusterMult or 1.25
		end
		for _, note in inSplash do
			if damageNote(note, hitDamageFor(shot, note) * mult, from) then
				damagedCount += 1
			end
			if (shot.SplashSlowDuration or 0) > 0 and note.Alive then
				applySlow(note, shot.SplashSlowDuration, shot.SplashSlowMult or 0.65)
			end
		end
	elseif hitAlive then
		local prevSlow = hit.SlowTimer or 0
		if damageNote(hit, hitDamageFor(shot, hit), from) then
			damagedCount += 1
		end
		if (shot.HitSlowDuration or 0) > 0 and hit.Alive then
			applySlow(hit, shot.HitSlowDuration, shot.HitSlowMult or 0.7)
		end
		-- Baritone Foundation: knock Folk notes back along the path.
		if (shot.KnockbackFolk or 0) > 0 and hit.Alive and hit.Style == "folk" then
			hit.Distance = math.max(0, hit.Distance - shot.KnockbackFolk)
		end
		-- Beatboxer Tempo Lock: every 4th hit knocks target back along the path.
		if from and from.Voice == "beatboxer" and hit.Alive then
			from.ShotCount = (from.ShotCount or 0) + 1
			if from.ShotCount % 4 == 0 then
				local kb = if hit.Def.Boss then 0.4 else 1.2
				hit.Distance = math.max(0, hit.Distance - kb)
				floatText(notePosition(hit), "BEAT", Color3.fromRGB(160, 220, 255))
			end
		end
		-- Collectible single-target signature mechanics.
		if from and not shot.IsChain then
			local v = from.Voice
			if v == "scholar" and hit.Alive then
				if from.AnalysisTargetId == hit.Id then
					from.AnalysisHits = (from.AnalysisHits or 0) + 1
				else
					from.AnalysisTargetId = hit.Id
					from.AnalysisHits = 1
				end
				if from.AnalysisHits >= 2 and from.AnalysisHits % 2 == 0 then
					hit.ExposedTimer = math.max(hit.ExposedTimer or 0, 3.5)
				end
			elseif v == "balladeer" and hit.Alive then
				if (hit.StoryMarkTimer or 0) > 0 then
					applySlow(hit, 1.5, 0.85)
				end
				hit.StoryMarkTimer = 4.0
			elseif v == "clarinetist" and (shot.AttackIndex or 0) > 0 and shot.AttackIndex % 3 == 0 then
				local pierced = nearestOther(impact, { [hit] = true }, Config.Px(110), false, hit)
				if pierced then
					damageNote(pierced, hitDamageFor(shot, pierced) * 0.75, from)
				end
			elseif v == "cantor" and hit.Alive then
				if from.ChantTargetId == hit.Id and prevSlow > 0 then
					hit.SlowTimer = math.min(4.5, math.max(hit.SlowTimer or 0, prevSlow) + 0.7)
				end
				from.ChantTargetId = hit.Id
			elseif v == "hornist" and (shot.AttackIndex or 0) > 0 and shot.AttackIndex % 3 == 0 and hit.Alive then
				applySlow(hit, 2.0, 0.70)
			elseif v == "profundo" and hit.Alive and (hit.SubBassCooldown or 0) <= 0 then
				local kb = if hit.Def.Boss then 0.4 else 0.9
				hit.Distance = math.max(0, hit.Distance - kb)
				hit.SubBassCooldown = 1.4
			end
		end
	end

	-- Grand Organist Pedal Point: every 3rd attack spawns a resonant organ damage zone (max 1 active).
	if from and from.Voice == "grandorganist" and (shot.AttackIndex or 0) > 0 and shot.AttackIndex % 3 == 0 then
		for zi = #game_.ToccataZones, 1, -1 do
			local z = game_.ToccataZones[zi]
			if z.PedalOwnerId == from.Id then
				if z.Part and z.Part.Parent then
					z.Part:Destroy()
				end
				table.remove(game_.ToccataZones, zi)
			end
		end
		local pad = uprightCylinder({
			Name = "PedalPointZone",
			Height = 0.08,
			Diameter = 9.0,
			CFrame = CFrame.new(impact.X, Config.PathTop + 0.04, impact.Z),
			Color = Color3.fromRGB(220, 170, 90),
			Material = Enum.Material.Neon,
			Transparency = 0.55,
			CanQuery = false,
			CanCollide = false,
		}, fxFolder)
		table.insert(game_.ToccataZones, {
			Position = impact,
			Radius = 4.5,
			Damage = shot.Damage * 0.50,
			PulseInterval = 0.7,
			PulseTimer = 0,
			Life = 3.5,
			Part = pad,
			Owner = from,
			PedalOwnerId = from.Id,
			Color = Color3.fromRGB(220, 170, 90),
		})
	end

	-- Countertenor trill / Boy Soprano Descant fan-out.
	if (shot.Trill or 1) > 1 and hitAlive then
		if from and from.Voice == "boysoprano" then
			local used: { [any]: boolean } = { [hit] = true }
			local range = from.Stats.Range
			for _ = 2, shot.Trill do
				local alt: any = nil
				local bestD = math.huge
				for _, note in game_.Notes do
					if note.Alive and note.Revealed and not used[note] then
						if flatDist(notePosition(note), from.Position) <= range then
							local d = (notePosition(note) - impact).Magnitude
							if d < bestD then
								bestD = d
								alt = note
							end
						end
					end
				end
				if alt then
					used[alt] = true
					damageNote(alt, hitDamageFor(shot, alt), from)
				elseif hit.Alive then
					damageNote(hit, hitDamageFor(shot, hit), from)
				end
			end
		else
			for _ = 2, shot.Trill do
				if hit.Alive then
					damageNote(hit, hitDamageFor(shot, hit), from)
				end
			end
		end
	end

	-- Prima Donna Climax: blasts briefly stun notes near the impact.
	if (shot.StunDuration or 0) > 0 then
		ringEffect(impact, math.max(shot.Splash or 0, 3), P.GoldLight, 0.3)
		for _, note in game_.Notes do
			if note.Alive and (notePosition(note) - impact).Magnitude <= math.max(shot.Splash or 0, 3) then
				applyStun(note, shot.StunDuration)
			end
		end
	end

	-- Choir Andy cue: freeze notes near the impact.
	if shot.Kind == "andy" and (shot.CueRadius or 0) > 0 then
		ringEffect(impact, shot.CueRadius, P.Ice, 0.35)
		for _, note in game_.Notes do
			if note.Alive and (notePosition(note) - impact).Magnitude <= shot.CueRadius then
				applyStun(note, shot.CueStunDuration or 0.6)
			end
		end
	end

	-- Tenor Crescendo streak.
	if shot.Crescendo and from then
		if (shot.Splash or 0) > 0 and damagedCount >= 1 then
			from.CrescendoStreak += 1
		else
			from.CrescendoStreak = 0
		end
	end

	-- Mezzo-Soprano Legato: consecutive hits build chain reach and grant a jump at 2+ stacks.
	local chainLeft = shot.ChainLeft or 0
	local chainRange = shot.ChainRange or 0
	if from and from.Voice == "mezzo" and hitAlive and not shot.IsChain then
		if from.LegatoTargetId == hit.Id then
			from.LegatoStacks = math.min(3, (from.LegatoStacks or 0) + 1)
		else
			from.LegatoTargetId = hit.Id
			from.LegatoStacks = 1
		end
		local stacks = from.LegatoStacks
		if stacks >= 2 and chainLeft < 1 then
			chainLeft = 1
		end
		local baseRange = if chainRange > 0 then chainRange else Config.Px(100)
		chainRange = baseRange * (1 + 0.15 * stacks)
	end

	-- Echo chain (with Harpist Glissando fresh-target priority).
	if chainLeft > 0 and hitAlive then
		local seen: { [any]: boolean } = { [hit] = true }
		local cursor = hit
		local jumpDamage = shot.Damage * (shot.ChainScale or 0.65)
		local isHarpist = from ~= nil and from.Voice == "harpist"
		if isHarpist then
			from.GlissandoHits = from.GlissandoHits or {}
			from.GlissandoHits[hit.Id] = game_.MatchClock
		end
		for _ = chainLeft, 1, -1 do
			local nextNote: any = nil
			local freshBounce = false
			if isHarpist then
				local fromPos = notePosition(cursor)
				local bestD = chainRange
				for _, note in game_.Notes do
					if note.Alive and note.Revealed and not seen[note] then
						local lastAt = from.GlissandoHits[note.Id]
						if lastAt == nil or (game_.MatchClock - lastAt) >= 2.0 then
							local d = (notePosition(note) - fromPos).Magnitude
							if d <= bestD then
								bestD = d
								nextNote = note
								freshBounce = true
							end
						end
					end
				end
			end
			if not nextNote then
				nextNote = nearestOther(notePosition(cursor), seen, chainRange, shot.ChainPreferDifferent == true, cursor)
			end
			if not nextNote then
				break
			end
			seen[nextNote] = true
			if isHarpist then
				from.GlissandoHits[nextNote.Id] = game_.MatchClock
			end
			spawnShot(notePosition(cursor), nextNote, {
				Speed = shot.Speed * 1.1,
				Damage = if freshBounce then jumpDamage * 1.20 else jumpDamage,
				ChainLeft = 0,
				IsChain = true,
				Color = shot.Color,
				Kind = "soprano",
				From = from,
			})
			cursor = nextNote
			jumpDamage *= shot.ChainScale or 0.65
		end
	end
end

local function updateShots(dt: number)
	for i = #game_.Shots, 1, -1 do
		local shot = game_.Shots[i]
		if shot.Target.Alive and shot.Target.Model.Parent then
			shot.Aim = notePosition(shot.Target)
		end
		local pos = shot.Part.CFrame.Position
		local toAim = shot.Aim - pos
		local distance = toAim.Magnitude
		local step = shot.Speed * dt
		if distance <= step or distance < Config.Px(4) then
			shot.Part.Position = shot.Aim
			shotArrived(shot)
			shot.Part:Destroy()
			table.remove(game_.Shots, i)
		else
			shot.Part.Position = pos + toAim.Unit * step
		end
	end
end

--------------------------------------------------------------------------------
-- Singers
--------------------------------------------------------------------------------

local function refreshStats(singer: any)
	singer.Stats = Config.Stats(singer.Voice, singer.Left, singer.Right)
	singer.RevealGhost = singer.Stats.RevealGhost == true
end

local function sellValue(singer: any): number
	return Rules.SellValue(singer.Invested)
end

-- Aura multipliers from other singers (Alto).
local function damageMultiplier(singer: any): number
	local highestAura = 0
	for _, other in game_.Singers do
		if other ~= singer and other.Stats.AuraRange > 0 and other.Stats.AuraDamageBonus > 0 then
			if flatDist(singer.Position, other.Position) <= other.Stats.AuraRange then
				highestAura = math.max(highestAura, other.Stats.AuraDamageBonus)
			end
		end
	end
	return 1 + highestAura
end

local function upgradeDiscountFor(singer: any): number
	for _, other in game_.Singers do
		if other ~= singer then
			local passive = (Config.Passives :: any)[other.Voice]
			if passive and passive.Id == "sight_reading" then
				if flatDist(singer.Position, other.Position) <= Config.SightReadingRadius then
					return Config.SightReadingDiscount
				end
			end
		end
	end
	return 1
end

local function fireRateMultiplier(singer: any): number
	local highestAura = 0
	for _, other in game_.Singers do
		if other ~= singer and other.Stats.AuraRange > 0 and other.Stats.AuraFireRateBonus > 0 then
			if flatDist(singer.Position, other.Position) <= other.Stats.AuraRange then
				highestAura = math.max(highestAura, other.Stats.AuraFireRateBonus)
			end
		end
	end
	local mult = 1 + highestAura
	-- Quartet Synergy: +10% attack speed per unique nearby singer type (up to +40%).
	local passive = (Config.Passives :: any)[singer.Voice]
	if passive and passive.Id == "quartet" then
		local seen: { [string]: boolean } = { [singer.Voice] = true }
		local unique = 0
		for _, other in game_.Singers do
			if not seen[other.Voice] and flatDist(singer.Position, other.Position) <= singer.Stats.Range then
				seen[other.Voice] = true
				unique += 1
			end
		end
		mult += math.min(0.40, unique * 0.10)
	end
	-- Drumroll: +12% attack speed per consecutive shot on the same note (up to +60%).
	if passive and passive.Id == "drumroll" then
		mult += math.min(0.60, (singer.DrumrollStacks or 0) * 0.12)
	end
	-- Scat Singer Improvisation: alternates every 4 shots to +20% attack speed.
	if singer.Voice == "scat" and math.floor((singer.AttackCount or 0) / 4) % 2 == 1 then
		mult += 0.20
	end
	-- First Violinist Tremolo: +10% attack speed per sustained shot (up to +60%).
	if singer.Voice == "violinist" then
		mult += math.min(0.60, (singer.TremoloStacks or 0) * 0.10)
	end
	-- Nearby speed-conducting passives (Section Leader, Concertmaster, Choirmaster).
	local myRarity = Gacha.RarityOf(singer.Voice)
	local isEnsemble = myRarity ~= nil and myRarity.Id == "ensemble"
	local gotSection, gotConcert, gotChoir = false, false, false
	for _, other in game_.Singers do
		if other ~= singer and (other.SilenceTimer or 0) <= 0 then
			local ov = other.Voice
			if not gotSection and isEnsemble and ov == "sectionleader" and flatDist(singer.Position, other.Position) <= 8 then
				gotSection = true
				mult += 0.10
			elseif not gotConcert and ov == "concertmaster" and flatDist(singer.Position, other.Position) <= 10 then
				gotConcert = true
				mult += 0.15
			elseif not gotChoir and ov == "choirmaster" and flatDist(singer.Position, other.Position) <= 10 then
				gotChoir = true
				mult += 0.15
			end
		end
	end
	-- Cutoff active ability boost.
	if game_.CutoffBoostTimer > 0 then
		mult += 0.30
	end
	return mult
end

local function appliedBuffs(singer: any): { [string]: any }
	local buffs = {}
	local damageSources = {}
	local speedSources = {}
	for _, other in game_.Singers do
		if other ~= singer and other.Stats.AuraRange > 0 then
			local inRange = flatDist(singer.Position, other.Position) <= other.Stats.AuraRange
			if inRange and other.Stats.AuraDamageBonus > 0 then
				table.insert(damageSources, other)
			end
			if inRange and other.Stats.AuraFireRateBonus > 0 then
				table.insert(speedSources, other)
			end
		end
	end
	table.sort(damageSources, function(a, b)
		return a.Stats.AuraDamageBonus > b.Stats.AuraDamageBonus
	end)
	table.sort(speedSources, function(a, b)
		return a.Stats.AuraFireRateBonus > b.Stats.AuraFireRateBonus
	end)
	if #damageSources > 0 then
		local source = damageSources[1]
		table.insert(buffs, {
			Type = "damage",
			SourceId = source.Id,
			SourceVoice = source.Voice,
			Amount = source.Stats.AuraDamageBonus,
		})
	end
	if #speedSources > 0 then
		local source = speedSources[1]
		table.insert(buffs, {
			Type = "speed",
			SourceId = source.Id,
			SourceVoice = source.Voice,
			Amount = source.Stats.AuraFireRateBonus,
		})
	end
	if altoGoldBonus() > 0 then
		table.insert(buffs, {
			Type = "gold",
			SourceVoice = "alto",
			Amount = altoGoldBonus(),
		})
	end
	return buffs
end

local function pickTarget(singer: any): any
	local best = nil
	local bestScore = -math.huge
	local range = singer.Stats.Range
	if singer.Voice == "scat" and math.floor((singer.AttackCount or 0) / 4) % 2 == 0 then
		range *= 1.20
	end
	for _, note in game_.Notes do
		if note.Alive and note.Revealed then
			local distance = flatDist(notePosition(note), singer.Position)
			if distance <= range then
				local score
				if singer.Targeting == "Back" then
					score = -note.Distance
				elseif singer.Targeting == "Closest" then
					score = -distance
				elseif singer.Targeting == "Highest" then
					score = note.Hp
				else
					score = note.Distance
				end
				if score > bestScore then
					bestScore = score
					best = note
				end
			end
		end
	end
	return best
end

local function yawToward(from: Vector3, to: Vector3): number?
	local dx, dz = to.X - from.X, to.Z - from.Z
	if math.abs(dx) < 0.01 and math.abs(dz) < 0.01 then
		return nil
	end
	return math.atan2(-dx, -dz)
end

local rankMultiplier: (string) -> number

local function updateSingers(dt: number)
	for _, singer in game_.Singers do
		if (singer.SilenceTimer or 0) > 0 then
			singer.SilenceTimer = math.max(0, singer.SilenceTimer - dt)
			if singer.SilenceTimer <= 0 then
				game_.Dirty = true
			end
			continue
		end
		if singer.Voice == "violinist" then
			singer.TremoloIdle = (singer.TremoloIdle or 0) + dt
			if singer.TremoloIdle >= 2.5 then
				singer.TremoloStacks = 0
			end
		end
		singer.Cooldown -= dt
		if singer.Cooldown <= 0 then
			local target = pickTarget(singer)
			if target then
				singer.AttackCount = (singer.AttackCount or 0) + 1
				local passive = (Config.Passives :: any)[singer.Voice]
				if passive and passive.Id == "drumroll" then
					if singer.LastTargetId == target.Id then
						singer.DrumrollStacks = math.min(5, (singer.DrumrollStacks or 0) + 1)
					else
						singer.LastTargetId = target.Id
						singer.DrumrollStacks = 0
					end
				end
				if singer.Voice == "violinist" then
					singer.TremoloStacks = math.min(6, (singer.TremoloStacks or 0) + 1)
					singer.TremoloIdle = 0
				end
				local stats = singer.Stats
				local dmg = stats.Damage * damageMultiplier(singer) * rankMultiplier(singer.Voice)
				local splash = stats.Splash or 0
				if stats.Crescendo and singer.CrescendoStreak >= 3 then
					splash *= 1.55
					dmg *= 1.25
					singer.CrescendoStreak = 0
				end
				if singer.Voice == "hornist" and singer.AttackCount % 3 == 0 then
					dmg *= 1.25
				elseif singer.Voice == "harpsichordist" and singer.AttackCount % 4 == 0 then
					dmg *= 1.8
				elseif singer.Voice == "concertmaster" and singer.AttackCount % 4 == 0 then
					dmg *= 1.75
				end
				spawnShot(singer.Position + Vector3.new(0, 2.8, 0), target, {
					Speed = stats.ProjectileSpeed,
					Damage = dmg,
					Splash = splash,
					ChainLeft = stats.ChainJumps,
					ChainRange = stats.ChainRange,
					ChainScale = stats.ChainScale,
					ChainPreferDifferent = stats.ChainPreferDifferent,
					HitSlowDuration = stats.HitSlowDuration,
					HitSlowMult = stats.HitSlowMult,
					SplashSlowDuration = stats.SplashSlowDuration,
					SplashSlowMult = stats.SplashSlowMult,
					ClusterMin = stats.ClusterMin,
					ClusterMult = stats.ClusterMult,
					HeavyBonusMult = stats.HeavyBonusMult,
					Crescendo = stats.Crescendo,
					CueRadius = stats.CueRadius,
					CueStunDuration = stats.CueStunDuration,
					Trill = stats.Trill,
					KnockbackFolk = stats.KnockbackFolk,
					StunDuration = stats.StunDuration,
					AttackIndex = singer.AttackCount,
					Color = singer.Def.Color,
					Kind = singer.Voice,
					From = singer,
				})
				-- Flute Soloist Flutter Tongue: every 5th attack immediately fires a rapid bonus note.
				if singer.Voice == "flutist" and singer.AttackCount % 5 == 0 then
					spawnShot(singer.Position + Vector3.new(0, 2.9, 0), target, {
						Speed = stats.ProjectileSpeed * 1.35,
						Damage = dmg * 0.75,
						ChainLeft = 0,
						Trill = 1,
						IsBonus = true,
						Color = singer.Def.Color,
						Kind = singer.Voice,
						From = singer,
					})
				end
				singer.FaceYaw = yawToward(singer.Position, notePosition(target)) or singer.FaceYaw
				SingerModels.Sing(singer.Rig)
				singer.Cooldown = stats.FireRate / fireRateMultiplier(singer)
			else
				singer.Cooldown = 0
			end
		end
	end
end

local function findSinger(id: any): any
	if typeof(id) ~= "number" then
		return nil
	end
	for _, singer in game_.Singers do
		if singer.Id == id then
			return singer
		end
	end
	return nil
end

local function singerPositions(): { Vector3 }
	local list = {}
	for _, singer in game_.Singers do
		table.insert(list, singer.Position)
	end
	return list
end

function rankMultiplier(voice: string): number
	return Gacha.RankMultiplier(game_.Profile, voice)
end

local function singerUnlocked(voice: string): boolean
	if game_.UnlockAll then
		return true
	end
	-- Auditions can unlock any character early, including the new Audition singers.
	if game_.Profile.Owned[voice] then
		return true
	end
	if voice == "andy" then
		return game_.AndyUnlocked
	end
	local need = Levels.SingerUnlockStage[voice]
	return need ~= nil and game_.UnlockedStage >= need
end


--------------------------------------------------------------------------------
-- Waves
--------------------------------------------------------------------------------

local function flattenWave(wave: any): { { string } }
	local list = {}
	for _, entry in wave.Entries do
		for _ = 1, entry[3] do
			table.insert(list, { entry[1], entry[2] })
		end
	end
	return list
end

local function beginWave(): boolean
	if game_.Phase ~= "ready" and game_.Phase ~= "between" then
		return false
	end
	game_.Started = true
	local wave
	if game_.Endless then
		game_.EndlessRound += 1
		if game_.EndlessRound > game_.BestEndlessRound then
			game_.BestEndlessRound = game_.EndlessRound
		end
		wave = Rules.BuildEndlessWave(game_.EndlessRound)
	else
		wave = waves[game_.WaveIndex]
	end
	game_.Queue = flattenWave(wave)
	game_.SpawnGap = wave.SpawnGap
	game_.SpawnTimer = 0
	game_.Phase = "spawning"
	tutorialEvent("started")
	game_.Dirty = true
	return true
end

local function onStageCleared()
	local idx = game_.StageIndex
	game_.Cleared[idx] = true
	local st = Levels.Stages[idx]
	if st and st.Campaign == "carol_act1" then
		local nextMov = (st.MovementNumber or 1) + 1
		if nextMov <= Levels.CarolAct1Count and game_.UnlockedCarolAct1 < nextMov then
			game_.UnlockedCarolAct1 = nextMov
		end
		-- Clearing the Act I finale (Movement 16) opens Act II Movement 17.
		if (st.MovementNumber or 1) >= Levels.CarolAct1Count and game_.UnlockedCarolAct2 < Levels.CarolAct2Start then
			game_.UnlockedCarolAct2 = Levels.CarolAct2Start
		end
	elseif st and st.Campaign == "carol_act2" then
		local maxAct2 = Levels.CarolAct2Start + Levels.CarolAct2Count - 1
		if idx < maxAct2 and game_.UnlockedCarolAct2 < idx + 1 then
			game_.UnlockedCarolAct2 = idx + 1
		end
	else
		if idx + 1 <= Levels.PlaytestCount and game_.UnlockedStage < idx + 1 then
			game_.UnlockedStage = idx + 1
		end
		if idx == Levels.PlaytestCount and not game_.AndyUnlocked then
			game_.AndyUnlocked = true
			game_.AndyJustUnlocked = true
			tutorialEvent("andy")
		end
	end
	if PD.checkBadges then
		PD.checkBadges()
	end
end

local function tickDirector(dt: number, rawDt: number)
	if game_.Phase == "spawning" then
		game_.SpawnTimer += dt
		local spawned = false
		if #game_.Queue > 0 and game_.SpawnTimer >= game_.SpawnGap then
			game_.SpawnTimer = 0
			local item = table.remove(game_.Queue, 1) :: { string }
			spawnNote(item[1], item[2])
			spawned = true
		end
		if #game_.Queue == 0 and livingNotes() == 0 and not spawned then
			local clearedWave = game_.WaveIndex
			local bonus = Rules.WaveClearGold(clearedWave)
			game_.Gold += bonus
			game_.WaveClearGold = bonus
			game_.WaveClearTickets = 0
			game_.WaveClearSeq += 1
			if game_.Endless then
				-- Endless never ends in victory: keep going until the notes take the Home Base.
				game_.WaveIndex += 1
				game_.Phase = "between"
				if game_.Speed == 2 then
					game_.AutoNext = true
					game_.BetweenTimer = Rules.AutoNextDelay
				else
					game_.AutoNext = false
					game_.BetweenTimer = 0
				end
			elseif game_.WaveIndex >= #waves then
				game_.Phase = "won"
				game_.StoryWaves = #waves
				local clearedStage = Levels.Stages[game_.StageIndex]
				local isTutorial = clearedStage ~= nil and (clearedStage.Campaign or "playtest") == "playtest"
				local comboKey = Rules.ClearComboKey(if clearedStage then (clearedStage.Id or game_.StageIndex) else game_.StageIndex, difficultyId, game_.Modifiers)
				if typeof(game_.Profile.ClearedCombos) ~= "table" then
					game_.Profile.ClearedCombos = {}
				end
				local alreadyCleared = game_.Profile.ClearedCombos[comboKey] == true
				local baseTickets = Config.MatchTicketReward(stage.MapTier or "easy", difficultyId)
				local stageBefore = Rules.StageClearedBefore(if clearedStage then (clearedStage.Id or game_.StageIndex) else game_.StageIndex, game_.Cleared, game_.StageIndex, game_.Profile.ClearedCombos)
				local matchTickets, clearKind = Rules.ClearTicketAward(baseTickets, isTutorial, alreadyCleared, stageBefore)
				game_.Profile.ClearedCombos[comboKey] = true
				game_.Profile.Tickets += matchTickets
				game_.WaveClearTickets = matchTickets
				game_.ClearTicketKind = clearKind
				game_.ClearTicketReward = matchTickets
				game_.TutorialGiftTickets = 0
				if isTutorial and game_.StageIndex == Levels.PlaytestCount and game_.Profile.TutorialGiftClaimed ~= true then
					game_.Profile.TutorialGiftClaimed = true
					game_.Profile.Tickets += Config.TUTORIAL_CLEAR_TICKET_GIFT
					game_.TutorialGiftTickets = Config.TUTORIAL_CLEAR_TICKET_GIFT
				end
				onStageCleared()
			else
				game_.WaveIndex += 1
				game_.Phase = "between"
				-- At 2x speed, keep 2x and auto-start the next wave after 3 real seconds.
				-- At 1x speed, pause until the player presses Next or Space.
				if game_.Speed == 2 then
					game_.AutoNext = true
					game_.BetweenTimer = Rules.AutoNextDelay
				else
					game_.AutoNext = false
					game_.BetweenTimer = 0
				end
			end
			game_.Dirty = true
		end
	elseif game_.Phase == "between" then
		if game_.AutoNext then
			-- Real-time countdown, not scaled by speed.
			game_.BetweenTimer -= rawDt
			game_.Dirty = true
			if game_.BetweenTimer <= 0 then
				game_.BetweenTimer = 0
				game_.AutoNext = false
				beginWave()
			end
		end
	end
end

--------------------------------------------------------------------------------
-- Snapshots
--------------------------------------------------------------------------------

local function snapshot(): { [string]: any }
	local singers = {}
	for _, singer in game_.Singers do
		table.insert(singers, {
			Id = singer.Id,
			Voice = singer.Voice,
			Position = singer.Position,
			Left = singer.Left,
			Right = singer.Right,
			Upgraded = singer.Left + singer.Right > 0,
			Targeting = singer.Targeting,
			Invested = singer.Invested,
			SellValue = sellValue(singer),
			Damage = singer.Stats.Damage,
			Range = singer.Stats.Range,
			AuraRange = singer.Stats.AuraRange,
			DamageMult = damageMultiplier(singer),
			FireRateMult = fireRateMultiplier(singer),
			AppliedBuffs = appliedBuffs(singer),
			UpgradeDiscount = upgradeDiscountFor(singer),
			Rarity = (Gacha.RarityOf(singer.Voice) or { Id = "ensemble" }).Id,
			Silenced = (singer.SilenceTimer or 0) > 0,
			RevealGhost = singer.RevealGhost == true,
			DamageDealt = math.floor((singer.DamageDealt or 0) + 0.5),
			RankMult = rankMultiplier(singer.Voice),
		})
	end
	local unlocked = {}
	for _, voice in Config.AllVoices do
		unlocked[voice] = singerUnlocked(voice)
	end
	local owned = {}
	local ranks = {}
	for _, voice in Config.AllVoices do
		owned[voice] = singerUnlocked(voice)
		ranks[voice] = game_.Profile.Ranks[voice] or 0
	end
	local cleared = {}
	for i = 1, #Levels.Stages do
		cleared[i] = game_.Cleared[i] == true
	end
	local abilities = {}
	for _, ab in Config.Abilities do
		local placed = false
		for _, singer in game_.Singers do
			if table.find(ab.Voices, singer.Voice) then
				placed = true
				break
			end
		end
		if placed then
			local cd = math.max(0, game_.AbilityCooldowns[ab.Id] or 0)
			table.insert(abilities, {
				Id = ab.Id,
				Name = ab.Name,
				Summary = ab.Summary,
				Cooldown = cd,
				MaxCooldown = ab.Cooldown,
				Ready = cd <= 0,
				Color = ab.Color,
			})
		end
	end
	local boss: any = nil
	for _, note in game_.Notes do
		if note.Alive and note.Def.Boss then
			boss = { Name = note.Def.Name, Hp = math.ceil(note.Hp), MaxHp = note.MaxHp }
			break
		end
	end
	return {
		StageIndex = game_.StageIndex,
		StageName = stage.Name,
		StageCount = #Levels.Stages,
		TotalWaves = #waves,
		Gold = game_.Gold,
		Lives = game_.Lives,
		Phase = game_.Phase,
		Wave = if game_.Started then math.min(game_.WaveIndex, #waves) else 0,
		Difficulty = difficultyId,
		BetweenTimer = math.max(0, game_.BetweenTimer),
		AutoNext = game_.AutoNext,
		Speed = game_.Speed,
		Singers = singers,
		SelectedId = game_.SelectedId,
		Toast = game_.Toast,
		ToastSeq = game_.ToastSeq,
		UnlockedStage = if game_.UnlockAll then Levels.PlaytestCount else game_.UnlockedStage,
		UnlockedCarolAct1 = if game_.UnlockAll then Levels.CarolAct1Count else game_.UnlockedCarolAct1,
		UnlockedCarolAct2 = if game_.UnlockAll then (Levels.CarolAct2Start + Levels.CarolAct2Count - 1) else game_.UnlockedCarolAct2,
		ClearTicketKind = game_.ClearTicketKind,
		ClearTicketReward = game_.ClearTicketReward,
		Endless = game_.Endless == true,
		EndlessRound = game_.EndlessRound,
		StoryWaves = if game_.StoryWaves > 0 then game_.StoryWaves else #waves,
		EndlessHpMult = if game_.Endless then Rules.EndlessScaling(game_.EndlessRound).HpMult else 1,
		EndlessSpeedMult = if game_.Endless then Rules.EndlessScaling(game_.EndlessRound).SpeedMult else 1,
		EndlessEligible = game_.Phase == "won" and not game_.Endless and Rules.CanEnterEndless(stage),
		Campaign = stage.Campaign or "playtest",
		MapTier = stage.MapTier,
		MovementNumber = stage.MovementNumber,
		BoardCols = stageBoard().Cols,
		BoardRows = stageBoard().Rows,
		Cleared = cleared,
		ClearedCombos = table.clone(game_.Profile.ClearedCombos or {}),
		AndyUnlocked = game_.AndyUnlocked or game_.UnlockAll,
		AndyJustUnlocked = game_.AndyJustUnlocked,
		UnlockAll = game_.UnlockAll,
		SingerUnlocked = unlocked,
		TutorialSeq = game_.TutorialSeq,
		TutorialEvents = table.clone(game_.TutorialEvents),
		Tickets = game_.Profile.Tickets,
		Owned = owned,
		Ranks = ranks,
		Levels = table.clone(game_.Profile.Levels),
		Duplicates = table.clone(game_.Profile.Duplicates),
		Loadout = table.clone(game_.Profile.Loadout),
		SinceRare = game_.Profile.SinceRare,
		SinceEpic = game_.Profile.SinceEpic,
		Pulls = game_.Profile.Pulls,
		WaveClearSeq = game_.WaveClearSeq,
		WaveClearGold = game_.WaveClearGold,
		WaveClearTickets = game_.WaveClearTickets,
		TutorialGiftTickets = game_.TutorialGiftTickets,
		TutorialGiftClaimed = game_.Profile.TutorialGiftClaimed == true,
		AudioMuted = game_.AudioMuted == true,
		AudioInitialized = game_.AudioInitialized == true,
		ShowDetails = game_.ShowDetails == true,
		TutorialComplete = tutorialDone(),
		PullSeq = game_.PullSeq,
		PullResults = table.clone(game_.PullResults),
		OwnedCosmetics = table.clone(game_.OwnedCosmetics),
		EquippedCosmetics = table.clone(game_.EquippedCosmetics),
		FavoriteSinger = game_.FavoriteSinger,
		Stats = {
			StagesCleared = (function()
				local n = 0
				for _, done in game_.Cleared do
					if done then
						n += 1
					end
				end
				return n
			end)(),
			TotalStages = #Levels.Stages,
			BestEndlessRound = game_.BestEndlessRound,
			AuditionsPulled = game_.Profile.Pulls or 0,
			CosmeticsOwned = Cosmetics.CountOwned(game_.OwnedCosmetics),
		},
		Abilities = abilities,
		Boss = boss,
	}
end

local function broadcast()
	local state = snapshot()
	for _, player in Players:GetPlayers() do
		remote("StateUpdate"):FireClient(player, state)
	end
	game_.Dirty = false
end

--------------------------------------------------------------------------------
-- Player actions
--------------------------------------------------------------------------------

local function onPlace(player: Player, voice: any, x: any, z: any)
	if not isPlaying() then
		return
	end
	if typeof(voice) ~= "string" or typeof(x) ~= "number" or typeof(z) ~= "number" then
		return
	end
	if x ~= x or z ~= z then
		return
	end
	local def = Config.Singers[voice]
	if not def then
		return
	end
	if not singerUnlocked(voice) then
		toast(Rules.PlacementMessage("locked"))
		return
	end
	local issue = Rules.PlacementIssue(stageBoard(), stage, x, z, singerPositions())
	if issue then
		toast(Rules.PlacementMessage(issue))
		return
	end
	if game_.Gold < Config.ScaledCost(def.Cost, difficultyId) then
		toast("Not enough gold for " .. def.Name .. ".")
		return
	end
	local placeCost = Config.ScaledCost(def.Cost, difficultyId)
	game_.Gold -= placeCost
	local id = newId()
	local at = Vector3.new(x, Config.LawnTop, z)
	local rig = SingerModels.Create(voice)
	local model = rig.Model
	model:SetAttribute("SingerId", id)
	SingerModels.PlaceAt(rig, at, math.rad(-90))
	model.Parent = singersFolder
	local singer = {
		Id = id,
		Voice = voice,
		Def = def,
		Position = at,
		Left = 0,
		Right = 0,
		Targeting = def.DefaultTargeting,
		Invested = placeCost,
		Cooldown = 0.2,
		CrescendoStreak = 0,
		Model = model,
		Rig = rig,
		DamageDealt = 0,
		FaceYaw = nil,
		Clock = math.random() * 3,
		Stats = nil,
	}
	refreshStats(singer)
	table.insert(game_.Singers, singer)
	game_.SelectedId = id
	tutorialEvent("placed")
	tutorialEvent("placed_" .. voice)
	game_.Dirty = true
end

local function onUpgrade(player: Player, id: any, path: any)
	if not isPlaying() then
		return
	end
	local singer = findSinger(id)
	if not singer or (path ~= "left" and path ~= "right") then
		return
	end
	local issue = Rules.UpgradeIssue(singer.Left, singer.Right, path)
	if issue then
		toast(Rules.UpgradeMessage(issue))
		return
	end
	local tier = if path == "left" then singer.Left else singer.Right
	local rarity = Gacha.RarityOf(singer.Voice)
	local baseCost = Config.UpgradeCost(path, tier, if rarity then rarity.Id else "ensemble") :: number
	local cost = Config.ScaledCost(baseCost, difficultyId, upgradeDiscountFor(singer))
	if game_.Gold < cost then
		toast("Not enough gold for that upgrade.")
		return
	end
	game_.Gold -= cost
	if path == "left" then
		singer.Left += 1
	else
		singer.Right += 1
	end
	singer.Invested += cost
	refreshStats(singer)
	SingerModels.SetUpgraded(singer.Rig, true)
	tutorialEvent("upgraded")
	game_.Dirty = true
end

local function onTargetMode(player: Player, id: any, mode: any)
	local singer = findSinger(id)
	if not singer or typeof(mode) ~= "string" then
		return
	end
	if table.find(Config.TargetModes, mode) then
		singer.Targeting = mode
		tutorialEvent("targeted")
		game_.Dirty = true
	end
end

local function onSell(player: Player, id: any)
	if not isPlaying() then
		return
	end
	local singer = findSinger(id)
	if not singer then
		return
	end
	game_.Gold += sellValue(singer)
	singer.Model:Destroy()
	local index = table.find(game_.Singers, singer)
	if index then
		table.remove(game_.Singers, index)
	end
	if game_.SelectedId == singer.Id then
		game_.SelectedId = nil
	end
	tutorialEvent("sold")
	game_.Dirty = true
end

local function onSelect(player: Player, id: any)
	if id == nil then
		game_.SelectedId = nil
	else
		local singer = findSinger(id)
		game_.SelectedId = if singer then singer.Id else nil
		if singer then
			tutorialEvent("selected")
		end
	end
	game_.Dirty = true
end

local function onRoundButton(player: Player)
	if not isPlaying() then
		return
	end
	if game_.Phase == "spawning" then
		game_.Speed = if game_.Speed == 1 then 2 else 1
		if game_.Speed == 2 then
			tutorialEvent("speed2")
		end
	else
		beginWave()
	end
	game_.Dirty = true
end

local function clearDynamic()
	notesFolder:ClearAllChildren()
	singersFolder:ClearAllChildren()
	shotsFolder:ClearAllChildren()
	fxFolder:ClearAllChildren()
	game_.Notes = {}
	game_.Singers = {}
	game_.Shots = {}
	game_.Effects = {}
	game_.ToccataZones = {}
	game_.AbilityCooldowns = {}
	game_.CutoffBoostTimer = 0
	game_.MatchClock = 0
end

local function loadStage(index: number)
	game_.StageIndex = index
	rebuildPath()
	clearDynamic()
	buildWorld(index)
	local tier = mapTier()
	game_.Gold = if tier and stage.Gold == nil then tier.StartGold else stage.Gold
	game_.Lives = if tier and stage.Lives == nil then tier.Lives else stage.Lives
	game_.Phase = "ready"
	game_.WaveIndex = 1
	game_.TutorialGiftTickets = 0
	game_.ClearTicketKind = ""
	game_.ClearTicketReward = 0
	game_.Endless = false
	game_.EndlessRound = 0
	game_.StoryWaves = 0
	game_.Started = false
	game_.Queue = {}
	game_.SpawnTimer = 0
	game_.BetweenTimer = 0
	game_.AutoNext = false
	game_.Speed = 1
	game_.SelectedId = nil
	game_.Toast = ""
	game_.AndyJustUnlocked = false
	game_.Dirty = true
end

-- Continue in Endless: resume a cleared eligible stage (the Insane rounds for now)
-- with every placed singer, upgrade, gold and remaining life intact.
local function onEnterEndless(_player: Player)
	if game_.Phase ~= "won" or game_.Endless then
		return
	end
	if not Rules.CanEnterEndless(stage) then
		toast("Endless Mode is not available on this stage.")
		return
	end
	game_.Endless = true
	game_.EndlessRound = 0
	if game_.StoryWaves <= 0 then
		game_.StoryWaves = #waves
	end
	game_.Phase = "between"
	game_.Queue = {}
	game_.SpawnTimer = 0
	game_.SelectedId = nil
	-- Respect the normal between-round flow: 2x auto-continues, 1x waits for Start.
	if game_.Speed == 2 then
		game_.AutoNext = true
		game_.BetweenTimer = Rules.AutoNextDelay
	else
		game_.AutoNext = false
		game_.BetweenTimer = 0
	end
	toast("Endless Mode! The notes grow stronger every round.")
	game_.Dirty = true
end

local function onRestart(player: Player)
	loadStage(game_.StageIndex)
end

local function onSelectStage(player: Player, index: any, difficultyArg: any)
	if typeof(difficultyArg) == "string" then
		for _, d in Config.Difficulties do
			if d.Id == difficultyArg then
				difficultyId = difficultyArg
			end
		end
	end
	if typeof(index) ~= "number" or index ~= math.floor(index) then
		return
	end
	if index < 1 or index > #Levels.Stages then
		return
	end
	if not isStageUnlocked(index) then
		local st = Levels.Stages[index]
		if st and (st.Campaign == "carol_act1" or st.Campaign == "carol_act2") and not tutorialDone() then
			toast("Complete Tutorial Stages 1 to 5 first.")
		else
			toast("Clear the earlier stages to unlock this one.")
		end
		return
	end
	loadStage(index)
end

local function onUnlockAll(player: Player, value: any)
	-- Live clients cannot toggle the dev unlock. The Lune harness calls this
	-- handler with a plain table instead of a Player instance.
	if typeof(player) ~= "table" then
		return
	end
	game_.UnlockAll = value == true
	if game_.UnlockAll then
		game_.Profile.Tickets = math.max(game_.Profile.Tickets, Gacha.UnlockAllTickets)
	end
	game_.Dirty = true
end

local function randomRoll(): number
	return math.random()
end

local function onPull(player: Player, count: any)
	if typeof(count) ~= "number" then
		return
	end
	if not tutorialDone() then
		toast("Complete Tutorial Stages 1 to 5 to unlock Auditions.")
		return
	end
	local results, reason = Gacha.Pull(game_.Profile, count, randomRoll)
	if not results then
		if reason == "tickets" then
			toast("Not enough Audition Tickets.")
		end
		return
	end
	game_.PullResults = results
	game_.PullSeq += 1
	game_.Dirty = true
	if PD.checkBadges then
		PD.checkBadges()
	end
end

local function onEquip(player: Player, slot: any, id: any)
	if typeof(slot) ~= "number" or typeof(id) ~= "string" then
		return
	end
	if not tutorialDone() then
		toast("Complete Tutorial Stages 1 to 5 to unlock Roster.")
		return
	end
	-- Tutorial unlocks count as owned for the loadout.
	for _, voice in Config.AllVoices do
		if singerUnlocked(voice) then
			game_.Profile.Owned[voice] = true
		end
	end
	local issue = Gacha.Equip(game_.Profile, slot, id, game_.UnlockAll)
	if issue == "locked" then
		toast("Audition for that singer first.")
	elseif issue then
		toast("That singer cannot go in that slot.")
	end
	game_.Dirty = true
end

--------------------------------------------------------------------------------
-- Boot
--------------------------------------------------------------------------------

buildLighting()
rebuildPath()
buildWorld(1)
game_.Gold = stage.Gold
game_.Lives = stage.Lives

local function cosmeticCategory(category: any): string?
	if category == "sfx" or category == "background" or category == "title" then
		return category
	end
	return nil
end

local function onBuyCosmetic(player: Player, category: any, id: any)
	local cat = cosmeticCategory(category)
	if not cat or typeof(id) ~= "string" then
		return
	end
	if not tutorialDone() then
		toast("Complete Tutorial Stages 1 to 5 to unlock the Shop.")
		return
	end
	local item = Cosmetics.Get(cat, id)
	if not item then
		return
	end
	if game_.OwnedCosmetics[id] then
		toast("You already own " .. item.Name .. ".")
		return
	end
	if game_.Profile.Tickets < item.Cost then
		toast("Not enough Audition Tickets.")
		return
	end
	game_.Profile.Tickets -= item.Cost
	game_.OwnedCosmetics[id] = true
	game_.EquippedCosmetics[Cosmetics.EquipKey[cat]] = id
	game_.Dirty = true
	toast(item.Name .. " purchased and equipped.")
end

local function onEquipCosmetic(player: Player, category: any, id: any)
	local cat = cosmeticCategory(category)
	if not cat or typeof(id) ~= "string" then
		return
	end
	local item = Cosmetics.Get(cat, id)
	if not item or not game_.OwnedCosmetics[id] then
		toast("Buy that cosmetic first.")
		return
	end
	game_.EquippedCosmetics[Cosmetics.EquipKey[cat]] = id
	game_.Dirty = true
end

local function onSetFavoriteSinger(player: Player, singerId: any)
	if typeof(singerId) ~= "string" or not Config.Singers[singerId] then
		return
	end
	if not singerUnlocked(singerId) then
		toast("Audition for that singer first.")
		return
	end
	game_.FavoriteSinger = singerId
	game_.Dirty = true
end

local function onSetAudioMuted(player: Player, muted: any, initialize: any)
	if typeof(muted) ~= "boolean" then
		return
	end
	game_.AudioMuted = muted
	if initialize == true then
		game_.AudioInitialized = true
	end
	game_.Dirty = true
end

local function onSetShowDetails(player: Player, showDetails: any)
	if typeof(showDetails) ~= "boolean" then
		return
	end
	game_.ShowDetails = showDetails
	game_.Dirty = true
end

remote("PlaceSinger").OnServerEvent:Connect(onPlace)
remote("UpgradeSinger").OnServerEvent:Connect(onUpgrade)
remote("SetTargetMode").OnServerEvent:Connect(onTargetMode)
remote("SellSinger").OnServerEvent:Connect(onSell)
remote("SelectSinger").OnServerEvent:Connect(onSelect)
remote("StartOrToggleSpeed").OnServerEvent:Connect(onRoundButton)
remote("RestartGame").OnServerEvent:Connect(onRestart)
remote("SelectStage").OnServerEvent:Connect(onSelectStage)
remote("SetUnlockAll").OnServerEvent:Connect(onUnlockAll)
remote("PullAudition").OnServerEvent:Connect(onPull)
local function abilityUnlocked(ab: any): boolean
	for _, singer in game_.Singers do
		if table.find(ab.Voices, singer.Voice) then
			return true
		end
	end
	return false
end

local function updateAbilities(dt: number)
	if game_.CutoffBoostTimer > 0 then
		game_.CutoffBoostTimer = math.max(0, game_.CutoffBoostTimer - dt)
	end
	for id, cd in game_.AbilityCooldowns do
		if cd > 0 then
			game_.AbilityCooldowns[id] = math.max(0, cd - dt)
		end
	end
	for i = #game_.ToccataZones, 1, -1 do
		local zone = game_.ToccataZones[i]
		zone.Life -= dt
		zone.PulseTimer -= dt
		if zone.PulseTimer <= 0 then
			zone.PulseTimer = zone.PulseInterval
			ringEffect(zone.Position, zone.Radius, zone.Color or Color3.fromRGB(190, 96, 235), 0.35)
			for _, note in game_.Notes do
				if note.Alive and flatDist(notePosition(note), zone.Position) <= zone.Radius then
					damageNote(note, zone.Damage, zone.Owner, false)
				end
			end
		end
		if zone.Life <= 0 then
			if zone.Part and zone.Part.Parent then
				zone.Part:Destroy()
			end
			table.remove(game_.ToccataZones, i)
		end
	end
end

local function onTriggerAbility(player: Player, abilityId: any)
	if not isPlaying() or typeof(abilityId) ~= "string" then
		return
	end
	local ab = Config.Ability(abilityId)
	if not ab or not abilityUnlocked(ab) then
		return
	end
	if (game_.AbilityCooldowns[ab.Id] or 0) > 0 then
		return
	end
	game_.AbilityCooldowns[ab.Id] = ab.Cooldown
	if ab.Id == "cutoff" then
		game_.CutoffBoostTimer = ab.BoostDuration or 4.0
		for _, note in game_.Notes do
			if note.Alive then
				applyStun(note, ab.FreezeDuration or 2.5)
				ringEffect(notePosition(note), 2.5, P.Ice, 0.4)
			end
		end
		toast("Cutoff! All notes frozen and choir boosted.")
	elseif ab.Id == "high_c" then
		for _, note in game_.Notes do
			if note.Alive then
				if note.FermataPaused then
					note.FermataPaused = false
					note.FermataTimer = 0
					local ring = note.Model:FindFirstChild("FermataRing")
					if ring and ring:IsA("BasePart") then
						ring.Transparency = 0.85
					end
				end
				ringEffect(notePosition(note), 3.2, P.GoldLight, 0.45)
				damageNote(note, ab.Damage or 140, abilityOwner(ab.Voices), true)
			end
		end
		toast("High C Shatter!")
	elseif ab.Id == "toccata" then
		local count = ab.ZoneCount or 3
		local targets: { Vector3 } = {}
		for _, note in game_.Notes do
			if note.Alive and #targets < count then
				table.insert(targets, notePosition(note))
			end
		end
		while #targets < count do
			local frac = (#targets + 1) / (count + 1)
			table.insert(targets, (pointAt(pathLength * frac)))
		end
		for _, pos in targets do
			local pad = uprightCylinder({
				Name = "ToccataZone",
				Height = 0.2,
				Diameter = (ab.Radius or 5.5) * 2,
				CFrame = CFrame.new(pos.X, Config.LawnTop + 0.14, pos.Z) * CFrame.Angles(0, 0, math.rad(90)),
				Color = Color3.fromRGB(190, 96, 235),
				Material = Enum.Material.Neon,
				Transparency = 0.65,
			}, fxFolder)
			table.insert(game_.ToccataZones, {
				Position = pos,
				Radius = ab.Radius or 5.5,
				Damage = ab.PulseDamage or 26,
				PulseInterval = ab.PulseInterval or 0.5,
				PulseTimer = 0,
				Life = ab.Duration or 5.0,
				Part = pad,
				Owner = abilityOwner(ab.Voices),
			})
		end
		toast("Toccata resonant chords active!")
	end
	game_.Dirty = true
end

remote("EquipLoadout").OnServerEvent:Connect(onEquip)
remote("TriggerAbility").OnServerEvent:Connect(onTriggerAbility)
getState.OnServerInvoke = function()
	return snapshot()
end

Players.PlayerAdded:Connect(function(player)
	task.defer(function()
		PD.onJoin(player)
		remote("StateUpdate"):FireClient(player, snapshot())
	end)
end)

local syncTimer = 0
RunService.Heartbeat:Connect(function(rawDt)
	local dt = math.min(rawDt, 0.1) * game_.Speed
	if isPlaying() then
		game_.MatchClock += dt
		tickDirector(dt, math.min(rawDt, 0.1))
		updateAbilities(dt)
		updateSingers(dt)
		updateShots(dt)
		updateNotes(dt)
		sweepNotes()
		if game_.Lives <= 0 then
			game_.Phase = "lost"
			game_.SelectedId = nil
			game_.Dirty = true
		end
	end
	updateEffects(rawDt, rawDt)

	for _, singer in game_.Singers do
		singer.Clock += rawDt
		SingerModels.Pose(singer.Rig, CFrame.new(singer.Position), rawDt, singer.Clock, singer.FaceYaw)
	end

	syncTimer += rawDt
	if game_.Dirty or syncTimer >= 0.25 then
		syncTimer = 0
		broadcast()
	end
	if PD.tick then
		PD.tick()
	end
	if PD.retryBadges then
		PD.retryBadges()
	end
end)

print("Parting Notes: tutorial stages 1 to 5 (Checkpoint 2) ready.")

--------------------------------------------------------------------------------
-- Audition Tickets for Robux (Developer Products)
--------------------------------------------------------------------------------

local processedReceipts: { [string]: boolean } = {}

local function onBuyTickets(_player: Player, packId: any)
	if typeof(packId) ~= "string" then
		return
	end
	local pack = Config.TicketPackById(packId)
	if not pack or not Config.IsValidRobloxId(pack.ProductId) then
		return
	end
	if not tutorialDone() then
		toast("Complete Tutorial Stages 1 to 5 to unlock the Ticket Shop.")
		return
	end
	if PD.canPurchase and not PD.canPurchase(_player) then
		toast("Ticket purchases are unavailable until your saved progress can be loaded for your account.")
		return
	end
	local ok = pcall(function()
		MarketplaceService:PromptProductPurchase(_player, pack.ProductId)
	end)
	if not ok then
		toast("Could not open the Robux purchase prompt. Please try again.")
	end
end
remote("BuyTickets").OnServerEvent:Connect(onBuyTickets)
remote("EnterEndless").OnServerEvent:Connect(onEnterEndless)
remote("BuyCosmetic").OnServerEvent:Connect(onBuyCosmetic)
remote("EquipCosmetic").OnServerEvent:Connect(onEquipCosmetic)
remote("SetFavoriteSinger").OnServerEvent:Connect(onSetFavoriteSinger)
remote("SetAudioMuted").OnServerEvent:Connect(onSetAudioMuted)
remote("SetShowDetails").OnServerEvent:Connect(onSetShowDetails)

local function processReceipt(receiptInfo: any): Enum.ProductPurchaseDecision
	local notYet = Enum.ProductPurchaseDecision.NotProcessedYet
	if typeof(receiptInfo) ~= "table" then
		return notYet
	end
	local pack = Config.TicketPackByProductId(receiptInfo.ProductId)
	if not pack then
		return notYet
	end
	local rawId = receiptInfo.PurchaseId
	if (typeof(rawId) ~= "string" and typeof(rawId) ~= "number") or tostring(rawId) == "" then
		return notYet
	end
	local purchaseId = tostring(rawId)
	if PD.PendingReceipts and PD.PendingReceipts[purchaseId] then
		return notYet
	end
	if PD.UserId ~= nil and receiptInfo.PlayerId ~= PD.UserId then
		return notYet
	end
	if processedReceipts[purchaseId] then
		-- Already granted this session: acknowledge again without granting twice.
		return Enum.ProductPurchaseDecision.PurchaseGranted
	end
	local buyer = Players:GetPlayerByUserId(receiptInfo.PlayerId)
	if not buyer then
		return notYet
	end
	if PD.canPurchase and not PD.canPurchase(buyer) then
		-- Do not grant until this player's cloud save is loaded.
		return notYet
	end
	if PD.State == "loading" or PD.State == "failed" then
		return notYet
	end
	PD.PendingReceipts = PD.PendingReceipts or {}
	PD.PendingReceipts[purchaseId] = true
	local previousOrder = table.clone(PD.ReceiptOrder)
	PD.rememberReceipt(purchaseId)
	game_.Profile.Tickets += pack.Tickets
	local called, status = pcall(PD.saveReceipt, purchaseId)
	PD.PendingReceipts[purchaseId] = nil
	if not called then
		status = "failed"
	end
	if status == "failed" then
		game_.Profile.Tickets -= pack.Tickets
		for i, id in PD.ReceiptOrder do
			if id == purchaseId then
				table.remove(PD.ReceiptOrder, i)
				break
			end
		end
		processedReceipts[purchaseId] = nil
		-- Restore an older receipt only if recording this one pushed it out.
		if #previousOrder >= 100 then
			local oldest = previousOrder[1]
			if oldest and not processedReceipts[oldest] and #PD.ReceiptOrder < 100 then
				table.insert(PD.ReceiptOrder, 1, oldest)
				processedReceipts[oldest] = true
			end
		end
		return notYet
	end
	if status == "already" then
		game_.Profile.Tickets -= pack.Tickets
		toast("This purchase was already granted.")
		broadcast()
		return Enum.ProductPurchaseDecision.PurchaseGranted
	end
	toast("Thank you! +" .. tostring(pack.Tickets) .. " Audition Tickets added.")
	broadcast()
	return Enum.ProductPurchaseDecision.PurchaseGranted
end

-- Bind the receipt handler. Export it even if this environment rejects ProcessReceipt assignment.
pcall(function()
	MarketplaceService.ProcessReceipt = processReceipt
end)
_G.PNProcessReceipt = processReceipt

--------------------------------------------------------------------------------
-- Player persistence (DataStoreService, server only)
-- One shared session is bound to the first player whose UserId is above 0.
-- Later joiners never load over or save into that player's key.
--------------------------------------------------------------------------------

PD.StoreName = "PartingNotes_PlayerData_v1"
PD.SchemaVersion = 1
PD.State = "idle" -- idle, loading, loaded, failed, skipped
PD.UserId = nil
PD.Store = nil
PD.StoreChecked = false
PD.Warned = false
PD.SaveDirty = false
PD.Saving = false
PD.Queued = false
PD.LastSaveAt = -1e9
PD.LastAutoAt = 0
PD.Baseline = nil
PD.ReceiptOrder = {}
PD.DebounceSeconds = 10
PD.AutosaveSeconds = 90
PD.LoadAttempts = 3

function PD.warnOnce(message: string)
	if PD.Warned then
		return
	end
	PD.Warned = true
	warn(message)
end

function PD.getStore(): any
	if PD.StoreChecked then
		return PD.Store
	end
	PD.StoreChecked = true
	local ok, store = pcall(function()
		return game:GetService("DataStoreService"):GetDataStore(PD.StoreName)
	end)
	if ok and store ~= nil then
		local hasApi = false
		pcall(function()
			hasApi = typeof(store.GetAsync) == "function" and typeof(store.UpdateAsync) == "function"
		end)
		if hasApi then
			PD.Store = store
			return store
		end
	end
	PD.Store = nil
	PD.warnOnce("Parting Notes: DataStoreService is unavailable. Progress will not be saved this session.")
	return nil
end

function PD.key(userId: number): string
	return "player_" .. tostring(userId)
end

local function pdNumber(value: any, fallback: number, minimum: number?): number
	if typeof(value) ~= "number" or value ~= value or value == math.huge or value == -math.huge then
		return fallback
	end
	local n = math.floor(value)
	if minimum ~= nil and n < minimum then
		return fallback
	end
	return n
end

local function pdCopyStringMap(source: any, target: { [string]: any }, asNumber: boolean)
	if typeof(source) ~= "table" then
		return
	end
	for k, v in source do
		local key = if typeof(k) == "string" then k elseif typeof(k) == "number" then tostring(k) else nil
		if key ~= nil then
			if asNumber then
				if typeof(v) == "number" then
					target[key] = v
				end
			elseif v == true or (typeof(v) == "number" and v ~= 0) then
				target[key] = true
			end
		end
	end
end

function PD.receiptList(): { string }
	local list = {}
	for _, id in PD.ReceiptOrder do
		table.insert(list, id)
	end
	return list
end

function PD.rememberReceipt(purchaseId: string)
	if processedReceipts[purchaseId] then
		return
	end
	processedReceipts[purchaseId] = true
	table.insert(PD.ReceiptOrder, purchaseId)
	while #PD.ReceiptOrder > 100 do
		local dropped = table.remove(PD.ReceiptOrder, 1)
		if dropped then
			processedReceipts[dropped] = nil
		end
	end
end

function PD.mergeReceipts(oldData: any, current: { string }): { string }
	local merged = {}
	local seen = {}
	local function add(id: any)
		if typeof(id) == "string" and id ~= "" and not seen[id] then
			seen[id] = true
			table.insert(merged, id)
		elseif typeof(id) == "number" then
			local text = tostring(id)
			if not seen[text] then
				seen[text] = true
				table.insert(merged, text)
			end
		end
	end
	if typeof(oldData) == "table" and typeof(oldData.ProcessedReceipts) == "table" then
		for _, id in oldData.ProcessedReceipts do
			add(id)
		end
		-- Older maps stored PurchaseId -> true.
		for k, v in oldData.ProcessedReceipts do
			if typeof(k) == "string" and v == true then
				add(k)
			end
		end
	end
	for _, id in current do
		add(id)
	end
	while #merged > 100 do
		table.remove(merged, 1)
	end
	return merged
end

function PD.serialize(): any
	local cleared = {}
	for k, v in game_.Cleared do
		if v then
			cleared[tostring(k)] = true
		end
	end
	local owned = {}
	pdCopyStringMap(game_.Profile.Owned, owned, false)
	local ranks = {}
	pdCopyStringMap(game_.Profile.Ranks, ranks, true)
	Gacha.NormalizeLevels(game_.Profile)
	local choristerLevels = table.clone(game_.Profile.Levels)
	local choristerDuplicates = table.clone(game_.Profile.Duplicates)
	local combos = {}
	pdCopyStringMap(game_.Profile.ClearedCombos, combos, false)
	local ownedCosmetics = {}
	pdCopyStringMap(game_.OwnedCosmetics, ownedCosmetics, false)
	local loadout = {}
	for i = 1, 5 do
		local slot = game_.Profile.Loadout[i]
		loadout[i] = if typeof(slot) == "string" then slot else Gacha.DefaultLoadout[i]
	end
	local equipped = Cosmetics.NewEquipped()
	if typeof(game_.EquippedCosmetics) == "table" then
		for _, slot in { "Sfx", "Background", "Title" } do
			if typeof(game_.EquippedCosmetics[slot]) == "string" then
				equipped[slot] = game_.EquippedCosmetics[slot]
			end
		end
	end
	return {
		SchemaVersion = PD.SchemaVersion,
		Tickets = pdNumber(game_.Profile.Tickets, 0, 0),
		Owned = owned,
		Ranks = ranks,
		Levels = choristerLevels,
		Duplicates = choristerDuplicates,
		Loadout = loadout,
		SinceRare = pdNumber(game_.Profile.SinceRare, 0, 0),
		SinceEpic = pdNumber(game_.Profile.SinceEpic, 0, 0),
		Pulls = pdNumber(game_.Profile.Pulls, 0, 0),
		TutorialGiftClaimed = game_.Profile.TutorialGiftClaimed == true,
		ClearedCombos = combos,
		Cleared = cleared,
		UnlockedStage = pdNumber(game_.UnlockedStage, 1, 1),
		UnlockedCarolAct1 = pdNumber(game_.UnlockedCarolAct1, 1, 1),
		UnlockedCarolAct2 = pdNumber(game_.UnlockedCarolAct2, Levels.CarolAct2Start - 1, 1),
		AndyUnlocked = game_.AndyUnlocked == true,
		BestEndlessRound = pdNumber(game_.BestEndlessRound, 0, 0),
		OwnedCosmetics = ownedCosmetics,
		EquippedCosmetics = equipped,
		FavoriteSinger = if typeof(game_.FavoriteSinger) == "string" then game_.FavoriteSinger else "soprano",
		AudioMuted = game_.AudioMuted == true,
		AudioInitialized = game_.AudioInitialized == true,
		ShowDetails = game_.ShowDetails == true,
		ProcessedReceipts = PD.receiptList(),
	}
end

function PD.fingerprintOf(data: any): string
	local parts = {}
	local function walk(value: any, prefix: string)
		if typeof(value) == "table" then
			local keys = {}
			for k in value do
				table.insert(keys, tostring(k))
			end
			table.sort(keys)
			for _, k in keys do
				local child = value[k]
				if child == nil and tonumber(k) ~= nil then
					child = value[tonumber(k)]
				end
				walk(child, prefix .. "/" .. k)
			end
		else
			table.insert(parts, prefix .. "=" .. tostring(value))
		end
	end
	walk(data, "")
	return table.concat(parts, "|")
end

function PD.fingerprint(): string
	return PD.fingerprintOf(PD.serialize())
end

function PD.apply(saved: any)
	if typeof(saved) ~= "table" then
		saved = {}
	end
	game_.AudioInitialized = saved.AudioInitialized == true
	game_.AudioMuted = if typeof(saved.AudioMuted) == "boolean" then saved.AudioMuted else true
	game_.ShowDetails = saved.ShowDetails == true
	local profile = game_.Profile
	profile.Tickets = pdNumber(saved.Tickets, profile.Tickets, 0)
	if typeof(saved.Owned) == "table" then
		local owned = {}
		pdCopyStringMap(saved.Owned, owned, false)
		profile.Owned = owned
	end
	if typeof(saved.Ranks) == "table" then
		local ranks = {}
		pdCopyStringMap(saved.Ranks, ranks, true)
		profile.Ranks = ranks
	end
	-- Older saves start at level 1. Only legacy Encore Ranks recorded duplicates;
	-- carry those recorded duplicates forward once.
	if typeof(saved.Levels) == "table" or typeof(saved.Duplicates) == "table" then
		profile.Levels = if typeof(saved.Levels) == "table" then saved.Levels else {}
		profile.Duplicates = if typeof(saved.Duplicates) == "table" then saved.Duplicates else {}
	else
		profile.Levels = {}
		profile.Duplicates = {}
		for id, legacy in profile.Ranks do
			if typeof(id) == "string" and typeof(legacy) == "number" and legacy == legacy and legacy > 0 and legacy < math.huge then
				profile.Duplicates[id] = math.min(math.floor(legacy), Gacha.MaxRank)
			end
		end
	end
	Gacha.NormalizeLevels(profile)
	if typeof(saved.ClearedCombos) == "table" then
		local combos = {}
		pdCopyStringMap(saved.ClearedCombos, combos, false)
		profile.ClearedCombos = combos
	end
	profile.SinceRare = pdNumber(saved.SinceRare, profile.SinceRare, 0)
	profile.SinceEpic = pdNumber(saved.SinceEpic, profile.SinceEpic, 0)
	profile.Pulls = pdNumber(saved.Pulls, profile.Pulls, 0)
	if typeof(saved.TutorialGiftClaimed) == "boolean" then
		profile.TutorialGiftClaimed = saved.TutorialGiftClaimed
	end

	local loadout = table.clone(Gacha.DefaultLoadout)
	if typeof(saved.Loadout) == "table" then
		for i = 1, 5 do
			local slot = saved.Loadout[i]
			if slot == nil then
				slot = saved.Loadout[tostring(i)]
			end
			if typeof(slot) == "string" and Config.Singers[slot] then
				loadout[i] = slot
			end
		end
	end
	profile.Loadout = loadout

	if typeof(saved.Cleared) == "table" then
		local cleared = {}
		for k, v in saved.Cleared do
			local idx = if typeof(k) == "number" then k elseif typeof(k) == "string" then tonumber(k) else nil
			if idx ~= nil and idx == math.floor(idx) and v then
				cleared[idx] = true
			end
		end
		game_.Cleared = cleared
	end

	game_.UnlockedStage = pdNumber(saved.UnlockedStage, game_.UnlockedStage, 1)
	game_.UnlockedCarolAct1 = pdNumber(saved.UnlockedCarolAct1, game_.UnlockedCarolAct1, 1)
	game_.UnlockedCarolAct2 = pdNumber(saved.UnlockedCarolAct2, game_.UnlockedCarolAct2, 1)
	if saved.AndyUnlocked == true then
		game_.AndyUnlocked = true
	end
	-- A saved difficulty-specific clear also means the stage itself was cleared.
	for idx, st in Levels.Stages do
		if game_.Cleared[idx] ~= true and Rules.StageClearedBefore(st.Id or idx, nil, idx, profile.ClearedCombos) then
			game_.Cleared[idx] = true
		end
	end

	-- A save that recorded clears but lost the unlock counters still reopens those stages.
	for idx, done in game_.Cleared do
		if done then
			local st = Levels.Stages[idx]
			if st and st.Campaign == "carol_act1" then
				local nextMov = (st.MovementNumber or 1) + 1
				if nextMov <= Levels.CarolAct1Count and game_.UnlockedCarolAct1 < nextMov then
					game_.UnlockedCarolAct1 = nextMov
				end
				if (st.MovementNumber or 1) >= Levels.CarolAct1Count and game_.UnlockedCarolAct2 < Levels.CarolAct2Start then
					game_.UnlockedCarolAct2 = Levels.CarolAct2Start
				end
			elseif st and st.Campaign == "carol_act2" then
				local maxAct2 = Levels.CarolAct2Start + Levels.CarolAct2Count - 1
				if idx < maxAct2 and game_.UnlockedCarolAct2 < idx + 1 then
					game_.UnlockedCarolAct2 = idx + 1
				end
			elseif idx + 1 <= Levels.PlaytestCount and game_.UnlockedStage < idx + 1 then
				game_.UnlockedStage = idx + 1
			end
			if idx == Levels.PlaytestCount then
				game_.AndyUnlocked = true
			end
		end
	end

	game_.BestEndlessRound = pdNumber(saved.BestEndlessRound, game_.BestEndlessRound, 0)

	if typeof(saved.OwnedCosmetics) == "table" then
		local ownedCosmetics = Cosmetics.NewOwned()
		pdCopyStringMap(saved.OwnedCosmetics, ownedCosmetics, false)
		game_.OwnedCosmetics = ownedCosmetics
	end
	if typeof(saved.EquippedCosmetics) == "table" then
		local equipped = Cosmetics.NewEquipped()
		local categoryOf = { Sfx = "sfx", Background = "background", Title = "title" }
		for slot, category in categoryOf do
			local id = saved.EquippedCosmetics[slot]
			if typeof(id) == "string" and id ~= "" then
				if Cosmetics.Get(category, id) or game_.OwnedCosmetics[id] then
					equipped[slot] = id
				end
			end
		end
		game_.EquippedCosmetics = equipped
	end
	if typeof(saved.FavoriteSinger) == "string" and Config.Singers[saved.FavoriteSinger] then
		game_.FavoriteSinger = saved.FavoriteSinger
	end

	if game_.AudioInitialized ~= true then
		game_.AudioMuted = true
	end

	if typeof(saved.ProcessedReceipts) == "table" then
		for _, id in PD.mergeReceipts(saved, {}) do
			PD.rememberReceipt(id)
		end
	end
	game_.Dirty = true
end

function PD.load(player: any)
	local userId = player.UserId
	if typeof(userId) ~= "number" or userId <= 0 then
		PD.State = "skipped"
		return
	end
	if PD.UserId ~= nil then
		return
	end
	PD.UserId = userId
	PD.BadgeUserId = userId
	PD.State = "loading"
	local store = PD.getStore()
	if not store then
		-- No DataStoreService (Studio without API access, or a headless harness).
		-- Keep the session playable and never write, so a cloud save cannot be overwritten.
		PD.State = "skipped"
		PD.UserId = nil
		return
	end
	local loaded = false
	local saved: any = nil
	for attempt = 1, PD.LoadAttempts do
		local ok, result = pcall(function()
			return store:GetAsync(PD.key(userId))
		end)
		if ok and (result == nil or typeof(result) == "table") then
			loaded = true
			saved = result
			break
		end
		warn("Parting Notes: could not load player data (attempt " .. tostring(attempt) .. "): " .. tostring(if ok then "unexpected saved data" else result))
		if attempt < PD.LoadAttempts then
			task.wait(0.2 * attempt)
		end
	end
	if not loaded then
		PD.State = "failed"
		toast("Cloud save could not be reached. This session will not overwrite your saved data.")
		game_.Dirty = true
		return
	end
	if saved ~= nil then
		PD.apply(saved)
	else
		game_.AudioInitialized = false
		game_.AudioMuted = true
	end
	PD.State = "loaded"
	PD.Baseline = PD.fingerprint()
	PD.SaveDirty = false
	PD.LastAutoAt = os.clock()
	game_.Dirty = true
	if PD.checkBadges then
		PD.checkBadges()
	end
end

function PD.onJoin(player: any)
	if PD.UserId ~= nil or PD.State == "loading" then
		return
	end
	if PD.State == "skipped" or PD.State == "idle" then
		PD.load(player)
	end
end

function PD.canSave(): boolean
	return PD.State == "loaded" and PD.UserId ~= nil and PD.Store ~= nil
end

function PD.refreshDirty()
	if not PD.canSave() then
		return
	end
	if PD.Baseline ~= PD.fingerprint() then
		PD.SaveDirty = true
	end
end

-- Returns true when the cloud write succeeded.
function PD.saveNow(): boolean
	if not PD.canSave() then
		return false
	end
	if PD.Saving then
		return false
	end
	PD.refreshDirty()
	if not PD.SaveDirty then
		return true
	end
	PD.Saving = true
	local userId = PD.UserId :: number
	local store = PD.Store
	local payload = PD.serialize()
	local ok = pcall(function()
		store:UpdateAsync(PD.key(userId), function(oldData)
			local newData = {}
			for k, v in payload do
				newData[k] = v
			end
			if typeof(oldData) == "table" then
				for k, v in oldData do
					if newData[k] == nil then
						newData[k] = v
					end
				end
			end
			newData.ProcessedReceipts = PD.mergeReceipts(oldData, payload.ProcessedReceipts)
			-- Second value tags this key with the player's UserId for Right to Erasure.
			return newData, { userId }
		end)
	end)
	PD.Saving = false
	PD.LastSaveAt = os.clock()
	if ok then
		-- Changes made while the write was in flight stay dirty.
		PD.SaveDirty = PD.fingerprint() ~= PD.fingerprintOf(payload)
		PD.Baseline = PD.fingerprintOf(payload)
	end
	return ok
end

function PD.flush()
	if not PD.canSave() then
		return
	end
	local deadline = os.clock() + 25
	while PD.Saving and os.clock() < deadline do
		task.wait(0.1)
	end
	PD.refreshDirty()
	if PD.SaveDirty then
		for _ = 1, 3 do
			if PD.saveNow() then
				break
			end
			task.wait(0.2)
		end
	end
end

function PD.tick()
	if not PD.canSave() or PD.Saving or PD.Queued then
		return
	end
	PD.refreshDirty()
	if not PD.SaveDirty then
		return
	end
	local now = os.clock()
	local dueDebounce = now - PD.LastSaveAt >= PD.DebounceSeconds
	local dueAuto = now - PD.LastAutoAt >= PD.AutosaveSeconds
	if dueDebounce or dueAuto then
		if dueAuto then
			PD.LastAutoAt = now
		end
		PD.Queued = true
		task.spawn(function()
			PD.Queued = false
			PD.saveNow()
		end)
	end
end

-- Persist a Robux receipt immediately. Returns true only after UpdateAsync succeeds.
function PD.saveReceipt(purchaseId: string): string
	if PD.State == "idle" or PD.State == "skipped" then
		return "session"
	end
	if not PD.canSave() then
		return "failed"
	end
	local deadline = os.clock() + 10
	while PD.Saving and os.clock() < deadline do
		task.wait(0.05)
	end
	if PD.Saving then
		return "failed"
	end
	PD.Saving = true
	local userId = PD.UserId :: number
	local store = PD.Store
	local payload = PD.serialize()
	local already = false
	local ok = pcall(function()
		store:UpdateAsync(PD.key(userId), function(oldData)
			already = false
			if typeof(oldData) == "table" and typeof(oldData.ProcessedReceipts) == "table" then
				for _, id in oldData.ProcessedReceipts do
					if tostring(id) == purchaseId then
						already = true
					end
				end
				if oldData.ProcessedReceipts[purchaseId] == true then
					already = true
				end
			end
			if already then
				return nil
			end
			local newData = {}
			for k, v in payload do
				newData[k] = v
			end
			if typeof(oldData) == "table" then
				for k, v in oldData do
					if newData[k] == nil then
						newData[k] = v
					end
				end
			end
			newData.ProcessedReceipts = PD.mergeReceipts(oldData, payload.ProcessedReceipts)
			return newData, { userId }
		end)
	end)
	PD.Saving = false
	PD.LastSaveAt = os.clock()
	if ok and not already then
		PD.Baseline = PD.fingerprintOf(payload)
		PD.SaveDirty = PD.fingerprint() ~= PD.Baseline
	end
	if ok and already then
		return "already"
	end
	if ok then
		return "saved"
	end
	return "failed"
end

--------------------------------------------------------------------------------
-- Badges (server only)
--------------------------------------------------------------------------------

PD.BadgeCache = {}
PD.BadgePending = {}

-- Preserve the existing offline Studio and headless behavior, but never charge
-- a live player when their purchase cannot be saved.
function PD.canPurchase(player: any): boolean
	if PD.UserId ~= nil and player.UserId ~= PD.UserId then
		return false
	end
	if PD.State == "loaded" then
		return player.UserId == PD.UserId
	end
	if PD.State == "loading" or PD.State == "failed" then
		return false
	end
	local live = false
	pcall(function()
		live = RunService:IsRunning() and not RunService:IsStudio() and game.GameId > 0
	end)
	return not live
end

function PD.ownsOriginal(id: string): boolean
	if game_.Profile.Owned[id] == true then
		return true
	end
	if id == "andy" then
		return game_.AndyUnlocked == true
	end
	local need = Levels.SingerUnlockStage[id]
	return need ~= nil and game_.UnlockedStage >= need
end

function PD.campaignCleared(campaign: string): boolean
	local found = false
	for i, st in Levels.Stages do
		if st.Campaign == campaign then
			found = true
			-- Each stage counts once, regardless of which difficulty cleared it.
			if not Rules.StageClearedBefore(st.Id or i, game_.Cleared, i, game_.Profile.ClearedCombos) then
				return false
			end
		end
	end
	return found
end

function PD.earnedBadges(): { [string]: boolean }
	local earned = {
		TutorialComplete = PD.campaignCleared("playtest"),
		CarolActI = PD.campaignCleared("carol_act1"),
		CarolActII = PD.campaignCleared("carol_act2"),
		ChoristerLevel3 = false,
		ChoristerLevel5 = false,
		AllOriginalChoristers = #Config.OriginalChoristers > 0,
	}
	for _, c in Gacha.Characters do
		if PD.ownsOriginal(c.Id) then
			local level = Gacha.LevelProgress(game_.Profile, c.Id)
			if level >= 3 then
				earned.ChoristerLevel3 = true
			end
			if level >= 5 then
				earned.ChoristerLevel5 = true
			end
		end
	end
	for _, id in Config.OriginalChoristers do
		if not PD.ownsOriginal(id) then
			earned.AllOriginalChoristers = false
			break
		end
	end
	return earned
end

function PD.validBadge(badge: any): boolean
	return typeof(badge) == "table" and Config.IsValidRobloxId(badge.Id)
end

PD.BadgeRetryCounts = {}
PD.BadgeRetryAt = nil
PD.MaxBadgeRetries = 3

function PD.scheduleBadgeRetry(key: string)
	local count = PD.BadgeRetryCounts[key] or 0
	if count >= PD.MaxBadgeRetries then
		return
	end
	PD.BadgeRetryCounts[key] = count + 1
	local at = os.clock() + 10 * (count + 1)
	if PD.BadgeRetryAt == nil or at < PD.BadgeRetryAt then
		PD.BadgeRetryAt = at
	end
end

PD.BadgeInfoCache = {}
PD.BadgeNoticeReady = {}
PD.BadgeNoticePending = {}

function PD.badgeText(value: any, fallback: any): string
	if typeof(value) == "string" and string.match(value, "%S") then
		return value
	end
	if typeof(fallback) == "string" then
		return fallback
	end
	return ""
end

function PD.deliverBadgeNotice(player: any, payload: any)
	remote("BadgeEarned"):FireClient(player, payload.Key, payload)
end

function PD.notifyBadge(userId: number, name: string, badge: any, service: any)
	if not Players:GetPlayerByUserId(userId) then
		return
	end
	local info = PD.BadgeInfoCache[badge.Id]
	if info == nil then
		local ok, result = pcall(function()
			return service:GetBadgeInfoAsync(badge.Id)
		end)
		if ok and typeof(result) == "table" then
			info = result
			PD.BadgeInfoCache[badge.Id] = result
		else
			warn("Parting Notes: could not read badge info for " .. tostring(name) .. ": " .. tostring(if ok then "unexpected badge info" else result))
		end
	end
	info = info or {}
	local icon = info.IconImageId
	local payload = {
		Key = name,
		Name = PD.badgeText(info.Name, badge.Name),
		Description = PD.badgeText(info.Description, badge.Description),
		IconImageId = if typeof(icon) == "number" and icon > 0 and icon < math.huge then icon else 0,
	}
	-- The player may have left while Roblox was fetching the badge information.
	local player = Players:GetPlayerByUserId(userId)
	if not player then
		return
	end
	if PD.BadgeNoticeReady[player] then
		PD.deliverBadgeNotice(player, payload)
	else
		-- Retroactive badges can be awarded on load before the client is listening.
		local pending = PD.BadgeNoticePending[player]
		if pending == nil then
			pending = {}
			PD.BadgeNoticePending[player] = pending
		end
		table.insert(pending, payload)
	end
end

do
	local function onBadgeNoticeReady(player: Player, action: any)
		if action ~= "Ready" or PD.BadgeNoticeReady[player] then
			return
		end
		PD.BadgeNoticeReady[player] = true
		local pending = PD.BadgeNoticePending[player] or {}
		PD.BadgeNoticePending[player] = nil
		for _, payload in pending do
			local ok, err = pcall(PD.deliverBadgeNotice, player, payload)
			if not ok then
				warn("Parting Notes: could not send badge notification: " .. tostring(err))
			end
		end
	end
	remote("BadgeEarned").OnServerEvent:Connect(onBadgeNoticeReady)
end

function PD.awardEarnedBadges(userId: number, earned: { [string]: boolean })
	if typeof(userId) ~= "number" or userId <= 0 then
		return
	end
	local service: any = nil
	for name, badge in Config.Badges do
		if PD.validBadge(badge) and earned[name] == true then
			local badgeId = badge.Id
			local key = tostring(userId) .. ":" .. tostring(badgeId)
			if not PD.BadgeCache[key] and not PD.BadgePending[key] then
				PD.BadgePending[key] = true
				local failed = false
				local ok, err = pcall(function()
					if service == nil then
						service = game:GetService("BadgeService")
					end
					local checkOk, hasBadge = pcall(function()
						return service:UserHasBadgeAsync(userId, badgeId)
					end)
					if not checkOk then
						-- Awarding is still safe to try; Roblox refuses to award a badge the player already owns.
						warn("Parting Notes: could not check badge " .. tostring(name) .. " (" .. tostring(badgeId) .. "): " .. tostring(hasBadge) .. ". Trying to award it anyway.")
					end
					if checkOk and hasBadge then
						PD.BadgeCache[key] = true
						return
					end
					local hasAsync, awardAsync = pcall(function()
						return service.AwardBadgeAsync
					end)
					local awarded
					if hasAsync and awardAsync ~= nil then
						awarded = service:AwardBadgeAsync(userId, badgeId)
					else
						awarded = service:AwardBadge(userId, badgeId)
					end
					if awarded == true then
						PD.BadgeCache[key] = true
						local notifyOk, notifyErr = pcall(PD.notifyBadge, userId, name, badge, service)
						if not notifyOk then
							warn("Parting Notes: could not send badge notification for " .. tostring(name) .. ": " .. tostring(notifyErr))
						end
					else
						-- The ownership lookup or a previous attempt may have failed while the player actually owns it.
						local againOk, ownsNow = pcall(function()
							return service:UserHasBadgeAsync(userId, badgeId)
						end)
						if againOk and ownsNow == true then
							PD.BadgeCache[key] = true
						else
							failed = true
							local reason = "AwardBadge returned " .. tostring(awarded)
							local infoOk, info = pcall(function()
								return service:GetBadgeInfoAsync(badgeId)
							end)
							if infoOk and typeof(info) == "table" and info.IsEnabled == false then
								reason ..= "; the badge is disabled in Creator Hub"
							elseif not infoOk then
								reason ..= "; could not read badge info: " .. tostring(info)
							end
							if not againOk then
								reason ..= "; ownership recheck failed: " .. tostring(ownsNow)
							end
							warn("Parting Notes: could not award badge " .. tostring(name) .. " (" .. tostring(badgeId) .. "): " .. reason)
						end
					end
				end)
				PD.BadgePending[key] = nil
				if not ok then
					failed = true
					warn("Parting Notes: could not award badge " .. tostring(name) .. " (" .. tostring(badgeId) .. "): " .. tostring(err))
				end
				if failed then
					PD.scheduleBadgeRetry(key)
				elseif PD.BadgeCache[key] then
					PD.BadgeRetryCounts[key] = nil
				end
			end
		end
	end
end

function PD.checkBadges()
	local userId = PD.BadgeUserId
	if typeof(userId) ~= "number" or userId <= 0 or PD.State == "loading" then
		return
	end
	local enabled = false
	for _, badge in Config.Badges do
		if PD.validBadge(badge) then
			enabled = true
			break
		end
	end
	if not enabled then
		return
	end
	local ok, earned = pcall(PD.earnedBadges)
	if not ok then
		warn("Parting Notes: could not check badges: " .. tostring(earned))
		return
	end
	local spawned, spawnErr = pcall(function()
		task.spawn(function()
			local runOk, runErr = pcall(PD.awardEarnedBadges, userId, earned)
			if not runOk then
				warn("Parting Notes: badge award task failed: " .. tostring(runErr))
			end
		end)
	end)
	if not spawned then
		warn("Parting Notes: could not start badge award task: " .. tostring(spawnErr))
	end
end

function PD.retryBadges()
	if PD.BadgeRetryAt ~= nil and os.clock() >= PD.BadgeRetryAt then
		PD.BadgeRetryAt = nil
		PD.checkBadges()
	end
end

pcall(function()
	Players.PlayerRemoving:Connect(function(player)
		PD.BadgeNoticeReady[player] = nil
		PD.BadgeNoticePending[player] = nil
		if PD.UserId ~= nil and player.UserId == PD.UserId then
			PD.flush()
		end
	end)
end)

pcall(function()
	game:BindToClose(function()
		PD.flush()
	end)
end)

pcall(function()
	for _, player in Players:GetPlayers() do
		if typeof(player.UserId) == "number" and player.UserId > 0 then
			PD.onJoin(player)
			break
		end
	end
end)

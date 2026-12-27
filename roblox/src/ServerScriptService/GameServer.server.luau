-- Parting Notes (Roblox, Checkpoint 2): authoritative server.
-- Loads one of the first 5 stages, builds its 3D environment at runtime, and runs waves,
-- notes (including Jazz and Folk), all 5 singers with both upgrade paths, auras, splash,
-- slows, cues, gold, lives, selling, stage progression and the Choir Andy unlock.
-- The client only draws the HUD and sends requests; every rule is checked here.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Lighting = game:GetService("Lighting")
local Workspace = game:GetService("Workspace")

local pnFolder = ReplicatedStorage:WaitForChild("PartingNotes")
local Config = require(pnFolder:WaitForChild("Config"))
local Levels = require(pnFolder:WaitForChild("Levels"))
local Rules = require(pnFolder:WaitForChild("Rules"))
local SingerModels = require(pnFolder:WaitForChild("SingerModels"))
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

local function weldTo(root: BasePart, piece: BasePart)
	piece.Anchored = false
	piece.Massless = true
	local weld = Instance.new("WeldConstraint")
	weld.Part0 = root
	weld.Part1 = piece
	weld.Parent = piece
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
	"StateUpdate",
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

local function buildLighting()
	Lighting.ClockTime = 16.4
	Lighting.Brightness = 2.6
	Lighting.Ambient = Color3.fromRGB(120, 100, 80)
	Lighting.OutdoorAmbient = Color3.fromRGB(150, 125, 95)
	Lighting.ColorShift_Top = Color3.fromRGB(255, 214, 150)
	Lighting.ColorShift_Bottom = Color3.fromRGB(90, 60, 40)
	Lighting.EnvironmentDiffuseScale = 0.6
	Lighting.EnvironmentSpecularScale = 0.4
	Lighting.GlobalShadows = true
	if not Lighting:FindFirstChildOfClass("Atmosphere") then
		local atmosphere = Instance.new("Atmosphere")
		atmosphere.Density = 0.28
		atmosphere.Haze = 1.2
		atmosphere.Color = Color3.fromRGB(255, 226, 180)
		atmosphere.Decay = Color3.fromRGB(190, 140, 100)
		atmosphere.Parent = Lighting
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

local function buildScenery(kind: string, at: Vector3, index: number)
	if kind == "garden" then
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
local function buildExit(theme: any, exitPoint: Vector3, dir: Vector3)
	local _, maxX = Config.Bounds()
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
	local span = math.max(width, depth) + OUTER_EXTENT * 2
	local outdoor = theme.Scenery == "garden"

	-- Seamless outer floor in the stage's ground color, slightly below the board floor.
	outerPart({ Name = "OuterSurround", Size = Vector3.new(span, 2, span), Position = Vector3.new(0, -1.8, 0), Color = theme.Ground, Material = materialOf(theme.FloorMaterial) })

	if outdoor then
		-- Distant tree clusters and a low stone fence around the courtyard.
		local fenceR = 46
		for i = 0, 39 do
			local a = i * math.pi * 2 / 40
			local x, z = math.cos(a) * fenceR * 1.25, math.sin(a) * fenceR
			outerPart({ Name = "StoneFence", Size = Vector3.new(7.5, 1.6, 1.2), CFrame = CFrame.new(x, 0, z) * CFrame.Angles(0, -a + math.pi / 2, 0), Color = P.Stone, Material = Enum.Material.Slate })
		end
		for ring = 1, 3 do
			local radius = 60 + ring * 45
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

local function buildPathDetail(kind: string, waypoints: { Vector3 })
	local trim = PATH_TRIM[kind] or PATH_TRIM.lobby
	local half = Config.PathWidth / 2
	for i = 1, #waypoints - 1 do
		local a, b = waypoints[i], waypoints[i + 1]
		local dir = (b - a)
		local len = dir.Magnitude
		if len > 0.01 then
			local mid = (a + b) / 2
			local cf = CFrame.lookAt(Vector3.new(mid.X, 0, mid.Z), Vector3.new(b.X, 0, b.Z))
			for _, side in { -1, 1 } do
				local curb = decoPart({
					Name = "PathCurb",
					Size = Vector3.new(trim.Width, trim.Height, len + 0.3),
					Color = trim.Color,
					Material = trim.Material,
				})
				curb.CFrame = cf * CFrame.new(side * (half + trim.Width / 2 + 0.05), trim.Height / 2 - 0.02, 0)
			end
			if kind == "garden" then
				-- Alternating paver slabs give the walkway visible stone joints.
				local slabs = math.max(1, math.floor(len / 2))
				for k = 0, slabs - 1 do
					if k % 2 == 0 then
						local t = (k + 0.5) / slabs
						local p = a:Lerp(b, t)
						local slab = decoPart({ Name = "Paver", Size = Vector3.new(Config.PathWidth - 0.3, 0.06, math.min(1.7, len / slabs - 0.15)), Color = Color3.fromRGB(222, 206, 172), Material = Enum.Material.Cobblestone, CastShadow = false })
						slab.CFrame = CFrame.lookAt(Vector3.new(p.X, 0, p.Z), Vector3.new(b.X, 0, b.Z)) + Vector3.new(0, Config.PathTop + 0.04, 0)
					end
				end
			elseif kind == "lobby" then
				-- Brass stair rods across the carpet runner.
				local rods = math.max(1, math.floor(len / 3))
				for k = 1, rods - 1 do
					local p = a:Lerp(b, k / rods)
					local rod = decoPart({ Name = "StairRod", Size = Vector3.new(Config.PathWidth + 0.2, 0.1, 0.14), Color = trim.Color, Material = Enum.Material.Metal, CastShadow = false })
					rod.CFrame = CFrame.lookAt(Vector3.new(p.X, 0, p.Z), Vector3.new(b.X, 0, b.Z)) + Vector3.new(0, Config.PathTop + 0.06, 0)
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
	local s = style[kind] or style.lobby
	local sides = {
		{ Size = Vector3.new(width + (gap + thick) * 2, h, thick), Pos = Vector3.new(0, y, minZ - gap - thick / 2) },
		{ Size = Vector3.new(width + (gap + thick) * 2, h, thick), Pos = Vector3.new(0, y, maxZ + gap + thick / 2) },
		{ Size = Vector3.new(thick, h, depth + gap * 2), Pos = Vector3.new(minX - gap - thick / 2, y, 0) },
		{ Size = Vector3.new(thick, h, depth + gap * 2), Pos = Vector3.new(maxX + gap + thick / 2, y, 0) },
	}
	for i, side in sides do
		decoPart({ Name = "Border" .. i, Size = side.Size, Position = side.Pos, Color = s.Body, Material = s.Material })
		decoPart({ Name = "BorderCap" .. i, Size = side.Size * Vector3.new(1, 0, 1) + Vector3.new(0.3, 0.28, 0.3), Position = side.Pos + Vector3.new(0, h / 2 + 0.14, 0), Color = s.Cap, Material = s.CapMaterial })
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
	else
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
	local minX, maxX, minZ, maxZ = Config.Bounds()
	local width = maxX - minX
	local depth = maxZ - minZ

	-- Raised platform side: the board sits about 0.8 studs above the sunken outer surround.
	local platformColor = theme.Ground:Lerp(Color3.new(0, 0, 0), 0.25)
	part({ Name = "Ground", Size = Vector3.new(width + 60, 2, depth + 60), Position = Vector3.new(0, -1.8, 0), Color = theme.Ground, Material = materialOf(theme.FloorMaterial) }, world)
	part({ Name = "FloorBase", Size = Vector3.new(width + 1.2, 0.8, depth + 1.2), Position = Vector3.new(0, -0.6, 0), Color = platformColor, Material = Enum.Material.Concrete }, world)
	local floorMaterial = materialOf(theme.FloorMaterial)
	if theme.Scenery == "lobby" then
		floorMaterial = Enum.Material.Marble
	elseif theme.Scenery == "elevator" then
		floorMaterial = Enum.Material.Slate
	elseif theme.Scenery == "stage" then
		floorMaterial = Enum.Material.WoodPlanks
	end
	for col = 0, Config.Cols - 1 do
		for row = 0, Config.Rows - 1 do
			local c = Config.CellToWorld(col, row)
			part({ Name = "Floor", Size = Vector3.new(Config.Tile, 0.2, Config.Tile), Position = Vector3.new(c.X, -0.1, c.Z), Color = if (col + row) % 2 == 0 then theme.Floor else theme.FloorAlt, Material = floorMaterial }, world)
		end
	end

	-- Path segments between waypoints, with round joints at corners.
	local waypoints = Config.Waypoints(stage)
	for i = 1, #waypoints - 1 do
		local a, b = waypoints[i], waypoints[i + 1]
		local mid = (a + b) / 2
		local len = (b - a).Magnitude
		local cf = CFrame.lookAt(Vector3.new(mid.X, 0, mid.Z), Vector3.new(b.X, 0, b.Z))
		part({ Name = "PathEdge", Size = Vector3.new(Config.PathWidth + 0.6, 0.2, len + 0.6), CFrame = cf + Vector3.new(0, 0.1, 0), Color = theme.PathEdge, Material = materialOf(theme.PathMaterial) }, world)
		part({ Name = "Path", Size = Vector3.new(Config.PathWidth, Config.PathTop, len), CFrame = cf + Vector3.new(0, Config.PathTop / 2 + 0.01, 0), Color = theme.Path, Material = materialOf(theme.PathMaterial) }, world)
	end
	for i = 2, #waypoints - 1 do
		local p = waypoints[i]
		uprightCylinder({ Name = "PathJoint", Height = Config.PathTop, Diameter = Config.PathWidth, CFrame = CFrame.new(p.X, Config.PathTop / 2 + 0.01, p.Z), Color = theme.Path, Material = materialOf(theme.PathMaterial) }, world)
	end

	for i, cell in stage.Scenery do
		buildScenery(theme.Scenery, Config.CellToWorld(cell[1], cell[2]), i)
	end

	if theme.Scenery == "garden" then
		for _, t in { { minX - 5, minZ - 4, 1.2 }, { minX + 8, minZ - 6, 1 }, { maxX - 10, minZ - 6, 1.3 }, { minX - 6, maxZ + 4, 1.1 }, { minX + 14, maxZ + 6, 1.2 }, { maxX - 6, maxZ + 6, 1 } } do
			buildTree(Vector3.new(t[1], -0.8, t[2]), t[3])
		end
	else
		-- Walls around indoor stages.
		local wallColor = theme.Ground:Lerp(theme.Floor, 0.35)
		part({ Name = "WallBack", Size = Vector3.new(width + 8, 12, 2), Position = Vector3.new(0, 6, minZ - 3), Color = wallColor, Material = Enum.Material.Wood }, world)
		part({ Name = "WallLeft", Size = Vector3.new(2, 12, depth + 8), Position = Vector3.new(minX - 3, 6, 0), Color = wallColor, Material = Enum.Material.Wood }, world)
		part({ Name = "WallRight", Size = Vector3.new(2, 12, depth + 8), Position = Vector3.new(maxX + 9, 6, 0), Color = wallColor, Material = Enum.Material.Wood }, world)
		part({ Name = "TrimBack", Size = Vector3.new(width + 8, 0.4, 2.2), Position = Vector3.new(0, 4.5, minZ - 3), Color = P.GoldMuted, Material = Enum.Material.Metal }, world)
	end

	local last = waypoints[#waypoints]
	local prev = waypoints[#waypoints - 1]
	buildExit(theme, last, (last - prev).Unit)

	buildSurround(theme, minX, maxX, minZ, maxZ)
	buildStageDetail(theme.Scenery, stage, minX, maxX, minZ, maxZ)

	notesFolder.Parent = world
	singersFolder.Parent = world
	shotsFolder.Parent = world
	fxFolder.Parent = world
	world.Parent = Workspace
end

--------------------------------------------------------------------------------
-- Game state
--------------------------------------------------------------------------------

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
	SelectedId = nil :: number?,
	NextId = 1,
	Toast = "",
	ToastSeq = 0,
	Dirty = true,
	UnlockedStage = 1,
	Cleared = {} :: { [number]: boolean },
	AndyUnlocked = false,
	UnlockAll = false,
	AndyJustUnlocked = false,
	TutorialSeq = 0,
	TutorialEvents = {} :: { string },
	Profile = Gacha.NewProfile(),
	WaveClearSeq = 0,
	WaveClearGold = 0,
	WaveClearTickets = 0,
	PullSeq = 0,
	PullResults = {} :: { any },
}

local stage = Levels.Stages[1]
local waypoints = Config.Waypoints(stage)
local segmentLengths: { number } = {}
local pathLength = 0

local function rebuildPath()
	stage = Levels.Stages[game_.StageIndex]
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
	label.Font = Enum.Font.GothamBlack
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

local function buildNoteModel(def: any, style: string, id: number): (Model, BasePart, Frame, BillboardGui)
	local model = Instance.new("Model")
	model.Name = def.Name .. "Note"
	model:SetAttribute("NoteId", id)

	local s = def.Size
	local color = def.Color
	if style == "folk" then
		color = def.Color:Lerp(P.Folk, 0.55)
	elseif style == "jazz" then
		color = def.Color:Lerp(P.Jazz, 0.45)
	end
	local head = ball({ Name = "Head", Size = Vector3.new(s * 1.25, s * 0.8, s), Color = color }, model)
	if style == "folk" then
		head.Material = Enum.Material.Wood
	elseif style == "jazz" then
		head.Material = Enum.Material.Neon
	end
	head.CFrame = CFrame.Angles(0, math.rad(-20), math.rad(-18))
	model.PrimaryPart = head

	local stem = part({ Name = "Stem", Size = Vector3.new(0.16, s * 2.3, 0.16), Color = color }, model)
	stem.CFrame = head.CFrame * CFrame.new(s * 0.55, s * 1.15, 0)
	weldTo(head, stem)

	if def.Flag then
		local flag = part({ Name = "Flag", Size = Vector3.new(0.14, s * 0.9, s * 0.55), Color = color }, model)
		flag.CFrame = head.CFrame * CFrame.new(s * 0.55 + 0.05, s * 1.9, s * 0.28) * CFrame.Angles(math.rad(20), 0, 0)
		weldTo(head, flag)
	end

	if style == "jazz" then
		local sparkle = Instance.new("ParticleEmitter")
		sparkle.Rate = 6
		sparkle.Lifetime = NumberRange.new(0.4, 0.7)
		sparkle.Speed = NumberRange.new(0.4, 1)
		sparkle.Size = NumberSequence.new(0.22, 0)
		sparkle.Color = ColorSequence.new(P.GoldLight, P.Jazz)
		sparkle.LightEmission = 1
		sparkle.Parent = head
	elseif style == "folk" then
		-- Armor band around the note head.
		local band = uprightCylinder({ Name = "Armor", Height = 0.18, Diameter = s * 1.35, Color = Color3.fromRGB(90, 62, 38), Material = Enum.Material.Wood }, model)
		band.CFrame = head.CFrame * CFrame.Angles(0, 0, math.rad(90))
		weldTo(head, band)
	end

	local gui = Instance.new("BillboardGui")
	gui.Name = "HpBar"
	gui.Size = UDim2.fromOffset(46, 7)
	gui.StudsOffset = Vector3.new(0, s * 2.9, 0)
	gui.AlwaysOnTop = true
	gui.Enabled = false
	gui.Parent = head
	local back = Instance.new("Frame")
	back.Size = UDim2.fromScale(1, 1)
	back.BackgroundColor3 = Color3.fromRGB(30, 20, 14)
	back.BorderSizePixel = 0
	back.Parent = gui
	local fill = Instance.new("Frame")
	fill.Name = "Fill"
	fill.Size = UDim2.fromScale(1, 1)
	fill.BackgroundColor3 = Color3.fromRGB(111, 207, 90)
	fill.BorderSizePixel = 0
	fill.Parent = back

	return model, head, fill, gui
end

local function spawnNote(kind: string, style: string)
	local def = Config.Notes[kind]
	if not def then
		return
	end
	local id = newId()
	local model, root, fill, gui = buildNoteModel(def, style, id)
	local note = {
		Id = id,
		Def = def,
		Style = style,
		Hp = def.Hp,
		MaxHp = def.Hp,
		Distance = 0,
		Alive = true,
		Leaked = false,
		SlowTimer = 0,
		SlowMult = 1,
		StunTimer = 0,
		Model = model,
		Root = root,
		HpFill = fill,
		HpGui = gui,
	}
	local pos = pointAt(0)
	model:PivotTo(CFrame.new(pos + Vector3.new(0, def.Size * 0.5 + 0.1, 0)))
	model.Parent = notesFolder
	table.insert(game_.Notes, note)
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

local function updateNotes(dt: number)
	for _, note in game_.Notes do
		if note.Alive then
			local frozen = false
			if note.StunTimer > 0 then
				note.StunTimer -= dt
				frozen = true
			end
			local speed = note.Def.Speed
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
				local bob = if frozen then 0 else math.sin(note.Distance * 1.6 + note.Id) * 0.12
				local at = pos + Vector3.new(0, note.Def.Size * 0.5 + 0.1 + bob, 0)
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
				jazz += other.Stats.JazzCapBonus
				folk += other.Stats.FolkAssist
			end
		end
	end
	return jazz, folk
end

-- Applies damage with Jazz/Folk filtering. Returns true if damage landed.
local function damageNote(note: any, amount: number, from: any): boolean
	if not note.Alive then
		return false
	end
	local jazz, folk = harmonyAssists(from)
	local filtered = Rules.FilterDamage(note.Style, amount, { JazzCapBonus = jazz, FolkAssist = folk })
	if note.Style == "jazz" and amount > Rules.JazzCap + jazz then
		floatText(notePosition(note), "CAP", P.GoldLight)
	elseif note.Style == "folk" and filtered <= 0 and amount > 0 then
		floatText(notePosition(note), "BLOCK", Color3.fromRGB(196, 150, 100))
		return false
	end
	if filtered <= 0 then
		return false
	end
	note.Hp -= filtered
	if note.Hp <= 0 then
		note.Alive = false
		game_.Gold += note.Def.Gold + altoGoldBonus()
		game_.Dirty = true
	else
		note.HpGui.Enabled = true
		local frac = math.clamp(note.Hp / note.MaxHp, 0, 1)
		note.HpFill.Size = UDim2.fromScale(frac, 1)
		note.HpFill.BackgroundColor3 = if frac > 0.5 then Color3.fromRGB(111, 207, 90) elseif frac > 0.25 then P.Gold else P.Danger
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
	shot.Part = p
	shot.Target = target
	shot.Aim = notePosition(target)
	table.insert(game_.Shots, shot)
end

local function flatDist(a: Vector3, b: Vector3): number
	return math.sqrt((a.X - b.X) ^ 2 + (a.Z - b.Z) ^ 2)
end

local function nearestOther(from: Vector3, seen: { [any]: boolean }, range: number, preferDifferent: boolean, fromNote: any): any
	local best = nil
	local bestD = range
	local bestDiff = nil
	local bestDiffD = range
	for _, note in game_.Notes do
		if note.Alive and not seen[note] then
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
	return dmg
end

local function shotArrived(shot: any)
	local hit = shot.Target
	local hitAlive = hit.Alive and hit.Model.Parent ~= nil
	local impact = if hitAlive then notePosition(hit) else shot.Aim
	local from = shot.From
	local damagedCount = 0

	if (shot.Splash or 0) > 0 then
		ringEffect(impact, shot.Splash, P.Amber, 0.3)
		local inSplash = {}
		for _, note in game_.Notes do
			if note.Alive and (notePosition(note) - impact).Magnitude <= shot.Splash then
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
	end

	-- Countertenor trill: the extra notes of the trill each hit the target separately.
	if (shot.Trill or 1) > 1 and hitAlive then
		for _ = 2, shot.Trill do
			if hit.Alive then
				damageNote(hit, hitDamageFor(shot, hit), from)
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

	-- Echo chain.
	if (shot.ChainLeft or 0) > 0 and hitAlive then
		local seen: { [any]: boolean } = { [hit] = true }
		local cursor = hit
		local jumpDamage = shot.Damage * (shot.ChainScale or 0.65)
		for _ = shot.ChainLeft, 1, -1 do
			local nextNote = nearestOther(notePosition(cursor), seen, shot.ChainRange, shot.ChainPreferDifferent == true, cursor)
			if not nextNote then
				break
			end
			seen[nextNote] = true
			spawnShot(notePosition(cursor), nextNote, {
				Speed = shot.Speed * 1.1,
				Damage = jumpDamage,
				ChainLeft = 0,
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
end

local function sellValue(singer: any): number
	return Rules.SellValue(singer.Invested)
end

-- Aura multipliers from other singers (Alto).
local function damageMultiplier(singer: any): number
	local mult = 1
	for _, other in game_.Singers do
		if other ~= singer and other.Stats.AuraRange > 0 and other.Stats.AuraDamageBonus > 0 then
			if flatDist(singer.Position, other.Position) <= other.Stats.AuraRange then
				mult += other.Stats.AuraDamageBonus
			end
		end
	end
	return mult
end

local function fireRateMultiplier(singer: any): number
	local mult = 1
	for _, other in game_.Singers do
		if other ~= singer and other.Stats.AuraRange > 0 and other.Stats.AuraFireRateBonus > 0 then
			if flatDist(singer.Position, other.Position) <= other.Stats.AuraRange then
				mult += other.Stats.AuraFireRateBonus
			end
		end
	end
	return mult
end

local function pickTarget(singer: any): any
	local best = nil
	local bestScore = -math.huge
	local range = singer.Stats.Range
	for _, note in game_.Notes do
		if note.Alive then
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
		singer.Cooldown -= dt
		if singer.Cooldown <= 0 then
			local target = pickTarget(singer)
			if target then
				local stats = singer.Stats
				local dmg = stats.Damage * damageMultiplier(singer) * rankMultiplier(singer.Voice)
				local splash = stats.Splash or 0
				if stats.Crescendo and singer.CrescendoStreak >= 3 then
					splash *= 1.55
					dmg *= 1.25
					singer.CrescendoStreak = 0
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
					Color = singer.Def.Color,
					Kind = singer.Voice,
					From = singer,
				})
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
	local wave = stage.Waves[game_.WaveIndex]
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
	if idx + 1 <= #Levels.Stages and game_.UnlockedStage < idx + 1 then
		game_.UnlockedStage = idx + 1
	end
	if idx == #Levels.Stages and not game_.AndyUnlocked then
		game_.AndyUnlocked = true
		game_.AndyJustUnlocked = true
		tutorialEvent("andy")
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
			game_.Profile.Tickets += Gacha.WaveClearTickets
			game_.WaveClearGold = bonus
			game_.WaveClearTickets = Gacha.WaveClearTickets
			game_.WaveClearSeq += 1
			if game_.WaveIndex >= #stage.Waves then
				game_.Phase = "won"
				game_.Profile.Tickets += Gacha.VictoryTickets
				game_.WaveClearTickets += Gacha.VictoryTickets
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
	return {
		StageIndex = game_.StageIndex,
		StageName = stage.Name,
		StageCount = #Levels.Stages,
		TotalWaves = #stage.Waves,
		Gold = game_.Gold,
		Lives = game_.Lives,
		Phase = game_.Phase,
		Wave = if game_.Started then math.min(game_.WaveIndex, #stage.Waves) else 0,
		BetweenTimer = math.max(0, game_.BetweenTimer),
		AutoNext = game_.AutoNext,
		Speed = game_.Speed,
		Singers = singers,
		SelectedId = game_.SelectedId,
		Toast = game_.Toast,
		ToastSeq = game_.ToastSeq,
		UnlockedStage = if game_.UnlockAll then #Levels.Stages else game_.UnlockedStage,
		Cleared = cleared,
		AndyUnlocked = game_.AndyUnlocked or game_.UnlockAll,
		AndyJustUnlocked = game_.AndyJustUnlocked,
		UnlockAll = game_.UnlockAll,
		SingerUnlocked = unlocked,
		TutorialSeq = game_.TutorialSeq,
		TutorialEvents = table.clone(game_.TutorialEvents),
		Tickets = game_.Profile.Tickets,
		Owned = owned,
		Ranks = ranks,
		Loadout = table.clone(game_.Profile.Loadout),
		SinceRare = game_.Profile.SinceRare,
		SinceEpic = game_.Profile.SinceEpic,
		Pulls = game_.Profile.Pulls,
		WaveClearSeq = game_.WaveClearSeq,
		WaveClearGold = game_.WaveClearGold,
		WaveClearTickets = game_.WaveClearTickets,
		PullSeq = game_.PullSeq,
		PullResults = table.clone(game_.PullResults),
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
	local issue = Rules.PlacementIssue(Config.Board, stage, x, z, singerPositions())
	if issue then
		toast(Rules.PlacementMessage(issue))
		return
	end
	if game_.Gold < def.Cost then
		toast("Not enough gold for " .. def.Name .. ".")
		return
	end
	game_.Gold -= def.Cost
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
		Invested = def.Cost,
		Cooldown = 0.2,
		CrescendoStreak = 0,
		Model = model,
		Rig = rig,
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
	local cost = Config.UpgradeCost(path, tier) :: number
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
end

local function loadStage(index: number)
	game_.StageIndex = index
	rebuildPath()
	clearDynamic()
	buildWorld(index)
	game_.Gold = stage.Gold
	game_.Lives = stage.Lives
	game_.Phase = "ready"
	game_.WaveIndex = 1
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

local function onRestart(player: Player)
	loadStage(game_.StageIndex)
end

local function onSelectStage(player: Player, index: any)
	if typeof(index) ~= "number" or index ~= math.floor(index) then
		return
	end
	if index < 1 or index > #Levels.Stages then
		return
	end
	if not game_.UnlockAll and index > game_.UnlockedStage then
		toast("Clear the earlier stages to unlock this one.")
		return
	end
	loadStage(index)
end

local function onUnlockAll(player: Player, value: any)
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
end

local function onEquip(player: Player, slot: any, id: any)
	if typeof(slot) ~= "number" or typeof(id) ~= "string" then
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
remote("EquipLoadout").OnServerEvent:Connect(onEquip)
getState.OnServerInvoke = function()
	return snapshot()
end

Players.PlayerAdded:Connect(function(player)
	task.defer(function()
		remote("StateUpdate"):FireClient(player, snapshot())
	end)
end)

local syncTimer = 0
RunService.Heartbeat:Connect(function(rawDt)
	local dt = math.min(rawDt, 0.1) * game_.Speed
	if isPlaying() then
		tickDirector(dt, math.min(rawDt, 0.1))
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
end)

print("Parting Notes: tutorial stages 1 to 5 (Checkpoint 2) ready.")

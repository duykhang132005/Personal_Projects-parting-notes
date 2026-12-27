--!strict
-- Parting Notes (Roblox): procedural R15 choir singers.
-- Builds genuine R15 rigs (Humanoid with RigType R15, the 15 standard Motor6D joints,
-- BodyColors, Shirt and Pants) so Roblox clothing, accessories and R15 animations can be
-- used on them. Choir details (stoles, collars, hair, faces, folders, music stand, riser)
-- are extra parts welded onto the R15 parts, so the singers look finished even with no
-- clothing ids set.
-- Used by GameServer for placed singers and by GameClient for the 3D placement ghost.
-- Every part is anchored and posed from code each frame (no physics), so nothing jitters.
-- The rig faces its local -Z, like every Roblox character.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage:WaitForChild("PartingNotes"):WaitForChild("Config"))
local P = Config.Palette

local SingerModels = {}

export type Rig = {
	Model: Model,
	Root: BasePart,
	Voice: string,
	Scale: number,
	Yaw: number,
	SingTime: number,
	Upgraded: boolean,
	Ghost: boolean,
	Parts: { BasePart },
	Motors: { [string]: Motor6D },
	BaseC0: { [string]: CFrame },
	Offsets: { [BasePart]: CFrame },
	BaseLook: { [BasePart]: { Color: Color3, Transparency: number, Material: Enum.Material } },
	UpgradeParts: { BasePart },
	Mouth: BasePart?,
	MouthOffset: CFrame,
	MouthSize: Vector3,
	Flash: BasePart,
	Resonance: BasePart?,
	Emitter: ParticleEmitter?,
}

local SKIN = Color3.fromRGB(236, 200, 168)
local SKIN_BASS = Color3.fromRGB(214, 170, 134)
local WALNUT = Color3.fromRGB(74, 46, 28)
local WALNUT_LIGHT = Color3.fromRGB(104, 66, 38)
local BRASS = Color3.fromRGB(198, 156, 72)
local HAIR_SOPRANO = Color3.fromRGB(92, 52, 30)
local HAIR_BASS = Color3.fromRGB(48, 36, 30)
local EYE = Color3.fromRGB(38, 26, 22)
local MOUTH_COLOR = Color3.fromRGB(140, 48, 58)
local BLUSH = Color3.fromRGB(232, 140, 140)
local ROSE = Color3.fromHex("#a51c30")
local ROSE_LIGHT = Color3.fromHex("#c2415a")
local NAVY = Color3.fromRGB(30, 36, 62)
local CHARCOAL = Color3.fromRGB(34, 34, 42)
local INDIGO = Color3.fromRGB(48, 52, 120)
local BURGUNDY = Color3.fromHex("#5c1a2c")

local SING_LENGTH = 0.28
local PLINTH_HEIGHT = 0.42

--------------------------------------------------------------------------------
-- Builders
--------------------------------------------------------------------------------

local function sideName(sx: number): string
	return if sx < 0 then "Left" else "Right"
end

local function isBodyName(name: string): boolean
	return name == "HumanoidRootPart" or name == "LowerTorso" or name == "UpperTorso" or name == "Head"
		or name == "LeftUpperArm" or name == "LeftLowerArm" or name == "LeftHand"
		or name == "RightUpperArm" or name == "RightLowerArm" or name == "RightHand"
		or name == "LeftUpperLeg" or name == "LeftLowerLeg" or name == "LeftFoot"
		or name == "RightUpperLeg" or name == "RightLowerLeg" or name == "RightFoot"
end

local baseC0Of
local humanoidDisplayOff

local function newPart(className: string, name: string, size: Vector3, color: Color3, parent: Instance): BasePart
	local p = Instance.new(className) :: BasePart
	p.Name = name
	p.Size = size
	p.Color = color
	p.Anchored = true
	p.CanCollide = false
	p.CanTouch = false
	p.Massless = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Material = Enum.Material.SmoothPlastic
	p.Parent = parent
	return p
end

local function block(name: string, size: Vector3, color: Color3, parent: Instance): BasePart
	return newPart("Part", name, size, color, parent)
end

local function ball(name: string, size: Vector3, color: Color3, parent: Instance): BasePart
	local p = newPart("Part", name, size, color, parent) :: Part
	p.Shape = Enum.PartType.Ball
	return p
end

local function wedge(name: string, size: Vector3, color: Color3, parent: Instance): BasePart
	return newPart("WedgePart", name, size, color, parent)
end

-- Cylinder standing upright (Roblox cylinders lie along X). Returns the part and the
-- rotation that must be kept in its offset.
local UPRIGHT = CFrame.Angles(0, 0, math.rad(90))
local function uprightCylinder(name: string, height: number, diameter: number, color: Color3, parent: Instance): BasePart
	local p = newPart("Part", name, Vector3.new(height, diameter, diameter), color, parent) :: Part
	p.Shape = Enum.PartType.Cylinder
	return p
end

local function attachment(parent: BasePart, name: string, cf: CFrame)
	local a = Instance.new("Attachment")
	a.Name = name
	a.CFrame = cf
	a.Parent = parent
end

--------------------------------------------------------------------------------
-- R15 body
--------------------------------------------------------------------------------

type BodySpec = {
	Scale: number,
	Width: number,
	Skin: Color3,
	Torso: Color3,
	Arms: Color3,
	Legs: Color3,
}

-- Rest positions are relative to HumanoidRootPart, in studs at scale 1.
-- Standard R15: root spans y -1..1, legs hang below, head sits above.
local function buildBody(model: Model, spec: BodySpec): ({ [string]: BasePart }, { [string]: Motor6D }, { [string]: CFrame })
	local s = spec.Scale
	local w = spec.Width
	local parts: { [string]: BasePart } = {}
	local rest: { [string]: CFrame } = {}

	local function body(name: string, size: Vector3, color: Color3, at: Vector3): BasePart
		local p = block(name, size * s, color, model)
		parts[name] = p
		rest[name] = CFrame.new(at * s)
		return p
	end

	local hrp = body("HumanoidRootPart", Vector3.new(2, 2, 1), spec.Torso, Vector3.zero)
	hrp.Transparency = 1
	hrp.CanQuery = false

	body("LowerTorso", Vector3.new(2 * w, 0.4, 1), spec.Torso, Vector3.new(0, -0.8, 0))
	body("UpperTorso", Vector3.new(2 * w, 1.6, 1), spec.Torso, Vector3.new(0, 0.2, 0))
	local head = body("Head", Vector3.new(1.2, 1.2, 1.2), spec.Skin, Vector3.new(0, 1.8, 0))
	local mesh = Instance.new("SpecialMesh")
	mesh.MeshType = Enum.MeshType.Head
	mesh.Scale = Vector3.new(1.25, 1.25, 1.25)
	mesh.Parent = head

	local armX = 1 * w + 0.5
	for _, side in { { "Left", -1 }, { "Right", 1 } } do
		local n = side[1] :: string
		local sx = side[2] :: number
		body(n .. "UpperArm", Vector3.new(1, 0.8, 1), spec.Arms, Vector3.new(sx * armX, 0.55, 0))
		body(n .. "LowerArm", Vector3.new(1, 0.7, 1), spec.Arms, Vector3.new(sx * armX, -0.2, 0))
		body(n .. "Hand", Vector3.new(1, 0.3, 1), spec.Skin, Vector3.new(sx * armX, -0.7, 0))
		local legX = 0.5 * w
		body(n .. "UpperLeg", Vector3.new(1, 1.2, 1), spec.Legs, Vector3.new(sx * legX, -1.6, 0))
		body(n .. "LowerLeg", Vector3.new(1, 1.1, 1), spec.Legs, Vector3.new(sx * legX, -2.75, 0))
		body(n .. "Foot", Vector3.new(1, 0.3, 1), spec.Legs, Vector3.new(sx * legX, -3.45, 0))
	end

	-- Joint positions (where Part0 meets Part1), relative to HumanoidRootPart.
	local joints = {
		{ "Root", "HumanoidRootPart", "LowerTorso", Vector3.new(0, -1, 0) },
		{ "Waist", "LowerTorso", "UpperTorso", Vector3.new(0, -0.6, 0) },
		{ "Neck", "UpperTorso", "Head", Vector3.new(0, 1.0, 0) },
		{ "LeftShoulder", "UpperTorso", "LeftUpperArm", Vector3.new(-armX, 0.95, 0) },
		{ "LeftElbow", "LeftUpperArm", "LeftLowerArm", Vector3.new(-armX, 0.15, 0) },
		{ "LeftWrist", "LeftLowerArm", "LeftHand", Vector3.new(-armX, -0.55, 0) },
		{ "RightShoulder", "UpperTorso", "RightUpperArm", Vector3.new(armX, 0.95, 0) },
		{ "RightElbow", "RightUpperArm", "RightLowerArm", Vector3.new(armX, 0.15, 0) },
		{ "RightWrist", "RightLowerArm", "RightHand", Vector3.new(armX, -0.55, 0) },
		{ "LeftHip", "LowerTorso", "LeftUpperLeg", Vector3.new(-0.5 * w, -1.0, 0) },
		{ "LeftKnee", "LeftUpperLeg", "LeftLowerLeg", Vector3.new(-0.5 * w, -2.2, 0) },
		{ "LeftAnkle", "LeftLowerLeg", "LeftFoot", Vector3.new(-0.5 * w, -3.3, 0) },
		{ "RightHip", "LowerTorso", "RightUpperLeg", Vector3.new(0.5 * w, -1.0, 0) },
		{ "RightKnee", "RightUpperLeg", "RightLowerLeg", Vector3.new(0.5 * w, -2.2, 0) },
		{ "RightAnkle", "RightLowerLeg", "RightFoot", Vector3.new(0.5 * w, -3.3, 0) },
	}
	local motors: { [string]: Motor6D } = {}
	local baseC0: { [string]: CFrame } = {}
	for _, j in joints do
		local name = j[1] :: string
		local p0 = parts[j[2] :: string]
		local p1 = parts[j[3] :: string]
		local at = CFrame.new((j[4] :: Vector3) * s)
		local m = Instance.new("Motor6D")
		m.Name = name
		m.Part0 = p0
		m.Part1 = p1
		m.C0 = rest[p0.Name]:Inverse() * at
		m.C1 = rest[p1.Name]:Inverse() * at
		m.Parent = p1
		motors[name] = m
		baseC0[name] = m.C0
	end

	-- Standard R15 attachments so hats, hair and accessories snap to the right spots.
	local hs = s
	attachment(head, "HairAttachment", CFrame.new(0, 0.6 * hs, 0))
	attachment(head, "HatAttachment", CFrame.new(0, 0.6 * hs, 0))
	attachment(head, "FaceFrontAttachment", CFrame.new(0, 0, -0.6 * hs))
	attachment(head, "FaceCenterAttachment", CFrame.new(0, 0, 0))
	local ut = parts.UpperTorso
	attachment(ut, "NeckAttachment", CFrame.new(0, 0.8 * hs, 0))
	attachment(ut, "BodyFrontAttachment", CFrame.new(0, 0, -0.5 * hs))
	attachment(ut, "BodyBackAttachment", CFrame.new(0, 0, 0.5 * hs))
	attachment(ut, "LeftCollarAttachment", CFrame.new(-1 * w * hs, 0.8 * hs, 0))
	attachment(ut, "RightCollarAttachment", CFrame.new(1 * w * hs, 0.8 * hs, 0))
	attachment(ut, "LeftShoulderAttachment", CFrame.new(-1 * w * hs, 0.8 * hs, 0))
	attachment(ut, "RightShoulderAttachment", CFrame.new(1 * w * hs, 0.8 * hs, 0))
	local lt = parts.LowerTorso
	attachment(lt, "WaistCenterAttachment", CFrame.new(0, 0.2 * hs, 0))
	attachment(lt, "WaistFrontAttachment", CFrame.new(0, -0.2 * hs, -0.5 * hs))
	attachment(lt, "WaistBackAttachment", CFrame.new(0, -0.2 * hs, 0.5 * hs))
	attachment(lt, "RootAttachment", CFrame.new(0, 0.2 * hs, 0))
	attachment(hrp, "RootAttachment", CFrame.new(0, 0, 0))
	attachment(parts.LeftHand, "LeftGripAttachment", CFrame.new(0, -0.15 * hs, 0))
	attachment(parts.RightHand, "RightGripAttachment", CFrame.new(0, -0.15 * hs, 0))
	attachment(parts.LeftFoot, "LeftFootAttachment", CFrame.new(0, -0.15 * hs, 0))
	attachment(parts.RightFoot, "RightFootAttachment", CFrame.new(0, -0.15 * hs, 0))

	return parts, motors, rest
end

--------------------------------------------------------------------------------
-- Rig assembly
--------------------------------------------------------------------------------

type Detail = { Part: BasePart, Body: string, Offset: CFrame, UpgradeOnly: boolean? }

local function addHumanoid(model: Model)
	local humanoid = Instance.new("Humanoid")
	humanoid.RigType = Enum.HumanoidRigType.R15
	humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	humanoid.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
	humanoid.AutoRotate = false
	humanoid.Parent = model
	local animator = Instance.new("Animator")
	animator.Parent = humanoid
	return humanoid
end

local function addClothing(model: Model, voice: string, spec: BodySpec)
	local colors = Instance.new("BodyColors")
	colors.HeadColor3 = spec.Skin
	colors.LeftArmColor3 = spec.Arms
	colors.RightArmColor3 = spec.Arms
	colors.TorsoColor3 = spec.Torso
	colors.LeftLegColor3 = spec.Legs
	colors.RightLegColor3 = spec.Legs
	colors.Parent = model

	local look = (Config.APPEARANCE :: any)[voice] or {}
	local shirt = Instance.new("Shirt")
	shirt.Name = "Shirt"
	shirt.ShirtTemplate = look.ShirtId or ""
	shirt.Parent = model
	local pants = Instance.new("Pants")
	pants.Name = "Pants"
	pants.PantsTemplate = look.PantsId or ""
	pants.Parent = model
end

local function face(details: { Detail }, model: Model, s: number, skin: Color3, mouthW: number): BasePart
	-- Eyes with tiny white highlights, on the front (-Z) of the head.
	for _, sx in { -1, 1 } do
		table.insert(details, { Part = ball("Eye", Vector3.new(0.2, 0.26, 0.1) * s, EYE, model), Body = "Head", Offset = CFrame.new(sx * 0.24 * s, 0.08 * s, -0.58 * s) })
		table.insert(details, { Part = ball("EyeHighlight", Vector3.new(0.07, 0.07, 0.05) * s, Color3.new(1, 1, 1), model), Body = "Head", Offset = CFrame.new(sx * 0.24 * s + 0.04 * s, 0.13 * s, -0.63 * s) })
	end
	-- Singing mouth: opens into an O while singing.
	local mouth = ball("Mouth", Vector3.new(mouthW, 0.08, 0.08) * s, MOUTH_COLOR, model)
	table.insert(details, { Part = mouth, Body = "Head", Offset = CFrame.new(0, -0.3 * s, -0.6 * s) })
	return mouth
end

local function buildSopranoDetails(model: Model, s: number, details: { Detail })
	-- Flowing gown: layered skirt around the legs, rose with a lighter hem.
	table.insert(details, { Part = uprightCylinder("GownSkirt", 1.9 * s, 2.5 * s, ROSE, model), Body = "LowerTorso", Offset = CFrame.new(0, -1.25 * s, 0) * UPRIGHT })
	table.insert(details, { Part = uprightCylinder("GownHem", 0.35 * s, 2.75 * s, ROSE_LIGHT, model), Body = "LowerTorso", Offset = CFrame.new(0, -2.1 * s, 0) * UPRIGHT })
	table.insert(details, { Part = uprightCylinder("GownGoldHem", 0.08 * s, 2.8 * s, P.Gold, model), Body = "LowerTorso", Offset = CFrame.new(0, -2.28 * s, 0) * UPRIGHT })
	-- Pleats.
	for i = 0, 7 do
		local a = i * math.pi / 4 + math.pi / 8
		local pleat = block("Pleat", Vector3.new(0.08, 1.8, 0.12) * s, ROSE_LIGHT, model)
		table.insert(details, { Part = pleat, Body = "LowerTorso", Offset = CFrame.new(math.sin(a) * 1.2 * s, -1.3 * s, math.cos(a) * 1.2 * s) * CFrame.Angles(0, a, 0) })
	end
	-- Bodice overlay and white V-collar.
	table.insert(details, { Part = block("Bodice", Vector3.new(2.06, 1.62, 1.06) * s, ROSE, model), Body = "UpperTorso", Offset = CFrame.new() })
	for _, sx in { -1, 1 } do
		local collar = wedge("VCollar", Vector3.new(0.5, 0.7, 0.08) * s, P.Cream, model)
		table.insert(details, { Part = collar, Body = "UpperTorso", Offset = CFrame.new(sx * 0.3 * s, 0.45 * s, -0.55 * s) * CFrame.Angles(0, math.rad(180), 0) * CFrame.Angles(0, 0, math.rad(sx * 20)) })
	end
	-- Gold-trimmed crimson stole down the front.
	for _, sx in { -1, 1 } do
		table.insert(details, { Part = block("Stole", Vector3.new(0.36, 2.3, 0.08) * s, ROSE_LIGHT, model), Body = "UpperTorso", Offset = CFrame.new(sx * 0.55 * s, -0.45 * s, -0.58 * s) })
		table.insert(details, { Part = block("StoleTrim", Vector3.new(0.07, 2.3, 0.09) * s, P.Gold, model), Body = "UpperTorso", Offset = CFrame.new(sx * 0.55 * s + sx * 0.2 * s, -0.45 * s, -0.58 * s) })
	end
	table.insert(details, { Part = block("StoleBack", Vector3.new(1.5, 0.3, 0.1) * s, ROSE_LIGHT, model), Body = "UpperTorso", Offset = CFrame.new(0, 0.7 * s, 0.56 * s) })
	-- Sleeves with white cuffs.
	for _, side in { "Left", "Right" } do
		table.insert(details, { Part = block(side .. "Sleeve", Vector3.new(1.06, 0.82, 1.06) * s, ROSE, model), Body = side .. "UpperArm", Offset = CFrame.new() })
		table.insert(details, { Part = block(side .. "ForeSleeve", Vector3.new(1.04, 0.6, 1.04) * s, ROSE, model), Body = side .. "LowerArm", Offset = CFrame.new(0, 0.05 * s, 0) })
		table.insert(details, { Part = block(side .. "Cuff", Vector3.new(1.08, 0.16, 1.08) * s, P.Cream, model), Body = side .. "LowerArm", Offset = CFrame.new(0, -0.28 * s, 0) })
	end
	-- Hair: swept bangs, side locks, high concert bun with a gold ribbon.
	table.insert(details, { Part = ball("HairCap", Vector3.new(1.55, 1.1, 1.55) * s, HAIR_SOPRANO, model), Body = "Head", Offset = CFrame.new(0, 0.32 * s, 0.08 * s) })
	table.insert(details, { Part = ball("Bangs", Vector3.new(1.2, 0.36, 0.5) * s, HAIR_SOPRANO, model), Body = "Head", Offset = CFrame.new(-0.1 * s, 0.5 * s, -0.5 * s) * CFrame.Angles(0, 0, math.rad(-12)) })
	for _, sx in { -1, 1 } do
		table.insert(details, { Part = ball("SideLock", Vector3.new(0.36, 1.0, 0.7) * s, HAIR_SOPRANO, model), Body = "Head", Offset = CFrame.new(sx * 0.7 * s, -0.05 * s, 0.05 * s) })
	end
	table.insert(details, { Part = ball("Bun", Vector3.new(0.8, 0.8, 0.8) * s, HAIR_SOPRANO, model), Body = "Head", Offset = CFrame.new(0, 0.95 * s, 0.3 * s) })
	table.insert(details, { Part = uprightCylinder("BunRibbon", 0.14 * s, 0.9 * s, P.Gold, model), Body = "Head", Offset = CFrame.new(0, 0.72 * s, 0.3 * s) * UPRIGHT })
	-- Blush.
	for _, sx in { -1, 1 } do
		local blush = ball("Blush", Vector3.new(0.24, 0.12, 0.06) * s, BLUSH, model)
		blush.Transparency = 0.35
		table.insert(details, { Part = blush, Body = "Head", Offset = CFrame.new(sx * 0.42 * s, -0.14 * s, -0.52 * s) })
	end
	-- Open burgundy folder with cream pages and staff lines, held in front of the waist.
	local tilt = CFrame.new(0, -0.55 * s, -1.05 * s) * CFrame.Angles(math.rad(-55), 0, 0)
	table.insert(details, { Part = block("FolderCover", Vector3.new(1.9, 1.3, 0.08) * s, BURGUNDY, model), Body = "UpperTorso", Offset = tilt })
	for _, sx in { -1, 1 } do
		table.insert(details, { Part = block("FolderPage", Vector3.new(0.86, 1.18, 0.03) * s, P.Cream, model), Body = "UpperTorso", Offset = tilt * CFrame.new(sx * 0.46 * s, 0, -0.055 * s) })
		for line = -2, 2 do
			table.insert(details, { Part = block("StaffLine", Vector3.new(0.72, 0.025, 0.01) * s, Color3.fromRGB(70, 60, 50), model), Body = "UpperTorso", Offset = tilt * CFrame.new(sx * 0.46 * s, line * 0.09 * s + 0.1 * s, -0.075 * s) })
		end
	end

	-- Echo upgrade: golden laurel headpiece.
	for i = -3, 3 do
		local a = i * 0.38
		local leaf = ball("LaurelLeaf", Vector3.new(0.16, 0.34, 0.1) * s, P.GoldLight, model)
		leaf.Material = Enum.Material.Metal
		table.insert(details, { Part = leaf, Body = "Head", Offset = CFrame.new(math.sin(a) * 0.78 * s, 0.62 * s + math.cos(a) * 0.12 * s, -math.cos(a) * 0.62 * s) * CFrame.Angles(0, a, math.rad(i * 12)), UpgradeOnly = true })
	end
end

local function buildBassDetails(model: Model, s: number, details: { Detail })
	-- Formal concert coat over the torso and legs.
	table.insert(details, { Part = block("Coat", Vector3.new(2.3, 1.64, 1.1) * s, CHARCOAL, model), Body = "UpperTorso", Offset = CFrame.new() })
	table.insert(details, { Part = block("CoatSkirt", Vector3.new(2.25, 1.5, 1.12) * s, CHARCOAL, model), Body = "LowerTorso", Offset = CFrame.new(0, -0.75 * s, 0) })
	-- White shirt front and bow tie.
	table.insert(details, { Part = block("ShirtFront", Vector3.new(0.7, 1.2, 0.06) * s, P.Cream, model), Body = "UpperTorso", Offset = CFrame.new(0, 0.15 * s, -0.57 * s) })
	for _, sx in { -1, 1 } do
		local lapel = wedge("Lapel", Vector3.new(0.5, 1.3, 0.08) * s, NAVY, model)
		table.insert(details, { Part = lapel, Body = "UpperTorso", Offset = CFrame.new(sx * 0.55 * s, 0.12 * s, -0.58 * s) * CFrame.Angles(0, math.rad(180), 0) })
		local wing = wedge("BowTie", Vector3.new(0.32, 0.22, 0.08) * s, Color3.fromRGB(18, 18, 22), model)
		table.insert(details, { Part = wing, Body = "UpperTorso", Offset = CFrame.new(sx * 0.2 * s, 0.66 * s, -0.6 * s) * CFrame.Angles(0, if sx < 0 then math.rad(180) else 0, 0) })
	end
	table.insert(details, { Part = block("BowKnot", Vector3.new(0.12, 0.16, 0.1) * s, Color3.fromRGB(18, 18, 22), model), Body = "UpperTorso", Offset = CFrame.new(0, 0.66 * s, -0.61 * s) })
	-- Deep indigo stole with gold edges, over the shoulders and down the front.
	for _, sx in { -1, 1 } do
		table.insert(details, { Part = block("Stole", Vector3.new(0.42, 2.6, 0.08) * s, INDIGO, model), Body = "UpperTorso", Offset = CFrame.new(sx * 0.72 * s, -0.6 * s, -0.6 * s) })
		table.insert(details, { Part = block("StoleEdge", Vector3.new(0.07, 2.6, 0.09) * s, P.Gold, model), Body = "UpperTorso", Offset = CFrame.new(sx * 0.72 * s + sx * 0.23 * s, -0.6 * s, -0.6 * s) })
		-- Downbeat upgrade: gold braid on the shoulders and stole.
		local braid = block("StoleBraid", Vector3.new(0.12, 2.6, 0.1) * s, P.GoldLight, model)
		braid.Material = Enum.Material.Neon
		table.insert(details, { Part = braid, Body = "UpperTorso", Offset = CFrame.new(sx * 0.72 * s - sx * 0.2 * s, -0.6 * s, -0.61 * s), UpgradeOnly = true })
		local shoulder = block("ShoulderBraid", Vector3.new(1.1, 0.12, 1.16) * s, P.GoldLight, model)
		shoulder.Material = Enum.Material.Metal
		table.insert(details, { Part = shoulder, Body = sideName(sx) .. "UpperArm", Offset = CFrame.new(0, 0.42 * s, 0), UpgradeOnly = true })
	end
	table.insert(details, { Part = block("StoleBack", Vector3.new(1.9, 0.36, 0.1) * s, INDIGO, model), Body = "UpperTorso", Offset = CFrame.new(0, 0.68 * s, 0.58 * s) })
	-- Structured sleeves and cuffs, polished shoes.
	for _, side in { "Left", "Right" } do
		table.insert(details, { Part = block(side .. "Sleeve", Vector3.new(1.08, 0.82, 1.08) * s, CHARCOAL, model), Body = side .. "UpperArm", Offset = CFrame.new() })
		table.insert(details, { Part = block(side .. "ForeSleeve", Vector3.new(1.06, 0.72, 1.06) * s, CHARCOAL, model), Body = side .. "LowerArm", Offset = CFrame.new() })
		table.insert(details, { Part = block(side .. "Cuff", Vector3.new(1.08, 0.14, 1.08) * s, P.Cream, model), Body = side .. "LowerArm", Offset = CFrame.new(0, -0.3 * s, 0) })
		local shoe = block(side .. "Shoe", Vector3.new(1.04, 0.32, 1.3) * s, Color3.fromRGB(16, 14, 14), model)
		shoe.Material = Enum.Material.SmoothPlastic
		shoe.Reflectance = 0.15
		table.insert(details, { Part = shoe, Body = side .. "Foot", Offset = CFrame.new(0, 0, -0.12 * s) })
	end
	-- Neat parted hair, eyebrows, round brass glasses.
	table.insert(details, { Part = ball("HairCap", Vector3.new(1.52, 0.9, 1.52) * s, HAIR_BASS, model), Body = "Head", Offset = CFrame.new(0, 0.42 * s, 0.06 * s) })
	table.insert(details, { Part = block("HairPart", Vector3.new(0.05, 0.1, 1.2) * s, Color3.fromRGB(120, 100, 84), model), Body = "Head", Offset = CFrame.new(-0.25 * s, 0.82 * s, 0) })
	for _, sx in { -1, 1 } do
		table.insert(details, { Part = block("Eyebrow", Vector3.new(0.34, 0.07, 0.06) * s, HAIR_BASS, model), Body = "Head", Offset = CFrame.new(sx * 0.25 * s, 0.28 * s, -0.6 * s) * CFrame.Angles(0, 0, math.rad(sx * -6)) })
		local rim = uprightCylinder("GlassRim", 0.05 * s, 0.46 * s, BRASS, model)
		rim.Material = Enum.Material.Metal
		-- Cylinder axis along local X after UPRIGHT; turn it to face forward.
		table.insert(details, { Part = rim, Body = "Head", Offset = CFrame.new(sx * 0.25 * s, 0.08 * s, -0.64 * s) * CFrame.Angles(0, math.rad(90), 0) * UPRIGHT })
		local lens = uprightCylinder("Lens", 0.02 * s, 0.4 * s, Color3.fromRGB(210, 230, 240), model)
		lens.Transparency = 0.7
		table.insert(details, { Part = lens, Body = "Head", Offset = CFrame.new(sx * 0.25 * s, 0.08 * s, -0.64 * s) * CFrame.Angles(0, math.rad(90), 0) * UPRIGHT })
		table.insert(details, { Part = block("GlassArm", Vector3.new(0.04, 0.04, 0.7) * s, BRASS, model), Body = "Head", Offset = CFrame.new(sx * 0.62 * s, 0.12 * s, -0.25 * s) })
	end
	table.insert(details, { Part = block("GlassBridge", Vector3.new(0.14, 0.04, 0.04) * s, BRASS, model), Body = "Head", Offset = CFrame.new(0, 0.1 * s, -0.66 * s) })
	-- Goatee.
	table.insert(details, { Part = ball("Goatee", Vector3.new(0.36, 0.26, 0.14) * s, HAIR_BASS, model), Body = "Head", Offset = CFrame.new(0, -0.52 * s, -0.5 * s) })
end

local EMERALD = Color3.fromRGB(38, 122, 104)
local EMERALD_LIGHT = Color3.fromRGB(72, 160, 138)
local TEAL_DEEP = Color3.fromRGB(24, 84, 74)
local AMBER = Color3.fromRGB(208, 138, 42)
local AMBER_LIGHT = Color3.fromRGB(236, 180, 80)
local BLACK = Color3.fromRGB(18, 18, 22)
local SILVER = Color3.fromRGB(176, 180, 188)
local LEATHER = Color3.fromRGB(96, 58, 34)
local HAIR_ALTO = Color3.fromRGB(70, 44, 30)
local HAIR_TENOR = Color3.fromRGB(40, 30, 26)

local function buildAltoDetails(model: Model, s: number, details: { Detail })
	-- Teal robe with a gold hem.
	table.insert(details, { Part = uprightCylinder("RobeSkirt", 1.9 * s, 2.4 * s, EMERALD, model), Body = "LowerTorso", Offset = CFrame.new(0, -1.25 * s, 0) * UPRIGHT })
	table.insert(details, { Part = uprightCylinder("RobeHem", 0.2 * s, 2.6 * s, P.Gold, model), Body = "LowerTorso", Offset = CFrame.new(0, -2.15 * s, 0) * UPRIGHT })
	table.insert(details, { Part = block("Tunic", Vector3.new(2.06, 1.62, 1.06) * s, EMERALD, model), Body = "UpperTorso", Offset = CFrame.new() })
	-- Emerald and gold stole.
	for _, sx in { -1, 1 } do
		table.insert(details, { Part = block("Stole", Vector3.new(0.36, 2.2, 0.08) * s, TEAL_DEEP, model), Body = "UpperTorso", Offset = CFrame.new(sx * 0.5 * s, -0.4 * s, -0.58 * s) })
		table.insert(details, { Part = block("StoleTrim", Vector3.new(0.07, 2.2, 0.09) * s, P.Gold, model), Body = "UpperTorso", Offset = CFrame.new(sx * 0.5 * s + sx * 0.2 * s, -0.4 * s, -0.58 * s) })
	end
	table.insert(details, { Part = uprightCylinder("Collar", 0.16 * s, 1.2 * s, P.Cream, model), Body = "UpperTorso", Offset = CFrame.new(0, 0.78 * s, 0) * UPRIGHT })
	-- Sleeves; upgraded tier adds luminous emerald and gold cuff trim.
	for _, side in { "Left", "Right" } do
		table.insert(details, { Part = block(side .. "Sleeve", Vector3.new(1.06, 0.82, 1.06) * s, EMERALD, model), Body = side .. "UpperArm", Offset = CFrame.new() })
		table.insert(details, { Part = block(side .. "ForeSleeve", Vector3.new(1.04, 0.66, 1.04) * s, EMERALD, model), Body = side .. "LowerArm", Offset = CFrame.new() })
		local cuff = block(side .. "GlowCuff", Vector3.new(1.1, 0.14, 1.1) * s, EMERALD_LIGHT, model)
		cuff.Material = Enum.Material.Neon
		table.insert(details, { Part = cuff, Body = side .. "LowerArm", Offset = CFrame.new(0, -0.28 * s, 0), UpgradeOnly = true })
	end
	-- Shoulder-length wavy hair with a gold side clip.
	table.insert(details, { Part = ball("HairCap", Vector3.new(1.55, 1.05, 1.55) * s, HAIR_ALTO, model), Body = "Head", Offset = CFrame.new(0, 0.34 * s, 0.08 * s) })
	for _, sx in { -1, 1 } do
		for i = 0, 2 do
			local wave = ball("HairWave", Vector3.new(0.42, 0.5, 0.6) * s, HAIR_ALTO, model)
			table.insert(details, { Part = wave, Body = "Head", Offset = CFrame.new(sx * (0.7 + 0.04 * i) * s, (0.05 - 0.38 * i) * s, (0.1 + 0.05 * (i % 2)) * s) })
		end
	end
	table.insert(details, { Part = ball("HairBack", Vector3.new(1.3, 1.2, 0.5) * s, HAIR_ALTO, model), Body = "Head", Offset = CFrame.new(0, -0.3 * s, 0.55 * s) })
	table.insert(details, { Part = block("HairClip", Vector3.new(0.3, 0.1, 0.12) * s, P.Gold, model), Body = "Head", Offset = CFrame.new(-0.55 * s, 0.42 * s, -0.42 * s) * CFrame.Angles(0, 0, math.rad(25)) })
	-- Leather-bound hymnal held in front.
	local tilt = CFrame.new(0, -0.5 * s, -1.0 * s) * CFrame.Angles(math.rad(-50), 0, 0)
	local hymnal = block("Hymnal", Vector3.new(1.3, 1.0, 0.16) * s, LEATHER, model)
	hymnal.Material = Enum.Material.Leather
	table.insert(details, { Part = hymnal, Body = "UpperTorso", Offset = tilt })
	table.insert(details, { Part = block("HymnalPages", Vector3.new(1.15, 0.86, 0.04) * s, P.Cream, model), Body = "UpperTorso", Offset = tilt * CFrame.new(0, 0, -0.1 * s) })
	table.insert(details, { Part = block("HymnalCross", Vector3.new(0.08, 0.4, 0.02) * s, P.Gold, model), Body = "UpperTorso", Offset = tilt * CFrame.new(0, 0.05 * s, -0.13 * s) })
	table.insert(details, { Part = block("HymnalCross", Vector3.new(0.26, 0.08, 0.02) * s, P.Gold, model), Body = "UpperTorso", Offset = tilt * CFrame.new(0, 0.12 * s, -0.13 * s) })
end

local function buildTenorDetails(model: Model, s: number, details: { Detail })
	-- Amber and burgundy concert blazer.
	table.insert(details, { Part = block("Blazer", Vector3.new(2.1, 1.64, 1.1) * s, AMBER, model), Body = "UpperTorso", Offset = CFrame.new() })
	table.insert(details, { Part = block("BlazerSkirt", Vector3.new(2.05, 0.9, 1.1) * s, AMBER, model), Body = "LowerTorso", Offset = CFrame.new(0, -0.45 * s, 0) })
	table.insert(details, { Part = block("ShirtFront", Vector3.new(0.6, 1.1, 0.06) * s, P.Cream, model), Body = "UpperTorso", Offset = CFrame.new(0, 0.2 * s, -0.57 * s) })
	for _, sx in { -1, 1 } do
		local lapel = wedge("Lapel", Vector3.new(0.5, 1.2, 0.08) * s, BURGUNDY, model)
		table.insert(details, { Part = lapel, Body = "UpperTorso", Offset = CFrame.new(sx * 0.52 * s, 0.15 * s, -0.58 * s) * CFrame.Angles(0, math.rad(180), 0) })
		-- Burgundy stole with gold edges.
		table.insert(details, { Part = block("Stole", Vector3.new(0.36, 2.2, 0.08) * s, BURGUNDY, model), Body = "UpperTorso", Offset = CFrame.new(sx * 0.78 * s, -0.45 * s, -0.6 * s) })
		table.insert(details, { Part = block("StoleEdge", Vector3.new(0.06, 2.2, 0.09) * s, P.Gold, model), Body = "UpperTorso", Offset = CFrame.new(sx * 0.78 * s + sx * 0.2 * s, -0.45 * s, -0.6 * s) })
	end
	for _, side in { "Left", "Right" } do
		table.insert(details, { Part = block(side .. "Sleeve", Vector3.new(1.06, 0.82, 1.06) * s, AMBER, model), Body = side .. "UpperArm", Offset = CFrame.new() })
		table.insert(details, { Part = block(side .. "ForeSleeve", Vector3.new(1.04, 0.7, 1.04) * s, AMBER, model), Body = side .. "LowerArm", Offset = CFrame.new() })
		table.insert(details, { Part = block(side .. "Trousers", Vector3.new(1.04, 1.22, 1.04) * s, Color3.fromRGB(50, 36, 34), model), Body = side .. "UpperLeg", Offset = CFrame.new() })
	end
	-- Short swept hair.
	table.insert(details, { Part = ball("HairCap", Vector3.new(1.5, 0.85, 1.5) * s, HAIR_TENOR, model), Body = "Head", Offset = CFrame.new(0, 0.42 * s, 0.05 * s) })
	table.insert(details, { Part = ball("HairSweep", Vector3.new(1.1, 0.36, 0.6) * s, HAIR_TENOR, model), Body = "Head", Offset = CFrame.new(0.15 * s, 0.62 * s, -0.42 * s) * CFrame.Angles(0, 0, math.rad(14)) })
	-- Open music folio.
	local tilt = CFrame.new(0, -0.5 * s, -1.0 * s) * CFrame.Angles(math.rad(-55), 0, 0)
	table.insert(details, { Part = block("FolioCover", Vector3.new(1.8, 1.2, 0.08) * s, BURGUNDY, model), Body = "UpperTorso", Offset = tilt })
	for _, sx in { -1, 1 } do
		table.insert(details, { Part = block("FolioPage", Vector3.new(0.82, 1.08, 0.03) * s, P.Cream, model), Body = "UpperTorso", Offset = tilt * CFrame.new(sx * 0.44 * s, 0, -0.055 * s) })
		for line = -2, 2 do
			table.insert(details, { Part = block("StaffLine", Vector3.new(0.68, 0.025, 0.01) * s, Color3.fromRGB(70, 60, 50), model), Body = "UpperTorso", Offset = tilt * CFrame.new(sx * 0.44 * s, line * 0.09 * s, -0.075 * s) })
		end
	end
end

local function buildAndyDetails(model: Model, s: number, details: { Detail })
	-- Formal black tailcoat with crimson lining.
	table.insert(details, { Part = block("Tailcoat", Vector3.new(2.16, 1.64, 1.1) * s, BLACK, model), Body = "UpperTorso", Offset = CFrame.new() })
	table.insert(details, { Part = block("CoatTails", Vector3.new(1.7, 1.6, 0.14) * s, BLACK, model), Body = "LowerTorso", Offset = CFrame.new(0, -0.9 * s, 0.52 * s) })
	table.insert(details, { Part = block("TailLining", Vector3.new(1.5, 1.4, 0.04) * s, ROSE, model), Body = "LowerTorso", Offset = CFrame.new(0, -0.9 * s, 0.44 * s) })
	table.insert(details, { Part = block("ShirtFront", Vector3.new(0.62, 1.1, 0.06) * s, P.Cream, model), Body = "UpperTorso", Offset = CFrame.new(0, 0.2 * s, -0.57 * s) })
	for _, sx in { -1, 1 } do
		local lapel = wedge("Lapel", Vector3.new(0.5, 1.3, 0.08) * s, ROSE, model)
		table.insert(details, { Part = lapel, Body = "UpperTorso", Offset = CFrame.new(sx * 0.52 * s, 0.12 * s, -0.58 * s) * CFrame.Angles(0, math.rad(180), 0) })
		local wing = wedge("WhiteTie", Vector3.new(0.3, 0.2, 0.08) * s, P.Cream, model)
		table.insert(details, { Part = wing, Body = "UpperTorso", Offset = CFrame.new(sx * 0.18 * s, 0.68 * s, -0.6 * s) * CFrame.Angles(0, if sx < 0 then math.rad(180) else 0, 0) })
	end
	for _, side in { "Left", "Right" } do
		table.insert(details, { Part = block(side .. "Sleeve", Vector3.new(1.06, 0.82, 1.06) * s, BLACK, model), Body = side .. "UpperArm", Offset = CFrame.new() })
		table.insert(details, { Part = block(side .. "ForeSleeve", Vector3.new(1.04, 0.7, 1.04) * s, BLACK, model), Body = side .. "LowerArm", Offset = CFrame.new() })
		table.insert(details, { Part = block(side .. "Cuff", Vector3.new(1.08, 0.12, 1.08) * s, P.Cream, model), Body = side .. "LowerArm", Offset = CFrame.new(0, -0.3 * s, 0) })
		table.insert(details, { Part = block(side .. "Trousers", Vector3.new(1.04, 1.22, 1.04) * s, BLACK, model), Body = side .. "UpperLeg", Offset = CFrame.new() })
		local shoe = block(side .. "Shoe", Vector3.new(1.04, 0.32, 1.3) * s, BLACK, model)
		shoe.Reflectance = 0.2
		table.insert(details, { Part = shoe, Body = side .. "Foot", Offset = CFrame.new(0, 0, -0.12 * s) })
	end
	-- Silver-accented hair and glasses.
	table.insert(details, { Part = ball("HairCap", Vector3.new(1.5, 0.85, 1.5) * s, Color3.fromRGB(60, 56, 58), model), Body = "Head", Offset = CFrame.new(0, 0.42 * s, 0.06 * s) })
	for _, sx in { -1, 1 } do
		table.insert(details, { Part = ball("SilverTemple", Vector3.new(0.22, 0.5, 0.9) * s, SILVER, model), Body = "Head", Offset = CFrame.new(sx * 0.66 * s, 0.18 * s, 0.05 * s) })
		local rim = uprightCylinder("GlassRim", 0.05 * s, 0.44 * s, SILVER, model)
		rim.Material = Enum.Material.Metal
		table.insert(details, { Part = rim, Body = "Head", Offset = CFrame.new(sx * 0.25 * s, 0.08 * s, -0.64 * s) * CFrame.Angles(0, math.rad(90), 0) * UPRIGHT })
		local lens = uprightCylinder("Lens", 0.02 * s, 0.38 * s, Color3.fromRGB(210, 230, 240), model)
		lens.Transparency = 0.7
		table.insert(details, { Part = lens, Body = "Head", Offset = CFrame.new(sx * 0.25 * s, 0.08 * s, -0.64 * s) * CFrame.Angles(0, math.rad(90), 0) * UPRIGHT })
	end
	table.insert(details, { Part = block("GlassBridge", Vector3.new(0.14, 0.04, 0.04) * s, SILVER, model), Body = "Head", Offset = CFrame.new(0, 0.1 * s, -0.66 * s) })
	-- Conductor's baton in the right hand.
	local baton = block("Baton", Vector3.new(0.07, 1.7, 0.07) * s, Color3.fromRGB(240, 236, 226), model)
	table.insert(details, { Part = baton, Body = "RightHand", Offset = CFrame.new(0, -0.1 * s, -0.75 * s) * CFrame.Angles(math.rad(70), 0, 0) })
	table.insert(details, { Part = ball("BatonGrip", Vector3.new(0.16, 0.16, 0.16) * s, BLACK, model), Body = "RightHand", Offset = CFrame.new(0, -0.1 * s, -0.02 * s) })
end


local SLATE = Color3.fromRGB(70, 76, 92)
local WINE_DEEP = Color3.fromRGB(92, 28, 46)
local BRONZE = Color3.fromRGB(176, 116, 62)
local VIOLET = Color3.fromRGB(98, 58, 150)
local VIOLET_DEEP = Color3.fromRGB(66, 36, 108)
local PIANO_BLACK = Color3.fromRGB(14, 14, 18)
local CYAN = Color3.fromRGB(90, 210, 225)
local VELVET = Color3.fromRGB(140, 18, 44)
local HAIR_BARITONE = Color3.fromRGB(52, 36, 28)
local HAIR_COUNTER = Color3.fromRGB(150, 110, 60)
local HAIR_DIVA = Color3.fromRGB(36, 24, 22)

local function buildBaritoneDetails(model: Model, s: number, details: { Detail })
	-- Deep burgundy and slate vest over a cream shirt.
	table.insert(details, { Part = block("Shirt", Vector3.new(2.04, 1.6, 1.04) * s, P.Cream, model), Body = "UpperTorso", Offset = CFrame.new() })
	table.insert(details, { Part = block("Vest", Vector3.new(2.1, 1.5, 1.1) * s, WINE_DEEP, model), Body = "UpperTorso", Offset = CFrame.new(0, -0.04 * s, 0) })
	table.insert(details, { Part = block("VestPanel", Vector3.new(0.7, 1.2, 0.06) * s, SLATE, model), Body = "UpperTorso", Offset = CFrame.new(0, -0.1 * s, -0.57 * s) })
	for i = 0, 2 do
		table.insert(details, { Part = ball("VestButton", Vector3.new(0.1, 0.1, 0.06) * s, P.Gold, model), Body = "UpperTorso", Offset = CFrame.new(0, (0.25 - i * 0.3) * s, -0.61 * s) })
	end
	-- Warm bronze stole.
	for _, sx in { -1, 1 } do
		table.insert(details, { Part = block("Stole", Vector3.new(0.36, 2.2, 0.08) * s, BRONZE, model), Body = "UpperTorso", Offset = CFrame.new(sx * 0.62 * s, -0.4 * s, -0.59 * s) })
	end
	table.insert(details, { Part = block("TrouserWaist", Vector3.new(2.04, 1.0, 1.04) * s, SLATE, model), Body = "LowerTorso", Offset = CFrame.new(0, -0.3 * s, 0) })
	for _, side in { "Left", "Right" } do
		table.insert(details, { Part = block(side .. "Sleeve", Vector3.new(1.06, 0.82, 1.06) * s, P.Cream, model), Body = side .. "UpperArm", Offset = CFrame.new() })
		table.insert(details, { Part = block(side .. "ForeSleeve", Vector3.new(1.04, 0.7, 1.04) * s, P.Cream, model), Body = side .. "LowerArm", Offset = CFrame.new() })
		table.insert(details, { Part = block(side .. "Trousers", Vector3.new(1.04, 1.22, 1.04) * s, SLATE, model), Body = side .. "UpperLeg", Offset = CFrame.new() })
		table.insert(details, { Part = block(side .. "Shoe", Vector3.new(1.04, 0.3, 1.28) * s, Color3.fromRGB(40, 28, 22), model), Body = side .. "Foot", Offset = CFrame.new(0, 0, -0.12 * s) })
		-- Upgraded: bronze trim on the shoulders.
		local pad = block(side .. "BronzeShoulder", Vector3.new(1.12, 0.18, 1.12) * s, BRONZE, model)
		pad.Material = Enum.Material.Metal
		table.insert(details, { Part = pad, Body = side .. "UpperArm", Offset = CFrame.new(0, 0.4 * s, 0), UpgradeOnly = true })
	end
	-- Neatly combed hair with a side part.
	table.insert(details, { Part = ball("HairCap", Vector3.new(1.5, 0.8, 1.5) * s, HAIR_BARITONE, model), Body = "Head", Offset = CFrame.new(0, 0.44 * s, 0.05 * s) })
	table.insert(details, { Part = block("HairPart", Vector3.new(0.04, 0.06, 1.1) * s, Color3.fromRGB(90, 66, 50), model), Body = "Head", Offset = CFrame.new(-0.3 * s, 0.8 * s, -0.05 * s) })
	-- Thick concert binder held in front.
	local tilt = CFrame.new(0, -0.5 * s, -1.02 * s) * CFrame.Angles(math.rad(-50), 0, 0)
	table.insert(details, { Part = block("Binder", Vector3.new(1.5, 1.15, 0.34) * s, Color3.fromRGB(36, 40, 60), model), Body = "UpperTorso", Offset = tilt })
	table.insert(details, { Part = block("BinderPages", Vector3.new(1.36, 1.02, 0.26) * s, P.Cream, model), Body = "UpperTorso", Offset = tilt * CFrame.new(0.03 * s, 0, -0.06 * s) })
	table.insert(details, { Part = block("BinderSpine", Vector3.new(0.12, 1.17, 0.36) * s, BRONZE, model), Body = "UpperTorso", Offset = tilt * CFrame.new(-0.72 * s, 0, 0) })
end

local function buildCountertenorDetails(model: Model, s: number, details: { Detail })
	-- Royal violet robe with silver trim.
	table.insert(details, { Part = uprightCylinder("RobeSkirt", 2.0 * s, 2.3 * s, VIOLET, model), Body = "LowerTorso", Offset = CFrame.new(0, -1.3 * s, 0) * UPRIGHT })
	table.insert(details, { Part = uprightCylinder("RobeHem", 0.16 * s, 2.45 * s, SILVER, model), Body = "LowerTorso", Offset = CFrame.new(0, -2.22 * s, 0) * UPRIGHT })
	table.insert(details, { Part = block("Robe", Vector3.new(2.06, 1.62, 1.06) * s, VIOLET, model), Body = "UpperTorso", Offset = CFrame.new() })
	for _, sx in { -1, 1 } do
		table.insert(details, { Part = block("Stole", Vector3.new(0.34, 2.2, 0.08) * s, VIOLET_DEEP, model), Body = "UpperTorso", Offset = CFrame.new(sx * 0.5 * s, -0.4 * s, -0.58 * s) })
		table.insert(details, { Part = block("StoleTrim", Vector3.new(0.06, 2.2, 0.09) * s, SILVER, model), Body = "UpperTorso", Offset = CFrame.new(sx * 0.5 * s + sx * 0.19 * s, -0.4 * s, -0.58 * s) })
	end
	table.insert(details, { Part = uprightCylinder("Collar", 0.18 * s, 1.25 * s, SILVER, model), Body = "UpperTorso", Offset = CFrame.new(0, 0.78 * s, 0) * UPRIGHT })
	for _, side in { "Left", "Right" } do
		table.insert(details, { Part = block(side .. "Sleeve", Vector3.new(1.06, 0.82, 1.06) * s, VIOLET, model), Body = side .. "UpperArm", Offset = CFrame.new() })
		table.insert(details, { Part = block(side .. "ForeSleeve", Vector3.new(1.04, 0.66, 1.04) * s, VIOLET, model), Body = side .. "LowerArm", Offset = CFrame.new() })
		local cuff = block(side .. "SilverCuff", Vector3.new(1.1, 0.12, 1.1) * s, SILVER, model)
		cuff.Material = Enum.Material.Metal
		table.insert(details, { Part = cuff, Body = side .. "LowerArm", Offset = CFrame.new(0, -0.28 * s, 0), UpgradeOnly = true })
	end
	-- Soft swept hair.
	table.insert(details, { Part = ball("HairCap", Vector3.new(1.52, 0.95, 1.52) * s, HAIR_COUNTER, model), Body = "Head", Offset = CFrame.new(0, 0.38 * s, 0.06 * s) })
	table.insert(details, { Part = ball("HairSweep", Vector3.new(1.2, 0.4, 0.6) * s, HAIR_COUNTER, model), Body = "Head", Offset = CFrame.new(-0.12 * s, 0.6 * s, -0.42 * s) * CFrame.Angles(0, 0, math.rad(-12)) })
	-- Silver music scroll held upright.
	local scroll = uprightCylinder("Scroll", 1.5 * s, 0.34 * s, SILVER, model)
	scroll.Material = Enum.Material.Metal
	table.insert(details, { Part = scroll, Body = "UpperTorso", Offset = CFrame.new(0.55 * s, -0.55 * s, -0.95 * s) * CFrame.Angles(0, 0, math.rad(90)) })
	table.insert(details, { Part = block("ScrollSheet", Vector3.new(1.1, 0.9, 0.03) * s, P.Cream, model), Body = "UpperTorso", Offset = CFrame.new(-0.1 * s, -0.5 * s, -1.0 * s) * CFrame.Angles(math.rad(-10), 0, 0) })
end

local function buildAccompanistDetails(model: Model, s: number, details: { Detail })
	-- Teal waistcoat over a white shirt, dark trousers.
	table.insert(details, { Part = block("Shirt", Vector3.new(2.04, 1.6, 1.04) * s, P.Cream, model), Body = "UpperTorso", Offset = CFrame.new() })
	table.insert(details, { Part = block("Waistcoat", Vector3.new(2.1, 1.5, 1.1) * s, Color3.fromRGB(32, 110, 124), model), Body = "UpperTorso", Offset = CFrame.new(0, -0.04 * s, 0) })
	table.insert(details, { Part = block("BowTie", Vector3.new(0.42, 0.16, 0.08) * s, BLACK, model), Body = "UpperTorso", Offset = CFrame.new(0, 0.66 * s, -0.58 * s) })
	for _, side in { "Left", "Right" } do
		table.insert(details, { Part = block(side .. "Sleeve", Vector3.new(1.06, 0.82, 1.06) * s, P.Cream, model), Body = side .. "UpperArm", Offset = CFrame.new() })
		table.insert(details, { Part = block(side .. "ForeSleeve", Vector3.new(1.04, 0.7, 1.04) * s, P.Cream, model), Body = side .. "LowerArm", Offset = CFrame.new() })
		table.insert(details, { Part = block(side .. "Trousers", Vector3.new(1.04, 1.22, 1.04) * s, BLACK, model), Body = side .. "UpperLeg", Offset = CFrame.new() })
		table.insert(details, { Part = block(side .. "Shoe", Vector3.new(1.04, 0.3, 1.28) * s, BLACK, model), Body = side .. "Foot", Offset = CFrame.new(0, 0, -0.12 * s) })
	end
	table.insert(details, { Part = ball("HairCap", Vector3.new(1.5, 0.85, 1.5) * s, Color3.fromRGB(30, 24, 22), model), Body = "Head", Offset = CFrame.new(0, 0.42 * s, 0.05 * s) })
end

local function buildPrimaDonnaDetails(model: Model, s: number, details: { Detail })
	-- Dramatic crimson and gold velvet concert gown.
	local skirt = uprightCylinder("GownSkirt", 2.3 * s, 3.0 * s, VELVET, model)
	skirt.Material = Enum.Material.Fabric
	table.insert(details, { Part = skirt, Body = "LowerTorso", Offset = CFrame.new(0, -1.35 * s, 0) * UPRIGHT })
	table.insert(details, { Part = uprightCylinder("GownHem", 0.18 * s, 3.15 * s, P.Gold, model), Body = "LowerTorso", Offset = CFrame.new(0, -2.42 * s, 0) * UPRIGHT })
	table.insert(details, { Part = block("Bodice", Vector3.new(2.06, 1.62, 1.06) * s, VELVET, model), Body = "UpperTorso", Offset = CFrame.new() })
	table.insert(details, { Part = block("GoldSash", Vector3.new(2.1, 0.18, 1.1) * s, P.Gold, model), Body = "UpperTorso", Offset = CFrame.new(0, -0.62 * s, 0) })
	for _, sx in { -1, 1 } do
		table.insert(details, { Part = block("GoldPanel", Vector3.new(0.14, 1.4, 0.06) * s, P.Gold, model), Body = "UpperTorso", Offset = CFrame.new(sx * 0.45 * s, 0.05 * s, -0.56 * s) })
	end
	-- Necklace.
	for i = -2, 2 do
		local gem = ball("Necklace", Vector3.new(0.12, 0.12, 0.08) * s, P.GoldLight, model)
		gem.Material = Enum.Material.Neon
		table.insert(details, { Part = gem, Body = "UpperTorso", Offset = CFrame.new(i * 0.16 * s, (0.62 - math.abs(i) * 0.06) * s, -0.56 * s) })
	end
	for _, side in { "Left", "Right" } do
		table.insert(details, { Part = block(side .. "Glove", Vector3.new(1.04, 0.7, 1.04) * s, P.Cream, model), Body = side .. "LowerArm", Offset = CFrame.new(0, -0.05 * s, 0) })
	end
	-- Updo with a sparkling tiara.
	table.insert(details, { Part = ball("HairCap", Vector3.new(1.52, 0.95, 1.52) * s, HAIR_DIVA, model), Body = "Head", Offset = CFrame.new(0, 0.36 * s, 0.06 * s) })
	table.insert(details, { Part = ball("HairBun", Vector3.new(0.8, 0.7, 0.8) * s, HAIR_DIVA, model), Body = "Head", Offset = CFrame.new(0, 0.78 * s, 0.42 * s) })
	for i = -2, 2 do
		local spike = block("Tiara", Vector3.new(0.1, (0.34 - math.abs(i) * 0.07), 0.08) * s, P.GoldLight, model)
		spike.Material = Enum.Material.Neon
		table.insert(details, { Part = spike, Body = "Head", Offset = CFrame.new(i * 0.2 * s, (0.78 + (2 - math.abs(i)) * 0.04) * s, -0.5 * s) })
	end
	table.insert(details, { Part = block("TiaraBand", Vector3.new(1.0, 0.08, 0.08) * s, P.Gold, model), Body = "Head", Offset = CFrame.new(0, 0.66 * s, -0.52 * s) })
end

type VoiceLook = {
	Name: string,
	Scale: number,
	Width: number,
	Skin: Color3,
	Torso: Color3,
	Arms: Color3,
	Legs: Color3,
	Accent: Color3,
	Resonance: Color3,
	Flash: Color3,
	MouthWidth: number,
	Details: (Model, number, { Detail }) -> (),
}

local VOICES: { [string]: VoiceLook } = {
	soprano = { Name = "Soprano", Scale = 1, Width = 1, Skin = SKIN, Torso = ROSE, Arms = ROSE, Legs = ROSE, Accent = ROSE, Resonance = P.GoldLight, Flash = Color3.fromRGB(255, 190, 200), MouthWidth = 0.26, Details = buildSopranoDetails },
	alto = { Name = "Alto", Scale = 1, Width = 1.02, Skin = SKIN, Torso = EMERALD, Arms = EMERALD, Legs = EMERALD, Accent = EMERALD, Resonance = EMERALD_LIGHT, Flash = Color3.fromRGB(255, 226, 140), MouthWidth = 0.26, Details = buildAltoDetails },
	tenor = { Name = "Tenor", Scale = 1.04, Width = 1.06, Skin = SKIN, Torso = AMBER, Arms = AMBER, Legs = Color3.fromRGB(50, 36, 34), Accent = AMBER, Resonance = AMBER_LIGHT, Flash = AMBER_LIGHT, MouthWidth = 0.28, Details = buildTenorDetails },
	bass = { Name = "Bass", Scale = 1.12, Width = 1.12, Skin = SKIN_BASS, Torso = CHARCOAL, Arms = CHARCOAL, Legs = Color3.fromRGB(26, 26, 32), Accent = INDIGO, Resonance = INDIGO:Lerp(P.Gold, 0.45), Flash = P.GoldLight, MouthWidth = 0.3, Details = buildBassDetails },
	andy = { Name = "Andy", Scale = 1.08, Width = 1.04, Skin = SKIN, Torso = BLACK, Arms = BLACK, Legs = BLACK, Accent = ROSE, Resonance = P.Ice, Flash = P.Ice, MouthWidth = 0.26, Details = buildAndyDetails },
	baritone = { Name = "Baritone", Scale = 1.08, Width = 1.1, Skin = SKIN_BASS, Torso = WINE_DEEP, Arms = P.Cream, Legs = SLATE, Accent = BRONZE, Resonance = BRONZE, Flash = Color3.fromRGB(230, 180, 120), MouthWidth = 0.3, Details = buildBaritoneDetails },
	countertenor = { Name = "Countertenor", Scale = 0.98, Width = 0.96, Skin = SKIN, Torso = VIOLET, Arms = VIOLET, Legs = VIOLET, Accent = SILVER, Resonance = SILVER, Flash = Color3.fromRGB(210, 190, 255), MouthWidth = 0.24, Details = buildCountertenorDetails },
	accompanist = { Name = "Accompanist", Scale = 1, Width = 1, Skin = SKIN, Torso = P.Cream, Arms = P.Cream, Legs = BLACK, Accent = CYAN, Resonance = CYAN, Flash = CYAN, MouthWidth = 0.26, Details = buildAccompanistDetails },
	primadonna = { Name = "PrimaDonna", Scale = 1.02, Width = 1, Skin = SKIN, Torso = VELVET, Arms = VELVET, Legs = VELVET, Accent = P.Gold, Resonance = P.GoldLight, Flash = P.GoldLight, MouthWidth = 0.28, Details = buildPrimaDonnaDetails },
}


--------------------------------------------------------------------------------
-- Public API
--------------------------------------------------------------------------------

-- Creates a singer rig. Options: Ghost = true for the placement preview.
function SingerModels.Create(voice: string, options: { Ghost: boolean? }?): Rig
	local ghost = options ~= nil and options.Ghost == true
	if not VOICES[voice] then
		voice = "soprano"
	end
	local look = VOICES[voice]
	local s = look.Scale
	local spec: BodySpec = { Scale = s, Width = look.Width, Skin = look.Skin, Torso = look.Torso, Arms = look.Arms, Legs = look.Legs }

	local model = Instance.new("Model")
	model.Name = look.Name
	model:SetAttribute("Voice", voice)

	local parts, motors, rest = buildBody(model, spec)
	local root = parts.HumanoidRootPart
	model.PrimaryPart = root
	addHumanoid(model)
	addClothing(model, voice, spec)

	local details: { Detail } = {}
	look.Details(model, s, details)
	local mouth: BasePart = face(details, model, s, spec.Skin, look.MouthWidth)

	-- Concert riser plinth: layered walnut with a brushed brass rim and voice accent trim.
	-- Placed so the feet stand on its top. It stays grounded while the body turns.
	local feetY = PLINTH_HEIGHT -- top of the plinth, above the lawn
	local accent = look.Accent
	local plinthBottom = uprightCylinder("PlinthBase", 0.18, 3.3, WALNUT, model)
	plinthBottom.Material = Enum.Material.Wood
	local brassRim = uprightCylinder("PlinthBrassRim", 0.07, 3.42, BRASS, model)
	brassRim.Material = Enum.Material.Metal
	local plinthTop = uprightCylinder("PlinthTop", 0.16, 3.0, WALNUT_LIGHT, model)
	plinthTop.Material = Enum.Material.Wood
	local accentRing = uprightCylinder("PlinthAccent", 0.05, 2.5, accent, model)
	accentRing.Material = Enum.Material.Fabric
	local plinthTopY = feetY + 0.0
	table.insert(details, { Part = plinthBottom, Body = "ROOT_FIXED", Offset = CFrame.new(0, plinthTopY - 0.33, 0) * UPRIGHT })
	table.insert(details, { Part = brassRim, Body = "ROOT_FIXED", Offset = CFrame.new(0, plinthTopY - 0.21, 0) * UPRIGHT })
	table.insert(details, { Part = plinthTop, Body = "ROOT_FIXED", Offset = CFrame.new(0, plinthTopY - 0.1, 0) * UPRIGHT })
	table.insert(details, { Part = accentRing, Body = "ROOT_FIXED", Offset = CFrame.new(0, plinthTopY - 0.005, 0) * UPRIGHT })

	-- Resonance ring for the tier 1 upgrade, around the plinth.
	local resonance = uprightCylinder("ResonanceRing", 0.06, 4.0, look.Resonance, model)
	resonance.Material = Enum.Material.Neon
	table.insert(details, { Part = resonance, Body = "ROOT_FIXED", Offset = CFrame.new(0, plinthTopY - 0.36, 0) * UPRIGHT, UpgradeOnly = true })

	if voice == "bass" then
		-- Miniature walnut and brass music stand in front of the Bass, on the plinth.
		local standZ = -1.75
		local pole = uprightCylinder("StandPole", 2.3, 0.12, BRASS, model)
		pole.Material = Enum.Material.Metal
		table.insert(details, { Part = pole, Body = "ROOT_FIXED", Offset = CFrame.new(0, plinthTopY + 1.15, standZ) * UPRIGHT })
		for i = 0, 2 do
			local a = i * math.pi * 2 / 3
			local leg = block("StandLeg", Vector3.new(0.08, 0.08, 0.8), BRASS, model)
			leg.Material = Enum.Material.Metal
			table.insert(details, { Part = leg, Body = "ROOT_FIXED", Offset = CFrame.new(math.sin(a) * 0.3, plinthTopY + 0.06, standZ + math.cos(a) * 0.3) * CFrame.Angles(0, a, 0) })
		end
		local deskTilt = CFrame.new(0, plinthTopY + 2.45, standZ) * CFrame.Angles(math.rad(-60), 0, 0)
		local desk = block("StandDesk", Vector3.new(1.9, 1.3, 0.08), WALNUT, model)
		desk.Material = Enum.Material.Wood
		table.insert(details, { Part = desk, Body = "ROOT_FIXED", Offset = deskTilt })
		local lip = block("StandLip", Vector3.new(1.9, 0.08, 0.18), BRASS, model)
		lip.Material = Enum.Material.Metal
		table.insert(details, { Part = lip, Body = "ROOT_FIXED", Offset = deskTilt * CFrame.new(0, -0.66, -0.06) })
		for _, sx in { -1, 1 } do
			table.insert(details, { Part = block("ScorePage", Vector3.new(0.86, 1.18, 0.02), P.Cream, model), Body = "ROOT_FIXED", Offset = deskTilt * CFrame.new(sx * 0.45, 0, -0.05) })
			for line = -2, 2 do
				table.insert(details, { Part = block("ScoreLine", Vector3.new(0.72, 0.025, 0.01), Color3.fromRGB(70, 60, 50), model), Body = "ROOT_FIXED", Offset = deskTilt * CFrame.new(sx * 0.45, line * 0.09 + 0.05, -0.065) })
			end
		end
		-- Bass clef hint: two brass dots beside a small curve block.
		table.insert(details, { Part = ball("ClefDot", Vector3.new(0.08, 0.08, 0.04), Color3.fromRGB(30, 26, 24), model), Body = "ROOT_FIXED", Offset = deskTilt * CFrame.new(-0.72, 0.12, -0.07) })
		table.insert(details, { Part = ball("ClefDot", Vector3.new(0.08, 0.08, 0.04), Color3.fromRGB(30, 26, 24), model), Body = "ROOT_FIXED", Offset = deskTilt * CFrame.new(-0.72, -0.06, -0.07) })
		-- Downbeat: glowing brass trim around the desk.
		for _, edge in { { Vector3.new(1.96, 0.06, 0.1), Vector3.new(0, 0.66, -0.02) }, { Vector3.new(0.06, 1.36, 0.1), Vector3.new(0.95, 0, -0.02) }, { Vector3.new(0.06, 1.36, 0.1), Vector3.new(-0.95, 0, -0.02) } } do
			local trim = block("StandGlowTrim", edge[1], P.GoldLight, model)
			trim.Material = Enum.Material.Neon
			table.insert(details, { Part = trim, Body = "ROOT_FIXED", Offset = deskTilt * CFrame.new(edge[2]), UpgradeOnly = true })
		end
	end

	if voice == "alto" then
		-- Warm golden aura ring around the riser, showing Alto's support range.
		local aura = uprightCylinder("AuraRing", 0.04, 7.2, P.GoldLight, model)
		aura.Material = Enum.Material.Neon
		aura.Transparency = 0.82
		aura.CanQuery = false
		table.insert(details, { Part = aura, Body = "ROOT_FIXED", Offset = CFrame.new(0, 0.03, 0) * UPRIGHT })
		-- Upgraded: gentle aura motes.
		local motes = uprightCylinder("AuraMotes", 0.05, 6.6, EMERALD_LIGHT, model)
		motes.Material = Enum.Material.Neon
		motes.CanQuery = false
		motes.Transparency = 0.7
		table.insert(details, { Part = motes, Body = "ROOT_FIXED", Offset = CFrame.new(0, 0.06, 0) * UPRIGHT, UpgradeOnly = true })
	end

	if voice == "tenor" then
		-- Upgraded: radiant amber and gold resonant crest on the riser.
		for i = 0, 11 do
			local a = i * math.pi / 6
			local crest = block("ResonantCrest", Vector3.new(0.16, 0.5, 0.16), if i % 2 == 0 then AMBER_LIGHT else P.GoldLight, model)
			crest.Material = Enum.Material.Neon
			table.insert(details, { Part = crest, Body = "ROOT_FIXED", Offset = CFrame.new(math.sin(a) * 1.85, plinthTopY - 0.05, math.cos(a) * 1.85) * CFrame.Angles(0, a, 0) * CFrame.Angles(math.rad(-20), 0, 0), UpgradeOnly = true })
		end
	end

	if voice == "andy" then
		-- Brass and crimson podium stand in front of Andy, holding an open score.
		local standZ = -1.8
		local pole = uprightCylinder("PodiumPole", 2.6, 0.16, BRASS, model)
		pole.Material = Enum.Material.Metal
		table.insert(details, { Part = pole, Body = "ROOT_FIXED", Offset = CFrame.new(0, plinthTopY + 1.3, standZ) * UPRIGHT })
		local foot = uprightCylinder("PodiumFoot", 0.1, 1.2, BRASS, model)
		foot.Material = Enum.Material.Metal
		table.insert(details, { Part = foot, Body = "ROOT_FIXED", Offset = CFrame.new(0, plinthTopY + 0.05, standZ) * UPRIGHT })
		local deskTilt = CFrame.new(0, plinthTopY + 2.75, standZ) * CFrame.Angles(math.rad(-55), 0, 0)
		local desk = block("PodiumDesk", Vector3.new(2.0, 1.35, 0.1), ROSE, model)
		desk.Material = Enum.Material.Fabric
		table.insert(details, { Part = desk, Body = "ROOT_FIXED", Offset = deskTilt })
		local trim = block("PodiumTrim", Vector3.new(2.08, 0.08, 0.16), BRASS, model)
		trim.Material = Enum.Material.Metal
		table.insert(details, { Part = trim, Body = "ROOT_FIXED", Offset = deskTilt * CFrame.new(0, -0.68, -0.04) })
		for _, sx in { -1, 1 } do
			table.insert(details, { Part = block("ScorePage", Vector3.new(0.9, 1.2, 0.02), P.Cream, model), Body = "ROOT_FIXED", Offset = deskTilt * CFrame.new(sx * 0.47, 0, -0.06) })
			for line = -2, 2 do
				table.insert(details, { Part = block("ScoreLine", Vector3.new(0.74, 0.025, 0.01), Color3.fromRGB(70, 60, 50), model), Body = "ROOT_FIXED", Offset = deskTilt * CFrame.new(sx * 0.47, line * 0.09 + 0.05, -0.075) })
			end
		end
		-- Upgraded: silver trim glow on the podium.
		local glow = block("PodiumGlow", Vector3.new(2.08, 0.06, 0.1), P.Ice, model)
		glow.Material = Enum.Material.Neon
		table.insert(details, { Part = glow, Body = "ROOT_FIXED", Offset = deskTilt * CFrame.new(0, 0.7, -0.02), UpgradeOnly = true })
	end

	if voice == "accompanist" then
		-- Miniature glossy black and brass upright piano on the riser, in front.
		local pz = -1.9
		local body = block("PianoBody", Vector3.new(2.6, 2.2, 0.9), PIANO_BLACK, model)
		body.Reflectance = 0.25
		table.insert(details, { Part = body, Body = "ROOT_FIXED", Offset = CFrame.new(0, plinthTopY + 1.1, pz) })
		local keys = block("PianoKeys", Vector3.new(2.3, 0.1, 0.5), P.Cream, model)
		table.insert(details, { Part = keys, Body = "ROOT_FIXED", Offset = CFrame.new(0, plinthTopY + 1.55, pz + 0.65) })
		for i = 0, 6 do
			table.insert(details, { Part = block("PianoBlackKey", Vector3.new(0.12, 0.06, 0.28), PIANO_BLACK, model), Body = "ROOT_FIXED", Offset = CFrame.new(-0.9 + i * 0.3, plinthTopY + 1.62, pz + 0.58) })
		end
		local ledge = block("PianoLedge", Vector3.new(2.5, 0.1, 0.62), BRASS, model)
		ledge.Material = Enum.Material.Metal
		table.insert(details, { Part = ledge, Body = "ROOT_FIXED", Offset = CFrame.new(0, plinthTopY + 1.48, pz + 0.66) })
		local music = block("PianoMusic", Vector3.new(1.2, 0.7, 0.04), P.Cream, model)
		table.insert(details, { Part = music, Body = "ROOT_FIXED", Offset = CFrame.new(0, plinthTopY + 2.0, pz + 0.47) * CFrame.Angles(math.rad(-10), 0, 0) })
		for _, sx in { -1, 1 } do
			local candle = uprightCylinder("PianoCandle", 0.4, 0.12, BRASS, model)
			candle.Material = Enum.Material.Metal
			table.insert(details, { Part = candle, Body = "ROOT_FIXED", Offset = CFrame.new(sx * 1.05, plinthTopY + 2.4, pz + 0.3) * UPRIGHT })
		end
		-- Cyan and gold tempo aura ring.
		local tempo = uprightCylinder("TempoAura", 0.04, 6.8, CYAN, model)
		tempo.Material = Enum.Material.Neon
		tempo.Transparency = 0.78
		tempo.CanQuery = false
		table.insert(details, { Part = tempo, Body = "ROOT_FIXED", Offset = CFrame.new(0, 0.03, 0) * UPRIGHT })
		local tempoGold = uprightCylinder("TempoAuraGold", 0.04, 7.3, P.GoldLight, model)
		tempoGold.Material = Enum.Material.Neon
		tempoGold.Transparency = 0.85
		tempoGold.CanQuery = false
		table.insert(details, { Part = tempoGold, Body = "ROOT_FIXED", Offset = CFrame.new(0, 0.02, 0) * UPRIGHT })
	end

	if voice == "primadonna" then
		-- Golden spotlight aura on the riser.
		local spot = uprightCylinder("SpotlightAura", 0.04, 6.4, P.GoldLight, model)
		spot.Material = Enum.Material.Neon
		spot.Transparency = 0.72
		spot.CanQuery = false
		table.insert(details, { Part = spot, Body = "ROOT_FIXED", Offset = CFrame.new(0, 0.03, 0) * UPRIGHT })
		-- Upgraded: sparkles around the gown hem.
		for i = 0, 7 do
			local a = i * math.pi / 4
			local spark = ball("DivaSparkle", Vector3.new(0.22, 0.22, 0.22), P.GoldLight, model)
			spark.Material = Enum.Material.Neon
			table.insert(details, { Part = spark, Body = "ROOT_FIXED", Offset = CFrame.new(math.sin(a) * 2.0, plinthTopY + 0.2, math.cos(a) * 2.0), UpgradeOnly = true })
		end
	end

	if voice == "baritone" then
		-- Upgraded: bronze resonance band around the riser.
		local band = uprightCylinder("BronzeBand", 0.05, 4.6, BRONZE, model)
		band.Material = Enum.Material.Neon
		table.insert(details, { Part = band, Body = "ROOT_FIXED", Offset = CFrame.new(0, 0.04, 0) * UPRIGHT, UpgradeOnly = true })
	end

	-- Warm musical flash ring that pulses when the singer sings.
	local flash = uprightCylinder("SingFlash", 0.05, 2.2, look.Flash, model)
	flash.Material = Enum.Material.Neon
	flash.Transparency = 1
	flash.CanQuery = false

	local emitter = Instance.new("ParticleEmitter")
	emitter.Name = "Resonance"
	emitter.Enabled = false
	emitter.Rate = 4
	emitter.Lifetime = NumberRange.new(1.2, 1.8)
	emitter.Speed = NumberRange.new(0.6, 1.1)
	emitter.EmissionDirection = Enum.NormalId.Top
	emitter.Size = NumberSequence.new(0.18, 0)
	emitter.Transparency = NumberSequence.new(0.2, 1)
	emitter.Color = ColorSequence.new(P.GoldLight :: Color3)
	emitter.LightEmission = 0.8
	emitter.Parent = plinthTop

	-- Record offsets. Body parts: offset from HumanoidRootPart. Details: offset from their body part.
	local rig: Rig = {
		Model = model,
		Root = root,
		Voice = voice,
		Scale = s,
		Yaw = math.rad(-90), -- face along the path (+X) at first; updated toward targets
		SingTime = 0,
		Upgraded = false,
		Ghost = ghost,
		Parts = {},
		Motors = motors,
		BaseC0 = {},
		Offsets = {},
		BaseLook = {},
		UpgradeParts = {},
		Mouth = mouth,
		MouthOffset = CFrame.new(0, -0.3 * s, -0.6 * s),
		MouthSize = mouth.Size,
		Flash = flash,
		Resonance = resonance,
		Emitter = emitter,
	}
	for name, cf in baseC0Of(motors) do
		rig.BaseC0[name] = cf
	end

	local allParts: { BasePart } = {}
	for _, p in parts do
		rig.Offsets[p] = rest[p.Name]
		table.insert(allParts, p)
	end
	for _, d in details do
		if d.Body == "ROOT_FIXED" then
			d.Part:SetAttribute("Fixed", true)
			rig.Offsets[d.Part] = d.Offset
		else
			local bodyRest = rest[d.Body]
			rig.Offsets[d.Part] = d.Offset
			d.Part:SetAttribute("BodyPart", d.Body)
			-- store body rest for later: details offsets are relative to their body part
			local _ = bodyRest
		end
		if d.UpgradeOnly then
			table.insert(rig.UpgradeParts, d.Part)
			d.Part.Transparency = 1
		end
		table.insert(allParts, d.Part)
	end
	table.insert(allParts, flash)
	rig.Offsets[flash] = CFrame.new(0, plinthTopY + 0.05, 0) * UPRIGHT
	flash:SetAttribute("Fixed", true)

	for _, p in allParts do
		p.Anchored = true
		p.CanCollide = false
		p.Massless = true
		rig.BaseLook[p] = { Color = p.Color, Transparency = p.Transparency, Material = p.Material }
		table.insert(rig.Parts, p)
	end

	if ghost then
		humanoidDisplayOff(model)
	end

	return rig
end

function baseC0Of(motors: { [string]: Motor6D }): { [string]: CFrame }
	local out = {}
	for name, m in motors do
		out[name] = m.C0
	end
	return out
end

function humanoidDisplayOff(model: Model)
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			d.CanQuery = false
		end
	end
end

-- Starts a short singing pulse (called when the singer fires).
function SingerModels.Sing(rig: Rig)
	rig.SingTime = SING_LENGTH
end

function SingerModels.SetUpgraded(rig: Rig, upgraded: boolean)
	rig.Upgraded = upgraded
	for _, p in rig.UpgradeParts do
		p.Transparency = if upgraded then 0 else 1
	end
	if rig.Emitter then
		rig.Emitter.Enabled = upgraded and not rig.Ghost
	end
end

-- Tints the whole rig for the placement ghost. Pass nil to restore normal looks.
function SingerModels.SetGhostTint(rig: Rig, tint: Color3?)
	for _, p in rig.Parts do
		local base = rig.BaseLook[p]
		if p == rig.Root or p == rig.Flash then
			continue
		end
		local hiddenUpgrade = table.find(rig.UpgradeParts, p) ~= nil and not rig.Upgraded
		if tint then
			if base.Transparency >= 1 or hiddenUpgrade then
				p.Transparency = 1
			else
				p.Color = base.Color:Lerp(tint, 0.55)
				p.Material = Enum.Material.SmoothPlastic
				p.Transparency = math.max(base.Transparency, 0.45)
			end
		else
			p.Color = base.Color
			p.Material = base.Material
			p.Transparency = if hiddenUpgrade then 1 else base.Transparency
		end
	end
end

local function lerpAngle(a: number, b: number, t: number): number
	local diff = (b - a + math.pi) % (2 * math.pi) - math.pi
	return a + diff * t
end

-- Poses the rig. groundCFrame is at the lawn under the singer (y = lawn top).
-- dt advances animations; faceYaw is the desired facing (nil keeps the current facing).
function SingerModels.Pose(rig: Rig, groundCFrame: CFrame, dt: number, time: number, faceYaw: number?)
	if faceYaw then
		rig.Yaw = lerpAngle(rig.Yaw, faceYaw, math.clamp(dt * 8, 0, 1))
	end
	rig.SingTime = math.max(0, rig.SingTime - dt)
	local sing = if rig.SingTime > 0 then math.sin((1 - rig.SingTime / SING_LENGTH) * math.pi) else 0

	local s = rig.Scale
	-- HumanoidRootPart sits so the feet rest on the plinth top.
	local rootHeight = 3.6 * s + PLINTH_HEIGHT
	local ground = groundCFrame
	local fixedCF = ground -- plinth does not turn
	local bodyCF = ground * CFrame.Angles(0, rig.Yaw, 0)

	local breathe = math.sin(time * 2.1 + (if rig.Voice == "bass" then 1.3 else 0))
	local sway = math.sin(time * 1.05)

	-- Joint animation through Motor6D.C0 offsets (Transform is left for the Animator).
	local motors = rig.Motors
	local base = rig.BaseC0
	motors.Waist.C0 = base.Waist * CFrame.new(0, breathe * 0.025 * s, 0) * CFrame.Angles(math.rad(-2) * sing + breathe * 0.012, sway * 0.035, sway * 0.02)
	local chinLift = if rig.Voice == "countertenor" or rig.Voice == "primadonna" then 24 else 12
	motors.Neck.C0 = base.Neck * CFrame.Angles(math.rad(chinLift) * sing + breathe * 0.015, -sway * 0.05, 0)
	local armLift = if rig.Voice == "bass" then math.rad(8) elseif rig.Voice == "tenor" then math.rad(24) elseif rig.Voice == "primadonna" then math.rad(48) elseif rig.Voice == "accompanist" then math.rad(4) else math.rad(14)
	motors.LeftShoulder.C0 = base.LeftShoulder * CFrame.Angles(armLift * sing, 0, -math.rad(4) - breathe * 0.015)
	if rig.Voice == "andy" then
		-- Andy conducts: the right arm lifts and sweeps the baton decisively.
		motors.LeftShoulder.C0 = base.LeftShoulder * CFrame.Angles(math.rad(6) * sing, 0, -math.rad(4) - breathe * 0.015)
		motors.RightShoulder.C0 = base.RightShoulder * CFrame.Angles(math.rad(55) * sing, math.rad(-25) * sing, math.rad(10) + math.rad(20) * sing)
		motors.RightElbow.C0 = base.RightElbow * CFrame.Angles(math.rad(20) + math.rad(25) * sing, 0, 0)
	else
		motors.RightShoulder.C0 = base.RightShoulder * CFrame.Angles(armLift * sing, 0, math.rad(4) + breathe * 0.015)
	end
	local elbowBend = if rig.Voice == "bass" or rig.Voice == "andy" then math.rad(10) elseif rig.Voice == "primadonna" then math.rad(6) elseif rig.Voice == "accompanist" then math.rad(60) else math.rad(38)
	motors.LeftElbow.C0 = base.LeftElbow * CFrame.Angles(elbowBend + math.rad(8) * sing, 0, 0)
	if rig.Voice ~= "andy" then
		motors.RightElbow.C0 = base.RightElbow * CFrame.Angles(elbowBend + math.rad(8) * sing, 0, 0)
	end

	-- Forward kinematics from the root through the motors.
	local world: { [string]: CFrame } = {}
	world.HumanoidRootPart = bodyCF * CFrame.new(0, rootHeight, 0)
	local order = {
		{ "Root", "HumanoidRootPart", "LowerTorso" },
		{ "Waist", "LowerTorso", "UpperTorso" },
		{ "Neck", "UpperTorso", "Head" },
		{ "LeftShoulder", "UpperTorso", "LeftUpperArm" },
		{ "LeftElbow", "LeftUpperArm", "LeftLowerArm" },
		{ "LeftWrist", "LeftLowerArm", "LeftHand" },
		{ "RightShoulder", "UpperTorso", "RightUpperArm" },
		{ "RightElbow", "RightUpperArm", "RightLowerArm" },
		{ "RightWrist", "RightLowerArm", "RightHand" },
		{ "LeftHip", "LowerTorso", "LeftUpperLeg" },
		{ "LeftKnee", "LeftUpperLeg", "LeftLowerLeg" },
		{ "LeftAnkle", "LeftLowerLeg", "LeftFoot" },
		{ "RightHip", "LowerTorso", "RightUpperLeg" },
		{ "RightKnee", "RightUpperLeg", "RightLowerLeg" },
		{ "RightAnkle", "RightLowerLeg", "RightFoot" },
	}
	for _, j in order do
		local m = motors[j[1]]
		world[j[3]] = world[j[2]] * m.C0 * m.Transform * m.C1:Inverse()
	end

	for _, p in rig.Parts do
		local offset = rig.Offsets[p]
		if p:GetAttribute("Fixed") then
			p.CFrame = fixedCF * offset
		elseif rig.Offsets[p] and p.Parent == rig.Model and isBodyName(p.Name) then
			p.CFrame = world[p.Name] * offset
		else
			local bodyName = p:GetAttribute("BodyPart") :: string?
			if bodyName and world[bodyName] then
				p.CFrame = world[bodyName] * offset
			end
		end
	end
	-- Body parts: offsets stored are rest positions relative to root, but world already
	-- places each body part, so body parts must use identity offset.
	for name, cf in world do
		local p = rig.Model:FindFirstChild(name)
		if p and p:IsA("BasePart") then
			p.CFrame = cf
		end
	end

	-- Mouth opens into an O.
	local mouth = rig.Mouth
	if mouth then
		local headCF = world.Head
		local open = 0.08 + 0.26 * sing
		mouth.Size = Vector3.new(rig.MouthSize.X * (1 - 0.25 * sing), open * s, rig.MouthSize.Z)
		mouth.CFrame = headCF * rig.MouthOffset
	end

	-- Singing flash ring expands and fades.
	local flash = rig.Flash
	if sing > 0.02 and not rig.Ghost then
		local progress = 1 - rig.SingTime / SING_LENGTH
		flash.Size = Vector3.new(0.05, 2.2 + progress * 2.2, 2.2 + progress * 2.2)
		flash.CFrame = fixedCF * rig.Offsets[flash]
		flash.Transparency = 0.35 + progress * 0.6
	else
		flash.Transparency = 1
	end

	-- Gentle shimmer on the upgraded resonance ring.
	local resonance = rig.Resonance
	if resonance and rig.Upgraded and not rig.Ghost then
		resonance.Transparency = 0.25 + 0.2 * math.sin(time * 3)
	end
end


-- Places the rig on the lawn at a position, facing a yaw if given.
function SingerModels.PlaceAt(rig: Rig, position: Vector3, yaw: number?)
	if yaw then
		rig.Yaw = yaw
	end
	SingerModels.Pose(rig, CFrame.new(position), 0, 0, nil)
end

return SingerModels

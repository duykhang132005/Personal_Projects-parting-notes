-- Shared 3D musical-note enemy models.
-- Used by the live server notes, the title splash formation, and the Enemy Dictionary portraits
-- so every enemy note looks the same. Display models keep every part Anchored.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage:WaitForChild("PartingNotes"):WaitForChild("Config"))
local P = Config.Palette

local NoteModels = {}

local function part(props: { [string]: any }, parent: Instance?): Part
	local p = Instance.new("Part")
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

local function weldTo(root: BasePart, piece: BasePart, display: boolean)
	if display then
		piece.Anchored = true
		return
	end
	piece.Anchored = false
	piece.Massless = true
	local weld = Instance.new("WeldConstraint")
	weld.Part0 = root
	weld.Part1 = piece
	weld.Parent = piece
end

-- kind is a Config.Notes key. style is "normal", "jazz", or "folk".
-- Display = true keeps every piece anchored for splash art and ViewportFrames.
function NoteModels.Create(kind: string, style: string?, options: { Display: boolean?, Id: number? }?): (Model, BasePart)
	local def = (Config.Notes :: any)[kind] or Config.Notes.quarter
	style = style or "normal"
	local display = options ~= nil and options.Display == true
	local id = if options and options.Id then options.Id else 0

	local model = Instance.new("Model")
	model.Name = def.Name .. "Note"
	model:SetAttribute("NoteId", id)
	model:SetAttribute("NoteKind", kind)
	model:SetAttribute("NoteStyle", style)

	local s = def.Size
	local color = def.Color
	if style == "folk" then
		color = def.Color:Lerp(P.Folk, 0.55)
	elseif style == "jazz" then
		color = def.Color:Lerp(P.Jazz, 0.45)
	end
	local trait = def.Trait
	local head: BasePart
	if trait == "healer" then
		head = part({ Name = "Head", Size = Vector3.new(s * 0.65, s * 1.5, s * 0.65), Color = color, Material = Enum.Material.SmoothPlastic }, model)
		local bar = part({ Name = "RestBar", Size = Vector3.new(s * 1.1, s * 0.35, s * 0.5), Color = Color3.fromHex("#7bf0b8"), Material = Enum.Material.Neon }, model)
		bar.CFrame = head.CFrame * CFrame.new(0, 0.2, 0) * CFrame.Angles(0, 0, math.rad(28))
		weldTo(head, bar, display)
	elseif trait == "splitter" then
		head = part({ Name = "Head", Size = Vector3.new(s * 1.35, s * 0.95, s * 0.85), Color = color }, model)
		local leftBar = part({ Name = "DivisiL", Size = Vector3.new(0.32, s * 1.7, 0.32), Color = color }, model)
		leftBar.CFrame = head.CFrame * CFrame.new(-s * 0.45, s * 0.8, 0)
		weldTo(head, leftBar, display)
		local rightBar = part({ Name = "DivisiR", Size = Vector3.new(0.32, s * 1.7, 0.32), Color = color }, model)
		rightBar.CFrame = head.CFrame * CFrame.new(s * 0.45, s * 0.8, 0)
		weldTo(head, rightBar, display)
		local beam = part({ Name = "DivisiBeam", Size = Vector3.new(s * 1.1, 0.32, 0.36), Color = Color3.fromHex("#b6a0ff"), Material = Enum.Material.Neon }, model)
		beam.CFrame = head.CFrame * CFrame.new(0, s * 1.6, 0)
		weldTo(head, beam, display)
	elseif trait == "accelerator" then
		head = part({ Name = "Head", Size = Vector3.new(s * 1.3, s * 0.75, s * 1.1), Color = color, Material = Enum.Material.Neon }, model)
		local fin = part({ Name = "CrescendoFin", Size = Vector3.new(s * 1.4, 0.26, 0.45), Color = P.GoldLight, Material = Enum.Material.Neon }, model)
		fin.CFrame = head.CFrame * CFrame.new(0, s * 0.6, 0) * CFrame.Angles(0, 0, math.rad(16))
		weldTo(head, fin, display)
	elseif trait == "boss" then
		head = ball({ Name = "Head", Size = Vector3.new(s * 1.4, s * 1.1, s * 1.25), Color = color, Material = Enum.Material.SmoothPlastic }, model)
		for _, sx in { -1, 1 } do
			local pillar = part({ Name = "BossPillar", Size = Vector3.new(0.55, s * 1.8, 0.55), Color = Color3.fromHex("#4a0a16") }, model)
			pillar.CFrame = head.CFrame * CFrame.new(sx * s * 0.72, s * 0.75, 0)
			weldTo(head, pillar, display)
		end
		local crown = uprightCylinder({ Name = "BossCrown", Height = 0.45, Diameter = s * 1.25, Color = P.GoldLight, Material = Enum.Material.Neon }, model)
		crown.CFrame = head.CFrame * CFrame.new(0, s * 1.45, 0) * CFrame.Angles(0, 0, math.rad(90))
		weldTo(head, crown, display)
	else
		head = ball({ Name = "Head", Size = Vector3.new(s * 1.25, s * 0.8, s), Color = color }, model)
		if style == "folk" then
			head.Material = Enum.Material.Wood
		elseif style == "jazz" or trait == "syncopated" then
			head.Material = Enum.Material.Neon
		end
		head.CFrame = CFrame.Angles(0, math.rad(-20), math.rad(if trait == "syncopated" then 22 else -18))

		local stem = part({ Name = "Stem", Size = Vector3.new(0.16, s * 2.3, 0.16), Color = color }, model)
		stem.CFrame = head.CFrame * CFrame.new(s * 0.55, s * 1.15, 0)
		weldTo(head, stem, display)

		if def.Flag then
			local flag = part({ Name = "Flag", Size = Vector3.new(0.14, s * 0.9, s * 0.55), Color = color }, model)
			flag.CFrame = head.CFrame * CFrame.new(s * 0.55 + 0.05, s * 1.9, s * 0.28) * CFrame.Angles(math.rad(20), 0, 0)
			weldTo(head, flag, display)
			if trait == "syncopated" then
				local flag2 = part({ Name = "Flag2", Size = Vector3.new(0.14, s * 0.7, s * 0.5), Color = P.GoldLight, Material = Enum.Material.Neon }, model)
				flag2.CFrame = head.CFrame * CFrame.new(s * 0.55 + 0.05, s * 1.4, s * 0.26) * CFrame.Angles(math.rad(20), 0, 0)
				weldTo(head, flag2, display)
			end
		end

		if trait == "fermata" then
			local ring = uprightCylinder({ Name = "FermataRing", Height = 0.2, Diameter = s * 1.85, Color = P.GoldLight, Material = Enum.Material.Neon }, model)
			ring.Transparency = 0.85
			ring.CFrame = head.CFrame * CFrame.new(0, s * 1.15, 0) * CFrame.Angles(0, 0, math.rad(90))
			weldTo(head, ring, display)
		end
	end
	model.PrimaryPart = head

	if trait == "stealth" then
		for _, d in model:GetDescendants() do
			if d:IsA("BasePart") then
				d.Transparency = 0.55
			end
		end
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
		local band = uprightCylinder({ Name = "Armor", Height = 0.18, Diameter = s * 1.35, Color = Color3.fromRGB(90, 62, 38), Material = Enum.Material.Wood }, model)
		band.CFrame = head.CFrame * CFrame.Angles(0, 0, math.rad(90))
		weldTo(head, band, display)
	end

	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			d.CanCollide = false
			if display then
				d.Anchored = true
			end
		end
	end
	head.Anchored = true

	return model, head
end

-- Map a Dictionary entry to the note kind and style used to build its portrait.
function NoteModels.ForDictionaryEntry(entry: any): (string, string)
	if entry.Id == "style_jazz" then
		return "quarter", "jazz"
	elseif entry.Id == "style_folk" then
		return "quarter", "folk"
	end
	return entry.Id, "normal"
end

return NoteModels

-- Enemy Dictionary and the Stage 4 Ghost-note callout. Separate script to stay clear of GameClient local limits.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local pnFolder = ReplicatedStorage:WaitForChild("PartingNotes")
local Config = require(pnFolder:WaitForChild("Config"))
local NoteModels = require(pnFolder:WaitForChild("NoteModels"))
local P = Config.Palette
local player = Players.LocalPlayer
local camera = workspace.CurrentCamera
workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(function()
	camera = workspace.CurrentCamera
end)
local remotes = ReplicatedStorage:WaitForChild("Remotes")
local gui = player:WaitForChild("PlayerGui"):WaitForChild("PartingNotesHud") :: ScreenGui

local function mk(class: string, props: { [string]: any }, parent: Instance?): any
	local o = Instance.new(class)
	o.BorderSizePixel = 0
	if o:IsA("TextLabel") or o:IsA("TextButton") then
		o.Font = Enum.Font.GothamBold
		o.TextColor3 = P.Cream
		o.TextSize = 16
	end
	if o:IsA("TextLabel") then
		o.BackgroundTransparency = 1
	end
	for k, v in props do
		(o :: any)[k] = v
	end
	o.Parent = parent
	return o
end
local function frame(props, parent)
	return mk("Frame", props, parent)
end
local function label(props, parent)
	return mk("TextLabel", props, parent)
end
local function button(props, parent)
	return mk("TextButton", props, parent)
end
local function corner(parent: Instance, radius: number)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, radius)
	c.Parent = parent
end
local function stroke(parent: Instance, color: Color3, thickness: number)
	local st = Instance.new("UIStroke")
	st.Color = color
	st.Thickness = thickness
	st.Parent = parent
end

-- GameClient builds the HUD over several frames, so wait for each element by searching descendants.

--------------------------------------------------------------------------------
-- Dictionary opener: the 4th Home screen mode card (GameClient names it HomeDictionary).
-- The Guide moved into the Home header slot where this Dictionary button used to sit.
-- The 3D Home Hub dictionary station fires this BindableEvent.
local openDictionary = Instance.new("BindableEvent")
openDictionary.Name = "OpenDictionary"
openDictionary.Parent = gui

-- Dictionary modal
--------------------------------------------------------------------------------
local overlay = frame({
	Name = "DictionaryOverlay",
	Size = UDim2.fromScale(1, 1),
	BackgroundColor3 = Color3.fromRGB(8, 4, 6),
	BackgroundTransparency = 0.3,
	Visible = false,
	Active = true,
	ZIndex = 60,
}, gui)
button({
	Name = "ModalBlocker",
	Size = UDim2.fromScale(1, 1),
	BackgroundTransparency = 1,
	Text = "",
	AutoButtonColor = false,
	Active = true,
	Modal = true,
	ZIndex = 60,
}, overlay)
local card = frame({
	Name = "DictionaryCard",
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.fromOffset(640, 520),
	BackgroundColor3 = Color3.fromRGB(38, 26, 18),
	Active = true,
	ZIndex = 61,
}, overlay)
corner(card, 14)
stroke(card, P.GoldMuted, 2)
local cardScale = Instance.new("UIScale")
cardScale.Parent = card
local function layoutCard()
	if camera then
		local vp = camera.ViewportSize
		cardScale.Scale = math.min(1, (vp.X - 24) / 640, (vp.Y - 24) / 520)
	end
end
layoutCard()
if camera then
	camera:GetPropertyChangedSignal("ViewportSize"):Connect(layoutCard)
end
label({
	Name = "DictionaryTitle",
	Position = UDim2.fromOffset(24, 14),
	Size = UDim2.new(1, -90, 0, 40),
	Text = "Enemy Dictionary",
	TextXAlignment = Enum.TextXAlignment.Left,
	Font = Enum.Font.GothamBold,
	TextSize = 30,
	TextColor3 = P.GoldLight,
	ZIndex = 62,
}, card)
local close = button({
	Name = "DictionaryClose",
	AnchorPoint = Vector2.new(1, 0),
	Position = UDim2.new(1, -14, 0, 14),
	Size = UDim2.fromOffset(40, 36),
	BackgroundColor3 = P.Crimson,
	Text = "X",
	TextSize = 18,
	ZIndex = 62,
}, card)
corner(close, 8)
label({
	Position = UDim2.fromOffset(24, 54),
	Size = UDim2.new(1, -48, 0, 24),
	Text = "Every note the choir faces, with its trait and how to counter it.",
	TextXAlignment = Enum.TextXAlignment.Left,
	TextSize = 15,
	TextColor3 = P.CreamSoft or P.Cream,
	ZIndex = 62,
}, card)
local scroll = mk("ScrollingFrame", {
	Name = "DictionaryScroll",
	Position = UDim2.fromOffset(16, 86),
	Size = UDim2.new(1, -32, 1, -102),
	BackgroundTransparency = 1,
	BorderSizePixel = 0,
	ScrollBarThickness = 8,
	ScrollBarImageColor3 = P.GoldMuted,
	AutomaticCanvasSize = Enum.AutomaticSize.Y,
	CanvasSize = UDim2.new(),
	ScrollingDirection = Enum.ScrollingDirection.Y,
	ZIndex = 62,
}, card)
local list = Instance.new("UIListLayout")
list.Padding = UDim.new(0, 10)
list.SortOrder = Enum.SortOrder.LayoutOrder
list.Parent = scroll

local studsPerPixel = Config.Tile / 64
local function entryStats(entry: any): string
	if entry.Kind == "style" then
		return "Note style"
	end
	local def = (Config.Notes :: any)[entry.Id]
	if not def then
		return ""
	end
	local speed = math.floor(def.Speed / studsPerPixel + 0.5)
	return "HP " .. tostring(def.Hp) .. "   Speed " .. tostring(speed) .. "   Gold " .. tostring(def.Gold)
end
local function entryName(entry: any): string
	if entry.Name then
		return entry.Name
	end
	local def = (Config.Notes :: any)[entry.Id]
	return if def then def.Name else entry.Id
end
local function entryColor(entry: any): Color3
	if entry.Color then
		return entry.Color
	end
	local def = (Config.Notes :: any)[entry.Id]
	return if def then def.Color else P.GoldLight
end

for i, entry in Config.EnemyDictionary do
	local row = frame({
		Name = "DictEntry_" .. entry.Id,
		Size = UDim2.new(1, -14, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundColor3 = Color3.fromRGB(58, 40, 28),
		LayoutOrder = i,
		ZIndex = 63,
	}, scroll)
	corner(row, 10)
	stroke(row, if entry.Id == "ghost" then P.GoldLight else P.PanelEdge, if entry.Id == "ghost" then 2 else 1)
	local pad = Instance.new("UIPadding")
	pad.PaddingTop = UDim.new(0, 10)
	pad.PaddingBottom = UDim.new(0, 10)
	pad.PaddingLeft = UDim.new(0, 12)
	pad.PaddingRight = UDim.new(0, 12)
	pad.Parent = row
	local rowMin = Instance.new("UISizeConstraint")
	rowMin.MinSize = Vector2.new(0, 96)
	rowMin.Parent = row
	local portrait = Instance.new("ViewportFrame")
	portrait.Name = "EnemyPortrait"
	portrait.Position = UDim2.fromOffset(0, 0)
	portrait.Size = UDim2.fromOffset(76, 76)
	portrait.BackgroundColor3 = Color3.fromRGB(36, 24, 18)
	portrait.BorderSizePixel = 0
	portrait.Ambient = Color3.fromRGB(190, 170, 145)
	portrait.LightColor = Color3.fromRGB(255, 226, 180)
	portrait.LightDirection = Vector3.new(-0.6, -1, -0.8)
	portrait.ZIndex = 64
	portrait.Parent = row
	corner(portrait, 8)
	stroke(portrait, P.GoldMuted, 1)
	local kind, style = NoteModels.ForDictionaryEntry(entry)
	local world = Instance.new("WorldModel")
	world.Name = "EnemyWorld"
	world.Parent = portrait
	local model = NoteModels.Create(kind, style, { Display = true })
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			d.Anchored = true
			d.CanCollide = false
		end
	end
	model.Parent = world
	local cam = Instance.new("Camera")
	cam.FieldOfView = 32
	cam.Parent = portrait
	portrait.CurrentCamera = cam
	local cf, size = model:GetBoundingBox()
	local center = cf.Position
	local radius = math.max(size.X, size.Y, size.Z)
	local dist = radius * 1.55 + 1.2
	cam.CFrame = CFrame.lookAt(center + Vector3.new(radius * 0.35, radius * 0.25, -dist), center)

	local body = frame({
		Name = "EntryBody",
		Position = UDim2.fromOffset(86, 0),
		Size = UDim2.new(1, -86, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		ZIndex = 64,
	}, row)
	local rowList = Instance.new("UIListLayout")
	rowList.Padding = UDim.new(0, 4)
	rowList.SortOrder = Enum.SortOrder.LayoutOrder
	rowList.Parent = body
	local head = frame({
		Size = UDim2.new(1, 0, 0, 30),
		BackgroundTransparency = 1,
		LayoutOrder = 1,
		ZIndex = 64,
	}, body)
	local swatch = frame({
		Name = "Swatch",
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, 0, 0.5, 0),
		Size = UDim2.fromOffset(24, 24),
		BackgroundColor3 = entryColor(entry),
		ZIndex = 64,
	}, head)
	corner(swatch, 12)
	stroke(swatch, P.GoldMuted, 1)
	label({
		Name = "EntryName",
		Position = UDim2.fromOffset(34, 0),
		Size = UDim2.new(0.45, -34, 1, 0),
		Text = entryName(entry),
		TextXAlignment = Enum.TextXAlignment.Left,
		Font = Enum.Font.GothamBold,
		TextSize = 22,
		TextColor3 = P.GoldLight,
		ZIndex = 64,
	}, head)
	label({
		Name = "EntryStats",
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.fromScale(1, 0),
		Size = UDim2.new(0.55, 0, 1, 0),
		Text = entryStats(entry),
		TextXAlignment = Enum.TextXAlignment.Right,
		TextSize = 15,
		TextColor3 = P.Cream,
		ZIndex = 64,
	}, head)
	label({
		Name = "EntryTrait",
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		Text = "Trait: " .. entry.Trait,
		TextWrapped = true,
		TextXAlignment = Enum.TextXAlignment.Left,
		Font = Enum.Font.Gotham,
		TextSize = 15,
		TextColor3 = P.Cream,
		LayoutOrder = 2,
		ZIndex = 64,
	}, body)
	label({
		Name = "EntryWeakness",
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		Text = "Weakness / Counter: " .. entry.Weakness,
		TextWrapped = true,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextSize = 15,
		TextColor3 = P.GoldLight,
		LayoutOrder = 3,
		ZIndex = 64,
	}, body)
end

local function setOpen(open: boolean)
	overlay.Visible = open
	gui:SetAttribute("DictionaryOpen", open)
end
openDictionary.Event:Connect(function()
	if gui:GetAttribute("TutorialComplete") == false then
		return
	end
	setOpen(true)
end)
close.Activated:Connect(function()
	setOpen(false)
end)

--------------------------------------------------------------------------------
-- Stage 4 Ghost-note callout (non-blocking: only the small close button takes clicks)
--------------------------------------------------------------------------------
local callout = frame({
	Name = "GhostCallout",
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.new(0.5, -130, 0, 124),
	Size = UDim2.fromOffset(460, 0),
	AutomaticSize = Enum.AutomaticSize.Y,
	BackgroundColor3 = Color3.fromRGB(28, 46, 84),
	BackgroundTransparency = 0.06,
	Visible = false,
	Active = false,
	ZIndex = 40,
}, gui)
corner(callout, 12)
stroke(callout, P.GoldLight, 2)
local calloutScale = Instance.new("UIScale")
calloutScale.Parent = callout
local function layoutCallout()
	if camera then
		calloutScale.Scale = math.min(1, (camera.ViewportSize.X - 24) / 460)
	end
end
layoutCallout()
if camera then
	camera:GetPropertyChangedSignal("ViewportSize"):Connect(layoutCallout)
end
local cpad = Instance.new("UIPadding")
cpad.PaddingTop = UDim.new(0, 10)
cpad.PaddingBottom = UDim.new(0, 12)
cpad.PaddingLeft = UDim.new(0, 14)
cpad.PaddingRight = UDim.new(0, 44)
cpad.Parent = callout
local clist = Instance.new("UIListLayout")
clist.Padding = UDim.new(0, 4)
clist.SortOrder = Enum.SortOrder.LayoutOrder
clist.Parent = callout
label({
	Name = "GhostCalloutTitle",
	Size = UDim2.new(1, 0, 0, 26),
	Text = "Ghost Notes Ahead",
	TextXAlignment = Enum.TextXAlignment.Left,
	Font = Enum.Font.GothamBold,
	TextSize = 22,
	TextColor3 = P.GoldLight,
	LayoutOrder = 1,
	ZIndex = 41,
}, callout)
label({
	Name = "GhostCalloutText",
	Size = UDim2.new(1, 0, 0, 0),
	AutomaticSize = Enum.AutomaticSize.Y,
	Text = Config.GHOST_TUTORIAL_TEXT,
	TextWrapped = true,
	TextXAlignment = Enum.TextXAlignment.Left,
	Font = Enum.Font.Gotham,
	TextSize = 15,
	TextColor3 = P.Cream,
	LayoutOrder = 2,
	ZIndex = 41,
}, callout)
local calloutClose = button({
	Name = "GhostCalloutClose",
	AnchorPoint = Vector2.new(1, 0),
	Position = UDim2.new(1, 36, 0, -2),
	Size = UDim2.fromOffset(30, 30),
	BackgroundColor3 = P.Crimson,
	Text = "X",
	TextSize = 16,
	ZIndex = 42,
}, callout)
corner(calloutClose, 8)

local ghostShown = false
local ghostDismissed = false
local function hideCallout()
	callout.Visible = false
end
calloutClose.Activated:Connect(function()
	ghostDismissed = true
	hideCallout()
end)

remotes:WaitForChild("StateUpdate").OnClientEvent:Connect(function(s)
	if type(s) ~= "table" then
		return
	end
	local inTutorial = (s.Campaign or "playtest") == "playtest"
	local onStage4 = inTutorial and s.StageIndex == 4
	if onStage4 and not ghostShown and not ghostDismissed then
		ghostShown = true
		callout.Visible = false -- Superseded by Choir Andy dialogue in TutorialGuide.client.luau
		task.delay(18, hideCallout)
	elseif not onStage4 and callout.Visible then
		hideCallout()
	end
	if overlay.Visible then
		local home = gui:FindFirstChild("HomeScreen", true)
		if home and home:IsA("GuiObject") and not home.Visible then
			setOpen(false)
		end
	end
end)

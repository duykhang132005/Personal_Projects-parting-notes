-- Parting Notes (Roblox, Checkpoint 2): client.
-- Scripted angled top-down camera, a BTD6-style ScreenGui built in code (top stat bar,
-- right shop column with all 5 singers, singer panel with both upgrade paths, bottom-right
-- round button, Victory/Defeat card), the Tutorial Coach Card, the 5-stage Stage Select,
-- the Choir Andy unlock celebration, placement preview, and the background music hook.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")
local SoundService = game:GetService("SoundService")
local Workspace = game:GetService("Workspace")

local player = Players.LocalPlayer

-- Screen flow: "loading", then "splash", then "home", then "play".
local front: { [string]: any } = { Mode = "loading" }

--------------------------------------------------------------------------------
-- Concert-hall loading screen
--------------------------------------------------------------------------------

local loadingGui = Instance.new("ScreenGui")
loadingGui.Name = "PartingNotesLoading"
loadingGui.ResetOnSpawn = false
loadingGui.IgnoreGuiInset = true
loadingGui.DisplayOrder = 50
loadingGui.Parent = player:WaitForChild("PlayerGui")

local CURTAIN = Color3.fromRGB(122, 18, 38)
local CURTAIN_DARK = Color3.fromRGB(84, 12, 26)
local GOLD = Color3.fromRGB(222, 180, 80)

local function curtainHalf(anchorX: number): Frame
	local half = Instance.new("Frame")
	half.BorderSizePixel = 0
	half.AnchorPoint = Vector2.new(anchorX, 0)
	half.Position = UDim2.fromScale(anchorX, 0)
	half.Size = UDim2.fromScale(0.5, 1)
	half.BackgroundColor3 = CURTAIN
	half.ClipsDescendants = true
	half.Parent = loadingGui
	local grad = Instance.new("UIGradient")
	grad.Color = ColorSequence.new(CURTAIN_DARK, CURTAIN)
	grad.Rotation = if anchorX == 0 then 0 else 180
	grad.Parent = half
	-- Curtain folds.
	for i = 0, 7 do
		local fold = Instance.new("Frame")
		fold.BorderSizePixel = 0
		fold.Position = UDim2.fromScale(i / 8, 0)
		fold.Size = UDim2.fromScale(1 / 16, 1)
		fold.BackgroundColor3 = CURTAIN_DARK
		fold.BackgroundTransparency = 0.55
		fold.Parent = half
	end
	local trim = Instance.new("Frame")
	trim.BorderSizePixel = 0
	trim.AnchorPoint = Vector2.new(1 - anchorX, 0)
	trim.Position = UDim2.fromScale(1 - anchorX, 0)
	trim.Size = UDim2.new(0, 6, 1, 0)
	trim.BackgroundColor3 = GOLD
	trim.Parent = half
	return half
end

local curtainLeft = curtainHalf(0)
local curtainRight = curtainHalf(1)

local loadingContent = Instance.new("Frame")
loadingContent.BackgroundTransparency = 1
loadingContent.Size = UDim2.fromScale(1, 1)
loadingContent.Parent = loadingGui

local function loadingLabel(props: { [string]: any }): TextLabel
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Font = Enum.Font.GothamBold
	l.TextColor3 = Color3.fromRGB(250, 240, 215)
	for k, v in props do
		(l :: any)[k] = v
	end
	l.Parent = loadingContent
	return l
end

loadingLabel({
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.3),
	Size = UDim2.fromOffset(120, 70),
	Text = "𝄞",
	Font = Enum.Font.Bodoni,
	TextSize = 64,
	TextColor3 = GOLD,
})
loadingLabel({
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.42),
	Size = UDim2.fromOffset(520, 80),
	Text = "Parting Notes",
	Font = Enum.Font.Bodoni,
	TextSize = 68,
	TextColor3 = GOLD,
})
local loadingStatus = loadingLabel({
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.56),
	Size = UDim2.fromOffset(520, 28),
	Text = "Tuning the choir...",
	TextSize = 20,
})
local barBack = Instance.new("Frame")
barBack.AnchorPoint = Vector2.new(0.5, 0.5)
barBack.Position = UDim2.fromScale(0.5, 0.62)
barBack.Size = UDim2.fromOffset(420, 14)
barBack.BackgroundColor3 = Color3.fromRGB(40, 10, 16)
barBack.BorderSizePixel = 0
barBack.Parent = loadingContent
local barCorner = Instance.new("UICorner")
barCorner.CornerRadius = UDim.new(1, 0)
barCorner.Parent = barBack
local barStroke = Instance.new("UIStroke")
barStroke.Color = GOLD
barStroke.Thickness = 2
barStroke.Parent = barBack
local barFill = Instance.new("Frame")
barFill.Size = UDim2.fromScale(0.05, 1)
barFill.BackgroundColor3 = GOLD
barFill.BorderSizePixel = 0
barFill.Parent = barBack
local fillCorner = Instance.new("UICorner")
fillCorner.CornerRadius = UDim.new(1, 0)
fillCorner.Parent = barFill
local loadingTip = loadingLabel({
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.72),
	Size = UDim2.fromOffset(620, 50),
	Text = "",
	TextWrapped = true,
	Font = Enum.Font.Gotham,
	TextSize = 17,
})
local skipButton = Instance.new("TextButton")
skipButton.AnchorPoint = Vector2.new(1, 1)
skipButton.Position = UDim2.new(1, -24, 1, -24)
skipButton.Size = UDim2.fromOffset(90, 34)
skipButton.BackgroundColor3 = Color3.fromRGB(60, 12, 22)
skipButton.TextColor3 = GOLD
skipButton.Font = Enum.Font.GothamBold
skipButton.TextSize = 15
skipButton.Text = "Skip"
skipButton.Visible = false
skipButton.Parent = loadingContent
local skipCorner = Instance.new("UICorner")
skipCorner.CornerRadius = UDim.new(0, 8)
skipCorner.Parent = skipButton

local LOADING_TIPS = {
	"Alto earns bonus gold on every defeat and boosts nearby singers.",
	"Jazz notes cap each hit at 10 damage, so fast trills and splashes shine.",
	"Folk notes shrug off hits under 20 damage. Bring heavy hitters.",
	"Crosspaths go up to 3/2 or 2/3, never 3/3.",
	"Every cleared wave awards bonus gold and Audition Tickets.",
	"Hold Shift or tap ? to read full upgrade details.",
}
local loadingStart = os.clock()
local loadingDone = false
local loadingSkipped = false
skipButton.Activated:Connect(function()
	loadingSkipped = true
end)

local TweenService = game:GetService("TweenService")

local function openCurtains(duration: number)
	local info = TweenInfo.new(duration, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut)
	TweenService:Create(curtainLeft, info, { Position = UDim2.fromScale(-0.5, 0) }):Play()
	TweenService:Create(curtainRight, info, { Position = UDim2.fromScale(1.5, 0) }):Play()
	for _, d in loadingContent:GetChildren() do
		if d:IsA("TextLabel") then
			TweenService:Create(d, TweenInfo.new(duration * 0.6), { TextTransparency = 1 }):Play()
		end
	end
	TweenService:Create(barBack, TweenInfo.new(duration * 0.6), { BackgroundTransparency = 1 }):Play()
	TweenService:Create(barFill, TweenInfo.new(duration * 0.6), { BackgroundTransparency = 1 }):Play()
end

local function closeCurtains(duration: number)
	loadingContent.Visible = false
	local info = TweenInfo.new(duration, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut)
	TweenService:Create(curtainLeft, info, { Position = UDim2.fromScale(0, 0) }):Play()
	TweenService:Create(curtainRight, info, { Position = UDim2.fromScale(1, 0) }):Play()
end

-- Short curtain close and open for stage switches.
local function stageCurtain()
	if not loadingDone then
		return
	end
	closeCurtains(0.2)
	task.delay(0.25, function()
		openCurtains(0.25)
	end)
end
local pnFolder = ReplicatedStorage:WaitForChild("PartingNotes")
local Config = require(pnFolder:WaitForChild("Config"))
local Levels = require(pnFolder:WaitForChild("Levels"))
local Rules = require(pnFolder:WaitForChild("Rules"))
local SingerModels = require(pnFolder:WaitForChild("SingerModels"))
local Gacha = require(pnFolder:WaitForChild("Gacha"))
local remotes = ReplicatedStorage:WaitForChild("Remotes")
local P = Config.Palette

local function remote(name: string): RemoteEvent
	return remotes:WaitForChild(name) :: RemoteEvent
end

--------------------------------------------------------------------------------
-- Character and camera
--------------------------------------------------------------------------------

local function hideCharacter(character: Model)
	for _, d in character:GetDescendants() do
		if d:IsA("BasePart") then
			d.Transparency = 1
			d.CanCollide = false
		elseif d:IsA("Decal") then
			d.Transparency = 1
		end
	end
	local root = character:FindFirstChild("HumanoidRootPart")
	if root and root:IsA("BasePart") then
		root.CFrame = CFrame.new(0, -80, 0)
		root.Anchored = true
	end
end

if player.Character then
	hideCharacter(player.Character)
end
player.CharacterAdded:Connect(hideCharacter)

local camera = Workspace.CurrentCamera
Workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(function()
	camera = Workspace.CurrentCamera
end)

local BOARD_CENTER = Vector3.new(1.5, 0, 0) -- shifted right a little to include the exit architecture
local CAM_PITCH = math.rad(58)
local CAM_FOV = 40

-- Picks a camera distance that fits the whole board (plus margins) in the view, on any aspect.
local function fitCamera()
	if not camera then
		return
	end
	camera.CameraType = Enum.CameraType.Scriptable
	camera.FieldOfView = CAM_FOV
	local vp = camera.ViewportSize
	local aspect = if vp.Y > 0 then vp.X / vp.Y else 16 / 9
	local minX, maxX, minZ, maxZ = Config.Bounds()
	local halfW = (maxX - minX) / 2 + 7
	local halfD = (maxZ - minZ) / 2 + 3

	local vHalf = math.rad(CAM_FOV / 2)
	local hHalf = math.atan(math.tan(vHalf) * aspect)
	local distForWidth = halfW / math.tan(hHalf)
	local distForDepth = (halfD * math.sin(CAM_PITCH) + 4) / math.tan(vHalf)
	local dist = math.max(distForWidth, distForDepth) * 1.04

	-- Leave room for the right shop column by aiming a bit to the right of the board.
	local shift = halfW * 0.2
	local target = BOARD_CENTER + Vector3.new(shift, 0, 0)
	local offset = Vector3.new(0, math.sin(CAM_PITCH), math.cos(CAM_PITCH)) * dist
	camera.CFrame = CFrame.lookAt(target + offset, target)
end

--------------------------------------------------------------------------------
-- HUD helpers
--------------------------------------------------------------------------------

local auditionsOverlay: Frame
local refreshAuditions: () -> ()
local refreshWaveBanner: () -> ()

local gui = Instance.new("ScreenGui")
gui.Name = "PartingNotesHud"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = false
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = player:WaitForChild("PlayerGui")

local function corner(parent: Instance, radius: number)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, radius)
	c.Parent = parent
end

local function stroke(parent: Instance, color: Color3, thickness: number): UIStroke
	local s = Instance.new("UIStroke")
	s.Color = color
	s.Thickness = thickness
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.Parent = parent
	return s
end

local function frame(props: { [string]: any }, parent: Instance?): Frame
	local f = Instance.new("Frame")
	f.BorderSizePixel = 0
	for k, v in props do
		(f :: any)[k] = v
	end
	f.Parent = parent
	return f
end

local function label(props: { [string]: any }, parent: Instance?): TextLabel
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.BorderSizePixel = 0
	l.Font = Enum.Font.GothamBold
	l.TextColor3 = P.Cream
	l.TextSize = 18
	for k, v in props do
		(l :: any)[k] = v
	end
	l.Parent = parent
	return l
end

local function button(props: { [string]: any }, parent: Instance?): TextButton
	local b = Instance.new("TextButton")
	b.BorderSizePixel = 0
	b.AutoButtonColor = true
	b.Font = Enum.Font.GothamBold
	b.TextColor3 = P.Cream
	b.TextSize = 16
	for k, v in props do
		(b :: any)[k] = v
	end
	b.Parent = parent
	return b
end

local INK_PANEL = Color3.fromRGB(38, 26, 18)
local CARD_BROWN = Color3.fromRGB(58, 40, 28)

--------------------------------------------------------------------------------
-- Top stat bar
--------------------------------------------------------------------------------

local topBar = frame({
	Name = "TopBar",
	Size = UDim2.new(1, 0, 0, 54),
	BackgroundColor3 = INK_PANEL,
	BackgroundTransparency = 0.08,
}, gui)
stroke(topBar, P.GoldMuted, 1)

local function pill(name: string, x: number, width: number, color: Color3): TextLabel
	local holder = frame({
		Name = name,
		Position = UDim2.fromOffset(x, 9),
		Size = UDim2.fromOffset(width, 36),
		BackgroundColor3 = Color3.fromRGB(22, 15, 10),
	}, topBar)
	corner(holder, 18)
	stroke(holder, P.PanelEdge, 1)
	return label({
		Size = UDim2.fromScale(1, 1),
		TextColor3 = color,
		TextSize = 18,
	}, holder)
end

local livesLabel = pill("Lives", 12, 112, Color3.fromRGB(255, 150, 140))
local goldLabel = pill("Gold", 132, 112, P.GoldLight)
local waveLabel = pill("Wave", 252, 112, P.Cream)

local function topButton(name: string, rightOffset: number, width: number, text: string): TextButton
	local b = button({
		Name = name,
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -rightOffset, 0, 9),
		Size = UDim2.fromOffset(width, 36),
		BackgroundColor3 = P.Wood,
		Text = text,
	}, topBar)
	corner(b, 8)
	stroke(b, P.GoldMuted, 1)
	return b
end

local muteButton = topButton("Mute", 12, 76, "Mute")
local restartButton = topButton("Restart", 96, 86, "Restart")
local stagesButton = topButton("Stages", 190, 86, "Stages")

local stageLabel = label({
	Name = "Stage",
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.new(0.5, 40, 0, 0),
	Size = UDim2.new(0, 260, 1, 0),
	Text = "Lawn Approach",
	Font = Enum.Font.Bodoni,
	TextSize = 26,
	TextColor3 = P.GoldLight,
}, topBar)

--------------------------------------------------------------------------------
-- Right column: shop or singer panel
--------------------------------------------------------------------------------

local COLUMN_W = 196

local column = frame({
	Name = "RightColumn",
	AnchorPoint = Vector2.new(1, 0),
	Position = UDim2.new(1, 0, 0, 54),
	Size = UDim2.new(0, COLUMN_W, 1, -54),
	BackgroundColor3 = INK_PANEL,
	BackgroundTransparency = 0.08,
}, gui)
stroke(column, P.GoldMuted, 1)

local shop = frame({
	Name = "Shop",
	Size = UDim2.fromScale(1, 1),
	BackgroundTransparency = 1,
}, column)

label({
	Position = UDim2.fromOffset(0, 6),
	Size = UDim2.new(1, 0, 0, 24),
	Text = "Choir",
	Font = Enum.Font.Bodoni,
	TextSize = 24,
	TextColor3 = P.GoldLight,
}, shop)

local CARD_H = 70
local CARD_GAP = 6
local shopCards: { TextButton } = {}
local shopCost: { TextLabel } = {}
local shopName: { TextLabel } = {}
local shopSwatch: { Frame } = {}
local slotVoice: { string } = { "soprano", "alto", "tenor", "bass", "andy" }

local function shopCard(voice: string, index: number)
	local def = Config.Singers[voice]
	local card = button({
		Name = def.Name .. "Card",
		Position = UDim2.fromOffset(12, 36 + (index - 1) * (CARD_H + CARD_GAP)),
		Size = UDim2.new(1, -24, 0, CARD_H),
		BackgroundColor3 = CARD_BROWN,
		Text = "",
	}, shop)
	corner(card, 10)
	stroke(card, P.PanelEdge, 1.5)

	local swatch = frame({
		Position = UDim2.fromOffset(10, 12),
		Size = UDim2.fromOffset(36, 46),
		BackgroundColor3 = def.Color,
	}, card)
	corner(swatch, 8)
	stroke(swatch, P.Cream, 1.5)
	shopSwatch[index] = swatch

	shopName[index] = label({
		Position = UDim2.fromOffset(54, 8),
		Size = UDim2.new(1, -60, 0, 24),
		Text = def.Name,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextSize = 18,
	}, card)
	shopCost[index] = label({
		Position = UDim2.fromOffset(54, 32),
		Size = UDim2.new(1, -60, 0, 20),
		Text = "$" .. def.Cost,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextSize = 15,
		TextColor3 = P.GoldLight,
	}, card)
	local key = label({
		AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.new(1, -6, 1, -4),
		Size = UDim2.fromOffset(20, 18),
		BackgroundTransparency = 0,
		BackgroundColor3 = P.Parchment,
		Text = tostring(index),
		TextSize = 13,
		TextColor3 = P.Ink,
	}, card)
	corner(key, 4)
	shopCards[index] = card
end

for i, voice in slotVoice do
	shopCard(voice, i)
end

label({
	AnchorPoint = Vector2.new(0, 1),
	Position = UDim2.new(0, 10, 1, -6),
	Size = UDim2.new(1, -20, 0, 44),
	Text = "Pick a singer, then tap the floor. Right-click or Esc cancels.",
	TextWrapped = true,
	Font = Enum.Font.Gotham,
	TextSize = 12,
	TextColor3 = P.CreamSoft,
}, shop)

-- Singer panel (replaces the shop while a singer is selected).
local panel = frame({
	Name = "SingerPanel",
	Size = UDim2.fromScale(1, 1),
	BackgroundTransparency = 1,
	Visible = false,
}, column)

local panelName = label({
	Position = UDim2.fromOffset(0, 8),
	Size = UDim2.new(1, 0, 0, 26),
	Text = "Soprano",
	Font = Enum.Font.Bodoni,
	TextSize = 24,
	TextColor3 = P.GoldLight,
}, panel)

local panelStats = label({
	Position = UDim2.fromOffset(0, 34),
	Size = UDim2.new(1, 0, 0, 18),
	Text = "",
	Font = Enum.Font.Gotham,
	TextSize = 13,
	TextColor3 = P.CreamSoft,
}, panel)

local function pathCard(name: string, x: number): TextButton
	local card = button({
		Name = name,
		Position = UDim2.fromOffset(x, 58),
		Size = UDim2.fromOffset(82, 156),
		BackgroundColor3 = CARD_BROWN,
		Text = "",
	}, panel)
	corner(card, 8)
	stroke(card, P.PanelEdge, 1.5)
	return card
end

local leftCard = pathCard("LeftPath", 12)
local rightCard = pathCard("RightPath", 102)

type PathUi = { Title: TextLabel, Body: TextLabel, Foot: TextLabel, Pips: { Frame } }

local function pathLabels(card: TextButton): PathUi
	local title = label({
		Position = UDim2.fromOffset(4, 4),
		Size = UDim2.new(1, -8, 0, 18),
		TextSize = 14,
		TextColor3 = P.GoldLight,
	}, card)
	local body = label({
		Position = UDim2.fromOffset(4, 34),
		Size = UDim2.new(1, -8, 0, 84),
		TextWrapped = true,
		TextYAlignment = Enum.TextYAlignment.Top,
		Font = Enum.Font.Gotham,
		TextSize = 11,
		TextColor3 = P.Cream,
	}, card)
	local foot = label({
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, 4, 1, -4),
		Size = UDim2.new(1, -8, 0, 30),
		TextWrapped = true,
		TextSize = 13,
		TextColor3 = P.GoldLight,
	}, card)
	local pips = {}
	for i = 1, 3 do
		local pip = frame({
			Position = UDim2.fromOffset(16 + (i - 1) * 18, 24),
			Size = UDim2.fromOffset(14, 6),
			BackgroundColor3 = Color3.fromRGB(90, 72, 56),
		}, card)
		corner(pip, 3)
		table.insert(pips, pip)
	end
	return { Title = title, Body = body, Foot = foot, Pips = pips }
end

local leftUi = pathLabels(leftCard)
local rightUi = pathLabels(rightCard)

label({
	Position = UDim2.fromOffset(12, 220),
	Size = UDim2.new(1, -24, 0, 18),
	Text = "Targeting",
	TextXAlignment = Enum.TextXAlignment.Left,
	TextSize = 14,
	TextColor3 = P.CreamSoft,
}, panel)

local targetButtons: { [string]: TextButton } = {}
for i, mode in Config.TargetModes do
	local col = (i - 1) % 2
	local row = math.floor((i - 1) / 2)
	local b = button({
		Name = "Target" .. mode,
		Position = UDim2.fromOffset(12 + col * 90, 242 + row * 38),
		Size = UDim2.fromOffset(82, 32),
		BackgroundColor3 = CARD_BROWN,
		Text = mode,
		TextSize = 14,
	}, panel)
	corner(b, 6)
	stroke(b, P.PanelEdge, 1)
	targetButtons[mode] = b
end

local sellButton = button({
	Name = "Sell",
	Position = UDim2.fromOffset(12, 322),
	Size = UDim2.new(1, -24, 0, 38),
	BackgroundColor3 = P.Wine,
	Text = "Sell",
}, panel)
corner(sellButton, 8)
stroke(sellButton, P.GoldMuted, 1)

local backButton = button({
	Name = "BackToShop",
	Position = UDim2.fromOffset(12, 368),
	Size = UDim2.new(1, -24, 0, 38),
	BackgroundColor3 = P.Wood,
	Text = "Back to shop",
}, panel)
corner(backButton, 8)
stroke(backButton, P.GoldMuted, 1)

--------------------------------------------------------------------------------
-- Round button, toast
--------------------------------------------------------------------------------

local roundButton = button({
	Name = "RoundButton",
	AnchorPoint = Vector2.new(1, 1),
	Position = UDim2.new(1, -COLUMN_W - 16, 1, -16),
	Size = UDim2.fromOffset(120, 64),
	BackgroundColor3 = Color3.fromRGB(46, 122, 62),
	Text = "",
}, gui)
corner(roundButton, 14)
stroke(roundButton, P.GoldLight, 2)
local roundMain = label({
	Size = UDim2.new(1, 0, 0.62, 0),
	Position = UDim2.fromScale(0, 0.04),
	Text = "Start",
	TextSize = 26,
}, roundButton)
local roundSub = label({
	Size = UDim2.new(1, 0, 0.32, 0),
	Position = UDim2.fromScale(0, 0.64),
	Text = "Space",
	Font = Enum.Font.Gotham,
	TextSize = 13,
	TextColor3 = P.CreamSoft,
}, roundButton)

local toastLabel = label({
	Name = "Toast",
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.new(0.5, -COLUMN_W / 2, 0, 196),
	Size = UDim2.fromOffset(420, 34),
	BackgroundTransparency = 0.1,
	BackgroundColor3 = INK_PANEL,
	Text = "",
	TextSize = 16,
	Visible = false,
}, gui)
corner(toastLabel, 8)
stroke(toastLabel, P.GoldMuted, 1)

--------------------------------------------------------------------------------
-- Tutorial Coach Card (top center, never blocks the board or shop)
--------------------------------------------------------------------------------

local coach = frame({
	Name = "TutorialCoach",
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.new(0.5, -COLUMN_W / 2, 0, 62),
	Size = UDim2.fromOffset(470, 124),
	BackgroundColor3 = Color3.fromRGB(250, 242, 222),
	Visible = false,
	ZIndex = 5,
}, gui)
corner(coach, 12)
stroke(coach, P.GoldMuted, 2)

local _coachStep = label({
	Position = UDim2.fromOffset(14, 8),
	Size = UDim2.new(1, -120, 0, 20),
	Text = "Stage 1 Tip 1/4",
	TextXAlignment = Enum.TextXAlignment.Left,
	TextSize = 14,
	TextColor3 = P.Crimson,
	ZIndex = 6,
}, coach)

local _coachText = label({
	Position = UDim2.fromOffset(14, 30),
	Size = UDim2.new(1, -28, 0, 54),
	Text = "",
	TextWrapped = true,
	TextXAlignment = Enum.TextXAlignment.Left,
	TextYAlignment = Enum.TextYAlignment.Top,
	Font = Enum.Font.Gotham,
	TextSize = 15,
	TextColor3 = P.Ink,
	ZIndex = 6,
}, coach)

local coachNext = button({
	AnchorPoint = Vector2.new(1, 1),
	Position = UDim2.new(1, -12, 1, -8),
	Size = UDim2.fromOffset(96, 28),
	BackgroundColor3 = P.Crimson,
	Text = "Next",
	TextSize = 14,
	ZIndex = 6,
}, coach)
corner(coachNext, 8)

local coachSkip = button({
	AnchorPoint = Vector2.new(0, 1),
	Position = UDim2.new(0, 12, 1, -8),
	Size = UDim2.fromOffset(110, 28),
	BackgroundColor3 = P.Wood,
	Text = "Skip tips",
	TextSize = 13,
	ZIndex = 6,
}, coach)
corner(coachSkip, 8)

local tipsButton = button({
	Name = "TipsToggle",
	AnchorPoint = Vector2.new(0, 0),
	Position = UDim2.new(0, 12, 0, 62),
	Size = UDim2.fromOffset(96, 28),
	BackgroundColor3 = P.Wood,
	Text = "Show tips",
	TextSize = 13,
	Visible = false,
}, gui)
corner(tipsButton, 8)
stroke(tipsButton, P.GoldMuted, 1)

--------------------------------------------------------------------------------
-- End card (Victory / Defeat) and Andy celebration
--------------------------------------------------------------------------------

local endOverlay = frame({
	Name = "EndOverlay",
	Size = UDim2.fromScale(1, 1),
	BackgroundColor3 = Color3.new(0, 0, 0),
	BackgroundTransparency = 0.45,
	Visible = false,
	Active = true,
	ZIndex = 10,
}, gui)
local endCard = frame({
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.fromOffset(440, 250),
	BackgroundColor3 = P.Cream,
	ZIndex = 11,
}, endOverlay)
corner(endCard, 14)
stroke(endCard, P.GoldMuted, 3)
local endTitle = label({
	Position = UDim2.fromOffset(0, 18),
	Size = UDim2.new(1, 0, 0, 48),
	Text = "Victory",
	Font = Enum.Font.Bodoni,
	TextSize = 42,
	TextColor3 = P.Crimson,
	ZIndex = 12,
}, endCard)
local endBody = label({
	Position = UDim2.fromOffset(20, 72),
	Size = UDim2.new(1, -40, 0, 80),
	Text = "",
	TextWrapped = true,
	Font = Enum.Font.Gotham,
	TextSize = 17,
	TextColor3 = P.Ink,
	ZIndex = 12,
}, endCard)

local function endButton(name: string, x: number, color: Color3, text: string): TextButton
	local b = button({
		Name = name,
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(x, 0, 1, -22),
		Size = UDim2.fromOffset(128, 46),
		BackgroundColor3 = color,
		Text = text,
		TextSize = 18,
		ZIndex = 12,
	}, endCard)
	corner(b, 10)
	return b
end

local retryButton = endButton("Retry", 0.2, P.Wood, "Retry")
local nextStageButton = endButton("NextStage", 0.5, P.Crimson, "Next Stage")
local endStagesButton = endButton("EndStages", 0.8, P.Wood, "Stages")

local andyOverlay = frame({
	Name = "AndyUnlock",
	Size = UDim2.fromScale(1, 1),
	BackgroundColor3 = Color3.new(0, 0, 0),
	BackgroundTransparency = 0.4,
	Visible = false,
	Active = true,
	ZIndex = 20,
}, gui)
local andyCard = frame({
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.fromOffset(460, 260),
	BackgroundColor3 = Color3.fromRGB(250, 242, 222),
	ZIndex = 21,
}, andyOverlay)
corner(andyCard, 16)
stroke(andyCard, P.GoldLight, 4)
label({
	Position = UDim2.fromOffset(0, 22),
	Size = UDim2.new(1, 0, 0, 50),
	Text = "Choir Andy Unlocked!",
	Font = Enum.Font.Bodoni,
	TextSize = 40,
	TextColor3 = P.Crimson,
	ZIndex = 22,
}, andyCard)
label({
	Position = UDim2.fromOffset(24, 82),
	Size = UDim2.new(1, -48, 0, 90),
	Text = "The conductor joins your choir. Andy is now in the shop (hotkey 5) and can be used on any stage. Each cue freezes nearby notes in place.",
	TextWrapped = true,
	Font = Enum.Font.Gotham,
	TextSize = 17,
	TextColor3 = P.Ink,
	ZIndex = 22,
}, andyCard)
local andyOk = button({
	AnchorPoint = Vector2.new(0.5, 1),
	Position = UDim2.new(0.5, 0, 1, -22),
	Size = UDim2.fromOffset(180, 46),
	BackgroundColor3 = P.Crimson,
	Text = "Wonderful!",
	TextSize = 18,
	ZIndex = 22,
}, andyCard)
corner(andyOk, 10)

--------------------------------------------------------------------------------
-- Stage Select modal
--------------------------------------------------------------------------------

local stagesOverlay = frame({
	Name = "StagesOverlay",
	Size = UDim2.fromScale(1, 1),
	BackgroundColor3 = Color3.new(0, 0, 0),
	BackgroundTransparency = 0.45,
	Visible = false,
	Active = true,
	ZIndex = 15,
}, gui)
local stagesCard = frame({
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.fromOffset(760, 300),
	BackgroundColor3 = P.Cream,
	ZIndex = 16,
}, stagesOverlay)
corner(stagesCard, 14)
stroke(stagesCard, P.GoldMuted, 3)
label({
	Position = UDim2.fromOffset(0, 14),
	Size = UDim2.new(1, 0, 0, 40),
	Text = "Concert Hall Stages",
	Font = Enum.Font.Bodoni,
	TextSize = 34,
	TextColor3 = P.Crimson,
	ZIndex = 17,
}, stagesCard)

-- Progress strip behind the stage nodes.
frame({
	Position = UDim2.fromOffset(90, 128),
	Size = UDim2.fromOffset(580, 6),
	BackgroundColor3 = P.PanelEdge,
	ZIndex = 17,
}, stagesCard)

local stageNodes: { TextButton } = {}
for i, st in Levels.Stages do
	local node = button({
		Name = "Stage" .. i,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromOffset(90 + (i - 1) * 145, 131),
		Size = UDim2.fromOffset(64, 64),
		BackgroundColor3 = P.Wood,
		Text = tostring(i),
		TextSize = 26,
		ZIndex = 18,
	}, stagesCard)
	corner(node, 32)
	stroke(node, P.GoldMuted, 2)
	label({
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 1, 8),
		Size = UDim2.fromOffset(136, 40),
		Text = st.Name,
		TextWrapped = true,
		TextSize = 15,
		TextColor3 = P.Ink,
		ZIndex = 18,
	}, node)
	stageNodes[i] = node
end

local unlockAllButton = button({
	Name = "UnlockAll",
	AnchorPoint = Vector2.new(0, 1),
	Position = UDim2.new(0, 20, 1, -18),
	Size = UDim2.fromOffset(190, 40),
	BackgroundColor3 = P.Wood,
	Text = "Unlock All (Test): Off",
	TextSize = 15,
	ZIndex = 17,
}, stagesCard)
corner(unlockAllButton, 8)

local stagesClose = button({
	Name = "CloseStages",
	AnchorPoint = Vector2.new(1, 1),
	Position = UDim2.new(1, -20, 1, -18),
	Size = UDim2.fromOffset(120, 40),
	BackgroundColor3 = P.Crimson,
	Text = "Close",
	TextSize = 16,
	ZIndex = 17,
}, stagesCard)
corner(stagesClose, 8)

--------------------------------------------------------------------------------
-- Music
--------------------------------------------------------------------------------

local music = Instance.new("Sound")
music.Name = "PartingNotesBGM"
music.Looped = true
music.Volume = Config.BGM_VOLUME
music.Parent = SoundService
local muted = false
local musicStageId: string? = nil

-- Switches to the stage loop when that stage has an asset id. Otherwise keeps the current loop.
local function playStageMusic(stageId: string)
	if musicStageId == stageId then
		return
	end
	musicStageId = stageId
	local id = Config.BGM_ASSET_IDS[stageId]
	if id and id ~= "" then
		music.SoundId = id
		music.TimePosition = 0
		music:Play()
	elseif music.SoundId == "" and Config.BGM_ASSET_ID ~= "" then
		music.SoundId = Config.BGM_ASSET_ID
		music:Play()
	end
end

local function toggleMute()
	muted = not muted
	music.Volume = if muted then 0 else Config.BGM_VOLUME
	muteButton.Text = if muted then "Unmute" else "Mute"
end

--------------------------------------------------------------------------------
-- Local UI state
--------------------------------------------------------------------------------

local state: any = nil
local placing: string? = nil
local localSelected: number? = nil
local lastToastSeq = 0
local toastUntil = 0

-- Tutorial progress per stage for this session.
local tipIndex: { [number]: number } = {}
local _tipsSkipped = false
local lastTutorialSeq = 0
local andyDismissed = false
local lastPhase: string? = nil

local previewFolder = Instance.new("Folder")
previewFolder.Name = "PlacementPreview"
previewFolder.Parent = Workspace

local function flatCylinder(name: string, color: Color3, transparency: number): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Shape = Enum.PartType.Cylinder
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.Material = Enum.Material.Neon
	p.Color = color
	p.Transparency = transparency
	p.CastShadow = false
	p.Parent = previewFolder
	return p
end

local rangeDisc = flatCylinder("RangeDisc", P.Valid, 0.75)
local footDisc = flatCylinder("FootDisc", P.Valid, 0.35)
rangeDisc.Transparency = 1
footDisc.Transparency = 1

local selectionRing = flatCylinder("SelectionRing", P.Cream, 0.35)
selectionRing.Transparency = 1
local selectedRange = flatCylinder("SelectedRange", P.Cream, 0.85)
selectedRange.Transparency = 1
local altoAura = flatCylinder("AltoAura", P.GoldLight, 0.8)
altoAura.Transparency = 1
local previewAura = flatCylinder("PreviewAura", P.GoldLight, 0.85)
previewAura.Transparency = 1

-- 3D placement ghosts: the same detailed R15 singer the server places, tinted green or red.
local ghosts: { [string]: any } = {}
local ghostVoice: string? = nil
local ghostClock = 0

local function ghostFor(voice: string): any
	local g = ghosts[voice]
	if not g then
		g = SingerModels.Create(voice, { Ghost = true })
		g.Model.Name = voice .. "Ghost"
		ghosts[voice] = g
	end
	return g
end

local function hideGhosts()
	for _, g in ghosts do
		if g.Model.Parent then
			g.Model.Parent = nil
		end
	end
	ghostVoice = nil
end

local function setFlat(p: Part, at: Vector3, diameter: number, height: number)
	p.Size = Vector3.new(height, diameter, diameter)
	p.CFrame = CFrame.new(at) * CFrame.Angles(0, 0, math.rad(90))
end

local function singerList(): { any }
	if state and state.Singers then
		return state.Singers
	end
	return {}
end

local function findSingerState(id: number?): any
	if not id then
		return nil
	end
	for _, s in singerList() do
		if s.Id == id then
			return s
		end
	end
	return nil
end

local function isPlaying(): boolean
	return state ~= nil and state.Phase ~= "won" and state.Phase ~= "lost"
end

local function currentStage(): any
	local idx = if state then state.StageIndex else 1
	return Levels.Stages[idx]
end

local function showToast(message: string)
	if message == "" then
		return
	end
	toastLabel.Text = message
	toastLabel.Visible = true
	toastUntil = os.clock() + 2
end

local function singerUnlocked(voice: string): boolean
	if not state or not state.SingerUnlocked then
		return voice == "soprano" or voice == "bass"
	end
	return state.SingerUnlocked[voice] == true
end

--------------------------------------------------------------------------------
-- Pointer helpers
--------------------------------------------------------------------------------

local function pointerOverUi(screenPos: Vector2): boolean
	local objects = player.PlayerGui:GetGuiObjectsAtPosition(screenPos.X, screenPos.Y)
	for _, obj in objects do
		if obj:IsA("GuiButton") or obj == topBar or obj == column then
			return true
		end
		if (endOverlay.Visible and obj:IsDescendantOf(endOverlay)) or (stagesOverlay.Visible and obj:IsDescendantOf(stagesOverlay)) or (andyOverlay.Visible and obj:IsDescendantOf(andyOverlay)) or (auditionsOverlay.Visible and obj:IsDescendantOf(auditionsOverlay)) then
			return true
		end
		-- The coach card body should not place singers underneath it.
		if coach.Visible and (obj == coach or obj:IsDescendantOf(coach)) then
			return true
		end
	end
	return false
end

local function modalOpen(): boolean
	local guide = front.ModalOpen ~= nil and front.ModalOpen()
	return stagesOverlay.Visible or andyOverlay.Visible or auditionsOverlay.Visible or guide
end

-- Where a screen point meets the floor (y = 0). Returns nil if it misses.
local function lawnPoint(screenPos: Vector2): Vector3?
	if not camera then
		return nil
	end
	local ray = camera:ScreenPointToRay(screenPos.X, screenPos.Y)
	if math.abs(ray.Direction.Y) < 1e-4 then
		return nil
	end
	local t = (Config.LawnTop - ray.Origin.Y) / ray.Direction.Y
	if t < 0 then
		return nil
	end
	return ray.Origin + ray.Direction * t
end

local function singerUnder(screenPos: Vector2): number?
	if not camera then
		return nil
	end
	local ray = camera:ScreenPointToRay(screenPos.X, screenPos.Y)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	local stageFolder = Workspace:FindFirstChild("Stage")
	local singers = stageFolder and stageFolder:FindFirstChild("Singers")
	if not singers then
		return nil
	end
	params.FilterDescendantsInstances = { singers }
	local result = Workspace:Raycast(ray.Origin, ray.Direction * 500, params)
	if result and result.Instance then
		local model = result.Instance:FindFirstAncestorOfClass("Model")
		while model and model:GetAttribute("SingerId") == nil and model.Parent do
			model = model.Parent:FindFirstAncestorOfClass("Model")
		end
		if model then
			return model:GetAttribute("SingerId") :: number?
		end
	end
	local hit = lawnPoint(screenPos)
	if hit then
		for _, s in singerList() do
			local dx, dz = hit.X - s.Position.X, hit.Z - s.Position.Z
			if math.sqrt(dx * dx + dz * dz) <= Config.SingerRadius + 0.4 then
				return s.Id
			end
		end
	end
	return nil
end

--------------------------------------------------------------------------------
-- Placement
--------------------------------------------------------------------------------

local function cancelPlacement()
	placing = nil
	rangeDisc.Transparency = 1
	footDisc.Transparency = 1
	previewAura.Transparency = 1
	hideGhosts()
end

local function beginPlacement(voice: string)
	if not isPlaying() or modalOpen() or front.Mode ~= "play" then
		return
	end
	local def = Config.Singers[voice]
	if not def then
		return
	end
	if not singerUnlocked(voice) then
		if voice == "andy" then
			showToast("Choir Andy unlocks after clearing Stage 5, or from Auditions.")
		elseif not Levels.SingerUnlockStage[voice] then
			showToast(Config.Singers[voice].Name .. " joins through Auditions.")
		elseif voice == "alto" then
			showToast("Alto joins at Stage 2.")
		elseif voice == "tenor" then
			showToast("Tenor joins at Stage 3.")
		end
		return
	end
	if placing == voice then
		cancelPlacement()
		return
	end
	if state.Gold < def.Cost then
		showToast("Not enough gold for " .. def.Name .. ".")
		return
	end
	if localSelected then
		localSelected = nil
		remote("SelectSinger"):FireServer(nil)
	end
	placing = voice
end

local function displayRange(range: number): number
	if range == math.huge then
		local minX, maxX, minZ, maxZ = Config.Bounds()
		return math.sqrt((maxX - minX) ^ 2 + (maxZ - minZ) ^ 2) / 2
	end
	return range
end

local function updatePreview(screenPos: Vector2)
	if not placing then
		rangeDisc.Transparency = 1
		footDisc.Transparency = 1
		previewAura.Transparency = 1
		hideGhosts()
		return
	end
	local at = lawnPoint(screenPos)
	if not at then
		rangeDisc.Transparency = 1
		footDisc.Transparency = 1
		previewAura.Transparency = 1
		hideGhosts()
		return
	end
	local def = Config.Singers[placing]
	local issue = Rules.PlacementIssue(Config.Board, currentStage(), at.X, at.Z, singerList())
	local ok = issue == nil and state ~= nil and state.Gold >= def.Cost
	local color = if ok then P.Valid else P.Invalid
	local stats = Config.Stats(placing, 0, 0)
	setFlat(rangeDisc, Vector3.new(at.X, 0.3, at.Z), displayRange(stats.Range) * 2, 0.05)
	setFlat(footDisc, Vector3.new(at.X, 0.32, at.Z), Config.SingerRadius * 2, 0.08)
	rangeDisc.Color = color
	footDisc.Color = color
	rangeDisc.Transparency = 0.78
	footDisc.Transparency = 0.3
	if placing == "alto" then
		setFlat(previewAura, Vector3.new(at.X, 0.27, at.Z), stats.AuraRange * 2, 0.04)
		previewAura.Transparency = 0.86
	else
		previewAura.Transparency = 1
	end

	if ghostVoice ~= placing then
		hideGhosts()
		ghostVoice = placing
	end
	local ghost = ghostFor(placing)
	if ghost.Model.Parent ~= previewFolder then
		ghost.Model.Parent = previewFolder
	end
	ghost.LastAt = at
	ghost.LastTint = color
end

-- Animates the placement ghost (idle breathing) once per rendered frame.
local function animateGhost(dt: number)
	if not placing or not ghostVoice then
		return
	end
	local ghost = ghosts[ghostVoice]
	if not ghost or ghost.Model.Parent ~= previewFolder or not ghost.LastAt then
		return
	end
	ghostClock += dt
	SingerModels.SetGhostTint(ghost, ghost.LastTint)
	SingerModels.Pose(ghost, CFrame.new(ghost.LastAt), dt, ghostClock, math.rad(-90))
end

local function tryPlace(screenPos: Vector2)
	if not placing then
		return
	end
	local at = lawnPoint(screenPos)
	if not at then
		return
	end
	local issue = Rules.PlacementIssue(Config.Board, currentStage(), at.X, at.Z, singerList())
	if issue then
		showToast(Rules.PlacementMessage(issue))
		return
	end
	local def = Config.Singers[placing]
	if state.Gold < def.Cost then
		showToast("Not enough gold for " .. def.Name .. ".")
		cancelPlacement()
		return
	end
	remote("PlaceSinger"):FireServer(placing, at.X, at.Z)
	cancelPlacement()
end

local function onBoardTap(screenPos: Vector2)
	if front.Mode ~= "play" then
		return
	end
	if not isPlaying() or modalOpen() or pointerOverUi(screenPos) then
		return
	end
	if placing then
		tryPlace(screenPos)
		return
	end
	local id = singerUnder(screenPos)
	localSelected = id
	remote("SelectSinger"):FireServer(id)
end

--------------------------------------------------------------------------------
-- Tutorial
--------------------------------------------------------------------------------

local function tipsFor(stageIndex: number): { any }
	return Levels.Tutorial[stageIndex] or {}
end

local refresh: () -> ()

local function advanceTip()
	if not state then
		return
	end
	local idx = state.StageIndex
	local tips = tipsFor(idx)
	local cur = tipIndex[idx] or 1
	if cur <= #tips then
		tipIndex[idx] = cur + 1
	end
end

local function handleTutorialEvents()
	if not state then
		return
	end
	local seq = state.TutorialSeq or 0
	if seq == lastTutorialSeq then
		return
	end
	local events = state.TutorialEvents or {}
	-- Only the newest events since the last snapshot matter; events are appended in order.
	local start = math.max(1, #events - (seq - lastTutorialSeq) + 1)
	lastTutorialSeq = seq
	for i = start, #events do
		local ev = events[i]
		local idx = state.StageIndex
		local tips = tipsFor(idx)
		local cur = tipIndex[idx] or 1
		local tip = tips[cur]
		if tip and tip.Advance == ev then
			tipIndex[idx] = cur + 1
		end
	end
end

local function refreshCoach()
	-- The Tutorial Coach Card no longer pops up during play. Tips live in the Home Guide.
	coach.Visible = false
	tipsButton.Visible = false
end


--------------------------------------------------------------------------------
-- Refresh HUD from state
--------------------------------------------------------------------------------

-- Upgrade cards show only the name and cost unless Shift is held or the ? toggle is on.
local detailsToggled = false
local shiftHeld = false

local function detailsShown(): boolean
	return detailsToggled or shiftHeld
end

local infoButton = button({
	Name = "InfoToggle",
	AnchorPoint = Vector2.new(1, 0),
	Position = UDim2.new(1, -10, 0, 8),
	Size = UDim2.fromOffset(26, 26),
	BackgroundColor3 = P.Wood,
	Text = "?",
	TextSize = 16,
}, panel)
corner(infoButton, 13)
stroke(infoButton, P.GoldMuted, 1)

local detailsHint = label({
	Name = "DetailsHint",
	Position = UDim2.fromOffset(8, 408),
	Size = UDim2.new(1, -16, 0, 16),
	Text = "Hold Shift or tap ? for details",
	Font = Enum.Font.Gotham,
	TextSize = 11,
	TextColor3 = P.PanelEdge,
}, panel)

local function refreshPath(ui: PathUi, card: TextButton, def: any, path: string, tier: number, otherTier: number, gold: number)
	local names = if path == "left" then def.LeftUpgrades else def.RightUpgrades
	local texts = if path == "left" then def.LeftText else def.RightText
	local costs = if path == "left" then Config.LeftCosts else Config.RightCosts
	ui.Title.Text = if path == "left" then def.LeftLabel else def.RightLabel
	for i, pip in ui.Pips do
		pip.BackgroundColor3 = if i <= tier then P.GoldLight else Color3.fromRGB(90, 72, 56)
	end
	local issue = Rules.UpgradeIssue(if path == "left" then tier else otherTier, if path == "left" then otherTier else tier, path)
	if tier >= 3 then
		ui.Body.Text = if detailsShown() then names[3] .. " (owned)\n" .. texts[3] else names[3] .. " (owned)"
		ui.Foot.Text = "Maxed"
		card.BackgroundTransparency = 0.3
	else
		local nextTier = tier + 1
		ui.Body.Text = if detailsShown() then names[nextTier] .. "\n" .. texts[nextTier] else names[nextTier]
		if issue == "crosspath" then
			ui.Foot.Text = "Crosspath limit"
			card.BackgroundTransparency = 0.45
		else
			local cost = costs[nextTier]
			ui.Foot.Text = "$" .. tostring(cost)
			card.BackgroundTransparency = if gold < cost then 0.4 else 0
		end
	end
end

local function refreshStages()
	if not state then
		return
	end
	for i, node in stageNodes do
		local unlocked = i <= (state.UnlockedStage or 1)
		local cleared = state.Cleared and state.Cleared[i] == true
		if i == state.StageIndex then
			node.BackgroundColor3 = P.Crimson
		elseif cleared then
			node.BackgroundColor3 = Color3.fromRGB(46, 122, 62)
		elseif unlocked then
			node.BackgroundColor3 = P.Wood
		else
			node.BackgroundColor3 = Color3.fromRGB(70, 64, 58)
		end
		node.Text = if cleared then tostring(i) .. " *" elseif not unlocked then "Lock" else tostring(i)
		node.AutoButtonColor = unlocked
	end
	unlockAllButton.Text = if state.UnlockAll then "Unlock All (Test): On" else "Unlock All (Test): Off"
	unlockAllButton.BackgroundColor3 = if state.UnlockAll then Color3.fromRGB(46, 122, 62) else P.Wood
end

function refresh()
	if not state then
		return
	end
	handleTutorialEvents()
	livesLabel.Text = "Lives " .. tostring(state.Lives)
	goldLabel.Text = "Gold " .. tostring(state.Gold)
	waveLabel.Text = "Wave " .. tostring(state.Wave) .. "/" .. tostring(state.TotalWaves)
	stageLabel.Text = tostring(state.StageIndex) .. ". " .. tostring(state.StageName)
	playStageMusic(Levels.Stages[state.StageIndex].Id)

	-- New stage or restart: drop local placement.
	if lastPhase ~= nil and state.Phase == "ready" and state.Wave == 0 and lastPhase ~= "ready" then
		cancelPlacement()
		localSelected = nil
	end
	lastPhase = state.Phase

	if state.Loadout and #state.Loadout > 0 then
		slotVoice = table.clone(state.Loadout)
	end
	for slot, card in shopCards do
		local id = slotVoice[slot]
		local def = if id then Config.Singers[id] else nil
		card.Visible = def ~= nil
		if def then
			shopName[slot].Text = def.Name
			shopSwatch[slot].BackgroundColor3 = def.Color
			local unlocked = singerUnlocked(id)
			local edge = card:FindFirstChildOfClass("UIStroke")
			if edge then
				if placing == id then
					edge.Color = P.GoldLight
					edge.Thickness = 3
				else
					edge.Color = P.PanelEdge
					edge.Thickness = 1.5
				end
			end
			if unlocked then
				shopCost[slot].Text = "$" .. def.Cost
				shopCost[slot].TextColor3 = P.GoldLight
				card.BackgroundTransparency = if state.Gold < def.Cost then 0.45 else 0
			else
				local need = Levels.SingerUnlockStage[id]
				if id == "andy" then
					shopCost[slot].Text = "Clear Stage 5"
				elseif need then
					shopCost[slot].Text = "Stage " .. tostring(need)
				else
					shopCost[slot].Text = "Auditions"
				end
				shopCost[slot].TextColor3 = P.PanelEdge
				card.BackgroundTransparency = 0.5
			end
		end
	end

	if state.SelectedId and not placing then
		localSelected = state.SelectedId
	end
	local selected = findSingerState(localSelected)
	if localSelected and not selected then
		localSelected = nil
	end

	shop.Visible = selected == nil
	panel.Visible = selected ~= nil
	altoAura.Transparency = 1
	if selected then
		local def = Config.Singers[selected.Voice]
		panelName.Text = def.Name
		local rangeText = if def.Range == math.huge then "Whole board" else string.format("%.1f", selected.Range)
		local buff = if selected.DamageMult and selected.DamageMult > 1.001 then string.format("  Aura x%.2f", selected.DamageMult) else ""
		panelStats.Text = "Dmg " .. tostring(math.floor(selected.Damage * 10 + 0.5) / 10) .. "  Rng " .. rangeText .. buff

		refreshPath(leftUi, leftCard, def, "left", selected.Left, selected.Right, state.Gold)
		refreshPath(rightUi, rightCard, def, "right", selected.Right, selected.Left, state.Gold)

		for mode, b in targetButtons do
			local on = selected.Targeting == mode
			b.BackgroundColor3 = if on then P.Crimson else CARD_BROWN
		end
		sellButton.Text = "Sell $" .. tostring(selected.SellValue)

		setFlat(selectionRing, Vector3.new(selected.Position.X, 0.3, selected.Position.Z), Config.SingerRadius * 2 + 1.2, 0.05)
		selectionRing.Transparency = 0.35
		setFlat(selectedRange, Vector3.new(selected.Position.X, 0.28, selected.Position.Z), displayRange(selected.Range) * 2, 0.04)
		selectedRange.Transparency = 0.86
		if selected.Voice == "alto" and selected.AuraRange and selected.AuraRange > 0 then
			setFlat(altoAura, Vector3.new(selected.Position.X, 0.26, selected.Position.Z), selected.AuraRange * 2, 0.04)
			altoAura.Transparency = 0.8
		end
	else
		selectionRing.Transparency = 1
		selectedRange.Transparency = 1
	end

	if state.Phase == "spawning" then
		roundMain.Text = tostring(state.Speed) .. "x"
		roundSub.Text = if state.Speed == 1 then "Tap for 2x" else "Tap for 1x"
		roundButton.BackgroundColor3 = if state.Speed == 2 then P.GoldMuted else Color3.fromRGB(46, 122, 62)
	elseif state.Phase == "between" then
		if state.AutoNext then
			roundMain.Text = "Next " .. tostring(math.max(1, math.ceil(state.BetweenTimer))) .. "s"
			roundSub.Text = "2x, Space to skip"
		else
			roundMain.Text = "Next"
			roundSub.Text = "Space"
		end
		roundButton.BackgroundColor3 = Color3.fromRGB(46, 122, 62)
	elseif state.Phase == "ready" then
		roundMain.Text = "Start"
		roundSub.Text = "Space"
		roundButton.BackgroundColor3 = Color3.fromRGB(46, 122, 62)
	else
		roundMain.Text = "Done"
		roundSub.Text = ""
	end

	local ended = state.Phase == "won" or state.Phase == "lost"
	local andyShowing = state.AndyJustUnlocked == true and not andyDismissed
	if state.AndyJustUnlocked ~= true then
		andyDismissed = false
	end
	andyOverlay.Visible = andyShowing
	endOverlay.Visible = ended and not andyShowing and not stagesOverlay.Visible
	if ended then
		cancelPlacement()
		if state.Phase == "won" then
			endTitle.Text = "Victory"
			local hasNext = state.StageIndex < state.StageCount
			endBody.Text = state.StageName .. " cleared! Lives left: " .. tostring(state.Lives) .. "."
			if state.StageIndex == state.StageCount then
				endBody.Text = "All five stages cleared! The concert hall is yours." .. (if state.AndyUnlocked then " Choir Andy is in your shop." else "")
			end
			retryButton.Text = "Replay"
			nextStageButton.Visible = hasNext
		else
			endTitle.Text = "Defeat"
			endBody.Text = "Too many notes got through on " .. state.StageName .. ". Try a different choir."
			retryButton.Text = "Retry"
			nextStageButton.Visible = false
		end
	end

	refreshStages()
	refreshCoach()
	refreshAuditions()
	refreshWaveBanner()
	detailsHint.Visible = not detailsShown()

	if state.ToastSeq ~= lastToastSeq then
		lastToastSeq = state.ToastSeq
		showToast(state.Toast)
	end
	if front.Update then
		front.Update(0)
	end
end

infoButton.Activated:Connect(function()
	detailsToggled = not detailsToggled
	infoButton.BackgroundColor3 = if detailsToggled then P.Crimson else P.Wood
	refresh()
end)

UserInputService.InputBegan:Connect(function(input)
	if input.KeyCode == Enum.KeyCode.LeftShift or input.KeyCode == Enum.KeyCode.RightShift then
		shiftHeld = true
		refresh()
	end
end)
UserInputService.InputEnded:Connect(function(input)
	if input.KeyCode == Enum.KeyCode.LeftShift or input.KeyCode == Enum.KeyCode.RightShift then
		shiftHeld = UserInputService:IsKeyDown(Enum.KeyCode.LeftShift) or UserInputService:IsKeyDown(Enum.KeyCode.RightShift)
		refresh()
	end
end)


--------------------------------------------------------------------------------
-- Auditions and Roster modal, wave-clear banner
--------------------------------------------------------------------------------

local auditionsButton = topButton("Auditions", 284, 150, "Auditions")

local waveBanner = label({
	Name = "WaveClearBanner",
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.new(0.5, -COLUMN_W / 2, 0, 200),
	Size = UDim2.fromOffset(360, 40),
	BackgroundTransparency = 0.08,
	BackgroundColor3 = Color3.fromRGB(250, 242, 222),
	Text = "",
	TextSize = 20,
	TextColor3 = Color3.fromRGB(140, 90, 20),
	Visible = false,
	ZIndex = 7,
}, gui)
corner(waveBanner, 10)
stroke(waveBanner, P.GoldMuted, 2)
local waveBannerUntil = 0
local lastWaveClearSeq = 0

auditionsOverlay = frame({
	Name = "AuditionsOverlay",
	Size = UDim2.fromScale(1, 1),
	BackgroundColor3 = Color3.new(0, 0, 0),
	BackgroundTransparency = 0.45,
	Visible = false,
	Active = true,
	ZIndex = 18,
}, gui)
local auditionsCard = frame({
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.fromOffset(820, 520),
	BackgroundColor3 = P.Cream,
	ZIndex = 19,
}, auditionsOverlay)
corner(auditionsCard, 14)
stroke(auditionsCard, P.GoldMuted, 3)
local auditionsScale = Instance.new("UIScale")
auditionsScale.Parent = auditionsCard
local function layoutAuditions()
	if camera then
		local vp = camera.ViewportSize
		auditionsScale.Scale = math.min(1, (vp.X - 16) / 820, (vp.Y - 16) / 520)
	end
end
layoutAuditions()
if camera then
	camera:GetPropertyChangedSignal("ViewportSize"):Connect(layoutAuditions)
end
label({
	Position = UDim2.fromOffset(20, 10),
	Size = UDim2.fromOffset(300, 40),
	Text = "Auditions",
	TextXAlignment = Enum.TextXAlignment.Left,
	Font = Enum.Font.Bodoni,
	TextSize = 34,
	TextColor3 = P.Crimson,
	ZIndex = 20,
}, auditionsCard)
local ticketLabel = label({
	AnchorPoint = Vector2.new(1, 0),
	Position = UDim2.new(1, -70, 0, 14),
	Size = UDim2.fromOffset(220, 32),
	Text = "Tickets 500",
	TextXAlignment = Enum.TextXAlignment.Right,
	TextSize = 20,
	TextColor3 = Color3.fromRGB(140, 90, 20),
	ZIndex = 20,
}, auditionsCard)
local auditionsClose = button({
	AnchorPoint = Vector2.new(1, 0),
	Position = UDim2.new(1, -14, 0, 12),
	Size = UDim2.fromOffset(40, 36),
	BackgroundColor3 = P.Crimson,
	Text = "X",
	ZIndex = 20,
}, auditionsCard)
corner(auditionsClose, 8)

local tabAuditions = button({
	Position = UDim2.fromOffset(20, 56),
	Size = UDim2.fromOffset(180, 34),
	BackgroundColor3 = P.Crimson,
	Text = "Auditions",
	ZIndex = 20,
}, auditionsCard)
corner(tabAuditions, 8)
local tabRoster = button({
	Position = UDim2.fromOffset(208, 56),
	Size = UDim2.fromOffset(200, 34),
	BackgroundColor3 = P.Wood,
	Text = "Roster & Loadout",
	ZIndex = 20,
}, auditionsCard)
corner(tabRoster, 8)

local auditionsTab = frame({
	Position = UDim2.fromOffset(20, 100),
	Size = UDim2.new(1, -40, 1, -116),
	BackgroundTransparency = 1,
	ZIndex = 20,
}, auditionsCard)
local rosterTab = frame({
	Position = UDim2.fromOffset(20, 100),
	Size = UDim2.new(1, -40, 1, -116),
	BackgroundTransparency = 1,
	Visible = false,
	ZIndex = 20,
}, auditionsCard)

-- Banner panel with published odds and pity.
local bannerPanel = frame({
	Size = UDim2.fromOffset(330, 400),
	BackgroundColor3 = Color3.fromRGB(122, 18, 38),
	ZIndex = 20,
}, auditionsTab)
corner(bannerPanel, 12)
stroke(bannerPanel, P.GoldMuted, 2)
label({
	Position = UDim2.fromOffset(0, 14),
	Size = UDim2.new(1, 0, 0, 36),
	Text = "Concert Hall Auditions",
	Font = Enum.Font.Bodoni,
	TextSize = 28,
	TextColor3 = P.GoldLight,
	ZIndex = 21,
}, bannerPanel)
local oddsLines = {}
for _, r in Gacha.Rarities do
	table.insert(oddsLines, string.format("%s (%s): %d%%", r.Name, r.Label, math.floor(r.Chance * 100 + 0.5)))
end
label({
	Position = UDim2.fromOffset(20, 58),
	Size = UDim2.new(1, -40, 0, 110),
	Text = "Drop rates\n" .. table.concat(oddsLines, "\n"),
	TextXAlignment = Enum.TextXAlignment.Left,
	TextYAlignment = Enum.TextYAlignment.Top,
	Font = Enum.Font.Gotham,
	TextSize = 16,
	ZIndex = 21,
}, bannerPanel)
local pityLabel = label({
	Position = UDim2.fromOffset(20, 176),
	Size = UDim2.new(1, -40, 0, 70),
	Text = "",
	TextWrapped = true,
	TextXAlignment = Enum.TextXAlignment.Left,
	TextYAlignment = Enum.TextYAlignment.Top,
	Font = Enum.Font.Gotham,
	TextSize = 15,
	ZIndex = 21,
}, bannerPanel)
label({
	Position = UDim2.fromOffset(20, 246),
	Size = UDim2.new(1, -40, 0, 60),
	Text = "Duplicates raise Encore Rank (+5% damage each, up to 5). Maxed duplicates refund 35 Tickets.",
	TextWrapped = true,
	TextXAlignment = Enum.TextXAlignment.Left,
	TextYAlignment = Enum.TextYAlignment.Top,
	Font = Enum.Font.Gotham,
	TextSize = 13,
	TextColor3 = P.CreamSoft,
	ZIndex = 21,
}, bannerPanel)
local pull1 = button({
	Position = UDim2.fromOffset(20, 330),
	Size = UDim2.fromOffset(135, 50),
	BackgroundColor3 = P.GoldMuted,
	Text = "Pull 1x (100)",
	TextColor3 = P.Ink,
	TextSize = 17,
	ZIndex = 21,
}, bannerPanel)
corner(pull1, 10)
local pull5 = button({
	Position = UDim2.fromOffset(172, 330),
	Size = UDim2.fromOffset(138, 50),
	BackgroundColor3 = P.GoldLight,
	Text = "Pull 5x (450)",
	TextColor3 = P.Ink,
	TextSize = 17,
	ZIndex = 21,
}, bannerPanel)
corner(pull5, 10)

-- Reveal cards. Each rolled card shows the rarity, a portrait (custom splash art if
-- Config.APPEARANCE[id].SplashImageId is set, otherwise a live 3D portrait of the R15 singer),
-- the character name, and a small status pill. No description text.
type RevealCard = {
	Card: Frame,
	Edge: UIStroke,
	Glow: UIStroke,
	Badge: TextLabel,
	Portrait: Frame,
	Image: ImageLabel,
	View: ViewportFrame,
	Name: TextLabel,
	Tag: TextLabel,
}
local revealCards: { RevealCard } = {}
local revealPortraits: { { Rig: any, BaseYaw: number, Phase: number } } = {}
local revealClock = 0

local function clearRevealPortraits()
	for _, rc in revealCards do
		for _, child in rc.View:GetChildren() do
			if child:IsA("WorldModel") or child:IsA("Camera") then
				child:Destroy()
			end
		end
		rc.View.CurrentCamera = nil
	end
	table.clear(revealPortraits)
end

-- Builds a live 3D portrait of the singer inside the card's ViewportFrame.
local function buildPortrait(rc: RevealCard, id: string, rarityTint: Color3, index: number)
	local worldModel = Instance.new("WorldModel")
	worldModel.Name = "PortraitWorld"
	worldModel.Parent = rc.View
	local cam = Instance.new("Camera")
	cam.FieldOfView = 30
	cam.Parent = rc.View
	rc.View.CurrentCamera = cam

	local rig = SingerModels.Create(id)
	local model: Model = rig.Model
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			d.Anchored = true
		end
	end
	model.Parent = worldModel
	-- Face the camera (-Z is the face), turned about 18 degrees for a 3/4 view.
	local yaw = math.rad(18)
	SingerModels.PlaceAt(rig, Vector3.zero, yaw)

	local cf, size = model:GetBoundingBox()
	local center = cf.Position
	-- Frame the full character, including plinth, outfit and props.
	local aspect = if rc.View.AbsoluteSize.Y > 0 then rc.View.AbsoluteSize.X / rc.View.AbsoluteSize.Y else 0.8
	local vHalf = math.rad(cam.FieldOfView / 2)
	local hHalf = math.atan(math.tan(vHalf) * math.max(aspect, 0.3))
	local distV = (size.Y / 2) / math.tan(vHalf)
	local distH = (math.max(size.X, size.Z) / 2) / math.tan(hHalf)
	local dist = math.max(distV, distH) * 1.12 + 0.5
	local eye = center + Vector3.new(0, size.Y * 0.04, -dist)
	cam.CFrame = CFrame.lookAt(eye, center)

	-- Subtle rarity-tinted backdrop behind the model.
	local backdrop = Instance.new("Part")
	backdrop.Name = "PortraitBackdrop"
	backdrop.Anchored = true
	backdrop.CanCollide = false
	backdrop.Size = Vector3.new(size.X * 4 + 20, size.Y * 4 + 20, 0.2)
	backdrop.Color = rarityTint:Lerp(Color3.fromRGB(250, 242, 222), 0.7)
	backdrop.Material = Enum.Material.SmoothPlastic
	backdrop.CFrame = CFrame.new(center + Vector3.new(0, 0, size.Z / 2 + 1.5))
	backdrop.Parent = worldModel

	table.insert(revealPortraits, { Rig = rig, BaseYaw = yaw, Phase = index * 0.9 })
end

local function splashIdFor(id: string): string
	local look = (Config.APPEARANCE :: any)[id]
	local image = if look then look.SplashImageId else nil
	return if typeof(image) == "string" then image else ""
end

for i = 1, 5 do
	local card = frame({
		Name = "RevealCard" .. i,
		BackgroundColor3 = Color3.fromRGB(250, 242, 222),
		Visible = false,
		ZIndex = 21,
	}, auditionsTab)
	corner(card, 10)
	local edge = stroke(card, P.PanelEdge, 3)
	local glow = Instance.new("UIStroke")
	glow.Name = "RarityGlow"
	glow.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	glow.Thickness = 6
	glow.Transparency = 0.65
	glow.Parent = card
	local badge = label({ Position = UDim2.fromOffset(4, 6), Size = UDim2.new(1, -8, 0, 20), Text = "", TextSize = 12, TextColor3 = P.Ink, ZIndex = 22 }, card)
	local portrait = frame({
		Name = "Portrait",
		Position = UDim2.fromOffset(6, 30),
		Size = UDim2.new(1, -12, 1, -92),
		BackgroundColor3 = Color3.fromRGB(236, 226, 204),
		ClipsDescendants = true,
		ZIndex = 22,
	}, card)
	corner(portrait, 8)
	local image = Instance.new("ImageLabel")
	image.Name = "SplashArt"
	image.Size = UDim2.fromScale(1, 1)
	image.BackgroundTransparency = 1
	image.ScaleType = Enum.ScaleType.Fit
	image.Visible = false
	image.ZIndex = 23
	image.Parent = portrait
	local view = Instance.new("ViewportFrame")
	view.Name = "Portrait3D"
	view.Size = UDim2.fromScale(1, 1)
	view.BackgroundTransparency = 1
	view.Ambient = Color3.fromRGB(190, 170, 145)
	view.LightColor = Color3.fromRGB(255, 226, 180)
	view.LightDirection = Vector3.new(-0.6, -1, -0.8)
	view.ZIndex = 23
	view.Parent = portrait
	local nm = label({ AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 4, 1, -34), Size = UDim2.new(1, -8, 0, 28), Text = "", TextWrapped = true, Font = Enum.Font.Bodoni, TextSize = 20, TextColor3 = P.Ink, ZIndex = 22 }, card)
	local tag = label({ AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -8), Size = UDim2.new(1, -14, 0, 22), BackgroundTransparency = 0.1, BackgroundColor3 = Color3.fromRGB(58, 40, 28), Text = "", TextSize = 12, TextColor3 = P.GoldLight, ZIndex = 22 }, card)
	corner(tag, 11)
	revealCards[i] = { Card = card, Edge = edge, Glow = glow, Badge = badge, Portrait = portrait, Image = image, View = view, Name = nm, Tag = tag }
end

-- Lays out the reveal area: one large featured card for a 1x pull, five cards in a row for 5x.
local function layoutReveal(count: number)
	local areaX, areaW = 346, 440
	if count <= 1 then
		local rc = revealCards[1]
		rc.Card.Position = UDim2.fromOffset(areaX + (areaW - 230) / 2, 4)
		rc.Card.Size = UDim2.fromOffset(230, 340)
		rc.Badge.TextSize = 16
		rc.Name.TextSize = 30
		rc.Tag.TextSize = 14
	else
		local gap = 8
		local w = (areaW - gap * 4) / 5
		for i, rc in revealCards do
			rc.Card.Position = UDim2.fromOffset(areaX + (i - 1) * (w + gap), 30)
			rc.Card.Size = UDim2.fromOffset(w, 290)
			rc.Badge.TextSize = 11
			rc.Name.TextSize = 16
			rc.Tag.TextSize = 11
		end
	end
end
layoutReveal(5)

local revealHint = label({
	Position = UDim2.fromOffset(346, 330),
	Size = UDim2.fromOffset(440, 60),
	Text = "Pull to audition new singers. You start with 500 Tickets, and earn 15 per cleared wave and 100 per stage victory.",
	TextWrapped = true,
	Font = Enum.Font.Gotham,
	TextSize = 14,
	TextColor3 = P.Ink,
	ZIndex = 21,
}, auditionsTab)

-- Roster list.
local rosterRows = {}
local selectedRosterSlot = 1
for i, c in Gacha.Characters do
	local row = frame({
		Position = UDim2.fromOffset(0, (i - 1) * 43),
		Size = UDim2.fromOffset(500, 39),
		BackgroundColor3 = Color3.fromRGB(250, 242, 222),
		ZIndex = 20,
	}, rosterTab)
	corner(row, 8)
	local stripe = frame({ Size = UDim2.new(0, 8, 1, 0), BackgroundColor3 = P.PanelEdge, ZIndex = 21 }, row)
	corner(stripe, 4)
	local nm = label({ Position = UDim2.fromOffset(18, 2), Size = UDim2.fromOffset(200, 20), Text = c.Name, TextXAlignment = Enum.TextXAlignment.Left, TextSize = 16, TextColor3 = P.Ink, ZIndex = 21 }, row)
	local info = label({ Position = UDim2.fromOffset(18, 20), Size = UDim2.fromOffset(250, 17), Text = "", TextXAlignment = Enum.TextXAlignment.Left, Font = Enum.Font.Gotham, TextSize = 12, TextColor3 = Color3.fromRGB(90, 70, 50), ZIndex = 21 }, row)
	local stars = label({ Position = UDim2.fromOffset(270, 0), Size = UDim2.fromOffset(110, 39), Text = "", TextSize = 16, TextColor3 = Color3.fromRGB(190, 140, 30), ZIndex = 21 }, row)
	local equip = button({ AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -6, 0.5, 0), Size = UDim2.fromOffset(100, 30), BackgroundColor3 = P.Crimson, Text = "Equip", TextSize = 14, ZIndex = 21 }, row)
	corner(equip, 6)
	rosterRows[c.Id] = { Row = row, Stripe = stripe, Name = nm, Info = info, Stars = stars, Equip = equip }
end

local slotButtons = {}
label({ Position = UDim2.fromOffset(520, 0), Size = UDim2.fromOffset(260, 24), Text = "Active shop slots", TextXAlignment = Enum.TextXAlignment.Left, TextSize = 16, TextColor3 = P.Ink, ZIndex = 20 }, rosterTab)
for i = 1, 5 do
	local b = button({
		Position = UDim2.fromOffset(520, 30 + (i - 1) * 52),
		Size = UDim2.fromOffset(250, 46),
		BackgroundColor3 = P.Wood,
		Text = tostring(i),
		TextSize = 16,
		ZIndex = 20,
	}, rosterTab)
	corner(b, 8)
	stroke(b, P.GoldMuted, 1)
	slotButtons[i] = b
end
label({ Position = UDim2.fromOffset(520, 296), Size = UDim2.fromOffset(250, 80), Text = "Pick a slot, then press Equip on a singer. Equipping a singer already in the shop swaps the two slots.", TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, Font = Enum.Font.Gotham, TextSize = 13, TextColor3 = P.Ink, ZIndex = 20 }, rosterTab)

local lastPullSeq = 0

local function rarityColor(id: string): Color3
	local r = Gacha.RarityOf(id)
	return if r then r.Color else P.PanelEdge
end

local function showPullResults(results: { any })
	clearRevealPortraits()
	layoutReveal(#results)
	for i, rc in revealCards do
		local res = results[i]
		rc.Card.Visible = res ~= nil
		if res then
			local rarity = Gacha.RarityOf(res.Id)
			local def = Config.Singers[res.Id]
			local color = rarityColor(res.Id)
			rc.Edge.Color = color
			rc.Glow.Color = color
			rc.Badge.Text = if rarity then rarity.Name else ""
			rc.Badge.TextColor3 = color
			rc.Name.Text = if def then def.Name else res.Id
			local splash = splashIdFor(res.Id)
			if splash ~= "" then
				rc.Image.Image = splash
				rc.Image.Visible = true
				rc.View.Visible = false
			else
				rc.Image.Visible = false
				rc.View.Visible = true
				buildPortrait(rc, res.Id, color, i)
			end
			if res.New then
				rc.Tag.Text = "NEW!"
			elseif res.Refund and res.Refund > 0 then
				rc.Tag.Text = "+" .. tostring(res.Refund) .. " Tickets"
			else
				rc.Tag.Text = "Rank " .. tostring(res.Rank or 1)
			end
			rc.Card.BackgroundTransparency = 1
			TweenService:Create(rc.Card, TweenInfo.new(0.25 + i * 0.08), { BackgroundTransparency = 0 }):Play()
		end
	end
	revealHint.Visible = false
end

function refreshAuditions()
	if not state then
		return
	end
	local tickets = state.Tickets or 0
	auditionsButton.Text = "Auditions (" .. tostring(tickets) .. ")"
	ticketLabel.Text = "Tickets " .. tostring(tickets)
	pityLabel.Text = string.format(
		"Pity: Rare or better within %d pulls\nEpic or better within %d pulls",
		math.max(0, Gacha.RarePity - (state.SinceRare or 0)),
		math.max(0, Gacha.EpicPity - (state.SinceEpic or 0))
	)
	pull1.BackgroundTransparency = if tickets < Gacha.PullCost then 0.5 else 0
	pull5.BackgroundTransparency = if tickets < Gacha.FivePullCost then 0.5 else 0

	if (state.PullSeq or 0) ~= lastPullSeq then
		lastPullSeq = state.PullSeq or 0
		showPullResults(state.PullResults or {})
	end

	local loadout = state.Loadout or slotVoice
	for i, b in slotButtons do
		local id = loadout[i]
		local def = if id then Config.Singers[id] else nil
		b.Text = tostring(i) .. "   " .. (if def then def.Name else "Empty")
		b.BackgroundColor3 = if i == selectedRosterSlot then P.Crimson else P.Wood
	end
	for _, c in Gacha.Characters do
		local row = rosterRows[c.Id]
		local owned = state.Owned and state.Owned[c.Id] == true
		local rarity = Gacha.RarityOf(c.Id)
		row.Stripe.BackgroundColor3 = rarityColor(c.Id)
		local rank = (state.Ranks and state.Ranks[c.Id]) or 0
		row.Stars.Text = if rank > 0 then string.rep("*", rank) else ""
		local slot = table.find(loadout, c.Id)
		row.Info.Text = (if rarity then rarity.Name .. " " .. rarity.Label else "") .. "  $" .. tostring(Config.Singers[c.Id].Cost) .. (if owned then "" else "  Locked") .. (if slot then "  Slot " .. tostring(slot) else "")
		row.Row.BackgroundTransparency = if owned then 0 else 0.45
		row.Equip.Visible = owned
		row.Equip.Text = if slot then "In slot " .. tostring(slot) else "Equip"
	end
end

local function setAuditionsTab(which: string)
	auditionsTab.Visible = which == "auditions"
	rosterTab.Visible = which == "roster"
	tabAuditions.BackgroundColor3 = if which == "auditions" then P.Crimson else P.Wood
	tabRoster.BackgroundColor3 = if which == "roster" then P.Crimson else P.Wood
end

auditionsButton.Activated:Connect(function()
	cancelPlacement()
	auditionsOverlay.Visible = true
	refresh()
end)
auditionsClose.Activated:Connect(function()
	auditionsOverlay.Visible = false
	clearRevealPortraits()
	for _, rc in revealCards do
		rc.Card.Visible = false
	end
	revealHint.Visible = true
	refresh()
end)
tabAuditions.Activated:Connect(function()
	setAuditionsTab("auditions")
end)
tabRoster.Activated:Connect(function()
	setAuditionsTab("roster")
end)
pull1.Activated:Connect(function()
	remote("PullAudition"):FireServer(1)
end)
pull5.Activated:Connect(function()
	remote("PullAudition"):FireServer(5)
end)
for i, b in slotButtons do
	b.Activated:Connect(function()
		selectedRosterSlot = i
		refreshAuditions()
	end)
end
for _, c in Gacha.Characters do
	rosterRows[c.Id].Equip.Activated:Connect(function()
		remote("EquipLoadout"):FireServer(selectedRosterSlot, c.Id)
	end)
end

function refreshWaveBanner()
	if not state then
		return
	end
	local seq = state.WaveClearSeq or 0
	if seq ~= lastWaveClearSeq then
		lastWaveClearSeq = seq
		waveBanner.Text = "+" .. tostring(state.WaveClearGold or 0) .. "g Wave Clear!"
		waveBanner.Visible = true
		waveBannerUntil = os.clock() + 1.8
	end
end

--------------------------------------------------------------------------------
-- Wiring
--------------------------------------------------------------------------------

for slot, card in shopCards do
	card.Activated:Connect(function()
		local voice = slotVoice[slot]
		if voice then
			beginPlacement(voice)
		end
	end)
end

leftCard.Activated:Connect(function()
	if localSelected then
		remote("UpgradeSinger"):FireServer(localSelected, "left")
	end
end)
rightCard.Activated:Connect(function()
	if localSelected then
		remote("UpgradeSinger"):FireServer(localSelected, "right")
	end
end)
for mode, b in targetButtons do
	b.Activated:Connect(function()
		if localSelected then
			remote("SetTargetMode"):FireServer(localSelected, mode)
		end
	end)
end
sellButton.Activated:Connect(function()
	if localSelected then
		remote("SellSinger"):FireServer(localSelected)
		localSelected = nil
	end
end)
backButton.Activated:Connect(function()
	localSelected = nil
	remote("SelectSinger"):FireServer(nil)
	refresh()
end)
roundButton.Activated:Connect(function()
	remote("StartOrToggleSpeed"):FireServer()
end)
restartButton.Activated:Connect(function()
	cancelPlacement()
	localSelected = nil
	remote("RestartGame"):FireServer()
end)
retryButton.Activated:Connect(function()
	localSelected = nil
	remote("RestartGame"):FireServer()
end)
nextStageButton.Activated:Connect(function()
	if state and state.StageIndex < state.StageCount then
		localSelected = nil
		stageCurtain()
		remote("SelectStage"):FireServer(state.StageIndex + 1)
	end
end)
muteButton.Activated:Connect(toggleMute)

local function openStages()
	cancelPlacement()
	stagesOverlay.Visible = true
	refresh()
end
stagesButton.Activated:Connect(openStages)
-- The end card button becomes Home (wired with the Home screen).
stagesClose.Activated:Connect(function()
	stagesOverlay.Visible = false
	refresh()
end)
unlockAllButton.Activated:Connect(function()
	remote("SetUnlockAll"):FireServer(not (state and state.UnlockAll))
end)
for i, node in stageNodes do
	node.Activated:Connect(function()
		if state and i <= (state.UnlockedStage or 1) then
			stagesOverlay.Visible = false
			localSelected = nil
			stageCurtain()
			remote("SelectStage"):FireServer(i)
		else
			showToast("Clear the earlier stages to unlock this one.")
		end
	end)
end
andyOk.Activated:Connect(function()
	andyDismissed = true
	refresh()
end)

coachNext.Activated:Connect(function()
	advanceTip()
	refreshCoach()
end)
coachSkip.Activated:Connect(function()
	_tipsSkipped = true
	refreshCoach()
end)
tipsButton.Activated:Connect(function()
	_tipsSkipped = false
	refreshCoach()
end)

local HOTKEYS: { [Enum.KeyCode]: number } = {
	[Enum.KeyCode.One] = 1,
	[Enum.KeyCode.Two] = 2,
	[Enum.KeyCode.Three] = 3,
	[Enum.KeyCode.Four] = 4,
	[Enum.KeyCode.Five] = 5,
}

UserInputService.InputBegan:Connect(function(input, processed)
	local touchTap = input.UserInputType == Enum.UserInputType.Touch
	local mouseTap = input.UserInputType == Enum.UserInputType.MouseButton1
	if touchTap or mouseTap then
		local pos = Vector2.new(input.Position.X, input.Position.Y)
		if not processed or not pointerOverUi(pos) then
			onBoardTap(pos)
		end
		return
	end
	if input.UserInputType == Enum.UserInputType.MouseButton2 then
		cancelPlacement()
		return
	end
	if processed then
		return
	end
	local key = input.KeyCode
	if key == Enum.KeyCode.Escape then
		cancelPlacement()
		stagesOverlay.Visible = false
		localSelected = nil
		remote("SelectSinger"):FireServer(nil)
		refresh()
	elseif key == Enum.KeyCode.Space then
		if not modalOpen() and front.Mode == "play" then
			remote("StartOrToggleSpeed"):FireServer()
		end
	elseif HOTKEYS[key] then
		local voice = slotVoice[HOTKEYS[key]]
		if voice then
			beginPlacement(voice)
		end
	elseif key == Enum.KeyCode.S then
		if localSelected then
			remote("SellSinger"):FireServer(localSelected)
			localSelected = nil
		end
	elseif key == Enum.KeyCode.Period then
		if localSelected then
			remote("UpgradeSinger"):FireServer(localSelected, "right")
		end
	elseif key == Enum.KeyCode.Comma then
		if localSelected then
			remote("UpgradeSinger"):FireServer(localSelected, "left")
		end
	end
end)

remote("StateUpdate").OnClientEvent:Connect(function(newState)
	state = newState
	refresh()
end)

task.spawn(function()
	local ok, initial = pcall(function()
		return (remotes:WaitForChild("GetState") :: RemoteFunction):InvokeServer()
	end)
	if ok and initial and not state then
		state = initial
		refresh()
	end
end)

RunService.RenderStepped:Connect(function(dt)
	if front.Mode == "play" then
		fitCamera()
	end
	if front.Update then
		front.Update(dt)
	end
	if placing then
		if UserInputService.MouseEnabled then
			local m = UserInputService:GetMouseLocation()
			local inset = GuiService:GetGuiInset()
			updatePreview(Vector2.new(m.X - inset.X, m.Y - inset.Y))
		end
	end
	animateGhost(dt)
	if toastLabel.Visible and os.clock() > toastUntil then
		toastLabel.Visible = false
	end
	if waveBanner.Visible and os.clock() > waveBannerUntil then
		waveBanner.Visible = false
	end
	if #revealPortraits > 0 and auditionsOverlay.Visible then
		revealClock += dt
		for _, p in revealPortraits do
			local turn = p.BaseYaw + math.sin(revealClock * 0.6 + p.Phase) * math.rad(6)
			SingerModels.Pose(p.Rig, CFrame.new(0, 0, 0), dt, revealClock + p.Phase, turn)
		end
	end
end)

UserInputService.TouchMoved:Connect(function(touch)
	if placing then
		updatePreview(Vector2.new(touch.Position.X, touch.Position.Y))
	end
end)

local function layoutTopBar()
	if not camera then
		return
	end
	stageLabel.Visible = camera.ViewportSize.X >= 1000
end
layoutTopBar()
if camera then
	camera:GetPropertyChangedSignal("ViewportSize"):Connect(layoutTopBar)
end


--------------------------------------------------------------------------------
-- Splash art and card-game Home screen
--------------------------------------------------------------------------------


local function setupFrontScreens()
	local TweenService2 = TweenService
	local DIORAMA_AT = Vector3.new(0, 0, -320)

	local function deco(props: { [string]: any }, parent: Instance): Part
		local p = Instance.new("Part")
		p.Anchored = true
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.TopSurface = Enum.SurfaceType.Smooth
		p.BottomSurface = Enum.SurfaceType.Smooth
		p.Material = Enum.Material.SmoothPlastic
		for k, v in props do
			(p :: any)[k] = v
		end
		p.Parent = parent
		return p
	end

	-- Live 3D concert diorama, far from the playable stage.
	local old = Workspace:FindFirstChild("SplashDiorama")
	if old then
		old:Destroy()
	end
	local diorama = Instance.new("Folder")
	diorama.Name = "SplashDiorama"
	diorama.Parent = Workspace
	local base = DIORAMA_AT

	-- Huge dark floor and a tall backdrop wall so no skybox shows around the set.
	deco({ Name = "DioramaFloor", Size = Vector3.new(900, 2, 900), Position = base + Vector3.new(0, -1, 0), Color = Color3.fromRGB(34, 20, 16), Material = Enum.Material.WoodPlanks }, diorama)
	deco({ Name = "DioramaBackWall", Size = Vector3.new(900, 300, 2), Position = base + Vector3.new(0, 150, -60), Color = Color3.fromRGB(28, 12, 16), Material = Enum.Material.Fabric }, diorama)

	-- Curved walnut and crimson riser with gold trim.
	local walnut = Color3.fromRGB(92, 58, 30)
	local crimson = Color3.fromRGB(122, 18, 38)
	for step = 0, 2 do
		local radius = 26 - step * 3
		local y = step * 0.7
		for i = -7, 7 do
			local a = math.rad(i * 9)
			local x = math.sin(a) * radius
			local z = -math.cos(a) * radius + 16
			local seg = deco({
				Name = "Riser",
				Size = Vector3.new(4.4, 0.7 + y, 3.2),
				Color = if step == 2 then crimson else walnut,
				Material = if step == 2 then Enum.Material.Fabric else Enum.Material.Wood,
			}, diorama)
			seg.CFrame = CFrame.new(base + Vector3.new(x, (0.7 + y) / 2, z)) * CFrame.Angles(0, -a, 0)
			local trim = deco({ Name = "RiserTrim", Size = Vector3.new(4.4, 0.12, 0.3), Color = P.GoldMuted, Material = Enum.Material.Metal }, diorama)
			trim.CFrame = CFrame.new(base + Vector3.new(x, 0.7 + y + 0.02, z)) * CFrame.Angles(0, -a, 0) * CFrame.new(0, 0, 1.45)
		end
	end

	-- Burgundy velvet curtain backdrop with gold valance and side drapes.
	for i = -9, 9 do
		local fold = deco({
			Name = "CurtainFold",
			Size = Vector3.new(2.6, 30, if i % 2 == 0 then 1.6 else 1.1),
			Position = base + Vector3.new(i * 2.5, 15, -24),
			Color = if i % 2 == 0 then Color3.fromRGB(122, 18, 38) else Color3.fromRGB(92, 12, 28),
			Material = Enum.Material.Fabric,
		}, diorama)
		fold.Parent = diorama
	end
	deco({ Name = "Valance", Size = Vector3.new(50, 3.2, 2.4), Position = base + Vector3.new(0, 28.5, -23), Color = Color3.fromRGB(84, 12, 26), Material = Enum.Material.Fabric }, diorama)
	deco({ Name = "ValanceTrim", Size = Vector3.new(50, 0.5, 2.6), Position = base + Vector3.new(0, 26.8, -23), Color = P.GoldLight, Material = Enum.Material.Metal }, diorama)
	for _, sx in { -1, 1 } do
		deco({ Name = "SideDrape", Size = Vector3.new(4, 30, 3), Position = base + Vector3.new(sx * 25, 15, -22), Color = Color3.fromRGB(100, 14, 32), Material = Enum.Material.Fabric }, diorama)
		deco({ Name = "GoldColumn", Size = Vector3.new(1.2, 30, 1.2), Position = base + Vector3.new(sx * 28, 15, -22), Color = P.GoldMuted, Material = Enum.Material.Metal }, diorama)
	end

	-- Warm golden spotlights: glowing lamps and soft beams.
	for _, sx in { -1, 0, 1 } do
		local lamp = deco({ Name = "SpotLamp", Size = Vector3.new(1.6, 1.6, 1.6), Position = base + Vector3.new(sx * 16, 27, 14), Color = Color3.fromRGB(255, 226, 150), Material = Enum.Material.Neon }, diorama)
		lamp.Shape = Enum.PartType.Ball
		local light = Instance.new("SpotLight")
		light.Face = Enum.NormalId.Bottom
		light.Angle = 50
		light.Range = 40
		light.Brightness = 3
		light.Color = Color3.fromRGB(255, 214, 150)
		light.Parent = lamp
		local beam = deco({
			Name = "SpotBeam",
			Size = Vector3.new(7, 24, 7),
			Color = Color3.fromRGB(255, 220, 150),
			Material = Enum.Material.Neon,
			Transparency = 0.88,
		}, diorama)
		beam.CFrame = CFrame.new(base + Vector3.new(sx * 9, 14, 2)) * CFrame.Angles(math.rad(sx * 8), 0, math.rad(-sx * 14))
	end

	-- Floating 3D musical notes.
	local notes: { { Stem: Part, Head: Part, At: Vector3, Phase: number } } = {}
	for i = 1, 12 do
		local a = i * 2.399
		local at = base + Vector3.new(math.cos(a) * (8 + (i % 4) * 4), 9 + (i % 5) * 2.2, -6 + math.sin(a) * 8)
		local stem = deco({ Name = "NoteStem", Size = Vector3.new(0.22, 2.2, 0.22), Color = P.GoldLight, Material = Enum.Material.Neon }, diorama)
		local head = deco({ Name = "NoteHead", Size = Vector3.new(1.1, 0.8, 0.6), Color = if i % 3 == 0 then P.Cream else P.GoldLight, Material = Enum.Material.Neon }, diorama)
		head.Shape = Enum.PartType.Ball
		table.insert(notes, { Stem = stem, Head = head, At = at, Phase = i * 0.7 })
	end

	-- R15 choir ensemble in a semi-circle, Andy conducting in the center front.
	local cast = {
		{ Voice = "bass", X = -12, Z = -6 },
		{ Voice = "tenor", X = -6.5, Z = -8.5 },
		{ Voice = "alto", X = 6.5, Z = -8.5 },
		{ Voice = "soprano", X = 12, Z = -6 },
		{ Voice = "andy", X = 0, Z = -1 },
	}
	local rigs: { any } = {}
	for i, c in cast do
		local rig = SingerModels.Create(c.Voice)
		rig.Model.Parent = diorama
		local at = base + Vector3.new(c.X, 2.1, c.Z)
		-- Andy faces the choir (toward the curtain); the singers face the audience.
		-- Singers face the audience (+Z); Andy faces the choir and the curtain (-Z).
		local yaw = if c.Voice == "andy" then 0 else math.pi
		table.insert(rigs, { Rig = rig, At = at, Yaw = yaw, Phase = i * 1.3, NextSing = 1 + i * 0.6 })
	end

	local dioramaClock = 0
	local function animateDiorama(dt: number)
		dioramaClock += dt
		local t = dioramaClock
		for _, n in notes do
			local bob = math.sin(t * 1.1 + n.Phase) * 0.6
			local sway = math.sin(t * 0.6 + n.Phase) * 0.4
			local cf = CFrame.new(n.At + Vector3.new(sway, bob, 0)) * CFrame.Angles(0, t * 0.3 + n.Phase, math.rad(12))
			n.Stem.CFrame = cf * CFrame.new(0.4, 0.9, 0)
			n.Head.CFrame = cf
		end
		for _, r in rigs do
			if t >= r.NextSing then
				SingerModels.Sing(r.Rig)
				r.NextSing = t + 2.2 + (r.Phase % 1.5)
			end
			SingerModels.Pose(r.Rig, CFrame.new(r.At), dt, t + r.Phase, r.Yaw)
		end
	end

	local function frameDiorama()
		if not camera then
			return
		end
		camera.CameraType = Enum.CameraType.Scriptable
		camera.FieldOfView = 40
		local vp = camera.ViewportSize
		local aspect = if vp.Y > 0 then vp.X / vp.Y else 16 / 9
		local dist = 40
		if aspect < 1.3 then
			dist = 40 * math.min(2.2, 1.3 / aspect)
		end
		local t = os.clock()
		local driftX = math.sin(t * 0.12) * 3
		local driftY = math.sin(t * 0.09) * 0.6
		local target = base + Vector3.new(0, 6.5, -6)
		local eye = base + Vector3.new(driftX, 11 + driftY, -6 + dist)
		camera.CFrame = CFrame.lookAt(eye, target)
	end

	-- Overlay GUI (same ScreenGui as the HUD so modals can sit above it).
	local splash = frame({
		Name = "SplashScreen",
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		Visible = false,
		Active = true,
		ZIndex = 8,
	}, gui)
	local home = frame({
		Name = "HomeScreen",
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Color3.fromRGB(24, 12, 10),
		BackgroundTransparency = 0.42,
		Visible = false,
		Active = true,
		ZIndex = 8,
	}, gui)

	local splashImage = Instance.new("ImageLabel")
	splashImage.Name = "SplashImage"
	splashImage.Size = UDim2.fromScale(1, 1)
	splashImage.BackgroundTransparency = 1
	splashImage.ScaleType = Enum.ScaleType.Crop
	splashImage.Image = Config.SPLASH_IMAGE_ID or ""
	splashImage.Visible = (Config.SPLASH_IMAGE_ID or "") ~= ""
	splashImage.ZIndex = 8
	splashImage.Parent = splash

	-- Title emblem.
	local emblem = frame({
		Name = "TitleEmblem",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0.06, 0),
		Size = UDim2.fromOffset(520, 150),
		BackgroundColor3 = Color3.fromRGB(58, 14, 24),
		BackgroundTransparency = 0.08,
		ZIndex = 9,
	}, splash)
	corner(emblem, 18)
	stroke(emblem, P.GoldLight, 4)
	local emblemScale = Instance.new("UIScale")
	emblemScale.Parent = emblem
	-- Musical note crest.
	local crest = frame({
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, 0, 0),
		Size = UDim2.fromOffset(54, 54),
		BackgroundColor3 = P.GoldLight,
		Rotation = 0,
		ZIndex = 10,
	}, emblem)
	corner(crest, 27)
	stroke(crest, Color3.fromRGB(58, 14, 24), 3)
	label({ Size = UDim2.fromScale(1, 1), Text = "J", Font = Enum.Font.Bodoni, TextSize = 40, TextColor3 = Color3.fromRGB(58, 14, 24), ZIndex = 11 }, crest)
	label({
		Position = UDim2.fromOffset(0, 30),
		Size = UDim2.new(1, 0, 0, 70),
		Text = "Parting Notes",
		Font = Enum.Font.Bodoni,
		TextSize = 60,
		TextColor3 = P.GoldLight,
		ZIndex = 10,
	}, emblem)
	label({
		Position = UDim2.fromOffset(0, 104),
		Size = UDim2.new(1, 0, 0, 30),
		Text = "Choir vs. Notes",
		Font = Enum.Font.GothamBold,
		TextSize = 22,
		TextColor3 = P.Cream,
		ZIndex = 10,
	}, emblem)

	local playButton = button({
		Name = "PlayButton",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -70),
		Size = UDim2.fromOffset(240, 72),
		BackgroundColor3 = P.GoldLight,
		Text = "PLAY",
		TextSize = 36,
		TextColor3 = Color3.fromRGB(58, 14, 24),
		ZIndex = 9,
	}, splash)
	corner(playButton, 16)
	stroke(playButton, Color3.fromRGB(120, 80, 20), 3)
	label({
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -36),
		Size = UDim2.fromOffset(360, 24),
		Text = "Click or press Space to enter",
		Font = Enum.Font.Gotham,
		TextSize = 16,
		TextColor3 = P.Cream,
		ZIndex = 9,
	}, splash)

	-- Home header.
	local homeHeader = frame({
		Name = "HomeHeader",
		Size = UDim2.new(1, 0, 0, 58),
		BackgroundColor3 = INK_PANEL,
		BackgroundTransparency = 0.1,
		ZIndex = 9,
	}, home)
	stroke(homeHeader, P.GoldMuted, 1)
	local miniCrest = frame({
		Position = UDim2.fromOffset(14, 10),
		Size = UDim2.fromOffset(38, 38),
		BackgroundColor3 = P.GoldLight,
		ZIndex = 10,
	}, homeHeader)
	corner(miniCrest, 19)
	label({ Size = UDim2.fromScale(1, 1), Text = "J", Font = Enum.Font.Bodoni, TextSize = 28, TextColor3 = Color3.fromRGB(58, 14, 24), ZIndex = 11 }, miniCrest)
	label({
		Name = "HomeTitle",
		Position = UDim2.fromOffset(62, 0),
		Size = UDim2.fromOffset(220, 58),
		Text = "Parting Notes",
		TextXAlignment = Enum.TextXAlignment.Left,
		Font = Enum.Font.Bodoni,
		TextSize = 30,
		TextColor3 = P.GoldLight,
		ZIndex = 10,
	}, homeHeader)
	local function headerBadge(name: string, rightOffset: number, width: number, color: Color3): TextLabel
		local holder = frame({
			Name = name,
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.new(1, -rightOffset, 0, 11),
			Size = UDim2.fromOffset(width, 36),
			BackgroundColor3 = Color3.fromRGB(22, 15, 10),
			ZIndex = 10,
		}, homeHeader)
		corner(holder, 18)
		stroke(holder, P.PanelEdge, 1)
		return label({ Size = UDim2.fromScale(1, 1), TextColor3 = color, TextSize = 17, ZIndex = 11 }, holder)
	end
	local homeMute = button({
		Name = "HomeMute",
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -12, 0, 11),
		Size = UDim2.fromOffset(76, 36),
		BackgroundColor3 = P.Wood,
		Text = "Mute",
		ZIndex = 10,
	}, homeHeader)
	corner(homeMute, 8)
	stroke(homeMute, P.GoldMuted, 1)
	local homeTickets = headerBadge("HomeTickets", 98, 130, P.GoldLight)
	local homeUnlocked = headerBadge("HomeUnlocked", 238, 150, P.Cream)

	-- Mode cards.
	local cardHolder = frame({
		Name = "ModeCards",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, 0.56, 0),
		Size = UDim2.new(1, -32, 1, -110),
		BackgroundTransparency = 1,
		ZIndex = 9,
	}, home)

	type ModeCard = { Button: TextButton, Scale: UIScale, Badge: TextLabel, Caption: TextLabel }
	local modeCards: { ModeCard } = {}
	local cardDefs = {
		{ Id = "stages", Title = "Play Stages", Caption = "Concert Hall, Stages 1 to 5", Mark = "I", Color = Color3.fromRGB(122, 18, 38) },
		{ Id = "auditions", Title = "Auditions", Caption = "Pull new singers with Tickets", Mark = "II", Color = Color3.fromRGB(78, 36, 120) },
		{ Id = "roster", Title = "Roster & Loadout", Caption = "Build your 5-singer deck", Mark = "III", Color = Color3.fromRGB(20, 96, 78) },
		{ Id = "guide", Title = "Guide", Caption = "How to play", Mark = "IV", Color = Color3.fromRGB(28, 46, 84) },
	}
	for i, def in cardDefs do
		local card = button({
			Name = "Card" .. def.Id,
			AnchorPoint = Vector2.new(0.5, 0.5),
			BackgroundColor3 = def.Color,
			Text = "",
			AutoButtonColor = false,
			ZIndex = 10,
		}, cardHolder)
		corner(card, 16)
		stroke(card, P.GoldLight, 3)
		local inner = frame({
			Position = UDim2.fromOffset(8, 8),
			Size = UDim2.new(1, -16, 1, -16),
			BackgroundTransparency = 1,
			ZIndex = 11,
		}, card)
		stroke(inner, P.GoldMuted, 1)
		corner(inner, 12)
		local scale = Instance.new("UIScale")
		scale.Parent = card
		local icon = frame({
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.new(0.5, 0, 0, 22),
			Size = UDim2.fromOffset(64, 64),
			BackgroundColor3 = Color3.fromRGB(20, 12, 10),
			BackgroundTransparency = 0.35,
			ZIndex = 11,
		}, card)
		corner(icon, 32)
		stroke(icon, P.GoldLight, 2)
		label({ Size = UDim2.fromScale(1, 1), Text = def.Mark, Font = Enum.Font.Bodoni, TextSize = 30, TextColor3 = P.GoldLight, ZIndex = 12 }, icon)
		label({
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.new(0.5, 0, 0, 98),
			Size = UDim2.new(1, -16, 0, 60),
			Text = def.Title,
			TextWrapped = true,
			Font = Enum.Font.Bodoni,
			TextSize = 28,
			TextColor3 = P.GoldLight,
			ZIndex = 11,
		}, card)
		local caption = label({
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.new(0.5, 0, 0, 160),
			Size = UDim2.new(1, -20, 0, 48),
			Text = def.Caption,
			TextWrapped = true,
			Font = Enum.Font.Gotham,
			TextSize = 15,
			TextColor3 = P.Cream,
			ZIndex = 11,
		}, card)
		local badge = label({
			AnchorPoint = Vector2.new(0.5, 1),
			Position = UDim2.new(0.5, 0, 1, -18),
			Size = UDim2.new(1, -28, 0, 32),
			BackgroundTransparency = 0.25,
			BackgroundColor3 = Color3.fromRGB(16, 10, 8),
			Text = "",
			TextSize = 15,
			TextColor3 = P.Cream,
			ZIndex = 11,
		}, card)
		corner(badge, 10)
		stroke(badge, P.GoldMuted, 1)
		card.MouseEnter:Connect(function()
			TweenService2:Create(scale, TweenInfo.new(0.12), { Scale = 1.05 }):Play()
		end)
		card.MouseLeave:Connect(function()
			TweenService2:Create(scale, TweenInfo.new(0.12), { Scale = 1 }):Play()
		end)
		modeCards[i] = { Button = card, Scale = scale, Badge = badge, Caption = caption }
	end

	local function layoutHome()
		if not camera then
			return
		end
		local vp = camera.ViewportSize
		local portrait = vp.X < 760
		local title = homeHeader:FindFirstChild("HomeTitle") :: TextLabel
		title.Visible = vp.X >= 620
		if portrait then
			local w = math.min(vp.X - 32, 520)
			local h = math.max(120, (vp.Y - 58 - 40) / 2 - 10)
			cardHolder.Size = UDim2.new(0, w, 0, h * 2 + 16)
			for i, c in modeCards do
				local col = (i - 1) % 2
				local row = math.floor((i - 1) / 2)
				c.Button.Size = UDim2.new(0.5, -8, 0, h)
				c.Button.Position = UDim2.new(0.25 + col * 0.5, 0, 0, row * (h + 16) + h / 2)
			end
		else
			local w = math.min(vp.X - 48, 1120)
			local h = math.min(vp.Y - 130, 340)
			cardHolder.Size = UDim2.fromOffset(w, h)
			for i, c in modeCards do
				c.Button.Size = UDim2.new(0.25, -14, 1, 0)
				c.Button.Position = UDim2.new((i - 0.5) / 4, 0, 0.5, 0)
			end
		end
		local emblemW = math.min(520, vp.X - 32)
		emblem.Size = UDim2.fromOffset(emblemW, 150)
		emblemScale.Scale = math.min(1, emblemW / 520)
	end
	layoutHome()
	if camera then
		camera:GetPropertyChangedSignal("ViewportSize"):Connect(layoutHome)
	end

	-- Guide modal.
	local guideOverlay = frame({
		Name = "GuideOverlay",
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Color3.new(0, 0, 0),
		BackgroundTransparency = 0.45,
		Visible = false,
		Active = true,
		ZIndex = 24,
	}, gui)
	local guideCard = frame({
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(640, 470),
		BackgroundColor3 = P.Cream,
		ZIndex = 25,
	}, guideOverlay)
	corner(guideCard, 14)
	stroke(guideCard, P.GoldMuted, 3)
	local guideScale = Instance.new("UIScale")
	guideScale.Parent = guideCard
	label({
		Position = UDim2.fromOffset(0, 14),
		Size = UDim2.new(1, 0, 0, 42),
		Text = "How to Play",
		Font = Enum.Font.Bodoni,
		TextSize = 34,
		TextColor3 = P.Crimson,
		ZIndex = 26,
	}, guideCard)
	local guideScroll = Instance.new("ScrollingFrame")
	guideScroll.Position = UDim2.fromOffset(24, 64)
	guideScroll.Size = UDim2.new(1, -48, 1, -130)
	guideScroll.BackgroundTransparency = 1
	guideScroll.BorderSizePixel = 0
	guideScroll.ScrollBarThickness = 6
	guideScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
	guideScroll.CanvasSize = UDim2.new()
	guideScroll.ZIndex = 26
	guideScroll.Parent = guideCard
	label({
		Size = UDim2.new(1, -8, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		TextWrapped = true,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Top,
		Font = Enum.Font.Gotham,
		TextSize = 16,
		TextColor3 = P.Ink,
		ZIndex = 26,
		Text = table.concat({
			"Controls: keys 1 to 5 pick a singer from your loadout. Click a shop card, then click the floor to place it. Right-click or Esc cancels. Start or Space begins a wave, then switches 1x and 2x. Click a placed singer to upgrade, change targeting, or sell. Hold Shift or tap ? for full upgrade details.",
			"",
			"Singers: Soprano is the solo lead, Alto earns bonus gold and boosts nearby singers, Tenor hits groups with splash damage, and Bass hits hard. More singers can be won in Auditions.",
			"",
			"Upgrades: each singer has two paths. The crosspath limit is 3/2 or 2/3 at most.",
			"",
			"Notes: Jazz notes (purple) take at most 10 damage per hit, so fast or multi-hit singers shine. Folk notes (armored brown) ignore hits under 20 damage, so heavy hits or the Alto aura shine.",
			"",
			"Between rounds: at 1x the game waits for Next or Space. At 2x the next wave starts by itself after 3 seconds, still at 2x.",
			"",
			"Each cleared wave pays bonus gold and Tickets. Spend Tickets in Auditions.",
		}, "\n"),
	}, guideScroll)
	local guideClose = button({
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -16),
		Size = UDim2.fromOffset(140, 42),
		BackgroundColor3 = P.Crimson,
		Text = "Close",
		ZIndex = 26,
	}, guideCard)
	corner(guideClose, 8)
	local function layoutGuide()
		if camera then
			local vp = camera.ViewportSize
			guideScale.Scale = math.min(1, (vp.X - 24) / 640, (vp.Y - 24) / 470)
		end
	end
	layoutGuide()

	-- Play top bar Home button, and Home on the end card.
	local homeButton = topButton("Home", 442, 76, "Home")
	local endHomeButton = button({
		Name = "EndHome",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -22),
		Size = UDim2.fromOffset(0, 0),
		Visible = false,
		Text = "",
	}, endCard)

	local function setMode(mode: string)
		front.Mode = mode
		splash.Visible = mode == "splash"
		home.Visible = mode == "home"
		if mode ~= "play" then
			guideOverlay.Visible = false
		end
	end

	local function goHome()
		cancelPlacement()
		localSelected = nil
		stagesOverlay.Visible = false
		auditionsOverlay.Visible = false
		guideOverlay.Visible = false
		andyDismissed = true
		setMode("home")
		-- Reset the run so nothing keeps playing behind the Home screen.
		remote("RestartGame"):FireServer()
	end

	local function enterPlay(index: number?)
		stagesOverlay.Visible = false
		auditionsOverlay.Visible = false
		guideOverlay.Visible = false
		localSelected = nil
		stageCurtain()
		if index then
			remote("SelectStage"):FireServer(index)
		end
		setMode("play")
	end

	playButton.Activated:Connect(function()
		setMode("home")
	end)
	homeMute.Activated:Connect(toggleMute)
	homeButton.Activated:Connect(goHome)

	-- Home on the end card replaces the old Stages button spot; Stages stays in the top bar.
	endStagesButton.Text = "Home"
	endStagesButton.Activated:Connect(goHome)
	endHomeButton.Visible = false

	modeCards[1].Button.Activated:Connect(function()
		cancelPlacement()
		stagesOverlay.Visible = true
		refresh()
	end)
	modeCards[2].Button.Activated:Connect(function()
		setAuditionsTab("auditions")
		auditionsOverlay.Visible = true
		refresh()
	end)
	modeCards[3].Button.Activated:Connect(function()
		setAuditionsTab("roster")
		auditionsOverlay.Visible = true
		refresh()
	end)
	modeCards[4].Button.Activated:Connect(function()
		guideOverlay.Visible = true
	end)
	guideClose.Activated:Connect(function()
		guideOverlay.Visible = false
	end)

	for i, node in stageNodes do
		node.Activated:Connect(function()
			if front.Mode == "home" and state and i <= (state.UnlockedStage or 1) then
				enterPlay(nil)
			end
		end)
	end

	UserInputService.InputBegan:Connect(function(input, processed)
		local key = input.KeyCode
		if front.Mode == "splash" then
			if key == Enum.KeyCode.Space or key == Enum.KeyCode.Return or key == Enum.KeyCode.KeypadEnter then
				setMode("home")
			elseif input.UserInputType == Enum.UserInputType.Touch then
				setMode("home")
			end
		elseif front.Mode == "home" and key == Enum.KeyCode.Escape then
			guideOverlay.Visible = false
		end
	end)

	front.OnLoadingDone = function()
		setMode("splash")
	end

	front.ModalOpen = function(): boolean
		return guideOverlay.Visible
	end

	front.Update = function(dt: number)
		local mode = front.Mode
		local inFront = mode == "splash" or mode == "home" or mode == "loading"
		if mode == "splash" or mode == "home" then
			frameDiorama()
			animateDiorama(dt)
		end
		if inFront then
			topBar.Visible = false
			shop.Visible = false
			panel.Visible = false
			roundButton.Visible = false
			coach.Visible = false
			tipsButton.Visible = false
			endOverlay.Visible = false
			andyOverlay.Visible = false
			waveBanner.Visible = false
		else
			topBar.Visible = true
			roundButton.Visible = true
		end
		if state then
			local tickets = state.Tickets or 0
			local owned = 0
			for _, c in Gacha.Characters do
				if state.Owned and state.Owned[c.Id] then
					owned += 1
				end
			end
			local total = #Gacha.Characters
			homeTickets.Text = "Tickets " .. tostring(tickets)
			homeUnlocked.Text = "Singers " .. tostring(owned) .. "/" .. tostring(total)
			homeMute.Text = if muted then "Unmute" else "Mute"
			local cleared = 0
			for i = 1, #Levels.Stages do
				if state.Cleared and state.Cleared[i] then
					cleared += 1
				end
			end
			modeCards[1].Badge.Text = "Cleared " .. tostring(cleared) .. "/" .. tostring(#Levels.Stages)
			modeCards[2].Badge.Text = "Tickets " .. tostring(tickets)
			local loadout = state.Loadout or {}
			local names = {}
			for _, id in loadout do
				local def = Config.Singers[id]
				if def then
					table.insert(names, def.Name)
				end
			end
			modeCards[3].Badge.Text = tostring(owned) .. "/" .. tostring(total) .. " unlocked"
			modeCards[3].Caption.Text = if #names > 0 then table.concat(names, ", ") else "Build your 5-singer deck"
			modeCards[4].Badge.Text = "Controls and tips"
		end
		layoutGuide()
	end

	-- Pose the cast once so it is ready when the curtains open.
	animateDiorama(0)
end

setupFrontScreens()

print("Parting Notes client ready (Checkpoint 2).")

--------------------------------------------------------------------------------
-- Loading screen flow
--------------------------------------------------------------------------------

task.spawn(function()
	local steps = { "Tuning the choir...", "Setting up the concert hall...", "Raising the curtain..." }
	local progress = 0.05
	local tipIndexLoading = 1
	loadingTip.Text = LOADING_TIPS[1]
	local lastTip = os.clock()

	-- Wait for the shared modules and remotes.
	pnFolder:WaitForChild("Config")
	remotes:WaitForChild("StateUpdate")
	loadingStatus.Text = steps[2]
	progress = 0.45

	-- Wait for the first server state, but never longer than 8 seconds.
	local waited = 0
	while state == nil and waited < 8 do
		task.wait(0.05)
		waited += 0.05
	end
	loadingStatus.Text = steps[3]

	-- Minimum presentation time so the screen does not flash.
	while os.clock() - loadingStart < 1.4 and not loadingSkipped do
		progress = math.min(0.95, progress + 0.03)
		barFill.Size = UDim2.fromScale(progress, 1)
		if os.clock() - lastTip > 1.2 then
			lastTip = os.clock()
			tipIndexLoading = tipIndexLoading % #LOADING_TIPS + 1
			loadingTip.Text = LOADING_TIPS[tipIndexLoading]
		end
		if os.clock() - loadingStart > 0.6 then
			skipButton.Visible = true
		end
		task.wait(0.03)
	end
	-- Keep showing until the server state arrived (unless it timed out).
	while state == nil and waited < 8 do
		task.wait(0.05)
		waited += 0.05
	end
	barFill.Size = UDim2.fromScale(1, 1)
	task.wait(0.1)
	loadingDone = true
	if front.OnLoadingDone then
		front.OnLoadingDone()
	end
	openCurtains(0.7)
	task.wait(0.75)
	loadingGui.Enabled = false
end)

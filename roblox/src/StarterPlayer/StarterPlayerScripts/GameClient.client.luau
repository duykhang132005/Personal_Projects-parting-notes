local AUD: { [string]: any } = {}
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
pcall(function()
	(loadingGui :: any).ScreenInsets = Enum.ScreenInsets.None
end)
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
	Font = Enum.Font.GothamBold,
	TextSize = 64,
	TextColor3 = GOLD,
})
loadingLabel({
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.42),
	Size = UDim2.fromOffset(520, 80),
	Text = "Parting Notes",
	Font = Enum.Font.GothamBold,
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
	"Hold Shift to read full upgrade details.",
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

-- Curtain close and open for stage switches. The load callback runs after the
-- curtains are closed, giving the server and audio loader time to prepare.
local transitionTargetIndex: number? = nil
local transitionOpenToken = 0
local transitionRequestSent = false
local function finishStageCurtain()
	local token = transitionOpenToken
	if not transitionRequestSent then
		return
	end
	transitionRequestSent = false
	task.delay(0.25, function()
		if token ~= transitionOpenToken then
			return
		end
		openCurtains(0.45)
		task.delay(0.5, function()
			if token == transitionOpenToken then
				loadingGui.Enabled = false
				transitionTargetIndex = nil
			end
		end)
	end)
end

local function stageCurtain(onClosed: (() -> ())?, targetIndex: number?)
	if not loadingDone then
		if onClosed then
			onClosed()
		end
		return
	end
	transitionOpenToken += 1
	transitionTargetIndex = targetIndex
	transitionRequestSent = false
	loadingGui.Enabled = true
	closeCurtains(0.35)
	task.delay(0.45, function()
		transitionRequestSent = true
		if onClosed then
			onClosed()
		end
	end)
end
local pnFolder = ReplicatedStorage:WaitForChild("PartingNotes")
local Config = require(pnFolder:WaitForChild("Config"))
local Levels = require(pnFolder:WaitForChild("Levels"))
local Rules = require(pnFolder:WaitForChild("Rules"))
local SingerModels = require(pnFolder:WaitForChild("SingerModels"))
local NoteModels = require(pnFolder:WaitForChild("NoteModels"))
AUD.Cosmetics = require(pnFolder:WaitForChild("Cosmetics"))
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
local CAM: { [string]: any } = {
	Pitch = math.rad(58),
	Fov = 40,
	ZoomMin = 0.42,
	ZoomMax = 1.15,
	Zoom = 1.0,
	TargetZoom = 1.0,
	PanX = 0,
	PanZ = 0,
	TargetPanX = 0,
	TargetPanZ = 0,
	StageIndex = 1,
	LastStageIndex = 0,
	DragActive = false,
	DragButton = nil,
	DragLastPos = Vector2.zero,
	DragMoved = false,
	Controls = nil,
}

function CAM.ActiveStage(): any
	return Levels.Stages[CAM.StageIndex] or Levels.Stages[1]
end

function CAM.IsLarge(st: any?): boolean
	if not st then
		return false
	end
	return (st.Cols or Config.Cols) > Config.Cols or (st.Rows or Config.Rows) > Config.Rows
end

function CAM.Clamp(st: any)
	if not CAM.IsLarge(st) then
		CAM.TargetPanX = 0
		CAM.TargetPanZ = 0
		CAM.TargetZoom = 1.0
		return
	end
	CAM.TargetZoom = math.clamp(CAM.TargetZoom, CAM.ZoomMin, CAM.ZoomMax)
	local minX, maxX, minZ, maxZ = Config.Bounds(st)
	local maxPanX = math.max(8, (maxX - minX) * 0.44 * (1.22 - CAM.TargetZoom * 0.55))
	local maxPanZ = math.max(6, (maxZ - minZ) * 0.44 * (1.22 - CAM.TargetZoom * 0.55))
	CAM.TargetPanX = math.clamp(CAM.TargetPanX, -maxPanX, maxPanX)
	CAM.TargetPanZ = math.clamp(CAM.TargetPanZ, -maxPanZ, maxPanZ)
end

function CAM.Reset(st: any)
	CAM.PanX = 0
	CAM.PanZ = 0
	CAM.TargetPanX = 0
	CAM.TargetPanZ = 0
	local defaultZoom = if CAM.IsLarge(st) then 0.85 else 1.0
	CAM.Zoom = defaultZoom
	CAM.TargetZoom = defaultZoom
	CAM.Clamp(st)
end

-- Picks a camera distance that fits the whole board (plus margins) in the view, on any aspect.
-- Large 3x Carol boards support smooth pan (WASD/Arrows/right or middle drag) and zoom (wheel or +/-).
local function fitCamera(dt: number?)
	if not camera then
		return
	end
	local idx = CAM.StageIndex
	local st = CAM.ActiveStage()
	if idx ~= CAM.LastStageIndex then
		CAM.LastStageIndex = idx
		CAM.Reset(st)
	end
	local large = CAM.IsLarge(st)

	camera.CameraType = Enum.CameraType.Scriptable
	camera.FieldOfView = CAM.Fov
	local vp = camera.ViewportSize
	local aspect = if vp.Y > 0 then vp.X / vp.Y else 16 / 9
	local minX, maxX, minZ, maxZ = Config.Bounds(st)
	local halfW = (maxX - minX) / 2 + 7
	local halfD = (maxZ - minZ) / 2 + 3

	local vHalf = math.rad(CAM.Fov / 2)
	local hHalf = math.atan(math.tan(vHalf) * aspect)
	local distForWidth = halfW / math.tan(hHalf)
	local distForDepth = (halfD * math.sin(CAM.Pitch) + 4) / math.tan(vHalf)
	local baseDist = math.max(distForWidth, distForDepth) * 1.04

	if large then
		CAM.Clamp(st)
		local alpha = if dt then math.clamp(dt * 10, 0, 1) else 1
		CAM.Zoom += (CAM.TargetZoom - CAM.Zoom) * alpha
		CAM.PanX += (CAM.TargetPanX - CAM.PanX) * alpha
		CAM.PanZ += (CAM.TargetPanZ - CAM.PanZ) * alpha
	else
		CAM.Zoom = 1.0
		CAM.PanX = 0
		CAM.PanZ = 0
	end

	local dist = baseDist * CAM.Zoom
	-- Leave room for the right shop column by aiming a bit to the right of the board.
	local shift = halfW * 0.2 * CAM.Zoom
	local target = BOARD_CENTER + Vector3.new(shift + CAM.PanX, 0, CAM.PanZ)
	local offset = Vector3.new(0, math.sin(CAM.Pitch), math.cos(CAM.Pitch)) * dist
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
gui.IgnoreGuiInset = true
pcall(function()
	(gui :: any).ScreenInsets = Enum.ScreenInsets.None
end)
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = player:WaitForChild("PlayerGui")
gui:SetAttribute("FrontMode", "loading")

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

function AUD.AddModalBlocker(overlay: Frame, zIndex: number): TextButton
	return button({
		Name = "ModalBlocker",
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		Text = "",
		AutoButtonColor = false,
		Active = true,
		Modal = true,
		ZIndex = zIndex,
	}, overlay)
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

-- Dedicated slots: a left group that starts past the Roblox top-left CoreGui icons
-- (x >= 164) and a right group aligned to the right edge, each laid out by a
-- horizontal UIListLayout so every pill and button owns its own slot.
AUD.SlotRow = function(name: string, right: boolean): Frame
	local row = frame({
		Name = name,
		BackgroundTransparency = 1,
		Size = UDim2.new(1, 0, 1, 0),
	})
	local list = Instance.new("UIListLayout")
	list.FillDirection = Enum.FillDirection.Horizontal
	list.VerticalAlignment = Enum.VerticalAlignment.Center
	list.HorizontalAlignment = if right then Enum.HorizontalAlignment.Right else Enum.HorizontalAlignment.Left
	list.SortOrder = Enum.SortOrder.LayoutOrder
	list.Padding = UDim.new(0, 8)
	list.Parent = row
	return row
end

AUD.MatchLeft = AUD.SlotRow("MatchLeftSlots", false)
AUD.MatchLeft.Position = UDim2.fromOffset(164, 0)
AUD.MatchLeft.Size = UDim2.new(1, -164, 1, 0)
AUD.MatchLeft.Parent = topBar
AUD.MatchRight = AUD.SlotRow("MatchRightSlots", true)
AUD.MatchRight.AnchorPoint = Vector2.new(1, 0)
AUD.MatchRight.Position = UDim2.new(1, -12, 0, 0)
AUD.MatchRight.Size = UDim2.new(1, -12, 1, 0)
AUD.MatchRight.Parent = topBar

local function pill(name: string, order: number, width: number, color: Color3): TextLabel
	local holder = frame({
		Name = name,
		LayoutOrder = order,
		Size = UDim2.fromOffset(width, 36),
		BackgroundColor3 = Color3.fromRGB(22, 15, 10),
	}, AUD.MatchLeft)
	corner(holder, 18)
	stroke(holder, P.PanelEdge, 1)
	return label({
		Size = UDim2.fromScale(1, 1),
		TextColor3 = color,
		TextSize = 18,
	}, holder)
end

local livesLabel = pill("Lives", 1, 112, Color3.fromRGB(255, 150, 140))
local goldLabel = pill("Gold", 2, 112, P.GoldLight)
local waveLabel = pill("Wave", 3, 112, P.Cream)

local function topButton(name: string, order: number, width: number, text: string): TextButton
	local b = button({
		Name = name,
		LayoutOrder = order,
		Size = UDim2.fromOffset(width, 36),
		BackgroundColor3 = P.Wood,
		Text = text,
	}, AUD.MatchRight)
	corner(b, 8)
	stroke(b, P.GoldMuted, 1)
	return b
end

-- Decluttered match top-right group: Guide (?) and Settings only.
-- Home, Stages, Restart, and Mute/Unmute now live inside the Settings modal.
AUD.MatchGuide = topButton("MatchGuide", 1, 44, "?")
AUD.MatchGuide.BackgroundColor3 = Color3.fromRGB(28, 46, 84)
AUD.MatchGuide:SetAttribute("Tip", "Controls and tips")
local volumeButton = topButton("Settings", 2, 88, "Settings")
AUD.HudScales = {}

-- Stage name gets its own slot after the Wave pill instead of floating centered.
local stageLabel = label({
	Name = "Stage",
	LayoutOrder = 4,
	Size = UDim2.new(0, 250, 0, 36),
	TextXAlignment = Enum.TextXAlignment.Left,
	TextTruncate = Enum.TextTruncate.AtEnd,
	Text = "Lawn Approach",
	Font = Enum.Font.GothamBold,
	TextSize = 22,
	TextColor3 = P.GoldLight,
}, AUD.MatchLeft)
stageLabel.Visible = false
stageLabel.Text = ""

--------------------------------------------------------------------------------
-- Right column: shop or singer panel
--------------------------------------------------------------------------------

local COLUMN_W = 224

-- BEGIN HUD safe layout math
AUD.SafeLayout = (function()
	local M: { [string]: any } = {}

	function M.Rect(x: number, y: number, w: number, h: number): any
		return { X = x, Y = y, W = w, H = h }
	end

	function M.FromAreas(none: any, device: any, core: any, top: any): any
		return {
			W = none.Max.X - none.Min.X,
			H = none.Max.Y - none.Min.Y,
			Left = math.max(0, math.max(device.Min.X, core.Min.X) - none.Min.X),
			Right = math.max(0, none.Max.X - math.min(device.Max.X, core.Max.X)),
			Bottom = math.max(0, none.Max.Y - math.min(device.Max.Y, core.Max.Y)),
			DeviceTop = math.max(0, device.Min.Y - none.Min.Y),
			TopbarBottom = math.max(0, core.Min.Y - none.Min.Y),
			TopbarLeft = math.max(0, top.Min.X - none.Min.X),
			TopbarRight = top.Max.X - none.Min.X,
		}
	end

	function M.UltraCompact(def: any, path: string, tierIdx: number): string
		local texts = if path == "left" then def.LeftText else def.RightText
		local names = if path == "left" then def.LeftUpgrades else def.RightUpgrades
		local name = (names and names[tierIdx]) or ""
		local text = (texts and texts[tierIdx]) or ""
		local damage = string.match(text, "%+(%d+%.?%d*) damage")
		local range = string.match(text, "%+(%d+%.?%d*) range")
		local faster = string.match(text, "(%d+%.?%d*)%% faster")
		local gold = string.match(text, "%+(%d+%.?%d*) gold")
		local fire = string.match(text, "%+(%d+%.?%d*)%% fire rate")
		local neighbors = string.match(text, "neighbors up (%d+%.?%d*)%%")
		local parts = {}
		if damage then table.insert(parts, "+" .. damage .. " dmg") end
		if range then table.insert(parts, "+" .. range .. " rng") end
		if faster then table.insert(parts, faster .. "% faster") end
		if gold then table.insert(parts, "+" .. gold .. " gold") end
		if fire then table.insert(parts, "+" .. fire .. "% spd") end
		if neighbors then table.insert(parts, neighbors .. "% aura spd") end
		if #parts == 0 then
			return name
		end
		while #parts > 2 do
			table.remove(parts)
		end
		return table.concat(parts, ", ")
	end

	function M.Compute(i: any, s: number): any
		local W, H = i.W, i.H
		local left, right = i.Left, W - i.Right
		local bottom = H - i.Bottom
		local deviceTop = i.DeviceTop or 0
		local safeW = right - left
		local coreBottom = math.max(deviceTop, i.TopbarBottom)
		local compact = (bottom - coreBottom) <= 500
		local L: any = { Compact = compact, W = W, H = H, Scale = s, SafeLeft = left, SafeRight = right, SafeBottom = bottom, SafeTop = deviceTop }

		-- Use the free part of the Roblox top bar, to the right of its controls.
		local margin = if compact then 8 else math.floor(12 * s)
		local start = math.max(left, i.TopbarLeft) + 8
		if not compact then
			local oldClear = if s >= 1 then 164 * s else 164
			start = math.max(start, left + oldClear)
		end
		local endX = right - margin
		if i.TopbarRight and i.TopbarRight > 0 then
			endX = math.min(endX, i.TopbarRight - margin)
		end

		local ts = if compact then 1 else s
		local gap = if compact then 6 else 8
		local pillW = if compact then 88 else 112
		local guideW = if compact then 44 else 44
		local settingsW = if compact then 76 else 88
		local showStage = not compact and W >= 960
		local stageW = if showStage then 250 else 0
		local fit = 1

		local function widths(): (number, number)
			local pw = math.floor(pillW * fit + 0.5)
			local sw = math.floor(stageW * fit + 0.5)
			local gw = math.floor(guideW * fit + 0.5)
			local sew = math.floor(settingsW * fit + 0.5)
			local stats = pw * 3 + gap * 2 + (if showStage then gap + sw else 0)
			return stats * ts, (gw + gap + sew) * ts
		end

		local statsW, rightW = widths()
		local minStats = if compact then 60 * 3 + gap * 2 else statsW
		local below = false
		if endX - start < minStats + rightW + 8 then
			-- Not enough room beside the Roblox controls: put the HUD underneath them.
			below = true
			start = left + 8
			endX = right - margin
		end
		local available = math.max(1, endX - start)
		if statsW + rightW + 8 > available then
			local gaps = if showStage then 5 * gap else 4 * gap
			local base = pillW * 3 + stageW + guideW + settingsW
			if compact then
				pillW = math.max(44, math.floor((available - rightW - 8 - gap * 2) / 3))
			else
				fit = math.clamp((available / ts - 8 / ts - gaps) / base, 0.2, 1)
			end
			statsW, rightW = widths()
		end

		local topY = deviceTop
		local barH = math.floor(54 * s)
		barH = math.max(barH, coreBottom - deviceTop)
		if below then
			topY = coreBottom
			barH = if compact then 52 else math.floor(54 * s)
		end
		local contentTop = topY + barH
		L.BelowTopbar = below
		L.TopScale = ts
		L.Top = M.Rect(left, topY, safeW, barH)
		L.ContentTop = contentTop
		L.ControlStart = start
		L.Fit = fit
		L.Gap = gap
		L.PillW = math.floor(pillW * fit + 0.5)
		L.StageW = math.floor(stageW * fit + 0.5)
		L.GuideW = math.floor(guideW * fit + 0.5)
		L.SettingsW = math.floor(settingsW * fit + 0.5)
		L.ShowStage = showStage

		local statsX = start
		if compact then
			local maxX = endX - rightW - 8 - statsW
			local centered = W / 2 - statsW / 2
			if centered >= start and centered <= maxX then
				statsX = centered
			else
				statsX = start + math.max(0, maxX - start) / 2
			end
		end
		statsX = math.floor(statsX + 0.5)
		local itemH = if compact then 44 else 36 * ts
		local itemY = topY + (barH - itemH) / 2
		L.Stats = M.Rect(statsX, itemY, statsW, itemH)
		L.Actions = M.Rect(endX - rightW, itemY, rightW, itemH)

		-- Home header uses the same safe boundaries.
		local homeStart = math.max(left, i.TopbarLeft) + 8
		local homeEnd = right - 8
		if i.TopbarRight and i.TopbarRight > 0 then
			homeEnd = math.min(homeEnd, i.TopbarRight - 8)
		end
		local homeBelow = false
		local homeTitle = W >= 620 and not compact
		local homeLeftBase = if homeTitle then 38 + 8 + 220 else 38
		-- Guide, Settings, unlocked, tickets, buy tickets.
		local homeRightBase = 84 + 92 + 150 + 130 + 40 + 32
		local homeNeed = homeLeftBase + homeRightBase + 12
		local function homeFits(available: number): boolean
			local f = math.min(1, math.max(0.2, available / homeNeed))
			local pad = math.max(4, math.floor(8 * f + 0.5))
			local used = math.floor(38 * f + 0.5)
			if homeTitle then
				used += pad + math.floor(220 * f + 0.5)
			end
			used += 4 * pad + 8
			for _, base in { 84, 92, 40 } do
				used += math.max(44, math.floor(base * f + 0.5))
			end
			for _, base in { 150, 130 } do
				used += math.floor(base * f + 0.5)
			end
			return used <= available
		end
		if compact and not homeFits(homeEnd - homeStart) then
			homeBelow = true
			homeStart = left + 8
			homeEnd = right - 8
		end
		local homeFit = math.min(1, math.max(0.2, (homeEnd - homeStart) / homeNeed))
		L.Home = {
			Y = if homeBelow then coreBottom else deviceTop,
			H = if compact then (if homeBelow then 52 else math.max(58, coreBottom - deviceTop)) else 58,
			Start = homeStart,
			End = homeEnd,
			Fit = homeFit,
			Title = homeTitle,
		}

		-- Sidebar: larger on phones so cards remain readable and tappable.
		local cs = s
		if compact then
			cs = math.max(s, 0.8)
			cs = math.min(cs, math.max(0.48, safeW * 0.32 / 224))
		end
		-- Keep the sidebar below the Roblox controls as well.
		local colY = math.max(contentTop, math.min(coreBottom, bottom))
		local colH = math.max(1, math.floor((bottom - colY) / cs))
		local colW = 224 * cs
		local colX = right - colW
		L.ColumnScale = cs
		L.ColumnH = colH
		L.Column = M.Rect(colX, colY, colW, colH * cs)

		local P: any = {}
		if compact then
			local tap = math.ceil(44 / cs - 0.0001)
			P.Tap = tap
			P.ShopStart = 6
			P.ShopCardH = math.max(58, tap)
			P.ShopGap = 6
			P.PathY = math.max(64, tap + 8)
			P.PathH = math.max(108, tap)
			P.TargetingY = P.PathY + P.PathH + 6
			P.TargetY = P.TargetingY + 18
			P.TargetH = tap
			P.TargetGap = 4
			P.SellY = P.TargetY + 2 * tap + 4 + 6
			P.SellH = tap
			P.BackY = P.SellY
			P.BackH = tap
			P.PassiveY = P.SellY + tap + 6
			P.PassiveH = 52
		else
			P.Tap = 44
			P.ShopStart = 34
			P.ShopCardH = 62
			P.ShopGap = 6
			P.PathY = 74
			P.PathH = 148
			P.TargetingY = 228
			P.TargetY = 248
			P.TargetH = 32
			P.TargetGap = 4
			P.SellY = 324
			P.SellH = 34
			P.BackY = 364
			P.BackH = 34
			P.PassiveY = 404
			P.PassiveH = 64
		end
		P.ShopContentH = P.ShopStart + 5 * P.ShopCardH + 4 * P.ShopGap + 8
		P.PanelContentH = P.PassiveY + P.PassiveH + 8
		L.Panel = P
		L.ShopScrolls = P.ShopContentH > colH
		L.PanelScrolls = P.PanelContentH > colH

		-- Bottom controls stay above the home indicator and inside side cutouts.
		local bm = if compact then 8 else math.floor(14 * s)
		local rs, as = s, s
		local abilityW = 124
		if compact then
			rs = math.max(s, 44 / 64)
			as = math.max(s, 44 / 54)
			local room = colX - left - bm * 3 - 120 * rs
			if (abilityW * 3 + 18) * as > room then
				abilityW = math.max(math.ceil(44 / as), math.floor((room / as - 18) / 3))
			end
		end
		L.RoundScale = rs
		L.AbilityScale = as
		L.AbilityButtonW = abilityW
		L.AbilityBarW = abilityW * 3 + 18
		L.Round = M.Rect(colX - bm - 120 * rs, bottom - bm - 64 * rs, 120 * rs, 64 * rs)
		L.Abilities = M.Rect(left + bm, bottom - bm - 56 * as, L.AbilityBarW * as, 56 * as)

		local boardCenter = (left + colX) / 2
		L.BoardCenter = boardCenter
		if compact then
			local nowW = math.max(1, colX - left - bm * 2)
			local bottomTop = math.min(L.Abilities.Y, L.Round.Y)
			L.Now = M.Rect(left + bm, bottomTop - 4 - 20, nowW, 20)
		else
			local nowW = math.min(420, safeW)
			L.Now = M.Rect(W / 2 + (left - (W - right)) / 2 - nowW / 2, bottom - 8 - 22, nowW, 22)
		end
		return L
	end

	return M
end)()
-- END HUD safe layout math

function AUD.SidebarScroll(props: { [string]: any }, parent: Instance): ScrollingFrame
	local f = Instance.new("ScrollingFrame")
	f.BorderSizePixel = 0
	f.BackgroundTransparency = 1
	f.CanvasSize = UDim2.new()
	f.AutomaticCanvasSize = Enum.AutomaticSize.Y
	f.AutomaticSize = Enum.AutomaticSize.None
	f.ScrollingDirection = Enum.ScrollingDirection.Y
	f.ScrollBarThickness = 4
	f.ScrollBarImageColor3 = P.GoldLight
	f.VerticalScrollBarInset = Enum.ScrollBarInset.None
	f.ClipsDescendants = true
	f.Active = true
	for k, v in props do
		(f :: any)[k] = v
	end
	f.Parent = parent
	return f
end

do
	local sc = Instance.new("UIScale")
	sc.Name = "TopBarScale"
	sc.Parent = topBar
	AUD.HudScales.TopBar = sc
end

local column = frame({
	Name = "RightColumn",
	AnchorPoint = Vector2.new(1, 0),
	Position = UDim2.new(1, 0, 0, 54),
	Size = UDim2.new(0, COLUMN_W, 1, -54),
	BackgroundColor3 = INK_PANEL,
	BackgroundTransparency = 0.08,
	AutomaticSize = Enum.AutomaticSize.None,
	ClipsDescendants = true,
	Visible = false,
}, gui)
stroke(column, P.GoldMuted, 1)
do
	local sc = Instance.new("UIScale")
	sc.Name = "RightColumnScale"
	sc.Parent = column
	AUD.HudScales.Column = sc
end

local shop = AUD.SidebarScroll({
	Name = "Shop",
	Size = UDim2.fromScale(1, 1),
	BackgroundTransparency = 1,
	AutomaticSize = Enum.AutomaticSize.None,
}, column)

label({
	Position = UDim2.fromOffset(0, 6),
	Size = UDim2.new(1, 0, 0, 22),
	Name = "ShopHeading",
	Text = "Choir",
	Font = Enum.Font.GothamBold,
	TextSize = 20,
	TextColor3 = P.GoldLight,
}, shop)

local CARD_H = 62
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
		Position = UDim2.fromOffset(10, 34 + (index - 1) * (CARD_H + CARD_GAP)),
		Size = UDim2.new(1, -20, 0, CARD_H),
		BackgroundColor3 = CARD_BROWN,
		Text = "",
	}, shop)
	corner(card, 10)
	stroke(card, P.PanelEdge, 1.5)

	local swatch = frame({
		Position = UDim2.fromOffset(8, 10),
		Size = UDim2.fromOffset(32, 42),
		BackgroundColor3 = def.Color,
	}, card)
	corner(swatch, 8)
	stroke(swatch, P.Cream, 1.5)
	shopSwatch[index] = swatch

	shopName[index] = label({
		Position = UDim2.fromOffset(48, 6),
		Size = UDim2.new(1, -54, 0, 24),
		Text = def.Name,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd,
		TextSize = 17,
	}, card)
	shopCost[index] = label({
		Position = UDim2.fromOffset(48, 32),
		Size = UDim2.new(1, -76, 0, 20),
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
		TextSize = 14,
		TextColor3 = P.Ink,
	}, card)
	corner(key, 4)
	shopCards[index] = card
end

for i, voice in slotVoice do
	shopCard(voice, i)
end

-- Singer panel (fixed-size grid; replaces the shop while a singer is selected).
local panel = AUD.SidebarScroll({
	Name = "SingerPanel",
	Size = UDim2.fromScale(1, 1),
	BackgroundTransparency = 1,
	AutomaticSize = Enum.AutomaticSize.None,
	Visible = false,
}, column)

local panelName = label({
	Position = UDim2.fromOffset(6, 6),
	Size = UDim2.new(1, -12, 0, 24),
	Text = "Soprano",
	TextTruncate = Enum.TextTruncate.AtEnd,
	Font = Enum.Font.GothamBold,
	TextSize = 20,
	TextColor3 = P.GoldLight,
}, panel)

local panelStats = label({
	Name = "SingerStats",
	Position = UDim2.fromOffset(6, 32),
	Size = UDim2.new(1, -12, 0, 38),
	Text = "",
	TextWrapped = true,
	TextTruncate = Enum.TextTruncate.AtEnd,
	Font = Enum.Font.GothamBold,
	TextSize = 14,
	TextColor3 = P.Cream,
}, panel)

local function pathCard(name: string, x: number): TextButton
	local card = button({
		Name = name,
		Position = UDim2.fromOffset(x, 74),
		Size = UDim2.fromOffset((COLUMN_W - 28) / 2, 148),
		BackgroundColor3 = CARD_BROWN,
		AutomaticSize = Enum.AutomaticSize.None,
		ClipsDescendants = true,
		Text = "",
	}, panel)
	corner(card, 8)
	stroke(card, P.PanelEdge, 1.5)
	return card
end

local leftCard = pathCard("LeftPath", 10)
local rightCard = pathCard("RightPath", 18 + (COLUMN_W - 28) / 2)

type PathUi = { Title: TextLabel, Body: TextLabel, Foot: TextLabel, Pips: { Frame } }

local function pathLabels(card: TextButton): PathUi
	local title = label({
		Position = UDim2.fromOffset(4, 4),
		Size = UDim2.new(1, -8, 0, 20),
		TextTruncate = Enum.TextTruncate.AtEnd,
		TextSize = 14,
		TextColor3 = P.GoldLight,
	}, card)
	local body = label({
		Position = UDim2.fromOffset(4, 36),
		Size = UDim2.new(1, -8, 0, 76),
		AutomaticSize = Enum.AutomaticSize.None,
		ClipsDescendants = true,
		TextWrapped = true,
		TextTruncate = Enum.TextTruncate.AtEnd,
		TextYAlignment = Enum.TextYAlignment.Top,
		Font = Enum.Font.GothamBold,
		TextSize = 14,
		TextColor3 = P.Cream,
	}, card)
	local foot = label({
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, 4, 1, -4),
		Size = UDim2.new(1, -8, 0, 28),
		TextTruncate = Enum.TextTruncate.AtEnd,
		TextSize = 15,
		TextColor3 = P.GoldLight,
	}, card)
	local pips = {}
	for i = 1, 3 do
		local pip = frame({
			Position = UDim2.new(0.5, (i - 2) * 20 - 7, 0, 26),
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
	Position = UDim2.fromOffset(10, 228),
	Size = UDim2.new(1, -20, 0, 18),
	Name = "TargetingLabel",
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
		Position = UDim2.fromOffset(10 + col * ((COLUMN_W - 24) / 2 + 4), 248 + row * 36),
		Size = UDim2.fromOffset((COLUMN_W - 24) / 2, 32),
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
	Position = UDim2.fromOffset(10, 324),
	Size = UDim2.new(1, -20, 0, 34),
	TextSize = 15,
	BackgroundColor3 = P.Wine,
	Text = "Sell",
}, panel)
corner(sellButton, 8)
stroke(sellButton, P.GoldMuted, 1)

local backButton = button({
	Name = "BackToShop",
	Position = UDim2.fromOffset(10, 364),
	Size = UDim2.new(1, -20, 0, 34),
	TextSize = 15,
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
do
	local sc = Instance.new("UIScale")
	sc.Name = "RoundButtonScale"
	sc.Parent = roundButton
	AUD.HudScales.Round = sc
end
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
do
	local sc = Instance.new("UIScale")
	sc.Name = "ToastScale"
	sc.Parent = toastLabel
	AUD.HudScales.Toast = sc
end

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
do
	local sc = Instance.new("UIScale")
	sc.Name = "CoachScale"
	sc.Parent = coach
	AUD.HudScales.Coach = sc
end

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
do
	local sc = Instance.new("UIScale")
	sc.Name = "TipsScale"
	sc.Parent = tipsButton
	AUD.HudScales.Tips = sc
end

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
AUD.AddModalBlocker(endOverlay, 10)
local endCard = frame({
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.fromOffset(440, 250),
	BackgroundColor3 = P.Cream,
	ZIndex = 11,
}, endOverlay)
corner(endCard, 14)
stroke(endCard, P.GoldMuted, 3)
do
	local sc = Instance.new("UIScale")
	sc.Name = "EndCardScale"
	sc.Parent = endCard
	AUD.HudScales.EndCard = sc
end
local endTitle = label({
	Position = UDim2.fromOffset(0, 18),
	Size = UDim2.new(1, 0, 0, 48),
	Text = "Victory",
	Font = Enum.Font.GothamBold,
	TextSize = 42,
	TextColor3 = P.Crimson,
	ZIndex = 12,
}, endCard)
local endBody = label({
	Position = UDim2.fromOffset(20, 72),
	Size = UDim2.new(1, -40, 0, 108),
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
AUD.EndlessButton = endButton("ContinueEndless", 0.5, Color3.fromRGB(92, 52, 140), "Continue in Endless")
AUD.EndlessButton.Size = UDim2.fromOffset(210, 40)
AUD.EndlessButton.Position = UDim2.new(0.5, 0, 1, -76)
AUD.EndlessButton.TextSize = 17
AUD.EndlessButton.Visible = false
AUD.EndlessButton.Activated:Connect(function()
	remote("EnterEndless"):FireServer()
end)
-- Compact Endless badge under the match Wave pill.
AUD.EndlessBadge = label({
	Name = "EndlessBadge",
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.new(0.5, 0, 1, 4),
	Size = UDim2.fromOffset(150, 22),
	BackgroundColor3 = Color3.fromRGB(92, 52, 140),
	BackgroundTransparency = 0.1,
	Text = "",
	TextSize = 13,
	TextColor3 = P.Cream,
	Visible = false,
	ZIndex = 6,
}, waveLabel.Parent)
corner(AUD.EndlessBadge, 8)

local andyOverlay = frame({
	Name = "AndyUnlock",
	Size = UDim2.fromScale(1, 1),
	BackgroundColor3 = Color3.new(0, 0, 0),
	BackgroundTransparency = 0.4,
	Visible = false,
	Active = true,
	ZIndex = 20,
}, gui)
AUD.AddModalBlocker(andyOverlay, 20)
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
	Font = Enum.Font.GothamBold,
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
local state: any = nil
-- Difficulty chosen in the Play Stages modal; the server confirms it in state.Difficulty.
local selectedDifficulty = Config.DefaultDifficulty
local function activeDifficulty(): string
	return if state and state.Difficulty then state.Difficulty else selectedDifficulty
end
local function singerCost(def: any): number
	return Config.ScaledCost(def.Cost, activeDifficulty())
end


-- 2D banner backgrounds for Stage Select rows.
AUD.StageSplashRows = {}

function AUD.AttachStageSplash(row: GuiObject, stageIndex: number)
	row.ClipsDescendants = true
	local stageDef = Levels.Stages[stageIndex]
	local theme = if stageDef then Levels.Themes[stageDef.Theme] else nil
	local image = Instance.new("ImageLabel")
	image.Name = "StageSplash"
	image.Size = UDim2.fromScale(1, 1)
	image.BackgroundTransparency = 0
	image.BackgroundColor3 = if theme then theme.Floor else Color3.fromRGB(40, 32, 28)
	image.Image = Levels.BannerForStage(stageIndex)
	image.ScaleType = Enum.ScaleType.Crop
	image.Active = false
	image.ZIndex = 1
	image.Parent = row
	corner(image, 8)
	local scrim = Instance.new("Frame")
	scrim.Name = "SplashScrim"
	scrim.Size = UDim2.fromScale(1, 1)
	scrim.BackgroundColor3 = Color3.fromRGB(18, 12, 10)
	scrim.BackgroundTransparency = 0.25
	scrim.BorderSizePixel = 0
	scrim.Active = false
	scrim.ZIndex = 2
	scrim.Parent = row
	corner(scrim, 8)
	local grad = Instance.new("UIGradient")
	local bright = Levels.BannerSlugForStage(stageIndex) == "lawn"
	if bright then
		grad.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0),
			NumberSequenceKeypoint.new(0.34, 0.12),
			NumberSequenceKeypoint.new(0.62, 0.48),
			NumberSequenceKeypoint.new(1, 0.16),
		})
	else
		grad.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.05),
			NumberSequenceKeypoint.new(0.45, 0.55),
			NumberSequenceKeypoint.new(0.78, 0.42),
			NumberSequenceKeypoint.new(1, 0.18),
		})
	end
	grad.Parent = scrim
	for _, child in row:GetChildren() do
		if child:IsA("GuiObject") and child ~= image and child ~= scrim and child.ZIndex < 3 then
			child.ZIndex = 3
		end
	end
	AUD.StageSplashRows[stageIndex] = { Row = row, Image = image, Scrim = scrim, StageIndex = stageIndex }
end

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
AUD.AddModalBlocker(stagesOverlay, 15)
local stagesCard = frame({
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.fromOffset(820, 520),
	BackgroundColor3 = P.Cream,
	ZIndex = 16,
}, stagesOverlay)
corner(stagesCard, 14)
stroke(stagesCard, P.GoldMuted, 3)
local stagesScale = Instance.new("UIScale")
stagesScale.Parent = stagesCard
local function layoutStages()
	if camera then
		local vp = camera.ViewportSize
		stagesScale.Scale = math.min(1, (vp.X - 16) / 820, (vp.Y - 16) / 520)
	end
end
layoutStages()
if camera then
	camera:GetPropertyChangedSignal("ViewportSize"):Connect(layoutStages)
end
label({
	Position = UDim2.fromOffset(0, 12),
	Size = UDim2.new(1, 0, 0, 36),
	Text = "Play Stages",
	Font = Enum.Font.GothamBold,
	TextSize = 32,
	TextColor3 = P.Crimson,
	ZIndex = 17,
}, stagesCard)

local DF: { [string]: any } = {}
do
-- Run Difficulty picker (stacks on top of each map's difficulty tier).
DF.difficultyButtons = {}
DF.refreshDifficultyButtons = function()
	for _, d in Config.Difficulties do
		DF.difficultyButtons[d.Id].BackgroundColor3 = if d.Id == selectedDifficulty then P.Crimson else P.Wood
	end
	if CAM.RefreshRewards then
		CAM.RefreshRewards()
	end
end
label({ Position = UDim2.fromOffset(20, 104), Size = UDim2.fromOffset(102, 30), Text = "Run Mode", TextXAlignment = Enum.TextXAlignment.Left, TextSize = 15, TextColor3 = P.Ink, ZIndex = 17 }, stagesCard)
for i, d in Config.Difficulties do
	local b = button({
		Name = "Difficulty" .. d.Name,
		Position = UDim2.fromOffset(124 + (i - 1) * 168, 104),
		Size = UDim2.fromOffset(158, 30),
		BackgroundColor3 = P.Wood,
		Text = d.Name,
		TextSize = 15,
		ZIndex = 17,
	}, stagesCard)
	corner(b, 8)
	DF.difficultyButtons[d.Id] = b
	b.Activated:Connect(function()
		selectedDifficulty = d.Id
		DF.refreshDifficultyButtons()
	end)
end
DF.refreshDifficultyButtons()
end

local stageNodes: { TextButton } = {}
CAM.CarolCards = {}
CAM.CarolAct2Cards = {}
do
	-- Campaign tabs: Tutorial (5), Carol Act I (16), Carol Act II (14)
	local activeCampaignTab = "playtest"
	local campaignTabButtons: { [string]: TextButton } = {}
	local tabDefs = {
		{ Id = "playtest", Name = "TabPlaytest", Text = "Tutorial" },
		{ Id = "carol_act1", Name = "TabCarolAct1", Text = "Carol Act I (16)" },
		{ Id = "carol_act2", Name = "TabCarolAct2", Text = "Carol Act II (14)" },
	}
	for i, td in tabDefs do
		local tb = button({
			Name = td.Name,
			Position = UDim2.fromOffset(20 + (i - 1) * 264, 50),
			Size = UDim2.fromOffset(252, 46),
			BackgroundColor3 = if td.Id == activeCampaignTab then P.Crimson else P.Wood,
			Text = td.Text,
			TextSize = 15,
			ZIndex = 17,
		}, stagesCard)
		corner(tb, 8)
		campaignTabButtons[td.Id] = tb
	end

	-- Pane 1: Tutorial (Stages 1..5), vertical episode list
	local playtestPane = Instance.new("ScrollingFrame")
	playtestPane.Name = "PlaytestPane"
	playtestPane.Position = UDim2.fromOffset(20, 146)
	playtestPane.Size = UDim2.new(1, -40, 1, -214)
	playtestPane.BackgroundColor3 = Color3.fromRGB(240, 232, 214)
	playtestPane.BorderSizePixel = 0
	playtestPane.ScrollBarThickness = 8
	playtestPane.CanvasSize = UDim2.fromOffset(0, Levels.PlaytestCount * 80 + 12)
	playtestPane.Visible = true
	playtestPane.ZIndex = 17
	playtestPane.Parent = stagesCard
	corner(playtestPane, 10)

	CAM.TutorialCards = {}
	for i = 1, Levels.PlaytestCount do
		local st = Levels.Stages[i]
		local node = button({
			Name = "Stage" .. i,
			Position = UDim2.fromOffset(8, 6 + (i - 1) * 80),
			Size = UDim2.new(1, -24, 0, 72),
			BackgroundColor3 = Color3.fromRGB(252, 247, 236),
			Text = "",
			ZIndex = 18,
		}, playtestPane)
		corner(node, 8)
		stroke(node, P.PanelEdge, 1.5)
		local num = label({
			Name = "RoundBadge",
			Position = UDim2.fromOffset(10, 14),
			Size = UDim2.fromOffset(78, 44),
			BackgroundTransparency = 0,
			BackgroundColor3 = P.Wood,
			Text = "Round " .. tostring(i),
			TextSize = 14,
			TextColor3 = P.Cream,
			ZIndex = 19,
		}, node)
		corner(num, 8)
		label({
			Name = "StageTitle",
			Position = UDim2.fromOffset(98, 8),
			Size = UDim2.new(1, -330, 0, 28),
			Text = st.Name,
			TextXAlignment = Enum.TextXAlignment.Left,
			Font = Enum.Font.GothamBold,
			TextSize = 18,
			TextColor3 = Color3.fromRGB(255, 244, 220),
			ZIndex = 19,
		}, node)
		label({
			Name = "StageSub",
			Position = UDim2.fromOffset(98, 38),
			Size = UDim2.new(1, -330, 0, 24),
			Text = tostring(#st.Waves) .. " waves",
			TextXAlignment = Enum.TextXAlignment.Left,
			Font = Enum.Font.Gotham,
			TextSize = 14,
			TextColor3 = Color3.fromRGB(243, 236, 214),
			ZIndex = 19,
		}, node)
		local reward = label({
			Name = "RewardBadge",
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.new(1, -108, 0, 10),
			Size = UDim2.fromOffset(118, 24),
			BackgroundTransparency = 0,
			BackgroundColor3 = P.GoldLight,
			Text = if i == Levels.PlaytestCount then "Gift +" .. tostring(Config.TUTORIAL_CLEAR_TICKET_GIFT) else "+" .. tostring(Config.MatchTicketReward(st.MapTier or "easy", selectedDifficulty)) .. " Tickets",
			Font = Enum.Font.GothamBold,
			TextSize = 14,
			TextColor3 = P.Ink,
			ZIndex = 19,
		}, node)
		corner(reward, 6)
		local clearedBadge = label({
			Name = "ClearedBadge",
			AnchorPoint = Vector2.new(1, 1),
			Position = UDim2.new(1, -108, 1, -10),
			Size = UDim2.fromOffset(78, 24),
			BackgroundTransparency = 0,
			BackgroundColor3 = Color3.fromRGB(36, 128, 72),
			Text = "Cleared",
			Font = Enum.Font.GothamBold,
			TextSize = 14,
			TextColor3 = Color3.fromRGB(255, 252, 244),
			Visible = false,
			ZIndex = 19,
		}, node)
		corner(clearedBadge, 6)
		local playLbl = label({
			Name = "PlayLabel",
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, -12, 0.5, 0),
			Size = UDim2.fromOffset(84, 40),
			BackgroundTransparency = 0,
			BackgroundColor3 = P.Crimson,
			Text = "Play",
			Font = Enum.Font.GothamBold,
			TextSize = 16,
			TextColor3 = P.Cream,
			ZIndex = 19,
		}, node)
		corner(playLbl, 8)
		stageNodes[i] = node
		CAM.TutorialCards[i] = { Button = node, ClearedBadge = clearedBadge, Play = playLbl, Reward = reward }
		AUD.AttachStageSplash(node, i)
	end

	-- Pane 2: A Christmas Carol Act I (Movements 1..16, stage indices 6..21)
	local carolAct1Pane = Instance.new("ScrollingFrame")
	carolAct1Pane.Name = "CarolAct1List"
	carolAct1Pane.Position = UDim2.fromOffset(20, 146)
	carolAct1Pane.Size = UDim2.new(1, -40, 1, -214)
	carolAct1Pane.BackgroundColor3 = Color3.fromRGB(240, 232, 214)
	carolAct1Pane.BorderSizePixel = 0
	carolAct1Pane.ScrollBarThickness = 8
	carolAct1Pane.CanvasSize = UDim2.fromOffset(0, Levels.CarolAct1Count * 80 + 12)
	carolAct1Pane.Visible = false
	carolAct1Pane.ZIndex = 17
	carolAct1Pane.Parent = stagesCard
	corner(carolAct1Pane, 10)

	for m = 1, Levels.CarolAct1Count do
		local idx = Levels.CarolAct1Start + m - 1
		local st = Levels.Stages[idx]
		local tier = Config.MapTier(st.MapTier)
		local card = button({
			Name = "CarolStage" .. m,
			Position = UDim2.fromOffset(8, 6 + (m - 1) * 80),
			Size = UDim2.new(1, -24, 0, 72),
			BackgroundColor3 = Color3.fromRGB(252, 247, 236),
			Text = "",
			ZIndex = 18,
		}, carolAct1Pane)
		corner(card, 8)
		stroke(card, P.PanelEdge, 1.5)
		label({
			Position = UDim2.fromOffset(12, 8),
			Size = UDim2.new(0.62, 0, 0, 24),
			Text = "M" .. tostring(m) .. ". " .. st.Name,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextSize = 17,
			TextColor3 = Color3.fromRGB(255, 244, 220),
			ZIndex = 19,
		}, card)
		label({
			Position = UDim2.fromOffset(12, 34),
			Size = UDim2.new(0.76, 0, 0, 28),
			Text = tostring(#st.Waves) .. " waves | " .. st.Blurb,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextWrapped = true,
			Font = Enum.Font.Gotham,
			TextSize = 14,
			TextColor3 = Color3.fromRGB(243, 236, 214),
			ZIndex = 19,
		}, card)
		local tierBadge = label({
			Name = "MapTierBadge",
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.new(1, -12, 0, 8),
			Size = UDim2.fromOffset(86, 24),
			BackgroundTransparency = 0,
			BackgroundColor3 = if tier then tier.Color else P.Wood,
			Text = if tier then tier.Name else "Easy",
			TextSize = 13,
			TextColor3 = Color3.new(1, 1, 1),
			ZIndex = 19,
		}, card)
		corner(tierBadge, 6)
		local rewardLbl = label({
			Name = "RewardBadge",
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.new(1, -104, 0, 8),
			Size = UDim2.fromOffset(82, 24),
			BackgroundTransparency = 0,
			BackgroundColor3 = P.GoldLight,
			Text = "+" .. tostring(Config.MatchTicketReward(st.MapTier or "easy", selectedDifficulty)) .. " Tix",
			Font = Enum.Font.GothamBold,
			TextSize = 12,
			TextColor3 = P.Ink,
			ZIndex = 19,
		}, card)
		corner(rewardLbl, 6)
		local statusLbl = label({
			Name = "Status",
			AnchorPoint = Vector2.new(1, 1),
			Position = UDim2.new(1, -12, 1, -8),
			Size = UDim2.fromOffset(110, 20),
			Text = "Play",
			TextXAlignment = Enum.TextXAlignment.Right,
			Font = Enum.Font.GothamBold,
			TextSize = 13,
			TextColor3 = P.Wood,
			ZIndex = 19,
		}, card)
		local clearedBadge = label({
			Name = "ClearedBadge",
			AnchorPoint = Vector2.new(1, 1),
			Position = UDim2.new(1, -128, 1, -8),
			Size = UDim2.fromOffset(78, 24),
			BackgroundTransparency = 0,
			BackgroundColor3 = Color3.fromRGB(36, 128, 72),
			Text = "Cleared",
			Font = Enum.Font.GothamBold,
			TextSize = 14,
			TextColor3 = Color3.fromRGB(255, 252, 244),
			Visible = false,
			ZIndex = 19,
		}, card)
		corner(clearedBadge, 6)
		local endlessBtn = button({
			Name = "EndlessButton",
			AnchorPoint = Vector2.new(1, 1),
			Position = UDim2.new(1, -12, 1, -6),
			Size = UDim2.fromOffset(92, 28),
			BackgroundColor3 = Color3.fromRGB(92, 52, 140),
			Text = "Endless",
			TextSize = 14,
			Visible = false,
			ZIndex = 20,
		}, card)
		corner(endlessBtn, 6)
		CAM.CarolCards[m] = { Button = card, Status = statusLbl, Reward = rewardLbl, ClearedBadge = clearedBadge, Endless = endlessBtn, StageIndex = idx, MapTier = st.MapTier or "easy" }
		AUD.AttachStageSplash(card, idx)
	end

	-- Pane 3: A Christmas Carol Act II (Movements 17..30, stage indices 22..35)
	local carolAct2Pane = Instance.new("ScrollingFrame")
	carolAct2Pane.Name = "CarolAct2List"
	carolAct2Pane.Position = UDim2.fromOffset(20, 146)
	carolAct2Pane.Size = UDim2.new(1, -40, 1, -214)
	carolAct2Pane.BackgroundColor3 = Color3.fromRGB(240, 232, 214)
	carolAct2Pane.BorderSizePixel = 0
	carolAct2Pane.ScrollBarThickness = 8
	carolAct2Pane.CanvasSize = UDim2.fromOffset(0, Levels.CarolAct2Count * 80 + 12)
	carolAct2Pane.Visible = false
	carolAct2Pane.ZIndex = 17
	carolAct2Pane.Parent = stagesCard
	corner(carolAct2Pane, 10)

	for m = 1, Levels.CarolAct2Count do
		local idx = Levels.CarolAct2Start + m - 1
		local st = Levels.Stages[idx]
		local movNum = st.MovementNumber or (16 + m)
		local tier = Config.MapTier(st.MapTier)
		local card = button({
			Name = "CarolAct2Stage" .. movNum,
			Position = UDim2.fromOffset(8, 6 + (m - 1) * 80),
			Size = UDim2.new(1, -24, 0, 72),
			BackgroundColor3 = Color3.fromRGB(252, 247, 236),
			Text = "",
			ZIndex = 18,
		}, carolAct2Pane)
		corner(card, 8)
		stroke(card, P.PanelEdge, 1.5)
		label({
			Position = UDim2.fromOffset(12, 8),
			Size = UDim2.new(0.56, 0, 0, 24),
			Text = "M" .. tostring(movNum) .. ". " .. st.Name,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextSize = 17,
			TextColor3 = Color3.fromRGB(255, 244, 220),
			ZIndex = 19,
		}, card)
		label({
			Position = UDim2.fromOffset(12, 34),
			Size = UDim2.new(0.76, 0, 0, 28),
			Text = tostring(#st.Waves) .. " waves | " .. st.Blurb,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextWrapped = true,
			Font = Enum.Font.Gotham,
			TextSize = 14,
			TextColor3 = Color3.fromRGB(243, 236, 214),
			ZIndex = 19,
		}, card)
		local rewardLbl = label({
			Name = "RewardBadge",
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.new(1, -104, 0, 8),
			Size = UDim2.fromOffset(82, 24),
			BackgroundTransparency = 0,
			BackgroundColor3 = P.GoldLight,
			Text = "+" .. tostring(Config.MatchTicketReward(st.MapTier or "easy", selectedDifficulty)) .. " Tix",
			Font = Enum.Font.GothamBold,
			TextSize = 12,
			TextColor3 = P.Ink,
			ZIndex = 19,
		}, card)
		corner(rewardLbl, 6)
		local tierBadge = label({
			Name = "MapTierBadge",
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.new(1, -12, 0, 8),
			Size = UDim2.fromOffset(86, 24),
			BackgroundTransparency = 0,
			BackgroundColor3 = if tier then tier.Color else P.Wood,
			Text = if tier then tier.Name else "Easy",
			TextSize = 13,
			TextColor3 = Color3.new(1, 1, 1),
			ZIndex = 19,
		}, card)
		corner(tierBadge, 6)
		local statusLbl = label({
			Name = "Status",
			AnchorPoint = Vector2.new(1, 1),
			Position = UDim2.new(1, -12, 1, -8),
			Size = UDim2.fromOffset(110, 20),
			Text = "Play",
			TextXAlignment = Enum.TextXAlignment.Right,
			Font = Enum.Font.GothamBold,
			TextSize = 13,
			TextColor3 = P.Wood,
			ZIndex = 19,
		}, card)
		local clearedBadge = label({
			Name = "ClearedBadge",
			AnchorPoint = Vector2.new(1, 1),
			Position = UDim2.new(1, -128, 1, -8),
			Size = UDim2.fromOffset(78, 24),
			BackgroundTransparency = 0,
			BackgroundColor3 = Color3.fromRGB(36, 128, 72),
			Text = "Cleared",
			Font = Enum.Font.GothamBold,
			TextSize = 14,
			TextColor3 = Color3.fromRGB(255, 252, 244),
			Visible = false,
			ZIndex = 19,
		}, card)
		corner(clearedBadge, 6)
		local endlessBtn = button({
			Name = "EndlessButton",
			AnchorPoint = Vector2.new(1, 1),
			Position = UDim2.new(1, -12, 1, -6),
			Size = UDim2.fromOffset(92, 28),
			BackgroundColor3 = Color3.fromRGB(92, 52, 140),
			Text = "Endless",
			TextSize = 14,
			Visible = false,
			ZIndex = 20,
		}, card)
		corner(endlessBtn, 6)
		CAM.CarolAct2Cards[m] = { Button = card, Status = statusLbl, Reward = rewardLbl, ClearedBadge = clearedBadge, Endless = endlessBtn, StageIndex = idx, MapTier = st.MapTier or "easy" }
		AUD.AttachStageSplash(card, idx)
	end

	CAM.RefreshRewards = function()
		if AUD.RefreshStageRewards then
			AUD.RefreshStageRewards()
		end
	end

	local function setCampaignTab(which: string)
		activeCampaignTab = which
		CAM.ActiveCampaignTab = which
		playtestPane.Visible = which == "playtest"
		carolAct1Pane.Visible = which == "carol_act1"
		carolAct2Pane.Visible = which == "carol_act2"
	end
	CAM.CampaignTabButtons = campaignTabButtons
	CAM.SetCampaignTab = setCampaignTab
	for id, tb in campaignTabButtons do
		tb.Activated:Connect(function()
			if (id == "carol_act1" or id == "carol_act2") and AUD.TutorialLocked() then
				if AUD.ShowToast then AUD.ShowToast("Finish Tutorial") end
				setCampaignTab("playtest")
				if AUD.RefreshStages then
					AUD.RefreshStages()
				end
				return
			end
			if id == "carol_act2" and state and state.UnlockAll ~= true and (state.UnlockedCarolAct2 or (Levels.CarolAct2Start - 1)) < Levels.CarolAct2Start then
				if AUD.ShowToast then AUD.ShowToast("Clear Act I #16") end
				setCampaignTab("carol_act1")
				if AUD.RefreshStages then
					AUD.RefreshStages()
				end
				return
			end
			setCampaignTab(id)
			if AUD.RefreshStages then
				AUD.RefreshStages()
			end
		end)
		tb.MouseEnter:Connect(function()
			if (id == "carol_act1" or id == "carol_act2") and AUD.TutorialLocked() then
				if AUD.ShowToast then AUD.ShowToast("Finish Tutorial") end
			elseif id == "carol_act2" and state and state.UnlockAll ~= true and (state.UnlockedCarolAct2 or (Levels.CarolAct2Start - 1)) < Levels.CarolAct2Start then
				if AUD.ShowToast then AUD.ShowToast("Clear Act I #16") end
			end
		end)
	end

end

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

local muted = true
local initialAudioStateReceived = false
AUD.Music = Config.Music
AUD.A = Instance.new("Sound")
AUD.A.Name = "PartingNotesBGM_A"
AUD.A.Looped = true
AUD.A.Volume = 0
AUD.A.Parent = SoundService
AUD.B = Instance.new("Sound")
AUD.B.Name = "PartingNotesBGM_B"
AUD.B.Looped = true
AUD.B.Volume = 0
AUD.B.Parent = SoundService
AUD.Active = AUD.A
AUD.MusicVolume = 0.5
AUD.MasterVolume = 1
AUD.Settings = { Fx = true, Quality = "High", ShowDetails = false }
AUD.OnSettingsChanged = nil :: (() -> ())?
AUD.FX = { SelectedId = nil, TroopDmg = {} }
AUD.FX.FormatNumber = function(n: number): string
	return tostring(math.floor((n or 0) + 0.5))
end
AUD.Key = nil
AUD.MenuTime = 0
AUD.Fade = 0
AUD.Now = nil
AUD.HomeVolume = nil
AUD.VolumeButton = volumeButton

function AUD.IsStudio(): boolean
	local ok, studio = pcall(function()
		return RunService:IsStudio()
	end)
	return ok and studio == true
end

function AUD.TargetVolume(): number
	if muted then
		return 0
	end
	return Config.EffectiveBgmVolume(AUD.MasterVolume, AUD.MusicVolume, AUD.Key == "menu")
end

function AUD.RefreshHud()
	if AUD.OnSettingsChanged then
		AUD.OnSettingsChanged()
	end
	local title = "None"
	if AUD.Key then
		local info = AUD.Music.GetTrack(AUD.Key)
		if info then
			title = info.Title
		end
	end
	if AUD.Now then
		AUD.Now.Text = "Now Playing: " .. title
	end
end

function AUD.TutorialLocked(): boolean
	if not state then
		return true
	end
	return state.TutorialComplete ~= true and state.UnlockAll ~= true
end

-- Pooled SFX player with per-key cooldown, polyphony cap, and subtle pitch variation.
AUD.SfxPool = {} :: { Sound }
AUD.SfxLast = {} :: { [string]: number }
AUD.SfxMaxVoices = 6
for i = 1, AUD.SfxMaxVoices do
	local snd = Instance.new("Sound")
	snd.Name = "PartingNotesSfx" .. tostring(i)
	snd.Looped = false
	snd.Volume = 0
	snd.Parent = SoundService
	AUD.SfxPool[i] = snd
end
AUD.SfxCursor = 1

AUD.SfxTheme = "classic_choir"
AUD.BackgroundTheme = "sanders_crimson"

function AUD.SfxProfile(themeId: string?): any
	return AUD.Cosmetics.Get("sfx", themeId or AUD.SfxTheme or "classic_choir") or AUD.Cosmetics.Get("sfx", "classic_choir")
end

function AUD.PlayThemedSound(soundId: string, vol: number, profile: any, speedJitter: number)
	local speed = (profile.Speed or 1) * speedJitter
	local chosen: Sound? = nil
	for _, s in AUD.SfxPool do
		if not s.IsPlaying then
			chosen = s
			break
		end
	end
	if not chosen then
		chosen = AUD.SfxPool[AUD.SfxCursor]
		AUD.SfxCursor = (AUD.SfxCursor % AUD.SfxMaxVoices) + 1
	end
	if chosen then
		chosen.SoundId = soundId
		chosen.Volume = vol * (profile.Volume or 1)
		chosen.PlaybackSpeed = speed
		pcall(function()
			chosen:Play()
		end)
	end
	if (profile.LayerVolume or 0) > 0 and (profile.LayerSpeed or 0) > 0 then
		local layer: Sound? = nil
		for _, s in AUD.SfxPool do
			if not s.IsPlaying and s ~= chosen then
				layer = s
				break
			end
		end
		if layer then
			layer.SoundId = soundId
			layer.Volume = vol * profile.LayerVolume
			layer.PlaybackSpeed = profile.LayerSpeed * speedJitter
			pcall(function()
				layer:Play()
			end)
		end
	end
	if (profile.EchoVolume or 0) > 0 and (profile.EchoDelay or 0) > 0 then
		task.delay(profile.EchoDelay, function()
			local echo: Sound? = nil
			for _, s in AUD.SfxPool do
				if not s.IsPlaying then
					echo = s
					break
				end
			end
			if echo then
				echo.SoundId = soundId
				echo.Volume = vol * profile.EchoVolume
				echo.PlaybackSpeed = speed * 0.98
				pcall(function()
					echo:Play()
				end)
			end
		end)
	end
end

function AUD.PreviewSfxTheme(themeId: string)
	if muted then
		return
	end
	local soundId = AUD.Music.ResolveSfxId("ability", AUD.IsStudio())
	if soundId == "" then
		soundId = AUD.Music.ResolveSfxId("upgrade", AUD.IsStudio())
	end
	if soundId == "" then
		return
	end
	local vol = Config.EffectiveSfxVolume(AUD.MasterVolume, true)
	if vol <= 0.001 then
		vol = 0.6
	end
	AUD.PlayThemedSound(soundId, vol, AUD.SfxProfile(themeId), 1)
end

function AUD.PlaySfx(key: string, volScale: number?)
	if muted or AUD.Settings.Fx ~= true then
		return
	end
	local vol = Config.EffectiveSfxVolume(AUD.MasterVolume, AUD.Settings.Fx == true) * (volScale or 1)
	if vol <= 0.001 then
		return
	end
	local now = os.clock()
	local minGap = if key == "hit" then 0.07 elseif string.sub(key, 1, 7) == "attack_" then 0.055 else 0.04
	if (AUD.SfxLast[key] or 0) + minGap > now then
		return
	end
	local soundId = AUD.Music.ResolveSfxId(key, AUD.IsStudio())
	if soundId == "" then
		return
	end
	AUD.SfxLast[key] = now
	-- Pick a free voice from the pool, or recycle in round-robin.
	AUD.PlayThemedSound(soundId, vol, AUD.SfxProfile(AUD.SfxTheme), 0.94 + math.random() * 0.12)
end

function AUD.ApplyVolumes()
	local vol = AUD.TargetVolume()
	if AUD.Active.IsPlaying then
		AUD.Active.Volume = vol
	end
	local other = if AUD.Active == AUD.A then AUD.B else AUD.A
	if muted then
		other.Volume = 0
	end
	if muted or AUD.Settings.Fx ~= true then
		for _, s in AUD.SfxPool do
			s.Volume = 0
		end
	end
end

function AUD.FadeOut()
	AUD.Fade += 1
	local token = AUD.Fade
	AUD.Key = nil
	AUD.RefreshHud()
	for _, deck in { AUD.A, AUD.B } do
		if deck.IsPlaying or deck.Volume > 0 then
			local tw = TweenService:Create(deck, TweenInfo.new(0.75), { Volume = 0 })
			tw:Play()
			tw.Completed:Connect(function()
				if token == AUD.Fade then
					deck:Stop()
				end
			end)
		end
	end
end

local function stopAllMusic()
	AUD.Fade += 1
	AUD.Key = nil
	AUD.Active.Volume = 0
	AUD.Active:Stop()
	local other = if AUD.Active == AUD.A then AUD.B else AUD.A
	other.Volume = 0
	other:Stop()
	AUD.RefreshHud()
end

function AUD.Crossfade(key: string, soundId: string, startAt: number)
	local incoming = if AUD.Active == AUD.A then AUD.B else AUD.A
	local outgoing = AUD.Active
	AUD.Fade += 1
	local token = AUD.Fade
	incoming:Stop()
	incoming.SoundId = soundId
	incoming.Looped = true
	incoming.Volume = 0
	incoming.TimePosition = startAt
	AUD.Active = incoming
	AUD.Key = key
	AUD.RefreshHud()
	local function beginIncoming()
		if AUD.Active ~= incoming then
			return
		end
		incoming:Play()
		TweenService:Create(incoming, TweenInfo.new(0.75), { Volume = AUD.TargetVolume() }):Play()
	end
	if incoming.IsLoaded then
		beginIncoming()
	else
		incoming.Loaded:Once(beginIncoming)
	end
	if outgoing ~= incoming and (outgoing.IsPlaying or outgoing.Volume > 0) then
		local tw = TweenService:Create(outgoing, TweenInfo.new(0.75), { Volume = 0 })
		tw:Play()
		tw.Completed:Connect(function()
			if token == AUD.Fade and outgoing ~= AUD.Active then
				outgoing:Stop()
			end
		end)
	end
end

local requestedStageTrack: string? = nil

local function playMenuMusic()
	requestedStageTrack = nil
	-- Already on the menu track: keep it running untouched, even while it is still loading.
	if AUD.Key == "menu" then
		AUD.RefreshHud()
		return
	end
	local soundId = AUD.Music.ResolveSoundId("menu", AUD.IsStudio())
	if soundId == "" then
		warn("Parting Notes: menu music asset is unavailable")
		return
	end
	if initialAudioStateReceived and muted then
		AUD.ApplyVolumes()
	end
	AUD.Crossfade("menu", soundId, AUD.MenuTime)
	task.delay(0.5, function()
		if front.Mode ~= "play" and AUD.Key == "menu" then
			AUD.RefreshHud()
			if AUD.Active.IsLoaded and not AUD.Active.IsPlaying then
				AUD.Active:Play()
				AUD.Active.Volume = AUD.TargetVolume()
			end
		end
	end)
end

-- Stage loops. Fair Harvard is menu-only and never starts during a match.
-- Stage music only plays during gameplay. Server snapshots that arrive on join or after
-- returning Home refresh the HUD while the menu track keeps playing uninterrupted.
local function playStageMusic(stageId: string, musicTrack: string?)
	if front.Mode ~= "play" then
		return
	end
	local trackKey = if typeof(musicTrack) == "string" and musicTrack ~= "" then musicTrack else stageId
	requestedStageTrack = trackKey
	if not AUD.Music.CanPlayInGameplay(trackKey) then
		if AUD.Key == "menu" and AUD.Active.IsPlaying then
			AUD.MenuTime = AUD.Active.TimePosition
		end
		if AUD.Key ~= nil then
			AUD.FadeOut()
		end
		return
	end
	local track = AUD.Music.GetTrack(trackKey)
	local key = if track then track.Id else stageId
	if AUD.Key == key and AUD.Active.IsPlaying then
		return
	end
	if AUD.Key == "menu" and AUD.Active.IsPlaying then
		AUD.MenuTime = AUD.Active.TimePosition
	end
	local soundId = AUD.Music.ResolveSoundId(trackKey, AUD.IsStudio())
	if soundId == "" then
		AUD.FadeOut()
		return
	end
	AUD.Crossfade(key, soundId, 0)
end

local function switchStageMusic(stageId: string, musicTrack: string?)
	local trackKey = if typeof(musicTrack) == "string" and musicTrack ~= "" then musicTrack else stageId
	if requestedStageTrack == trackKey then
		return
	end
	requestedStageTrack = trackKey
	stopAllMusic()
	task.delay(0.12, function()
		if front.Mode == "play" and requestedStageTrack == trackKey then
			playStageMusic(stageId, musicTrack)
		end
	end)
end

local function toggleMute()
	muted = not muted
	AUD.ApplyVolumes()
	AUD.RefreshHud()
	remote("SetAudioMuted"):FireServer(muted, true)
end

function AUD.CycleVolume()
	-- Legacy volume stepping now opens the Settings panel.
	if AUD.ToggleSettings then
		AUD.ToggleSettings()
	end
end

volumeButton.Activated:Connect(AUD.CycleVolume)

AUD.Now = label({
	Name = "NowPlaying",
	AnchorPoint = Vector2.new(0.5, 1),
	Position = UDim2.new(0.5, 0, 1, -8),
	Size = UDim2.fromOffset(420, 22),
	Text = "Now Playing: None",
	Font = Enum.Font.Gotham,
	TextSize = 14,
	TextColor3 = P.GoldLight,
	BackgroundTransparency = 1,
	ZIndex = 6,
}, gui)

--------------------------------------------------------------------------------
-- Local UI state
--------------------------------------------------------------------------------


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
AUD.ShowToast = showToast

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
		local badgeToast = AUD.BadgeToast
		if badgeToast and badgeToast.Visible and (obj == badgeToast or obj:IsDescendantOf(badgeToast)) then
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
	local unbox = AUD.UnboxOverlay ~= nil and AUD.UnboxOverlay.Visible == true
	return stagesOverlay.Visible
		or andyOverlay.Visible
		or auditionsOverlay.Visible
		or AUD.RosterDetailOpen == true
		or endOverlay.Visible
		or unbox
		or guide
		or gui:GetAttribute("TicketShopOpen") == true
		or gui:GetAttribute("DictionaryOpen") == true
		or gui:GetAttribute("ShopOpen") == true
		or gui:GetAttribute("ProfileOpen") == true
		or gui:GetAttribute("AndyGuideOpen") == true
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
	if state.Gold < singerCost(def) then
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
		local minX, maxX, minZ, maxZ = Config.Bounds(currentStage())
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
	local issue = Rules.PlacementIssue(Config.BoardFor(currentStage()), currentStage(), at.X, at.Z, singerList())
	local ok = issue == nil and state ~= nil and state.Gold >= singerCost(def)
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
	local issue = Rules.PlacementIssue(Config.BoardFor(currentStage()), currentStage(), at.X, at.Z, singerList())
	if issue then
		showToast(Rules.PlacementMessage(issue))
		return
	end
	local def = Config.Singers[placing]
	if state.Gold < singerCost(def) then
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

-- Upgrade cards show full details while Shift is held.
local shiftHeld = false

local function detailsShown(): boolean
	return shiftHeld or AUD.Settings.ShowDetails == true
end

-- Boss HP bar, bottom-left BTD6-style Ability Bar, and selected-singer Passive text.
DF.HUD2 = {}
do
	DF.HUD2.PassiveLabel = label({
		Name = "PassiveInfo",
		Position = UDim2.fromOffset(10, 404),
		Size = UDim2.new(1, -20, 0, 64),
		AutomaticSize = Enum.AutomaticSize.None,
		ClipsDescendants = true,
		Text = "",
		TextWrapped = true,
		TextTruncate = Enum.TextTruncate.AtEnd,
		TextYAlignment = Enum.TextYAlignment.Top,
		Font = Enum.Font.Gotham,
		TextSize = 11,
		TextColor3 = P.CreamSoft,
		Visible = false,
	}, panel)

	DF.HUD2.BossBar = frame({
		Name = "BossHpBar",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, -COLUMN_W / 2, 0, 62),
		Size = UDim2.fromOffset(360, 40),
		BackgroundColor3 = Color3.fromRGB(36, 12, 18),
		Visible = false,
		ZIndex = 7,
	}, gui)
	corner(DF.HUD2.BossBar, 10)
	stroke(DF.HUD2.BossBar, P.GoldMuted, 2)
	DF.HUD2.BossScale = Instance.new("UIScale")
	DF.HUD2.BossScale.Name = "BossBarScale"
	DF.HUD2.BossScale.Parent = DF.HUD2.BossBar
	DF.HUD2.BossTitle = label({
		Name = "BossTitle",
		Position = UDim2.fromOffset(8, 2),
		Size = UDim2.new(1, -16, 0, 18),
		Text = "Dissonant Symphony",
		Font = Enum.Font.GothamBold,
		TextSize = 16,
		TextColor3 = P.GoldLight,
		ZIndex = 8,
	}, DF.HUD2.BossBar)
	local track = frame({
		Position = UDim2.fromOffset(10, 22),
		Size = UDim2.new(1, -20, 0, 12),
		BackgroundColor3 = Color3.fromRGB(20, 8, 12),
		ZIndex = 8,
	}, DF.HUD2.BossBar)
	corner(track, 6)
	DF.HUD2.BossFill = frame({
		Name = "BossFill",
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = P.Crimson,
		ZIndex = 9,
	}, track)
	corner(DF.HUD2.BossFill, 6)

	DF.HUD2.AbilityBar = frame({
		Name = "AbilityBar",
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, 14, 1, -14),
		Size = UDim2.fromOffset(390, 56),
		BackgroundTransparency = 1,
		Visible = false,
		ZIndex = 7,
	}, gui)
	DF.HUD2.AbilityScale = Instance.new("UIScale")
	DF.HUD2.AbilityScale.Name = "AbilityBarScale"
	DF.HUD2.AbilityScale.Parent = DF.HUD2.AbilityBar
	DF.HUD2.AbilityButtons = {}
	for i = 1, 3 do
		local b = button({
			Name = "AbilityBtn" .. i,
			Position = UDim2.fromOffset((i - 1) * 130, 0),
			Size = UDim2.fromOffset(124, 54),
			BackgroundColor3 = Color3.fromRGB(48, 28, 32),
			Text = "",
			Visible = false,
			ZIndex = 8,
		}, DF.HUD2.AbilityBar)
		corner(b, 10)
		local edge = stroke(b, P.GoldMuted, 2)
		local nm = label({ Position = UDim2.fromOffset(4, 4), Size = UDim2.new(1, -46, 0, 18), Text = "", AutomaticSize = Enum.AutomaticSize.None, ClipsDescendants = true, TextTruncate = Enum.TextTruncate.AtEnd, TextSize = 12, TextColor3 = P.GoldLight, ZIndex = 9 }, b)
		local cd = label({ AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -4, 0, 4), Size = UDim2.fromOffset(38, 18), Text = "Ready", AutomaticSize = Enum.AutomaticSize.None, ClipsDescendants = true, TextTruncate = Enum.TextTruncate.AtEnd, Font = Enum.Font.Gotham, TextSize = 11, TextColor3 = P.Cream, ZIndex = 9 }, b)
		local description = label({ Position = UDim2.fromOffset(4, 26), Size = UDim2.new(1, -8, 0, 24), Text = "", AutomaticSize = Enum.AutomaticSize.None, ClipsDescendants = true, TextWrapped = true, TextTruncate = Enum.TextTruncate.AtEnd, TextYAlignment = Enum.TextYAlignment.Top, Font = Enum.Font.Gotham, TextSize = 10, TextColor3 = P.CreamSoft, Visible = false, ZIndex = 9 }, b)
		local entry = { Button = b, Edge = edge, Name = nm, Cooldown = cd, Description = description, Id = "" }
		b.Activated:Connect(function()
			if entry.Id ~= "" then
				remote("TriggerAbility"):FireServer(entry.Id)
				AUD.PlaySfx("ability", 0.9)
			end
		end)
		DF.HUD2.AbilityButtons[i] = entry
	end
end

local function compactUpgradeSummary(def: any, path: string, tierIdx: number): string
	local fxList = if path == "left" then def.LeftFx else def.RightFx
	local fx = if fxList then fxList[tierIdx] else nil
	local parts = {}
	if fx then
		if (fx.Damage or 0) > 0 then
			table.insert(parts, "+" .. tostring(fx.Damage) .. " Dmg")
		end
		if (fx.Range or 0) > 0 then
			table.insert(parts, "+" .. tostring(math.floor(fx.Range * 10 + 0.5) / 10) .. " Rng")
		end
		if (fx.RateMult or 0) > 0 and fx.RateMult ~= 1 then
			table.insert(parts, "+" .. tostring(math.floor((fx.RateMult - 1) * 100 + 0.5)) .. "% Spd")
		end
		if (fx.Trill or 0) > 0 then
			table.insert(parts, "+" .. tostring(fx.Trill) .. " Trill")
		end
		if (fx.Chain or 0) > 0 then
			table.insert(parts, "+" .. tostring(fx.Chain) .. " Chain")
		end
		if (fx.Splash or 0) > 0 then
			table.insert(parts, "+" .. tostring(math.floor(fx.Splash * 10 + 0.5) / 10) .. " Splash")
		end
		if (fx.AuraBonus or 0) > 0 then
			table.insert(parts, "+" .. tostring(math.floor(fx.AuraBonus * 100 + 0.5)) .. "% Aura")
		end
		if (fx.Slow or 0) > 0 then
			table.insert(parts, tostring(math.floor(fx.Slow * 100 + 0.5)) .. "% Slow")
		end
		if fx.RevealGhost then
			table.insert(parts, "Reveal")
		end
	end
	if #parts > 0 then
		return table.concat(parts, ", ")
	end
	local texts = if path == "left" then def.LeftText else def.RightText
	return (texts and texts[tierIdx]) or ""
end

local function refreshPath(ui: PathUi, card: TextButton, def: any, path: string, tier: number, otherTier: number, gold: number, rarityId: string?, discountMult: number?)
	local names = if path == "left" then def.LeftUpgrades else def.RightUpgrades
	local tableFor = Config.UpgradeCostsFor(rarityId)
	local costs = if path == "left" then tableFor.Left else tableFor.Right
	ui.Title.Text = if path == "left" then def.LeftLabel else def.RightLabel
	for i, pip in ui.Pips do
		pip.BackgroundColor3 = if i <= tier then P.GoldLight else Color3.fromRGB(90, 72, 56)
	end
	local issue = Rules.UpgradeIssue(if path == "left" then tier else otherTier, if path == "left" then otherTier else tier, path)
	if tier >= 3 then
		ui.Body.Text = if detailsShown() then names[3] .. "\n" .. compactUpgradeSummary(def, path, 3) else names[3]
		ui.Foot.Text = "Maxed"
		card.BackgroundColor3 = CARD_BROWN
		card.BackgroundTransparency = 0.3
	else
		local nextTier = tier + 1
		ui.Body.Text = if detailsShown() then names[nextTier] .. "\n" .. compactUpgradeSummary(def, path, nextTier) else names[nextTier]
		if issue == "crosspath" then
			ui.Foot.Text = "Locked"
			card.BackgroundColor3 = CARD_BROWN
			card.BackgroundTransparency = 0.45
		else
			local cost = Config.ScaledCost(costs[nextTier], activeDifficulty(), discountMult)
			ui.Foot.Text = "$" .. tostring(cost)
			card.BackgroundColor3 = if gold < cost then P.Wine else P.GrassDeep
			card.BackgroundTransparency = 0
		end
	end
	ui.Body.Font = if detailsShown() then Enum.Font.Gotham else Enum.Font.GothamBold
	ui.Body.TextSize = if detailsShown() then 11 else 14
	ui.Body.TextColor3 = if detailsShown() then P.CreamSoft else P.Cream
	card.AutomaticSize = Enum.AutomaticSize.None
	if AUD.CompactHud then
		local shownTier = if tier >= 3 then 3 else tier + 1
		-- The title shows the next upgrade's name; the body shows only its effect.
		ui.Body.Text = AUD.SafeLayout.UltraCompact(def, path, shownTier)
		ui.Title.Text = names[shownTier] or ui.Title.Text
	end
end


function AUD.ApplyDefaultStageTab()
	if not CAM.SetCampaignTab then
		return
	end
	if AUD.TutorialLocked() then
		CAM.SetCampaignTab("playtest")
		return
	end
	local act2Open = state and (state.UnlockAll == true or (state.UnlockedCarolAct2 or (Levels.CarolAct2Start - 1)) >= Levels.CarolAct2Start)
	local act1Cleared = true
	if state then
		for m = 1, Levels.CarolAct1Count do
			if not (state.Cleared and state.Cleared[Levels.CarolAct1Start + m - 1] == true) then
				act1Cleared = false
			end
		end
	end
	if act2Open and act1Cleared then
		local act2Cleared = true
		for m = 1, Levels.CarolAct2Count do
			if not (state.Cleared and state.Cleared[Levels.CarolAct2Start + m - 1] == true) then
				act2Cleared = false
			end
		end
		CAM.SetCampaignTab(if act2Cleared then "carol_act1" else "carol_act2")
	else
		CAM.SetCampaignTab("carol_act1")
	end
end


function AUD.RefreshStageSplashLooks()
	if not state or not AUD.StageSplashRows then
		return
	end
	local unlockedCarol = if state.UnlockAll then Levels.CarolAct1Count else (state.UnlockedCarolAct1 or 1)
	local unlockedAct2 = if state.UnlockAll then (Levels.CarolAct2Start + Levels.CarolAct2Count - 1) else (state.UnlockedCarolAct2 or (Levels.CarolAct2Start - 1))
	for idx, entry in AUD.StageSplashRows do
		local unlocked = true
		if idx <= Levels.PlaytestCount then
			unlocked = idx <= (state.UnlockedStage or 1)
		elseif idx < Levels.CarolAct2Start then
			unlocked = (idx - Levels.CarolAct1Start + 1) <= unlockedCarol and not AUD.TutorialLocked()
		else
			unlocked = idx <= unlockedAct2 and not AUD.TutorialLocked()
		end
		local cleared = state.Cleared and state.Cleared[idx] == true
		entry.Image.ImageTransparency = if unlocked then 0 else 0.45
		if cleared then
			entry.Scrim.BackgroundColor3 = Color3.fromRGB(16, 64, 36)
		elseif not unlocked then
			entry.Scrim.BackgroundColor3 = Color3.fromRGB(10, 8, 8)
			entry.Scrim.BackgroundTransparency = 0.08
		else
			entry.Scrim.BackgroundColor3 = Color3.fromRGB(18, 12, 10)
			entry.Scrim.BackgroundTransparency = 0.25
		end
	end
end


function AUD.RefreshStageRewards()
	if not AUD.StageTicketPayout then
		return
	end
	local tutorialDone = not AUD.TutorialLocked()
	if CAM.TutorialCards then
		for i, card in CAM.TutorialCards do
			if not tutorialDone then
				if i == Levels.PlaytestCount then
					card.Reward.Visible = true
					local payout = if state and state.TutorialGiftClaimed == true then AUD.StageTicketPayout(i, selectedDifficulty) else Config.TUTORIAL_CLEAR_TICKET_GIFT
					card.Reward.Text = if state and state.TutorialGiftClaimed == true then "+" .. tostring(payout) .. " Tickets" else "Gift +" .. tostring(Config.TUTORIAL_CLEAR_TICKET_GIFT)
				else
					local payout = AUD.StageTicketPayout(i, selectedDifficulty)
					card.Reward.Visible = payout > 0
					card.Reward.Text = "+" .. tostring(payout) .. " Tickets"
				end
			else
				card.Reward.Visible = true
				card.Reward.Text = "+" .. tostring(AUD.StageTicketPayout(i, selectedDifficulty)) .. " Tickets"
			end
		end
	end
	for _, list in { CAM.CarolCards, CAM.CarolAct2Cards } do
		if list then
			for _, item in list do
				if item.Reward then
					item.Reward.Text = "+" .. tostring(AUD.StageTicketPayout(item.StageIndex, selectedDifficulty)) .. " Tickets"
				end
			end
		end
	end
end

function AUD.StageTicketPayout(stageIndex: number, runDifficulty: string): number
	local st = Levels.Stages[stageIndex]
	if not st then
		return 0
	end
	local base = Config.MatchTicketReward(st.MapTier or "easy", runDifficulty)
	local isTutorial = (st.Campaign or "playtest") == "playtest"
	local combos = state and state.ClearedCombos
	local key = Rules.ClearComboKey(st.Id or stageIndex, runDifficulty, nil)
	local already = typeof(combos) == "table" and combos[key] == true
	local before = state ~= nil and Rules.StageClearedBefore(st.Id or stageIndex, state.Cleared, stageIndex, combos)
	local tickets = Rules.ClearTicketAward(base, isTutorial, already, before or false)
	return tickets
end

local function refreshStages()
	AUD.RefreshStages = refreshStages
	if not state then
		return
	end
	local locked = AUD.TutorialLocked()
	gui:SetAttribute("TutorialComplete", not locked)
	local act2Locked = locked or (state.UnlockAll ~= true and (state.UnlockedCarolAct2 or (Levels.CarolAct2Start - 1)) < Levels.CarolAct2Start)
	if CAM.CampaignTabButtons then
		local tut = CAM.CampaignTabButtons["playtest"]
		local c1 = CAM.CampaignTabButtons["carol_act1"]
		local c2 = CAM.CampaignTabButtons["carol_act2"]
		local tutCleared = true
		for i = 1, Levels.PlaytestCount do
			if not (state.Cleared and state.Cleared[i] == true) then
				tutCleared = false
			end
		end
		local act1Cleared = true
		for m = 1, Levels.CarolAct1Count do
			if not (state.Cleared and state.Cleared[Levels.CarolAct1Start + m - 1] == true) then
				act1Cleared = false
			end
		end
		local act2Cleared = true
		for m = 1, Levels.CarolAct2Count do
			if not (state.Cleared and state.Cleared[Levels.CarolAct2Start + m - 1] == true) then
				act2Cleared = false
			end
		end
		local active = CAM.ActiveCampaignTab or "playtest"
		if tut then
			tut.Text = if tutCleared then "Tutorial  ·  Cleared" else "Tutorial"
			tut.BackgroundColor3 = if tutCleared then Color3.fromRGB(36, 128, 72) elseif active == "playtest" then P.Crimson else P.Wood
			tut.TextColor3 = P.Cream
		end
		if c1 then
			c1.Text = if locked then "Carol Act I  ·  Finish Tutorial" elseif act1Cleared then "Carol Act I  ·  Cleared" else "Carol Act I"
			c1.AutoButtonColor = not locked
			if locked then
				c1.BackgroundColor3 = Color3.fromRGB(48, 42, 40)
				c1.TextColor3 = Color3.fromRGB(150, 142, 134)
			elseif act1Cleared then
				c1.BackgroundColor3 = Color3.fromRGB(36, 128, 72)
				c1.TextColor3 = P.Cream
			else
				c1.BackgroundColor3 = if active == "carol_act1" then P.Crimson else P.Wood
				c1.TextColor3 = P.Cream
			end
		end
		if c2 then
			c2.Text = if locked then "Carol Act II  ·  Finish Tutorial" elseif act2Locked then "Carol Act II  ·  Clear Act I #16" elseif act2Cleared then "Carol Act II  ·  Cleared" else "Carol Act II"
			c2.AutoButtonColor = not act2Locked
			if act2Locked then
				c2.BackgroundColor3 = Color3.fromRGB(48, 42, 40)
				c2.TextColor3 = Color3.fromRGB(150, 142, 134)
			elseif act2Cleared then
				c2.BackgroundColor3 = Color3.fromRGB(36, 128, 72)
				c2.TextColor3 = P.Cream
			else
				c2.BackgroundColor3 = if active == "carol_act2" then P.Crimson else P.Wood
				c2.TextColor3 = P.Cream
			end
		end
		if locked and CAM.SetCampaignTab then
			CAM.SetCampaignTab("playtest")
		elseif act2Locked and CAM.ActiveCampaignTab == "carol_act2" and CAM.SetCampaignTab then
			CAM.SetCampaignTab("carol_act1")
		end
	end
	for i, node in stageNodes do
		local unlocked = i <= (state.UnlockedStage or 1)
		local cleared = state.Cleared and state.Cleared[i] == true
		node.Text = ""
		if cleared then
			node.BackgroundColor3 = Color3.fromRGB(232, 248, 234)
		elseif unlocked then
			node.BackgroundColor3 = Color3.fromRGB(252, 247, 236)
		else
			node.BackgroundColor3 = Color3.fromRGB(224, 218, 208)
		end
		node.AutoButtonColor = unlocked
		local card = CAM.TutorialCards and CAM.TutorialCards[i]
		if card then
			card.ClearedBadge.Visible = cleared
			card.Play.Text = if unlocked then "Play" else "Locked"
			card.Play.BackgroundColor3 = if unlocked then P.Crimson else Color3.fromRGB(112, 104, 96)
		end
	end
	local unlockedCarol = if state.UnlockAll then Levels.CarolAct1Count else (state.UnlockedCarolAct1 or 1)
	for m, item in CAM.CarolCards do
		local unlocked = m <= unlockedCarol
		local cleared = state.Cleared and state.Cleared[item.StageIndex] == true
		if item.StageIndex == state.StageIndex then
			item.Button.BackgroundColor3 = Color3.fromRGB(255, 236, 214)
			item.Status.Text = "Play"
			item.Status.TextColor3 = P.Crimson
		elseif cleared then
			item.Button.BackgroundColor3 = Color3.fromRGB(232, 248, 234)
			item.Status.Text = "Play"
			item.Status.TextColor3 = Color3.fromRGB(46, 122, 62)
		elseif unlocked then
			item.Button.BackgroundColor3 = Color3.fromRGB(252, 247, 236)
			item.Status.Text = "Play"
			item.Status.TextColor3 = P.Wood
		else
			item.Button.BackgroundColor3 = Color3.fromRGB(224, 218, 208)
			item.Status.Text = "Locked"
			item.Status.TextColor3 = Color3.fromRGB(112, 104, 96)
		end
		item.Button.AutoButtonColor = unlocked
		if item.ClearedBadge then
			item.ClearedBadge.Visible = cleared
		end
		if item.Endless then
			item.Endless.Visible = cleared and m == Levels.CarolAct1Count
		end
	end
	local unlockedAct2 = if state.UnlockAll then (Levels.CarolAct2Start + Levels.CarolAct2Count - 1) else (state.UnlockedCarolAct2 or (Levels.CarolAct2Start - 1))
	for m, item in CAM.CarolAct2Cards do
		local unlocked = item.StageIndex <= unlockedAct2
		local cleared = state.Cleared and state.Cleared[item.StageIndex] == true
		if item.StageIndex == state.StageIndex then
			item.Button.BackgroundColor3 = Color3.fromRGB(255, 236, 214)
			item.Status.Text = "Play"
			item.Status.TextColor3 = P.Crimson
		elseif cleared then
			item.Button.BackgroundColor3 = Color3.fromRGB(232, 248, 234)
			item.Status.Text = "Play"
			item.Status.TextColor3 = Color3.fromRGB(46, 122, 62)
		elseif unlocked then
			item.Button.BackgroundColor3 = Color3.fromRGB(252, 247, 236)
			item.Status.Text = "Play"
			item.Status.TextColor3 = P.Wood
		else
			item.Button.BackgroundColor3 = Color3.fromRGB(224, 218, 208)
			item.Status.Text = "Locked"
			item.Status.TextColor3 = Color3.fromRGB(112, 104, 96)
		end
		item.Button.AutoButtonColor = unlocked
		if item.ClearedBadge then
			item.ClearedBadge.Visible = cleared
		end
		if item.Endless then
			item.Endless.Visible = cleared and m == Levels.CarolAct2Count
		end
	end
	if AUD.RefreshStageSplashLooks then
		AUD.RefreshStageSplashLooks()
	end
	if AUD.RefreshStageRewards then
		AUD.RefreshStageRewards()
	end
end

function AUD.ApplyBackgroundTheme(themeId: string?)
	local theme = AUD.Cosmetics.Get("background", themeId or AUD.BackgroundTheme or "sanders_crimson") or AUD.Cosmetics.Get("background", "sanders_crimson")
	local diorama = AUD.Diorama
	if not theme or not diorama then
		return
	end
	AUD.BackgroundTheme = theme.Id
	for _, d in diorama:GetDescendants() do
		if d:IsA("BasePart") then
			if d.Name == "CurtainFold" or d.Name == "Valance" or d.Name == "SideDrape" then
				d.Color = AUD.Cosmetics.Color(if d.Name == "CurtainFold" and d:GetAttribute("CurtainAlt") == true then theme.CurtainAlt else theme.Curtain)
			elseif d.Name == "DioramaBackWall" then
				d.Color = AUD.Cosmetics.Color(theme.Backdrop)
			elseif d.Name == "DioramaFloor" then
				d.Color = AUD.Cosmetics.Color(theme.Floor)
			elseif d.Name == "ValanceTrim" or d.Name == "RiserTrim" or d.Name == "GoldColumn" or d.Name == "NoteStem" or d.Name == "NoteHead" then
				d.Color = AUD.Cosmetics.Color(theme.Accent)
			elseif d.Name == "SpotBeam" then
				d.Color = AUD.Cosmetics.Color(theme.Beam)
				d.Transparency = theme.BeamTransparency or 0.88
			elseif d.Name == "SpotLamp" then
				d.Color = AUD.Cosmetics.Color(theme.Light)
			elseif d:GetAttribute("HubAccent") == true then
				local accent = AUD.Cosmetics.Color(theme.Accent)
				d.Color = accent
				d:SetAttribute("HubAccentColor", accent)
			end
		elseif d:IsA("SpotLight") then
			d.Color = AUD.Cosmetics.Color(theme.Light)
		end
	end
end

function AUD.ApplyEquippedCosmetics(s: any)
	if not s then
		return
	end
	local equipped = s.EquippedCosmetics
	if equipped then
		if typeof(equipped.Sfx) == "string" then
			AUD.SfxTheme = equipped.Sfx
		end
		if typeof(equipped.Background) == "string" and equipped.Background ~= AUD.BackgroundTheme then
			AUD.ApplyBackgroundTheme(equipped.Background)
		elseif AUD.Diorama and not AUD.BackgroundApplied then
			AUD.ApplyBackgroundTheme(equipped.Background or AUD.BackgroundTheme)
			AUD.BackgroundApplied = true
		end
	end
end

function refresh()
	AUD.ApplyEquippedCosmetics(state)
	if AUD.RefreshHomeHub then
		AUD.RefreshHomeHub()
	end
	if not state then
		return
	end
	CAM.StageIndex = state.StageIndex or 1
	handleTutorialEvents()
	livesLabel.Text = "Lives " .. tostring(state.Lives)
	goldLabel.Text = "Gold " .. tostring(state.Gold)
	waveLabel.Text = "Wave " .. tostring(state.Wave) .. "/" .. tostring(state.TotalWaves)
	if AUD.EndlessBadge then
		if state.Endless == true then
			local er = state.EndlessRound or 0
			waveLabel.Text = "ENDLESS R" .. tostring(er)
			AUD.EndlessBadge.Text = string.format("HP %.2fx | SPD %.2fx", state.EndlessHpMult or 1, state.EndlessSpeedMult or 1)
			AUD.EndlessBadge.Visible = true
		else
			AUD.EndlessBadge.Visible = false
		end
	end
	local stNow = currentStage()
	if stNow and (stNow.Campaign == "carol_act1" or stNow.Campaign == "carol_act2") then
		local tierObj = Config.MapTier(stNow.MapTier)
		local tierName = if tierObj then tierObj.Name else "Easy"
		local actTag = if stNow.Campaign == "carol_act2" then "Act II" else "Act I"
		stageLabel.Text = actTag .. " M" .. tostring(stNow.MovementNumber or 1) .. ". " .. tostring(state.StageName) .. "  [" .. tierName .. " / " .. Config.Difficulty(activeDifficulty()).Name .. "]"
	else
		stageLabel.Text = tostring(state.StageIndex) .. ". " .. tostring(state.StageName) .. "  [" .. Config.Difficulty(activeDifficulty()).Name .. "]"
	end
	local currentLevel = Levels.Stages[state.StageIndex]
	if AUD.Key ~= currentLevel.MusicTrack and AUD.Key ~= currentLevel.Id then
		switchStageMusic(currentLevel.Id, currentLevel.MusicTrack)
	else
		playStageMusic(currentLevel.Id, currentLevel.MusicTrack)
	end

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
				shopCost[slot].Text = "$" .. singerCost(def)
				shopCost[slot].TextColor3 = P.GoldLight
				card.BackgroundTransparency = if state.Gold < singerCost(def) then 0.45 else 0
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
		local perHit = selected.Damage * (selected.DamageMult or 1) * (selected.RankMult or 1)
		panelStats.Text = "DMG " .. tostring(math.floor(perHit * 10 + 0.5) / 10) .. "  \u{2022}  RNG " .. rangeText .. buff
			.. "\nTotal DMG: " .. AUD.FX.FormatNumber(selected.DamageDealt or 0)
		AUD.FX.SelectedId = selected.Id

		local rarityId = selected.Rarity or (Gacha.RarityOf(selected.Voice) or { Id = "ensemble" }).Id
		refreshPath(leftUi, leftCard, def, "left", selected.Left, selected.Right, state.Gold, rarityId, selected.UpgradeDiscount)
		refreshPath(rightUi, rightCard, def, "right", selected.Right, selected.Left, state.Gold, rarityId, selected.UpgradeDiscount)
		local passive = (Config.Passives :: any)[selected.Voice]
		local buffLines = {}
		for _, activeBuff in selected.AppliedBuffs or {} do
			local source = Config.Singers[activeBuff.SourceVoice]
			local sourceName = if source then source.Name else tostring(activeBuff.SourceVoice or "Troop")
			local amount = tonumber(activeBuff.Amount) or 0
			if activeBuff.Type == "damage" then
				table.insert(buffLines, string.format("%s: +%d%% damage", sourceName, math.floor(amount * 100 + 0.5)))
			elseif activeBuff.Type == "speed" then
				table.insert(buffLines, string.format("%s: +%d%% attack speed", sourceName, math.floor(amount * 100 + 0.5)))
			elseif activeBuff.Type == "gold" then
				table.insert(buffLines, string.format("%s: +%d gold per defeat", sourceName, math.floor(amount + 0.5)))
			end
		end
		if passive then
			DF.HUD2.PassiveLabel.Text = passive.Name .. ": " .. passive.Text
			if #buffLines > 0 then
				DF.HUD2.PassiveLabel.Text ..= "\nBuffed by " .. table.concat(buffLines, " | ")
			end
			DF.HUD2.PassiveLabel.Visible = true
		elseif selected.RevealGhost == true then
			DF.HUD2.PassiveLabel.Text = if selected.Silenced then "Ghost Reveal: paused while silenced" else "Ghost Reveal: reveals Ghost notes in range"
			if #buffLines > 0 then
				DF.HUD2.PassiveLabel.Text ..= "\nBuffed by " .. table.concat(buffLines, " | ")
			end
			DF.HUD2.PassiveLabel.Visible = true
		elseif #buffLines > 0 then
			DF.HUD2.PassiveLabel.Text = "Buffed by " .. table.concat(buffLines, " | ")
			DF.HUD2.PassiveLabel.Visible = true
		else
			DF.HUD2.PassiveLabel.Visible = false
		end

		for mode, b in targetButtons do
			local on = selected.Targeting == mode
			b.BackgroundColor3 = if on then P.GrassDeep else CARD_BROWN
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
		AUD.FX.SelectedId = nil
	end

	local boss = state.Boss
	DF.HUD2.BossBar.Visible = boss ~= nil
	if boss then
		DF.HUD2.BossTitle.Text = tostring(boss.Name) .. "  " .. tostring(boss.Hp) .. " / " .. tostring(boss.MaxHp)
		local frac = math.clamp(boss.Hp / math.max(1, boss.MaxHp), 0, 1)
		DF.HUD2.BossFill.Size = UDim2.fromScale(frac, 1)
	end

	local abilities = state.Abilities or {}
	DF.HUD2.AbilityBar.Visible = #abilities > 0
	for i, slot in DF.HUD2.AbilityButtons do
		local ab = abilities[i]
		slot.Button.Visible = ab ~= nil
		if ab then
			slot.Id = ab.Id
			slot.Name.Text = ab.Name
			slot.Description.Text = if typeof(ab.Summary) == "string" then ab.Summary else ""
			slot.Description.Visible = detailsShown()
			slot.Edge.Color = ab.Color or P.GoldMuted
			if ab.Ready then
				slot.Cooldown.Text = "Ready"
				slot.Button.BackgroundTransparency = 0
			else
				slot.Cooldown.Text = tostring(math.ceil(ab.Cooldown)) .. "s"
				slot.Button.BackgroundTransparency = 0.45
			end
		else
			slot.Id = ""
		end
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
			local earnedTix = state.ClearTicketReward or state.WaveClearTickets or 0
			local kind = state.ClearTicketKind
			local gift = state.TutorialGiftTickets or 0
			local tixNote = ""
			if kind == "tutorial_first" then
				if state.StageIndex ~= Levels.PlaytestCount then
					tixNote = " Tutorial stage cleared! Finish Stage 5 to claim your +450 Audition Tickets gift."
				end
			elseif kind == "repeat_clear" then
				tixNote = " Repeat Clear (50%): +" .. tostring(earnedTix) .. " Audition Tickets"
			elseif kind == "first_clear" then
				tixNote = " First Clear Reward: +" .. tostring(earnedTix) .. " Audition Tickets"
			elseif earnedTix > 0 then
				tixNote = " +" .. tostring(earnedTix) .. " Tickets earned!"
			end
			endBody.Text = state.StageName .. " cleared on " .. Config.Difficulty(activeDifficulty()).Name .. "! Lives left: " .. tostring(state.Lives) .. "." .. tixNote
			if state.StageIndex == Levels.PlaytestCount and kind ~= "repeat_clear" then
				endBody.Text = "All five playtest stages cleared! The concert hall is yours." .. (if state.AndyUnlocked then " Choir Andy is in your shop." else "")
				if kind == "first_clear" and earnedTix > 0 then
					endBody.Text ..= tixNote
				end
			elseif state.StageIndex == state.StageCount then
				endBody.Text = "A Christmas Carol Act II Finale cleared! God bless us, every one!" .. tixNote
			end
			if state.Phase == "won" and gift > 0 then
				endBody.Text ..= " Tutorial Complete! Gift: +" .. tostring(if gift > 0 then gift else 450) .. " Audition Tickets. Head to Auditions to roll the gacha!"
			end
			retryButton.Text = "Replay"
			nextStageButton.Visible = hasNext
			local showEndless = state.EndlessEligible == true and state.Endless ~= true
			AUD.EndlessButton.Visible = showEndless
			endCard.Size = if showEndless then UDim2.fromOffset(440, 300) else UDim2.fromOffset(440, 250)
		else
			if state.Endless == true then
				local er = state.EndlessRound or 0
				local reached = (state.StoryWaves or state.TotalWaves or 0) + er
				endTitle.Text = "Endless Run"
				endBody.Text = "Endless Run Complete! Reached Round " .. tostring(reached) .. " (Endless +" .. tostring(er) .. ") on " .. state.StageName .. ". Your story-clear Audition Tickets are safe."
			else
				endTitle.Text = "Defeat"
				endBody.Text = "Too many notes got through on " .. state.StageName .. " (" .. Config.Difficulty(activeDifficulty()).Name .. "). Try a different choir."
			end
			retryButton.Text = "Retry"
			nextStageButton.Visible = false
			AUD.EndlessButton.Visible = false
			endCard.Size = UDim2.fromOffset(440, 250)
		end
	end

	refreshStages()
	refreshCoach()
	refreshAuditions()
	refreshWaveBanner()
	if state.ToastSeq ~= lastToastSeq then
		lastToastSeq = state.ToastSeq
		showToast(state.Toast)
	end
	if front.Update then
		front.Update(0)
	end
end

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

-- Auditions button is hidden during active gameplay (Auditions tickets stay on Home only).
local auditionsButton = topButton("Auditions", 350, 150, "Auditions")
auditionsButton.Visible = false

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
do
	local sc = Instance.new("UIScale")
	sc.Name = "WaveBannerScale"
	sc.Parent = waveBanner
	AUD.HudScales.WaveBanner = sc
end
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
AUD.AddModalBlocker(auditionsOverlay, 18)
local auditionsCard = frame({
	Name = "AuditionsCard",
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
AUD.ModalTitle = label({
	Name = "AuditionsTitle",
	Position = UDim2.fromOffset(20, 10),
	Size = UDim2.fromOffset(300, 40),
	Text = "Auditions",
	TextXAlignment = Enum.TextXAlignment.Left,
	Font = Enum.Font.GothamBold,
	TextSize = 34,
	TextColor3 = P.Crimson,
	ZIndex = 20,
}, auditionsCard)
local ticketLabel = label({
	AnchorPoint = Vector2.new(1, 0),
	Position = UDim2.new(1, -70, 0, 14),
	Size = UDim2.fromOffset(220, 32),
	Text = "Tickets 0",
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

-- Auditions and Roster are separate screens opened from their own Home cards.
-- The old sub-tab bar is gone, so each screen starts just under the header.
local auditionsTab = frame({
	Position = UDim2.fromOffset(20, 58),
	Size = UDim2.new(1, -40, 1, -74),
	BackgroundTransparency = 1,
	ZIndex = 20,
}, auditionsCard)
local rosterTab = frame({
	Position = UDim2.fromOffset(20, 58),
	Size = UDim2.new(1, -40, 1, -74),
	BackgroundTransparency = 1,
	Visible = false,
	ZIndex = 20,
}, auditionsCard)

-- Banner panel with published odds and pity.
local bannerPanel = frame({
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.new(0.5, 0, 0, 0),
	Size = UDim2.fromOffset(480, 400),
	BackgroundColor3 = Color3.fromRGB(122, 18, 38),
	ZIndex = 20,
}, auditionsTab)
corner(bannerPanel, 12)
stroke(bannerPanel, P.GoldMuted, 2)
label({
	Position = UDim2.fromOffset(0, 14),
	Size = UDim2.new(1, 0, 0, 36),
	Text = "Concert Hall Auditions",
	Font = Enum.Font.GothamBold,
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
	Text = "Duplicates raise chorister levels (+5% damage per level, up to Lv 5). Maxed duplicates refund 35 Tickets.",
	TextWrapped = true,
	TextXAlignment = Enum.TextXAlignment.Left,
	TextYAlignment = Enum.TextYAlignment.Top,
	Font = Enum.Font.Gotham,
	TextSize = 13,
	TextColor3 = P.CreamSoft,
	ZIndex = 21,
}, bannerPanel)
local pull1 = button({
	Position = UDim2.fromOffset(40, 322),
	Size = UDim2.fromOffset(185, 60),
	BackgroundColor3 = P.GoldMuted,
	Text = "Pull 1x (100)",
	TextColor3 = P.Ink,
	TextSize = 17,
	ZIndex = 21,
}, bannerPanel)
corner(pull1, 10)
local pull5 = button({
	Position = UDim2.fromOffset(255, 322),
	Size = UDim2.fromOffset(185, 60),
	BackgroundColor3 = P.GoldLight,
	Text = "Pull 5x (450)",
	TextColor3 = P.Ink,
	TextSize = 17,
	ZIndex = 21,
}, bannerPanel)
corner(pull5, 10)

local function splashIdFor(id: string): string
	local look = (Config.APPEARANCE :: any)[id]
	local image = if look then look.SplashImageId else nil
	return if typeof(image) == "string" then image else ""
end

local function rarityColor(id: string): Color3
	local r = Gacha.RarityOf(id)
	return if r then r.Color else P.PanelEdge
end

local U: { [string]: any } = {}
local function startUnboxing(results: { any })
	U.startUnboxing(results)
end
local function closeUnboxing()
	U.closeUnboxing()
end
-- Unboxing stage. Pull results open a full-screen blind-box stage instead of
-- crowding the Auditions lobby: mystery box drop and wobble, lid pop with a
-- sparkle burst, then a U.hero spotlight reveal. 5x pulls open one box at a time
-- and finish on a 5-card U.summary.
U.unboxOverlay = frame({
	Name = "UnboxOverlay",
	Size = UDim2.fromScale(1, 1),
	BackgroundColor3 = Color3.fromRGB(8, 4, 6),
	BackgroundTransparency = 0.18,
	Visible = false,
	Active = true,
	ZIndex = 40,
}, gui)
AUD.UnboxOverlay = U.unboxOverlay
AUD.AddModalBlocker(U.unboxOverlay, 40)
U.unboxScale = Instance.new("UIScale")
U.unboxScale.Parent = U.unboxOverlay
U.layoutUnbox = function()
	if camera then
		local vp = camera.ViewportSize
		local area = AUD.ModalArea
		if area then
			U.unboxOverlay.Position = UDim2.fromOffset(area.X - area.W / 2, area.Y - area.H / 2)
			U.unboxOverlay.Size = UDim2.fromOffset(area.W, area.H)
			U.unboxScale.Scale = math.min(1, (area.W - 16) / 900, (area.H - 16) / 560)
		else
			U.unboxOverlay.Position = UDim2.fromScale(0, 0)
			U.unboxOverlay.Size = UDim2.fromScale(1, 1)
			U.unboxScale.Scale = math.min(1, vp.X / 900, vp.Y / 560)
		end
	end
end
U.layoutUnbox()
if camera then
	camera:GetPropertyChangedSignal("ViewportSize"):Connect(U.layoutUnbox)
end

U.unboxSkip = button({
	Name = "UnboxSkip",
	AnchorPoint = Vector2.new(1, 0),
	Position = UDim2.new(1, -20, 0, 18),
	Size = UDim2.fromOffset(150, 38),
	BackgroundColor3 = Color3.fromRGB(58, 40, 28),
	Text = "Skip",
	TextSize = 16,
	ZIndex = 46,
}, U.unboxOverlay)
corner(U.unboxSkip, 10)
stroke(U.unboxSkip, P.GoldMuted, 1)

U.unboxCounter = label({
	Name = "UnboxCounter",
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.new(0.5, 0, 0, 20),
	Size = UDim2.fromOffset(120, 34),
	Text = "",
	Font = Enum.Font.GothamBold,
	TextSize = 26,
	TextColor3 = P.GoldLight,
	Visible = false,
	ZIndex = 45,
}, U.unboxOverlay)

-- Mystery box: aura, velvet body, lid, ribbon and gold clasp.
U.boxHolder = Instance.new("TextButton")
U.boxHolder.Name = "MysteryBox"
U.boxHolder.Text = ""
U.boxHolder.AutoButtonColor = false
U.boxHolder.BackgroundTransparency = 1
U.boxHolder.AnchorPoint = Vector2.new(0.5, 0.5)
U.boxHolder.Position = UDim2.fromScale(0.5, 0.5)
U.boxHolder.Size = UDim2.fromOffset(240, 250)
U.boxHolder.ZIndex = 42
U.boxHolder.Parent = U.unboxOverlay

U.boxAura = frame({
	Name = "BoxAura",
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.52),
	Size = UDim2.fromOffset(330, 330),
	BackgroundColor3 = P.GoldMuted,
	BackgroundTransparency = 0.55,
	ZIndex = 41,
}, U.boxHolder)
corner(U.boxAura, 165)

U.boxBody = frame({
	Name = "BoxBody",
	AnchorPoint = Vector2.new(0.5, 1),
	Position = UDim2.new(0.5, 0, 1, -10),
	Size = UDim2.fromOffset(200, 150),
	BackgroundColor3 = Color3.fromRGB(122, 18, 38),
	ZIndex = 42,
}, U.boxHolder)
corner(U.boxBody, 12)
stroke(U.boxBody, P.GoldMuted, 3)
U.boxRibbonV = frame({
	Name = "BoxRibbon",
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.fromScale(0.5, 0),
	Size = UDim2.new(0, 26, 1, 0),
	BackgroundColor3 = P.GoldLight,
	ZIndex = 43,
}, U.boxBody)

U.boxLid = frame({
	Name = "BoxLid",
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.new(0.5, 0, 0, 36),
	Size = UDim2.fromOffset(224, 56),
	BackgroundColor3 = Color3.fromRGB(150, 24, 46),
	ZIndex = 44,
}, U.boxHolder)
corner(U.boxLid, 10)
stroke(U.boxLid, P.GoldMuted, 3)
U.lidRibbon = frame({
	Name = "LidRibbon",
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.fromScale(0.5, 0),
	Size = UDim2.new(0, 26, 1, 0),
	BackgroundColor3 = P.GoldLight,
	ZIndex = 45,
}, U.boxLid)
U.boxClasp = frame({
	Name = "BoxClasp",
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.new(0.5, 0, 1, 0),
	Size = UDim2.fromOffset(40, 40),
	BackgroundColor3 = P.GoldMuted,
	Rotation = 45,
	ZIndex = 45,
}, U.boxLid)
corner(U.boxClasp, 6)
stroke(U.boxClasp, P.GoldLight, 2)
label({
	Name = "ClaspNote",
	Size = UDim2.fromScale(1, 1),
	Text = "P",
	Font = Enum.Font.GothamBold,
	TextSize = 22,
	TextColor3 = Color3.fromRGB(90, 20, 30),
	Rotation = -45,
	ZIndex = 46,
}, U.boxClasp)

U.boxHint = label({
	Name = "BoxHint",
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.new(0.5, 0, 0.5, 140),
	Size = UDim2.fromOffset(360, 28),
	Text = "Tap the box to open it",
	Font = Enum.Font.Gotham,
	TextSize = 16,
	TextColor3 = P.CreamSoft,
	ZIndex = 45,
}, U.unboxOverlay)

U.burstRing = frame({
	Name = "BurstRing",
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.46),
	Size = UDim2.fromOffset(40, 40),
	BackgroundTransparency = 1,
	Visible = false,
	ZIndex = 43,
}, U.unboxOverlay)
corner(U.burstRing, 400)
U.burstStroke = stroke(U.burstRing, P.GoldLight, 6)

U.sparkleLayer = frame({
	Name = "SparkleLayer",
	Size = UDim2.fromScale(1, 1),
	BackgroundTransparency = 1,
	ZIndex = 44,
}, U.unboxOverlay)

-- Hero spotlight reveal.
U.hero = frame({
	Name = "HeroReveal",
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.47),
	Size = UDim2.fromOffset(300, 400),
	BackgroundColor3 = Color3.fromRGB(250, 242, 222),
	Visible = false,
	ZIndex = 43,
}, U.unboxOverlay)
corner(U.hero, 14)
U.heroEdge = stroke(U.hero, P.GoldMuted, 4)
U.heroScale = Instance.new("UIScale")
U.heroScale.Parent = U.hero
U.heroRibbon = label({
	Name = "HeroRibbon",
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.new(0.5, 0, 0, 10),
	Size = UDim2.fromOffset(200, 30),
	BackgroundTransparency = 0,
	BackgroundColor3 = Color3.fromRGB(58, 40, 28),
	Text = "",
	TextSize = 16,
	TextColor3 = P.GoldLight,
	ZIndex = 44,
}, U.hero)
corner(U.heroRibbon, 8)
U.heroPortrait = frame({
	Name = "HeroPortrait",
	Position = UDim2.fromOffset(12, 50),
	Size = UDim2.new(1, -24, 0, 250),
	BackgroundColor3 = Color3.fromRGB(236, 226, 204),
	ClipsDescendants = true,
	ZIndex = 44,
}, U.hero)
corner(U.heroPortrait, 10)
U.makeArt = function(parent: Instance, z: number): (ImageLabel, ViewportFrame)
	local image = Instance.new("ImageLabel")
	image.Name = "SplashArt"
	image.Size = UDim2.fromScale(1, 1)
	image.BackgroundTransparency = 1
	image.ScaleType = Enum.ScaleType.Fit
	image.Visible = false
	image.ZIndex = z
	image.Parent = parent
	local view = Instance.new("ViewportFrame")
	view.Name = "Portrait3D"
	view.Size = UDim2.fromScale(1, 1)
	view.BackgroundTransparency = 1
	view.Ambient = Color3.fromRGB(190, 170, 145)
	view.LightColor = Color3.fromRGB(255, 226, 180)
	view.LightDirection = Vector3.new(-0.6, -1, -0.8)
	view.ZIndex = z
	view.Parent = parent
	return image, view
end
U.heroImage, heroView = U.makeArt(U.heroPortrait, 45)
U.heroName = label({
	Name = "HeroName",
	Position = UDim2.fromOffset(8, 304),
	Size = UDim2.new(1, -16, 0, 44),
	Text = "",
	TextWrapped = true,
	TextScaled = true,
	Font = Enum.Font.GothamBold,
	TextColor3 = P.Ink,
	ZIndex = 44,
}, U.hero)
U.heroNameLimit = Instance.new("UITextSizeConstraint")
U.heroNameLimit.MaxTextSize = 32
U.heroNameLimit.MinTextSize = 16
U.heroNameLimit.Parent = U.heroName
U.heroTag = label({
	Name = "HeroTag",
	AnchorPoint = Vector2.new(0.5, 1),
	Position = UDim2.new(0.5, 0, 1, -12),
	Size = UDim2.fromOffset(170, 30),
	BackgroundTransparency = 0.05,
	BackgroundColor3 = Color3.fromRGB(58, 40, 28),
	Text = "",
	TextSize = 16,
	TextColor3 = P.GoldLight,
	ZIndex = 44,
}, U.hero)
corner(U.heroTag, 15)

-- 5-card U.summary row.
U.summary = frame({
	Name = "UnboxSummary",
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.46),
	Size = UDim2.fromOffset(860, 380),
	BackgroundTransparency = 1,
	Visible = false,
	ZIndex = 43,
}, U.unboxOverlay)
U.summaryCards = {}
for i = 1, 5 do
	local card = frame({
		Name = "SummaryCard" .. i,
		Position = UDim2.fromOffset((i - 1) * 174, 0),
		Size = UDim2.fromOffset(164, 380),
		BackgroundColor3 = Color3.fromRGB(250, 242, 222),
		ZIndex = 43,
	}, U.summary)
	corner(card, 12)
	local edge = stroke(card, P.GoldMuted, 3)
	local badge = label({ Position = UDim2.fromOffset(4, 8), Size = UDim2.new(1, -8, 0, 22), Text = "", TextSize = 14, TextColor3 = P.Ink, ZIndex = 44 }, card)
	local portrait = frame({ Position = UDim2.fromOffset(8, 36), Size = UDim2.new(1, -16, 0, 230), BackgroundColor3 = Color3.fromRGB(236, 226, 204), ClipsDescendants = true, ZIndex = 44 }, card)
	corner(portrait, 8)
	local image, view = U.makeArt(portrait, 45)
	local nm = label({ Position = UDim2.fromOffset(4, 270), Size = UDim2.new(1, -8, 0, 56), Text = "", TextWrapped = true, TextScaled = true, Font = Enum.Font.GothamBold, TextColor3 = P.Ink, ZIndex = 44 }, card)
	local lim = Instance.new("UITextSizeConstraint")
	lim.MaxTextSize = 22
	lim.MinTextSize = 12
	lim.Parent = nm
	local tag = label({ AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -12), Size = UDim2.new(1, -20, 0, 28), BackgroundTransparency = 0.05, BackgroundColor3 = Color3.fromRGB(58, 40, 28), Text = "", TextSize = 14, TextColor3 = P.GoldLight, ZIndex = 44 }, card)
	corner(tag, 14)
	U.summaryCards[i] = { Card = card, Edge = edge, Badge = badge, Image = image, View = view, Name = nm, Tag = tag }
end

U.unboxDone = button({
	Name = "UnboxDone",
	AnchorPoint = Vector2.new(1, 1),
	Position = UDim2.new(0.5, -10, 1, -22),
	Size = UDim2.fromOffset(180, 48),
	BackgroundColor3 = Color3.fromRGB(58, 40, 28),
	Text = "Done",
	TextSize = 18,
	Visible = false,
	ZIndex = 46,
}, U.unboxOverlay)
corner(U.unboxDone, 10)
stroke(U.unboxDone, P.GoldMuted, 1)
U.unboxAgain = button({
	Name = "UnboxAgain",
	AnchorPoint = Vector2.new(0, 1),
	Position = UDim2.new(0.5, 10, 1, -22),
	Size = UDim2.fromOffset(200, 48),
	BackgroundColor3 = P.GoldLight,
	Text = "Pull 1x Again",
	TextColor3 = P.Ink,
	TextSize = 18,
	Visible = false,
	ZIndex = 46,
}, U.unboxOverlay)
corner(U.unboxAgain, 10)
U.unboxNext = button({
	Name = "UnboxNext",
	AnchorPoint = Vector2.new(0.5, 1),
	Position = UDim2.new(0.5, 0, 1, -22),
	Size = UDim2.fromOffset(200, 48),
	BackgroundColor3 = P.GoldLight,
	Text = "Next Box",
	TextColor3 = P.Ink,
	TextSize = 18,
	Visible = false,
	ZIndex = 46,
}, U.unboxOverlay)
corner(U.unboxNext, 10)

-- Unboxing state and cleanup.
U.unboxResults = {}
U.unboxIndex = 1
U.unboxPhase = "idle" -- idle, box, reveal, U.summary
U.unboxToken = 0
U.unboxTweens = {}
U.unboxHeroRig = nil
U.unboxHeroYaw = math.rad(18)
U.unboxClock = 0

U.trackTween = function(t: Tween): Tween
	table.insert(U.unboxTweens, t)
	t:Play()
	return t
end

U.clearView = function(view: ViewportFrame)
	for _, child in view:GetChildren() do
		if child:IsA("WorldModel") or child:IsA("Camera") then
			child:Destroy()
		end
	end
	view.CurrentCamera = nil
end

U.clearUnboxEffects = function()
	U.unboxToken += 1
	for _, t in U.unboxTweens do
		t:Cancel()
	end
	table.clear(U.unboxTweens)
	for _, child in U.sparkleLayer:GetChildren() do
		child:Destroy()
	end
	U.burstRing.Visible = false
end

U.clearUnboxPortraits = function()
	U.clearView(heroView)
	U.unboxHeroRig = nil
	for _, sc in U.summaryCards do
		U.clearView(sc.View)
	end
end

U.closeUnboxing = function()
	U.clearUnboxEffects()
	U.clearUnboxPortraits()
	U.unboxPhase = "idle"
	U.unboxOverlay.Visible = false
end

-- Builds a static-camera 3D portrait; returns the rig so the U.hero can sway.
U.buildStagePortrait = function(view: ViewportFrame, id: string, tint: Color3, aspect: number): any
	U.clearView(view)
	local worldModel = Instance.new("WorldModel")
	worldModel.Name = "PortraitWorld"
	worldModel.Parent = view
	local cam = Instance.new("Camera")
	cam.FieldOfView = 30
	cam.Parent = view
	view.CurrentCamera = cam
	local rig = SingerModels.Create(id)
	local model: Model = rig.Model
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			d.Anchored = true
		end
	end
	model.Parent = worldModel
	SingerModels.PlaceAt(rig, Vector3.zero, U.unboxHeroYaw)
	local cf, size = model:GetBoundingBox()
	local center = cf.Position
	local vHalf = math.rad(cam.FieldOfView / 2)
	local hHalf = math.atan(math.tan(vHalf) * aspect)
	local dist = math.max((size.Y / 2) / math.tan(vHalf), (math.max(size.X, size.Z) / 2) / math.tan(hHalf)) * 1.1 + 0.4
	cam.CFrame = CFrame.lookAt(center + Vector3.new(0, size.Y * 0.04, -dist), center)
	local backdrop = Instance.new("Part")
	backdrop.Name = "PortraitBackdrop"
	backdrop.Anchored = true
	backdrop.CanCollide = false
	backdrop.Size = Vector3.new(size.X * 4 + 20, size.Y * 4 + 20, 0.2)
	backdrop.Color = tint:Lerp(Color3.fromRGB(250, 242, 222), 0.7)
	backdrop.Material = Enum.Material.SmoothPlastic
	backdrop.CFrame = CFrame.new(center + Vector3.new(0, 0, size.Z / 2 + 1.5))
	backdrop.Parent = worldModel
	return rig
end

U.resultTag = function(res: any): string
	if res.New then
		return "NEW!"
	elseif res.Refund and res.Refund > 0 then
		return "+" .. tostring(res.Refund) .. " Tickets"
	end
	return "Lv " .. tostring(res.Rank or 1)
end

U.showSummary = function()
	U.clearUnboxEffects()
	U.clearView(heroView)
	U.unboxHeroRig = nil
	U.unboxPhase = "U.summary"
	U.boxHolder.Visible = false
	U.boxHint.Visible = false
	U.hero.Visible = false
	U.unboxNext.Visible = false
	U.unboxCounter.Visible = false
	U.unboxSkip.Visible = false
	U.summary.Visible = true
	for i, sc in U.summaryCards do
		local res = U.unboxResults[i]
		sc.Card.Visible = res ~= nil
		if res then
			local rarity = Gacha.RarityOf(res.Id)
			local def = Config.Singers[res.Id]
			local color = rarityColor(res.Id)
			sc.Edge.Color = color
			sc.Badge.Text = if rarity then rarity.Name else ""
			sc.Badge.TextColor3 = color
			sc.Name.Text = if def then def.Name else res.Id
			sc.Tag.Text = U.resultTag(res)
			local splash = splashIdFor(res.Id)
			if splash ~= "" then
				sc.Image.Image = splash
				sc.Image.Visible = true
				sc.View.Visible = false
				U.clearView(sc.View)
			else
				sc.Image.Visible = false
				sc.View.Visible = true
				U.buildStagePortrait(sc.View, res.Id, color, 148 / 230)
			end
		end
	end
	U.unboxDone.Visible = true
	U.unboxAgain.Text = "Pull 5x Again"
	U.unboxAgain.Visible = true
end

U.showHero = function()
	local res = U.unboxResults[U.unboxIndex]
	if not res then
		return
	end
	U.unboxPhase = "reveal"
	U.boxHolder.Visible = false
	U.boxHint.Visible = false
	local rarity = Gacha.RarityOf(res.Id)
	local def = Config.Singers[res.Id]
	local color = rarityColor(res.Id)
	U.heroEdge.Color = color
	U.heroRibbon.Text = if rarity then rarity.Name .. "  " .. rarity.Label else ""
	U.heroRibbon.BackgroundColor3 = color:Lerp(Color3.fromRGB(30, 18, 14), 0.45)
	U.heroName.Text = if def then def.Name else res.Id
	U.heroTag.Text = U.resultTag(res)
	local splash = splashIdFor(res.Id)
	U.unboxHeroRig = nil
	if splash ~= "" then
		U.heroImage.Image = splash
		U.heroImage.Visible = true
		heroView.Visible = false
		U.clearView(heroView)
	else
		U.heroImage.Visible = false
		heroView.Visible = true
		U.unboxHeroRig = U.buildStagePortrait(heroView, res.Id, color, 276 / 250)
	end
	U.hero.Visible = true
	U.heroScale.Scale = 0.4
	U.trackTween(TweenService:Create(U.heroScale, TweenInfo.new(0.45, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }))
	local multi = #U.unboxResults > 1
	if multi then
		U.unboxNext.Text = if U.unboxIndex < #U.unboxResults then "Next Box" else "See Summary"
		U.unboxNext.Visible = true
		U.unboxSkip.Visible = true
	else
		U.unboxDone.Visible = true
		U.unboxAgain.Text = "Pull 1x Again"
		U.unboxAgain.Visible = true
		U.unboxSkip.Visible = false
	end
end

U.sparkleBurst = function(color: Color3)
	U.burstRing.Visible = true
	U.burstRing.Size = UDim2.fromOffset(40, 40)
	U.burstStroke.Color = color
	U.burstStroke.Transparency = 0
	U.trackTween(TweenService:Create(U.burstRing, TweenInfo.new(0.55, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = UDim2.fromOffset(460, 460) }))
	U.trackTween(TweenService:Create(U.burstStroke, TweenInfo.new(0.55), { Transparency = 1 }))
	local count = 16
	for i = 1, count do
		local p = frame({
			Name = "Sparkle",
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.46),
			Size = UDim2.fromOffset(if i % 3 == 0 then 16 else 10, if i % 3 == 0 then 16 else 10),
			BackgroundColor3 = if i % 2 == 0 then color else P.GoldLight,
			Rotation = 45,
			ZIndex = 44,
		}, U.sparkleLayer)
		local angle = (i / count) * math.pi * 2 + math.random() * 0.3
		local dist = 170 + math.random() * 90
		local goal = UDim2.new(0.5, math.cos(angle) * dist, 0.46, math.sin(angle) * dist + 40)
		local tw = U.trackTween(TweenService:Create(p, TweenInfo.new(0.7, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Position = goal, BackgroundTransparency = 1, Rotation = 225 }))
		tw.Completed:Connect(function()
			p:Destroy()
		end)
	end
end

U.popBox = function()
	if U.unboxPhase ~= "box" then
		return
	end
	U.unboxPhase = "popping"
	local res = U.unboxResults[U.unboxIndex]
	local color = rarityColor(res.Id)
	-- Stop the wobble, then launch the lid.
	for _, t in U.unboxTweens do
		t:Cancel()
	end
	table.clear(U.unboxTweens)
	U.boxHolder.Rotation = 0
	U.trackTween(TweenService:Create(U.boxLid, TweenInfo.new(0.4, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Position = UDim2.new(0.5, 30, 0, -160), Rotation = 25, BackgroundTransparency = 1 }))
	for _, d in U.boxLid:GetDescendants() do
		if d:IsA("GuiObject") then
			U.trackTween(TweenService:Create(d, TweenInfo.new(0.4), { BackgroundTransparency = 1 }))
			if d:IsA("TextLabel") then
				U.trackTween(TweenService:Create(d, TweenInfo.new(0.4), { TextTransparency = 1 }))
			end
		end
		if d:IsA("UIStroke") then
			U.trackTween(TweenService:Create(d, TweenInfo.new(0.4), { Transparency = 1 }))
		end
	end
	U.sparkleBurst(color)
	local token = U.unboxToken
	task.delay(0.38, function()
		if token ~= U.unboxToken or U.unboxPhase ~= "popping" then
			return
		end
		U.trackTween(TweenService:Create(U.boxAura, TweenInfo.new(0.3), { BackgroundTransparency = 1 }))
		U.showHero()
	end)
end

U.showBox = function()
	U.clearUnboxEffects()
	U.clearView(heroView)
	U.unboxHeroRig = nil
	local res = U.unboxResults[U.unboxIndex]
	if not res then
		return
	end
	U.unboxPhase = "box"
	local rarity = Gacha.RarityOf(res.Id)
	local color = rarityColor(res.Id)
	local high = rarity ~= nil and (rarity.Id == "principal" or rarity.Id == "maestro")
	U.hero.Visible = false
	U.summary.Visible = false
	U.unboxDone.Visible = false
	U.unboxAgain.Visible = false
	U.unboxNext.Visible = false
	U.unboxSkip.Visible = true
	U.unboxSkip.Text = if #U.unboxResults > 1 then "Skip to Summary" else "Skip"
	U.unboxCounter.Visible = #U.unboxResults > 1
	U.unboxCounter.Text = tostring(U.unboxIndex) .. " / " .. tostring(#U.unboxResults)
	U.boxHint.Visible = true

	U.boxLid.Position = UDim2.new(0.5, 0, 0, 36)
	U.boxLid.Rotation = 0
	for _, d in U.boxLid:GetDescendants() do
		if d:IsA("UIStroke") then
			d.Transparency = 0
		end
	end
	U.boxLid.BackgroundTransparency = 0
	for _, d in U.boxLid:GetDescendants() do
		if d:IsA("GuiObject") then
			d.BackgroundTransparency = if d:IsA("TextLabel") then 1 else 0
			if d:IsA("TextLabel") then
				d.TextTransparency = 0
			end
		end
	end
	U.boxAura.BackgroundColor3 = if high then P.GoldLight else color
	U.boxAura.BackgroundTransparency = if high then 0.35 else 0.6
	U.boxHolder.Visible = true
	U.boxHolder.Rotation = 0
	U.boxHolder.Position = UDim2.new(0.5, 0, -0.3, 0)
	U.trackTween(TweenService:Create(U.boxHolder, TweenInfo.new(0.5, Enum.EasingStyle.Bounce, Enum.EasingDirection.Out), { Position = UDim2.fromScale(0.5, 0.5) }))
	-- Expectant wobble and rarity pulse.
	U.trackTween(TweenService:Create(U.boxHolder, TweenInfo.new(0.12, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true, 0.5), { Rotation = 5 }))
	U.trackTween(TweenService:Create(U.boxAura, TweenInfo.new(0.45, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { Size = UDim2.fromOffset(if high then 380 else 350, if high then 380 else 350) }))

	local token = U.unboxToken
	task.delay(0.85 + 0.5, function()
		if token == U.unboxToken then
			U.popBox()
		end
	end)
end

U.startUnboxing = function(results: { any })
	if #results == 0 then
		return
	end
	U.clearUnboxPortraits()
	U.unboxResults = results
	U.unboxIndex = 1
	U.unboxOverlay.Visible = true
	U.showBox()
end

U.unboxAdvance = function()
	if not U.unboxOverlay.Visible then
		return
	end
	if U.unboxPhase == "box" then
		U.popBox()
	elseif U.unboxPhase == "reveal" and #U.unboxResults > 1 then
		if U.unboxIndex < #U.unboxResults then
			U.unboxIndex += 1
			U.showBox()
		else
			U.showSummary()
		end
	end
end

U.boxHolder.Activated:Connect(U.popBox)
U.unboxNext.Activated:Connect(U.unboxAdvance)
U.unboxSkip.Activated:Connect(function()
	-- Skip cancels the remaining shake, glow, lid and reveal waits and jumps to the final cards.
	U.clearUnboxEffects()
	if #U.unboxResults > 1 then
		U.showSummary()
	elseif U.unboxPhase == "box" or U.unboxPhase == "popping" then
		U.showHero()
		U.heroScale.Scale = 1
	end
end)
U.unboxDone.Activated:Connect(U.closeUnboxing)
U.unboxAgain.Activated:Connect(function()
	local count = if #U.unboxResults > 1 then 5 else 1
	local tickets = if state then state.Tickets or 0 else 0
	local cost = if count == 5 then Gacha.FivePullCost else Gacha.PullCost
	if tickets >= cost then
		remote("PullAudition"):FireServer(count)
	end
end)
UserInputService.InputBegan:Connect(function(input)
	if U.unboxOverlay.Visible and input.KeyCode == Enum.KeyCode.Space then
		U.unboxAdvance()
	end
end)

-- Roster & Loadout: a 4-column portrait card grid.
local rosterCards: { [string]: any } = {}
local selectedRosterSlot = 1
local rosterFilter = "all"
local rosterPortraitsBuilt = false

local rosterCount = label({
	Name = "RosterCount",
	Position = UDim2.fromOffset(0, 0),
	Size = UDim2.fromOffset(310, 30),
	Text = "0 / 40 Collected",
	TextXAlignment = Enum.TextXAlignment.Left,
	TextSize = 16,
	TextColor3 = P.Ink,
	ZIndex = 21,
}, rosterTab)

-- Rarity filters sit on the right so "Collected, showing" on the left is never covered.
AUD.RarityBar = Instance.new("Frame")
AUD.RarityBar.Name = "RarityFilters"
AUD.RarityBar.AnchorPoint = Vector2.new(1, 0)
AUD.RarityBar.Position = UDim2.new(1, 0, 0, 0)
AUD.RarityBar.Size = UDim2.fromOffset(456, 30)
AUD.RarityBar.BackgroundTransparency = 1
AUD.RarityBar.BorderSizePixel = 0
AUD.RarityBar.ZIndex = 21
AUD.RarityBar.Parent = rosterTab
AUD.RarityList = Instance.new("UIListLayout")
AUD.RarityList.FillDirection = Enum.FillDirection.Horizontal
AUD.RarityList.HorizontalAlignment = Enum.HorizontalAlignment.Right
AUD.RarityList.VerticalAlignment = Enum.VerticalAlignment.Center
AUD.RarityList.SortOrder = Enum.SortOrder.LayoutOrder
AUD.RarityList.Padding = UDim.new(0, 6)
AUD.RarityList.Parent = AUD.RarityBar

local rosterFilterButtons: { [string]: TextButton } = {}
for i, f in { { "all", "All" }, { "ensemble", "Ensemble" }, { "soloist", "Soloist" }, { "principal", "Principal" }, { "maestro", "Maestro" } } do
	local b = button({
		Name = "Filter" .. f[2],
		Size = UDim2.fromOffset(if f[1] == "all" then 64 else 86, 30),
		BackgroundColor3 = if f[1] == "all" then P.Crimson else P.Wood,
		Text = f[2],
		TextSize = 14,
		ZIndex = 21,
	}, AUD.RarityBar)
	b.LayoutOrder = i
	corner(b, 8)
	rosterFilterButtons[f[1]] = b
end

-- Second filter row: ownership, Encore Rank level, and sort. Stored in one table to save locals.
local RF: { [string]: any } = { Own = "all", Level = "any", Sort = "default", Owned = {}, Ranks = {} }
RF.OwnButtons = {}
RF.LevelButtons = {}
for i, f in { { "all", "All" }, { "owned", "Owned" }, { "unowned", "Unowned" } } do
	local b = button({
		Name = "OwnFilter" .. f[2],
		Position = UDim2.fromOffset((i - 1) * 70, 36),
		Size = UDim2.fromOffset(66, 28),
		BackgroundColor3 = if f[1] == "all" then P.Crimson else P.Wood,
		Text = f[2],
		TextSize = 12,
		ZIndex = 21,
	}, rosterTab)
	corner(b, 14)
	RF.OwnButtons[f[1]] = b
end
for i, f in { { "any", "Any Lv" }, { "0", "Lv 1" }, { "1", "Lv 2+" }, { "3", "Lv 3+" }, { "5", "Max (5)" } } do
	local b = button({
		Name = "LevelFilter" .. f[2],
		Position = UDim2.fromOffset(222 + (i - 1) * 66, 36),
		Size = UDim2.fromOffset(62, 28),
		BackgroundColor3 = if f[1] == "any" then P.Crimson else P.Wood,
		Text = f[2],
		TextSize = 12,
		ZIndex = 21,
	}, rosterTab)
	corner(b, 14)
	RF.LevelButtons[f[1]] = b
end
RF.SortButton = button({
	Name = "RosterSort",
	Position = UDim2.fromOffset(560, 36),
	Size = UDim2.fromOffset(150, 28),
	BackgroundColor3 = P.Wood,
	Text = "Sort: Default",
	TextSize = 12,
	ZIndex = 21,
}, rosterTab)
corner(RF.SortButton, 14)

local rosterScroll = Instance.new("ScrollingFrame")
rosterScroll.Name = "RosterScroll"
rosterScroll.Position = UDim2.fromOffset(0, 72)
rosterScroll.Size = UDim2.new(1, 0, 1, -72)
rosterScroll.BackgroundTransparency = 1
rosterScroll.BorderSizePixel = 0
rosterScroll.ScrollBarThickness = 6
rosterScroll.ScrollingDirection = Enum.ScrollingDirection.Y
rosterScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
rosterScroll.CanvasSize = UDim2.new()
rosterScroll.ZIndex = 20
rosterScroll.Parent = rosterTab

local rosterGrid = Instance.new("UIGridLayout")
rosterGrid.Name = "RosterGrid"
	-- Compact roster cards (~15% smaller than the original 184x214) so the grid breathes
	-- inside its scroll area without crowding the filter rows.
	rosterGrid.CellSize = UDim2.fromOffset(156, 182)
	rosterGrid.CellPadding = UDim2.fromOffset(12, 12)
rosterGrid.FillDirection = Enum.FillDirection.Horizontal
rosterGrid.FillDirectionMaxCells = 4
rosterGrid.SortOrder = Enum.SortOrder.LayoutOrder
rosterGrid.HorizontalAlignment = Enum.HorizontalAlignment.Center
rosterGrid.Parent = rosterScroll
local rosterPad = Instance.new("UIPadding")
rosterPad.PaddingTop = UDim.new(0, 4)
rosterPad.PaddingBottom = UDim.new(0, 6)
rosterPad.Parent = rosterScroll

-- Soft rarity-tinted portrait backdrops.
local RARITY_TINT: { [string]: Color3 } = {
	ensemble = Color3.fromRGB(244, 232, 206),
	soloist = Color3.fromRGB(196, 216, 240),
	principal = Color3.fromRGB(222, 204, 238),
	maestro = Color3.fromRGB(246, 220, 150),
}

for i, c in Gacha.Characters do
	local rarity = Gacha.Character(c.Id)
	local rarityId = if rarity then rarity.Rarity else "ensemble"
	local card = Instance.new("TextButton")
	card.Name = "RosterCard_" .. c.Id
	card.Text = ""
	card.AutoButtonColor = false
	card.BorderSizePixel = 0
	card.BackgroundColor3 = Color3.fromRGB(250, 242, 222)
	card.LayoutOrder = i
	card.ZIndex = 20
	card.Parent = rosterScroll
	corner(card, 10)
	local edge = stroke(card, P.PanelEdge, 3)

	local portrait = frame({
		Name = "Portrait",
		Position = UDim2.fromOffset(6, 6),
		Size = UDim2.new(1, -12, 0, 112),
		BackgroundColor3 = RARITY_TINT[rarityId] or RARITY_TINT.ensemble,
		ClipsDescendants = true,
		ZIndex = 21,
	}, card)
	corner(portrait, 8)
	local image = Instance.new("ImageLabel")
	image.Name = "SplashArt"
	image.Size = UDim2.fromScale(1, 1)
	image.BackgroundTransparency = 1
	image.ScaleType = Enum.ScaleType.Fit
	image.Visible = false
	image.ZIndex = 22
	image.Parent = portrait
	local view = Instance.new("ViewportFrame")
	view.Name = "Portrait3D"
	view.Size = UDim2.fromScale(1, 1)
	view.BackgroundTransparency = 1
	view.Ambient = Color3.fromRGB(190, 170, 145)
	view.LightColor = Color3.fromRGB(255, 226, 180)
	view.LightDirection = Vector3.new(-0.6, -1, -0.8)
	view.ZIndex = 22
	view.Parent = portrait

	local cost = label({
		Name = "CostBadge",
		Position = UDim2.fromOffset(4, 4),
		Size = UDim2.fromOffset(44, 24),
		BackgroundTransparency = 0,
		BackgroundColor3 = Color3.fromRGB(214, 160, 40),
		Text = "$" .. tostring(Config.Singers[c.Id].Cost),
		TextSize = 13,
		TextColor3 = Color3.fromRGB(48, 30, 12),
		ZIndex = 24,
	}, card)
	corner(cost, 12)
	stroke(cost, Color3.fromRGB(120, 80, 16), 1)

	local status = label({
		Name = "StatusBadge",
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -4, 0, 4),
		Size = UDim2.fromOffset(62, 24),
		BackgroundTransparency = 0.05,
		BackgroundColor3 = Color3.fromRGB(58, 40, 28),
		Text = "",
		TextSize = 12,
		TextColor3 = P.GoldLight,
		Visible = false,
		ZIndex = 24,
	}, card)
	corner(status, 12)

	local nm = label({
		Name = "CardName",
		Position = UDim2.fromOffset(4, 120),
		Size = UDim2.new(1, -8, 0, 34),
		Text = c.Name,
		TextWrapped = true,
		TextScaled = true,
		Font = Enum.Font.GothamBold,
		TextColor3 = P.Ink,
		ZIndex = 21,
	}, card)
	local nameLimit = Instance.new("UITextSizeConstraint")
	nameLimit.MaxTextSize = 17
	nameLimit.MinTextSize = 11
	nameLimit.Parent = nm

	local footer = label({
		Name = "CardFooter",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -5),
		Size = UDim2.new(1, -12, 0, 22),
		BackgroundTransparency = 0.05,
		BackgroundColor3 = P.Crimson,
		Text = "Equip",
		TextSize = 13,
		TextColor3 = P.Cream,
		ZIndex = 21,
	}, card)
	corner(footer, 8)

	local dim = frame({
		Name = "LockedDim",
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Color3.fromRGB(20, 14, 10),
		BackgroundTransparency = 0.5,
		Visible = false,
		ZIndex = 25,
	}, card)
	corner(dim, 10)
	local lockText = label({
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.42),
		Size = UDim2.fromOffset(90, 26),
		BackgroundTransparency = 0.1,
		BackgroundColor3 = Color3.fromRGB(30, 22, 16),
		Text = "Locked",
		TextSize = 14,
		ZIndex = 26,
	}, dim)
	corner(lockText, 8)

	local levelProgress = label({
		Name = "LevelProgress",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 0, 116),
		Size = UDim2.new(1, -16, 0, 22),
		BackgroundTransparency = 0.1,
		BackgroundColor3 = Color3.fromRGB(58, 40, 28),
		Text = "",
		TextSize = 12,
		TextColor3 = P.Cream,
		TextScaled = true,
		Visible = false,
		ZIndex = 24,
	}, card)
	local levelLimit = Instance.new("UITextSizeConstraint")
	levelLimit.MinTextSize = 9
	levelLimit.MaxTextSize = 12
	levelLimit.Parent = levelProgress
	corner(levelProgress, 6)

	rosterCards[c.Id] = { Card = card, Edge = edge, Portrait = portrait, Image = image, View = view, Cost = cost, Status = status, Name = nm, Footer = footer, Dim = dim, LevelProgress = levelProgress }
end

local function layoutRoster()
	local order = {}
	for i, c in Gacha.Characters do
		table.insert(order, { C = c, I = i })
	end
	if RF.Sort == "level" then
		table.sort(order, function(a, b)
			local ra = RF.Ranks[a.C.Id] or 0
			local rb = RF.Ranks[b.C.Id] or 0
			if ra ~= rb then
				return ra > rb
			end
			return a.I < b.I
		end)
	elseif RF.Sort == "cost" then
		table.sort(order, function(a, b)
			local ca = Config.Singers[a.C.Id].Cost
			local cb = Config.Singers[b.C.Id].Cost
			if ca ~= cb then
				return ca < cb
			end
			return a.I < b.I
		end)
	end
	local shown = 0
	for pos, item in order do
		local c = item.C
		local card = rosterCards[c.Id].Card
		local rarity = Gacha.Character(c.Id)
		local owned = RF.Owned[c.Id] == true
		local rank = RF.Ranks[c.Id] or 0
		local visible = rosterFilter == "all" or (rarity ~= nil and rarity.Rarity == rosterFilter)
		if RF.Own == "owned" and not owned then
			visible = false
		elseif RF.Own == "unowned" and owned then
			visible = false
		end
		if RF.Level == "0" and (not owned or rank ~= 1) then
			visible = false
		elseif RF.Level == "1" and (not owned or rank < 2) then
			visible = false
		elseif RF.Level == "3" and (not owned or rank < 3) then
			visible = false
		elseif RF.Level == "5" and (not owned or rank < 5) then
			visible = false
		end
		card.Visible = visible
		card.LayoutOrder = pos
		if visible then
			shown += 1
		end
	end
	for id, b in rosterFilterButtons do
		b.BackgroundColor3 = if id == rosterFilter then P.Crimson else P.Wood
	end
	for id, b in RF.OwnButtons do
		b.BackgroundColor3 = if id == RF.Own then P.Crimson else P.Wood
	end
	for id, b in RF.LevelButtons do
		b.BackgroundColor3 = if id == RF.Level then P.Crimson else P.Wood
	end
	RF.Shown = shown
end
for id, b in rosterFilterButtons do
	b.Activated:Connect(function()
		rosterFilter = id
		layoutRoster()
	end)
end
for id, b in RF.OwnButtons do
	b.Activated:Connect(function()
		RF.Own = id
		layoutRoster()
	end)
end
for id, b in RF.LevelButtons do
	b.Activated:Connect(function()
		RF.Level = id
		layoutRoster()
	end)
end
RF.SortButton.Activated:Connect(function()
	RF.Sort = if RF.Sort == "default" then "level" elseif RF.Sort == "level" then "cost" else "default"
	RF.SortButton.Text = if RF.Sort == "level" then "Sort: Level High" elseif RF.Sort == "cost" then "Sort: Cost" else "Sort: Default"
	layoutRoster()
end)
layoutRoster()

-- Static 3D portrait for a roster card: same WorldModel, fitted camera and warm
-- lighting as the Auditions reveal, but never added to the animated portrait list.
local function buildRosterPortrait(view: ViewportFrame, id: string, tint: Color3)
	local worldModel = Instance.new("WorldModel")
	worldModel.Name = "PortraitWorld"
	worldModel.Parent = view
	local cam = Instance.new("Camera")
	cam.FieldOfView = 30
	cam.Parent = view
	view.CurrentCamera = cam
	local rig = SingerModels.Create(id)
	local model: Model = rig.Model
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			d.Anchored = true
		end
	end
	model.Parent = worldModel
	SingerModels.PlaceAt(rig, Vector3.zero, math.rad(18))
	local cf, size = model:GetBoundingBox()
	local center = cf.Position
	local aspect = 172 / 136
	local vHalf = math.rad(cam.FieldOfView / 2)
	local hHalf = math.atan(math.tan(vHalf) * aspect)
	local dist = math.max((size.Y / 2) / math.tan(vHalf), (math.max(size.X, size.Z) / 2) / math.tan(hHalf)) * 1.08 + 0.4
	cam.CFrame = CFrame.lookAt(center + Vector3.new(0, size.Y * 0.04, -dist), center)
	local backdrop = Instance.new("Part")
	backdrop.Name = "PortraitBackdrop"
	backdrop.Anchored = true
	backdrop.CanCollide = false
	backdrop.Size = Vector3.new(size.X * 4 + 20, size.Y * 4 + 20, 0.2)
	backdrop.Color = tint
	backdrop.Material = Enum.Material.SmoothPlastic
	backdrop.CFrame = CFrame.new(center + Vector3.new(0, 0, size.Z / 2 + 1.5))
	backdrop.Parent = worldModel
end

local function clearRosterPortraits()
	-- Portraits are warmed during the loading screen and kept for the session,
	-- so opening Roster later does not rebuild all 40 viewports.
	if AUD.KeepRosterPortraits then
		return
	end
	for _, rc in rosterCards do
		for _, child in rc.View:GetChildren() do
			if child:IsA("WorldModel") or child:IsA("Camera") then
				child:Destroy()
			end
		end
		rc.View.CurrentCamera = nil
	end
	rosterPortraitsBuilt = false
end

local function fillRosterPortrait(c: any)
	local rc = rosterCards[c.Id]
	if not rc then
		return
	end
	local splash = splashIdFor(c.Id)
	if splash ~= "" then
		rc.Image.Image = splash
		rc.Image.Visible = true
		rc.View.Visible = false
	elseif rc.View:FindFirstChild("PortraitWorld") == nil then
		rc.Image.Visible = false
		rc.View.Visible = true
		local rarity = Gacha.Character(c.Id)
		buildRosterPortrait(rc.View, c.Id, RARITY_TINT[if rarity then rarity.Rarity else "ensemble"] or RARITY_TINT.ensemble)
	end
end

-- Build roster portraits a few at a time so the loading screen stays smooth.
function AUD.WarmRosterPortraits()
	if rosterPortraitsBuilt or AUD.RosterWarmStarted then
		return
	end
	AUD.RosterWarmStarted = true
	AUD.KeepRosterPortraits = true
	local built = 0
	for _, c in Gacha.Characters do
		fillRosterPortrait(c)
		built += 1
		if built % 4 == 0 then
			task.wait()
		end
	end
	rosterPortraitsBuilt = true
	AUD.RosterWarmDone = true
end

-- Fallback if the player opens Roster before the loading warmup finishes.
local function populateRosterPortraits()
	if rosterPortraitsBuilt or AUD.RosterWarmStarted then
		return
	end
	if not auditionsOverlay.Visible or not rosterTab.Visible then
		return
	end
	AUD.WarmRosterPortraits()
end

local lastPullSeq = 0


local function showPullResults(results: { any })
	startUnboxing(results)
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
	local collected = 0
	for _, c in Gacha.Characters do
		local rc = rosterCards[c.Id]
		local owned = state.Owned and state.Owned[c.Id] == true
		if owned then
			collected += 1
		end
		rc.Edge.Color = rarityColor(c.Id)
		local levelText, progressText = Gacha.LevelText(state, c.Id)
		rc.LevelProgress.Text = levelText .. "  |  " .. progressText
		rc.LevelProgress.Visible = owned
		local slot = table.find(loadout, c.Id)
		if slot then
			rc.Status.Text = "Slot " .. tostring(slot)
			rc.Status.BackgroundColor3 = Color3.fromRGB(150, 100, 20)
			rc.Status.Visible = true
		else
			rc.Status.Visible = false
		end
		rc.Dim.Visible = not owned
		if not owned then
			rc.Footer.Text = "Preview"
			rc.Footer.BackgroundColor3 = Color3.fromRGB(70, 60, 52)
		elseif slot then
			rc.Footer.Text = "Slot " .. tostring(slot)
			rc.Footer.BackgroundColor3 = Color3.fromRGB(150, 100, 20)
		else
			rc.Footer.Text = "Inspect"
			rc.Footer.BackgroundColor3 = P.Crimson
		end
	end
	RF.Owned = state.Owned or {}
	local levels = {}
	for _, c in Gacha.Characters do
		levels[c.Id] = (Gacha.LevelProgress(state, c.Id))
	end
	RF.Ranks = levels
	layoutRoster()
	rosterCount.Text = tostring(collected) .. " / " .. tostring(#Gacha.Characters) .. " Collected, showing " .. tostring(RF.Shown or 0)
	if AUD.RefreshRosterDetail then
		AUD.RefreshRosterDetail()
	end
end

-- Roster Character Detail Modal (click any Roster card to inspect -> Equip to Battle Deck).
;(function()
	local rosterDetailOverlay = frame({
		Name = "RosterDetailOverlay",
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Color3.fromRGB(8, 6, 4),
		BackgroundTransparency = 0.35,
		Visible = false,
		Active = true,
		ZIndex = 45,
	}, gui)
	AUD.AddModalBlocker(rosterDetailOverlay, 45)
	local detailCard = frame({
		Name = "RosterDetailCard",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(780, 520),
		BackgroundColor3 = Color3.fromRGB(246, 236, 212),
		ZIndex = 46,
	}, rosterDetailOverlay)
	corner(detailCard, 14)
	local detailStroke = stroke(detailCard, P.GoldMuted, 3)
	local detailScale = Instance.new("UIScale")
	detailScale.Name = "RosterDetailScale"
	detailScale.Parent = detailCard

	local function layoutRosterDetail()
		local cam = Workspace.CurrentCamera or camera
		if cam then
			local vp = cam.ViewportSize
			local area = AUD.ModalArea
			if area then
				detailScale.Scale = math.min(1, (area.W - 24) / 780, (area.H - 24) / 520)
				detailCard.Position = UDim2.fromOffset(area.X, area.Y)
			else
				detailScale.Scale = math.min(1, (vp.X - 24) / 780, (vp.Y - 24) / 520)
			end
		end
	end
	AUD.LayoutRosterDetail = layoutRosterDetail
	layoutRosterDetail()

	local detailName = label({
		Name = "DetailName",
		Position = UDim2.fromOffset(20, 12),
		Size = UDim2.fromOffset(360, 34),
		Text = "Soprano",
		TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd,
		Font = Enum.Font.GothamBold,
		TextSize = 26,
		TextColor3 = P.Crimson,
		ZIndex = 47,
	}, detailCard)

	local detailRarity = label({
		Name = "DetailRarity",
		Position = UDim2.fromOffset(390, 15),
		Size = UDim2.fromOffset(118, 28),
		BackgroundTransparency = 0,
		BackgroundColor3 = P.Wood,
		Text = "Ensemble",
		TextSize = 14,
		TextColor3 = P.Cream,
		ZIndex = 47,
	}, detailCard)
	corner(detailRarity, 14)

	local detailRank = label({
		Name = "DetailRank",
		Position = UDim2.fromOffset(516, 15),
		Size = UDim2.fromOffset(200, 28),
		Text = "",
		TextXAlignment = Enum.TextXAlignment.Left,
		TextSize = 15,
		TextColor3 = P.Ink,
		ZIndex = 47,
	}, detailCard)

	local detailClose = button({
		Name = "DetailClose",
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -12, 0, 12),
		Size = UDim2.fromOffset(34, 34),
		BackgroundColor3 = P.Wine,
		Text = "X",
		TextSize = 18,
		ZIndex = 48,
	}, detailCard)
	corner(detailClose, 8)

	local detailSplashBox = frame({
		Name = "DetailSplashBox",
		Position = UDim2.fromOffset(20, 56),
		Size = UDim2.fromOffset(230, 214),
		BackgroundColor3 = RARITY_TINT.ensemble,
		ClipsDescendants = true,
		ZIndex = 47,
	}, detailCard)
	corner(detailSplashBox, 12)
	local detailSplashStroke = stroke(detailSplashBox, P.GoldMuted, 2)

	local detailSplashImg = Instance.new("ImageLabel")
	detailSplashImg.Name = "DetailSplashArt"
	detailSplashImg.Size = UDim2.fromScale(1, 1)
	detailSplashImg.BackgroundTransparency = 1
	detailSplashImg.ScaleType = Enum.ScaleType.Fit
	detailSplashImg.Visible = false
	detailSplashImg.ZIndex = 48
	detailSplashImg.Parent = detailSplashBox

	local detailSplashView = Instance.new("ViewportFrame")
	detailSplashView.Name = "DetailSplashView"
	detailSplashView.Size = UDim2.fromScale(1, 1)
	detailSplashView.BackgroundTransparency = 1
	detailSplashView.Ambient = Color3.fromRGB(195, 175, 150)
	detailSplashView.LightColor = Color3.fromRGB(255, 228, 184)
	detailSplashView.LightDirection = Vector3.new(-0.5, -1, -0.7)
	detailSplashView.ZIndex = 48
	detailSplashView.Parent = detailSplashBox

	AUD.DetailLevelProgress = label({
		Name = "DetailLevelProgress",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -8),
		Size = UDim2.new(1, -16, 0, 28),
		BackgroundTransparency = 0.1,
		BackgroundColor3 = Color3.fromRGB(58, 40, 28),
		Text = "",
		TextSize = 15,
		TextColor3 = P.Cream,
		Visible = false,
		ZIndex = 50,
	}, detailSplashBox)
	corner(AUD.DetailLevelProgress, 6)

	local detailStatsBox = frame({
		Name = "DetailStats",
		Position = UDim2.fromOffset(20, 278),
		Size = UDim2.fromOffset(230, 126),
		BackgroundColor3 = Color3.fromRGB(48, 34, 24),
		ZIndex = 47,
	}, detailCard)
	corner(detailStatsBox, 10)
	stroke(detailStatsBox, P.PanelEdge, 1.5)

	local detailStatLabels: { [string]: TextLabel } = {}
	for i, sp in {
		{ Key = "Cost", Title = "Cost" },
		{ Key = "Damage", Title = "Damage" },
		{ Key = "Rate", Title = "Fire Rate" },
		{ Key = "Dps", Title = "Base DPS" },
		{ Key = "Range", Title = "Range" },
		{ Key = "Style", Title = "Style" },
	} do
		local col = (i - 1) % 2
		local row = math.floor((i - 1) / 2)
		local cell = frame({
			Position = UDim2.fromOffset(8 + col * 110, 6 + row * 38),
			Size = UDim2.fromOffset(104, 34),
			BackgroundColor3 = Color3.fromRGB(34, 24, 18),
			ZIndex = 48,
		}, detailStatsBox)
		corner(cell, 6)
		label({
			Position = UDim2.fromOffset(4, 1),
			Size = UDim2.new(1, -8, 0, 14),
			Text = sp.Title,
			TextSize = 11,
			TextColor3 = P.CreamSoft,
			ZIndex = 49,
		}, cell)
		detailStatLabels[sp.Key] = label({
			Name = "Stat_" .. sp.Key,
			Position = UDim2.fromOffset(4, 15),
			Size = UDim2.new(1, -8, 0, 18),
			Text = "-",
			TextSize = 14,
			TextColor3 = P.GoldLight,
			ZIndex = 49,
		}, cell)
	end

	local detailSlotBtns: { TextButton } = {}
	for i = 1, 5 do
		local sb = button({
			Name = "DetailSlot" .. tostring(i),
			Position = UDim2.fromOffset(20 + (i - 1) * 47, 412),
			Size = UDim2.fromOffset(42, 30),
			BackgroundColor3 = P.Wood,
			Text = "S" .. tostring(i),
			TextSize = 14,
			ZIndex = 47,
		}, detailCard)
		corner(sb, 6)
		stroke(sb, P.GoldMuted, 1)
		detailSlotBtns[i] = sb
	end

	local detailEquipBtn = button({
		Name = "DetailEquipButton",
		Position = UDim2.fromOffset(20, 450),
		Size = UDim2.fromOffset(230, 50),
		BackgroundColor3 = P.Crimson,
		Text = "Equip to Deck",
		TextSize = 17,
		ZIndex = 47,
	}, detailCard)
	corner(detailEquipBtn, 10)
	stroke(detailEquipBtn, P.GoldLight, 1.5)

	local detailRightScroll = Instance.new("ScrollingFrame")
	detailRightScroll.Name = "DetailRightScroll"
	detailRightScroll.Position = UDim2.fromOffset(266, 56)
	detailRightScroll.Size = UDim2.fromOffset(496, 444)
	detailRightScroll.BackgroundTransparency = 1
	detailRightScroll.BorderSizePixel = 0
	detailRightScroll.ScrollBarThickness = 6
	detailRightScroll.ScrollingDirection = Enum.ScrollingDirection.Y
	detailRightScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
	detailRightScroll.CanvasSize = UDim2.new()
	detailRightScroll.ZIndex = 47
	detailRightScroll.Parent = detailCard

	local detailRightList = Instance.new("UIListLayout")
	detailRightList.FillDirection = Enum.FillDirection.Vertical
	detailRightList.SortOrder = Enum.SortOrder.LayoutOrder
	detailRightList.Padding = UDim.new(0, 8)
	detailRightList.Parent = detailRightScroll

	local detailPassiveBox = frame({
		Name = "DetailPassive",
		LayoutOrder = 1,
		Size = UDim2.new(1, -8, 0, 74),
		BackgroundColor3 = Color3.fromRGB(48, 34, 24),
		ZIndex = 48,
	}, detailRightScroll)
	corner(detailPassiveBox, 10)
	stroke(detailPassiveBox, P.GoldMuted, 1.5)
	local detailPassiveTitle = label({
		Name = "DetailPassiveTitle",
		Position = UDim2.fromOffset(10, 6),
		Size = UDim2.new(1, -20, 0, 20),
		Text = "Signature Passive",
		TextXAlignment = Enum.TextXAlignment.Left,
		TextSize = 15,
		TextColor3 = P.GoldLight,
		ZIndex = 49,
	}, detailPassiveBox)
	local detailPassiveText = label({
		Name = "DetailPassiveText",
		Position = UDim2.fromOffset(10, 28),
		Size = UDim2.new(1, -20, 0, 40),
		Text = "",
		TextWrapped = true,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Top,
		Font = Enum.Font.Gotham,
		TextSize = 14,
		TextColor3 = P.Cream,
		ZIndex = 49,
	}, detailPassiveBox)

	local detailAbilityBox = frame({
		Name = "DetailAbility",
		LayoutOrder = 2,
		Size = UDim2.new(1, -8, 0, 68),
		BackgroundColor3 = Color3.fromRGB(36, 26, 48),
		Visible = false,
		ZIndex = 48,
	}, detailRightScroll)
	corner(detailAbilityBox, 10)
	stroke(detailAbilityBox, P.GoldLight, 1.5)
	local detailAbilityTitle = label({
		Name = "DetailAbilityTitle",
		Position = UDim2.fromOffset(10, 6),
		Size = UDim2.new(1, -20, 0, 20),
		Text = "Active Ability",
		TextXAlignment = Enum.TextXAlignment.Left,
		TextSize = 15,
		TextColor3 = P.GoldLight,
		ZIndex = 49,
	}, detailAbilityBox)
	local detailAbilityText = label({
		Name = "DetailAbilityText",
		Position = UDim2.fromOffset(10, 28),
		Size = UDim2.new(1, -20, 0, 36),
		Text = "",
		TextWrapped = true,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Top,
		Font = Enum.Font.Gotham,
		TextSize = 14,
		TextColor3 = P.Cream,
		ZIndex = 49,
	}, detailAbilityBox)

	local function makeDetailPathBox(name: string, order: number): (Frame, TextLabel, { TextLabel })
		local box = frame({
			Name = name,
			LayoutOrder = order,
			Size = UDim2.new(1, -8, 0, 146),
			BackgroundColor3 = Color3.fromRGB(238, 226, 198),
			ZIndex = 48,
		}, detailRightScroll)
		corner(box, 10)
		stroke(box, P.PanelEdge, 1.5)
		local heading = label({
			Position = UDim2.fromOffset(10, 6),
			Size = UDim2.new(1, -20, 0, 22),
			Text = "Path",
			TextXAlignment = Enum.TextXAlignment.Left,
			TextSize = 16,
			TextColor3 = P.Crimson,
			ZIndex = 49,
		}, box)
		local tiers: { TextLabel } = {}
		for t = 1, 3 do
			local tl = label({
				Position = UDim2.fromOffset(10, 30 + (t - 1) * 37),
				Size = UDim2.new(1, -20, 0, 35),
				Text = "",
				TextWrapped = true,
				TextXAlignment = Enum.TextXAlignment.Left,
				TextYAlignment = Enum.TextYAlignment.Top,
				Font = Enum.Font.Gotham,
				TextSize = 14,
				TextColor3 = P.Ink,
				ZIndex = 49,
			}, box)
			tiers[t] = tl
		end
		return box, heading, tiers
	end

	local _, detailLeftHeading, detailLeftTiers = makeDetailPathBox("DetailLeftPath", 3)
	local _, detailRightHeading, detailRightTiers = makeDetailPathBox("DetailRightPath", 4)

	local inspectedRosterId: string? = nil

	local function clearDetailSplash()
		for _, child in detailSplashView:GetChildren() do
			if child:IsA("WorldModel") or child:IsA("Camera") then
				child:Destroy()
			end
		end
		detailSplashView.CurrentCamera = nil
	end

	local function closeRosterDetail()
		rosterDetailOverlay.Visible = false
		AUD.RosterDetailOpen = false
		inspectedRosterId = nil
		clearDetailSplash()
	end
	AUD.CloseRosterDetail = closeRosterDetail

	local function refreshRosterDetail()
		local id = inspectedRosterId
		if not id or not rosterDetailOverlay.Visible then
			return
		end
		local def = Config.Singers[id]
		if not def then
			return
		end
		local rarityObj = Gacha.RarityOf(id)
		local rarityId = if rarityObj then rarityObj.Id else "ensemble"
		local rarityName = if rarityObj then rarityObj.Name else "Starter"
		local rColor = rarityColor(id)
		local owned = state ~= nil and state.Owned ~= nil and state.Owned[id] == true
		local level = if state then (Gacha.LevelProgress(state, id)) else 1
		local loadout = (state and state.Loadout) or slotVoice
		local equippedSlot = table.find(loadout, id)
		local rankMult = 1 + (level - 1) * Gacha.RankDamageBonus

		detailName.Text = def.Name
		detailRarity.Text = rarityName
		detailRarity.BackgroundColor3 = rColor
		detailStroke.Color = rColor
		detailSplashStroke.Color = rColor
		detailSplashBox.BackgroundColor3 = RARITY_TINT[rarityId] or RARITY_TINT.ensemble
		if owned then
			local bonusPct = math.floor((rankMult - 1) * 100 + 0.5)
			detailRank.Text = string.format("Lv %d  (+%d%% DMG)", level, bonusPct)
			local _, progressText = Gacha.LevelText(state or {}, id)
			AUD.DetailLevelProgress.Text = if level >= Gacha.MaxRank then "Lv 5  |  Max level" else "Lv " .. tostring(level) .. "  |  " .. progressText
			AUD.DetailLevelProgress.Visible = true
		else
			detailRank.Text = "Unowned"
			AUD.DetailLevelProgress.Visible = false
		end

		local baseDmg = def.Damage * rankMult
		local rate = def.Rate or 1
		local trill = def.Trill or 1
		local dps = baseDmg * rate * trill
		detailStatLabels.Cost.Text = "$" .. tostring(def.Cost)
		detailStatLabels.Damage.Text = tostring(math.floor(baseDmg * 10 + 0.5) / 10)
		detailStatLabels.Rate.Text = string.format("%.2f/s", rate)
		detailStatLabels.Dps.Text = string.format("%.1f", dps)
		detailStatLabels.Range.Text = if def.Range == math.huge then "Board" else string.format("%.1f", def.Range)
		local styleText = "Single"
		if (def.AuraBonus or 0) > 0 then
			styleText = "Aura"
		elseif (def.Splash or 0) > 0 then
			styleText = "Splash"
		elseif (def.Chain or 0) > 0 then
			styleText = "Chain"
		elseif (def.Trill or 1) > 1 then
			styleText = "Trill x" .. tostring(def.Trill)
		end
		detailStatLabels.Style.Text = styleText

		local passive = (Config.Passives :: any)[id]
		if passive then
			detailPassiveTitle.Text = "Passive: " .. passive.Name
			detailPassiveText.Text = passive.Text
		else
			detailPassiveTitle.Text = "Passive: Ensemble Voice"
			detailPassiveText.Text = "Core choir voice with versatile upgrade paths."
		end

		local matchedAbility: any = nil
		for _, ab in Config.Abilities do
			if table.find(ab.Voices, id) then
				matchedAbility = ab
				break
			end
		end
		if matchedAbility then
			detailAbilityBox.Visible = true
			detailAbilityTitle.Text = string.format("Active Ability: %s  (%ds CD)", matchedAbility.Name, matchedAbility.Cooldown)
			detailAbilityText.Text = matchedAbility.Summary
		else
			detailAbilityBox.Visible = false
		end

		local costTable = Config.UpgradeCostsFor(rarityId)
		detailLeftHeading.Text = "Left Path: " .. (def.LeftLabel or "Left")
		detailRightHeading.Text = "Right Path: " .. (def.RightLabel or "Right")
		for t = 1, 3 do
			detailLeftTiers[t].Text = string.format("T%d %s ($%d): %s", t, def.LeftUpgrades[t] or "", costTable.Left[t] or 0, def.LeftText[t] or "")
			detailRightTiers[t].Text = string.format("T%d %s ($%d): %s", t, def.RightUpgrades[t] or "", costTable.Right[t] or 0, def.RightText[t] or "")
		end

		for i, sb in detailSlotBtns do
			sb.BackgroundColor3 = if i == selectedRosterSlot then P.Crimson elseif loadout[i] == id then Color3.fromRGB(150, 100, 20) else P.Wood
		end

		if not owned then
			detailEquipBtn.Text = "Locked - Unlock in Auditions"
			detailEquipBtn.BackgroundColor3 = Color3.fromRGB(74, 64, 56)
			detailEquipBtn.AutoButtonColor = false
		elseif AUD.TutorialLocked and AUD.TutorialLocked() then
			detailEquipBtn.Text = "Finish Tutorial to Equip"
			detailEquipBtn.BackgroundColor3 = Color3.fromRGB(74, 64, 56)
			detailEquipBtn.AutoButtonColor = false
		elseif equippedSlot == selectedRosterSlot then
			detailEquipBtn.Text = "Equipped in Slot " .. tostring(equippedSlot)
			detailEquipBtn.BackgroundColor3 = Color3.fromRGB(46, 122, 62)
			detailEquipBtn.AutoButtonColor = false
		elseif equippedSlot then
			detailEquipBtn.Text = "Move to Slot " .. tostring(selectedRosterSlot) .. " (from S" .. tostring(equippedSlot) .. ")"
			detailEquipBtn.BackgroundColor3 = Color3.fromRGB(150, 100, 20)
			detailEquipBtn.AutoButtonColor = true
		else
			detailEquipBtn.Text = "Equip to Slot " .. tostring(selectedRosterSlot)
			detailEquipBtn.BackgroundColor3 = P.Crimson
			detailEquipBtn.AutoButtonColor = true
		end
	end
	AUD.RefreshRosterDetail = refreshRosterDetail

	AUD.OpenRosterDetail = function(id: string)
		inspectedRosterId = id
		rosterDetailOverlay.Visible = true
		AUD.RosterDetailOpen = true
		layoutRosterDetail()
		clearDetailSplash()
		local splash = splashIdFor(id)
		if splash ~= "" then
			detailSplashImg.Image = splash
			detailSplashImg.Visible = true
			detailSplashView.Visible = false
		else
			detailSplashImg.Visible = false
			detailSplashView.Visible = true
			local rObj = Gacha.RarityOf(id)
			local rId = if rObj then rObj.Id else "ensemble"
			buildRosterPortrait(detailSplashView, id, RARITY_TINT[rId] or RARITY_TINT.ensemble)
		end
		refreshRosterDetail()
	end

	detailClose.Activated:Connect(closeRosterDetail)
	for i, sb in detailSlotBtns do
		sb.Activated:Connect(function()
			selectedRosterSlot = i
			refreshAuditions()
			refreshRosterDetail()
		end)
	end
	detailEquipBtn.Activated:Connect(function()
		local id = inspectedRosterId
		if not id or not state or not state.Owned or state.Owned[id] ~= true then
			return
		end
		if AUD.TutorialLocked and AUD.TutorialLocked() then
			return
		end
		remote("EquipLoadout"):FireServer(selectedRosterSlot, id)
	end)
end)()

local function setAuditionsTab(which: string)
	auditionsTab.Visible = which == "auditions"
	rosterTab.Visible = which == "roster"
	if AUD.ModalTitle then
		AUD.ModalTitle.Text = if which == "roster" then "Roster & Loadout" else "Auditions"
	end
	if which == "roster" then
		populateRosterPortraits()
	end
end

-- Interactive 3D Home Hub stations inside the concert hall diorama.
function AUD.HubPart(props: { [string]: any }, parent: Instance): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Material = Enum.Material.SmoothPlastic
	for k, v in props do
		(p :: any)[k] = v
	end
	p.Parent = parent
	return p
end

function AUD.BuildHomeHub(diorama: Folder, base: Vector3)
	local folder = Instance.new("Folder")
	folder.Name = "HubStations"
	folder.Parent = diorama
	AUD.HubFolder = folder
	AUD.HubStations = {}

	local function station(id: string, title: string, caption: string, at: Vector3, hitSize: Vector3, lockedByTutorial: boolean)
		local model = Instance.new("Model")
		model.Name = "HubStation_" .. id
		model.Parent = folder
		local hit = AUD.HubPart({
			Name = "HubHit_" .. id,
			Size = hitSize,
			Position = at,
			Transparency = 1,
		}, model)
		hit.CanQuery = true
		hit:SetAttribute("HubStation", id)
		local bill = Instance.new("BillboardGui")
		bill.Name = "HubSign_" .. id
		bill.AlwaysOnTop = true
		bill.Active = true
		bill.Size = UDim2.fromOffset(168, 58)
		bill.StudsOffset = Vector3.new(0, hitSize.Y / 2 + 1.6, 0)
		bill.MaxDistance = 220
		bill.Parent = hit
		local pill = Instance.new("TextButton")
		pill.Name = "HubPill"
		pill.Size = UDim2.fromScale(1, 1)
		pill.BackgroundColor3 = Color3.fromRGB(48, 28, 18)
		pill.BackgroundTransparency = 0.08
		pill.AutoButtonColor = false
		pill.Text = ""
		pill.ZIndex = 2
		pill.Parent = bill
		local pc = Instance.new("UICorner")
		pc.CornerRadius = UDim.new(0, 12)
		pc.Parent = pill
		local ps = Instance.new("UIStroke")
		ps.Color = Color3.fromRGB(222, 180, 80)
		ps.Thickness = 2
		ps.Parent = pill
		local titleLabel = Instance.new("TextLabel")
		titleLabel.Name = "HubTitle"
		titleLabel.BackgroundTransparency = 1
		titleLabel.Position = UDim2.fromOffset(6, 3)
		titleLabel.Size = UDim2.new(1, -12, 0.52, 0)
		titleLabel.Font = Enum.Font.GothamBold
		titleLabel.TextSize = 18
		titleLabel.TextColor3 = Color3.fromRGB(240, 213, 106)
		titleLabel.Text = title
		titleLabel.ZIndex = 3
		titleLabel.Parent = pill
		local cap = Instance.new("TextLabel")
		cap.Name = "HubCaption"
		cap.BackgroundTransparency = 1
		cap.Position = UDim2.new(0, 6, 0.52, 0)
		cap.Size = UDim2.new(1, -12, 0.44, 0)
		cap.Font = Enum.Font.Gotham
		cap.TextSize = 14
		cap.TextColor3 = Color3.fromRGB(243, 239, 228)
		cap.Text = caption
		cap.ZIndex = 3
		cap.Parent = pill
		local highlight = Instance.new("Highlight")
		highlight.Name = "HubHighlight"
		highlight.Enabled = false
		highlight.FillTransparency = 0.72
		highlight.OutlineTransparency = 0
		highlight.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
		highlight.OutlineColor = Color3.fromRGB(255, 236, 150)
		highlight.FillColor = Color3.fromRGB(255, 224, 120)
		highlight.Adornee = model
		highlight.Parent = model
		local entry = {
			Id = id,
			Title = title,
			Caption = caption,
			Model = model,
			Hit = hit,
			Bill = bill,
			Pill = pill,
			TitleLabel = titleLabel,
			CaptionLabel = cap,
			Stroke = ps,
			Highlight = highlight,
			LockedByTutorial = lockedByTutorial,
			Accents = {},
		}
		AUD.HubStations[id] = entry
		pill.MouseEnter:Connect(function()
			AUD.SetHubHover(id)
		end)
		pill.MouseLeave:Connect(function()
			AUD.SetHubHover(nil)
		end)
		pill.Activated:Connect(function()
			AUD.ActivateHubStation(id)
		end)
		return entry
	end

	local function prop(stationEntry: any, props: { [string]: any }): Part
		local p = AUD.HubPart(props, stationEntry.Model)
		return p
	end

	local function accent(stationEntry: any, part: BasePart)
		part:SetAttribute("HubAccent", true)
		table.insert(stationEntry.Accents, part)
	end

	local playAt = base + Vector3.new(0, 1.2, 5.5)
	local play = station("play", "Play Story", "Conductor's podium", playAt, Vector3.new(11, 8, 8), false)
	local podium = prop(play, { Name = "HubPodium", Size = Vector3.new(4.2, 1.6, 3.2), Position = playAt + Vector3.new(0, -0.6, 0), Color = Color3.fromRGB(92, 58, 30), Material = Enum.Material.Wood })
	accent(play, podium)
	local ring = prop(play, { Name = "HubPlayRing", Size = Vector3.new(0.18, 6.4, 6.4), Color = Color3.fromRGB(240, 213, 106), Material = Enum.Material.Neon })
	ring.Shape = Enum.PartType.Cylinder
	ring.CFrame = CFrame.new(playAt + Vector3.new(0, -1.3, 0)) * CFrame.Angles(0, 0, math.rad(90))
	accent(play, ring)
	local spot = Instance.new("SpotLight")
	spot.Face = Enum.NormalId.Bottom
	spot.Angle = 40
	spot.Range = 18
	spot.Brightness = 4
	spot.Color = Color3.fromRGB(255, 220, 140)
	spot.Parent = podium
	play.Spot = spot

	local audAt = base + Vector3.new(-9.2, 2.2, 1.2)
	local aud = station("auditions", "Auditions", "Mystery blind box", audAt, Vector3.new(10, 8, 7), true)
	prop(aud, { Name = "HubPedestal", Size = Vector3.new(3.2, 2.4, 3.2), Position = audAt + Vector3.new(0, -1.4, 0), Color = Color3.fromRGB(92, 12, 28), Material = Enum.Material.Fabric })
	local box = prop(aud, { Name = "HubMysteryBox", Size = Vector3.new(2.2, 2.2, 2.2), Position = audAt + Vector3.new(0, 0.8, 0), Color = Color3.fromRGB(222, 180, 80), Material = Enum.Material.Metal })
	accent(aud, box)

	local rosAt = base + Vector3.new(0, 4.6, -8.2)
	local roster = station("roster", "Roster", "Choir risers", rosAt, Vector3.new(16, 9, 8), true)
	local riserMark = prop(roster, { Name = "HubRosterMark", Size = Vector3.new(10, 0.16, 0.5), Position = rosAt + Vector3.new(0, -3.2, 2.4), Color = Color3.fromRGB(222, 180, 80), Material = Enum.Material.Neon })
	accent(roster, riserMark)

	local shopAt = base + Vector3.new(9.2, 2.2, 1.2)
	local shop = station("shop", "Shop", "Cosmetics boutique", shopAt, Vector3.new(11, 8, 7), true)
	prop(shop, { Name = "HubShopTable", Size = Vector3.new(5, 1.2, 2.6), Position = shopAt + Vector3.new(0, -1.2, 0), Color = Color3.fromRGB(92, 58, 30), Material = Enum.Material.Wood })
	local swatchColors = { Color3.fromRGB(214, 80, 90), Color3.fromRGB(80, 140, 200), Color3.fromRGB(222, 180, 80) }
	for i, col in swatchColors do
		local sw = prop(shop, { Name = "HubSwatch", Size = Vector3.new(0.9, 1.4, 0.2), Position = shopAt + Vector3.new(-1.4 + (i - 1) * 1.2, 0.1, 0), Color = col, Material = Enum.Material.Fabric })
		if i == 3 then
			accent(shop, sw)
		end
	end
	local chime = prop(shop, { Name = "HubChime", Size = Vector3.new(0.3, 2.4, 0.3), Position = shopAt + Vector3.new(2.1, 0.4, 0), Color = Color3.fromRGB(240, 213, 106), Material = Enum.Material.Neon })
	accent(shop, chime)

	local dictAt = base + Vector3.new(-8.4, 1.8, 12.4)
	local dict = station("dictionary", "Dictionary", "Enemy notes", dictAt, Vector3.new(10, 8, 6), true)
	prop(dict, { Name = "HubLectern", Size = Vector3.new(2.4, 2.6, 1.4), Position = dictAt + Vector3.new(0, -1.1, 0), Color = Color3.fromRGB(150, 112, 48), Material = Enum.Material.Metal })
	local note = NoteModels.Create("eighth", "normal", { Display = true })
	note.Name = "HubDictNote"
	note:ScaleTo(0.7)
	note.Parent = dict.Model
	note:PivotTo(CFrame.new(dictAt + Vector3.new(0, 1.3, 0)))

	local profAt = base + Vector3.new(8.4, 1.8, 12.4)
	local profile = station("profile", "Profile", "Maestro portrait", profAt, Vector3.new(10, 8, 6), true)
	prop(profile, { Name = "HubPlinth", Size = Vector3.new(2.8, 2.8, 2.2), Position = profAt + Vector3.new(0, -1.0, 0), Color = Color3.fromRGB(70, 48, 32), Material = Enum.Material.Marble })
	local crest = prop(profile, { Name = "HubCrest", Size = Vector3.new(1.8, 1.8, 0.3), Position = profAt + Vector3.new(0, 1.1, 0), Color = Color3.fromRGB(222, 180, 80), Material = Enum.Material.Neon })
	accent(profile, crest)

	-- Icon props.
	local score = prop(play, { Name = "HubScore", Size = Vector3.new(2.2, 0.08, 1.5), Position = playAt + Vector3.new(0, 0.55, 0.2), Color = Color3.fromRGB(243, 236, 214), Material = Enum.Material.SmoothPlastic })
	score.CFrame = CFrame.new(score.Position) * CFrame.Angles(math.rad(-18), 0, 0)
	local baton = prop(play, { Name = "HubBaton", Size = Vector3.new(0.12, 0.12, 1.8), Position = playAt + Vector3.new(0.7, 0.62, 0.1), Color = Color3.fromRGB(240, 213, 106), Material = Enum.Material.Neon })
	accent(play, baton)

	local ribbon = prop(aud, { Name = "HubRibbon", Size = Vector3.new(2.4, 0.28, 2.4), Position = audAt + Vector3.new(0, 0.8, 0), Color = Color3.fromRGB(240, 213, 106), Material = Enum.Material.Neon })
	accent(aud, ribbon)
	local stool = prop(aud, { Name = "HubAuditionStool", Size = Vector3.new(1.5, 1.6, 1.5), Position = audAt + Vector3.new(2.3, -1.3, 0.4), Color = Color3.fromRGB(122, 18, 38), Material = Enum.Material.Fabric })
	stool.Shape = Enum.PartType.Cylinder
	stool.CFrame = CFrame.new(stool.Position) * CFrame.Angles(0, 0, math.rad(90))

	for step = 0, 2 do
		local riser = prop(roster, { Name = "HubRosterRiser", Size = Vector3.new(12 - step * 1.6, 0.55, 2.2), Position = rosAt + Vector3.new(0, -3.6 + step * 0.55, -0.4 - step * 1.5), Color = if step == 2 then Color3.fromRGB(122, 18, 38) else Color3.fromRGB(92, 58, 30), Material = Enum.Material.Wood })
		if step == 2 then
			accent(roster, riser)
		end
	end

	prop(shop, { Name = "HubRobeRack", Size = Vector3.new(4.2, 0.16, 0.16), Position = shopAt + Vector3.new(-0.4, 1.5, -0.8), Color = Color3.fromRGB(150, 112, 48), Material = Enum.Material.Metal })
	local robeColors = { Color3.fromRGB(122, 18, 38), Color3.fromRGB(36, 72, 120), Color3.fromRGB(214, 176, 72) }
	for i, col in robeColors do
		prop(shop, { Name = "HubRobe", Size = Vector3.new(0.9, 2.2, 0.18), Position = shopAt + Vector3.new(-1.8 + (i - 1) * 1.3, 0.3, -0.8), Color = col, Material = Enum.Material.Fabric })
	end

	prop(dict, { Name = "HubCompendium", Size = Vector3.new(2.2, 0.16, 1.5), Position = dictAt + Vector3.new(0, 0.35, 0.1), Color = Color3.fromRGB(92, 48, 28), Material = Enum.Material.Fabric })
	prop(dict, { Name = "HubPageLeft", Size = Vector3.new(0.95, 0.06, 1.3), Position = dictAt + Vector3.new(-0.5, 0.46, 0.1), Color = Color3.fromRGB(243, 236, 214), Material = Enum.Material.SmoothPlastic })
	prop(dict, { Name = "HubPageRight", Size = Vector3.new(0.95, 0.06, 1.3), Position = dictAt + Vector3.new(0.5, 0.46, 0.1), Color = Color3.fromRGB(236, 226, 200), Material = Enum.Material.SmoothPlastic })

	local cup = prop(profile, { Name = "HubTrophyCup", Size = Vector3.new(1.3, 1.5, 1.3), Position = profAt + Vector3.new(-0.5, 1.3, 0), Color = Color3.fromRGB(240, 213, 106), Material = Enum.Material.Neon })
	cup.Shape = Enum.PartType.Cylinder
	cup.CFrame = CFrame.new(cup.Position) * CFrame.Angles(0, 0, math.rad(90))
	accent(profile, cup)
	local plaque = prop(profile, { Name = "HubPlaque", Size = Vector3.new(1.6, 1.2, 0.16), Position = profAt + Vector3.new(0.9, 1.2, 0.2), Color = Color3.fromRGB(222, 180, 80), Material = Enum.Material.Metal })
	accent(profile, plaque)

	AUD.HubDictNote = note
	AUD.HubDictNoteAt = dictAt + Vector3.new(0, 1.6, 0)
	AUD.HubBase = base
	AUD.HubRigs = {}
	AUD.PlaceHubSinger("play", "andy", playAt + Vector3.new(3.3, -1.6, 0.6), math.pi)
	AUD.PlaceHubSinger("auditions", "tenor", audAt + Vector3.new(-3.1, -2.6, 0.5), math.pi)
	AUD.PlaceHubSinger("shop", "alto", shopAt + Vector3.new(3.3, -2.6, 0.5), math.pi)
	AUD.PlaceHubSinger("dictionary", "bass", dictAt + Vector3.new(-3.0, -2.2, 0.4), math.pi)
	AUD.RefreshHubCast()

	if AUD.ApplyBackgroundTheme then
		AUD.ApplyBackgroundTheme(AUD.BackgroundTheme)
	end
end

function AUD.PlaceHubSinger(stationId: string, voice: string, at: Vector3, yaw: number)
	local st = AUD.HubStations and AUD.HubStations[stationId]
	if not st then
		return
	end
	local rig = SingerModels.Create(voice)
	rig.Model.Name = "HubSinger_" .. stationId .. "_" .. voice
	rig.Model.Parent = st.Model
	for _, d in rig.Model:GetDescendants() do
		if d:IsA("BasePart") then
			d.CanQuery = false
			d.Anchored = true
		end
	end
	SingerModels.PlaceAt(rig, at, yaw)
	AUD.HubRigs = AUD.HubRigs or {}
	table.insert(AUD.HubRigs, { Rig = rig, At = at, Yaw = yaw, Phase = #AUD.HubRigs * 1.1, NextSing = 1, Station = stationId })
end

function AUD.ClearHubStationSingers(stationId: string)
	local kept = {}
	for _, r in AUD.HubRigs or {} do
		if r.Station == stationId then
			r.Rig.Model:Destroy()
		else
			table.insert(kept, r)
		end
	end
	AUD.HubRigs = kept
end

function AUD.RefreshHubCast()
	if not AUD.HubStations or not AUD.HubBase then
		return
	end
	local loadout = if state and state.Loadout and #state.Loadout > 0 then state.Loadout else Gacha.DefaultLoadout
	local count = math.clamp(#loadout, 2, 4)
	local key = table.concat(loadout, ",") .. ":" .. tostring(count)
	if AUD.HubRosterKey ~= key then
		AUD.HubRosterKey = key
		AUD.ClearHubStationSingers("roster")
		local base = AUD.HubBase
		for i = 1, count do
			local voice = loadout[i]
			if typeof(voice) == "string" then
				local x = (i - (count + 1) / 2) * 2.6
				local step = if i == 1 or i == count then 0 else 1
				local at = base + Vector3.new(x, 1.3 + step * 0.55, -7.6 - step * 1.2)
				AUD.PlaceHubSinger("roster", voice, at, math.pi)
			end
		end
	end
	local fav = if state and typeof(state.FavoriteSinger) == "string" then state.FavoriteSinger else "soprano"
	if AUD.HubFavoriteKey ~= fav then
		AUD.HubFavoriteKey = fav
		AUD.ClearHubStationSingers("profile")
		local at = AUD.HubBase + Vector3.new(11.2, -0.4, 12.6)
		AUD.PlaceHubSinger("profile", fav, at, math.pi)
	end
end

function AUD.SetHubHover(id: string?)
	if not AUD.HubStations then
		return
	end
	for sid, st in AUD.HubStations do
		local on = sid == id and AUD.HubInteractive == true and not (st.LockedByTutorial and AUD.TutorialLocked())
		st.Highlight.Enabled = on
		st.Stroke.Thickness = if on then 4 else 2
		if on then
			st.Pill.BackgroundColor3 = Color3.fromRGB(92, 62, 24)
		else
			local dim = st.LockedByTutorial and AUD.TutorialLocked()
			st.Pill.BackgroundColor3 = if dim then Color3.fromRGB(28, 24, 26) else Color3.fromRGB(48, 28, 18)
		end
	end
end

function AUD.FireHubBindable(name: string)
	local ev = gui:FindFirstChild(name)
	if ev and ev:IsA("BindableEvent") then
		ev:Fire()
	end
end

function AUD.ActivateHubStation(id: string)
	if front.Mode ~= "home" or modalOpen() then
		return
	end
	local st = AUD.HubStations and AUD.HubStations[id]
	if not st then
		return
	end
	if st.LockedByTutorial and AUD.TutorialLocked() then
		showToast("Finish Tutorial Stages 1 to 5 first.")
		return
	end
	if id == "play" then
		cancelPlacement()
		stagesOverlay.Visible = true
		if AUD.ApplyDefaultStageTab then
			AUD.ApplyDefaultStageTab()
		end
		refresh()
	elseif id == "auditions" then
		setAuditionsTab("auditions")
		auditionsOverlay.Visible = true
		refresh()
	elseif id == "roster" then
		setAuditionsTab("roster")
		auditionsOverlay.Visible = true
		refresh()
	elseif id == "shop" then
		AUD.FireHubBindable("OpenCosmeticsShop")
	elseif id == "dictionary" then
		AUD.FireHubBindable("OpenDictionary")
	elseif id == "profile" then
		AUD.FireHubBindable("OpenProfile")
	end
end

function AUD.LayoutHubSigns()
	if not AUD.HubStations or not camera then
		return
	end
	local vp = camera.ViewportSize
	local aspect = if vp.Y > 0 then vp.X / vp.Y else 16 / 9
	local portrait = aspect < 1.05
	local bw, bh = 168, 58
	if portrait then
		bw, bh = if vp.X < 380 then 96 else 100, if vp.X < 380 then 36 else 38
	elseif vp.Y < 430 then
		bw, bh = 108, 40
	elseif vp.X < 1100 or vp.Y < 680 then
		bw, bh = 136, 48
	end
	local outward = if aspect > 0.5 then 1.6 else 0.2
	if portrait and vp.X < 340 then
		outward = 0.4
	end
	local offsets = {
		play = if portrait then Vector3.new(0, 3.4, 0) else Vector3.new(0, 4.4, 0),
		auditions = if portrait then Vector3.new(1.2, 6.8, 0) else Vector3.new(0, 4.2, 0),
		roster = if portrait then Vector3.new(0, 9.4, 0) else Vector3.new(0, 4.8, 0),
		shop = if portrait then Vector3.new(-1.2, 6.8, 0) else Vector3.new(0, 4.2, 0),
		dictionary = if portrait then Vector3.new(-outward, 0.2, 0) else Vector3.new(0, 3.6, 0),
		profile = if portrait then Vector3.new(outward, 0.2, 0) else Vector3.new(0, 3.6, 0),
	}
	for id, st in AUD.HubStations do
		st.Bill.Size = UDim2.fromOffset(bw, bh)
		st.Bill.StudsOffset = offsets[id] or Vector3.new(0, 3.6, 0)
		st.TitleLabel.TextSize = if bh < 42 then 15 else 18
		st.CaptionLabel.TextSize = 14
	end
end

function AUD.RefreshHomeHub()
	if not AUD.HubStations then
		return
	end
	local show = front.Mode == "home" and not modalOpen()
	AUD.HubInteractive = show
	local locked = AUD.TutorialLocked()
	AUD.LayoutHubSigns()
	if AUD.RefreshHubCast then
		AUD.RefreshHubCast()
	end
	for _, st in AUD.HubStations do
		st.Bill.Enabled = show
		st.Hit.CanQuery = show
		local dim = st.LockedByTutorial and locked
		st.Pill.BackgroundColor3 = if dim then Color3.fromRGB(28, 24, 26) else Color3.fromRGB(48, 28, 18)
		st.TitleLabel.TextColor3 = if dim then Color3.fromRGB(140, 132, 124) else Color3.fromRGB(240, 213, 106)
		st.CaptionLabel.Text = if dim then "Finish Tutorial" else st.Caption
		st.CaptionLabel.TextColor3 = if dim then Color3.fromRGB(150, 142, 134) else Color3.fromRGB(243, 239, 228)
		st.Stroke.Color = if dim then Color3.fromRGB(78, 70, 64) else Color3.fromRGB(222, 180, 80)
		st.Pill.Active = show
		for _, part in st.Accents do
			local baseColor = part:GetAttribute("HubAccentColor")
			if typeof(baseColor) ~= "Color3" then
				baseColor = part.Color
				part:SetAttribute("HubAccentColor", baseColor)
			end
			if dim then
				part.Color = (baseColor :: Color3):Lerp(Color3.fromRGB(36, 30, 28), 0.62)
				part.Transparency = 0.28
			else
				part.Color = baseColor :: Color3
				part.Transparency = 0
			end
		end
		if st.Spot then
			st.Spot.Brightness = if dim then 1.2 else 4
		end
	end
	if not show then
		AUD.SetHubHover(nil)
	end
end

function AUD.HubRaycast(screenPos: Vector2): string?
	if not camera or not AUD.HubFolder or AUD.HubInteractive ~= true then
		return nil
	end
	local ray = camera:ViewportPointToRay(screenPos.X, screenPos.Y)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { AUD.HubFolder }
	local hit = Workspace:Raycast(ray.Origin, ray.Direction * 400, params)
	if hit and hit.Instance then
		local id = hit.Instance:GetAttribute("HubStation")
		if typeof(id) == "string" then
			return id
		end
	end
	return nil
end


auditionsButton.Activated:Connect(function()
	cancelPlacement()
	setAuditionsTab("auditions")
	auditionsOverlay.Visible = true
	refresh()
end)
auditionsClose.Activated:Connect(function()
	if AUD.CloseRosterDetail then
		AUD.CloseRosterDetail()
	end
	auditionsOverlay.Visible = false
	closeUnboxing()
	clearRosterPortraits()
	refresh()
end)
pull1.Activated:Connect(function()
	remote("PullAudition"):FireServer(1)
end)
pull5.Activated:Connect(function()
	remote("PullAudition"):FireServer(5)
end)
for _, c in Gacha.Characters do
	rosterCards[c.Id].Card.Activated:Connect(function()
		if AUD.OpenRosterDetail then
			AUD.OpenRosterDetail(c.Id)
		end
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
		AUD.PlaySfx("upgrade", 0.85)
	end
end)
rightCard.Activated:Connect(function()
	if localSelected then
		remote("UpgradeSinger"):FireServer(localSelected, "right")
		AUD.PlaySfx("upgrade", 0.85)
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
AUD.RestartMatch = function()
	cancelPlacement()
	localSelected = nil
	remote("RestartGame"):FireServer()
end
retryButton.Activated:Connect(function()
	localSelected = nil
	remote("RestartGame"):FireServer()
end)
nextStageButton.Activated:Connect(function()
	if state and state.StageIndex < state.StageCount then
		localSelected = nil
		stageCurtain(function()
			remote("SelectStage"):FireServer(state.StageIndex + 1, selectedDifficulty)
		end, state.StageIndex + 1)
	end
end)

local function openStages()
	cancelPlacement()
	stagesOverlay.Visible = true
	if AUD.ApplyDefaultStageTab then
		AUD.ApplyDefaultStageTab()
	end
	refresh()
end
AUD.OpenStages = openStages
-- The end card button becomes Home (wired with the Home screen).
stagesClose.Activated:Connect(function()
	stagesOverlay.Visible = false
	refresh()
end)
for i, node in stageNodes do
	node.Activated:Connect(function()
		if state and i <= (state.UnlockedStage or 1) then
			stagesOverlay.Visible = false
			localSelected = nil
			stageCurtain(function()
				remote("SelectStage"):FireServer(i, selectedDifficulty)
			end, i)
		else
			showToast("Clear the earlier stages to unlock this one.")
		end
	end)
end
for m, item in CAM.CarolCards do
	item.Button.Activated:Connect(function()
		local unlockedCarol = if state and state.UnlockAll then Levels.CarolAct1Count else (if state then (state.UnlockedCarolAct1 or 1) else 1)
		if m <= unlockedCarol then
			stagesOverlay.Visible = false
			localSelected = nil
			stageCurtain(function()
				remote("SelectStage"):FireServer(item.StageIndex, selectedDifficulty)
			end, item.StageIndex)
		else
			showToast("Clear the earlier Act I movements to unlock this one.")
		end
	end)
end
for _, item in CAM.CarolAct2Cards do
	item.Button.Activated:Connect(function()
		local unlockedAct2 = if state and state.UnlockAll then (Levels.CarolAct2Start + Levels.CarolAct2Count - 1) else (if state then (state.UnlockedCarolAct2 or (Levels.CarolAct2Start - 1)) else (Levels.CarolAct2Start - 1))
		if item.StageIndex <= unlockedAct2 then
			stagesOverlay.Visible = false
			localSelected = nil
			stageCurtain(function()
				remote("SelectStage"):FireServer(item.StageIndex, selectedDifficulty)
			end, item.StageIndex)
		else
			showToast("Clear the earlier Act II movements to unlock this one.")
		end
	end)
end

local function startEndlessFromSelect(stageIndex: number)
	if state and state.StageIndex == stageIndex and state.Phase == "won" and state.Endless ~= true then
		stagesOverlay.Visible = false
		remote("EnterEndless"):FireServer()
		return
	end
	stagesOverlay.Visible = false
	localSelected = nil
	stageCurtain(function()
		remote("SelectStage"):FireServer(stageIndex, selectedDifficulty)
	end, stageIndex)
	showToast("Clear this round, then choose Continue in Endless.")
end
for m, item in CAM.CarolCards do
	if item.Endless then
		item.Endless.Activated:Connect(function()
			if m == Levels.CarolAct1Count and state and state.Cleared and state.Cleared[item.StageIndex] == true then
				startEndlessFromSelect(item.StageIndex)
			end
		end)
	end
end
for m, item in CAM.CarolAct2Cards do
	if item.Endless then
		item.Endless.Activated:Connect(function()
			if m == Levels.CarolAct2Count and state and state.Cleared and state.Cleared[item.StageIndex] == true then
				startEndlessFromSelect(item.StageIndex)
			end
		end)
	end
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
	if input.UserInputType == Enum.UserInputType.MouseButton2 or input.UserInputType == Enum.UserInputType.MouseButton3 then
		if front.Mode == "play" and not modalOpen() and CAM.IsLarge(CAM.ActiveStage()) then
			CAM.DragActive = true
			CAM.DragButton = input.UserInputType
			CAM.DragLastPos = Vector2.new(input.Position.X, input.Position.Y)
			CAM.DragMoved = false
		elseif input.UserInputType == Enum.UserInputType.MouseButton2 then
			cancelPlacement()
		end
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
	if transitionRequestSent and transitionTargetIndex ~= nil and newState.StageIndex == transitionTargetIndex then
		finishStageCurtain()
	end
	if not initialAudioStateReceived then
		initialAudioStateReceived = true
		muted = newState.AudioMuted == true
		AUD.Settings.ShowDetails = newState.ShowDetails == true
		if newState.AudioInitialized ~= true then
			remote("SetAudioMuted"):FireServer(false, true)
		end
		AUD.ApplyVolumes()
	end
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

UserInputService.InputChanged:Connect(function(input, processed)
	if front.Mode ~= "play" or modalOpen() then
		return
	end
	local st = CAM.ActiveStage()
	if not CAM.IsLarge(st) then
		return
	end
	if input.UserInputType == Enum.UserInputType.MouseWheel and not processed then
		local delta = input.Position.Z
		CAM.TargetZoom = math.clamp(CAM.TargetZoom - delta * 0.08, CAM.ZoomMin, CAM.ZoomMax)
		CAM.Clamp(st)
	elseif CAM.DragActive and input.UserInputType == Enum.UserInputType.MouseMovement then
		local cur = Vector2.new(input.Position.X, input.Position.Y)
		local diff = cur - CAM.DragLastPos
		if diff.Magnitude > 2 then
			CAM.DragMoved = true
		end
		CAM.DragLastPos = cur
		local panSpeed = 0.14 * CAM.Zoom
		CAM.TargetPanX -= diff.X * panSpeed
		CAM.TargetPanZ -= diff.Y * panSpeed
		CAM.Clamp(st)
	end
end)

UserInputService.InputEnded:Connect(function(input)
	if CAM.DragActive and input.UserInputType == CAM.DragButton then
		local wasRight = CAM.DragButton == Enum.UserInputType.MouseButton2
		local moved = CAM.DragMoved
		CAM.DragActive = false
		CAM.DragButton = nil
		CAM.DragMoved = false
		if wasRight and not moved then
			cancelPlacement()
		end
	end
end)

RunService.RenderStepped:Connect(function(dt)
	if front.Mode == "play" then
		local st = CAM.ActiveStage()
		if CAM.IsLarge(st) and not modalOpen() then
			local panStep = 46 * CAM.Zoom * dt
			local dx, dz = 0, 0
			if UserInputService:IsKeyDown(Enum.KeyCode.Left) or UserInputService:IsKeyDown(Enum.KeyCode.A) then dx -= 1 end
			if UserInputService:IsKeyDown(Enum.KeyCode.Right) or UserInputService:IsKeyDown(Enum.KeyCode.D) then dx += 1 end
			if UserInputService:IsKeyDown(Enum.KeyCode.Up) or UserInputService:IsKeyDown(Enum.KeyCode.W) then dz -= 1 end
			if UserInputService:IsKeyDown(Enum.KeyCode.Down) or (not localSelected and UserInputService:IsKeyDown(Enum.KeyCode.S)) then dz += 1 end
			if dx ~= 0 or dz ~= 0 then
				CAM.TargetPanX += dx * panStep
				CAM.TargetPanZ += dz * panStep
				CAM.Clamp(st)
			end
		end
		fitCamera(dt)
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
	if U.unboxHeroRig and U.unboxOverlay.Visible and U.hero.Visible then
		U.unboxClock += dt
		local turn = U.unboxHeroYaw + math.sin(U.unboxClock * 0.6) * math.rad(6)
		SingerModels.Pose(U.unboxHeroRig, CFrame.new(0, 0, 0), dt, U.unboxClock, turn)
	end
end)

UserInputService.TouchMoved:Connect(function(touch)
	if placing then
		updatePreview(Vector2.new(touch.Position.X, touch.Position.Y))
	end
end)

;(function()
	local HUD_REF_W = 1080
	local HUD_REF_H = 760
	function AUD.HudScaleFor(vp: Vector2): number
		if vp.X <= 0 or vp.Y <= 0 then
			return 1
		end
		return math.clamp(math.min(vp.X / HUD_REF_W, vp.Y / HUD_REF_H), 0.48, 1.15)
	end

	local M = AUD.SafeLayout
	local shopEnd = frame({ Name = "ContentEnd", Size = UDim2.fromOffset(1, 1), BackgroundTransparency = 1 }, shop)
	local panelEnd = frame({ Name = "ContentEnd", Size = UDim2.fromOffset(1, 1), BackgroundTransparency = 1 }, panel)

	local function readInsets(cam: Camera): any
		local ok, result = pcall(function()
			local gs: any = GuiService
			local none = gs:GetInsetArea(Enum.ScreenInsets.None)
			local device = gs:GetInsetArea(Enum.ScreenInsets.DeviceSafeInsets)
			local core = gs:GetInsetArea(Enum.ScreenInsets.CoreUISafeInsets)
			local top = gs:GetInsetArea(Enum.ScreenInsets.TopbarSafeInsets)
			local insets = M.FromAreas(none, device, core, top)
			if top.Max.X <= top.Min.X then
				insets.TopbarLeft = insets.Left + 164
				insets.TopbarRight = insets.W - insets.Right
			end
			return insets
		end)
		if ok and result and result.W > 0 and result.H > 0 then
			return result
		end
		local size = (gui :: any).AbsoluteSize
		if not size or size.X <= 0 or size.Y <= 0 then
			size = cam.ViewportSize
		end
		local topLeft, bottomRight = Vector2.new(0, 58), Vector2.zero
		pcall(function()
			topLeft, bottomRight = GuiService:GetGuiInset()
		end)
		local barLeft, barRight = topLeft.X + 164, size.X - bottomRight.X
		pcall(function()
			local bar = (GuiService :: any).TopbarInset
			if bar.Max.X > bar.Min.X then
				barLeft = bar.Min.X
				barRight = bar.Max.X
			end
		end)
		return {
			W = size.X, H = size.Y,
			Left = math.max(0, topLeft.X), Right = math.max(0, bottomRight.X),
			Bottom = math.max(0, bottomRight.Y), DeviceTop = 0,
			TopbarBottom = math.max(0, topLeft.Y),
			TopbarLeft = barLeft, TopbarRight = barRight,
		}
	end

	local function signature(i: any): string
		return table.concat({ i.W, i.H, i.Left, i.Right, i.Bottom, i.DeviceTop, i.TopbarBottom, i.TopbarLeft, i.TopbarRight }, ":")
	end

	local function layoutSidebar(L: any)
		local c = L.Compact
		local Q = L.Panel
		local heading = shop:FindFirstChild("ShopHeading") :: GuiObject?
		if heading then
			heading.Visible = not c
		end
		for idx, card in shopCards do
			card.AutomaticSize = Enum.AutomaticSize.None
			card.Position = UDim2.fromOffset(10, Q.ShopStart + (idx - 1) * (Q.ShopCardH + Q.ShopGap))
			card.Size = UDim2.new(1, -20, 0, Q.ShopCardH)
			shopName[idx].ClipsDescendants = true
			shopCost[idx].ClipsDescendants = true
		end

		if c then
			panelName.Position = UDim2.fromOffset(8, 4)
			panelName.Size = UDim2.new(1, -16, 0, 23)
			panelStats.Position = UDim2.fromOffset(8, 28)
			panelStats.Size = UDim2.new(1, -16, 0, Q.PathY - 31)
		else
			panelName.Position = UDim2.fromOffset(6, 6)
			panelName.Size = UDim2.new(1, -12, 0, 24)
			panelStats.Position = UDim2.fromOffset(6, 32)
			panelStats.Size = UDim2.new(1, -12, 0, 38)
		end

		for idx, card in { leftCard, rightCard } do
			local ui = if idx == 1 then leftUi else rightUi
			local x = if idx == 1 then 10 else 18 + (COLUMN_W - 28) / 2
			card.AutomaticSize = Enum.AutomaticSize.None
			card.Position = UDim2.fromOffset(x, Q.PathY)
			card.Size = UDim2.fromOffset((COLUMN_W - 28) / 2, Q.PathH)
			ui.Body.AutomaticSize = Enum.AutomaticSize.None
			ui.Body.ClipsDescendants = true
			if c then
				ui.Body.Position = UDim2.fromOffset(4, 34)
				ui.Body.Size = UDim2.new(1, -8, 1, -60)
				ui.Foot.Size = UDim2.new(1, -8, 0, 22)
			else
				ui.Body.Position = UDim2.fromOffset(4, 36)
				ui.Body.Size = UDim2.new(1, -8, 0, 76)
				ui.Foot.Size = UDim2.new(1, -8, 0, 28)
			end
		end

		local targeting = panel:FindFirstChild("TargetingLabel") :: GuiObject?
		if targeting then
			targeting.Position = UDim2.fromOffset(10, Q.TargetingY)
		end
		for idx, mode in Config.TargetModes do
			local col = (idx - 1) % 2
			local row = math.floor((idx - 1) / 2)
			local b = targetButtons[mode]
			b.Position = UDim2.fromOffset(10 + col * ((COLUMN_W - 24) / 2 + 4), Q.TargetY + row * (Q.TargetH + Q.TargetGap))
			b.Size = UDim2.fromOffset((COLUMN_W - 24) / 2, Q.TargetH)
		end
		if c then
			sellButton.Position = UDim2.fromOffset(10, Q.SellY)
			sellButton.Size = UDim2.fromOffset((COLUMN_W - 24) / 2, Q.SellH)
			backButton.Position = UDim2.fromOffset(14 + (COLUMN_W - 24) / 2, Q.BackY)
			backButton.Size = UDim2.fromOffset((COLUMN_W - 24) / 2, Q.BackH)
			backButton.Text = "Back"
		else
			sellButton.Position = UDim2.fromOffset(10, Q.SellY)
			sellButton.Size = UDim2.new(1, -20, 0, Q.SellH)
			backButton.Position = UDim2.fromOffset(10, Q.BackY)
			backButton.Size = UDim2.new(1, -20, 0, Q.BackH)
			backButton.Text = "Back to shop"
		end
		DF.HUD2.PassiveLabel.AutomaticSize = Enum.AutomaticSize.None
		DF.HUD2.PassiveLabel.Position = UDim2.fromOffset(10, Q.PassiveY)
		DF.HUD2.PassiveLabel.Size = UDim2.new(1, -20, 0, Q.PassiveH)
		shopEnd.Position = UDim2.fromOffset(0, Q.ShopContentH - 1)
		panelEnd.Position = UDim2.fromOffset(0, Q.PanelContentH - 1)
	end

	local lastSignature = ""
	local lastCompact: boolean? = nil

	local function layoutHud()
		local cam = Workspace.CurrentCamera or camera
		if not cam then
			return
		end
		local i = readInsets(cam)
		local vp = Vector2.new(i.W, i.H)
		if vp.X <= 0 or vp.Y <= 0 then
			return
		end
		lastSignature = signature(i)
		local s = AUD.HudScaleFor(vp)
		local L = M.Compute(i, s)
		AUD.HudLayout = L
		AUD.CompactHud = L.Compact
		local topH = L.ContentTop

		local ts = L.TopScale
		AUD.HudScales.TopBar.Scale = ts
		topBar.Position = UDim2.fromOffset(0, L.Top.Y)
		topBar.Size = UDim2.new(1 / ts, 0, 0, L.Top.H / ts)
		stageLabel.Visible = false

		AUD.HudScales.Column.Scale = L.ColumnScale
		column.Position = UDim2.new(1, -i.Right, 0, L.Column.Y)
		column.Size = UDim2.new(0, COLUMN_W, 0, L.ColumnH)
		layoutSidebar(L)

		AUD.HudScales.Round.Scale = L.RoundScale
		roundButton.Position = UDim2.fromOffset(L.Round.X + L.Round.W, L.Round.Y + L.Round.H)

		if DF.HUD2.AbilityScale then
			DF.HUD2.AbilityScale.Scale = L.AbilityScale
			DF.HUD2.AbilityBar.Size = UDim2.fromOffset(L.AbilityBarW, 56)
			DF.HUD2.AbilityBar.Position = UDim2.fromOffset(L.Abilities.X, L.Abilities.Y + L.Abilities.H)
			for idx, entry in DF.HUD2.AbilityButtons do
				entry.Button.AutomaticSize = Enum.AutomaticSize.None
				entry.Button.Position = UDim2.fromOffset((idx - 1) * (L.AbilityButtonW + 6), 0)
				entry.Button.Size = UDim2.fromOffset(L.AbilityButtonW, 54)
			end
		end

		if AUD.Now then
			AUD.Now.Size = UDim2.fromOffset(L.Now.W, L.Now.H)
			AUD.Now.Position = UDim2.fromOffset(L.Now.X + L.Now.W / 2, L.Now.Y + L.Now.H)
		end

		local center = L.BoardCenter
		if DF.HUD2.BossScale then
			DF.HUD2.BossScale.Scale = s
			DF.HUD2.BossBar.Position = UDim2.fromOffset(center, topH + math.floor(8 * s))
		end
		AUD.HudScales.Toast.Scale = s
		toastLabel.Position = UDim2.fromOffset(center, topH + math.floor(136 * s))
		AUD.HudScales.WaveBanner.Scale = s
		waveBanner.Position = UDim2.fromOffset(center, topH + math.floor(140 * s))
		AUD.HudScales.Coach.Scale = s
		coach.Position = UDim2.fromOffset(center, topH + math.floor(8 * s))
		AUD.HudScales.Tips.Scale = s
		tipsButton.Position = UDim2.fromOffset(i.Left + math.floor(12 * s), topH + math.floor(8 * s))

		-- Panels created by the other client scripts share the same safe area.
		local safeW = L.SafeRight - L.SafeLeft
		local safeCenter = (L.SafeLeft + L.SafeRight) / 2
		local tutorial = gui:FindFirstChild("TutorialGuidePanel") :: any
		if tutorial then
			tutorial.Position = UDim2.fromOffset(safeCenter, L.SafeBottom - 16)
		end
		local callout = gui:FindFirstChild("GhostCallout") :: any
		if callout then
			callout.Position = UDim2.fromOffset(center, math.max(124, topH + 8))
		end

		local modalTop = math.max(i.DeviceTop, i.TopbarBottom)
		local modalH = math.max(1, L.SafeBottom - modalTop)
		AUD.ModalArea = { X = safeCenter, Y = modalTop + modalH / 2, W = safeW, H = modalH }
		AUD.HudScales.EndCard.Scale = math.min(1, (safeW - 24) / 440, (modalH - 24) / 250)
		endCard.Position = UDim2.fromOffset(AUD.ModalArea.X, AUD.ModalArea.Y)

		if AUD.LayoutRosterDetail then
			AUD.LayoutRosterDetail()
		end
		if AUD.LayoutSettings then
			AUD.LayoutSettings()
		end
		if U and U.layoutUnbox then
			U.layoutUnbox()
		end
		if AUD.LayoutHome then
			AUD.LayoutHome()
		end
		if AUD.FitTopBars then
			AUD.FitTopBars()
		end
		if AUD.LayoutBadgeToast then
			AUD.LayoutBadgeToast()
		end
		local changed = lastCompact ~= nil and lastCompact ~= L.Compact
		lastCompact = L.Compact
		if changed and refresh then
			refresh()
		end
	end
	AUD.LayoutHud = layoutHud
	layoutHud()

	local hudCamConn: RBXScriptConnection? = nil
	local function bindHudCamera()
		if hudCamConn then
			hudCamConn:Disconnect()
			hudCamConn = nil
		end
		local cam = Workspace.CurrentCamera
		if cam then
			camera = cam
			hudCamConn = cam:GetPropertyChangedSignal("ViewportSize"):Connect(layoutHud)
			layoutHud()
		end
	end
	bindHudCamera()
	Workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(bindHudCamera)
	pcall(function()
		GuiService:GetPropertyChangedSignal("TopbarInset"):Connect(layoutHud)
	end)
	pcall(function()
		(gui :: any):GetPropertyChangedSignal("AbsoluteSize"):Connect(layoutHud)
	end)
	gui.ChildAdded:Connect(function(child: Instance)
		if child.Name == "TutorialGuidePanel" or child.Name == "GhostCallout" then
			task.defer(layoutHud)
		end
	end)
	-- Device cutouts can change on rotation without changing the top bar itself.
	local elapsed = 0
	RunService.Heartbeat:Connect(function(dt: number)
		elapsed += dt
		if elapsed < 0.5 then
			return
		end
		elapsed = 0
		local cam = Workspace.CurrentCamera or camera
		if cam and signature(readInsets(cam)) ~= lastSignature then
			layoutHud()
		end
	end)

	task.spawn(function()
		for attempt = 1, 10 do
			local ok = pcall(function()
				game:GetService("StarterGui"):SetCoreGuiEnabled(Enum.CoreGuiType.Chat, false)
			end)
			if ok then
				break
			end
			if attempt < 10 then
				task.wait(0.5)
			end
		end
		layoutHud()
	end)
end)()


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
	AUD.Diorama = diorama
	if AUD.ApplyBackgroundTheme then
		AUD.ApplyBackgroundTheme(AUD.BackgroundTheme)
	end
	local base = DIORAMA_AT
	if AUD.BuildHomeHub then
		AUD.BuildHomeHub(diorama, base)
	end

	-- Huge dark floor and a tall backdrop wall so no skybox shows around the set.
	-- The 900-stud floor reaches under the match board, so its top sits at -0.45: below the
	-- Floor tiles (top 0) and FloorBase (top -0.25), above OuterSurround (top -0.8).
	deco({ Name = "DioramaFloor", Size = Vector3.new(900, 2, 900), Position = base + Vector3.new(0, -1.45, 0), CastShadow = false, Color = Color3.fromRGB(34, 20, 16), Material = Enum.Material.WoodPlanks }, diorama)
	deco({ Name = "DioramaBackWall", Size = Vector3.new(900, 300, 2), Position = base + Vector3.new(0, 150, -60), Color = Color3.fromRGB(28, 12, 16), Material = Enum.Material.Fabric }, diorama)

	-- Choir organization emblems on the back wall, evenly spaced beneath the spotlights.
	local choirEmblems = {
		{ Name = "HarvardGleeClub", X = -14.5, AssetId = "rbxassetid://89039060089772" },
		{ Name = "HarvardRadcliffeCollegium", X = 0, AssetId = "rbxassetid://112088912681671" },
		{ Name = "RadcliffeChoralSociety", X = 14.5, AssetId = "rbxassetid://97984556074334" },
	}
	for _, emblemInfo in choirEmblems do
		local isMiddle = emblemInfo.X == 0
		local plaqueSize = if isMiddle then Vector3.new(16, 11.5, 0.35) else Vector3.new(12, 8.5, 0.35)
		local plaque = deco({
			Name = emblemInfo.Name .. "Plaque",
			-- Keep the top of each plaque below the Home screen header.
			Size = plaqueSize,
			Position = base + Vector3.new(emblemInfo.X, if isMiddle then 16.5 else 15.5, -21.5),
			Color = Color3.fromRGB(70, 42, 28),
			Material = Enum.Material.Wood,
		}, diorama)
		local surface = Instance.new("SurfaceGui")
		surface.Name = emblemInfo.Name .. "Surface"
		surface.Face = Enum.NormalId.Back -- +Z, toward the Home Hub camera
		surface.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
		surface.PixelsPerStud = 50
		surface.LightInfluence = 0
		surface.Parent = plaque
		local backing = Instance.new("Frame")
		backing.Name = emblemInfo.Name .. "Backing"
		backing.AnchorPoint = Vector2.new(0.5, 0.5)
		backing.Position = UDim2.fromScale(0.5, 0.5)
		backing.Size = UDim2.fromScale(0.93, 0.91)
		backing.BackgroundColor3 = Color3.fromRGB(242, 234, 218)
		backing.BackgroundTransparency = 0
		backing.BorderSizePixel = 0
		backing.ZIndex = 1
		backing.Parent = surface
		local backingCorner = Instance.new("UICorner")
		backingCorner.CornerRadius = UDim.new(0, 16)
		backingCorner.Parent = backing
		local image = Instance.new("ImageLabel")
		image.Name = emblemInfo.Name
		image.AnchorPoint = Vector2.new(0.5, 0.5)
		image.Position = UDim2.fromScale(0.5, 0.5)
		image.Size = UDim2.fromScale(0.86, 0.86)
		image.BackgroundTransparency = 1
		image.Image = emblemInfo.AssetId
		image.ScaleType = Enum.ScaleType.Fit
		image.ZIndex = 2
		image.Parent = backing
	end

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
		fold:SetAttribute("CurtainAlt", i % 2 ~= 0)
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

	-- Menu singers now stand beside their 3D hub stations instead of one clumped row.
	local rigs: { any } = {}

	-- Enemy musical notes facing the choir, built with the same models as live enemies.
	local enemyCast = {
		{ Kind = "eighth", Style = "normal", X = -15, Y = 3.4, Z = 7.5, Scale = 1.15 },
		{ Kind = "quarter", Style = "normal", X = -9.5, Y = 3.8, Z = 9.2, Scale = 1.2 },
		{ Kind = "ghost", Style = "normal", X = -4.2, Y = 4.4, Z = 8.2, Scale = 1.15 },
		{ Kind = "quarter", Style = "folk", X = 4.2, Y = 4.0, Z = 8.6, Scale = 1.2 },
		{ Kind = "syncopated", Style = "normal", X = 9.6, Y = 4.2, Z = 9.0, Scale = 1.15 },
		{ Kind = "boss_symphony", Style = "normal", X = 15.2, Y = 5.2, Z = 6.4, Scale = 1.05 },
	}
	local enemyNotes: { { Model: Model, At: Vector3, Phase: number } } = {}
	for i, e in enemyCast do
		local model = NoteModels.Create(e.Kind, e.Style, { Display = true })
		model.Name = "SplashEnemy_" .. e.Kind .. "_" .. e.Style
		model:ScaleTo(e.Scale)
		for _, d in model:GetDescendants() do
			if d:IsA("BasePart") then
				d.Anchored = true
				d.CanCollide = false
			end
		end
		model.Parent = diorama
		local at = base + Vector3.new(e.X, e.Y, e.Z)
		-- Face the choir on the risers (toward -Z).
		model:PivotTo(CFrame.new(at) * CFrame.Angles(0, math.pi, 0))
		table.insert(enemyNotes, { Model = model, At = at, Phase = i * 0.85 })
	end

	local dioramaClock = 0
	local function animateDiorama(dt: number)
		dioramaClock += dt
		local t = dioramaClock
		for _, n in enemyNotes do
			local bob = math.sin(t * 1.35 + n.Phase) * 0.45
			local sway = math.sin(t * 0.7 + n.Phase) * 0.25
			n.Model:PivotTo(CFrame.new(n.At + Vector3.new(sway, bob, 0)) * CFrame.Angles(0, math.pi + math.sin(t * 0.5 + n.Phase) * 0.12, 0))
		end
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
		for _, r in AUD.HubRigs or {} do
			if r.Rig.Model.Parent then
				if t >= r.NextSing then
					SingerModels.Sing(r.Rig)
					r.NextSing = t + 2.2 + (r.Phase % 1.5)
				end
				SingerModels.Pose(r.Rig, CFrame.new(r.At), dt, t + r.Phase, r.Yaw)
			end
		end
		if AUD.HubDictNote and AUD.HubDictNoteAt and AUD.HubDictNote.Parent then
			local bob = math.sin(t * 1.4) * 0.25
			AUD.HubDictNote:PivotTo(CFrame.new(AUD.HubDictNoteAt + Vector3.new(0, bob, 0)) * CFrame.Angles(0, t * 0.8, 0))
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
		BackgroundTransparency = 1,
		Visible = false,
		-- Active stays false so this full-screen frame does not sink clicks meant for the 3D hub.
		Active = false,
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
	label({ Size = UDim2.fromScale(1, 1), Text = "J", Font = Enum.Font.GothamBold, TextSize = 40, TextColor3 = Color3.fromRGB(58, 14, 24), ZIndex = 11 }, crest)
	label({
		Position = UDim2.fromOffset(0, 30),
		Size = UDim2.new(1, 0, 0, 70),
		Text = "Parting Notes",
		Font = Enum.Font.GothamBold,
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
		Name = "SplashHint",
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
	AUD.HomeLeft = AUD.SlotRow("HomeLeftSlots", false)
	AUD.HomeLeft.Position = UDim2.fromOffset(164, 0)
	AUD.HomeLeft.Size = UDim2.new(1, -164, 1, 0)
	AUD.HomeLeft.ZIndex = 10
	AUD.HomeLeft.Parent = homeHeader
	AUD.HomeRight = AUD.SlotRow("HomeRightSlots", true)
	AUD.HomeRight.AnchorPoint = Vector2.new(1, 0)
	AUD.HomeRight.Position = UDim2.new(1, -12, 0, 0)
	AUD.HomeRight.Size = UDim2.new(1, -12, 1, 0)
	AUD.HomeRight.ZIndex = 10
	AUD.HomeRight.Parent = homeHeader
	local miniCrest = frame({
		LayoutOrder = 1,
		Position = UDim2.fromOffset(168, 10),
		Size = UDim2.fromOffset(38, 38),
		BackgroundColor3 = P.GoldLight,
		ZIndex = 10,
	}, AUD.HomeLeft)
	corner(miniCrest, 19)
	label({ Size = UDim2.fromScale(1, 1), Text = "J", Font = Enum.Font.GothamBold, TextSize = 28, TextColor3 = Color3.fromRGB(58, 14, 24), ZIndex = 11 }, miniCrest)
	label({
		Name = "HomeTitle",
		LayoutOrder = 2,
		Position = UDim2.fromOffset(216, 0),
		Size = UDim2.fromOffset(220, 58),
		Text = "Parting Notes",
		TextXAlignment = Enum.TextXAlignment.Left,
		Font = Enum.Font.GothamBold,
		TextSize = 30,
		TextColor3 = P.GoldLight,
		ZIndex = 10,
	}, AUD.HomeLeft)
	local function headerBadge(name: string, order: number, width: number, color: Color3): TextLabel
		local holder = frame({
			Name = name,
			LayoutOrder = order,
			Size = UDim2.fromOffset(width, 36),
			BackgroundColor3 = Color3.fromRGB(22, 15, 10),
			ZIndex = 10,
		}, AUD.HomeRight)
		corner(holder, 18)
		stroke(holder, P.PanelEdge, 1)
		return label({ Size = UDim2.fromScale(1, 1), TextColor3 = color, TextSize = 17, ZIndex = 11 }, holder)
	end
	AUD.HomeVolume = button({
		Name = "HomeSettings",
		LayoutOrder = 1,
		Size = UDim2.fromOffset(92, 36),
		BackgroundColor3 = P.Wood,
		Text = "Settings",
		ZIndex = 10,
	}, AUD.HomeRight)
	corner(AUD.HomeVolume, 8)
	stroke(AUD.HomeVolume, P.GoldMuted, 1)
	AUD.HomeVolume.Activated:Connect(AUD.CycleVolume)
	local homeTickets = headerBadge("HomeTickets", 3, 130, P.GoldLight)
	local homeUnlocked = headerBadge("HomeUnlocked", 2, 150, P.Cream)
	-- Menu-only currency: the + opens the Audition Ticket Shop (Robux packs).
	AUD.HomeBuyTickets = button({
		Name = "HomeBuyTickets",
		LayoutOrder = 4,
		Size = UDim2.fromOffset(40, 36),
		BackgroundColor3 = Color3.fromRGB(46, 122, 62),
		Text = "+",
		TextSize = 24,
		ZIndex = 10,
	}, AUD.HomeRight)
	corner(AUD.HomeBuyTickets, 8)
	stroke(AUD.HomeBuyTickets, P.GoldLight, 1)
	AUD.HomeBuyTickets:SetAttribute("Tip", "Buy Tickets (R$)")
	-- Guide sits just left of Settings (swapped with the Dictionary, now the 4th Home card).
	AUD.HomeGuide = button({
		Name = "HomeGuide",
		LayoutOrder = 0,
		Size = UDim2.fromOffset(84, 36),
		BackgroundColor3 = Color3.fromRGB(28, 46, 84),
		Text = "Guide",
		TextSize = 16,
		ZIndex = 10,
	}, AUD.HomeRight)
	corner(AUD.HomeGuide, 8)
	stroke(AUD.HomeGuide, P.GoldMuted, 1)
	AUD.HomeGuide:SetAttribute("Tip", "Controls and tips")

	-- Mode cards.
	local cardHolder = frame({
		Name = "ModeCards",
		Visible = false,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, 0.56, 0),
		Size = UDim2.new(1, -32, 1, -110),
		BackgroundTransparency = 1,
		ZIndex = 9,
	}, home)

	type ModeCard = { Id: string, BaseColor: Color3, BaseCaption: string, Button: TextButton, Scale: UIScale, Badge: TextLabel, Caption: TextLabel }
	local modeCards: { ModeCard } = {}
	local cardDefs = {
		{ Id = "stages", Title = "Play Stages", Caption = "Concert Hall, Stages 1 to 5", Mark = "I", Color = Color3.fromRGB(122, 18, 38) },
		{ Id = "auditions", Title = "Auditions", Caption = "Pull new singers with Tickets", Mark = "II", Color = Color3.fromRGB(78, 36, 120) },
		{ Id = "roster", Title = "Roster & Loadout", Caption = "Build your 5-singer deck", Mark = "III", Color = Color3.fromRGB(20, 96, 78) },
		{ Id = "dictionary", Title = "Dictionary", Caption = "Enemy note traits and weaknesses", Mark = "IV", Color = Color3.fromRGB(28, 46, 84) },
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
		if def.Id == "dictionary" then
			-- Dictionary.client.luau binds to this card and opens the Enemy Dictionary.
			card.Name = "HomeDictionary"
		end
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
		label({ Size = UDim2.fromScale(1, 1), Text = def.Mark, Font = Enum.Font.GothamBold, TextSize = 30, TextColor3 = P.GoldLight, ZIndex = 12 }, icon)
		label({
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.new(0.5, 0, 0, 98),
			Size = UDim2.new(1, -16, 0, 60),
			Text = def.Title,
			TextWrapped = true,
			Font = Enum.Font.GothamBold,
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
			if modalOpen() then
				return
			end
			if def.Id ~= "stages" and AUD.TutorialLocked() then
				return
			end
			TweenService2:Create(scale, TweenInfo.new(0.12), { Scale = 1.05 }):Play()
		end)
		card.MouseLeave:Connect(function()
			TweenService2:Create(scale, TweenInfo.new(0.12), { Scale = 1 }):Play()
		end)
		modeCards[i] = { Id = def.Id, BaseColor = def.Color, BaseCaption = def.Caption, Button = card, Scale = scale, Badge = badge, Caption = caption }
	end

	local splashHint = splash:FindFirstChild("SplashHint") :: GuiObject?
	local function layoutHome()
		if not camera then
			return
		end
		local vp = camera.ViewportSize
		local L = AUD.HudLayout
		local homeInsetLeft, homeInsetRight, homeInsetBottom = 0, 0, 0
		if L then
			vp = Vector2.new(L.W, L.H)
			homeInsetLeft = L.SafeLeft
			homeInsetRight = L.W - L.SafeRight
			homeInsetBottom = L.H - L.SafeBottom
			homeHeader.Size = UDim2.new(1, 0, 0, L.Home.Y + L.Home.H)
			AUD.HomeLeft.Position = UDim2.fromOffset(L.Home.Start, L.Home.Y)
			AUD.HomeLeft.Size = UDim2.fromOffset(math.max(0, L.Home.End - L.Home.Start), L.Home.H)
			AUD.HomeRight.Position = UDim2.new(1, -(L.W - L.Home.End), 0, L.Home.Y)
			AUD.HomeRight.Size = UDim2.fromOffset(math.max(0, L.Home.End - L.Home.Start), L.Home.H)
			cardHolder.Position = UDim2.fromOffset((L.SafeLeft + L.SafeRight) / 2, math.floor(vp.Y * 0.56))
		end
		playButton.Position = UDim2.new(0.5, (homeInsetLeft - homeInsetRight) / 2, 1, -70 - homeInsetBottom)
		if splashHint then
			splashHint.Position = UDim2.new(0.5, (homeInsetLeft - homeInsetRight) / 2, 1, -36 - homeInsetBottom)
		end
		local portrait = vp.X < 760
		-- HomeTitle now lives inside the HomeLeftSlots row, so search descendants.
		local title = homeHeader:FindFirstChild("HomeTitle", true) :: TextLabel?
		if title then
			title.Visible = if L then L.Home.Title else vp.X >= 620
		end
		if portrait then
			local w = math.min(vp.X - homeInsetLeft - homeInsetRight - 32, 520)
			local h = math.max(120, (vp.Y - 58 - 40) / 2 - 10)
			cardHolder.Size = UDim2.new(0, w, 0, h * 2 + 16)
			for i, c in modeCards do
				local col = (i - 1) % 2
				local row = math.floor((i - 1) / 2)
				c.Button.Size = UDim2.new(0.5, -8, 0, h)
				c.Button.Position = UDim2.new(0.25 + col * 0.5, 0, 0, row * (h + 16) + h / 2)
			end
		else
			local w = math.min(vp.X - homeInsetLeft - homeInsetRight - 48, 1120)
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
	AUD.LayoutHome = layoutHome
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
	AUD.AddModalBlocker(guideOverlay, 24)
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
		Font = Enum.Font.GothamBold,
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
			"Controls: keys 1 to 5 pick a singer from your loadout. Click a shop card, then click the floor to place it. Right-click or Esc cancels. Start or Space begins a wave, then switches 1x and 2x. Click a placed singer to upgrade, change targeting, or sell. Hold Shift for full upgrade details.",
			"",
			"Singers: Soprano is the solo lead, Alto earns bonus gold and boosts nearby singers, Tenor hits groups with splash damage, and Bass hits hard. More singers can be won in Auditions.",
			"",
			"Upgrades: each singer has two paths. The crosspath limit is 3/2 or 2/3 at most.",
			"",
			"Notes: Jazz notes (purple) take at most 10 damage per hit, so fast or multi-hit singers shine. Folk notes (armored brown) ignore hits under 20 damage, so heavy hits or the Alto aura shine.",
			"",
			"Between rounds: at 1x the game waits for Next or Space. At 2x the next wave starts by itself after 3 seconds, still at 2x.",
			"",
			"Each cleared wave pays bonus gold, and clearing a match awards Tickets (more on harder maps and run modes). Spend Tickets in Auditions.",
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

	-- Home now lives inside Settings; keep MatchGuide (?) wired to the Guide modal.
	AUD.MatchGuide.Activated:Connect(function()
		layoutGuide()
		guideOverlay.Visible = true
	end)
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
		if AUD.LayoutBadgeToast then
			AUD.LayoutBadgeToast()
		end
		-- External client scripts (TutorialGuide) read the front-end mode from this attribute.
		gui:SetAttribute("FrontMode", mode)
		splash.Visible = mode == "splash"
		home.Visible = mode == "home"
		if mode ~= "play" then
			guideOverlay.Visible = false
			playMenuMusic()
		end
	end

	local function goHome()
		cancelPlacement()
		localSelected = nil
		stagesOverlay.Visible = false
		auditionsOverlay.Visible = false
		if AUD.CloseRosterDetail then
			AUD.CloseRosterDetail()
		end
		guideOverlay.Visible = false
		andyDismissed = true
		setMode("home")
		-- Reset the run so nothing keeps playing behind the Home screen.
		remote("RestartGame"):FireServer()
	end
	AUD.GoHome = goHome

	local function enterPlay(index: number?)
		stagesOverlay.Visible = false
		auditionsOverlay.Visible = false
		guideOverlay.Visible = false
		localSelected = nil
		local targetIndex = index or (state and state.StageIndex) or 1
		stageCurtain(function()
			remote("SelectStage"):FireServer(targetIndex, selectedDifficulty)
			setMode("play")
		end, targetIndex)
		if state then
			local currentLevel = Levels.Stages[state.StageIndex]
			switchStageMusic(currentLevel.Id, currentLevel.MusicTrack)
		end
	end

	playButton.Activated:Connect(function()
		setMode("home")
	end)
	-- Home action is triggered via SettingsHome inside the Settings modal.

	-- Home on the end card replaces the old Stages button spot; Stages stays in the top bar.
	endStagesButton.Text = "Home"
	endStagesButton.Activated:Connect(goHome)
	endHomeButton.Visible = false

	modeCards[1].Button.Activated:Connect(function()
		cancelPlacement()
		stagesOverlay.Visible = true
		if AUD.ApplyDefaultStageTab then
			AUD.ApplyDefaultStageTab()
		end
		refresh()
	end)
	modeCards[2].Button.Activated:Connect(function()
		if AUD.TutorialLocked() then
			return
		end
		setAuditionsTab("auditions")
		auditionsOverlay.Visible = true
		refresh()
	end)
	modeCards[3].Button.Activated:Connect(function()
		if AUD.TutorialLocked() then
			return
		end
		setAuditionsTab("roster")
		auditionsOverlay.Visible = true
		refresh()
	end)
	-- The 4th card is now the Dictionary; Dictionary.client.luau opens it. Guide moved to the header.
	AUD.HomeGuide.Activated:Connect(function()
		if AUD.TutorialLocked() then
			return
		end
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
	for m, item in CAM.CarolCards do
		item.Button.Activated:Connect(function()
			local unlockedCarol = if state and state.UnlockAll then Levels.CarolAct1Count else (if state then (state.UnlockedCarolAct1 or 1) else 1)
			if front.Mode == "home" and m <= unlockedCarol then
				enterPlay(nil)
			end
		end)
	end
	for _, item in CAM.CarolAct2Cards do
		item.Button.Activated:Connect(function()
			local unlockedAct2 = if state and state.UnlockAll then (Levels.CarolAct2Start + Levels.CarolAct2Count - 1) else (if state then (state.UnlockedCarolAct2 or (Levels.CarolAct2Start - 1)) else (Levels.CarolAct2Start - 1))
			if front.Mode == "home" and item.StageIndex <= unlockedAct2 then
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
		return guideOverlay.Visible or AUD.SettingsOpen == true
	end

	front.Update = function(dt: number)
		local mode = front.Mode
		local inFront = mode == "splash" or mode == "home" or mode == "loading"
		if mode == "splash" or mode == "home" then
			frameDiorama()
			animateDiorama(dt)
		end
		column.Visible = not inFront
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
			modeCards[3].Badge.Text = tostring(owned) .. " / " .. tostring(total)
			modeCards[3].Caption.Text = if #names > 0 then table.concat(names, ", ") else "Build your 5-singer deck"
			modeCards[4].Badge.Text = "13 enemy entries"
			-- Mandatory tutorial gate visual state on Home: Play Stages and Settings stay active;
			-- Auditions, Roster, Dictionary, Guide, and Buy Tickets darken and disable until Stage 5 is cleared.
			local tutLocked = AUD.TutorialLocked()
			gui:SetAttribute("TutorialComplete", not tutLocked)
			local darkShade = Color3.fromRGB(24, 20, 22)
			for idx = 2, 4 do
				local mc = modeCards[idx]
				if tutLocked then
					mc.Button.BackgroundColor3 = mc.BaseColor:Lerp(darkShade, 0.65)
					mc.Badge.Text = "Finish Tutorial"
					mc.Badge.TextColor3 = Color3.fromRGB(165, 154, 142)
					mc.Caption.TextColor3 = Color3.fromRGB(145, 138, 132)
					mc.Scale.Scale = 1
				else
					mc.Button.BackgroundColor3 = mc.BaseColor
					mc.Badge.TextColor3 = P.Cream
					mc.Caption.TextColor3 = P.Cream
				end
			end
			if AUD.HomeShop then
				AUD.HomeShop.BackgroundColor3 = if tutLocked then Color3.fromRGB(36, 32, 28) else Color3.fromRGB(122, 78, 28)
				AUD.HomeShop.TextColor3 = if tutLocked then Color3.fromRGB(130, 126, 124) else P.Cream
				AUD.HomeShop.AutoButtonColor = not tutLocked
			end
			if AUD.HomeProfile then
				AUD.HomeProfile.BackgroundColor3 = if tutLocked then Color3.fromRGB(36, 32, 40) else Color3.fromRGB(78, 36, 120)
				AUD.HomeProfile.TextColor3 = if tutLocked then Color3.fromRGB(130, 126, 124) else P.Cream
				AUD.HomeProfile.AutoButtonColor = not tutLocked
			end
			if AUD.HomeGuide then
				AUD.HomeGuide.BackgroundColor3 = if tutLocked then Color3.fromRGB(36, 36, 42) else Color3.fromRGB(28, 46, 84)
				AUD.HomeGuide.TextColor3 = if tutLocked then Color3.fromRGB(130, 126, 124) else P.Cream
				AUD.HomeGuide.AutoButtonColor = not tutLocked
			end
			if AUD.HomeBuyTickets then
				AUD.HomeBuyTickets.BackgroundColor3 = if tutLocked then Color3.fromRGB(36, 44, 38) else Color3.fromRGB(46, 122, 62)
				AUD.HomeBuyTickets.TextColor3 = if tutLocked then Color3.fromRGB(130, 136, 130) else P.Cream
				AUD.HomeBuyTickets.AutoButtonColor = not tutLocked
			end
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
	-- Start the menu track as soon as the loading screen begins.
	playMenuMusic()
	local progress = 0.05
	local tipIndexLoading = 1
	loadingTip.Text = LOADING_TIPS[1]
	local lastTip = os.clock()
	AUD.AudioWarmDone = false
	AUD.RosterWarmDone = false

	-- Concurrent audio fetch. ContentProvider:PreloadAsync runs on engine worker
	-- threads; this coroutine only waits for it, inside pcall, and a timeout below
	-- keeps Studio or an offline session from hanging the loading screen.
	task.spawn(function()
		local okService, contentProvider = pcall(function()
			return game:GetService("ContentProvider")
		end)
		if okService and contentProvider then
			local assets = {}
			local function addSound(soundId: string)
				if typeof(soundId) == "string" and soundId ~= "" then
					local snd = Instance.new("Sound")
					snd.SoundId = soundId
					table.insert(assets, snd)
				end
			end
			local studio = AUD.IsStudio()
			addSound(AUD.Music.ResolveSoundId("menu", studio))
			addSound(AUD.Music.ResolveSoundId("approach", studio))
			addSound(AUD.Music.ResolveSoundId("entrance", studio))
			for _, info in AUD.Music.Tracks do
				if info.MenuOnly ~= true then
					addSound(AUD.Music.ResolveSoundId(info.Id, studio))
				end
			end
			for _, key in { "attack_soprano", "attack_alto", "attack_tenor", "attack_bass", "hit", "place", "upgrade", "ability" } do
				addSound(AUD.Music.ResolveSfxId(key, studio))
			end
			for _, bannerId in Levels.StageBanners do
				local img = Instance.new("ImageLabel")
				img.Image = bannerId
				table.insert(assets, img)
			end
			pcall(function()
				contentProvider:PreloadAsync(assets)
			end)
			for _, snd in assets do
				snd:Destroy()
			end
		end
		AUD.AudioWarmDone = true
	end)

	-- Staggered portrait warmup on the main Luau thread, a few rigs per frame.
	task.spawn(function()
		if AUD.WarmRosterPortraits then
			AUD.WarmRosterPortraits()
		else
			AUD.RosterWarmDone = true
		end
	end)

	loadingStatus.Text = "Warming up audio..."

	-- Wait for the shared modules and remotes.
	pnFolder:WaitForChild("Config")
	remotes:WaitForChild("StateUpdate")
	progress = 0.28

	-- Wait for the first server state, but never longer than 8 seconds.
	local waited = 0
	while state == nil and waited < 8 do
		task.wait(0.05)
		waited += 0.05
	end

	-- Hold the loading screen a bit longer (about 2.8s minimum) while preload finishes.
	-- Skip still leaves, and unfinished warmup keeps running in the background.
	local preloadDeadline = loadingStart + 6
	while not loadingSkipped and (os.clock() - loadingStart < 2.8 or ((not AUD.AudioWarmDone or not AUD.RosterWarmDone) and os.clock() < preloadDeadline)) do
		if not AUD.AudioWarmDone then
			loadingStatus.Text = "Warming up audio..."
			progress = math.min(0.45, progress + 0.012)
		elseif not AUD.RosterWarmDone then
			loadingStatus.Text = "Assembling choir roster..."
			progress = math.min(0.75, progress + 0.012)
		else
			loadingStatus.Text = "Setting the stage..."
			progress = math.min(0.95, progress + 0.012)
		end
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

--------------------------------------------------------------------------------
-- Settings panel, troop FX, and floating damage numbers
--------------------------------------------------------------------------------

;(function()
	local settings = AUD.Settings
	local RunSvc = RunService

	local function formatNumber(n: number): string
		local v = math.floor(n + 0.5)
		if v >= 1000000 then
			return string.format("%.1fM", v / 1000000)
		elseif v >= 10000 then
			return string.format("%.1fK", v / 1000)
		end
		return tostring(v)
	end
	AUD.FX.FormatNumber = formatNumber

	local function fxScale(): number
		return Config.FxScale(settings.Fx == true, settings.Quality)
	end

	-- The old floating Damage dealt badge left of the right column is gone:
	-- Total DMG now lives inside the selected-singer panel stats.

	-- Settings modal
	local overlay = frame({
		Name = "SettingsOverlay",
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Color3.fromRGB(8, 6, 4),
		BackgroundTransparency = 0.4,
		Visible = false,
		Active = true,
		ZIndex = 80,
	}, gui)
	AUD.AddModalBlocker(overlay, 80)
	local card = frame({
		Name = "SettingsCard",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(440, 444),
		BackgroundColor3 = Color3.fromRGB(30, 24, 34),
		ZIndex = 81,
	}, overlay)
	corner(card, 14)
	stroke(card, P.GoldMuted, 2)
	local settingsScale = Instance.new("UIScale")
	settingsScale.Name = "SettingsScale"
	settingsScale.Parent = card
	AUD.LayoutSettings = function()
		local cam = Workspace.CurrentCamera or camera
		if cam then
			local vp = cam.ViewportSize
			local area = AUD.ModalArea
			if area then
				settingsScale.Scale = math.min(1, (area.W - 24) / 440, (area.H - 24) / 444)
				card.Position = UDim2.fromOffset(area.X, area.Y)
			else
				settingsScale.Scale = math.min(1, (vp.X - 24) / 440, (vp.Y - 24) / 444)
			end
		end
	end
	AUD.LayoutSettings()
	label({
		Position = UDim2.fromOffset(0, 14),
		Size = UDim2.new(1, 0, 0, 36),
		Text = "Settings",
		Font = Enum.Font.GothamBold,
		TextSize = 32,
		TextColor3 = P.GoldLight,
		ZIndex = 82,
	}, card)
	local closeBtn = button({
		Name = "SettingsClose",
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -12, 0, 12),
		Size = UDim2.fromOffset(34, 34),
		BackgroundColor3 = P.Wine,
		Text = "X",
		TextSize = 18,
		ZIndex = 83,
	}, card)
	corner(closeBtn, 8)

	local function rowLabel(text: string, y: number)
		label({
			Position = UDim2.fromOffset(26, y),
			Size = UDim2.fromOffset(170, 36),
			Text = text,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextSize = 18,
			TextColor3 = P.Cream,
			ZIndex = 82,
		}, card)
	end

	-- FX On/Off toggle
	rowLabel("Visual FX", 66)
	local fxToggle = button({
		Name = "FxToggle",
		Position = UDim2.fromOffset(250, 66),
		Size = UDim2.fromOffset(164, 36),
		BackgroundColor3 = Color3.fromRGB(46, 122, 62),
		Text = "FX: On",
		TextSize = 17,
		ZIndex = 82,
	}, card)
	corner(fxToggle, 18)
	stroke(fxToggle, P.GoldMuted, 1)

	rowLabel("Full Details", 106)
	local detailsToggle = button({
		Name = "DetailsToggle",
		Position = UDim2.fromOffset(250, 106),
		Size = UDim2.fromOffset(164, 36),
		BackgroundColor3 = P.Wood,
		Text = "Details: Off",
		TextSize = 17,
		ZIndex = 82,
	}, card)
	corner(detailsToggle, 18)
	stroke(detailsToggle, P.GoldMuted, 1)

	-- Sliders
	local sliderRefresh: { () -> () } = {}
	local function makeSlider(name: string, title: string, y: number, get: () -> number, set: (number) -> ())
		rowLabel(title, y)
		local track = button({
			Name = name,
			Position = UDim2.fromOffset(206, y + 13),
			Size = UDim2.fromOffset(160, 10),
			BackgroundColor3 = Color3.fromRGB(18, 14, 20),
			Text = "",
			AutoButtonColor = false,
			ZIndex = 82,
		}, card)
		corner(track, 5)
		stroke(track, P.PanelEdge, 1)
		local fill = frame({
			Name = "Fill",
			Size = UDim2.fromScale(0.5, 1),
			BackgroundColor3 = P.Gold,
			ZIndex = 83,
		}, track)
		corner(fill, 5)
		local knob = frame({
			Name = "Knob",
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromOffset(22, 22),
			BackgroundColor3 = P.GoldLight,
			ZIndex = 84,
		}, track)
		corner(knob, 11)
		stroke(knob, P.Wood, 1)
		local pct = label({
			Name = name .. "Value",
			Position = UDim2.fromOffset(372, y),
			Size = UDim2.fromOffset(52, 36),
			Text = "50%",
			TextSize = 16,
			TextColor3 = P.GoldLight,
			ZIndex = 82,
		}, card)
		local dragging = false
		local function applyX(x: number)
			local w = track.AbsoluteSize.X
			if w <= 0 then
				return
			end
			local v = math.clamp((x - track.AbsolutePosition.X) / w, 0, 1)
			set(math.floor(v * 100 + 0.5) / 100)
		end
		track.InputBegan:Connect(function(input: InputObject)
			if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
				dragging = true
				applyX(input.Position.X)
			end
		end)
		UserInputService.InputChanged:Connect(function(input: InputObject)
			if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
				applyX(input.Position.X)
			end
		end)
		UserInputService.InputEnded:Connect(function(input: InputObject)
			if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
				dragging = false
			end
		end)
		table.insert(sliderRefresh, function()
			local v = math.clamp(get(), 0, 1)
			fill.Size = UDim2.fromScale(v, 1)
			knob.Position = UDim2.fromScale(v, 0.5)
			pct.Text = tostring(math.floor(v * 100 + 0.5)) .. "%"
		end)
	end

	makeSlider("MusicVolumeSlider", "Music Volume", 158, function()
		return AUD.MusicVolume
	end, function(v: number)
		AUD.MusicVolume = v
		AUD.ApplyVolumes()
		AUD.RefreshHud()
	end)
	makeSlider("MasterVolumeSlider", "Master Volume", 210, function()
		return AUD.MasterVolume
	end, function(v: number)
		AUD.MasterVolume = v
		AUD.ApplyVolumes()
		AUD.RefreshHud()
	end)

	-- Quality segmented selector
	rowLabel("Quality", 222)
	local qualityButtons: { [string]: TextButton } = {}
	local qualityOrder = { { Id = "High", Text = "High FX" }, { Id = "Medium", Text = "Medium FX" }, { Id = "Low", Text = "Low FX" } }
	for i, q in qualityOrder do
		local b = button({
			Name = "Quality" .. q.Id,
			Position = UDim2.fromOffset(26 + (i - 1) * 130, 262),
			Size = UDim2.fromOffset(124, 38),
			BackgroundColor3 = P.Wood,
			Text = q.Text,
			TextSize = 16,
			ZIndex = 82,
		}, card)
		corner(b, 8)
		stroke(b, P.GoldMuted, 1)
		qualityButtons[q.Id] = b
	end
	local matchActionsRow = frame({
		Name = "SettingsMatchActions",
		Position = UDim2.fromOffset(26, 314),
		Size = UDim2.fromOffset(388, 40),
		BackgroundTransparency = 1,
		ZIndex = 82,
	}, card)
	local settingsHome = button({
		Name = "SettingsHome",
		Position = UDim2.fromOffset(0, 0),
		Size = UDim2.fromOffset(122, 38),
		BackgroundColor3 = P.Wood,
		Text = "Home",
		TextSize = 16,
		ZIndex = 83,
	}, matchActionsRow)
	corner(settingsHome, 8)
	stroke(settingsHome, P.GoldMuted, 1)
	local settingsStages = button({
		Name = "SettingsStages",
		Position = UDim2.fromOffset(133, 0),
		Size = UDim2.fromOffset(122, 38),
		BackgroundColor3 = P.Wood,
		Text = "Stages",
		TextSize = 16,
		ZIndex = 83,
	}, matchActionsRow)
	corner(settingsStages, 8)
	stroke(settingsStages, P.GoldMuted, 1)
	local settingsRestart = button({
		Name = "SettingsRestart",
		Position = UDim2.fromOffset(266, 0),
		Size = UDim2.fromOffset(122, 38),
		BackgroundColor3 = P.Wine,
		Text = "Restart",
		TextSize = 16,
		ZIndex = 83,
	}, matchActionsRow)
	corner(settingsRestart, 8)
	stroke(settingsRestart, P.GoldMuted, 1)

	local muteRow = button({
		Name = "SettingsMute",
		Position = UDim2.fromOffset(26, 370),
		Size = UDim2.fromOffset(180, 40),
		BackgroundColor3 = P.Wood,
		Text = "Mute",
		TextSize = 17,
		ZIndex = 82,
	}, card)
	corner(muteRow, 8)
	stroke(muteRow, P.GoldMuted, 1)
	local doneBtn = button({
		Name = "SettingsDone",
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -26, 0, 370),
		Size = UDim2.fromOffset(180, 40),
		BackgroundColor3 = P.Crimson,
		Text = "Done",
		TextSize = 17,
		ZIndex = 82,
	}, card)
	corner(doneBtn, 8)
	stroke(doneBtn, P.GoldMuted, 1)

	-- Troop FX state
	local troopFx: { [Model]: any } = {}
	local floatFolder = Instance.new("Folder")
	floatFolder.Name = "ClientHitFx"
	floatFolder.Parent = Workspace
	local floats: { any } = {}
	local watchedNotes: { [Instance]: boolean } = {}

	local VOICE_COLORS: { [string]: Color3 } = {
		soprano = Color3.fromRGB(255, 170, 200),
		alto = Color3.fromRGB(255, 214, 120),
		tenor = Color3.fromRGB(140, 200, 255),
		bass = Color3.fromRGB(170, 150, 255),
	}

	local function voiceColor(voice: string?): Color3
		if voice and VOICE_COLORS[voice] then
			return VOICE_COLORS[voice]
		end
		local def = if voice then Config.Singers[voice] else nil
		if def and def.Color then
			return def.Color
		end
		return P.GoldLight
	end

	local watchedShots: { [Instance]: boolean } = {}
	local shotFx: { [BasePart]: { Trail: Trail?, Light: PointLight? } } = {}
	local hitBurstParts: { { Part: BasePart, Life: number } } = {}

	local function applyShotFx(part: BasePart)
		local fx = shotFx[part]
		if not fx then
			return
		end
		local on = settings.Fx == true
		local q = settings.Quality
		if fx.Trail then
			fx.Trail.Enabled = on and (q == "High" or q == "Medium")
			fx.Trail.Lifetime = if q == "High" then 0.24 else 0.13
			fx.Trail.WidthScale = if q == "High" then NumberSequence.new(1, 0) else NumberSequence.new(0.55, 0)
		end
		if fx.Light then
			fx.Light.Enabled = on and q == "High"
		end
	end

	local function applyWorldFx()
		local on = settings.Fx == true
		local q = settings.Quality
		local stageFolder = Workspace:FindFirstChild("Stage")
		if not stageFolder then
			return
		end
		-- TrackStartBeacon sparkles and light beam respond immediately to FX On/Off and Quality.
		local beacon = stageFolder:FindFirstChild("TrackStartBeacon")
		if beacon then
			for _, d in beacon:GetDescendants() do
				if d:IsA("Sparkles") then
					d.Enabled = on and (q == "High" or q == "Medium")
				elseif d:IsA("BasePart") and d.Name == "BeaconBeam" then
					d.Transparency = if not on then 1 elseif q == "High" then 0.65 elseif q == "Medium" then 0.8 else 0.88
				elseif d:IsA("PointLight") then
					d.Enabled = on
					d.Brightness = if q == "High" then 2.4 elseif q == "Medium" then 1.5 else 0.8
				end
			end
		end
		-- Banner landmark lights and sparkles follow FX On/Off and Quality too.
		local bannerFolder = stageFolder:FindFirstChild("BannerScenery")
		if bannerFolder then
			for _, d in bannerFolder:GetDescendants() do
				if d:GetAttribute("BannerFx") == true then
					if d:IsA("Sparkles") then
						d.Enabled = on and q == "High"
					elseif d:IsA("PointLight") then
						d.Enabled = on and q ~= "Low"
					end
				end
			end
		end
		-- Ability / splash rings in Effects folder hide cleanly when FX is Off.
		local fxF = stageFolder:FindFirstChild("Effects")
		if fxF then
			for _, d in fxF:GetChildren() do
				if d:IsA("BasePart") and (d:GetAttribute("FxRing") == true or d.Name == "Ring") then
					if not on then
						d.Transparency = 1
					end
				end
			end
		end
	end

	local function refreshTroopFx()
		local scale = fxScale()
		local on = settings.Fx == true
		local q = settings.Quality
		for _, fx in troopFx do
			fx.Emitter.Enabled = on and scale > 0
			fx.Emitter.Rate = if q == "High" then 8 elseif q == "Medium" then 4 else 1.5
			fx.Aura.Enabled = on and (q == "High" or q == "Medium")
			fx.Aura.Rate = if q == "High" then 4 else 2
		end
		for part in shotFx do
			if part.Parent then
				applyShotFx(part)
			else
				shotFx[part] = nil
			end
		end
		applyWorldFx()
	end

	local function clearFloats()
		for _, f in floats do
			f.Part:Destroy()
		end
		table.clear(floats)
	end

	local function refreshSettingsUi()
		local on = settings.Fx == true
		fxToggle.Text = if on then "FX: On" else "FX: Off"
		fxToggle.BackgroundColor3 = if on then Color3.fromRGB(46, 122, 62) else Color3.fromRGB(110, 50, 50)
		detailsToggle.Text = if settings.ShowDetails then "Details: On" else "Details: Off"
		detailsToggle.BackgroundColor3 = if settings.ShowDetails then Color3.fromRGB(46, 122, 62) else P.Wood
		for id, b in qualityButtons do
			b.BackgroundColor3 = if settings.Quality == id then P.Crimson else P.Wood
		end
		muteRow.Text = if muted then "Unmute All" else "Mute All"
		local inMatch = front.Mode == "play"
		matchActionsRow.Visible = inMatch
		for _, fn in sliderRefresh do
			fn()
		end
	end
	AUD.OnSettingsChanged = refreshSettingsUi

	local function applyFxSettings()
		refreshTroopFx()
		AUD.ApplyVolumes()
		if fxScale() <= 0 then
			clearFloats()
		end
		refreshSettingsUi()
	end

	fxToggle.Activated:Connect(function()
		settings.Fx = not settings.Fx
		applyFxSettings()
	end)
	detailsToggle.Activated:Connect(function()
		settings.ShowDetails = not settings.ShowDetails
		remote("SetShowDetails"):FireServer(settings.ShowDetails)
		refreshSettingsUi()
		refresh()
	end)
	for id, b in qualityButtons do
		b.Activated:Connect(function()
			settings.Quality = id
			applyFxSettings()
		end)
	end
	muteRow.Activated:Connect(function()
		toggleMute()
		refreshSettingsUi()
	end)

	local function setSettingsOpen(open: boolean)
		overlay.Visible = open
		AUD.SettingsOpen = open
		refreshSettingsUi()
	end
	AUD.ToggleSettings = function()
		setSettingsOpen(not overlay.Visible)
	end
	settingsHome.Activated:Connect(function()
		setSettingsOpen(false)
		if AUD.GoHome then
			AUD.GoHome()
		end
	end)
	settingsStages.Activated:Connect(function()
		setSettingsOpen(false)
		if AUD.OpenStages then
			AUD.OpenStages()
		end
	end)
	settingsRestart.Activated:Connect(function()
		setSettingsOpen(false)
		if AUD.RestartMatch then
			AUD.RestartMatch()
		end
	end)
	closeBtn.Activated:Connect(function()
		setSettingsOpen(false)
	end)
	doneBtn.Activated:Connect(function()
		setSettingsOpen(false)
	end)

	local function singersFolder(): Instance?
		local stage = Workspace:FindFirstChild("Stage")
		return if stage then stage:FindFirstChild("Singers") else nil
	end
	local function notesFolder(): Instance?
		local stage = Workspace:FindFirstChild("Stage")
		return if stage then stage:FindFirstChild("Notes") else nil
	end
	local function shotsFolder(): Instance?
		local stage = Workspace:FindFirstChild("Stage")
		return if stage then stage:FindFirstChild("Shots") else nil
	end

	local function spawnHitSparkle(at: Vector3, color: Color3)
		local scale = fxScale()
		if scale <= 0 then
			return
		end
		local q = settings.Quality
		local count = if q == "High" then 10 elseif q == "Medium" then 5 else 2
		local p = Instance.new("Part")
		p.Name = "HitSparkle"
		p.Size = Vector3.new(0.25, 0.25, 0.25)
		p.Transparency = 1
		p.Anchored = true
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.CastShadow = false
		p.CFrame = CFrame.new(at)
		p.Parent = floatFolder
		local em = Instance.new("ParticleEmitter")
		em.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		em.Color = ColorSequence.new(color, P.GoldLight)
		em.LightEmission = 0.9
		em.Size = NumberSequence.new(0.45, 0)
		em.Transparency = NumberSequence.new(0.1, 1)
		em.Lifetime = NumberRange.new(0.2, 0.42)
		em.Speed = NumberRange.new(3.5, 7.5)
		em.SpreadAngle = Vector2.new(180, 180)
		em.Rate = 0
		em.Parent = p
		em:Emit(count)
		table.insert(hitBurstParts, { Part = p, Life = 0.5 })
	end

	local function attachShotFx(inst: Instance)
		if watchedShots[inst] or not inst:IsA("BasePart") then
			return
		end
		watchedShots[inst] = true
		local voice = inst:GetAttribute("Voice") :: string?
		local color = voiceColor(voice)
		-- Play voice-specific musical attack SFX when the shot spawns.
		AUD.PlaySfx(AUD.Music.VoiceAttackSfx(voice), 0.72)
		local a0 = Instance.new("Attachment")
		a0.Position = Vector3.new(0, 0.28, 0)
		a0.Parent = inst
		local a1 = Instance.new("Attachment")
		a1.Position = Vector3.new(0, -0.28, 0)
		a1.Parent = inst
		local trail = Instance.new("Trail")
		trail.Name = "ShotTrail"
		trail.Attachment0 = a0
		trail.Attachment1 = a1
		trail.Color = ColorSequence.new(color, P.GoldLight)
		trail.LightEmission = 0.85
		trail.Transparency = NumberSequence.new(0.15, 1)
		trail.MinLength = 0.05
		trail.Parent = inst
		local light = Instance.new("PointLight")
		light.Name = "ShotLight"
		light.Color = color
		light.Range = 5.5
		light.Brightness = 1.6
		light.Parent = inst
		shotFx[inst] = { Trail = trail, Light = light }
		applyShotFx(inst)
	end

	local function attachTroopFx(model: Model)
		if troopFx[model] then
			return
		end
		local root = model.PrimaryPart or model:FindFirstChildWhichIsA("BasePart")
		if not root then
			return
		end
		local anchor = Instance.new("Part")
		anchor.Name = "TroopFxAnchor"
		anchor.Size = Vector3.new(0.4, 0.4, 0.4)
		anchor.Transparency = 1
		anchor.Anchored = true
		anchor.CanCollide = false
		anchor.CanQuery = false
		anchor.CanTouch = false
		anchor.CastShadow = false
		anchor.CFrame = CFrame.new(root.Position + Vector3.new(0, 4.2, 0))
		anchor.Parent = model
		local color = voiceColor(model:GetAttribute("Voice") :: string?)
		local emitter = Instance.new("ParticleEmitter")
		emitter.Name = "TroopNotes"
		emitter.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		emitter.Color = ColorSequence.new(color, P.GoldLight)
		emitter.LightEmission = 0.8
		emitter.Size = NumberSequence.new(0.45, 0.05)
		emitter.Transparency = NumberSequence.new(0.15, 1)
		emitter.Lifetime = NumberRange.new(1.1, 1.6)
		emitter.Speed = NumberRange.new(0.8, 1.4)
		emitter.SpreadAngle = Vector2.new(25, 25)
		emitter.Acceleration = Vector3.new(0, 1.2, 0)
		emitter.Rate = 5
		emitter.Parent = anchor
		local aura = Instance.new("ParticleEmitter")
		aura.Name = "TroopAura"
		aura.Texture = "rbxasset://textures/particles/smoke_main.dds"
		aura.Color = ColorSequence.new(color)
		aura.LightEmission = 0.6
		aura.Size = NumberSequence.new(1.6, 2.4)
		aura.Transparency = NumberSequence.new(0.75, 1)
		aura.Lifetime = NumberRange.new(0.8, 1.2)
		aura.Speed = NumberRange.new(0.1, 0.3)
		aura.Rate = 3
		aura.Parent = anchor
		troopFx[model] = { Emitter = emitter, Aura = aura, Anchor = anchor }
		if front.Mode == "play" then
			AUD.PlaySfx("place", 0.75)
		end
		refreshTroopFx()
	end

	local function burst(model: Model)
		local fx = troopFx[model]
		local scale = fxScale()
		if not fx or scale <= 0 then
			return
		end
		fx.Emitter:Emit(math.max(1, math.floor(8 * scale + 0.5)))
	end

	local function spawnFloat(at: Vector3, text: string, color: Color3, big: boolean?)
		local cap = Config.FxFloatCap(settings.Fx == true, settings.Quality)
		if cap <= 0 then
			return
		end
		while #floats >= cap do
			floats[1].Part:Destroy()
			table.remove(floats, 1)
		end
		local anchor = Instance.new("Part")
		anchor.Name = "HitNumber"
		anchor.Size = Vector3.new(0.2, 0.2, 0.2)
		anchor.Transparency = 1
		anchor.Anchored = true
		anchor.CanCollide = false
		anchor.CanQuery = false
		anchor.CanTouch = false
		anchor.CastShadow = false
		anchor.Position = at
		anchor.Parent = floatFolder
		local bg = Instance.new("BillboardGui")
		bg.Size = UDim2.fromOffset(if big then 90 else 64, if big then 34 else 26)
		bg.AlwaysOnTop = true
		bg.LightInfluence = 0
		bg.Parent = anchor
		local t = Instance.new("TextLabel")
		t.Size = UDim2.fromScale(1, 1)
		t.BackgroundTransparency = 1
		t.Font = Enum.Font.GothamBold
		t.TextScaled = true
		t.TextColor3 = color
		t.TextStrokeColor3 = Color3.fromRGB(20, 12, 8)
		t.TextStrokeTransparency = 0.2
		t.Text = text
		t.Parent = bg
		table.insert(floats, { Part = anchor, Life = 0.8 })
	end

	local function troopById(id: number): Model?
		local folder = singersFolder()
		if not folder or id == 0 then
			return nil
		end
		for _, m in folder:GetChildren() do
			if m:IsA("Model") and m:GetAttribute("SingerId") == id then
				return m
			end
		end
		return nil
	end

	local function watchNote(model: Instance)
		if watchedNotes[model] or not model:IsA("Model") then
			return
		end
		watchedNotes[model] = true
		model:GetAttributeChangedSignal("HitSeq"):Connect(function()
			local dealt = tonumber(model:GetAttribute("LastHit")) or 0
			if dealt <= 0 then
				return
			end
			local root = model.PrimaryPart or model:FindFirstChildWhichIsA("BasePart")
			local by = tonumber(model:GetAttribute("HitBy")) or 0
			local troop = troopById(by)
			if root then
				local shown = if dealt >= 10 then tostring(math.floor(dealt + 0.5)) else tostring(math.floor(dealt * 10 + 0.5) / 10)
				spawnFloat(root.Position + Vector3.new(0, 3.4, 0), "-" .. shown, Color3.fromRGB(255, 236, 170), dealt >= 25)
				local hitCol = if troop then voiceColor(troop:GetAttribute("Voice") :: string?) else P.GoldLight
				spawnHitSparkle(root.Position + Vector3.new(0, 1.4, 0), hitCol)
				AUD.PlaySfx("hit", 0.4)
			end
			if troop then
				burst(troop)
			end
		end)
	end

	local overhead = Instance.new("Part")
	overhead.Name = "TroopDamageAnchor"
	overhead.Size = Vector3.new(0.2, 0.2, 0.2)
	overhead.Transparency = 1
	overhead.Anchored = true
	overhead.CanCollide = false
	overhead.CanQuery = false
	overhead.CanTouch = false
	overhead.Parent = floatFolder
	local overheadGui = Instance.new("BillboardGui")
	overheadGui.Name = "TroopDamage"
	overheadGui.Size = UDim2.fromOffset(110, 26)
	overheadGui.AlwaysOnTop = true
	overheadGui.LightInfluence = 0
	overheadGui.Enabled = false
	overheadGui.Parent = overhead
	local overheadText = Instance.new("TextLabel")
	overheadText.Size = UDim2.fromScale(1, 1)
	overheadText.BackgroundColor3 = Color3.fromRGB(22, 15, 10)
	overheadText.BackgroundTransparency = 0.25
	overheadText.Font = Enum.Font.GothamBold
	overheadText.TextScaled = true
	overheadText.TextColor3 = P.GoldLight
	overheadText.Text = ""
	overheadText.Parent = overheadGui
	corner(overheadText, 6)

	local scanClock = 0
	RunSvc.Heartbeat:Connect(function(dt: number)
		for i = #floats, 1, -1 do
			local f = floats[i]
			f.Life -= dt
			if f.Life <= 0 or not f.Part.Parent then
				f.Part:Destroy()
				table.remove(floats, i)
			else
				f.Part.Position += Vector3.new(0, dt * 2.4, 0)
			end
		end
		for i = #hitBurstParts, 1, -1 do
			local hb = hitBurstParts[i]
			hb.Life -= dt
			if hb.Life <= 0 or not hb.Part.Parent then
				hb.Part:Destroy()
				table.remove(hitBurstParts, i)
			end
		end
		local shf = shotsFolder()
		if shf then
			for _, p in shf:GetChildren() do
				attachShotFx(p)
			end
		end
		for p in watchedShots do
			if not p.Parent then
				watchedShots[p] = nil
				shotFx[p :: any] = nil
			end
		end
		for model, fx in troopFx do
			if not model.Parent then
				troopFx[model] = nil
			elseif model.PrimaryPart then
				fx.Anchor.CFrame = CFrame.new(model.PrimaryPart.Position + Vector3.new(0, 4.2, 0))
			end
		end
		scanClock += dt
		if scanClock >= 0.25 then
			scanClock = 0
			local sf = singersFolder()
			if sf then
				for _, m in sf:GetChildren() do
					if m:IsA("Model") then
						attachTroopFx(m)
					end
				end
			end
			local nf = notesFolder()
			if nf then
				for _, m in nf:GetChildren() do
					watchNote(m)
				end
			end
			for m in watchedNotes do
				if not m.Parent then
					watchedNotes[m] = nil
				end
			end
			applyWorldFx()
		end
		-- Per-hit attack damage (DMG N) above every placed troop, live with upgrades and buffs.
		local folder = singersFolder()
		local live: { [number]: boolean } = {}
		if folder and state and state.Singers and front.Mode == "play" then
			for _, sg in state.Singers do
				local troop = troopById(sg.Id)
				local root = if troop then (troop.PrimaryPart or troop:FindFirstChildWhichIsA("BasePart")) else nil
				if root then
					live[sg.Id] = true
					local tag = AUD.FX.TroopDmg[sg.Id]
					if not tag or not tag.Parent then
						local anchor = Instance.new("Part")
						anchor.Name = "TroopDmgAnchor"
						anchor.Anchored = true
						anchor.CanCollide = false
						anchor.CanQuery = false
						anchor.Transparency = 1
						anchor.Size = Vector3.new(0.2, 0.2, 0.2)
						anchor.Parent = folder
						local bg = overheadGui:Clone()
						bg.Name = "TroopDamage"
											bg.Size = UDim2.fromOffset(84, 34)
						bg.Enabled = true
						bg.Parent = anchor
						local t = bg:FindFirstChildWhichIsA("TextLabel")
						if t then
							t.TextScaled = false
							t.TextSize = 16
												t.AnchorPoint = Vector2.new(0.5, 1)
												t.Position = UDim2.new(0.5, 0, 1, -2)
												t.Size = UDim2.new(1, -4, 0, 18)
						end
						AUD.FX.TroopDmg[sg.Id] = anchor
						tag = anchor
					end
					tag.Position = root.Position + Vector3.new(0, 5.6, 0)
					local guiTag = tag:FindFirstChild("TroopDamage")
					local text = if guiTag then guiTag:FindFirstChildWhichIsA("TextLabel") else nil
					if text then
						local perHit = (sg.Damage or 0) * (sg.DamageMult or 1) * (sg.RankMult or 1)
						text.Text = "DMG " .. tostring(math.floor(perHit * 10 + 0.5) / 10)
						text.TextColor3 = if sg.Id == AUD.FX.SelectedId then P.GoldLight else P.Cream
						local buffRow = guiTag:FindFirstChild("AppliedBuffs")
						if not buffRow then
							buffRow = Instance.new("Frame")
							buffRow.Name = "AppliedBuffs"
							buffRow.AnchorPoint = Vector2.new(0.5, 0)
							buffRow.Position = UDim2.fromScale(0.5, 0)
							buffRow.Size = UDim2.fromOffset(84, 14)
							buffRow.BackgroundTransparency = 1
							buffRow.ZIndex = 2
							buffRow.Parent = guiTag
							local layout = Instance.new("UIListLayout")
							layout.FillDirection = Enum.FillDirection.Horizontal
							layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
							layout.VerticalAlignment = Enum.VerticalAlignment.Center
							layout.Padding = UDim.new(0, 2)
							layout.Parent = buffRow
						end
						for _, child in buffRow:GetChildren() do
							if child:IsA("TextLabel") then
								child:Destroy()
							end
						end
						local activeBuffs = sg.AppliedBuffs or {}
						for _, activeBuff in activeBuffs do
							local source = Config.Singers[activeBuff.SourceVoice]
							local sourceInitial = if source then string.sub(source.Name, 1, 1) else "?"
							local symbol = if activeBuff.Type == "damage" then "\u{2191}\u{1F3A4}"
								elseif activeBuff.Type == "speed" then "\u{2191}\u{1F50A}"
								elseif activeBuff.Type == "gold" then "$"
								else "\u{2191}"
							local icon = Instance.new("TextLabel")
							icon.Size = UDim2.fromOffset(18, 14)
							icon.BackgroundTransparency = 1
							icon.Font = Enum.Font.GothamBold
							icon.Text = symbol .. sourceInitial
							icon.TextSize = 10
							icon.TextColor3 = if activeBuff.Type == "gold" then P.GoldLight else P.LeafLight
							icon.ZIndex = 3
							icon.Parent = buffRow
						end
						buffRow.Visible = #activeBuffs > 0
					end
				end
			end
		end
		for id, tag in AUD.FX.TroopDmg do
			if not live[id] or not tag.Parent then
				tag:Destroy()
				AUD.FX.TroopDmg[id] = nil
			end
		end
		overheadGui.Enabled = false
	end)

	refreshSettingsUi()
	;(function()
	-- Top bar fitting: shrink slot contents proportionally when the viewport is
	-- too narrow for both groups, so slots never overlap.
	AUD.FitTopBars = function()
		local L = AUD.HudLayout
		if not L then
			return
		end
		local ts = L.TopScale
		AUD.MatchLeft.Position = UDim2.fromOffset(L.Stats.X / ts, 0)
		AUD.MatchLeft.Size = UDim2.new(0, math.ceil(L.Stats.W / ts) + 1, 1, 0)
		AUD.MatchRight.Position = UDim2.fromOffset((L.Actions.X + L.Actions.W) / ts, 0)
		AUD.MatchRight.Size = UDim2.new(0, math.ceil(L.Actions.W / ts) + 1, 1, 0)
		for _, row in { AUD.MatchLeft, AUD.MatchRight } do
			local list = row:FindFirstChildOfClass("UIListLayout")
			if list then
				list.Padding = UDim.new(0, L.Gap)
			end
			for _, child in row:GetChildren() do
				if child:IsA("GuiObject") then
					local w = L.PillW
					if child.Name == "Stage" then
						w = math.max(1, L.StageW)
					elseif child.Name == "MatchGuide" then
						w = L.GuideW
					elseif child.Name == "Settings" then
						w = L.SettingsW
					end
					child.Size = UDim2.fromOffset(w, if L.Compact then 44 else 36)
				end
			end
		end

		if AUD.HomeLeft and AUD.HomeRight then
			local hm = L.Home
			local bases: { [string]: number } = {
				HomeTitle = 220, HomeSettings = 92, HomeTickets = 130,
				HomeUnlocked = 150, HomeBuyTickets = 40, HomeGuide = 84,
			}
			for _, row in { AUD.HomeLeft, AUD.HomeRight } do
				local list = row:FindFirstChildOfClass("UIListLayout")
				if list then
					list.Padding = UDim.new(0, math.max(4, math.floor(8 * hm.Fit + 0.5)))
				end
				for _, child in row:GetChildren() do
					if child:IsA("GuiObject") then
						local base = bases[child.Name] or 38
						local w = math.floor(base * hm.Fit + 0.5)
						local h = 36
						if child.Name == "HomeTitle" then
							h = if L.Compact then hm.H else 58
						elseif bases[child.Name] == nil then
							h = 38
						end
						if L.Compact and child:IsA("TextButton") then
							w = math.max(44, w)
							h = 44
						end
						child.Size = UDim2.fromOffset(w, h)
					end
				end
			end
		end
	end
	AUD.FitTopBars()
	if camera then
		camera:GetPropertyChangedSignal("ViewportSize"):Connect(AUD.FitTopBars)
	end

	end)()
end)()

-- Cosmetics shop preview: ShopProfile fires this BindableEvent with a theme id.
task.spawn(function()
	local preview = gui:WaitForChild("PreviewSfxTheme", 30)
	if preview and preview:IsA("BindableEvent") then
		preview.Event:Connect(function(themeId)
			if typeof(themeId) == "string" and AUD.PreviewSfxTheme then
				AUD.PreviewSfxTheme(themeId)
			end
		end)
	end
end)

local hubRefreshEvent = Instance.new("BindableEvent")
hubRefreshEvent.Name = "RefreshHomeHub"
hubRefreshEvent.Parent = gui
hubRefreshEvent.Event:Connect(function()
	if AUD.RefreshHomeHub then
		AUD.RefreshHomeHub()
	end
end)

-- 3D Home Hub: click or tap a station prop, and hover to highlight it.
UserInputService.InputBegan:Connect(function(input, processed)
	if processed or front.Mode ~= "home" or modalOpen() then
		return
	end
	if input.UserInputType ~= Enum.UserInputType.MouseButton1 and input.UserInputType ~= Enum.UserInputType.Touch then
		return
	end
	if not AUD.HubRaycast then
		return
	end
	local id = AUD.HubRaycast(Vector2.new(input.Position.X, input.Position.Y))
	if id then
		AUD.ActivateHubStation(id)
	end
end)
UserInputService.InputChanged:Connect(function(input)
	if input.UserInputType ~= Enum.UserInputType.MouseMovement or not AUD.HubRaycast then
		return
	end
	if front.Mode ~= "home" or modalOpen() then
		AUD.SetHubHover(nil)
		return
	end
	AUD.SetHubHover(AUD.HubRaycast(Vector2.new(input.Position.X, input.Position.Y)))
end)

--------------------------------------------------------------------------------
-- Badge earned notifications
--------------------------------------------------------------------------------
;(function()
	-- BEGIN badge toast queue
	local function newBadgeQueue(show: (any) -> (), hide: () -> ()): any
		local Q: any = { Items = {}, Current = nil, Elapsed = 0, Seen = {}, Hold = 4, Fade = 0.2 }
		function Q.next()
			Q.Current = table.remove(Q.Items, 1)
			Q.Elapsed = 0
			if Q.Current then
				show(Q.Current)
			else
				hide()
			end
		end
		function Q.push(payload: any, ready: boolean)
			if typeof(payload) ~= "table" or typeof(payload.Key) ~= "string" or Q.Seen[payload.Key] then
				return false
			end
			Q.Seen[payload.Key] = true
			table.insert(Q.Items, payload)
			if ready and Q.Current == nil then
				Q.next()
			end
			return true
		end
		function Q.dismiss()
			if Q.Current ~= nil then
				Q.next()
			end
		end
		function Q.step(dt: number, ready: boolean)
			if Q.Current == nil then
				if ready and #Q.Items > 0 then
					Q.next()
				end
				return
			end
			Q.Elapsed += dt
			if Q.Elapsed >= Q.Hold + Q.Fade * 2 then
				Q.next()
			end
		end
		return Q
	end
	-- END badge toast queue

	local W, H = 460, 76
	local toast = button({
		Name = "BadgeEarnedToast",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 66),
		Size = UDim2.fromOffset(W, H),
		BackgroundColor3 = INK_PANEL,
		BackgroundTransparency = 0,
		AutomaticSize = Enum.AutomaticSize.None,
		Text = "",
		AutoButtonColor = false,
		Active = true,
		Visible = false,
		ZIndex = 100,
	}, gui)
	AUD.BadgeToast = toast
	corner(toast, 10)
	local edge = stroke(toast, P.GoldLight, 2)
	local uiScale = Instance.new("UIScale")
	uiScale.Name = "BadgeToastScale"
	uiScale.Parent = toast

	local iconHolder = frame({
		Name = "BadgeIconHolder",
		Position = UDim2.fromOffset(10, 14),
		Size = UDim2.fromOffset(48, 48),
		BackgroundColor3 = P.Wine,
		ZIndex = 101,
	}, toast)
	corner(iconHolder, 24)

	-- Drawn placeholder, so it does not depend on a music glyph in the font.
	local noteHead = frame({
		Name = "NoteHead",
		Position = UDim2.fromOffset(13, 28),
		Size = UDim2.fromOffset(14, 10),
		BackgroundColor3 = P.GoldLight,
		ZIndex = 102,
	}, iconHolder)
	corner(noteHead, 5)
	frame({
		Name = "NoteStem",
		Position = UDim2.fromOffset(23, 11),
		Size = UDim2.fromOffset(4, 23),
		BackgroundColor3 = P.GoldLight,
		ZIndex = 102,
	}, iconHolder)
	frame({
		Name = "NoteFlag",
		Position = UDim2.fromOffset(23, 11),
		Size = UDim2.fromOffset(12, 6),
		BackgroundColor3 = P.GoldLight,
		ZIndex = 102,
	}, iconHolder)

	local icon = Instance.new("ImageLabel")
	icon.Name = "BadgeIcon"
	icon.Size = UDim2.fromScale(1, 1)
	icon.BackgroundTransparency = 1
	icon.BorderSizePixel = 0
	icon.ScaleType = Enum.ScaleType.Fit
	icon.ZIndex = 103
	icon.Parent = iconHolder
	corner(icon, 24)

	local function textLine(name: string, y: number, h: number, size: number, font: typeof(Enum.Font.Gotham), color: Color3): TextLabel
		return label({
			Name = name,
			Position = UDim2.fromOffset(66, y),
			Size = UDim2.new(1, -76, 0, h),
			Text = "",
			TextSize = size,
			Font = font,
			TextColor3 = color,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextTruncate = Enum.TextTruncate.AtEnd,
			TextWrapped = false,
			ClipsDescendants = true,
			ZIndex = 101,
		}, toast)
	end
	textLine("BadgeEarnedLabel", 4, 18, 14, Enum.Font.GothamBold, P.GoldLight).Text = "Badge earned"
	local nameLabel = textLine("BadgeName", 23, 24, 18, Enum.Font.GothamBold, P.Cream)
	local descLabel = textLine("BadgeDescription", 48, 22, 15, Enum.Font.Gotham, P.CreamSoft)

	local fades: { { Object: any, Property: string, Base: number } } = {
		{ Object = toast, Property = "BackgroundTransparency", Base = 0 },
		{ Object = edge, Property = "Transparency", Base = 0 },
	}
	for _, d in toast:GetDescendants() do
		if d:IsA("TextLabel") then
			table.insert(fades, { Object = d, Property = "TextTransparency", Base = 0 })
		elseif d:IsA("ImageLabel") then
			table.insert(fades, { Object = d, Property = "ImageTransparency", Base = 0 })
		elseif d:IsA("Frame") then
			table.insert(fades, { Object = d, Property = "BackgroundTransparency", Base = d.BackgroundTransparency })
		end
	end

	local targetX, targetY = 0, 66
	local slide = 0
	local function setPosition()
		toast.Position = UDim2.fromOffset(targetX, targetY + slide)
	end

	AUD.LayoutBadgeToast = function()
		local L = AUD.HudLayout
		if not L then
			return
		end
		-- Top-center of the play area, left of the shop sidebar.
		local left = L.SafeLeft
		local right = L.Column.X
		local available = math.max(1, right - left - 16)
		-- Use the same readable scale as the shop sidebar on small phones.
		local scale = L.ColumnScale or L.Scale
		scale = math.min(scale, available / W)
		local width, height = W * scale, H * scale
		local x = math.clamp(L.BoardCenter - width / 2, left + 8, math.max(left + 8, right - 8 - width))
		local top = math.max(L.ContentTop, L.Top.Y + L.Top.H)
		if front.Mode == "home" then
			top = math.max(top, L.Home.Y + L.Home.H)
		end
		local y = top + 8

		-- Stay below any temporary notice that already occupies the top of the board.
		local s = L.Scale
		local obstacles = {
			{ Object = DF.HUD2 and DF.HUD2.BossBar, Y = L.ContentTop + math.floor(8 * s), H = 40 * s },
			{ Object = toastLabel, Y = L.ContentTop + math.floor(136 * s), H = 34 * s },
			{ Object = waveBanner, Y = L.ContentTop + math.floor(140 * s), H = 40 * s },
		}
		for _ = 1, #obstacles do
			local moved = false
			for _, o in obstacles do
				if o.Object and o.Object.Visible and y < o.Y + o.H + 4 and y + height + 4 > o.Y then
					y = o.Y + o.H + 6
					moved = true
				end
			end
			if not moved then
				break
			end
		end
		y = math.min(y, math.max(top + 8, L.SafeBottom - height - 8))
		uiScale.Scale = scale
		targetX = x + width / 2
		targetY = y
		setPosition()
	end

	local reduced = false
	local function render(alpha: number)
		for _, f in fades do
			f.Object[f.Property] = 1 - (1 - f.Base) * alpha
		end
		slide = if reduced then 0 else math.floor((1 - alpha) * 8 + 0.5)
		setPosition()
	end

	local function ready(): boolean
		return loadingDone and not loadingGui.Enabled and AUD.HudLayout ~= nil
	end

	local queue: any = nil
	queue = newBadgeQueue(function(payload: any)
		nameLabel.Text = if typeof(payload.Name) == "string" then payload.Name else ""
		local description = if typeof(payload.Description) == "string" then payload.Description else ""
		descLabel.Text = string.gsub(description, "[%c]+", " ")
		local id = payload.IconImageId
		if typeof(id) == "number" and id > 0 and id < math.huge then
			icon.Image = "rbxassetid://" .. string.format("%.0f", id)
			icon.Visible = true
		else
			icon.Image = ""
			icon.Visible = false
		end
		reduced = false
		pcall(function()
			reduced = GuiService.ReducedMotionEnabled == true
		end)
		AUD.LayoutBadgeToast()
		render(if reduced then 1 else 0)
		toast.Visible = true
		AUD.PlaySfx("upgrade", 0.4)
	end, function()
		toast.Visible = false
	end)

	toast.Activated:Connect(function()
		queue.dismiss()
	end)


	RunService.Heartbeat:Connect(function(dt: number)
		local wasEmpty = queue.Current == nil
		queue.step(dt, ready())
		if queue.Current ~= nil then
			if wasEmpty then
				return
			end
			AUD.LayoutBadgeToast()
			local t = queue.Elapsed
			local alpha = 1
			if not reduced then
				if t < queue.Fade then
					alpha = math.clamp(t / queue.Fade, 0, 1)
				elseif t > queue.Fade + queue.Hold then
					alpha = math.clamp(1 - (t - queue.Fade - queue.Hold) / queue.Fade, 0, 1)
				end
			end
			render(alpha)
		end
	end)

	task.spawn(function()
		local event = remote("BadgeEarned")
		event.OnClientEvent:Connect(function(key: any, payload: any)
			if typeof(key) ~= "string" or typeof(payload) ~= "table" or payload.Key ~= key then
				return
			end
			queue.push(payload, ready())
		end)
		event:FireServer("Ready")
	end)
end)()

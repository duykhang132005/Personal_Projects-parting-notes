-- Choir Andy companion dialogue for the tutorial stages. Separate script to stay clear of GameClient local limits.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local pnFolder = ReplicatedStorage:WaitForChild("PartingNotes")
local Config = require(pnFolder:WaitForChild("Config"))
local SingerModels = require(pnFolder:WaitForChild("SingerModels"))
local P = Config.Palette
local player = Players.LocalPlayer
local camera = workspace.CurrentCamera
workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(function()
	camera = workspace.CurrentCamera
end)
local remotes = ReplicatedStorage:WaitForChild("Remotes")
local gui = player:WaitForChild("PlayerGui"):WaitForChild("PartingNotesHud") :: ScreenGui
local DIALOGUE = Config.TutorialDialogue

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

-- Bottom-center panel. Active = false so clicks pass through to the board; only its buttons take input.
local panel = mk("Frame", {
	Name = "TutorialGuidePanel",
	AnchorPoint = Vector2.new(0.5, 1),
	Position = UDim2.new(0.5, 0, 1, -16),
	Size = UDim2.fromOffset(620, 150),
	BackgroundColor3 = Color3.fromRGB(38, 26, 18),
	BackgroundTransparency = 0.04,
	Visible = false,
	Active = true,
	ZIndex = 45,
}, gui)
corner(panel, 14)
stroke(panel, P.GoldLight, 2)
local panelScale = Instance.new("UIScale")
panelScale.Parent = panel
local function layoutPanel()
	if camera then
		panelScale.Scale = math.min(1, (camera.ViewportSize.X - 24) / 620)
	end
end
layoutPanel()
if camera then
	camera:GetPropertyChangedSignal("ViewportSize"):Connect(layoutPanel)
end

-- Framed 3D splash portrait of Choir Andy.
local portraitFrame = mk("Frame", {
	Name = "AndyPortraitFrame",
	Position = UDim2.fromOffset(10, 10),
	Size = UDim2.fromOffset(120, 130),
	BackgroundColor3 = Color3.fromRGB(58, 40, 28),
	ZIndex = 46,
}, panel)
corner(portraitFrame, 10)
stroke(portraitFrame, P.GoldLight, 2)
local view = Instance.new("ViewportFrame")
view.Name = "AndyPortrait3D"
view.Position = UDim2.fromOffset(3, 3)
view.Size = UDim2.new(1, -6, 1, -6)
view.BackgroundColor3 = Color3.fromRGB(30, 20, 14)
view.Ambient = Color3.fromRGB(200, 175, 140)
view.LightColor = Color3.fromRGB(255, 226, 180)
view.LightDirection = Vector3.new(-0.6, -1, -0.8)
view.ZIndex = 47
view.Parent = portraitFrame
corner(view, 8)
local rim = mk("Frame", {
	Name = "AndyGoldenRim",
	AnchorPoint = Vector2.new(1, 0),
	Position = UDim2.new(1, -6, 0, 6),
	Size = UDim2.new(0, 4, 1, -12),
	BackgroundColor3 = P.GoldLight,
	BackgroundTransparency = 0.25,
	ZIndex = 48,
}, portraitFrame)
corner(rim, 2)

local andyRig: any = nil
local worldModel = Instance.new("WorldModel")
worldModel.Name = "AndyPortraitWorld"
worldModel.Parent = view
local cam = Instance.new("Camera")
cam.FieldOfView = 28
cam.Parent = view
view.CurrentCamera = cam
local okRig = pcall(function()
	andyRig = SingerModels.Create("andy")
	local model: Model = andyRig.Model
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			d.Anchored = true
		end
	end
	model.Parent = worldModel
	SingerModels.PlaceAt(andyRig, Vector3.zero, 0)
	local cf, size = model:GetBoundingBox()
	-- Frame the upper body and head.
	local focus = cf.Position + Vector3.new(0, size.Y * 0.18, 0)
	local dist = (size.Y * 0.42) / math.tan(math.rad(cam.FieldOfView / 2)) + 0.6
	cam.CFrame = CFrame.lookAt(focus + Vector3.new(0, 0, -dist), focus)
end)
if not okRig then
	andyRig = nil
end

mk("TextLabel", {
	Name = "AndyNameplate",
	Position = UDim2.fromOffset(142, 10),
	Size = UDim2.fromOffset(130, 26),
	Text = DIALOGUE.Speaker,
	TextXAlignment = Enum.TextXAlignment.Left,
	Font = Enum.Font.GothamBold,
	TextSize = 22,
	TextColor3 = P.GoldLight,
	ZIndex = 46,
}, panel)
local badge = mk("TextLabel", {
	Name = "AndyBadge",
	Position = UDim2.fromOffset(272, 13),
	Size = UDim2.fromOffset(124, 20),
	BackgroundTransparency = 0.2,
	BackgroundColor3 = Color3.fromRGB(28, 46, 84),
	Text = DIALOGUE.Badge,
	TextSize = 14,
	TextColor3 = P.Cream,
	ZIndex = 46,
}, panel)
corner(badge, 8)
local dialogueText = mk("TextLabel", {
	Name = "AndyDialogueText",
	Position = UDim2.fromOffset(142, 40),
	Size = UDim2.new(1, -154, 0, 62),
	Text = "",
	TextWrapped = true,
	TextXAlignment = Enum.TextXAlignment.Left,
	TextYAlignment = Enum.TextYAlignment.Top,
	Font = Enum.Font.Gotham,
	TextSize = 16,
	TextColor3 = P.Cream,
	ZIndex = 46,
}, panel)
local nextButton = mk("TextButton", {
	Name = "AndyNext",
	AnchorPoint = Vector2.new(1, 1),
	Position = UDim2.new(1, -12, 1, -10),
	Size = UDim2.fromOffset(104, 34),
	BackgroundColor3 = P.Crimson,
	Text = "Next",
	TextSize = 16,
	ZIndex = 47,
}, panel)
corner(nextButton, 8)
stroke(nextButton, P.GoldLight, 1)
local skipButton = mk("TextButton", {
	Name = "AndySkip",
	AnchorPoint = Vector2.new(1, 1),
	Position = UDim2.new(1, -124, 1, -10),
	Size = UDim2.fromOffset(80, 34),
	BackgroundColor3 = P.Wood,
	Text = "Skip",
	TextSize = 16,
	ZIndex = 47,
}, panel)
corner(skipButton, 8)

local lines: { string } = {}
local lineIndex = 1
local currentKey: string? = nil
local dismissed: { [string]: boolean } = {}

local function showLine()
	dialogueText.Text = lines[lineIndex] or ""
	nextButton.Text = if lineIndex >= #lines then "Got it" else "Next"
end
local function syncAndyOpen()
	gui:SetAttribute("AndyGuideOpen", panel.Visible)
end
panel:GetPropertyChangedSignal("Visible"):Connect(syncAndyOpen)

local function hide()
	panel.Visible = false
	currentKey = nil
	syncAndyOpen()
	local refreshHub = gui:FindFirstChild("RefreshHomeHub")
	if refreshHub and refreshHub:IsA("BindableEvent") then
		refreshHub:Fire()
	end
end
local function startBeat(key: string, beatLines: { string }?)
	if not beatLines or #beatLines == 0 or dismissed[key] then
		return
	end
	currentKey = key
	lines = beatLines
	lineIndex = 1
	showLine()
	panel.Visible = true
end
nextButton.Activated:Connect(function()
	if lineIndex < #lines then
		lineIndex += 1
		showLine()
	else
		if currentKey then
			dismissed[currentKey] = true
		end
		hide()
	end
end)
skipButton.Activated:Connect(function()
	if currentKey then
		dismissed[currentKey] = true
	end
	hide()
end)

local function overlayVisible(name: string): boolean
	local o = gui:FindFirstChild(name, true)
	return o ~= nil and o:IsA("GuiObject") and o.Visible
end

local lastState: any = nil
local function frontMode(): string
	local m = gui:GetAttribute("FrontMode")
	return if typeof(m) == "string" then m else ""
end
local function anyModalBlocking(): boolean
	return overlayVisible("StagesOverlay")
		or overlayVisible("SettingsOverlay")
		or overlayVisible("GuideOverlay")
		or overlayVisible("AuditionsOverlay")
		or overlayVisible("DictionaryOverlay")
		or overlayVisible("TicketShopOverlay")
		or overlayVisible("UnboxOverlay")
		or overlayVisible("AndyUnlock")
end

local function evaluate(s: any)
	if type(s) ~= "table" then
		return
	end
	local mode = frontMode()
	-- On initial Home login (while tutorial is incomplete), Choir Andy welcomes the player
	-- and points them to Play Stages. Never show on loading or splash.
	if mode == "home" then
		local done = s.TutorialComplete == true or s.UnlockAll == true
		if done or anyModalBlocking() then
			panel.Visible = false
			return
		end
		if currentKey ~= "home_welcome" then
			currentKey = nil
			startBeat("home_welcome", DIALOGUE.HomeWelcome)
		elseif not dismissed["home_welcome"] and not panel.Visible then
			panel.Visible = true
		end
		return
	end
	if mode ~= "play" then
		panel.Visible = false
		return
	end
	local tutorial = (s.Campaign or "playtest") == "playtest" and (s.StageIndex or 0) >= 1 and (s.StageIndex or 0) <= 5
	local blocked = overlayVisible("AndyUnlock") or overlayVisible("HomeScreen")
	if not tutorial or blocked then
		if panel.Visible then
			panel.Visible = false
		end
		return
	end
	local idx = s.StageIndex
	if s.Phase == "won" and idx == 5 and (s.TutorialGiftTickets or 0) > 0 then
		if currentKey ~= "gift" then
			startBeat("gift", DIALOGUE.VictoryGift)
			if dismissed["gift"] then
				panel.Visible = false
			end
		elseif not dismissed["gift"] then
			panel.Visible = true
		end
		return
	end
	if s.Phase == "won" or s.Phase == "lost" then
		panel.Visible = false
		return
	end
	local key = "stage" .. tostring(idx)
	if currentKey ~= key then
		if currentKey == "gift" then
			hide()
		end
		currentKey = nil
		startBeat(key, DIALOGUE.Stages[idx])
	elseif not dismissed[key] and not panel.Visible then
		panel.Visible = true
	end
end

remotes:WaitForChild("StateUpdate").OnClientEvent:Connect(function(s)
	lastState = s
	evaluate(s)
end)

gui:GetAttributeChangedSignal("FrontMode"):Connect(function()
	local mode = frontMode()
	if mode ~= "play" and mode ~= "home" then
		panel.Visible = false
	elseif lastState then
		evaluate(lastState)
	end
end)

-- Gentle breathing and nodding idle for the portrait.
local clock = 0
RunService.RenderStepped:Connect(function(dt)
	if not panel.Visible or not andyRig then
		return
	end
	clock += dt
	local bob = math.sin(clock * 1.8) * 0.06
	local nod = math.sin(clock * 1.1) * math.rad(3)
	pcall(function()
		SingerModels.Pose(andyRig, CFrame.new(0, bob, 0) * CFrame.Angles(nod, 0, 0), dt, clock, 0)
	end)
end)

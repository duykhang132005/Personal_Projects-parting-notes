-- Cosmetics Shop and Player Profile. Separate script to stay clear of GameClient local limits.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")

local pnFolder = ReplicatedStorage:WaitForChild("PartingNotes")
local Config = require(pnFolder:WaitForChild("Config"))
local Cosmetics = require(pnFolder:WaitForChild("Cosmetics"))
local Gacha = require(pnFolder:WaitForChild("Gacha"))
local SingerModels = require(pnFolder:WaitForChild("SingerModels"))
local P = Config.Palette
local player = Players.LocalPlayer
local camera = workspace.CurrentCamera
workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(function()
	camera = workspace.CurrentCamera
end)
local remotes = ReplicatedStorage:WaitForChild("Remotes")
local function remote(name: string): RemoteEvent
	return remotes:WaitForChild(name) :: RemoteEvent
end
local gui = player:WaitForChild("PlayerGui"):WaitForChild("PartingNotesHud") :: ScreenGui

local state: any = nil
local previewEvent: BindableEvent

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


local function tutorialLocked(): boolean
	return gui:GetAttribute("TutorialComplete") == false
end

local function addBlocker(overlay: Frame, zIndex: number)
	button({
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

local function makeOverlay(name: string): Frame
	local overlay = frame({
		Name = name,
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Color3.fromRGB(8, 4, 6),
		BackgroundTransparency = 0.32,
		Visible = false,
		Active = true,
		ZIndex = 70,
	}, gui)
	addBlocker(overlay, 70)
	return overlay
end

local function makeCard(overlay: Frame, name: string, width: number, height: number): (Frame, UIScale)
	local card = frame({
		Name = name,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(width, height),
		BackgroundColor3 = Color3.fromRGB(38, 26, 18),
		Active = true,
		ZIndex = 71,
	}, overlay)
	corner(card, 14)
	stroke(card, P.GoldMuted, 2)
	local scale = Instance.new("UIScale")
	scale.Parent = card
	local function layout()
		if camera then
			local vp = camera.ViewportSize
			scale.Scale = math.min(1, (vp.X - 24) / width, (vp.Y - 24) / height)
		end
	end
	layout()
	if camera then
		camera:GetPropertyChangedSignal("ViewportSize"):Connect(layout)
	end
	return card, scale
end

--------------------------------------------------------------------------------
-- Cosmetics Shop
--------------------------------------------------------------------------------

local shopOverlay = makeOverlay("CosmeticsShopOverlay")
local shopCard = makeCard(shopOverlay, "CosmeticsShopCard", 760, 520)
label({
	Name = "ShopTitle",
	Position = UDim2.fromOffset(24, 14),
	Size = UDim2.fromOffset(360, 40),
	Text = "Cosmetics Shop",
	TextXAlignment = Enum.TextXAlignment.Left,
	Font = Enum.Font.GothamBold,
	TextSize = 30,
	TextColor3 = P.GoldLight,
	ZIndex = 72,
}, shopCard)
local shopTickets = label({
	Name = "ShopTickets",
	AnchorPoint = Vector2.new(1, 0),
	Position = UDim2.new(1, -68, 0, 18),
	Size = UDim2.fromOffset(220, 32),
	Text = "Tickets 0",
	TextXAlignment = Enum.TextXAlignment.Right,
	TextSize = 20,
	TextColor3 = P.GoldLight,
	ZIndex = 72,
}, shopCard)
local shopClose = button({
	Name = "ShopClose",
	AnchorPoint = Vector2.new(1, 0),
	Position = UDim2.new(1, -14, 0, 14),
	Size = UDim2.fromOffset(40, 36),
	BackgroundColor3 = P.Crimson,
	Text = "X",
	TextSize = 18,
	ZIndex = 72,
}, shopCard)
corner(shopClose, 8)

local shopCategory = "sfx"
local categoryButtons: { [string]: TextButton } = {}
local categoryDefs = { { "sfx", "Sound Effects" }, { "background", "Backgrounds" }, { "title", "Titles" } }
for i, def in categoryDefs do
	local b = button({
		Name = "ShopTab_" .. def[1],
		Position = UDim2.fromOffset(24 + (i - 1) * 176, 64),
		Size = UDim2.fromOffset(166, 36),
		BackgroundColor3 = if def[1] == "sfx" then P.Crimson else P.Wood,
		Text = def[2],
		TextSize = 16,
		ZIndex = 72,
	}, shopCard)
	corner(b, 8)
	categoryButtons[def[1]] = b
end

local shopScroll = mk("ScrollingFrame", {
	Name = "ShopScroll",
	Position = UDim2.fromOffset(20, 112),
	Size = UDim2.new(1, -40, 1, -128),
	BackgroundTransparency = 1,
	BorderSizePixel = 0,
	ScrollBarThickness = 8,
	ScrollBarImageColor3 = P.GoldMuted,
	AutomaticCanvasSize = Enum.AutomaticSize.Y,
	CanvasSize = UDim2.new(),
	ScrollingDirection = Enum.ScrollingDirection.Y,
	ZIndex = 72,
}, shopCard)
local shopList = Instance.new("UIListLayout")
shopList.Padding = UDim.new(0, 10)
shopList.SortOrder = Enum.SortOrder.LayoutOrder
shopList.Parent = shopScroll

local shopRows: { any } = {}

local function previewTheme(themeId: string)
	local host = previewEvent
	if host and host:IsA("BindableEvent") then
		host:Fire(themeId)
		return
	end
	-- Fallback sample if the game client preview hook is not ready yet.
	local info = Cosmetics.Get("sfx", themeId)
	local snd = Instance.new("Sound")
	snd.SoundId = ""
	snd.Parent = SoundService
	snd:Destroy()
	if info then
		gui:SetAttribute("PreviewSfxTheme", themeId)
	end
end

local function ownedMap(): { [string]: boolean }
	return if state and state.OwnedCosmetics then state.OwnedCosmetics else Cosmetics.NewOwned()
end

local function equippedMap(): { [string]: string }
	return if state and state.EquippedCosmetics then state.EquippedCosmetics else Cosmetics.NewEquipped()
end

local function rebuildShop()
	for _, row in shopRows do
		row:Destroy()
	end
	table.clear(shopRows)
	shopTickets.Text = "Tickets " .. tostring(if state then state.Tickets or 0 else 0)
	for id, b in categoryButtons do
		b.BackgroundColor3 = if id == shopCategory then P.Crimson else P.Wood
	end
	local owned = ownedMap()
	local equipped = equippedMap()
	local equipKey = Cosmetics.EquipKey[shopCategory]
	for i, item in Cosmetics.Items[shopCategory] do
		local row = frame({
			Name = "ShopItem_" .. item.Id,
			Size = UDim2.new(1, -12, 0, 92),
			BackgroundColor3 = Color3.fromRGB(58, 40, 28),
			LayoutOrder = i,
			ZIndex = 73,
		}, shopScroll)
		corner(row, 10)
		stroke(row, P.PanelEdge, 1)
		local swatch = frame({
			Name = "PreviewSwatch",
			Position = UDim2.fromOffset(12, 14),
			Size = UDim2.fromOffset(64, 64),
			BackgroundColor3 = Cosmetics.Color(item.Color),
			ZIndex = 74,
		}, row)
		corner(swatch, 10)
		stroke(swatch, P.GoldMuted, 1)
		label({
			Position = UDim2.fromOffset(90, 10),
			Size = UDim2.new(1, -330, 0, 28),
			Text = item.Name,
			TextXAlignment = Enum.TextXAlignment.Left,
			Font = Enum.Font.GothamBold,
			TextSize = 20,
			TextColor3 = P.GoldLight,
			ZIndex = 74,
		}, row)
		label({
			Position = UDim2.fromOffset(90, 40),
			Size = UDim2.new(1, -330, 0, 40),
			Text = item.Description,
			TextWrapped = true,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextYAlignment = Enum.TextYAlignment.Top,
			Font = Enum.Font.Gotham,
			TextSize = 15,
			TextColor3 = P.Cream,
			ZIndex = 74,
		}, row)
		if shopCategory == "sfx" then
			local preview = button({
				Name = "Preview_" .. item.Id,
				AnchorPoint = Vector2.new(1, 0.5),
				Position = UDim2.new(1, -168, 0.5, 0),
				Size = UDim2.fromOffset(96, 40),
				BackgroundColor3 = Color3.fromRGB(28, 46, 84),
				Text = "Preview",
				TextSize = 16,
				ZIndex = 74,
			}, row)
			corner(preview, 8)
			preview.Activated:Connect(function()
				previewTheme(item.Id)
			end)
		end
		local action = button({
			Name = "Action_" .. item.Id,
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, -12, 0.5, 0),
			Size = UDim2.fromOffset(146, 40),
			BackgroundColor3 = P.Crimson,
			Text = "Buy",
			TextSize = 15,
			ZIndex = 74,
		}, row)
		corner(action, 8)
		local isOwned = owned[item.Id] == true
		local isEquipped = equipped[equipKey] == item.Id
		if isEquipped then
			action.Text = "Equipped"
			action.BackgroundColor3 = Color3.fromRGB(46, 122, 62)
			action.AutoButtonColor = false
		elseif isOwned then
			action.Text = "Equip"
			action.BackgroundColor3 = P.Wood
			action.Activated:Connect(function()
				remote("EquipCosmetic"):FireServer(shopCategory, item.Id)
			end)
		else
			action.Text = "Buy (" .. tostring(item.Cost) .. " Tickets)"
			action.Activated:Connect(function()
				remote("BuyCosmetic"):FireServer(shopCategory, item.Id)
			end)
		end
		table.insert(shopRows, row)
	end
end

for _, def in categoryDefs do
	categoryButtons[def[1]].Activated:Connect(function()
		shopCategory = def[1]
		rebuildShop()
	end)
end

--------------------------------------------------------------------------------
-- Player Profile
--------------------------------------------------------------------------------

local profileOverlay = makeOverlay("ProfileOverlay")
local profileCard = makeCard(profileOverlay, "ProfileCard", 760, 520)
label({
	Name = "ProfileTitle",
	Position = UDim2.fromOffset(24, 14),
	Size = UDim2.fromOffset(320, 40),
	Text = "Player Profile",
	TextXAlignment = Enum.TextXAlignment.Left,
	Font = Enum.Font.GothamBold,
	TextSize = 30,
	TextColor3 = P.GoldLight,
	ZIndex = 72,
}, profileCard)
local profileClose = button({
	Name = "ProfileClose",
	AnchorPoint = Vector2.new(1, 0),
	Position = UDim2.new(1, -14, 0, 14),
	Size = UDim2.fromOffset(40, 36),
	BackgroundColor3 = P.Crimson,
	Text = "X",
	TextSize = 18,
	ZIndex = 72,
}, profileCard)
corner(profileClose, 8)

local displayName = label({
	Name = "ProfileDisplayName",
	Position = UDim2.fromOffset(24, 64),
	Size = UDim2.fromOffset(340, 34),
	Text = player.DisplayName,
	TextXAlignment = Enum.TextXAlignment.Left,
	Font = Enum.Font.GothamBold,
	TextSize = 26,
	TextColor3 = P.Cream,
	ZIndex = 72,
}, profileCard)
local titleBadge = label({
	Name = "ProfileTitleBadge",
	Position = UDim2.fromOffset(24, 102),
	Size = UDim2.fromOffset(280, 32),
	BackgroundTransparency = 0,
	BackgroundColor3 = Color3.fromRGB(92, 58, 30),
	Text = "First-Year Chorister",
	TextSize = 16,
	TextColor3 = P.GoldLight,
	ZIndex = 72,
}, profileCard)
corner(titleBadge, 14)
stroke(titleBadge, P.GoldMuted, 1)

local portrait = Instance.new("ViewportFrame")
portrait.Name = "FavoritePortrait"
portrait.Position = UDim2.fromOffset(24, 150)
portrait.Size = UDim2.fromOffset(220, 250)
portrait.BackgroundColor3 = Color3.fromRGB(52, 34, 24)
portrait.BorderSizePixel = 0
portrait.Ambient = Color3.fromRGB(190, 170, 145)
portrait.LightColor = Color3.fromRGB(255, 226, 180)
portrait.LightDirection = Vector3.new(-0.6, -1, -0.8)
portrait.ZIndex = 72
portrait.Parent = profileCard
corner(portrait, 10)
stroke(portrait, P.GoldMuted, 1)

local prevFav = button({
	Name = "FavoritePrev",
	Position = UDim2.fromOffset(24, 410),
	Size = UDim2.fromOffset(48, 36),
	BackgroundColor3 = P.Wood,
	Text = "<",
	TextSize = 20,
	ZIndex = 72,
}, profileCard)
corner(prevFav, 8)
local nextFav = button({
	Name = "FavoriteNext",
	Position = UDim2.fromOffset(196, 410),
	Size = UDim2.fromOffset(48, 36),
	BackgroundColor3 = P.Wood,
	Text = ">",
	TextSize = 20,
	ZIndex = 72,
}, profileCard)
corner(nextFav, 8)
local favName = label({
	Name = "FavoriteName",
	Position = UDim2.fromOffset(76, 410),
	Size = UDim2.fromOffset(116, 36),
	Text = "Soprano",
	TextSize = 15,
	TextColor3 = P.Cream,
	ZIndex = 72,
}, profileCard)

local statsGrid = frame({
	Name = "ProfileStats",
	Position = UDim2.fromOffset(268, 64),
	Size = UDim2.fromOffset(468, 250),
	BackgroundTransparency = 1,
	ZIndex = 72,
}, profileCard)
local statsLayout = Instance.new("UIGridLayout")
statsLayout.CellSize = UDim2.fromOffset(226, 74)
statsLayout.CellPadding = UDim2.fromOffset(12, 12)
statsLayout.SortOrder = Enum.SortOrder.LayoutOrder
statsLayout.Parent = statsGrid

local statLabels: { [string]: TextLabel } = {}
local statDefs = {
	{ "StagesCleared", "Stages Cleared" },
	{ "Roster", "Roster Collected" },
	{ "BestEndlessRound", "Best Endless Round" },
	{ "AuditionsPulled", "Auditions Rolled" },
	{ "CosmeticsOwned", "Cosmetics Owned" },
}
for i, def in statDefs do
	local cell = frame({
		Name = "Stat_" .. def[1],
		BackgroundColor3 = Color3.fromRGB(58, 40, 28),
		LayoutOrder = i,
		ZIndex = 73,
	}, statsGrid)
	corner(cell, 10)
	label({
		Position = UDim2.fromOffset(10, 6),
		Size = UDim2.new(1, -20, 0, 24),
		Text = def[2],
		TextXAlignment = Enum.TextXAlignment.Left,
		Font = Enum.Font.Gotham,
		TextSize = 14,
		TextColor3 = P.Cream,
		ZIndex = 74,
	}, cell)
	statLabels[def[1]] = label({
		Position = UDim2.fromOffset(10, 32),
		Size = UDim2.new(1, -20, 0, 32),
		Text = "0",
		TextXAlignment = Enum.TextXAlignment.Left,
		Font = Enum.Font.GothamBold,
		TextSize = 22,
		TextColor3 = P.GoldLight,
		ZIndex = 74,
	}, cell)
end

local equippedSfx = label({
	Name = "EquippedSfx",
	Position = UDim2.fromOffset(268, 330),
	Size = UDim2.fromOffset(468, 28),
	Text = "SFX Theme: Classic Choir",
	TextXAlignment = Enum.TextXAlignment.Left,
	TextSize = 16,
	TextColor3 = P.Cream,
	ZIndex = 72,
}, profileCard)
local equippedBg = label({
	Name = "EquippedBackground",
	Position = UDim2.fromOffset(268, 362),
	Size = UDim2.fromOffset(468, 28),
	Text = "Home Background: Sanders Crimson",
	TextXAlignment = Enum.TextXAlignment.Left,
	TextSize = 16,
	TextColor3 = P.Cream,
	ZIndex = 72,
}, profileCard)
local customize = button({
	Name = "CustomizeInShop",
	Position = UDim2.fromOffset(268, 406),
	Size = UDim2.fromOffset(220, 40),
	BackgroundColor3 = P.Crimson,
	Text = "Customize in Shop",
	TextSize = 16,
	ZIndex = 72,
}, profileCard)
corner(customize, 8)

local portraitBuiltFor = ""
local function showFavorite(id: string)
	if portraitBuiltFor == id then
		return
	end
	portraitBuiltFor = id
	for _, child in portrait:GetChildren() do
		if child:IsA("WorldModel") or child:IsA("Camera") then
			child:Destroy()
		end
	end
	local world = Instance.new("WorldModel")
	world.Name = "FavoriteWorld"
	world.Parent = portrait
	local rig = SingerModels.Create(id)
	local model: Model = rig.Model
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			d.Anchored = true
			d.CanCollide = false
		end
	end
	model.Parent = world
	SingerModels.PlaceAt(rig, Vector3.zero, math.rad(18))
	local cam = Instance.new("Camera")
	cam.FieldOfView = 30
	cam.Parent = portrait
	portrait.CurrentCamera = cam
	local cf, size = model:GetBoundingBox()
	local center = cf.Position
	local dist = math.max(size.X, size.Y, size.Z) * 1.7 + 1.4
	cam.CFrame = CFrame.lookAt(center + Vector3.new(0, size.Y * 0.08, -dist), center)
	local def = Config.Singers[id]
	favName.Text = if def then def.Name else id
end

local function ownedSingers(): { string }
	local ids = {}
	for _, c in Gacha.Characters do
		local owned = state and state.Owned and state.Owned[c.Id] == true
		local unlocked = state and state.SingerUnlocked and state.SingerUnlocked[c.Id] == true
		if owned or unlocked or (state and state.UnlockAll) then
			table.insert(ids, c.Id)
		end
	end
	if #ids == 0 then
		table.insert(ids, "soprano")
	end
	return ids
end

local function cycleFavorite(delta: number)
	local ids = ownedSingers()
	local current = if state and state.FavoriteSinger then state.FavoriteSinger else "soprano"
	local index = table.find(ids, current) or 1
	index = (index - 1 + delta) % #ids + 1
	remote("SetFavoriteSinger"):FireServer(ids[index])
end
prevFav.Activated:Connect(function()
	cycleFavorite(-1)
end)
nextFav.Activated:Connect(function()
	cycleFavorite(1)
end)

local function refreshProfile()
	displayName.Text = player.DisplayName
	local equipped = equippedMap()
	local title = Cosmetics.Get("title", equipped.Title or "first_year")
	titleBadge.Text = if title then title.Name else "First-Year Chorister"
	if title then
		titleBadge.BackgroundColor3 = Cosmetics.Color(title.Color):Lerp(Color3.fromRGB(40, 24, 16), 0.45)
	end
	local fav = if state and typeof(state.FavoriteSinger) == "string" then state.FavoriteSinger else "soprano"
	showFavorite(fav)
	local stats = if state and state.Stats then state.Stats else {}
	local totalStages = stats.TotalStages or 35
	statLabels.StagesCleared.Text = tostring(stats.StagesCleared or 0) .. " / " .. tostring(totalStages)
	local collected = 0
	if state and state.Owned then
		for _, c in Gacha.Characters do
			if state.Owned[c.Id] or (state.SingerUnlocked and state.SingerUnlocked[c.Id]) then
				collected += 1
			end
		end
	end
	statLabels.Roster.Text = tostring(collected) .. " / " .. tostring(#Gacha.Characters)
	statLabels.BestEndlessRound.Text = tostring(stats.BestEndlessRound or 0)
	statLabels.AuditionsPulled.Text = tostring(stats.AuditionsPulled or 0)
	statLabels.CosmeticsOwned.Text = tostring(stats.CosmeticsOwned or 3)
	local sfx = Cosmetics.Get("sfx", equipped.Sfx or "classic_choir")
	local bg = Cosmetics.Get("background", equipped.Background or "sanders_crimson")
	equippedSfx.Text = "SFX Theme: " .. (if sfx then sfx.Name else "Classic Choir")
	equippedBg.Text = "Home Background: " .. (if bg then bg.Name else "Sanders Crimson")
end

local function setShopOpen(open: boolean)
	if open and tutorialLocked() then
		return
	end
	shopOverlay.Visible = open
	gui:SetAttribute("ShopOpen", open)
	if open then
		profileOverlay.Visible = false
		gui:SetAttribute("ProfileOpen", false)
		rebuildShop()
	end
end

local function setProfileOpen(open: boolean)
	if open and tutorialLocked() then
		return
	end
	profileOverlay.Visible = open
	gui:SetAttribute("ProfileOpen", open)
	if open then
		shopOverlay.Visible = false
		gui:SetAttribute("ShopOpen", false)
		refreshProfile()
	end
end

shopClose.Activated:Connect(function()
	setShopOpen(false)
end)
profileClose.Activated:Connect(function()
	setProfileOpen(false)
end)
customize.Activated:Connect(function()
	setShopOpen(true)
end)

previewEvent = Instance.new("BindableEvent")
previewEvent.Name = "PreviewSfxTheme"
previewEvent.Parent = gui

local openShopEvent = Instance.new("BindableEvent")
openShopEvent.Name = "OpenCosmeticsShop"
openShopEvent.Parent = gui
openShopEvent.Event:Connect(function()
	setShopOpen(true)
end)
local openProfileEvent = Instance.new("BindableEvent")
openProfileEvent.Name = "OpenProfile"
openProfileEvent.Parent = gui
openProfileEvent.Event:Connect(function()
	setProfileOpen(true)
end)
gui:SetAttribute("ShopOpen", false)
gui:SetAttribute("ProfileOpen", false)

local shopButton = gui:FindFirstChild("HomeShop", true)
local profileButton = gui:FindFirstChild("HomeProfile", true)
if shopButton and shopButton:IsA("GuiButton") then
	shopButton.Activated:Connect(function()
		setShopOpen(true)
	end)
end
if profileButton and profileButton:IsA("GuiButton") then
	profileButton.Activated:Connect(function()
		setProfileOpen(true)
	end)
end

local function refreshHeaderLock()
	local locked = tutorialLocked()
	if shopButton then
		shopButton.BackgroundColor3 = if locked then Color3.fromRGB(36, 32, 28) else Color3.fromRGB(122, 78, 28)
		shopButton.TextColor3 = if locked then Color3.fromRGB(130, 126, 124) else P.Cream
		shopButton.AutoButtonColor = not locked
	end
	if profileButton then
		profileButton.BackgroundColor3 = if locked then Color3.fromRGB(36, 32, 40) else Color3.fromRGB(78, 36, 120)
		profileButton.TextColor3 = if locked then Color3.fromRGB(130, 126, 124) else P.Cream
		profileButton.AutoButtonColor = not locked
	end
end
gui:GetAttributeChangedSignal("TutorialComplete"):Connect(refreshHeaderLock)
refreshHeaderLock()

remotes:WaitForChild("StateUpdate").OnClientEvent:Connect(function(s)
	state = s
	if shopOverlay.Visible then
		rebuildShop()
	end
	if profileOverlay.Visible then
		refreshProfile()
	end
end)

rebuildShop()
print("Parting Notes cosmetics shop and profile ready.")

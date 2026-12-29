-- Audition Ticket Shop (Robux Developer Product packs). Separate script to stay clear of GameClient local limits.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local pnFolder = ReplicatedStorage:WaitForChild("PartingNotes")
local Config = require(pnFolder:WaitForChild("Config"))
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
local onState: (() -> ())? = nil
remotes:WaitForChild("StateUpdate").OnClientEvent:Connect(function(s)
	state = s
	if onState then
		onState()
	end
end)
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
local AUD: { [string]: any } = {}
-- GameClient builds the HUD over several frames, so wait for each element instead of
-- looking it up once (and never fall back to parenting onto the HUD root).
local function waitForDescendant(name: string, timeout: number): Instance?
	local deadline = os.clock() + timeout
	local found = gui:FindFirstChild(name, true)
	while not found and os.clock() < deadline do
		task.wait(0.1)
		found = gui:FindFirstChild(name, true)
	end
	return found
end
AUD.HomeBuyTickets = waitForDescendant("HomeBuyTickets", 30)
local auditionsCard = waitForDescendant("AuditionsCard", 30)
-- Audition Ticket Shop (Robux Developer Product packs).
local overlay = frame({
	Name = "TicketShopOverlay",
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
	Name = "TicketShopCard",
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.fromOffset(560, 440),
	BackgroundColor3 = Color3.fromRGB(38, 26, 18),
	Active = true,
	ZIndex = 61,
}, overlay)
corner(card, 14)
stroke(card, P.GoldMuted, 2)
local cardScale = Instance.new("UIScale")
cardScale.Parent = card
local function layoutShop()
	if camera then
		local vp = camera.ViewportSize
		cardScale.Scale = math.min(1, (vp.X - 24) / 560, (vp.Y - 24) / 440)
	end
end
layoutShop()
if camera then
	camera:GetPropertyChangedSignal("ViewportSize"):Connect(layoutShop)
end
label({
	Name = "TicketShopTitle",
	Position = UDim2.fromOffset(24, 14),
	Size = UDim2.new(1, -90, 0, 40),
	Text = "Audition Ticket Shop",
	TextXAlignment = Enum.TextXAlignment.Left,
	Font = Enum.Font.GothamBold,
	TextSize = 30,
	TextColor3 = P.GoldLight,
	ZIndex = 62,
}, card)
local close = button({
	Name = "TicketShopClose",
	AnchorPoint = Vector2.new(1, 0),
	Position = UDim2.new(1, -14, 0, 14),
	Size = UDim2.fromOffset(40, 36),
	BackgroundColor3 = P.Crimson,
	Text = "X",
	TextSize = 18,
	ZIndex = 62,
}, card)
corner(close, 8)
AUD.TicketShopBalance = label({
	Name = "TicketShopBalance",
	Position = UDim2.fromOffset(24, 54),
	Size = UDim2.new(1, -48, 0, 26),
	Text = "Tickets 0",
	TextXAlignment = Enum.TextXAlignment.Left,
	TextSize = 18,
	TextColor3 = P.Cream,
	ZIndex = 62,
}, card)
local packs = Config.TicketProducts or {}
local anyAvailable = false
for _, pack in packs do
	if Config.IsValidRobloxId(pack.ProductId) then
		anyAvailable = true
	end
end
for i, pack in packs do
	local row = frame({
		Name = "TicketPack_" .. pack.Id,
		Position = UDim2.fromOffset(24, 92 + (i - 1) * 76),
		Size = UDim2.new(1, -48, 0, 68),
		BackgroundColor3 = Color3.fromRGB(58, 40, 28),
		ZIndex = 62,
	}, card)
	corner(row, 10)
	stroke(row, P.PanelEdge, 1)
	label({
		Position = UDim2.fromOffset(16, 6),
		Size = UDim2.new(0.6, 0, 0, 30),
		Text = tostring(pack.Tickets) .. " Tickets",
		TextXAlignment = Enum.TextXAlignment.Left,
		TextSize = 22,
		TextColor3 = P.GoldLight,
		ZIndex = 63,
	}, row)
	label({
		Position = UDim2.fromOffset(16, 36),
		Size = UDim2.new(0.6, 0, 0, 24),
		Text = pack.Name .. "  \u{2022}  " .. tostring(pack.Robux) .. " R$",
		TextXAlignment = Enum.TextXAlignment.Left,
		TextSize = 16,
		TextColor3 = P.Cream,
		ZIndex = 63,
	}, row)
	local buy = button({
		Name = "Buy_" .. pack.Id,
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -12, 0.5, 0),
		Size = UDim2.fromOffset(130, 46),
		BackgroundColor3 = Color3.fromRGB(46, 122, 62),
		Text = "Buy  " .. tostring(pack.Robux) .. " R$",
		TextSize = 18,
		ZIndex = 63,
	}, row)
	corner(buy, 8)
	stroke(buy, P.GoldLight, 1)
	local available = Config.IsValidRobloxId(pack.ProductId)
	if not available then
		buy.Text = "Coming soon"
		buy.Active = false
		buy.AutoButtonColor = false
		buy.Selectable = false
		buy.BackgroundColor3 = Color3.fromRGB(70, 66, 60)
		buy.TextColor3 = P.Cream
	end
	buy.Activated:Connect(function()
		if Config.IsValidRobloxId(pack.ProductId) then
			remote("BuyTickets"):FireServer(pack.Id)
		end
	end)
end
local function setOpen(open: boolean)
	overlay.Visible = open
	gui:SetAttribute("TicketShopOpen", open)
	if open then
		AUD.TicketShopBalance.Text = "Tickets " .. tostring(if state then state.Tickets or 0 else 0)
	end
end
close.Activated:Connect(function()
	setOpen(false)
end)
if AUD.HomeBuyTickets then
	if not anyAvailable then
		AUD.HomeBuyTickets:SetAttribute("Tip", "Ticket purchases coming soon")
	end
	AUD.HomeBuyTickets.Activated:Connect(function()
		if gui:GetAttribute("TutorialComplete") == false then
			return
		end
		setOpen(true)
	end)
end
if auditionsCard then
	-- Get Tickets (R$) inside the Auditions card, left of the ticket balance.
	local getTickets = button({
		Name = "GetTicketsButton",
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -300, 0, 12),
		Size = UDim2.fromOffset(160, 36),
		BackgroundColor3 = Color3.fromRGB(46, 122, 62),
		Text = "Get Tickets (R$)",
		TextSize = 16,
		ZIndex = 20,
	}, auditionsCard)
	corner(getTickets, 8)
	stroke(getTickets, P.GoldLight, 1)
	if not anyAvailable then
		getTickets.Text = "Coming soon"
		getTickets.Active = false
		getTickets.AutoButtonColor = false
		getTickets.Selectable = false
		getTickets.BackgroundColor3 = Color3.fromRGB(70, 66, 60)
	end
	getTickets.Activated:Connect(function()
		if anyAvailable then
			setOpen(true)
		end
	end)
end
onState = function()
	if overlay.Visible then
		AUD.TicketShopBalance.Text = "Tickets " .. tostring(if state then state.Tickets or 0 else 0)
	end
end


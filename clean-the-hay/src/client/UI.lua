-- HUD + shop, built from code. Big touch targets, nothing covering the centre of the screen.
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local UI = {}
local player = Players.LocalPlayer
local Config, remotes, Effects
local gui, refs = nil, {}
local FONT = Enum.Font.FredokaOne
local isTouch = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled

local function make(class, props, parent)
	local i = Instance.new(class)
	for k, v in props do
		i[k] = v
	end
	i.Parent = parent
	return i
end

local function corner(parent, r)
	make("UICorner", { CornerRadius = UDim.new(0, r or 12) }, parent)
end

local function stroke(parent, t)
	make("UIStroke", { Thickness = t or 2, Color = Color3.fromRGB(40, 25, 10) }, parent)
end

local function text(props, parent)
	local t = make("TextLabel", {
		BackgroundTransparency = 1,
		Font = FONT,
		TextScaled = true,
		TextColor3 = Color3.new(1, 1, 1),
	}, parent)
	for k, v in props do
		t[k] = v
	end
	stroke(t, 2)
	return t
end

local function button(props, parent)
	local b = make("TextButton", {
		Font = FONT,
		TextScaled = true,
		TextColor3 = Color3.new(1, 1, 1),
		AutoButtonColor = true,
	}, parent)
	for k, v in props do
		b[k] = v
	end
	corner(b, 14)
	make("UIPadding", { PaddingTop = UDim.new(0, 6), PaddingBottom = UDim.new(0, 6), PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8) }, b)
	local s = make("UIStroke", { Thickness = 3, Color = Color3.fromRGB(40, 25, 10), ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, b)
	s.Parent = b
	return b
end

-- Light-to-dark vertical sheen: cheap way to make flat frames look like candy buttons.
local function sheen(parent)
	make("UIGradient", {
		Rotation = 90,
		Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(200, 200, 200)),
	}, parent)
end

local function squish(btn)
	local scale = btn:FindFirstChildOfClass("UIScale") or make("UIScale", {}, btn)
	btn.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			TweenService:Create(scale, TweenInfo.new(0.08), { Scale = 0.9 }):Play()
		end
	end)
	btn.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			TweenService:Create(scale, TweenInfo.new(0.2, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
		end
	end)
end

local function pop(inst)
	local scale = inst:FindFirstChildOfClass("UIScale") or make("UIScale", {}, inst)
	scale.Scale = 1.18
	TweenService:Create(scale, TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
end

function UI.capacity()
	local b = Config.Bags[player:GetAttribute("BagLevel") or 1]
	return b and b.capacity or 8
end

local function tool()
	return Config.Tools[player:GetAttribute("ToolLevel") or 1]
end

-- Build ------------------------------------------------------------------
local function build()
	gui = make("ScreenGui", { Name = "HayHUD", ResetOnSpawn = false, ZIndexBehavior = Enum.ZIndexBehavior.Sibling }, player:WaitForChild("PlayerGui"))

	-- Cash (top-left)
	local cashBox = make("Frame", { Size = UDim2.fromOffset(190, 54), Position = UDim2.fromOffset(12, 12), BackgroundColor3 = Color3.fromRGB(60, 170, 70) }, gui)
	corner(cashBox)
	stroke(cashBox, 3)
	sheen(cashBox)
	refs.cash = text({ Size = UDim2.fromScale(1, 1), Text = "💰 $0" }, cashBox)
	refs.cashBox = cashBox

	-- Clean % (top-centre)
	local prog = make("Frame", { AnchorPoint = Vector2.new(0.5, 0), Size = UDim2.fromOffset(380, 34), Position = UDim2.new(0.5, 0, 0, 12), BackgroundColor3 = Color3.fromRGB(60, 45, 30) }, gui)
	corner(prog, 17)
	stroke(prog, 3)
	refs.progFill = make("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = Color3.fromRGB(120, 220, 255) }, prog)
	corner(refs.progFill, 17)
	sheen(refs.progFill)
	refs.progText = text({ Size = UDim2.fromScale(1, 1), Text = "BEDROOM  0% CLEAN", ZIndex = 2 }, prog)

	-- Toast (under progress)
	refs.toast = text({ AnchorPoint = Vector2.new(0.5, 0), Size = UDim2.fromOffset(520, 40), Position = UDim2.new(0.5, 0, 0, 56), Text = "", TextTransparency = 1, TextColor3 = Color3.fromRGB(255, 230, 120) }, gui)
	refs.toast:FindFirstChildOfClass("UIStroke").Transparency = 1

	-- Bag (bottom-centre)
	local bag = make("Frame", { AnchorPoint = Vector2.new(0.5, 1), Size = UDim2.fromOffset(320, 36), Position = UDim2.new(0.5, 0, 1, -24), BackgroundColor3 = Color3.fromRGB(60, 45, 30) }, gui)
	corner(bag, 18)
	stroke(bag, 3)
	refs.bagFill = make("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = Color3.fromRGB(236, 196, 90) }, bag)
	corner(refs.bagFill, 18)
	sheen(refs.bagFill)
	refs.bagText = text({ Size = UDim2.fromScale(1, 1), Text = "BAG 0/8", ZIndex = 2 }, bag)
	refs.bag = bag
	refs.toolText = text({ AnchorPoint = Vector2.new(0.5, 1), Size = UDim2.fromOffset(320, 26), Position = UDim2.new(0.5, 0, 1, -66), Text = "" }, gui)
	refs.bagFull = text({ AnchorPoint = Vector2.new(0.5, 1), Size = UDim2.fromOffset(420, 44), Position = UDim2.new(0.5, 0, 1, -96),
		Text = "BAG FULL!  Sell at the basket", TextColor3 = Color3.fromRGB(255, 90, 90), Visible = false }, gui)

	-- Cash popup
	refs.popup = text({ AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(460, 110), Position = UDim2.fromScale(0.5, 0.42),
		Text = "", TextColor3 = Color3.fromRGB(120, 255, 120), Visible = false }, gui)

	-- Big centre banner (map complete)
	refs.banner = text({ AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(700, 110), Position = UDim2.fromScale(0.5, 0.3),
		Text = "", TextColor3 = Color3.fromRGB(255, 230, 90), Visible = false }, gui)

	-- Right-side buttons
	local collectSize = isTouch and 150 or 116
	refs.collect = button({ AnchorPoint = Vector2.new(1, 1), Size = UDim2.fromOffset(collectSize, collectSize), Position = UDim2.new(1, -24, 1, -110),
		Text = isTouch and "🌾\nCOLLECT" or "🌾\nCOLLECT\n(hold F)", BackgroundColor3 = Color3.fromRGB(255, 180, 50) }, gui)
	refs.collect:FindFirstChildOfClass("UICorner").CornerRadius = UDim.new(1, 0)
	sheen(refs.collect)
	squish(refs.collect)
	refs.shopBtn = button({ AnchorPoint = Vector2.new(0, 0.5), Size = UDim2.fromOffset(110, 56), Position = UDim2.new(0, 12, 0.5, 0),
		Text = "🛒 SHOP", BackgroundColor3 = Color3.fromRGB(255, 120, 170) }, gui)
	sheen(refs.shopBtn)
	squish(refs.shopBtn)

	-- Shop window
	local shop = make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(560, 340), Position = UDim2.fromScale(0.5, 0.5),
		BackgroundColor3 = Color3.fromRGB(255, 236, 200), Visible = false }, gui)
	corner(shop, 20)
	stroke(shop, 4)
	make("UISizeConstraint", { MaxSize = Vector2.new(780, 360) }, shop)
	make("UIAspectRatioConstraint", { AspectRatio = 780 / 360 }, shop)
	shop.Size = UDim2.new(0.92, 0, 0.92, 0)
	text({ Size = UDim2.new(1, -80, 0, 50), Position = UDim2.fromOffset(16, 10), Text = "Hayley's Hay Shop", TextColor3 = Color3.fromRGB(255, 130, 180), TextXAlignment = Enum.TextXAlignment.Left }, shop)
	local close = button({ AnchorPoint = Vector2.new(1, 0), Size = UDim2.fromOffset(52, 52), Position = UDim2.new(1, -10, 0, 10), Text = "X", BackgroundColor3 = Color3.fromRGB(230, 70, 70) }, shop)
	close.Activated:Connect(function()
		shop.Visible = false
	end)
	refs.shop = shop

	local function card(x, title)
		local c = make("Frame", { Size = UDim2.new(0.305, 0, 0.7, 0), Position = UDim2.new(x, 0, 0.24, 0), BackgroundColor3 = Color3.fromRGB(255, 250, 238) }, shop)
		corner(c, 16)
		stroke(c, 3)
		text({ Size = UDim2.new(1, -16, 0.16, 0), Position = UDim2.new(0, 8, 0.03, 0), Text = title, TextColor3 = Color3.fromRGB(140, 90, 40) }, c)
		local name = text({ Size = UDim2.new(1, -16, 0.2, 0), Position = UDim2.new(0, 8, 0.22, 0), Text = "" }, c)
		local desc = text({ Size = UDim2.new(1, -16, 0.14, 0), Position = UDim2.new(0, 8, 0.44, 0), Text = "", TextColor3 = Color3.fromRGB(90, 60, 30) }, c)
		desc:FindFirstChildOfClass("UIStroke").Enabled = false
		local buy = button({ Size = UDim2.new(1, -24, 0.26, 0), Position = UDim2.new(0, 12, 0.68, 0), Text = "", BackgroundColor3 = Color3.fromRGB(70, 190, 80) }, c)
		return name, desc, buy
	end
	refs.toolName, refs.toolDesc, refs.toolBuy = card(0.025, "NEXT TOOL")
	refs.bagName, refs.bagDesc, refs.bagBuy = card(0.3475, "BIGGER BAG")
	refs.rbName, refs.rbDesc, refs.rbBuy = card(0.67, "REBIRTH")
	refs.rbBuy.Activated:Connect(function()
		remotes.Buy:FireServer("Rebirth")
	end)

	refs.toolBuy.Activated:Connect(function()
		remotes.Buy:FireServer("Tool")
	end)
	refs.bagBuy.Activated:Connect(function()
		remotes.Buy:FireServer("Bag")
	end)
	refs.shopBtn.Activated:Connect(function()
		UI.openShop(not shop.Visible)
	end)
end

-- Refresh ----------------------------------------------------------------
local cashShown = 0
local cashValue = Instance.new("NumberValue")
cashValue.Changed:Connect(function(v)
	refs.cash.Text = "💰 $" .. math.floor(v + 0.5)
end)

local function refreshShop()
	local cash = player:GetAttribute("Cash") or 0
	local nt = Config.Tools[(player:GetAttribute("ToolLevel") or 1) + 1]
	if nt then
		refs.toolName.Text = nt.name
		refs.toolDesc.Text = nt.desc
		refs.toolBuy.Text = "$" .. nt.price
		refs.toolBuy.BackgroundColor3 = cash >= nt.price and Color3.fromRGB(70, 190, 80) or Color3.fromRGB(150, 150, 150)
	else
		refs.toolName.Text, refs.toolDesc.Text, refs.toolBuy.Text = "All tools owned!", "", "MAXED"
		refs.toolBuy.BackgroundColor3 = Color3.fromRGB(150, 150, 150)
	end
	local nb = Config.Bags[(player:GetAttribute("BagLevel") or 1) + 1]
	if nb then
		refs.bagName.Text = "Holds " .. nb.capacity
		refs.bagDesc.Text = "Now: " .. UI.capacity()
		refs.bagBuy.Text = "$" .. nb.price
		refs.bagBuy.BackgroundColor3 = cash >= nb.price and Color3.fromRGB(70, 190, 80) or Color3.fromRGB(150, 150, 150)
	else
		refs.bagName.Text, refs.bagDesc.Text, refs.bagBuy.Text = "Biggest bag!", "", "MAXED"
		refs.bagBuy.BackgroundColor3 = Color3.fromRGB(150, 150, 150)
	end
	local rebirths = player:GetAttribute("Rebirths") or 0
	local rbPrice = Config.RebirthBasePrice * (rebirths + 1)
	refs.rbName.Text = "Rebirth #" .. (rebirths + 1)
	refs.rbDesc.Text = "Cash x" .. string.format("%.1f", 1 + (rebirths + 1) * Config.RebirthBoost) .. " forever (resets progress)"
	refs.rbBuy.Text = "$" .. rbPrice
	refs.rbBuy.BackgroundColor3 = cash >= rbPrice and Color3.fromRGB(170, 110, 255) or Color3.fromRGB(150, 150, 150)
	-- glow the shop button when something is affordable
	local can = (nt and cash >= nt.price) or (nb and cash >= nb.price) or cash >= rbPrice
	refs.shopBtn.Text = can and "🛒 SHOP!" or "🛒 SHOP"
	refs.shopBtn.BackgroundColor3 = can and Color3.fromRGB(255, 80, 150) or Color3.fromRGB(255, 150, 190)
end

local function refreshCash()
	local cash = player:GetAttribute("Cash") or 0
	if cash > cashShown then
		pop(refs.cashBox)
	end
	cashShown = cash
	TweenService:Create(cashValue, TweenInfo.new(0.4, Enum.EasingStyle.Quad), { Value = cash }):Play()
	refreshShop()
end

local function refreshBag()
	local bag, cap = player:GetAttribute("Bag") or 0, UI.capacity()
	refs.bagText.Text = "🌾 BAG " .. bag .. "/" .. cap
	TweenService:Create(refs.bagFill, TweenInfo.new(0.15), { Size = UDim2.fromScale(math.clamp(bag / cap, 0, 1), 1) }):Play()
	refs.bagFill.BackgroundColor3 = bag >= cap and Color3.fromRGB(255, 90, 90) or Color3.fromRGB(236, 196, 90)
	refs.bagFull.Visible = bag >= cap
end

local function refreshTool()
	local t = tool()
	refs.toolText.Text = t and t.name or ""
	refreshShop()
end

local currentRoom = "Bedroom"
local function roomName(id)
	for _, r in Config.Rooms do
		if r.id == id then
			return r.name
		end
	end
	return id
end

local function refreshProgress()
	local pct = workspace:GetAttribute("Clean_" .. currentRoom) or 0
	local name = string.upper(roomName(currentRoom))
	refs.progText.Text = name .. "  " .. pct .. "% CLEAN"
	TweenService:Create(refs.progFill, TweenInfo.new(0.3), { Size = UDim2.fromScale(pct / 100, 1) }):Play()
end

-- Public -----------------------------------------------------------------
function UI.openShop(open)
	if open == nil then
		open = true
	end
	refs.shop.Visible = open
	if open then
		refreshShop()
		pop(refs.shop)
	end
end

function UI.toast(msg, color)
	local t = refs.toast
	t.Text = msg
	t.TextColor3 = color or Color3.fromRGB(255, 230, 120)
	t.TextTransparency = 0
	t:FindFirstChildOfClass("UIStroke").Transparency = 0
	pop(t)
	local id = os.clock()
	UI._toastId = id
	task.delay(2.5, function()
		if UI._toastId == id then
			TweenService:Create(t, TweenInfo.new(0.4), { TextTransparency = 1 }):Play()
			TweenService:Create(t:FindFirstChildOfClass("UIStroke"), TweenInfo.new(0.4), { Transparency = 1 }):Play()
		end
	end)
end

function UI.cashPopup(amount)
	local p = refs.popup
	p.Text = "+$" .. amount
	p.Visible = true
	p.Position = UDim2.fromScale(0.5, 0.45)
	p.TextTransparency = 0
	local st = p:FindFirstChildOfClass("UIStroke")
	st.Transparency = 0
	pop(p)
	local info = TweenInfo.new(0.9, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	TweenService:Create(p, info, { Position = UDim2.fromScale(0.5, 0.33), TextTransparency = 1 }):Play()
	TweenService:Create(st, info, { Transparency = 1 }):Play() -- stroke must fade too or the outline stays on screen
end

function UI.flashBagFull()
	refs.bagFull.Visible = true
	pop(refs.bagFull)
	pop(refs.bag)
end

function UI.bagPulse()
	pop(refs.bag)
end

function UI.setRoom(id)
	if id ~= currentRoom then
		currentRoom = id
		refreshProgress()
	end
end

function UI.celebrate(bonus, room, custom)
	local b = refs.banner
	b.Text = custom or (string.upper(room or "Room") .. " CLEAN!  +$" .. bonus)
	b.Visible = true
	pop(b)
	task.delay(4, function()
		b.Visible = false
	end)
end

-- onCollectHold(bool) is called when the COLLECT button is pressed / released
function UI.init(config, r, fx, onCollectHold)
	Config, remotes, Effects = config, r, fx
	build()
	refs.collect.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
			onCollectHold(true)
		end
	end)
	refs.collect.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
			onCollectHold(false)
		end
	end)
	for attr, fn in { Cash = refreshCash, Bag = refreshBag, BagLevel = refreshBag, ToolLevel = refreshTool } do
		player:GetAttributeChangedSignal(attr):Connect(fn)
	end
	player:GetAttributeChangedSignal("BagLevel"):Connect(refreshShop)
	workspace.AttributeChanged:Connect(function(name)
		if name == "Clean_" .. currentRoom then
			refreshProgress()
		end
	end)
	player:GetAttributeChangedSignal("Rebirths"):Connect(refreshShop)
	cashValue.Value = player:GetAttribute("Cash") or 0
	cashShown = cashValue.Value
	refreshCash()
	refreshBag()
	refreshTool()
	refreshProgress()
end

return UI

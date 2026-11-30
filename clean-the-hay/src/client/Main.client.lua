-- Client entry: input, aiming, auto-sell, and reacting to server events.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local CollectionService = game:GetService("CollectionService")

local player = Players.LocalPlayer
local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local remotes = ReplicatedStorage:WaitForChild("Remotes")
local Effects = require(script.Parent:WaitForChild("Effects"))
local HayRenderer = require(script.Parent:WaitForChild("HayRenderer"))
local UI = require(script.Parent:WaitForChild("UI"))

-- wait for server to load our data
while player:GetAttribute("Bag") == nil do
	player:GetAttributeChangedSignal("Bag"):Wait()
end

local mouseHeld, autoHeld = false, false

Effects.init(Config)
HayRenderer.init(remotes, Effects)
UI.init(Config, remotes, Effects, function(held)
	autoHeld = held
end)

local function tool()
	return Config.Tools[player:GetAttribute("ToolLevel") or 1]
end

local function rootPart()
	local c = player.Character
	return c and c:FindFirstChild("HumanoidRootPart")
end

local function flatDist(a, b)
	return Vector3.new(a.X - b.X, 0, a.Z - b.Z).Magnitude
end

-- Input -------------------------------------------------------------------
UserInputService.InputBegan:Connect(function(input, processed)
	if processed then
		return
	end
	if input.UserInputType == Enum.UserInputType.MouseButton1 then
		mouseHeld = true
	elseif input.KeyCode == Enum.KeyCode.F or input.KeyCode == Enum.KeyCode.ButtonR2 then
		autoHeld = true
	end
end)
UserInputService.InputEnded:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 then
		mouseHeld = false
	elseif input.KeyCode == Enum.KeyCode.F or input.KeyCode == Enum.KeyCode.ButtonR2 then
		autoHeld = false
	end
end)

local rayParams = RaycastParams.new()
rayParams.FilterType = Enum.RaycastFilterType.Exclude

local function mouseTarget()
	local loc = UserInputService:GetMouseLocation()
	local ray = workspace.CurrentCamera:ViewportPointToRay(loc.X, loc.Y)
	rayParams.FilterDescendantsInstances = { player.Character }
	local hit = workspace:Raycast(ray.Origin, ray.Direction * 300, rayParams)
	if hit and HayRenderer.isHayPart(hit.Instance) then
		return hit.Instance.Position
	end
	return nil
end

local function unlocked(id)
	return id == "Bedroom" or player:GetAttribute("Unlocked_" .. id) == true
end

local function nearestBasket(pos)
	local best, bestD = nil, math.huge
	for _, b in CollectionService:GetTagged("SellBasket") do
		local d = flatDist(pos, b.Position)
		if d < bestD then
			best, bestD = b, d
		end
	end
	return best, bestD
end

-- Collect loop ------------------------------------------------------------
local lastSend = 0
local lastTarget = nil -- where the last collect aimed; used for +N text and flying chunks
RunService.Heartbeat:Connect(function()
	if not (mouseHeld or autoHeld) then
		return
	end
	local t, root = tool(), rootPart()
	if not t or not root then
		return
	end
	local now = os.clock()
	if now - lastSend < t.cooldown then
		return
	end
	if (player:GetAttribute("Bag") or 0) >= UI.capacity() then
		lastSend = now
		UI.flashBagFull()
		Effects.sound("BagFull", 0.4, 0.6)
		return
	end
	local target = mouseHeld and mouseTarget() or nil
	if target and flatDist(target, root.Position) > t.range then
		target = nil
	end
	if not target then
		target = HayRenderer.nearestHay(root.Position, t.range, unlocked) -- auto-aim (mobile + F key)
	end
	if target then
		lastSend = now
		lastTarget = target
		remotes.Collect:FireServer(target)
	end
end)

-- Auto-sell when standing at the basket ------------------------------------
task.spawn(function()
	while true do
		task.wait(0.25)
		local root = rootPart()
		local basket, d = nil, math.huge
		if root then
			basket, d = nearestBasket(root.Position)
		end
		if basket and (player:GetAttribute("Bag") or 0) > 0 and d <= Config.SellReach then
			remotes.Sell:FireServer()
			task.wait(0.5)
		end
	end
end)

-- Tool swing (local only: tweens the grip weld the server made) ------------
local gripBase = {} -- weld -> resting C0
local SWING_DOWN = TweenInfo.new(0.08, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local SWING_UP = TweenInfo.new(0.18, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
local function swing()
	local c = player.Character
	local tool = c and c:FindFirstChild("HayTool")
	local weld = tool and tool:FindFirstChild("HayGrip")
	if not weld then
		return
	end
	local base = gripBase[weld]
	if not base then
		base = weld.C0
		gripBase[weld] = base
	end
	local down = TweenService:Create(weld, SWING_DOWN, { C0 = base * CFrame.Angles(math.rad(-40), 0, 0) })
	down.Completed:Once(function()
		TweenService:Create(weld, SWING_UP, { C0 = base }):Play()
	end)
	down:Play()
end

-- Basket glows while you're carrying hay and close to it ------------------
local basketGlow = Instance.new("Highlight")
basketGlow.FillColor = Color3.fromRGB(120, 255, 140)
basketGlow.OutlineColor = Color3.fromRGB(255, 255, 255)
basketGlow.FillTransparency = 0.6
basketGlow.Enabled = false
task.spawn(function()
	while true do
		task.wait(0.2)
		local root = rootPart()
		local basket, d = nil, math.huge
		if root then
			basket, d = nearestBasket(root.Position)
		end
		if basket and basketGlow.Adornee ~= basket then
			basketGlow.Adornee = basket
			basketGlow.Parent = basket
		end
		basketGlow.Enabled = basket ~= nil and (player:GetAttribute("Bag") or 0) > 0 and d <= 30
	end
end)

-- Locked doors: hide locally once this player owns the room ----------------
local function refreshLock(door)
	local id = door:GetAttribute("RoomId")
	local open = id and unlocked(id)
	door.CanCollide = not open
	door.Transparency = open and 1 or 0
	for _, d in door:GetDescendants() do
		if d:IsA("SurfaceGui") or d:IsA("ProximityPrompt") then
			d.Enabled = not open
		end
	end
end
local function refreshLocks()
	for _, door in CollectionService:GetTagged("RoomLock") do
		refreshLock(door)
	end
end
CollectionService:GetInstanceAddedSignal("RoomLock"):Connect(refreshLock)
player.AttributeChanged:Connect(function(name)
	if string.sub(name, 1, 9) == "Unlocked_" then
		refreshLocks()
	end
end)
refreshLocks()

-- Which room am I in? Drives the % bar. --------------------------------------
task.spawn(function()
	while true do
		task.wait(0.25)
		local root = rootPart()
		local id = root and HayRenderer.roomAt(root.Position)
		if id then
			UI.setRoom(id)
		elseif root and root.Position.Z > 20 and root.Position.Z < 35 and math.abs(root.Position.X) < 21 then
			UI.setRoom("Bedroom") -- standing on the Bedroom landing
		end
	end
end)

-- Server events -----------------------------------------------------------
remotes.Notify.OnClientEvent:Connect(function(kind, a, b, c)
	if kind == "Collected" then
		swing()
		if lastTarget then
			Effects.floatText(lastTarget + Vector3.new(0, 3, 0), "+" .. a, b and Color3.fromRGB(255, 215, 60) or Color3.fromRGB(255, 255, 255))
			local root = rootPart()
			if root then
				Effects.flyChunks(lastTarget + Vector3.new(0, 1.5, 0), root, math.clamp(a, 1, 6), b)
			end
		end
		UI.bagPulse()
		Effects.sound("Collect", 0.35, 0.05)
		if a >= 10 then
			Effects.punch(math.min(6, a / 8))
		end
		if b then
			UI.toast("GOLDEN HAY!", Color3.fromRGB(255, 215, 60))
		end
	elseif kind == "BagFull" then
		UI.flashBagFull()
	elseif kind == "Sold" then
		UI.cashPopup(a)
		Effects.sound("Sell", 0.7)
		Effects.punch(3)
		local root = rootPart()
		local basket = root and nearestBasket(root.Position)
		if basket then
			Effects.burst("Cash", basket.Position + Vector3.new(0, 2, 0), math.clamp(a, 8, 40))
		end
	elseif kind == "Bought" then
		Effects.sound("Buy", 0.8)
		Effects.punch(5)
		UI.toast("Hayley: " .. Config.ShopLines[math.random(#Config.ShopLines)], Color3.fromRGB(255, 150, 200))
		local root = rootPart()
		if root then
			Effects.burst("Gold", root.Position, 30)
		end
	elseif kind == "LostItem" then
		UI.toast(c .. " found the " .. a .. "!  +$" .. b, Color3.fromRGB(150, 220, 255))
		Effects.sound("Buy", 0.6)
	elseif kind == "MapComplete" then
		UI.celebrate(a, b)
		Effects.punch(8)
		local root = rootPart()
		if root then
			Effects.burst("Gold", root.Position + Vector3.new(0, 4, 0), 80)
			Effects.burst("Cash", root.Position + Vector3.new(0, 4, 0), 60)
		end
	elseif kind == "MapReset" then
		HayRenderer.reload(a)
		UI.toast("The hay is back... clean it again!")
	elseif kind == "RoomUnlocked" then
		UI.toast(string.upper(a) .. " UNLOCKED!  Hay here is worth x" .. b, Color3.fromRGB(150, 255, 170))
		Effects.sound("Buy", 0.9)
		Effects.punch(7)
		local root = rootPart()
		if root then
			Effects.burst("Gold", root.Position + Vector3.new(0, 3, 0), 60)
		end
	elseif kind == "Rebirthed" then
		UI.celebrate(nil, nil, "REBIRTH " .. a .. "!  Cash x" .. string.format("%.1f", b))
		Effects.sound("Buy", 1)
		Effects.punch(10)
		local root = rootPart()
		if root then
			Effects.burst("Gold", root.Position + Vector3.new(0, 3, 0), 120)
		end
	elseif kind == "Toast" then
		UI.toast(a, Color3.fromRGB(255, 160, 160))
	elseif kind == "OpenShop" then
		UI.openShop(true)
	end
end)

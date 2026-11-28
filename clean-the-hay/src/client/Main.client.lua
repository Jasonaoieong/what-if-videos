-- Client entry: input, aiming, auto-sell, and reacting to server events.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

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

-- Collect loop ------------------------------------------------------------
local lastSend = 0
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
		target = HayRenderer.nearestHay(root.Position, t.range) -- auto-aim (mobile + F key)
	end
	if target then
		lastSend = now
		remotes.Collect:FireServer(target)
	end
end)

-- Auto-sell when standing at the basket ------------------------------------
task.spawn(function()
	while true do
		task.wait(0.25)
		local root = rootPart()
		local room = workspace:FindFirstChild("Bedroom")
		local basket = room and room:FindFirstChild("SellBasket")
		if root and basket and (player:GetAttribute("Bag") or 0) > 0 and flatDist(root.Position, basket.Position) <= Config.SellReach then
			remotes.Sell:FireServer()
			task.wait(0.5)
		end
	end
end)

-- Server events -----------------------------------------------------------
remotes.Notify.OnClientEvent:Connect(function(kind, a, b, c)
	if kind == "Collected" then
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
		local basket = workspace.Bedroom:FindFirstChild("SellBasket")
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
		UI.celebrate(a)
		Effects.punch(8)
		local root = rootPart()
		if root then
			Effects.burst("Gold", root.Position + Vector3.new(0, 4, 0), 80)
			Effects.burst("Cash", root.Position + Vector3.new(0, 4, 0), 60)
		end
	elseif kind == "MapReset" then
		HayRenderer.reload()
		UI.toast("The hay is back... clean it again!")
	elseif kind == "OpenShop" then
		UI.openShop(true)
	end
end)

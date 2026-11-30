-- Server entry: builds the map, owns hay data, validates every collect / sell / buy.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local HayGrid = require(script.Parent:WaitForChild("HayGrid"))
local MapBuilder = require(script.Parent:WaitForChild("MapBuilder"))
local DataService = require(script.Parent:WaitForChild("DataService"))
local ToolVisuals = require(script.Parent:WaitForChild("ToolVisuals"))

-- Remotes ---------------------------------------------------------------
local remotes = Instance.new("Folder")
remotes.Name = "Remotes"
local function newRemote(name)
	local r = Instance.new("RemoteEvent")
	r.Name = name
	r.Parent = remotes
	return r
end
local CollectRE = newRemote("Collect")
local SellRE = newRemote("Sell")
local BuyRE = newRemote("Buy")
local HayDeltaRE = newRemote("HayDelta")
local NotifyRE = newRemote("Notify")
local SnapshotRF = Instance.new("RemoteFunction")
SnapshotRF.Name = "GetHaySnapshot"
SnapshotRF.Parent = remotes

-- Map + hay -------------------------------------------------------------
local map = MapBuilder.buildBedroom(20, 20, Config.CellSize)
local grid = HayGrid.new(map.origin, map.cellsX, map.cellsZ)
grid:blockRects(map.blocked)
grid:fill()
local lostItems = grid:pickLostItems()
local completing = false

workspace:SetAttribute("MapName", "Bedroom")
workspace:SetAttribute("CleanPercent", 0)

SnapshotRF.OnServerInvoke = function()
	return grid:snapshot()
end
remotes.Parent = ReplicatedStorage -- parent last so clients see everything ready

map.shopPrompt.Triggered:Connect(function(player)
	NotifyRE:FireClient(player, "OpenShop")
end)

-- Helpers ---------------------------------------------------------------
local function rootOf(player)
	local c = player.Character
	return c and c:FindFirstChild("HumanoidRootPart")
end

local function flatDist(a: Vector3, b: Vector3)
	return Vector3.new(a.X - b.X, 0, a.Z - b.Z).Magnitude
end

local function addCash(player, amount)
	player:SetAttribute("Cash", (player:GetAttribute("Cash") or 0) + amount)
end

local function checkComplete()
	if completing or grid:cleanFraction() < Config.CompleteThreshold then
		return
	end
	completing = true
	for _, p in Players:GetPlayers() do
		addCash(p, Config.CompleteBonus)
	end
	NotifyRE:FireAllClients("MapComplete", Config.CompleteBonus)
	task.delay(Config.RegrowDelay, function()
		grid:fill()
		lostItems = grid:pickLostItems()
		workspace:SetAttribute("CleanPercent", 0)
		NotifyRE:FireAllClients("MapReset")
		completing = false
	end)
end

-- Players ---------------------------------------------------------------
local function onPlayerAdded(player)
	local data, loaded = DataService.load(player)
	player:SetAttribute("Cash", data.Cash)
	player:SetAttribute("ToolLevel", math.clamp(data.ToolLevel, 1, #Config.Tools))
	player:SetAttribute("BagLevel", math.clamp(data.BagLevel, 1, #Config.Bags))
	player:SetAttribute("Bag", 0)
	player:SetAttribute("BagValue", 0)
	player:SetAttribute("DataLoaded", loaded)
	ToolVisuals.track(player)

	local ls = Instance.new("Folder")
	ls.Name = "leaderstats"
	local cash = Instance.new("IntValue")
	cash.Name = "Cash"
	cash.Value = data.Cash
	cash.Parent = ls
	ls.Parent = player
	player:GetAttributeChangedSignal("Cash"):Connect(function()
		cash.Value = player:GetAttribute("Cash")
	end)
end
Players.PlayerAdded:Connect(onPlayerAdded)
for _, p in Players:GetPlayers() do
	task.spawn(onPlayerAdded, p)
end

local lastCollect = {}
Players.PlayerRemoving:Connect(function(player)
	lastCollect[player] = nil
	DataService.save(player)
end)

game:BindToClose(function()
	for _, p in Players:GetPlayers() do
		task.spawn(DataService.save, p)
	end
	task.wait(2)
end)

task.spawn(function()
	while true do
		task.wait(60)
		for _, p in Players:GetPlayers() do
			task.spawn(DataService.save, p)
		end
	end
end)

-- Collect ---------------------------------------------------------------
CollectRE.OnServerEvent:Connect(function(player, pos)
	if typeof(pos) ~= "Vector3" or completing then
		return
	end
	local tool = Config.Tools[player:GetAttribute("ToolLevel") or 1]
	local bagInfo = Config.Bags[player:GetAttribute("BagLevel") or 1]
	if not tool or not bagInfo then
		return
	end

	local now = os.clock()
	if now - (lastCollect[player] or 0) < tool.cooldown * 0.85 then
		return
	end
	lastCollect[player] = now

	local root = rootOf(player)
	if not root or flatDist(pos, root.Position) > tool.range + 4 then
		return
	end
	-- No collecting while standing in the sell zone, or auto-sell empties the bag every clump and bag size stops mattering.
	if flatDist(root.Position, map.basket.Position) <= Config.SellReach + 4 then
		return
	end

	local bag = player:GetAttribute("Bag")
	if not bag then
		return -- data still loading
	end
	local space = bagInfo.capacity - bag
	if space <= 0 then
		NotifyRE:FireClient(player, "BagFull")
		return
	end

	local cx, cz = grid:worldToCell(pos)
	if not cx then
		return
	end
	local removed, value, cleared = grid:collect(cx, cz, tool.radius, tool.units, space)
	if removed == 0 then
		return
	end

	player:SetAttribute("Bag", bag + removed)
	player:SetAttribute("BagValue", player:GetAttribute("BagValue") + value)
	NotifyRE:FireClient(player, "Collected", removed, value > removed)

	for _, i in cleared do
		local item = lostItems[i]
		if item then
			lostItems[i] = nil
			addCash(player, item.reward)
			NotifyRE:FireAllClients("LostItem", item.name, item.reward, player.DisplayName)
		end
	end

	if bag + removed >= bagInfo.capacity then
		NotifyRE:FireClient(player, "BagFull")
	end
	checkComplete()
end)

-- Sell ------------------------------------------------------------------
SellRE.OnServerEvent:Connect(function(player)
	local root = rootOf(player)
	if not root or flatDist(root.Position, map.basket.Position) > Config.SellReach + 4 then
		return
	end
	if (player:GetAttribute("Bag") or 0) <= 0 then
		return
	end
	local amount = math.floor(player:GetAttribute("BagValue") * Config.ClumpValue + 0.5)
	addCash(player, amount)
	player:SetAttribute("Bag", 0)
	player:SetAttribute("BagValue", 0)
	NotifyRE:FireClient(player, "Sold", amount)
end)

-- Buy -------------------------------------------------------------------
BuyRE.OnServerEvent:Connect(function(player, kind)
	local cash = player:GetAttribute("Cash")
	if not cash then
		return
	end
	if kind == "Tool" then
		local nextLevel = player:GetAttribute("ToolLevel") + 1
		local t = Config.Tools[nextLevel]
		if t and cash >= t.price then
			player:SetAttribute("Cash", cash - t.price)
			player:SetAttribute("ToolLevel", nextLevel)
			NotifyRE:FireClient(player, "Bought", t.name)
		end
	elseif kind == "Bag" then
		local nextLevel = player:GetAttribute("BagLevel") + 1
		local b = Config.Bags[nextLevel]
		if b and cash >= b.price then
			player:SetAttribute("Cash", cash - b.price)
			player:SetAttribute("BagLevel", nextLevel)
			NotifyRE:FireClient(player, "Bought", "Bag (" .. b.capacity .. ")")
		end
	end
end)

-- Replicate hay changes in batches (10x per second) -----------------------
local acc = 0
RunService.Heartbeat:Connect(function(dt)
	acc += dt
	if acc < 0.1 then
		return
	end
	acc = 0
	local idx, vals = grid:takeDirty()
	if #idx > 0 then
		HayDeltaRE:FireAllClients(idx, vals)
		workspace:SetAttribute("CleanPercent", math.floor(grid:cleanFraction() * 100))
	end
end)

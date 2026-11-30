-- Server entry: builds the house, owns hay data per room, validates every collect / sell / buy / unlock / rebirth.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local HayGrid = require(script.Parent:WaitForChild("HayGrid"))
local MapBuilder = require(script.Parent:WaitForChild("MapBuilder"))
local House = require(script.Parent:WaitForChild("House"))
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

-- House + hay -----------------------------------------------------------
local rooms = {} -- id -> { def, grid, lostItems, completing, basket }
local roomOrder = {}
local baskets = {}

local function addRoom(def, geo)
	local grid = HayGrid.new(geo.origin, geo.cellsX, geo.cellsZ)
	grid:blockRects(geo.blocked)
	grid:fill()
	rooms[def.id] = { def = def, grid = grid, lostItems = grid:pickLostItems(), completing = false }
	table.insert(roomOrder, def.id)
	table.insert(baskets, geo.basket)
	workspace:SetAttribute("Clean_" .. def.id, 0)
end

local bedroom = MapBuilder.buildBedroom(20, 20, Config.CellSize)
local houseGeo = House.build()
for _, def in Config.Rooms do
	if def.id == "Bedroom" then
		addRoom(def, bedroom)
	elseif houseGeo[def.id] then
		addRoom(def, houseGeo[def.id])
	end
end

SnapshotRF.OnServerInvoke = function()
	local out = {}
	for id, r in rooms do
		out[id] = r.grid:snapshot()
	end
	return out
end
remotes.Parent = ReplicatedStorage -- parent last so clients see everything ready

bedroom.shopPrompt.Triggered:Connect(function(player)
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

local function isUnlocked(player, id)
	return id == "Bedroom" or player:GetAttribute("Unlocked_" .. id) == true
end

local function roomAt(pos: Vector3)
	for id, r in rooms do
		local cx, cz = r.grid:worldToCell(pos)
		if cx then
			return id, r, cx, cz
		end
	end
end

local function nearBasket(pos: Vector3, extra)
	for _, b in baskets do
		if flatDist(pos, b.Position) <= Config.SellReach + extra then
			return b
		end
	end
end

local function rebirthPrice(player)
	return Config.RebirthBasePrice * ((player:GetAttribute("Rebirths") or 0) + 1)
end

local function sellBoost(player)
	return 1 + (player:GetAttribute("Rebirths") or 0) * Config.RebirthBoost
end

local function checkComplete(id)
	local r = rooms[id]
	if r.completing or r.grid:cleanFraction() < Config.CompleteThreshold then
		return
	end
	r.completing = true
	local bonus = Config.CompleteBonus * r.def.mult
	for _, p in Players:GetPlayers() do
		if isUnlocked(p, id) then
			addCash(p, bonus)
		end
	end
	NotifyRE:FireAllClients("MapComplete", bonus, r.def.name)
	task.delay(Config.RegrowDelay, function()
		r.grid:fill()
		r.lostItems = r.grid:pickLostItems()
		workspace:SetAttribute("Clean_" .. id, 0)
		NotifyRE:FireAllClients("MapReset", id)
		r.completing = false
	end)
end

-- Players ---------------------------------------------------------------
local function onPlayerAdded(player)
	local data, loaded = DataService.load(player)
	player:SetAttribute("Cash", data.Cash)
	player:SetAttribute("ToolLevel", math.clamp(data.ToolLevel, 1, #Config.Tools))
	player:SetAttribute("BagLevel", math.clamp(data.BagLevel, 1, #Config.Bags))
	player:SetAttribute("Rebirths", math.max(0, data.Rebirths))
	for _, id in data.Rooms do
		if rooms[id] then
			player:SetAttribute("Unlocked_" .. id, true)
		end
	end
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
	local rb = Instance.new("IntValue")
	rb.Name = "Rebirths"
	rb.Value = player:GetAttribute("Rebirths")
	rb.Parent = ls
	ls.Parent = player
	player:GetAttributeChangedSignal("Cash"):Connect(function()
		cash.Value = player:GetAttribute("Cash")
	end)
	player:GetAttributeChangedSignal("Rebirths"):Connect(function()
		rb.Value = player:GetAttribute("Rebirths")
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
	if typeof(pos) ~= "Vector3" then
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
	-- No collecting while standing in a sell zone, or auto-sell empties the bag every clump and bag size stops mattering.
	if nearBasket(root.Position, 4) then
		return
	end

	local id, r, cx, cz = roomAt(pos)
	if not id or r.completing or not isUnlocked(player, id) then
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

	local removed, value, cleared = r.grid:collect(cx, cz, tool.radius, tool.units, space)
	if removed == 0 then
		return
	end
	value *= r.def.mult

	player:SetAttribute("Bag", bag + removed)
	player:SetAttribute("BagValue", player:GetAttribute("BagValue") + value)
	NotifyRE:FireClient(player, "Collected", removed, value > removed * r.def.mult)

	for _, i in cleared do
		local item = r.lostItems[i]
		if item then
			r.lostItems[i] = nil
			local reward = item.reward * r.def.mult
			addCash(player, reward)
			NotifyRE:FireAllClients("LostItem", item.name, reward, player.DisplayName)
		end
	end

	if bag + removed >= bagInfo.capacity then
		NotifyRE:FireClient(player, "BagFull")
	end
	checkComplete(id)
end)

-- Sell ------------------------------------------------------------------
SellRE.OnServerEvent:Connect(function(player)
	local root = rootOf(player)
	if not root or not nearBasket(root.Position, 4) then
		return
	end
	if (player:GetAttribute("Bag") or 0) <= 0 then
		return
	end
	local amount = math.floor(player:GetAttribute("BagValue") * Config.ClumpValue * sellBoost(player) + 0.5)
	addCash(player, amount)
	player:SetAttribute("Bag", 0)
	player:SetAttribute("BagValue", 0)
	NotifyRE:FireClient(player, "Sold", amount)
end)

-- Buy / unlock / rebirth --------------------------------------------------
local function unlockRoom(player, id)
	local r = rooms[id]
	local cash = player:GetAttribute("Cash")
	if not r or not cash or isUnlocked(player, id) then
		return
	end
	-- rooms unlock in order
	for _, other in roomOrder do
		if other == id then
			break
		end
		if not isUnlocked(player, other) then
			NotifyRE:FireClient(player, "Toast", "Unlock the " .. rooms[other].def.name .. " first!")
			return
		end
	end
	if cash < r.def.price then
		NotifyRE:FireClient(player, "Toast", "Need $" .. r.def.price .. " to unlock the " .. r.def.name)
		return
	end
	player:SetAttribute("Cash", cash - r.def.price)
	player:SetAttribute("Unlocked_" .. id, true)
	NotifyRE:FireClient(player, "RoomUnlocked", r.def.name, r.def.mult)
end

for id, geo in houseGeo do
	geo.prompt.Triggered:Connect(function(player)
		unlockRoom(player, id)
	end)
end

BuyRE.OnServerEvent:Connect(function(player, kind, arg)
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
	elseif kind == "Room" and typeof(arg) == "string" then
		unlockRoom(player, arg)
	elseif kind == "Rebirth" then
		local price = rebirthPrice(player)
		if cash < price then
			return
		end
		local n = (player:GetAttribute("Rebirths") or 0) + 1
		player:SetAttribute("Rebirths", n)
		player:SetAttribute("Cash", 0)
		player:SetAttribute("ToolLevel", 1)
		player:SetAttribute("BagLevel", 1)
		player:SetAttribute("Bag", 0)
		player:SetAttribute("BagValue", 0)
		for _, id in roomOrder do
			if id ~= "Bedroom" then
				player:SetAttribute("Unlocked_" .. id, nil)
			end
		end
		local root = rootOf(player)
		if root then
			player.Character:PivotTo(CFrame.new(0, 3, 27))
		end
		NotifyRE:FireClient(player, "Rebirthed", n, sellBoost(player))
		DataService.save(player)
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
	for id, r in rooms do
		local idx, vals = r.grid:takeDirty()
		if #idx > 0 then
			HayDeltaRE:FireAllClients(id, idx, vals)
			workspace:SetAttribute("Clean_" .. id, math.floor(r.grid:cleanFraction() * 100))
		end
	end
end)

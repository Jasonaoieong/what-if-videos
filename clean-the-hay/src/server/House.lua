-- The rest of the house beyond the Bedroom: Hallway, Kitchen, Living Room.
-- Layout (studs, floor top at y = 0.05). Bedroom front wall is at z = 34..35 with a doorway at x [-3, 3].
--   Hallway     hay x [-40, 40], z [36, 56]
--   Kitchen     hay x [-40, -2], z [58, 96]   door at x = -21 in the z = 57 wall
--   Living Room hay x [2, 40],   z [58, 96]   door at x = 21
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local CollectionService = game:GetService("CollectionService")
local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local Decor = require(script.Parent:WaitForChild("Decor"))

local House = {}

local part, cyl, upright, C = Decor.part, Decor.cyl, Decor.upright, Decor.C
local H = 14
local CELL = Config.CellSize

local function roomDef(id)
	for _, r in Config.Rooms do
		if r.id == id then
			return r
		end
	end
end

-- Locked door: solid until the player buys the room (clients hide it locally once unlocked).
local function makeLock(model, roomId, pos: Vector3, width)
	local def = roomDef(roomId)
	local door = part({ Name = "RoomLock_" .. roomId, Size = Vector3.new(width, 9, 2.2), Position = pos + Vector3.new(0, 4.55, 0),
		Color = Color3.fromRGB(150, 102, 70), Material = Enum.Material.Wood }, model)
	door:SetAttribute("RoomId", roomId)
	CollectionService:AddTag(door, "RoomLock")
	for _, face in { Enum.NormalId.Front, Enum.NormalId.Back } do
		local sg = Instance.new("SurfaceGui")
		sg.Face = face
		sg.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
		sg.PixelsPerStud = 40
		local t = Instance.new("TextLabel")
		t.Size = UDim2.fromScale(0.9, 0.4)
		t.Position = UDim2.fromScale(0.05, 0.15)
		t.BackgroundTransparency = 1
		t.Text = "🔒 " .. string.upper(def.name) .. "\n$" .. def.price .. "  •  x" .. def.mult .. " hay"
		t.TextScaled = true
		t.Font = Enum.Font.FredokaOne
		t.TextColor3 = Color3.new(1, 1, 1)
		local st = Instance.new("UIStroke")
		st.Thickness = 3
		st.Parent = t
		t.Parent = sg
		sg.Parent = door
	end
	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = "Unlock ($" .. def.price .. ")"
	prompt.ObjectText = def.name
	prompt.HoldDuration = 0.3
	prompt.MaxActivationDistance = 10
	prompt.RequiresLineOfSight = false
	prompt.Parent = door
	return door, prompt
end

local function floor(model, name, x0, x1, z0, z1, color, material)
	part({ Name = name, Size = Vector3.new(x1 - x0, 1, z1 - z0), Position = Vector3.new((x0 + x1) / 2, -0.45, (z0 + z1) / 2),
		Color = color, Material = material }, model)
end

local function box(model, name, x0, x1, z0, z1, y0, y1, color, material)
	return part({ Name = name, Size = Vector3.new(x1 - x0, y1 - y0, z1 - z0), Position = Vector3.new((x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2),
		Color = color, Material = material or Enum.Material.SmoothPlastic }, model)
end

local function frame(model, pos: Vector3, size: Vector3, color)
	part({ Name = "Frame", Size = size + Vector3.new(0, 0.4, 0.4), Position = pos, Color = C.trim, CanCollide = false }, model)
	part({ Name = "Picture", Size = size, Position = pos + Vector3.new(pos.X < 0 and 0.06 or -0.06, 0, 0), Color = color, CanCollide = false }, model)
end

-- Each builder returns blocked rects and the basket position.
local function hallway(model)
	floor(model, "HallwayFloor", -41, 41, 35, 57, Color3.fromRGB(160, 112, 76), Enum.Material.WoodPlanks)
	local wall, low = Color3.fromRGB(205, 228, 250), Color3.fromRGB(150, 190, 230)
	Decor.wallX(model, "HallBack", -41, 41, 35.5, H, 1, { { -3, 3 } }, wall, low)
	Decor.wallZ(model, "HallLeft", 35, 57.5, -40.5, H, 1, wall, low)
	Decor.wallZ(model, "HallRight", 35, 57.5, 40.5, H, -1, wall, low)
	-- long runner rug + console tables + frames
	part({ Name = "Runner", Size = Vector3.new(70, 0.1, 5), Position = Vector3.new(0, 0.1, 46), Color = Color3.fromRGB(220, 90, 110), Material = Enum.Material.Fabric, CanCollide = false }, model)
	for _, x in { -22, 22 } do
		box(model, "ConsoleTable", x - 3, x + 3, 36, 37.6, 0, 3, C.white)
		cyl({ Name = "Vase", Size = Vector3.new(1.4, 0.8, 0.8), CFrame = upright(Vector3.new(x - 1.5, 3.7, 36.8)), Color = C.mint }, model)
		local bloom = part({ Name = "Flowers", Shape = Enum.PartType.Ball, Size = Vector3.new(1.2, 1.2, 1.2), Position = Vector3.new(x - 1.5, 4.8, 36.8),
			Color = C.pink, Material = Enum.Material.Fabric, CanCollide = false }, model)
		bloom.CastShadow = false
	end
	frame(model, Vector3.new(-40, 7.5, 42), Vector3.new(0.15, 3, 4), C.lilac)
	frame(model, Vector3.new(-40, 7.5, 50), Vector3.new(0.15, 3, 4), C.mint)
	frame(model, Vector3.new(40, 7.5, 46), Vector3.new(0.15, 4, 6), Color3.fromRGB(255, 210, 120))
	return {
		{ -25, -19, 36, 37.6 },
		{ 19, 25, 36, 37.6 },
		{ -40, -32, 48, 56 }, -- basket corner
	}, Vector3.new(-36, 1.6, 52)
end

local function kitchen(model)
	floor(model, "KitchenFloor", -41, 0, 57, 97, Color3.fromRGB(240, 240, 235), Enum.Material.Marble)
	local wall, low = Color3.fromRGB(255, 245, 200), Color3.fromRGB(150, 210, 180)
	Decor.wallX(model, "KitchenFront", -41, 0, 57, H, 1, { { -24, -18 } }, wall, low)
	Decor.wallX(model, "KitchenBack", -41, 0, 96.5, H, -1, {}, wall, low)
	Decor.wallZ(model, "KitchenLeft", 57, 97, -40.5, H, 1, wall, low)
	Decor.wallZ(model, "Divider", 57, 97, -0.5, H, -1, wall, low)
	-- counters along the back wall, with a stove and sink
	box(model, "Counter", -40, -12, 93, 96, 0, 3.4, Color3.fromRGB(120, 190, 160))
	box(model, "CounterTop", -40, -12, 92.8, 96, 3.4, 3.8, C.white)
	box(model, "Stove", -28, -24, 93, 96, 3.8, 3.9, Color3.fromRGB(50, 50, 55))
	for _, dx in { -27, -25 } do
		cyl({ Name = "Burner", Size = Vector3.new(0.05, 1.2, 1.2), CFrame = upright(Vector3.new(dx, 3.95, 94.5)), Color = Color3.fromRGB(255, 90, 60), Material = Enum.Material.Neon }, model)
	end
	box(model, "Sink", -18, -14, 93.5, 95.5, 3.8, 3.85, Color3.fromRGB(200, 210, 220), Enum.Material.Metal)
	box(model, "Fridge", -40, -35.5, 88, 92.5, 0, 9, C.white)
	box(model, "FridgeHandle", -35.6, -35.3, 89, 89.4, 3, 7, Color3.fromRGB(180, 180, 190), Enum.Material.Metal)
	-- island + stools
	box(model, "Island", -26, -16, 74, 80, 0, 3.4, Color3.fromRGB(255, 170, 150))
	box(model, "IslandTop", -26.4, -15.6, 73.6, 80.4, 3.4, 3.8, C.white)
	local fruit = part({ Name = "FruitBowl", Shape = Enum.PartType.Ball, Size = Vector3.new(1.4, 1.4, 1.4), Position = Vector3.new(-21, 4.4, 77), Color = Color3.fromRGB(255, 120, 80), CanCollide = false }, model)
	fruit.CastShadow = false
	return {
		{ -40, -12, 92.5, 96 },
		{ -40, -35, 87.5, 96 },
		{ -26.5, -15.5, 73.5, 80.5 },
		{ -40, -32, 58, 66 }, -- basket corner
	}, Vector3.new(-36, 1.6, 62)
end

local function livingRoom(model)
	floor(model, "LivingFloor", 0, 41, 57, 97, Color3.fromRGB(196, 170, 210), Enum.Material.Fabric)
	local wall, low = Color3.fromRGB(255, 225, 205), Color3.fromRGB(230, 150, 130)
	Decor.wallX(model, "LivingFront", 0, 41, 57, H, 1, { { 18, 24 } }, wall, low)
	Decor.wallX(model, "LivingBack", 0, 41, 96.5, H, -1, {}, wall, low)
	Decor.wallZ(model, "LivingRight", 57, 97, 40.5, H, -1, wall, low)
	Decor.wallZ(model, "LivingDivider", 57, 97, 0.5, H, 1, wall, low)
	-- sofa against the back wall, coffee table, TV on the right wall, bookshelf by the divider
	local sofa = Color3.fromRGB(110, 140, 220)
	box(model, "SofaBase", 13, 29, 92, 96, 0, 2.4, sofa, Enum.Material.Fabric)
	box(model, "SofaBack", 13, 29, 95, 96, 2.4, 5, sofa, Enum.Material.Fabric)
	box(model, "SofaArmL", 12, 13, 92, 96, 0, 3.4, sofa, Enum.Material.Fabric)
	box(model, "SofaArmR", 29, 30, 92, 96, 0, 3.4, sofa, Enum.Material.Fabric)
	for k, c in { C.pink, Color3.fromRGB(255, 210, 120), C.mint } do
		box(model, "Cushion", 13.5 + (k - 1) * 5.3, 17.5 + (k - 1) * 5.3, 93, 94.5, 2.4, 4.6, c, Enum.Material.Fabric)
	end
	box(model, "CoffeeTable", 17, 25, 82, 86, 0, 1.8, C.wood, Enum.Material.Wood)
	box(model, "TVStand", 37, 40, 72, 84, 0, 2.2, C.woodDark, Enum.Material.Wood)
	local tv = box(model, "TV", 38.6, 39, 73, 83, 2.6, 8.2, Color3.fromRGB(30, 30, 35))
	local screen = box(model, "TVScreen", 38.5, 38.6, 73.4, 82.6, 2.9, 7.9, Color3.fromRGB(120, 190, 255), Enum.Material.Neon)
	screen.CanCollide = false
	local _ = tv
	box(model, "Bookshelf", 1, 4, 84, 95, 0, 9, C.white)
	for row = 0, 2 do
		for k = 0, 4 do
			box(model, "Book", 1.2, 3.6, 84.6 + k * 2, 85.8 + k * 2, 1 + row * 2.8, 2.8 + row * 2.8,
				({ C.pink, C.lilac, C.mint, Color3.fromRGB(255, 210, 120) })[(row + k) % 4 + 1])
		end
	end
	cyl({ Name = "LivingRug", Size = Vector3.new(0.1, 16, 16), CFrame = upright(Vector3.new(21, 0.1, 78)), Color = Color3.fromRGB(255, 240, 220), Material = Enum.Material.Fabric, CanCollide = false }, model)
	return {
		{ 12, 30, 91.5, 96 },
		{ 16.5, 25.5, 81.5, 86.5 },
		{ 36.5, 40, 71.5, 84.5 },
		{ 0, 4.5, 83.5, 96 },
		{ 32, 40, 58, 66 }, -- basket corner
	}, Vector3.new(36, 1.6, 62)
end

local LAYOUT = {
	{ id = "Hallway", rect = { -40, 40, 36, 56 }, build = hallway, door = Vector3.new(0, 0, 35), doorWidth = 6 },
	{ id = "Kitchen", rect = { -40, -2, 58, 96 }, build = kitchen, door = Vector3.new(-21, 0, 57), doorWidth = 6 },
	{ id = "LivingRoom", rect = { 2, 40, 58, 96 }, build = livingRoom, door = Vector3.new(21, 0, 57), doorWidth = 6 },
}

-- Returns { [roomId] = { origin, cellsX, cellsZ, blocked, basket, prompt } }
function House.build()
	local model = Instance.new("Model")
	model.Name = "House"
	local out = {}
	for _, L in LAYOUT do
		local blocked, basketPos = L.build(model)
		local basket = Decor.basket(model, basketPos, Config.SellReach)
		local _, prompt = makeLock(model, L.id, L.door, L.doorWidth)
		local r = L.rect
		out[L.id] = {
			origin = Vector3.new(r[1], 0, r[3]),
			cellsX = math.floor((r[2] - r[1]) / CELL),
			cellsZ = math.floor((r[4] - r[3]) / CELL),
			blocked = blocked,
			basket = basket,
			prompt = prompt,
		}
	end
	model.Parent = workspace
	return out
end

return House

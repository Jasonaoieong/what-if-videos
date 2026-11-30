-- Builds the Bedroom from code so the prototype runs without hand-made map parts.
-- Later: replace with a hand-built map, keeping the part names (SellBasket, HayArea).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local Decor = require(script.Parent:WaitForChild("Decor"))

local MapBuilder = {}

local function part(props, parent)
	local p = Instance.new("Part")
	p.Anchored = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	for k, v in props do
		p[k] = v
	end
	p.Parent = parent
	return p
end

local function label(parent, text, color)
	local bb = Instance.new("BillboardGui")
	bb.Size = UDim2.fromOffset(200, 50)
	bb.StudsOffset = Vector3.new(0, 4, 0)
	bb.AlwaysOnTop = true
	bb.MaxDistance = 80
	local t = Instance.new("TextLabel")
	t.Size = UDim2.fromScale(1, 1)
	t.BackgroundTransparency = 1
	t.Text = text
	t.TextScaled = true
	t.Font = Enum.Font.FredokaOne
	t.TextColor3 = color
	local s = Instance.new("UIStroke")
	s.Thickness = 2
	s.Parent = t
	t.Parent = bb
	bb.Parent = parent
end

local function makeShopkeeper(cf, parent)
	local ok, rig = pcall(function()
		local desc = Instance.new("HumanoidDescription")
		desc.HeadColor = Color3.fromRGB(255, 214, 180)
		desc.LeftArmColor = desc.HeadColor
		desc.RightArmColor = desc.HeadColor
		desc.LeftLegColor = desc.HeadColor
		desc.RightLegColor = desc.HeadColor
		desc.TorsoColor = Color3.fromRGB(255, 150, 190)
		return Players:CreateHumanoidModelFromDescription(desc, Enum.HumanoidRigType.R15)
	end)
	local root
	if ok and rig then
		rig.Name = "Hayley"
		root = rig:FindFirstChild("HumanoidRootPart")
		root.Anchored = true
		local hum = rig:FindFirstChildOfClass("Humanoid")
		hum.DisplayName = "Hayley (Shop)"
		rig:PivotTo(cf + Vector3.new(0, 3, 0))
		rig.Parent = parent
	else
		root = part({ Name = "Hayley", Size = Vector3.new(2, 5, 1), CFrame = cf + Vector3.new(0, 2.5, 0), Color = Color3.fromRGB(255, 150, 190) }, parent)
		label(root, "Hayley (Shop)", Color3.new(1, 1, 1))
	end
	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = "Shop"
	prompt.ObjectText = "Hayley"
	prompt.HoldDuration = 0
	prompt.MaxActivationDistance = 12
	prompt.RequiresLineOfSight = false
	prompt.Parent = root
	return prompt
end

-- Little market stall behind Hayley: counter, striped awning, sign.
local function makeStall(model, base: Vector3)
	local wood = Color3.fromRGB(150, 102, 70)
	local cx = base.X - 2.6 -- counter sits between Hayley and the room
	part({ Name = "StallCounter", Size = Vector3.new(1.6, 3, 7), Position = Vector3.new(cx, 1.55, base.Z), Material = Enum.Material.Wood, Color = wood }, model)
	part({ Name = "CounterTop", Size = Vector3.new(2, 0.3, 7.4), Position = Vector3.new(cx, 3.2, base.Z), Color = Color3.fromRGB(255, 250, 245) }, model)
	for _, dz in { -3.6, 3.6 } do
		part({ Name = "StallPost", Size = Vector3.new(0.5, 9, 0.5), Position = Vector3.new(cx, 4.5, base.Z + dz), Color = Color3.fromRGB(255, 250, 245) }, model)
	end
	for k = 0, 5 do
		part({ Name = "Awning", Size = Vector3.new(4, 0.3, 1.25),
			CFrame = CFrame.new(cx + 0.6, 9, base.Z - 3.1 + k * 1.24) * CFrame.Angles(0, 0, math.rad(-18)),
			Color = k % 2 == 0 and Color3.fromRGB(255, 130, 180) or Color3.fromRGB(255, 250, 245), Material = Enum.Material.Fabric, CanCollide = false }, model)
	end
	-- goods on the counter: tiny tool props
	for k, c in { Color3.fromRGB(255, 200, 80), Color3.fromRGB(150, 225, 200), Color3.fromRGB(180, 150, 235) } do
		part({ Name = "Goods", Size = Vector3.new(0.8, 0.8, 0.8), Position = Vector3.new(cx, 3.75, base.Z - 2.4 + k * 1.2), Color = c, CanCollide = false }, model)
	end
	local sign = part({ Name = "StallSign", Size = Vector3.new(0.3, 1.6, 6), Position = Vector3.new(cx - 1.2, 10.2, base.Z), Color = Color3.fromRGB(255, 130, 180) }, model)
	local sg = Instance.new("SurfaceGui")
	sg.Face = Enum.NormalId.Left -- faces -X, toward the room
	sg.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	sg.PixelsPerStud = 50
	local t = Instance.new("TextLabel")
	t.Size = UDim2.fromScale(1, 1)
	t.BackgroundTransparency = 1
	t.Text = "HAYLEY'S SHOP"
	t.TextScaled = true
	t.Font = Enum.Font.FredokaOne
	t.TextColor3 = Color3.new(1, 1, 1)
	local st = Instance.new("UIStroke")
	st.Thickness = 3
	st.Color = Color3.fromRGB(120, 40, 80)
	st.Parent = t
	t.Parent = sg
	sg.Parent = sign
end

-- Returns map info: model, origin (grid corner), cellsX, cellsZ, blocked rects, basket, shopPrompt
function MapBuilder.buildBedroom(cellsX, cellsZ, cellSize)
	local model = Instance.new("Model")
	model.Name = "Bedroom"

	local w, d = cellsX * cellSize, cellsZ * cellSize
	local landing, H = 14, 14
	local totalD = d + landing

	-- Floor: hay area z in [-d/2, d/2], landing z in [d/2, d/2 + landing]. Floor top at y = 0.
	part({ Name = "Floor", Size = Vector3.new(w, 1, totalD), Position = Vector3.new(0, -0.45, landing / 2), -- top at y=0.05 so it never z-fights a Baseplate at y=0
		Material = Enum.Material.WoodPlanks, Color = Color3.fromRGB(176, 128, 88) }, model)
	-- Rug strip marks where the hay starts
	part({ Name = "Doormat", Size = Vector3.new(w, 0.1, 1.5), Position = Vector3.new(0, 0.1, d / 2 + 0.75),
		Material = Enum.Material.Fabric, Color = Color3.fromRGB(120, 80, 160), CanCollide = false }, model)

	-- Walls, furniture, lighting (hay can't be on furniture cells)
	local blocked = Decor.furnish(model, w, d, landing, H)

	-- Spawn on the landing, facing the hay. Turn off any template spawns (Baseplate has one at 0,0,0 = inside the hay).
	for _, s in workspace:GetDescendants() do
		if s:IsA("SpawnLocation") then
			s.Enabled = false
			s.Transparency = 1
			s.CanCollide = false
			for _, d in s:GetChildren() do
				if d:IsA("Decal") then
					d.Transparency = 1
				end
			end
		end
	end
	local spawn = Instance.new("SpawnLocation")
	spawn.Anchored = true
	spawn.Neutral = true
	spawn.Size = Vector3.new(6, 0.2, 6)
	spawn.Position = Vector3.new(0, 0.1, d / 2 + landing / 2)
	spawn.Transparency = 1
	spawn.CanCollide = false
	spawn.Duration = 0
	spawn.Parent = model

	-- Sell basket: woven tub full of hay, with a floor ring showing the sell zone
	local bpos = Vector3.new(-w / 2 + 4, 1.6, d / 2 + landing - 3)
	local basket = part({ Name = "SellBasket", Shape = Enum.PartType.Cylinder, Size = Vector3.new(3, 5, 5),
		CFrame = CFrame.new(bpos) * CFrame.Angles(0, 0, math.rad(90)), Material = Enum.Material.Fabric, Color = Color3.fromRGB(196, 140, 80) }, model)
	part({ Name = "BasketRim", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.5, 5.6, 5.6),
		CFrame = CFrame.new(bpos + Vector3.new(0, 1.5, 0)) * CFrame.Angles(0, 0, math.rad(90)), Material = Enum.Material.Wood, Color = Color3.fromRGB(130, 85, 50) }, model)
	local fill = part({ Name = "BasketHay", Shape = Enum.PartType.Ball, Size = Vector3.new(4.6, 4.6, 4.6), Position = bpos + Vector3.new(0, 1.2, 0),
		Material = Enum.Material.Grass, Color = Color3.fromRGB(236, 196, 96), CanCollide = false }, model)
	local mesh = Instance.new("SpecialMesh")
	mesh.MeshType = Enum.MeshType.Sphere
	mesh.Scale = Vector3.new(1, 0.45, 1)
	mesh.Parent = fill
	part({ Name = "SellRing", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.05, Config.SellReach * 2, Config.SellReach * 2),
		CFrame = CFrame.new(bpos.X, 0.13, bpos.Z) * CFrame.Angles(0, 0, math.rad(90)), Material = Enum.Material.Neon,
		Color = Color3.fromRGB(110, 255, 140), Transparency = 0.75, CanCollide = false, CanQuery = false, CastShadow = false }, model)
	label(basket, "SELL HAY", Color3.fromRGB(120, 255, 120))

	makeStall(model, Vector3.new(w / 2 - 5, 0, d / 2 + landing / 2))
	local shopPrompt = makeShopkeeper(CFrame.lookAt(Vector3.new(w / 2 - 5, 0, d / 2 + landing / 2), Vector3.new(0, 0, d / 2 + landing / 2)), model)

	model.Parent = workspace
	return {
		model = model,
		origin = Vector3.new(-w / 2, 0, -d / 2),
		cellsX = cellsX,
		cellsZ = cellsZ,
		blocked = blocked,
		basket = basket,
		shopPrompt = shopPrompt,
	}
end

return MapBuilder

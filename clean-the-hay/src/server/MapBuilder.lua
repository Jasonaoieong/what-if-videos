-- Builds the Bedroom from code so the prototype runs without hand-made map parts.
-- Later: replace with a hand-built map, keeping the part names (SellBasket, HayArea).
local Players = game:GetService("Players")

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

-- Returns map info: model, origin (grid corner), cellsX, cellsZ, blocked rects, basket, shopPrompt
function MapBuilder.buildBedroom(cellsX, cellsZ, cellSize)
	local model = Instance.new("Model")
	model.Name = "Bedroom"

	local w, d = cellsX * cellSize, cellsZ * cellSize
	local landing, H = 14, 14
	local totalD = d + landing
	local wallColor = Color3.fromRGB(246, 205, 218)

	-- Floor: hay area z in [-d/2, d/2], landing z in [d/2, d/2 + landing]. Floor top at y = 0.
	part({ Name = "Floor", Size = Vector3.new(w, 1, totalD), Position = Vector3.new(0, -0.45, landing / 2), -- top at y=0.05 so it never z-fights a Baseplate at y=0
		Material = Enum.Material.WoodPlanks, Color = Color3.fromRGB(176, 128, 88) }, model)
	part({ Name = "WallBack", Size = Vector3.new(w + 2, H, 1), Position = Vector3.new(0, H / 2, -d / 2 - 0.5), Color = wallColor }, model)
	part({ Name = "WallFront", Size = Vector3.new(w + 2, H, 1), Position = Vector3.new(0, H / 2, d / 2 + landing + 0.5), Color = wallColor }, model)
	part({ Name = "WallLeft", Size = Vector3.new(1, H, totalD + 2), Position = Vector3.new(-w / 2 - 0.5, H / 2, landing / 2), Color = wallColor }, model)
	part({ Name = "WallRight", Size = Vector3.new(1, H, totalD + 2), Position = Vector3.new(w / 2 + 0.5, H / 2, landing / 2), Color = wallColor }, model)
	-- Rug strip marks where the hay starts
	part({ Name = "Doormat", Size = Vector3.new(w, 0.1, 1.5), Position = Vector3.new(0, 0.05, d / 2 + 0.75),
		Material = Enum.Material.Fabric, Color = Color3.fromRGB(120, 80, 160), CanCollide = false }, model)

	-- Furniture (hay can't be on these cells)
	part({ Name = "Bed", Size = Vector3.new(8, 3, 12), Position = Vector3.new(-w / 2 + 4, 1.5, -d / 2 + 6),
		Material = Enum.Material.Fabric, Color = Color3.fromRGB(255, 240, 245) }, model)
	part({ Name = "Pillow", Size = Vector3.new(6, 1, 2.5), Position = Vector3.new(-w / 2 + 4, 3.5, -d / 2 + 1.8),
		Material = Enum.Material.Fabric, Color = Color3.fromRGB(255, 180, 210) }, model)
	part({ Name = "Dresser", Size = Vector3.new(6, 5, 3), Position = Vector3.new(w / 2 - 3, 2.5, -d / 2 + 1.5),
		Material = Enum.Material.Wood, Color = Color3.fromRGB(140, 95, 65) }, model)
	local blocked = {
		{ -w / 2, -w / 2 + 8, -d / 2, -d / 2 + 12 },
		{ w / 2 - 6, w / 2, -d / 2, -d / 2 + 3 },
	}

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

	-- Sell basket
	local basket = part({ Name = "SellBasket", Size = Vector3.new(5, 3, 5), Position = Vector3.new(-w / 2 + 4, 1.5, d / 2 + landing - 3),
		Material = Enum.Material.Wood, Color = Color3.fromRGB(150, 100, 50) }, model)
	label(basket, "SELL HAY", Color3.fromRGB(120, 255, 120))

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

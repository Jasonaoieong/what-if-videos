-- Puts a cosmetic model of the player's current tool in their right hand. Server-side so everyone sees it.
-- Gameplay never reads these parts; the client only tweens the grip weld for a local swing.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))

local ToolVisuals = {}

local WOOD = Color3.fromRGB(150, 102, 70)
local METAL = Color3.fromRGB(210, 215, 225)
local PINK = Color3.fromRGB(255, 140, 190)
local MINT = Color3.fromRGB(140, 225, 200)
local LILAC = Color3.fromRGB(180, 150, 235)

-- Tool local space: grip at the origin, tool points along -Z (forward out of the hand).
local function piece(model, handle, size, cf, color, material, shape)
	local p = Instance.new("Part")
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = material or Enum.Material.SmoothPlastic
	if shape then
		p.Shape = shape
	end
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.Massless = true
	p.Anchored = false
	p.Parent = model
	if handle then
		local wc = Instance.new("WeldConstraint")
		wc.Part0 = handle
		wc.Part1 = p
		wc.Parent = p
	end
	return p
end

local function pole(model, handle, length, color, thick)
	thick = thick or 0.28
	return piece(model, handle, Vector3.new(thick, thick, length), CFrame.new(0, 0, -length / 2 + 0.6), color, Enum.Material.Wood)
end

local BUILDERS = {
	Grabber = function(m, h)
		pole(m, h, 4, MINT, 0.22)
		for _, s in { -1, 1 } do
			piece(m, h, Vector3.new(0.15, 0.15, 0.9), CFrame.new(s * 0.22, 0, -3.7) * CFrame.Angles(0, s * math.rad(20), 0), METAL, Enum.Material.Metal)
		end
		piece(m, h, Vector3.new(0.6, 0.35, 0.35), CFrame.new(0, 0, 0.3), PINK) -- trigger grip
	end,
	Rake = function(m, h)
		pole(m, h, 5, WOOD)
		piece(m, h, Vector3.new(2.8, 0.3, 0.3), CFrame.new(0, 0, -4.4), PINK)
		for k = -2, 2 do
			piece(m, h, Vector3.new(0.14, 0.9, 0.14), CFrame.new(k * 0.6, -0.45, -4.4), METAL, Enum.Material.Metal)
		end
	end,
	Scoop = function(m, h)
		pole(m, h, 3.6, WOOD)
		piece(m, h, Vector3.new(2.6, 0.2, 2.4), CFrame.new(0, -0.1, -4.2), PINK, Enum.Material.Metal)
		for _, s in { -1, 1 } do
			piece(m, h, Vector3.new(0.2, 0.7, 2.4), CFrame.new(s * 1.3, 0.15, -4.2), PINK, Enum.Material.Metal)
		end
		piece(m, h, Vector3.new(2.6, 0.7, 0.2), CFrame.new(0, 0.15, -3), PINK, Enum.Material.Metal)
	end,
	Pitchfork = function(m, h)
		pole(m, h, 6.2, WOOD)
		piece(m, h, Vector3.new(1.6, 0.22, 0.22), CFrame.new(0, 0, -5.5), METAL, Enum.Material.Metal)
		for k = -1, 1 do
			piece(m, h, Vector3.new(0.14, 0.14, 1.8), CFrame.new(k * 0.7, 0, -6.4), METAL, Enum.Material.Metal)
		end
	end,
	Blower = function(m, h)
		piece(m, h, Vector3.new(1.4, 1.6, 2), CFrame.new(0, 0.3, -0.4), MINT)
		piece(m, h, Vector3.new(1.42, 0.25, 2.02), CFrame.new(0, 0.6, -0.4), PINK, Enum.Material.Neon)
		piece(m, h, Vector3.new(0.7, 0.7, 3.4), CFrame.new(0, 0, -3), Color3.fromRGB(255, 220, 120))
		piece(m, h, Vector3.new(1.1, 1.1, 0.4), CFrame.new(0, 0, -4.8), PINK)
	end,
	Tornado = function(m, h)
		piece(m, h, Vector3.new(0.3, 0.3, 2.5), CFrame.new(0, 0, -1.2), METAL, Enum.Material.Metal)
		for k = 0, 3 do
			local r = 0.6 + k * 0.45
			piece(m, h, Vector3.new(r * 2, 0.35, r * 2), CFrame.new(0, -0.2 + k * 0.5, -3.4) * CFrame.Angles(0, k * 0.6, 0),
				Color3.fromRGB(170, 230, 255), Enum.Material.Neon, Enum.PartType.Cylinder)
		end
	end,
	Vacuum = function(m, h)
		piece(m, h, Vector3.new(1.3, 1.3, 2.2), CFrame.new(0, 0.2, -0.6), LILAC)
		piece(m, h, Vector3.new(1.32, 0.3, 2.22), CFrame.new(0, 0.2, -0.6), Color3.fromRGB(255, 230, 120), Enum.Material.Neon)
		piece(m, h, Vector3.new(0.5, 0.5, 3), CFrame.new(0, -0.1, -3.1), METAL, Enum.Material.Metal)
		piece(m, h, Vector3.new(2.2, 0.45, 0.9), CFrame.new(0, -0.2, -4.8), PINK)
	end,
}

function ToolVisuals.equip(player)
	local character = player.Character
	if not character then
		return
	end
	local old = character:FindFirstChild("HayTool")
	if old then
		old:Destroy()
	end
	local tool = Config.Tools[player:GetAttribute("ToolLevel") or 1]
	local build = tool and BUILDERS[tool.id]
	if not build then
		return -- Bare Hands: nothing to hold
	end
	local hand = character:FindFirstChild("RightHand")
	local gripOffset = CFrame.new(0, -0.3, 0)
	if not hand then
		hand = character:FindFirstChild("Right Arm") -- R6
		gripOffset = CFrame.new(0, -1, 0)
	end
	if not hand then
		return
	end

	local model = Instance.new("Model")
	model.Name = "HayTool"
	local handle = piece(model, nil, Vector3.new(0.3, 0.3, 0.3), CFrame.new(), WOOD)
	handle.Name = "Handle"
	handle.Transparency = 1
	model.PrimaryPart = handle
	build(model, handle)

	local weld = Instance.new("Weld")
	weld.Name = "HayGrip"
	weld.Part0 = hand
	weld.Part1 = handle
	weld.C0 = gripOffset * CFrame.Angles(math.rad(-35), 0, 0) -- tool tips down toward the hay
	weld.Parent = model
	model:PivotTo(hand.CFrame * weld.C0)
	model.Parent = character
end

-- Burlap sack on the back that swells as the bag fills.
local function sackSize(player)
	local bag = Config.Bags[player:GetAttribute("BagLevel") or 1]
	local fill = bag and math.clamp((player:GetAttribute("Bag") or 0) / bag.capacity, 0, 1) or 0
	return 1.1 + fill * 1.2
end

function ToolVisuals.updateSack(player)
	local character = player.Character
	local sack = character and character:FindFirstChild("HaySack")
	if not sack then
		return
	end
	local size = sackSize(player)
	sack.Size = Vector3.new(size, size * 1.1, size * 0.8)
	sack.HayFill.Size = Vector3.new(size * 0.8, size * 0.35, size * 0.65)
	-- keep the sack resting against the back as it grows
	sack.SackWeld.C0 = CFrame.new(0, 0.1 + size * 0.15, 0.55 + size * 0.4)
	sack.HayFill.FillWeld.C0 = CFrame.new(0, size * 0.5, 0)
end

function ToolVisuals.equipSack(player)
	local character = player.Character
	if not character then
		return
	end
	local torso = character:FindFirstChild("UpperTorso") or character:FindFirstChild("Torso")
	if not torso or character:FindFirstChild("HaySack") then
		return
	end
	local sack = Instance.new("Part")
	sack.Name = "HaySack"
	sack.Color = Color3.fromRGB(190, 150, 100)
	sack.Material = Enum.Material.Fabric
	sack.CanCollide = false
	sack.CanQuery = false
	sack.CanTouch = false
	sack.Massless = true
	local mesh = Instance.new("SpecialMesh")
	mesh.MeshType = Enum.MeshType.Sphere
	mesh.Parent = sack
	local w = Instance.new("Weld")
	w.Name = "SackWeld"
	w.Part0 = torso
	w.Part1 = sack
	w.Parent = sack

	local fill = Instance.new("Part")
	fill.Name = "HayFill"
	fill.Color = Color3.fromRGB(250, 205, 90)
	fill.Material = Enum.Material.Grass
	fill.CanCollide = false
	fill.CanQuery = false
	fill.CanTouch = false
	fill.Massless = true
	local fm = Instance.new("SpecialMesh")
	fm.MeshType = Enum.MeshType.Sphere
	fm.Parent = fill
	local fw = Instance.new("Weld")
	fw.Name = "FillWeld"
	fw.Part0 = sack
	fw.Part1 = fill
	fw.Parent = fill
	fill.Parent = sack
	sack.Parent = character
	ToolVisuals.updateSack(player)
end

function ToolVisuals.track(player)
	player.CharacterAdded:Connect(function(character)
		character:WaitForChild("Humanoid")
		task.wait() -- let the rig finish assembling
		ToolVisuals.equip(player)
		ToolVisuals.equipSack(player)
	end)
	player:GetAttributeChangedSignal("ToolLevel"):Connect(function()
		ToolVisuals.equip(player)
	end)
	for _, attr in { "Bag", "BagLevel" } do
		player:GetAttributeChangedSignal(attr):Connect(function()
			ToolVisuals.updateSack(player)
		end)
	end
	if player.Character then
		ToolVisuals.equip(player)
		ToolVisuals.equipSack(player)
	end
end

return ToolVisuals

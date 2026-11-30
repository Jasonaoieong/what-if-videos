-- Draws the hay locally from the server's grid data. Parts are pooled and never replicated.
local TweenService = game:GetService("TweenService")

local HayRenderer = {}

local remotes, Effects
local grid -- snapshot from server
local goldenSet = {}
local parts = {} -- cell index -> Part
local pool = {}
local folder

local HAY_COLORS = {
	Color3.fromRGB(236, 200, 100),
	Color3.fromRGB(222, 182, 80),
	Color3.fromRGB(244, 212, 124),
	Color3.fromRGB(214, 172, 72),
}
local GOLD = Color3.fromRGB(255, 196, 30)
local SHRINK = TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
local SETTLE = TweenInfo.new(0.15, Enum.EasingStyle.Back, Enum.EasingDirection.Out)

local function heightFor(u)
	return 0.6 + u * 0.5
end

function HayRenderer.cellCenter(i)
	local x = (i - 1) % grid.cellsX
	local z = (i - 1) // grid.cellsX
	return grid.origin + Vector3.new((x + 0.5) * grid.cellSize, 0, (z + 0.5) * grid.cellSize)
end

local function cellCF(i, h)
	local c = HayRenderer.cellCenter(i)
	local r = Random.new(i)
	return CFrame.new(c.X, c.Y + h / 2 - 0.1, c.Z)
		* CFrame.Angles(r:NextNumber(-0.07, 0.07), r:NextNumber(-0.4, 0.4), r:NextNumber(-0.07, 0.07))
end

local function getPart()
	local p = table.remove(pool)
	if not p then
		p = Instance.new("Part")
		p.Anchored = true
		p.CanCollide = false
		p.CanTouch = false
		p.CastShadow = false
		p.TopSurface = Enum.SurfaceType.Smooth
		p.BottomSurface = Enum.SurfaceType.Smooth
		-- Sphere mesh turns each cell into a soft mound; overlapping mounds read as one hay pile.
		local m = Instance.new("SpecialMesh")
		m.MeshType = Enum.MeshType.Sphere
		m.Scale = Vector3.new(1.45, 1.5, 1.45)
		m.Parent = p
	end
	return p
end

local function release(p)
	p.Parent = nil
	table.insert(pool, p)
end

local function setCell(i, u, animate)
	local p = parts[i]
	if u <= 0 then
		if p then
			parts[i] = nil
			if animate then
				local flat = Vector3.new(p.Size.X * 1.1, 0.05, p.Size.Z * 1.1)
				local tw = TweenService:Create(p, SHRINK, { Size = flat, CFrame = cellCF(i, 0.05) })
				tw.Completed:Once(function()
					release(p)
				end)
				tw:Play()
			else
				release(p)
			end
		end
		return
	end

	local h = heightFor(u)
	local s = grid.cellSize * 1.15 -- overlap neighbours so it reads as one mound
	local size = Vector3.new(s, h, s)
	if not p then
		p = getPart()
		parts[i] = p
		local golden = goldenSet[i]
		p.Color = golden and GOLD or HAY_COLORS[(i * 7) % #HAY_COLORS + 1]
		p.Material = golden and Enum.Material.Foil or Enum.Material.Grass -- Grass texture reads as straw
		p.Size = size
		p.CFrame = cellCF(i, h)
		p.Parent = folder
	elseif animate then
		TweenService:Create(p, SETTLE, { Size = size, CFrame = cellCF(i, h) }):Play()
	else
		p.Size = size
		p.CFrame = cellCF(i, h)
	end
end

function HayRenderer.reload()
	for _, p in parts do
		release(p)
	end
	parts = {}
	grid = remotes:WaitForChild("GetHaySnapshot"):InvokeServer()
	goldenSet = {}
	for _, i in grid.golden do
		goldenSet[i] = true
	end
	for i, u in grid.units do
		setCell(i, u, false)
	end
end

function HayRenderer.init(r, fx)
	remotes, Effects = r, fx
	folder = Instance.new("Folder")
	folder.Name = "HayLocal"
	folder.Parent = workspace
	HayRenderer.reload()

	remotes:WaitForChild("HayDelta").OnClientEvent:Connect(function(idx, vals)
		if not grid then
			return
		end
		local fx = 0
		for k = 1, #idx do
			local i, u = idx[k], vals[k]
			local old = grid.units[i] or 0
			grid.units[i] = u
			setCell(i, u, true)
			if u < old and fx < 10 then
				fx += 1
				local top = HayRenderer.cellCenter(i) + Vector3.new(0, heightFor(old), 0)
				Effects.burst(goldenSet[i] and "Gold" or "Hay", top, goldenSet[i] and 14 or 8)
				Effects.burst("Dust", top, 2)
			end
			if u == 0 and old > 0 then
				-- the main dopamine hit: clean floor appears
				Effects.burst("Sparkle", HayRenderer.cellCenter(i) + Vector3.new(0, 0.3, 0), 4)
				Effects.sound("Reveal", 0.25, 0.08)
			end
		end
	end)
end

function HayRenderer.isHayPart(inst)
	return inst and inst.Parent == folder
end

-- Nearest cell with hay within range (studs, flat). Returns its centre or nil.
function HayRenderer.nearestHay(pos: Vector3, range)
	if not grid then
		return nil
	end
	local best, bestD = nil, range
	for i in parts do
		local c = HayRenderer.cellCenter(i)
		local d = Vector3.new(c.X - pos.X, 0, c.Z - pos.Z).Magnitude
		if d <= bestD then
			best, bestD = c, d
		end
	end
	return best
end

return HayRenderer

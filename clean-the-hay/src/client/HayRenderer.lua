-- Draws the hay locally from the server's grid data. Parts are pooled and never replicated.
local TweenService = game:GetService("TweenService")

local HayRenderer = {}

local remotes, Effects
local grid -- snapshot from server
local goldenSet = {}
local parts = {} -- cell index -> { Part, Part, Part } (mounds)
local pool = {}
local folder

local HAY_COLORS = {
	Color3.fromRGB(255, 208, 90),
	Color3.fromRGB(245, 190, 60),
	Color3.fromRGB(255, 222, 120),
	Color3.fromRGB(235, 178, 55),
}
local GOLD = Color3.fromRGB(255, 196, 30)
local SHRINK = TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
local SETTLE = TweenInfo.new(0.15, Enum.EasingStyle.Back, Enum.EasingDirection.Out)

local function heightFor(u)
	return 0.7 + u * 0.55 -- full cell ~waist deep
end

function HayRenderer.cellCenter(i)
	local x = (i - 1) % grid.cellsX
	local z = (i - 1) // grid.cellsX
	return grid.origin + Vector3.new((x + 0.5) * grid.cellSize, 0, (z + 0.5) * grid.cellSize)
end

-- Each cell is drawn as a few overlapping mounds so the hay reads as loose clumps, not tiles.
-- Mound layout is seeded by cell index, so every client draws the same pile.
local MOUNDS = {
	{ ox = 0, oz = 0, m = 1.0, hm = 1.0 }, -- main clump
	{ m = 0.62, hm = 0.75 }, -- side clumps get a random offset per cell
	{ m = 0.5, hm = 0.6 },
}
local specs = {} -- cell index -> per-mound {ox, oz, m, hm, rot, color}

local function specFor(i)
	local sp = specs[i]
	if sp then
		return sp
	end
	local r = Random.new(i * 7919)
	sp = {}
	for k, base in MOUNDS do
		local a = r:NextNumber(0, math.pi * 2)
		local dist = k == 1 and r:NextNumber(0, 0.25) or r:NextNumber(0.55, 0.85)
		sp[k] = {
			ox = math.cos(a) * dist * grid.cellSize * 0.5,
			oz = math.sin(a) * dist * grid.cellSize * 0.5,
			m = base.m * r:NextNumber(0.9, 1.15),
			hm = base.hm * r:NextNumber(0.85, 1.2),
			rot = CFrame.Angles(r:NextNumber(-0.12, 0.12), r:NextNumber(0, math.pi * 2), r:NextNumber(-0.12, 0.12)),
			color = HAY_COLORS[r:NextInteger(1, #HAY_COLORS)],
		}
	end
	specs[i] = sp
	return sp
end

-- Visual only: piles bank up against the walls (server clump counts are unchanged).
local function wallBoost(i)
	local x = (i - 1) % grid.cellsX
	local z = (i - 1) // grid.cellsX
	local edge = math.min(x, z, grid.cellsX - 1 - x) -- back + side walls only; the front edge faces the open landing
	return 1 + math.max(0, 3 - edge) * 0.18
end

local function moundCF(i, k, h)
	local c = HayRenderer.cellCenter(i)
	local sp = specFor(i)[k]
	return CFrame.new(c.X + sp.ox, c.Y + h / 2 - 0.15, c.Z + sp.oz) * sp.rot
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
		-- Sphere mesh turns each part into a soft mound; overlapping mounds read as one hay pile.
		local m = Instance.new("SpecialMesh")
		m.MeshType = Enum.MeshType.Sphere
		m.Scale = Vector3.new(1.75, 1.2, 1.75)
		m.Parent = p
	end
	return p
end

local function release(p)
	p.Parent = nil
	table.insert(pool, p)
end

local function setCell(i, u, animate)
	local list = parts[i]
	if u <= 0 then
		if list then
			parts[i] = nil
			for k, p in list do
				if animate then
					local flat = Vector3.new(p.Size.X * 1.1, 0.05, p.Size.Z * 1.1)
					local tw = TweenService:Create(p, SHRINK, { Size = flat, CFrame = moundCF(i, k, 0.05) })
					tw.Completed:Once(function()
						release(p)
					end)
					tw:Play()
				else
					release(p)
				end
			end
		end
		return
	end

	local h = heightFor(u) * wallBoost(i)
	local s = grid.cellSize
	local golden = goldenSet[i]
	local sp = specFor(i)
	local fresh = list == nil
	if fresh then
		list = {}
		parts[i] = list
	end
	for k, m in sp do
		local mh = h * m.hm
		local size = Vector3.new(s * m.m, mh, s * m.m)
		local cf = moundCF(i, k, mh)
		local p = list[k]
		if not p then
			p = getPart()
			list[k] = p
			p.Color = golden and GOLD or m.color
			p.Material = golden and Enum.Material.Foil or Enum.Material.Grass -- Grass texture reads as straw
			p.Size = size
			p.CFrame = cf
			p.Parent = folder
		elseif animate then
			TweenService:Create(p, SETTLE, { Size = size, CFrame = cf }):Play()
		else
			p.Size = size
			p.CFrame = cf
		end
	end
end

function HayRenderer.reload()
	for _, list in parts do
		for _, p in list do
			release(p)
		end
	end
	parts = {}
	specs = {}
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

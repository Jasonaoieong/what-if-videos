-- Draws the hay locally from the server's grid data, one grid per room. Parts are pooled and never replicated.
local TweenService = game:GetService("TweenService")

local HayRenderer = {}

local remotes, Effects
local rooms = {} -- roomId -> { grid, golden = set, parts = cell -> {Part...}, specs = cell -> mound specs }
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

local function cellCenter(R, i)
	local g = R.grid
	local x = (i - 1) % g.cellsX
	local z = (i - 1) // g.cellsX
	return g.origin + Vector3.new((x + 0.5) * g.cellSize, 0, (z + 0.5) * g.cellSize)
end

-- Each cell is drawn as a few overlapping mounds so the hay reads as loose clumps, not tiles.
-- Mound layout is seeded by cell position, so every client draws the same pile.
local MOUNDS = {
	{ m = 1.0, hm = 1.0 }, -- main clump
	{ m = 0.62, hm = 0.75 }, -- side clumps get a random offset per cell
	{ m = 0.5, hm = 0.6 },
}

local function specFor(R, i)
	local sp = R.specs[i]
	if sp then
		return sp
	end
	local c = cellCenter(R, i)
	local r = Random.new(math.floor(c.X * 131 + c.Z * 7919))
	sp = {}
	for k, base in MOUNDS do
		local a = r:NextNumber(0, math.pi * 2)
		local dist = k == 1 and r:NextNumber(0, 0.25) or r:NextNumber(0.55, 0.85)
		sp[k] = {
			ox = math.cos(a) * dist * R.grid.cellSize * 0.5,
			oz = math.sin(a) * dist * R.grid.cellSize * 0.5,
			m = base.m * r:NextNumber(0.9, 1.15),
			hm = base.hm * r:NextNumber(0.85, 1.2),
			rot = CFrame.Angles(r:NextNumber(-0.12, 0.12), r:NextNumber(0, math.pi * 2), r:NextNumber(-0.12, 0.12)),
			color = HAY_COLORS[r:NextInteger(1, #HAY_COLORS)],
		}
	end
	R.specs[i] = sp
	return sp
end

-- Visual only: piles bank up against the walls (server clump counts are unchanged).
local function wallBoost(R, i)
	local g = R.grid
	local x = (i - 1) % g.cellsX
	local z = (i - 1) // g.cellsX
	local edge = math.min(x, z, g.cellsX - 1 - x, g.cellsZ - 1 - z)
	if R.id == "Bedroom" then
		edge = math.min(x, z, g.cellsX - 1 - x) -- the Bedroom's front edge faces the open landing
	end
	return 1 + math.max(0, 3 - edge) * 0.18
end

local function moundCF(R, i, k, h)
	local c = cellCenter(R, i)
	local sp = specFor(R, i)[k]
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

local function setCell(R, i, u, animate)
	local list = R.parts[i]
	if u <= 0 then
		if list then
			R.parts[i] = nil
			for k, p in list do
				if animate then
					local flat = Vector3.new(p.Size.X * 1.1, 0.05, p.Size.Z * 1.1)
					local tw = TweenService:Create(p, SHRINK, { Size = flat, CFrame = moundCF(R, i, k, 0.05) })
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

	local h = heightFor(u) * wallBoost(R, i)
	local s = R.grid.cellSize
	local golden = R.golden[i]
	if not list then
		list = {}
		R.parts[i] = list
	end
	for k, m in specFor(R, i) do
		local mh = h * m.hm
		local size = Vector3.new(s * m.m, mh, s * m.m)
		local cf = moundCF(R, i, k, mh)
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

local function loadRoom(id, snap)
	local R = rooms[id]
	if R then
		for _, list in R.parts do
			for _, p in list do
				release(p)
			end
		end
	end
	R = { id = id, grid = snap, golden = {}, parts = {}, specs = {} }
	rooms[id] = R
	for _, i in snap.golden do
		R.golden[i] = true
	end
	for i, u in snap.units do
		setCell(R, i, u, false)
	end
end

-- Reload one room (after it regrows) or every room.
function HayRenderer.reload(onlyId)
	local all = remotes:WaitForChild("GetHaySnapshot"):InvokeServer()
	for id, snap in all do
		if not onlyId or id == onlyId then
			loadRoom(id, snap)
		end
	end
end

function HayRenderer.init(r, fx)
	remotes, Effects = r, fx
	folder = Instance.new("Folder")
	folder.Name = "HayLocal"
	folder.Parent = workspace
	HayRenderer.reload()

	remotes:WaitForChild("HayDelta").OnClientEvent:Connect(function(id, idx, vals)
		local R = rooms[id]
		if not R then
			return
		end
		local fx = 0
		for k = 1, #idx do
			local i, u = idx[k], vals[k]
			local old = R.grid.units[i] or 0
			R.grid.units[i] = u
			setCell(R, i, u, true)
			if u < old and fx < 10 then
				fx += 1
				local top = cellCenter(R, i) + Vector3.new(0, heightFor(old), 0)
				Effects.burst(R.golden[i] and "Gold" or "Hay", top, R.golden[i] and 14 or 8)
				Effects.burst("Dust", top, 2)
			end
			if u == 0 and old > 0 then
				-- the main dopamine hit: clean floor appears
				Effects.burst("Sparkle", cellCenter(R, i) + Vector3.new(0, 0.3, 0), 4)
				Effects.sound("Reveal", 0.25, 0.08)
			end
		end
	end)
end

function HayRenderer.isHayPart(inst)
	return inst and inst.Parent == folder
end

-- Room id whose hay area contains pos (flat), or nil.
function HayRenderer.roomAt(pos: Vector3)
	for id, R in rooms do
		local g = R.grid
		local lx, lz = pos.X - g.origin.X, pos.Z - g.origin.Z
		if lx >= 0 and lz >= 0 and lx < g.cellsX * g.cellSize and lz < g.cellsZ * g.cellSize then
			return id
		end
	end
end

-- Nearest cell with hay within range (studs, flat) in rooms allowed(id) says yes to. Returns its centre or nil.
function HayRenderer.nearestHay(pos: Vector3, range, allowed)
	local best, bestD = nil, range
	for id, R in rooms do
		if allowed == nil or allowed(id) then
			for i in R.parts do
				local c = cellCenter(R, i)
				local d = Vector3.new(c.X - pos.X, 0, c.Z - pos.Z).Magnitude
				if d <= bestD then
					best, bestD = c, d
				end
			end
		end
	end
	return best
end

return HayRenderer

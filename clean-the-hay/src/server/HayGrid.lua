-- Server-side hay data: one number (clumps left) per floor cell. No physics parts on the server.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))

local HayGrid = {}
HayGrid.__index = HayGrid

function HayGrid.new(origin: Vector3, cellsX: number, cellsZ: number)
	local self = setmetatable({}, HayGrid)
	self.origin = origin
	self.cellsX = cellsX
	self.cellsZ = cellsZ
	self.cellSize = Config.CellSize
	self.units = {}
	self.golden = {}
	self.blocked = {}
	self.dirty = {}
	self.total = 0
	self.remaining = 0
	self.offsets = {}
	return self
end

function HayGrid:index(x, z)
	return (z - 1) * self.cellsX + x
end

function HayGrid:worldToCell(pos: Vector3)
	local x = math.floor((pos.X - self.origin.X) / self.cellSize) + 1
	local z = math.floor((pos.Z - self.origin.Z) / self.cellSize) + 1
	if x < 1 or x > self.cellsX or z < 1 or z > self.cellsZ then
		return nil
	end
	return x, z
end

-- rects: list of {minX, maxX, minZ, maxZ} in world studs (furniture)
function HayGrid:blockRects(rects)
	for z = 1, self.cellsZ do
		for x = 1, self.cellsX do
			local cx = self.origin.X + (x - 0.5) * self.cellSize
			local cz = self.origin.Z + (z - 0.5) * self.cellSize
			for _, r in rects do
				if cx > r[1] and cx < r[2] and cz > r[3] and cz < r[4] then
					self.blocked[self:index(x, z)] = true
				end
			end
		end
	end
end

function HayGrid:fill()
	self.total = 0
	self.golden = {}
	self.dirty = {}
	for i = 1, self.cellsX * self.cellsZ do
		if self.blocked[i] then
			self.units[i] = 0
		else
			self.units[i] = Config.MaxUnits
			self.total += Config.MaxUnits
			if math.random() < Config.GoldenChance then
				self.golden[i] = true
			end
		end
	end
	self.remaining = self.total
end

function HayGrid:pickLostItems()
	local picked = {}
	local open = {}
	for i = 1, self.cellsX * self.cellsZ do
		if not self.blocked[i] then
			table.insert(open, i)
		end
	end
	for _, item in Config.LostItems do
		if #open == 0 then
			break
		end
		local i = table.remove(open, math.random(#open))
		picked[i] = item
	end
	return picked
end

local function offsetsFor(radius)
	local list = {}
	for dz = -radius, radius do
		for dx = -radius, radius do
			table.insert(list, { dx, dz })
		end
	end
	table.sort(list, function(a, b)
		return a[1] ^ 2 + a[2] ^ 2 < b[1] ^ 2 + b[2] ^ 2
	end)
	return list
end

-- Removes hay around (cx, cz). Returns clumps removed, value, list of cells emptied.
function HayGrid:collect(cx, cz, radius, unitsPer, budget)
	local offs = self.offsets[radius]
	if not offs then
		offs = offsetsFor(radius)
		self.offsets[radius] = offs
	end
	local removed, value, cleared = 0, 0, {}
	for _, o in offs do
		if removed >= budget then
			break
		end
		local x, z = cx + o[1], cz + o[2]
		if x >= 1 and x <= self.cellsX and z >= 1 and z <= self.cellsZ then
			local i = self:index(x, z)
			local u = self.units[i]
			if u > 0 then
				local take = math.min(u, unitsPer, budget - removed)
				u -= take
				self.units[i] = u
				removed += take
				self.remaining -= take
				value += take * (self.golden[i] and Config.GoldenMultiplier or 1)
				self.dirty[i] = true
				if u == 0 then
					table.insert(cleared, i)
				end
			end
		end
	end
	return removed, value, cleared
end

function HayGrid:takeDirty()
	local idx, vals = {}, {}
	for i in self.dirty do
		table.insert(idx, i)
		table.insert(vals, self.units[i])
	end
	self.dirty = {}
	return idx, vals
end

function HayGrid:cleanFraction()
	if self.total == 0 then
		return 1
	end
	return 1 - self.remaining / self.total
end

function HayGrid:snapshot()
	local golden = {}
	for i in self.golden do
		table.insert(golden, i)
	end
	return {
		origin = self.origin,
		cellsX = self.cellsX,
		cellsZ = self.cellsZ,
		cellSize = self.cellSize,
		units = table.clone(self.units),
		golden = golden,
	}
end

return HayGrid

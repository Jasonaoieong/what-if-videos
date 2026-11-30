-- Simple DataStore saving. Swap for ProfileStore before launch (session locking).
local DataStoreService = game:GetService("DataStoreService")

local DataService = {}

local store
pcall(function()
	store = DataStoreService:GetDataStore("CleanTheHay_v1")
end)

local DEFAULT = { Cash = 0, ToolLevel = 1, BagLevel = 1, Rebirths = 0 }

-- Returns data table and whether it loaded from the store (only then do we save).
function DataService.load(player)
	local data, loaded = nil, false
	if store then
		for _ = 1, 3 do
			local ok, res = pcall(function()
				return store:GetAsync("p_" .. player.UserId)
			end)
			if ok then
				data, loaded = res, true
				break
			end
			task.wait(1)
		end
	end
	data = typeof(data) == "table" and data or {}
	local out = {}
	for k, v in DEFAULT do
		out[k] = typeof(data[k]) == "number" and data[k] or v
	end
	-- unlocked room ids (strings only)
	out.Rooms = {}
	if typeof(data.Rooms) == "table" then
		for _, id in data.Rooms do
			if typeof(id) == "string" then
				table.insert(out.Rooms, id)
			end
		end
	end
	return out, loaded
end

function DataService.save(player)
	if not store or not player:GetAttribute("DataLoaded") then
		return
	end
	local snap = {
		Cash = player:GetAttribute("Cash"),
		ToolLevel = player:GetAttribute("ToolLevel"),
		BagLevel = player:GetAttribute("BagLevel"),
		Rebirths = player:GetAttribute("Rebirths"),
		Rooms = {},
	}
	for name, v in player:GetAttributes() do
		local id = string.match(name, "^Unlocked_(.+)$")
		if id and v == true then
			table.insert(snap.Rooms, id)
		end
	end
	if snap.Cash == nil then
		return
	end
	pcall(function()
		store:SetAsync("p_" .. player.UserId, snap)
	end)
end

return DataService

-- Simple DataStore saving. Swap for ProfileStore before launch (session locking).
local DataStoreService = game:GetService("DataStoreService")

local DataService = {}

local store
pcall(function()
	store = DataStoreService:GetDataStore("CleanTheHay_v1")
end)

local DEFAULT = { Cash = 0, ToolLevel = 1, BagLevel = 1 }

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
	}
	if snap.Cash == nil then
		return
	end
	pcall(function()
		store:SetAsync("p_" .. player.UserId, snap)
	end)
end

return DataService

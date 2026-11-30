-- All tunable numbers live here. Change values, not code.
local Config = {}

-- Hay grid
Config.CellSize = 2 -- studs per cell
Config.MaxUnits = 4 -- clumps per cell when full
Config.ClumpValue = 1 -- $ per normal clump
Config.GoldenChance = 0.03 -- chance a cell is golden hay
Config.GoldenMultiplier = 10
Config.CompleteThreshold = 0.98
Config.CompleteBonus = 100
Config.RegrowDelay = 12 -- seconds after completion before the room refills (prototype only)

-- Selling
Config.SellReach = 7 -- studs from basket centre (collecting is blocked within SellReach + 4)

-- Tools: bought in order. radius = cells around target (0 = 1 cell, 1 = 3x3, 2 = 5x5)
-- units = clumps taken per cell per action. cooldown = seconds between actions. range = studs from player.
Config.Tools = {
	{ id = "Hands", name = "Bare Hands", price = 0, radius = 0, units = 1, cooldown = 0.30, range = 10, desc = "1 clump at a time" },
	{ id = "Grabber", name = "Hay Grabber", price = 15, radius = 0, units = 4, cooldown = 0.30, range = 12, desc = "Grabs a whole clump pile" },
	{ id = "Rake", name = "Small Hay Rake", price = 60, radius = 1, units = 2, cooldown = 0.45, range = 12, desc = "Sweeps a 3x3 area" },
	{ id = "Scoop", name = "Big Hay Scoop", price = 250, radius = 2, units = 3, cooldown = 0.60, range = 14, desc = "Scoops a 5x5 pile" },
	{ id = "Pitchfork", name = "Hay Pitchfork", price = 900, radius = 1, units = 4, cooldown = 0.40, range = 35, desc = "Works from far away" },
	{ id = "Vacuum", name = "Hay Vacuum", price = 3000, radius = 2, units = 1, cooldown = 0.10, range = 16, desc = "Non-stop suction" },
	{ id = "Blower", name = "Leaf Blower", price = 9000, radius = 3, units = 2, cooldown = 0.35, range = 20, desc = "Blasts a 7x7 area" },
	{ id = "Tornado", name = "Hay Tornado", price = 35000, radius = 4, units = 3, cooldown = 0.30, range = 26, desc = "A 9x9 whirlwind" },
}

Config.Bags = {
	{ capacity = 8, price = 0 },
	{ capacity = 20, price = 12 },
	{ capacity = 45, price = 45 },
	{ capacity = 90, price = 140 },
	{ capacity = 200, price = 450 },
	{ capacity = 500, price = 1400 },
	{ capacity = 1500, price = 5000 },
	{ capacity = 4000, price = 16000 },
	{ capacity = 12000, price = 50000 },
}

-- Rooms, unlocked in order through their door. mult multiplies every clump's value in that room.
-- Geometry lives in House.lua; ids must match.
Config.Rooms = {
	{ id = "Bedroom", name = "Bedroom", price = 0, mult = 1 },
	{ id = "Hallway", name = "Hallway", price = 400, mult = 2 },
	{ id = "Kitchen", name = "Kitchen", price = 2500, mult = 4 },
	{ id = "LivingRoom", name = "Living Room", price = 12000, mult = 8 },
}

-- Rebirth: resets cash, tools, bags and rooms for a permanent cash boost on every sale.
Config.RebirthBasePrice = 60000 -- price of the 1st rebirth; each next one costs this x (rebirths + 1)
Config.RebirthBoost = 0.5 -- +50% sell value per rebirth

-- 3 lost items hide in every room; reward is multiplied by the room's mult.
Config.LostItems = {
	{ name = "Teddy Bear", reward = 25 },
	{ name = "Lost Phone", reward = 40 },
	{ name = "Secret Diary", reward = 60 },
}

-- Creator Store sounds (all free, checked to load). BagFull is still a built-in engine sound.
Config.Sounds = {
	Collect = "rbxassetid://9116146300", -- Kelp Impact Small (ProSoundEffects): soft poofy rustle
	Reveal = "rbxassetid://4612374495", -- bling_diamond_pickup_3: clean-floor chime
	Sell = "rbxassetid://134810204798705", -- Cash Register: cha-ching
	Buy = "rbxassetid://71491555548135", -- Skybound_Gacha_GlowUp: upgrade sting
	BagFull = "rbxasset://sounds/clickfast.wav",
}
-- Seconds to keep a sound before cutting it off (long clips overlap badly when spammed).
Config.SoundCut = {
	Collect = 0.45,
}

Config.ShopLines = {
	"Ooh, fancy! Now we're cleaning!",
	"That hay doesn't stand a chance.",
	"Took you long enough!",
	"Big upgrade energy!",
	"Don't miss the golden hay, okay?",
}

return Config

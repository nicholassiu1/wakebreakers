-- All tuning numbers live here. Change these first when balancing.
local Config = {
	WATER_Y = 0,
	OCEAN_DEPTH = 44,
	WORLD_HALF = 1200, -- ocean reaches this far from the centre on each axis

	SAFE_RADIUS = 175, -- no player-vs-player damage this close to the outpost
	RESPAWN_TIME = 4,

	Unlocks = { 0, 400, 1000, 2000 }, -- Berries for a tier 1, 2, 3 or 4 character

	Combat = {
		HIT_GAP = 0.38, -- seconds between regular attacks
		FINISHER_GAP = 0.8, -- recovery after the finisher
		COMBO_RESET = 1.2, -- the combo starts over after this long without attacking
		ULT_DEALT = 0.6, -- ultimate % gained per point of damage dealt
		ULT_TAKEN = 0.35, -- and per point taken
		STUN_IMMUNITY = 2, -- seconds after a stun before the next one can land
	},

	Ship = {
		REST_Y = 7,
		RADIUS = 27, -- used for hitting islands and other ships
		MAX_SPEED = 40,
		ACCEL = 7,
		BRAKE = 16,
		TURN_RATE = 0.55,
		MAX_LEAKS = 6,
		DAMAGE_PER_LEAK = 25,
		LEAK_RATE = 0.55, -- water % per second, per open leak
		BAIL_AMOUNT = 14,
		RESPAWN = 15,
		CANNON_COOLDOWN = 2.2,
		CANNON_SPEED = 190,
		CANNON_GRAVITY = 60,
		CANNON_DAMAGE = 30, -- to hulls
		CANNON_BLAST = 7,
		CANNON_SPLASH = 38, -- to people
	},

	Upgrades = {
		Hull = { name = "Ironbark hull", desc = "-18% hull damage per level", cost = 250, max = 3 },
		Sails = { name = "Stormcloth sails", desc = "+10% top speed per level", cost = 200, max = 3 },
		Cannons = { name = "Long nines", desc = "+20% cannon damage per level", cost = 300, max = 3 },
	},

	Chests = {
		{ name = "Driftwood Chest", value = 120, color = Color3.fromRGB(133, 94, 62), trim = Color3.fromRGB(150, 150, 155), weight = 6 },
		{ name = "Gilded Chest", value = 260, color = Color3.fromRGB(104, 38, 44), trim = Color3.fromRGB(240, 190, 70), weight = 3 },
		{ name = "Abyssal Chest", value = 600, color = Color3.fromRGB(24, 34, 58), trim = Color3.fromRGB(80, 235, 215), weight = 1 },
	},

	Enemy = { health = 70, damage = 9, speed = 13, sight = 65, reach = 6, cooldown = 1.5, reward = 15, campSize = 3, respawn = 70 },

	Islands = {
		{ name = "Lanternfall", x = 0, z = 0, r = 90, kind = "outpost" },
		{ name = "Widow's Molar", x = 520, z = -330, r = 74, kind = "arch" },
		{ name = "Saltbell", x = -480, z = -430, r = 66, kind = "bell" },
		{ name = "The Leaning Isle", x = -650, z = 260, r = 80, kind = "tower" },
		{ name = "Copperwreck", x = 160, z = 650, r = 72, kind = "wreck" },
		{ name = "Mothgrove", x = 760, z = 330, r = 84, kind = "grove" },
		{ name = "Nine Teeth", x = 60, z = -820, r = 70, kind = "teeth" },
	},
}
return Config

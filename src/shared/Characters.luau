-- The cast: 4 crews x 4 originals. Abilities are data, run by server/Combat.luau.
-- Ability kinds: slash, projectile, dash, nova, zone, buff, repair, blink
local function rgb(r, g, b)
	return Color3.fromRGB(r, g, b)
end

local Characters = {}

Characters.Factions = {
	{
		id = "Rustwake", name = "Rustwake Salvage", tag = "Pirates",
		blurb = "Wreck-divers who sail on boiler steam and bad debts.",
		color = rgb(214, 92, 48), sail = rgb(236, 214, 176), hull = rgb(104, 62, 40), brick = "Bright orange",
	},
	{
		id = "Reedshade", name = "Reedshade Clan", tag = "Ninja",
		blurb = "Marsh spies who learned to run on water and never stopped.",
		color = rgb(108, 158, 74), sail = rgb(58, 78, 62), hull = rgb(58, 52, 46), brick = "Bright green",
	},
	{
		id = "Lantern", name = "The Lantern Court", tag = "Spirit blades",
		blurb = "Ferrymen of the drowned. Every sword was once a bell.",
		color = rgb(236, 184, 72), sail = rgb(246, 238, 218), hull = rgb(150, 126, 96), brick = "Bright yellow",
	},
	{
		id = "Knot", name = "The Knot Society", tag = "Sorcerers",
		blurb = "Scholars who tie bargains into the sea and hate loose ends.",
		color = rgb(150, 92, 210), sail = rgb(72, 44, 104), hull = rgb(52, 44, 70), brick = "Bright violet",
	},
}

Characters.List = {
	-- PIRATES -----------------------------------------------------------------
	{
		id = "Juno", name = "Juno Brasswick", title = "Diver Captain", faction = "Rustwake", health = 120, speed = 16,
		color = rgb(230, 160, 60), basic = { damage = 14, range = 8, angle = 110 },
		abilities = {
			{ name = "Drag Anchor", desc = "Throw a chained anchor that hauls enemies to you.", kind = "projectile", cd = 7, speed = 130, damage = 18, blast = 5, hull = 12, pull = 70, size = 1.6 },
			{ name = "Pressure Drop", desc = "Vent the diving rig in a crushing burst.", kind = "nova", cd = 13, radius = 17, damage = 32, knock = 60 },
		},
	},
	{
		id = "Tobiah", name = "Tobiah Crane", title = "Boiler Stoker", faction = "Rustwake", health = 130, speed = 15,
		color = rgb(255, 110, 50), basic = { damage = 16, range = 7, angle = 100 },
		abilities = {
			{ name = "Full Steam", desc = "Burst forward, scalding anyone in the way.", kind = "dash", cd = 6, power = 105, damage = 22, radius = 7 },
			{ name = "Scald Cloud", desc = "Leave a cloud of boiling steam.", kind = "zone", cd = 14, radius = 13, duration = 6, damage = 7, slow = 0.7 },
		},
	},
	{
		id = "Perpetua", name = "Perpetua Gale", title = "Kite Rigger", faction = "Rustwake", health = 95, speed = 18,
		color = rgb(120, 215, 240), basic = { damage = 11, range = 9, angle = 120 },
		abilities = {
			{ name = "Updraft", desc = "Catch the wind and launch high.", kind = "dash", cd = 6, power = 55, up = 85, damage = 10, radius = 8 },
			{ name = "Crosswind", desc = "A gale that sweeps decks clear.", kind = "slash", cd = 10, damage = 18, range = 26, angle = 70, knock = 95 },
		},
	},
	{
		id = "Nils", name = "Old Nils Barnacle", title = "Shipwright", faction = "Rustwake", health = 125, speed = 15,
		color = rgb(190, 200, 120), basic = { damage = 17, range = 7, angle = 95 },
		abilities = {
			{ name = "Patch Job", desc = "Seal a leak and pump out water from any deck you stand on.", kind = "repair", cd = 16, leaks = 1, water = 25, heal = 20, radius = 16 },
			{ name = "Hammerfall", desc = "Slam the deck and stagger everyone near.", kind = "nova", cd = 12, radius = 14, damage = 28, stun = 1.2 },
		},
	},
	-- NINJA -------------------------------------------------------------------
	{
		id = "Isao", name = "Isao Fen", title = "Heron Spear", faction = "Reedshade", health = 100, speed = 19,
		color = rgb(200, 225, 235), basic = { damage = 13, range = 11, angle = 50 },
		abilities = {
			{ name = "Heron Lunge", desc = "Strike from far away in one stride.", kind = "dash", cd = 5, power = 120, damage = 24, radius = 6 },
			{ name = "Quill Volley", desc = "Five feather needles in a fan.", kind = "projectile", cd = 8, speed = 170, damage = 11, count = 5, spread = 0.12, blast = 2.5, hull = 2, size = 0.5 },
		},
	},
	{
		id = "Mirei", name = "Mirei Usuba", title = "Moth Whisperer", faction = "Reedshade", health = 90, speed = 19,
		color = rgb(196, 170, 230), basic = { damage = 12, range = 7, angle = 110 },
		abilities = {
			{ name = "Dust Veil", desc = "Moth dust that chokes and slows.", kind = "zone", cd = 11, radius = 15, duration = 7, damage = 4, slow = 0.45, reach = 60 },
			{ name = "Thousand Wings", desc = "Scatter into moths: run faster, take less damage.", kind = "buff", cd = 15, duration = 5, speed = 1.55, armor = 0.5 },
		},
	},
	{
		id = "Goro", name = "Goro Tanuma", title = "Stone Lantern", faction = "Reedshade", health = 150, speed = 14,
		color = rgb(150, 190, 120), basic = { damage = 18, range = 7, angle = 95 },
		abilities = {
			{ name = "Lantern Hurl", desc = "Lob a burning stone lantern. Hurts ships.", kind = "projectile", cd = 9, speed = 105, gravity = 70, damage = 30, blast = 11, hull = 24, size = 2.4 },
			{ name = "Garden Stance", desc = "Root down and shrug off blows.", kind = "buff", cd = 16, duration = 6, speed = 0.8, armor = 0.25, regen = 6 },
		},
	},
	{
		id = "Suzu", name = "Suzu Hane", title = "Parasol Blade", faction = "Reedshade", health = 100, speed = 18,
		color = rgb(240, 110, 130), basic = { damage = 13, range = 8, angle = 130 },
		abilities = {
			{ name = "Pinwheel", desc = "Send a razor parasol spinning.", kind = "projectile", cd = 6, speed = 95, damage = 24, blast = 6, hull = 6, size = 2.2 },
			{ name = "Petal Turn", desc = "A full spin that throws foes back.", kind = "nova", cd = 10, radius = 13, damage = 22, knock = 70 },
		},
	},
	-- SPIRIT BLADES -----------------------------------------------------------
	{
		id = "Ilse", name = "Ilse Thorne", title = "Glass Warden", faction = "Lantern", health = 115, speed = 16,
		color = rgb(150, 235, 220), basic = { damage = 17, range = 10, angle = 110 },
		abilities = {
			{ name = "Shatterline", desc = "The greatsword breaks into flying glass.", kind = "projectile", cd = 8, speed = 140, damage = 14, count = 3, spread = 0.09, blast = 4, hull = 7, size = 1.2 },
			{ name = "Clear Verdict", desc = "One huge cleaving stroke.", kind = "slash", cd = 12, damage = 42, range = 17, angle = 90, knock = 35 },
		},
	},
	{
		id = "Caspian", name = "Caspian Rook", title = "Twin Forks", faction = "Lantern", health = 95, speed = 19,
		color = rgb(110, 170, 255), basic = { damage = 11, range = 8, angle = 130 },
		abilities = {
			{ name = "Overtone", desc = "Ring both blades. The note stuns.", kind = "nova", cd = 11, radius = 15, damage = 16, stun = 1.5 },
			{ name = "Half Step", desc = "Slip through the space between two notes.", kind = "blink", cd = 7, distance = 34, damage = 18, radius = 8 },
		},
	},
	{
		id = "Edda", name = "Edda Vane", title = "Candle Saint", faction = "Lantern", health = 100, speed = 16,
		color = rgb(255, 214, 130), basic = { damage = 13, range = 8, angle = 100 },
		abilities = {
			{ name = "Vigil", desc = "Light a ring of candles that heals your crew.", kind = "zone", cd = 16, radius = 13, duration = 7, damage = 0, heal = 8 },
			{ name = "Hot Wax", desc = "Molten wax that hardens round the feet.", kind = "projectile", cd = 8, speed = 120, gravity = 30, damage = 18, blast = 8, hull = 5, slow = 0.4, size = 1.4 },
		},
	},
	{
		id = "Bram", name = "Bram Oakes", title = "Toll Bearer", faction = "Lantern", health = 145, speed = 14,
		color = rgb(222, 150, 60), basic = { damage = 19, range = 8, angle = 90 },
		abilities = {
			{ name = "Low Toll", desc = "Bell-hammer shockwave along the ground.", kind = "slash", cd = 9, damage = 28, range = 22, angle = 45, knock = 55, stun = 0.6 },
			{ name = "Last Rites", desc = "Shield nearby crewmates with a held note.", kind = "buff", cd = 18, duration = 6, speed = 1.1, armor = 0.5, radius = 22 },
		},
	},
	-- SORCERERS ---------------------------------------------------------------
	{
		id = "Odile", name = "Prof. Odile Marsh", title = "Chalk Geometer", faction = "Knot", health = 95, speed = 16,
		color = rgb(240, 240, 250), basic = { damage = 12, range = 9, angle = 90 },
		abilities = {
			{ name = "Proof by Circle", desc = "Whatever stands in the circle is wrong.", kind = "zone", cd = 12, radius = 14, duration = 5, damage = 9, slow = 0.7, reach = 70 },
			{ name = "Straight Line", desc = "The shortest path to someone's ribs.", kind = "projectile", cd = 7, speed = 240, damage = 30, blast = 3, hull = 10, size = 0.8 },
		},
	},
	{
		id = "Teo", name = "Teo Varga", title = "Debt Collector", faction = "Knot", health = 110, speed = 17,
		color = rgb(250, 205, 80), basic = { damage = 14, range = 8, angle = 100 },
		abilities = {
			{ name = "Small Change", desc = "Flick a handful of cursed coins.", kind = "projectile", cd = 6, speed = 160, damage = 9, count = 6, spread = 0.1, blast = 2.5, hull = 3, size = 0.5 },
			{ name = "Compound Interest", desc = "Call it in. Heals you for each foe hit.", kind = "nova", cd = 13, radius = 15, damage = 26, leech = 14 },
		},
	},
	{
		id = "Wren", name = "Wren Achterberg", title = "Mirror Thief", faction = "Knot", health = 90, speed = 19,
		color = rgb(170, 225, 255), basic = { damage = 12, range = 7, angle = 120 },
		abilities = {
			{ name = "Through the Glass", desc = "Step into one mirror and out of another.", kind = "blink", cd = 6, distance = 42, damage = 12, radius = 7 },
			{ name = "Seven Years", desc = "Throw a fan of unlucky shards.", kind = "projectile", cd = 9, speed = 150, damage = 10, count = 7, spread = 0.11, blast = 2.5, hull = 3, size = 0.6 },
		},
	},
	{
		id = "Dusk", name = "Dusk Ibarra", title = "Storm Bottler", faction = "Knot", health = 100, speed = 17,
		color = rgb(130, 140, 255), basic = { damage = 12, range = 8, angle = 100 },
		abilities = {
			{ name = "Uncork", desc = "Lob a bottled squall. Very bad for ships.", kind = "projectile", cd = 10, speed = 110, gravity = 65, damage = 26, blast = 13, hull = 28, size = 1.6 },
			{ name = "Popped Cork", desc = "Ride the recoil skyward.", kind = "dash", cd = 7, power = 60, up = 75, damage = 16, radius = 9 },
		},
	},
}

Characters.ById = {}
for _, c in Characters.List do
	Characters.ById[c.id] = c
end
Characters.FactionById = {}
for _, f in Characters.Factions do
	Characters.FactionById[f.id] = f
end
return Characters

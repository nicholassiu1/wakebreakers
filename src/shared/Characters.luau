-- The cast: 4 crews x 4 characters. Moves are data, run by server/Combat.luau.
-- Move kinds: slash, projectile, dash, nova, zone, buff, repair, blink, guard, empower, sequence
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
		blurb = "Marsh ninja who learned to run on water and never stopped.",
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

-- Each crew's list runs from free (tier 1) to most expensive (tier 4); prices are in Config.Unlocks.
-- Kit: passive, regular attack (three hits), finisher (the fourth), abilities on Q and R, ultimate on F.
-- `element` picks the effect style in client/Effects.luau, and `look` the shape of a shot.
-- Any move may have `windup` (seconds before it lands). `sequence` steps wait `after` seconds first.
Characters.List = {
	-- PIRATES -----------------------------------------------------------------
	{
		id = "Sanzi", name = "Sanzi", title = "Galley Kicker", faction = "Rustwake", tier = 1, health = 120, speed = 17,
		color = rgb(255, 110, 50), element = "fire",
		passive = { name = "Hot Legs", desc = "For 3s after an ability, his kicks burn 35% hotter.", kind = "afterburn", mult = 1.35, duration = 3 },
		basic = { name = "Steam Kicks", kind = "slash", damage = 8, range = 8, angle = 100 },
		finisher = { name = "Collier", kind = "slash", damage = 20, range = 9, angle = 80, knock = 50 },
		abilities = {
			{ name = "Mouton Shot", desc = "A flying kick that scalds everyone in the way.", kind = "dash", cd = 7, power = 105, damage = 20, radius = 7 },
			{ name = "Concasse", desc = "Vault up and drop a burning heel on the deck.", kind = "sequence", cd = 11, steps = {
				{ kind = "dash", power = 40, up = 80, damage = 6, radius = 6 },
				{ after = 0.75, kind = "nova", radius = 13, damage = 22, knock = 35 },
			} },
		},
		ultimate = { name = "Devil Leg", desc = "His legs glow white hot: 6s of faster, longer, harder kicks.", kind = "empower", windup = 0.5, duration = 6, mult = 1.5, reach = 1.35, speed = 1.3 },
	},
	{
		id = "Zoko", name = "Zoko", title = "Three-Blade Rigger", faction = "Rustwake", tier = 2, health = 105, speed = 18,
		color = rgb(120, 215, 240), element = "blade",
		passive = { name = "Nothing Happened", desc = "He never turns his back: 20% less damage from attackers in front.", kind = "front", mult = 0.8 },
		basic = { name = "Three Sword Style", kind = "slash", damage = 7, range = 10, angle = 125 },
		finisher = { name = "Tiger Trap", kind = "slash", damage = 18, range = 14, angle = 100 },
		abilities = {
			{ name = "Pound Phoenix", desc = "Three blades, three flying cuts. They bite into hulls.", kind = "projectile", cd = 9, speed = 120, damage = 13, count = 3, spread = 0.12, maxHits = 2, blast = 3.5, hull = 9, size = 2.4, look = "crescent" },
			{ name = "Dragon Twister", desc = "Spin all three blades into a whirlwind.", kind = "sequence", cd = 12, steps = {
				{ kind = "nova", radius = 12, damage = 9, gather = 35 },
				{ after = 0.35, kind = "nova", radius = 13, damage = 18, knock = 75 },
			} },
		},
		ultimate = { name = "Three Thousand Worlds", desc = "One stance, one breath, then straight through everyone.", kind = "sequence", windup = 0.7, steps = {
			{ kind = "slash", damage = 18, range = 26, angle = 60 },
			{ after = 0.35, kind = "dash", power = 150, damage = 24, radius = 9 },
			{ after = 0.5, kind = "slash", damage = 30, range = 30, angle = 140, knock = 80 },
		} },
	},
	{
		id = "Duffy", name = "Duffy", title = "Rubber Captain", faction = "Rustwake", tier = 3, health = 120, speed = 16,
		color = rgb(230, 160, 60), element = "spring",
		passive = { name = "Rubber Body", desc = "Knockback and pulls move him half as far.", kind = "grounded", mult = 0.5 },
		basic = { name = "Pistol", kind = "slash", damage = 8, range = 17, angle = 40 },
		finisher = { name = "Bazooka", kind = "slash", damage = 19, range = 21, angle = 45, knock = 60 },
		abilities = {
			{ name = "Rocket", desc = "An arm stretches across the deck and hauls someone back.", kind = "projectile", cd = 8, speed = 140, damage = 18, blast = 4, hull = 8, pull = 75, size = 1.8, look = "fist" },
			{ name = "Balloon", desc = "Swell up, then let it all go.", kind = "nova", cd = 13, windup = 0.35, radius = 17, damage = 28, knock = 60 },
		},
		ultimate = { name = "Gatling", desc = "A storm of stretching fists, then one the size of a door.", kind = "sequence", windup = 0.6, steps = {
			{ kind = "projectile", speed = 150, damage = 7, count = 5, spread = 0.09, maxHits = 2, blast = 3, hull = 3, size = 1.4, life = 0.3, look = "fist" },
			{ after = 0.2, kind = "projectile", speed = 150, damage = 7, count = 5, spread = 0.09, maxHits = 2, blast = 3, hull = 3, size = 1.4, life = 0.3, look = "fist" },
			{ after = 0.2, kind = "projectile", speed = 150, damage = 7, count = 5, spread = 0.09, maxHits = 2, blast = 3, hull = 3, size = 1.4, life = 0.3, look = "fist" },
			{ after = 0.5, kind = "projectile", speed = 130, damage = 34, blast = 9, hull = 30, knock = 100, size = 5, life = 0.5, look = "fist" },
		} },
	},
	{
		id = "Shangs", name = "Shangs", title = "Red Captain", faction = "Rustwake", tier = 4, health = 135, speed = 16,
		color = rgb(226, 70, 62), element = "will",
		passive = { name = "Emperor's Shade", desc = "Crewmates near him take 12% less damage.", kind = "aura", mult = 0.88, radius = 20 },
		basic = { name = "One-Handed Sabre", kind = "slash", damage = 10, range = 9, angle = 95 },
		finisher = { name = "Captain's Point", kind = "slash", damage = 24, range = 13, angle = 40, stun = 0.4 },
		abilities = {
			{ name = "Divine Departure", desc = "One calm cut that crosses the whole deck.", kind = "slash", cd = 9, windup = 0.3, damage = 32, range = 26, angle = 55, knock = 45 },
			{ name = "Glare", desc = "He looks at them. Their knees go.", kind = "nova", cd = 14, windup = 0.35, radius = 20, damage = 8, stun = 1.3 },
		},
		ultimate = { name = "Conqueror's Will", desc = "Sheer will: enemies drop, the crew rallies, the leaks close.", kind = "sequence", windup = 0.7, steps = {
			{ kind = "nova", radius = 34, damage = 30, stun = 1.8 },
			{ kind = "buff", duration = 7, speed = 1.25, armor = 0.65, regen = 5, radius = 34 },
			{ kind = "repair", leaks = 2, water = 40, heal = 20, radius = 34 },
		} },
	},
	-- NINJA -------------------------------------------------------------------
	{
		id = "Narudo", name = "Narudo", title = "Loudest Ninja Afloat", faction = "Reedshade", tier = 1, health = 115, speed = 18,
		color = rgb(255, 160, 60), element = "wind",
		passive = { name = "Never Give Up", desc = "Below 40% health he hits 20% harder and runs faster.", kind = "grit", below = 0.4, mult = 1.2, speed = 1.2 },
		basic = { name = "Scrappy Swings", kind = "slash", damage = 7, range = 8, angle = 140 },
		finisher = { name = "Uppercut", kind = "slash", damage = 18, range = 10, angle = 60, slow = 0.6 },
		abilities = {
			{ name = "Rasendan", desc = "Spin the wind into one hand and ram it home.", kind = "sequence", cd = 8, windup = 0.25, steps = {
				{ kind = "dash", power = 95, damage = 8, radius = 6 },
				{ after = 0.35, kind = "nova", ahead = 4, radius = 9, damage = 20, knock = 80 },
			} },
			{ name = "Shadow Clones", desc = "Three copies of him rush the nearest enemies.", kind = "projectile", cd = 11, speed = 60, damage = 11, count = 3, spread = 0.6, homing = 4, maxHits = 2, blast = 4, hull = 3, size = 1.6, life = 2.5, look = "double" },
		},
		ultimate = { name = "Tailed Beast Cloak", desc = "A roaring cloak of wild energy wraps around him.", kind = "sequence", windup = 0.6, steps = {
			{ kind = "nova", radius = 18, damage = 20, knock = 80 },
			{ kind = "empower", duration = 7, mult = 1.5, reach = 1.5, speed = 1.35 },
			{ kind = "projectile", speed = 65, damage = 10, count = 5, spread = 0.5, homing = 4, maxHits = 2, blast = 4, hull = 4, size = 1.6, life = 2.5, look = "double" },
		} },
	},
	{
		id = "Sazuke", name = "Sazuke", title = "Storm Heron", faction = "Reedshade", tier = 2, health = 100, speed = 19,
		color = rgb(120, 190, 255), element = "lightning",
		passive = { name = "Sharindan", desc = "He reads the opening: landing an ability takes 2s off the other one.", kind = "chain", refund = 2 },
		basic = { name = "Sword Style", kind = "slash", damage = 8, range = 12, angle = 40 },
		finisher = { name = "Lion Combo", kind = "slash", damage = 18, range = 11, angle = 180, slow = 0.6 },
		abilities = {
			{ name = "Chitori", desc = "Lightning screams along the blade and he runs with it.", kind = "dash", cd = 7, power = 130, damage = 24, radius = 6, stun = 0.4 },
			{ name = "Fireball Jutsu", desc = "Breathe a wide sheet of flame.", kind = "slash", cd = 9, windup = 0.25, damage = 20, range = 24, angle = 55, element = "fire", slow = 0.8 },
		},
		ultimate = { name = "Kirin", desc = "Call down the storm: lightning falls in a line, then all at once.", kind = "sequence", windup = 0.8, steps = {
			{ kind = "nova", ahead = 8, radius = 9, damage = 16 },
			{ after = 0.25, kind = "nova", ahead = 17, radius = 9, damage = 16 },
			{ after = 0.25, kind = "nova", ahead = 26, radius = 10, damage = 18 },
			{ after = 0.4, kind = "nova", ahead = 17, radius = 18, damage = 28, stun = 1 },
		} },
	},
	{
		id = "Obido", name = "Obido", title = "Masked Drifter", faction = "Reedshade", tier = 3, health = 95, speed = 19,
		color = rgb(170, 110, 220), element = "void",
		passive = { name = "Half Elsewhere", desc = "Every ability leaves him 25% faster for 2.5s.", kind = "flutter", speed = 1.25, duration = 2.5 },
		basic = { name = "Chain Work", kind = "slash", damage = 7, range = 11, angle = 110 },
		finisher = { name = "Drag Under", kind = "slash", damage = 18, range = 12, angle = 60, pull = 45 },
		abilities = {
			{ name = "Kamuri", desc = "Spiral out of one place and into another.", kind = "blink", cd = 8, distance = 40, damage = 14, radius = 8 },
			{ name = "Intangibility", desc = "For 1.5s every attack goes straight through him.", kind = "buff", cd = 14, duration = 1.5, speed = 1.35, armor = 0 },
		},
		ultimate = { name = "Dimension Rift", desc = "Tear open a spiral that swallows the deck, then spits it out.", kind = "sequence", windup = 0.7, steps = {
			{ kind = "nova", ahead = 14, radius = 22, damage = 8, gather = 60 },
			{ after = 0.5, kind = "nova", ahead = 14, radius = 20, damage = 8, gather = 60 },
			{ after = 0.5, kind = "nova", ahead = 14, radius = 18, damage = 8, gather = 60 },
			{ after = 0.6, kind = "nova", ahead = 14, radius = 16, damage = 36, knock = 90 },
		} },
	},
	{
		id = "Kaguna", name = "Kaguna", title = "Moon Princess", faction = "Reedshade", tier = 4, health = 150, speed = 15,
		color = rgb(214, 206, 236), element = "moon",
		passive = { name = "Celestial Body", desc = "Takes 20% less damage while not walking.", kind = "still", mult = 0.8 },
		basic = { name = "Palm Strikes", kind = "slash", damage = 10, range = 8, angle = 95 },
		finisher = { name = "Falling Moon", kind = "nova", damage = 24, radius = 11, ahead = 3, knock = 30 },
		abilities = {
			{ name = "Ash Bones", desc = "Seven spears of pale bone.", kind = "projectile", cd = 9, speed = 160, damage = 11, count = 7, spread = 0.1, maxHits = 3, blast = 2.5, hull = 5, size = 0.8, look = "arrow" },
			{ name = "Heavy Gravity", desc = "Everything in the circle suddenly weighs far too much.", kind = "zone", cd = 15, radius = 15, duration = 4, damage = 8, gather = 25, slow = 0.35, reach = 50 },
		},
		ultimate = { name = "Dimension Shift", desc = "The deck becomes another world, and that world falls on them.", kind = "sequence", windup = 0.8, steps = {
			{ kind = "zone", follow = true, radius = 26, duration = 4, damage = 6, slow = 0.4, mark = 1.15 },
			{ after = 0.9, kind = "nova", radius = 26, damage = 14, gather = 50 },
			{ after = 1.1, kind = "nova", radius = 26, damage = 40, stun = 0.8 },
		} },
	},
	-- SPIRIT BLADES -----------------------------------------------------------
	{
		id = "Ishita", name = "Ishita", title = "Lantern Archer", faction = "Lantern", tier = 1, health = 95, speed = 18,
		color = rgb(110, 170, 255), element = "light",
		passive = { name = "Long Sight", desc = "Hits from 25 studs or more do 20% extra.", kind = "distance", min = 25, mult = 1.2 },
		basic = { name = "Spirit Arrows", kind = "projectile", damage = 7, speed = 190, blast = 1.5, hull = 1, size = 0.5, life = 0.35, look = "arrow" },
		finisher = { name = "Split Arrow", kind = "projectile", damage = 8, speed = 190, count = 3, spread = 0.07, maxHits = 2, blast = 2, hull = 2, size = 0.7, life = 0.35, look = "arrow" },
		abilities = {
			{ name = "Full Draw", desc = "Hold, breathe, and put one arrow through anything.", kind = "projectile", cd = 8, windup = 0.4, speed = 280, damage = 30, blast = 3, hull = 12, size = 1.2, life = 1, look = "arrow" },
			{ name = "Flash Step", desc = "Glide to a better angle in a flash of light.", kind = "blink", cd = 8, distance = 32, damage = 8, radius = 7 },
		},
		ultimate = { name = "Licht Regen", desc = "It rains light: volley after volley of arrows.", kind = "sequence", windup = 0.6, steps = {
			{ kind = "projectile", speed = 200, damage = 8, count = 7, spread = 0.07, maxHits = 2, blast = 3, hull = 2, size = 0.7, look = "arrow" },
			{ after = 0.25, kind = "projectile", speed = 200, damage = 8, count = 7, spread = 0.07, maxHits = 2, blast = 3, hull = 2, size = 0.7, look = "arrow" },
			{ after = 0.25, kind = "projectile", speed = 200, damage = 8, count = 7, spread = 0.07, maxHits = 2, blast = 3, hull = 2, size = 0.7, look = "arrow" },
			{ after = 0.5, kind = "projectile", speed = 260, damage = 30, blast = 8, hull = 20, size = 2.2, stun = 0.6, look = "arrow" },
		} },
	},
	{
		id = "Rulia", name = "Rulia", title = "Frost Warden", faction = "Lantern", tier = 2, health = 110, speed = 16,
		color = rgb(170, 230, 255), element = "ice",
		passive = { name = "Frostbite", desc = "Slowed or stunned enemies take 25% more from her.", kind = "brittle", mult = 1.25 },
		basic = { name = "Rime Edge", kind = "slash", damage = 9, range = 10, angle = 110 },
		finisher = { name = "White Sword", kind = "slash", damage = 19, range = 12, angle = 70, slow = 0.5 },
		abilities = {
			{ name = "White Ripple", desc = "A wave of ice rolls out ahead of her and slows everyone.", kind = "slash", cd = 9, windup = 0.25, damage = 20, range = 26, angle = 45, slow = 0.4 },
			{ name = "White Moon", desc = "Trace a circle. The air inside it freezes solid.", kind = "sequence", cd = 13, steps = {
				{ kind = "nova", radius = 14, damage = 6, slow = 0.4 },
				{ after = 0.7, kind = "nova", radius = 14, damage = 22, stun = 1 },
			} },
		},
		ultimate = { name = "Absolute Zero", desc = "The coldest night at sea spreads out from her blade.", kind = "sequence", windup = 0.7, steps = {
			{ kind = "zone", follow = true, radius = 22, duration = 5, damage = 6, slow = 0.4 },
			{ after = 1, kind = "nova", radius = 22, damage = 14, slow = 0.3 },
			{ after = 1, kind = "nova", radius = 22, damage = 32, stun = 1.2 },
		} },
	},
	{
		id = "Ichiko", name = "Ichiko", title = "Grave Cleaver", faction = "Lantern", tier = 3, health = 140, speed = 16,
		color = rgb(120, 110, 200), element = "shadow",
		passive = { name = "Hollow Instinct", desc = "Each hit in a row adds 5% damage, up to 25%.", kind = "momentum", step = 0.05, max = 5, window = 4 },
		basic = { name = "Cleaver Swings", kind = "slash", damage = 10, range = 10, angle = 110 },
		finisher = { name = "Down Through", kind = "slash", damage = 24, range = 12, angle = 60, knock = 50 },
		abilities = {
			{ name = "Getsuka Tensho", desc = "Throw the swing itself: a dark crescent that cuts hulls too.", kind = "projectile", cd = 8, windup = 0.25, speed = 130, damage = 28, blast = 6, hull = 22, knock = 40, size = 3.6, look = "crescent" },
			{ name = "Straight Through", desc = "No plan. He charges, blade first.", kind = "dash", cd = 9, power = 120, damage = 22, radius = 8, knock = 30 },
		},
		ultimate = { name = "Bantai", desc = "Release the blade: faster, longer, and one last huge crescent.", kind = "sequence", windup = 0.7, steps = {
			{ kind = "nova", radius = 14, damage = 14, knock = 50 },
			{ kind = "empower", duration = 7, mult = 1.4, reach = 1.4, speed = 1.35 },
			{ after = 0.7, kind = "projectile", speed = 140, damage = 38, blast = 10, hull = 34, knock = 80, size = 6, look = "crescent" },
		} },
	},
	{
		id = "Aizel", name = "Aizel", title = "Perfect Liar", faction = "Lantern", tier = 4, health = 110, speed = 17,
		color = rgb(255, 214, 130), element = "mirage",
		passive = { name = "According to Plan", desc = "An ability that hits two or more enemies takes 3s off both cooldowns.", kind = "proof", hits = 2, refund = 3 },
		basic = { name = "Unhurried Cuts", kind = "slash", damage = 8, range = 10, angle = 100 },
		finisher = { name = "Already Cut", kind = "slash", damage = 19, range = 13, angle = 50, mark = 1.15 },
		abilities = {
			{ name = "Black Coffin", desc = "A box of dark gravity closes around them.", kind = "sequence", cd = 10, windup = 0.3, steps = {
				{ kind = "nova", ahead = 16, radius = 12, damage = 10, slow = 0.4, element = "coffin" },
				{ after = 0.5, kind = "nova", ahead = 16, radius = 12, damage = 18, element = "coffin" },
			} },
			{ name = "Shattered Illusion", desc = "They struck a mirage. He is already behind them.", kind = "guard", cd = 12, duration = 1.2, behind = true, reply = { radius = 9, damage = 24, stun = 0.7 } },
		},
		ultimate = { name = "Complete Hypnosis", desc = "Nothing they see is real: enemies falter and hurt, his crew mends.", kind = "zone", windup = 0.7, follow = true, radius = 24, duration = 7, damage = 8, slow = 0.5, mark = 1.2, heal = 6 },
	},
	-- SORCERERS ---------------------------------------------------------------
	{
		id = "Itatori", name = "Itatori", title = "Bare-Knuckle Sorcerer", faction = "Knot", tier = 1, health = 120, speed = 18,
		color = rgb(250, 205, 80), element = "impact",
		passive = { name = "Cursed Energy", desc = "Regular hits build cursed energy (5 at most). His next ability hit spends it for 4 damage each.", kind = "debt", each = 4, max = 5, window = 8 },
		basic = { name = "Knuckle Work", kind = "slash", damage = 8, range = 7, angle = 100 },
		finisher = { name = "Divergent Fist", kind = "sequence", damage = 20, steps = {
			{ kind = "slash", damage = 10, range = 8, angle = 80 },
			{ after = 0.3, kind = "nova", ahead = 5, radius = 7, damage = 10, knock = 50 },
		} },
		abilities = {
			{ name = "Shoulder Rush", desc = "Faster than anyone his size should be.", kind = "dash", cd = 7, power = 110, damage = 18, radius = 7, stun = 0.4 },
			{ name = "Deck Breaker", desc = "Punch the deck. Heals him for each foe hit.", kind = "nova", cd = 13, radius = 14, damage = 20, leech = 12 },
		},
		ultimate = { name = "Black Flash", desc = "Four body blows, then one that lands a heartbeat early and cracks the air.", kind = "sequence", windup = 0.5, steps = {
			{ kind = "slash", damage = 9, range = 10, angle = 90, gather = 20 },
			{ after = 0.2, kind = "slash", damage = 9, range = 10, angle = 90, gather = 20 },
			{ after = 0.2, kind = "slash", damage = 9, range = 10, angle = 90, gather = 20 },
			{ after = 0.2, kind = "slash", damage = 9, range = 10, angle = 90, gather = 20 },
			{ after = 0.45, kind = "nova", ahead = 6, radius = 11, damage = 36, knock = 110 },
		} },
	},
	{
		id = "Mezumi", name = "Mezumi", title = "Shadow Keeper", faction = "Knot", tier = 2, health = 100, speed = 17,
		color = rgb(130, 140, 255), element = "shadow",
		passive = { name = "Ten Shadows", desc = "Every fourth hit, a shadow jumps to another enemy close by for 10.", kind = "static", every = 4, damage = 10, radius = 14 },
		basic = { name = "Shadow Staff", kind = "slash", damage = 7, range = 9, angle = 100 },
		finisher = { name = "Toad", kind = "slash", damage = 17, range = 16, angle = 40, pull = 45 },
		abilities = {
			{ name = "Divine Dogs", desc = "Two shadow hounds hunt down whoever is closest.", kind = "projectile", cd = 10, speed = 70, damage = 15, count = 2, spread = 0.5, homing = 3.5, blast = 5, hull = 6, size = 1.8, life = 2.5, look = "hound" },
			{ name = "Nue", desc = "A great storm bird carries him up and crashes down.", kind = "sequence", cd = 11, steps = {
				{ kind = "dash", power = 60, up = 80, damage = 8, radius = 8 },
				{ after = 0.8, kind = "nova", radius = 12, damage = 18, stun = 0.4, element = "lightning" },
			} },
		},
		ultimate = { name = "Chimera Shadow Garden", desc = "The deck turns to shadow and everything in it gets loose.", kind = "sequence", windup = 0.7, steps = {
			{ kind = "zone", follow = true, radius = 22, duration = 5, damage = 6, slow = 0.55 },
			{ kind = "projectile", speed = 70, damage = 11, count = 4, spread = 0.7, homing = 4, maxHits = 2, blast = 5, hull = 6, size = 1.8, life = 2.5, look = "hound" },
			{ after = 1.4, kind = "projectile", speed = 60, damage = 32, homing = 3, blast = 10, hull = 26, knock = 70, size = 4.5, life = 2.5, look = "hound" },
		} },
	},
	{
		id = "Gozo", name = "Gozo", title = "Professor of Distance", faction = "Knot", tier = 3, health = 100, speed = 17,
		color = rgb(240, 240, 250), element = "space",
		passive = { name = "Infinity", desc = "Every 10s, one hit gets closer and closer and never arrives.", kind = "evade", every = 10 },
		basic = { name = "Idle Taps", kind = "slash", damage = 7, range = 14, angle = 35 },
		finisher = { name = "Close Quarters", kind = "slash", damage = 17, range = 15, angle = 45, mark = 1.2 },
		abilities = {
			{ name = "Blue", desc = "Pick a point. Everything nearby is pulled into it.", kind = "nova", cd = 9, windup = 0.25, ahead = 18, radius = 17, damage = 16, gather = 70 },
			{ name = "Red", desc = "The opposite, and much ruder.", kind = "nova", cd = 11, windup = 0.25, ahead = 8, radius = 14, damage = 22, knock = 110 },
		},
		ultimate = { name = "Hollow Purple", desc = "Blue and Red in the same place. Space gives way in a line.", kind = "sequence", windup = 0.8, steps = {
			{ kind = "nova", ahead = 14, radius = 18, damage = 10, gather = 65 },
			{ after = 0.6, kind = "projectile", speed = 150, damage = 50, blast = 12, hull = 40, knock = 90, size = 5, life = 0.6 },
		} },
	},
	{
		id = "Sukuma", name = "Sukuma", title = "King of Cuts", faction = "Knot", tier = 4, health = 105, speed = 19,
		color = rgb(230, 70, 80), element = "cut",
		passive = { name = "Lingering Cuts", desc = "Regular hits keep cutting: 2 damage a second for 3s.", kind = "bleed", damage = 2, ticks = 3 },
		basic = { name = "Idle Cuts", kind = "slash", damage = 7, range = 11, angle = 125 },
		finisher = { name = "Cleave", kind = "slash", damage = 18, range = 16, angle = 80 },
		abilities = {
			{ name = "Dismantle", desc = "Two long cuts, crossed, that nobody sees coming.", kind = "sequence", cd = 8, steps = {
				{ kind = "slash", damage = 15, range = 30, angle = 18 },
				{ after = 0.2, kind = "slash", damage = 15, range = 24, angle = 60 },
			} },
			{ name = "Fire Arrow", desc = "Draw out a burning arrow and let it fly. Terrible for ships.", kind = "projectile", cd = 13, windup = 0.45, speed = 150, damage = 30, blast = 11, hull = 28, size = 1.8, look = "arrow", element = "fire" },
		},
		ultimate = { name = "Malevolent Shrine", desc = "Everything around him is cut, and cut, and cut again.", kind = "sequence", windup = 0.8, steps = {
			{ kind = "nova", radius = 24, damage = 9 },
			{ after = 0.3, kind = "nova", radius = 24, damage = 9 },
			{ after = 0.3, kind = "nova", radius = 24, damage = 9 },
			{ after = 0.3, kind = "nova", radius = 24, damage = 9 },
			{ after = 0.3, kind = "nova", radius = 24, damage = 9 },
			{ after = 0.5, kind = "nova", radius = 24, damage = 26, knock = 50 },
		} },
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

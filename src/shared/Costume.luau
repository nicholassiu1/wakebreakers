-- Builds every character's look out of plain parts, so the game needs no uploaded assets.
-- Each piece is { limb, shape, size, position, rotation in degrees, colour, material }.
-- Limb space: -Z is forward, +X is the character's right.
local Costume = {}

local function rgb(r, g, b)
	return Color3.fromRGB(r, g, b)
end
local v = Vector3.new
local P, F, N, M, W, G =
	Enum.Material.SmoothPlastic, Enum.Material.Fabric, Enum.Material.Neon, Enum.Material.Metal, Enum.Material.Wood, Enum.Material.Glass
local ZERO = Vector3.zero

local function add(t, limb, shape, size, pos, rot, color, mat)
	table.insert(t, { limb = limb, shape = shape, size = size, pos = pos, rot = rot or ZERO, color = color, mat = mat or P })
end

-- shared pieces ---------------------------------------------------------------
local function eyes(t, color)
	for _, s in { -1, 1 } do
		add(t, "Head", "Block", v(0.24, 0.32, 0.06), v(0.25 * s, 0.02, -0.6), v(0, -10 * s, 0), rgb(250, 250, 250))
		add(t, "Head", "Block", v(0.15, 0.26, 0.06), v(0.24 * s, 0, -0.625), v(0, -10 * s, 0), color)
		add(t, "Head", "Block", v(0.06, 0.08, 0.05), v(0.2 * s, 0.07, -0.655), v(0, -10 * s, 0), rgb(255, 255, 255))
		add(t, "Head", "Block", v(0.3, 0.06, 0.08), v(0.25 * s, 0.2, -0.62), v(0, -10 * s, 6 * s), rgb(35, 28, 34))
	end
	add(t, "Head", "Block", v(0.2, 0.04, 0.04), v(0, -0.3, -0.6), nil, rgb(110, 52, 52))
end
local function cap(t, c)
	add(t, "Head", "Egg", v(1.5, 1.25, 1.45), v(0, 0.3, 0.16), nil, c)
end
local function bangs(t, c, n, len)
	for i = 1, n do
		local a = (i - (n + 1) / 2) / n
		add(t, "Head", "Wedge", v(1.15 / n + 0.06, len, 0.26), v(a * 1.15, 0.52 - len / 4, -0.5 + math.abs(a) * 0.3), v(180, -a * 50, a * 14), c)
	end
end
local function spikes(t, c, list)
	for _, s in list do -- { yaw, pitch, length }
		local cf = CFrame.Angles(0, math.rad(s[1]), 0) * CFrame.Angles(math.rad(s[2]), 0, 0)
		local p = v(0, 0.25, 0.1) + cf.LookVector * (0.45 + s[3] / 2)
		add(t, "Head", "Wedge", v(0.5, 0.45, s[3]), p, v(s[2], s[1], 0), c)
	end
end
local function coat(t, main, trim, len)
	add(t, "Torso", "Block", v(2.12, 1.5, 1.12), v(0, 0.15, 0), nil, main, F)
	add(t, "Torso", "Block", v(0.5, 1.52, 0.06), v(0, 0.15, -0.57), nil, trim, F)
	add(t, "Torso", "Block", v(2.16, 0.22, 1.16), v(0, -0.62, 0), nil, trim, F)
	for _, s in { -1, 1 } do
		add(t, "Torso", "Block", v(0.95, len, 0.12), v(0.55 * s, -0.7 - len / 2, 0.58), v(-7, 0, 4 * s), main, F)
		add(t, "Torso", "Block", v(0.12, len * 0.9, 0.85), v(1.08 * s, -0.7 - len * 0.45, 0.1), v(0, 0, 5 * s), main, F)
	end
end
local function sleeves(t, c, cuff)
	for _, l in { "RArm", "LArm" } do
		add(t, l, "Block", v(1.12, 1.25, 1.12), v(0, 0.4, 0), nil, c, F)
		add(t, l, "Block", v(1.2, 0.2, 1.2), v(0, -0.28, 0), nil, cuff, F)
	end
end
local function boots(t, c)
	for _, l in { "RLeg", "LLeg" } do
		add(t, l, "Block", v(1.08, 0.75, 1.08), v(0, -0.6, 0), nil, c)
		add(t, l, "Block", v(1.04, 0.3, 0.3), v(0, -0.84, -0.6), nil, c)
	end
end
-- held weapons: +handle at the hand, business end toward -Z
local function haft(t, len, back, c, w)
	add(t, "RHand", "Block", v(w or 0.22, w or 0.22, len), v(0, 0, -len / 2 + back), nil, c, W)
end

local BRASS, STEEL, DARK = rgb(214, 160, 70), rgb(176, 186, 196), rgb(40, 36, 44)

-- one look per character: skin, shirt, pants, build function ---------------------
local Looks = {}

Looks.Duffy = { rgb(232, 178, 138), rgb(206, 52, 44), rgb(58, 92, 150), function(t)
	local hair = rgb(30, 26, 30)
	eyes(t, rgb(40, 30, 30)) cap(t, hair) bangs(t, hair, 5, 0.45)
	spikes(t, hair, { { 120, 10, 0.5 }, { -120, 10, 0.5 }, { 180, 5, 0.6 } })
	add(t, "Head", "Block", v(0.6, 0.08, 0.05), v(0, -0.32, -0.63), nil, rgb(255, 255, 255)) -- grin
	add(t, "Head", "Cylinder", v(0.34, 1.5, 1.5), v(0, 0.62, 0.1), v(0, 0, 90), BRASS, M) -- diver's goggles, pushed up
	for _, s in { -1, 1 } do add(t, "Head", "Cylinder", v(0.2, 0.5, 0.5), v(0.32 * s, 0.62, -0.68), v(0, 90, 0), rgb(120, 220, 230), N) end
	for _, s in { -1, 1 } do add(t, "Torso", "Block", v(0.75, 1.7, 1.1), v(0.7 * s, 0.05, 0), nil, rgb(206, 52, 44), F) end -- open vest
	add(t, "Torso", "Block", v(2.14, 0.4, 1.14), v(0, -0.75, 0), nil, rgb(244, 200, 70), F)
	for _, l in { "RLeg", "LLeg" } do add(t, l, "Block", v(1.12, 0.25, 1.12), v(0, 0.1, 0), nil, rgb(240, 232, 214), F) end
	for _, h in { "RHand", "LHand" } do -- stretchy forearms, big fists
		for i = 0, 2 do add(t, h, "Cylinder", v(0.2, 1.1, 1.1), v(0, 0.8 - i * 0.32, 0), v(0, 0, 90), rgb(226, 170, 130)) end
		add(t, h, "Egg", v(1.6, 1.5, 1.6), v(0, -0.3, 0), nil, rgb(232, 178, 138))
	end
end }

Looks.Sanzi = { rgb(226, 178, 146), rgb(70, 66, 74), rgb(66, 58, 60), function(t)
	eyes(t, rgb(220, 90, 30)) cap(t, rgb(240, 206, 96))
	bangs(t, rgb(244, 214, 110), 3, 0.8)
	add(t, "Head", "Wedge", v(0.55, 0.8, 0.2), v(0.3, 0.12, -0.6), v(180, 0, 8), rgb(244, 214, 110)) -- fringe over one eye
	add(t, "Torso", "Block", v(1.5, 1.7, 0.1), v(0, -0.2, -0.56), nil, rgb(120, 78, 48), F) -- apron
	add(t, "Torso", "Cylinder", v(1.7, 1.3, 1.3), v(0, 0.15, 1.05), v(0, 0, 90), rgb(92, 70, 66), M) -- boiler
	add(t, "Torso", "Block", v(0.6, 0.4, 0.1), v(0, -0.1, 1.72), nil, rgb(255, 120, 40), N)
	add(t, "Torso", "Cylinder", v(1.4, 0.35, 0.35), v(0.45, 1.5, 1.1), v(0, 0, 90), STEEL, M)
	for _, l in { "RArm", "LArm" } do add(t, l, "Block", v(1.15, 0.8, 1.15), v(0, -0.55, 0), nil, rgb(120, 78, 48), F) end
	boots(t, DARK)
	for _, l in { "RLeg", "LLeg" } do -- furnace boots: he fights with his feet
		add(t, l, "Block", v(1.16, 0.25, 1.16), v(0, -0.3, 0), nil, rgb(255, 130, 40), N)
		add(t, l, "Cylinder", v(0.9, 0.35, 0.35), v(0, -0.2, 0.7), v(0, 0, 90), STEEL, M)
		add(t, l, "Block", v(1.12, 0.14, 1.5), v(0, -0.98, -0.12), nil, rgb(255, 170, 70), N)
	end
end }

Looks.Zoko = { rgb(206, 152, 112), rgb(238, 232, 218), rgb(44, 52, 48), function(t)
	local hair = rgb(70, 150, 96)
	eyes(t, rgb(40, 60, 44)) cap(t, hair)
	spikes(t, hair, { { 0, 65, 0.4 }, { 70, 45, 0.4 }, { -70, 45, 0.4 }, { 180, 30, 0.4 } })
	add(t, "Head", "Block", v(0.06, 0.55, 0.04), v(-0.5, -0.2, -0.6), v(0, 20, 20), rgb(150, 80, 70)) -- scar
	add(t, "Torso", "Block", v(0.6, 0.6, 0.1), v(0, 0.72, -0.5), v(0, 0, 45), rgb(206, 152, 112))
	add(t, "Torso", "Block", v(2.16, 0.6, 1.18), v(0, -0.65, 0), nil, rgb(60, 130, 82), F) -- sash
	add(t, "Torso", "Block", v(0.6, 1.3, 0.12), v(0.8, -1.4, -0.55), v(0, 0, 8), rgb(60, 130, 82), F)
	add(t, "LArm", "Block", v(1.12, 0.3, 1.12), v(0, 0.35, 0), nil, rgb(30, 34, 32), F)
	boots(t, rgb(34, 30, 30))
	for _, h in { "RHand", "LHand" } do -- two blades in hand
		add(t, h, "Block", v(0.2, 0.2, 1), v(0, 0, 0.1), nil, rgb(110, 70, 48), W)
		add(t, h, "Block", v(0.5, 0.5, 0.12), v(0, 0, -0.45), nil, BRASS, M)
		add(t, h, "Block", v(0.1, 0.35, 3), v(0, 0.05, -2), nil, STEEL, M)
		add(t, h, "Wedge", v(0.1, 0.35, 0.7), v(0, 0.05, -3.85), nil, STEEL, M)
	end
	add(t, "RLeg", "Block", v(0.12, 0.35, 2.8), v(0.72, 0.5, 0.5), v(-20, 0, 0), rgb(70, 200, 190), M) -- and a third on the boot
end }

Looks.Shangs = { rgb(214, 160, 130), rgb(78, 100, 96), rgb(96, 82, 62), function(t)
	local beard = rgb(196, 46, 38)
	eyes(t, rgb(80, 110, 90))
	add(t, "Head", "Egg", v(1.1, 0.5, 0.7), v(0, -0.48, -0.32), nil, beard)
	for i = 0, 2 do add(t, "Head", "Block", v(0.05, 0.5, 0.05), v(-0.42 + i * 0.12, 0.05, -0.66), v(0, 0, 12), rgb(150, 70, 60)) end -- old claw marks
	cap(t, beard) bangs(t, beard, 4, 0.55)
	add(t, "Head", "Block", v(1.2, 1.1, 0.3), v(0, -0.2, 0.6), nil, beard)
	coat(t, rgb(44, 40, 50), rgb(214, 188, 130), 0.7) sleeves(t, rgb(44, 40, 50), rgb(214, 188, 130)) boots(t, rgb(74, 60, 48))
	add(t, "Torso", "Block", v(2.3, 2.6, 0.12), v(0, -0.5, 0.75), v(-8, 0, 0), rgb(36, 32, 42), F) -- captain's cape
	add(t, "Torso", "Block", v(2.6, 0.35, 1.3), v(0, 0.95, 0.1), nil, BRASS, F)
	add(t, "RHand", "Block", v(0.22, 0.22, 0.9), v(0, 0, 0.1), nil, DARK, W) -- sabre
	add(t, "RHand", "Egg", v(0.9, 0.9, 0.3), v(0, 0, -0.45), nil, BRASS, M)
	add(t, "RHand", "Block", v(0.12, 0.4, 2.2), v(0, 0.05, -1.6), nil, STEEL, M)
	add(t, "RHand", "Wedge", v(0.12, 0.4, 1.7), v(0, 0.2, -3.4), v(10, 0, 0), STEEL, M)
end }

Looks.Sazuke = { rgb(236, 206, 180), rgb(66, 84, 92), rgb(52, 60, 66), function(t)
	eyes(t, rgb(70, 90, 100)) cap(t, rgb(44, 46, 66))
	spikes(t, rgb(44, 46, 66), { { 150, 10, 0.9 }, { 180, 20, 1.1 }, { -150, 10, 0.9 } })
	-- heron mask pushed up on the head
	add(t, "Head", "Egg", v(1.0, 0.7, 0.9), v(0, 0.75, -0.35), nil, rgb(246, 246, 240))
	add(t, "Head", "Wedge", v(0.28, 0.24, 1.3), v(0, 0.78, -1.3), v(8, 0, 0), rgb(236, 170, 60))
	add(t, "Torso", "Block", v(2.1, 0.5, 1.1), v(0, 0.8, 0), nil, rgb(44, 46, 66), F)
	for i = -2, 2 do -- feather cape
		add(t, "Torso", "Wedge", v(0.5, 0.14, 2.0), v(i * 0.42, -0.2, 0.75), v(-78, i * 6, 0), if i % 2 == 0 then rgb(196, 210, 218) else rgb(108, 128, 140), F)
	end
	add(t, "Torso", "Block", v(2.1, 0.25, 1.1), v(0, -0.75, 0), nil, rgb(108, 158, 74), F)
	for _, l in { "RLeg", "LLeg" } do add(t, l, "Block", v(1.06, 0.9, 1.06), v(0, -0.45, 0), nil, rgb(200, 206, 200), F) end
	add(t, "RHand", "Block", v(0.2, 0.2, 1.1), v(0, 0, 0.1), nil, DARK, W) -- straight sword, charged edge
	add(t, "RHand", "Block", v(0.14, 0.3, 3.6), v(0, 0, -2.2), nil, STEEL, M)
	add(t, "RHand", "Block", v(0.18, 0.08, 3.6), v(0, -0.14, -2.2), nil, rgb(150, 210, 255), N)
	add(t, "RHand", "Wedge", v(0.14, 0.3, 0.6), v(0, 0, -4.3), nil, rgb(150, 210, 255), N)
end }

Looks.Obido = { rgb(240, 206, 184), rgb(38, 34, 48), rgb(34, 32, 42), function(t)
	local hair, purple = rgb(34, 30, 38), rgb(170, 110, 220)
	cap(t, hair) spikes(t, hair, { { 20, 60, 0.6 }, { -30, 55, 0.6 }, { 100, 35, 0.6 }, { -100, 35, 0.6 }, { 180, 35, 0.6 } })
	add(t, "Head", "Egg", v(1.3, 1.45, 0.6), v(0, -0.02, -0.42), nil, rgb(232, 226, 214)) -- driftwood-pale mask, one eye
	add(t, "Head", "Egg", v(0.42, 0.42, 0.12), v(0.26, 0.05, -0.7), nil, rgb(30, 20, 34))
	add(t, "Head", "Egg", v(0.2, 0.2, 0.1), v(0.26, 0.05, -0.76), nil, rgb(240, 60, 70), N)
	for i = 0, 3 do add(t, "Head", "Block", v(0.08, 1.1 - i * 0.2, 0.05), v(-0.1 - i * 0.13, 0.05, -0.74 + i * 0.035), v(0, 0, 12), purple) end
	coat(t, rgb(38, 34, 48), purple, 1.9) sleeves(t, rgb(38, 34, 48), purple) boots(t, rgb(24, 22, 30))
	add(t, "Torso", "Block", v(2.4, 0.7, 1.4), v(0, 0.95, 0.05), nil, rgb(52, 46, 66), F)
	for _, h in { "RHand", "LHand" } do -- chain between the wrists, let out
		add(t, h, "Block", v(1.2, 0.3, 1.2), v(0, 0.3, 0), nil, STEEL, M)
		for i = 0, 3 do add(t, h, "Block", v(if i % 2 == 0 then 0.36 else 0.12, if i % 2 == 0 then 0.12 else 0.36, 0.5), v(0, -0.1 - i * 0.12, -0.7 - i * 0.42), nil, STEEL, M) end
	end
end }

Looks.Kaguna = { rgb(248, 238, 236), rgb(244, 240, 246), rgb(232, 224, 240), function(t)
	local hair, robe, pale = rgb(236, 234, 246), rgb(246, 242, 248), rgb(214, 200, 255)
	eyes(t, rgb(190, 180, 230)) cap(t, hair) bangs(t, hair, 2, 0.6)
	add(t, "Head", "Block", v(1.5, 3.6, 0.35), v(0, -1.5, 0.75), v(-6, 0, 0), hair)
	for _, s in { -1, 1 } do
		add(t, "Head", "Block", v(0.3, 2.2, 0.4), v(0.72 * s, -0.8, 0.05), nil, hair)
		add(t, "Head", "Wedge", v(0.2, 0.9, 0.4), v(0.45 * s, 1.15, 0), v(0, 0, -20 * s), pale, N) -- crescent crown
	end
	add(t, "Head", "Egg", v(0.24, 0.24, 0.1), v(0, 0.33, -0.63), nil, pale, N)
	coat(t, robe, rgb(168, 140, 214), 2.1)
	for _, l in { "RArm", "LArm" } do -- wide hanging sleeves
		add(t, l, "Block", v(1.14, 1.2, 1.14), v(0, 0.4, 0), nil, robe, F)
		add(t, l, "Wedge", v(1.3, 1.5, 1.7), v(0, -0.5, 0.35), nil, robe, F)
	end
	for i = 0, 6 do -- full moon ring of floating stones
		local a = math.rad(i * 30)
		add(t, "Torso", "Egg", v(0.42, 0.42, 0.42), v(math.cos(a) * 2.1, 1 + math.sin(a) * 2.1, 1.1), nil, pale, N)
	end
end }

Looks.Narudo = { rgb(244, 200, 160), rgb(240, 136, 40), rgb(52, 56, 84), function(t)
	local hair, orange = rgb(250, 206, 70), rgb(240, 136, 40)
	eyes(t, rgb(50, 130, 220)) cap(t, hair)
	spikes(t, hair, { { 0, 60, 0.7 }, { 45, 50, 0.8 }, { -45, 50, 0.8 }, { 100, 30, 0.8 }, { -100, 30, 0.8 }, { 180, 45, 0.8 }, { 145, 15, 0.7 }, { -145, 15, 0.7 } })
	add(t, "Head", "Block", v(0.4, 0.08, 0.05), v(0, -0.3, -0.63), nil, rgb(255, 255, 255))
	add(t, "Head", "Block", v(0.3, 0.16, 0.05), v(0.4, -0.15, -0.6), v(0, -20, 20), rgb(250, 240, 220), F) -- sticking plaster
	add(t, "Torso", "Block", v(2.12, 1.5, 1.12), v(0, 0.15, 0), nil, orange, F)
	add(t, "Torso", "Block", v(2.3, 0.6, 1.3), v(0, 0.95, 0), nil, rgb(52, 56, 84), F)
	add(t, "Torso", "Cylinder", v(0.1, 1.1, 1.1), v(0, 0.1, 0.6), v(0, 90, 0), rgb(90, 200, 240), N) -- wind-wheel crest
	add(t, "Torso", "Block", v(0.7, 0.12, 2.6), v(-0.5, 0.6, 1.7), v(18, -12, 0), rgb(226, 74, 60), F) -- long scarf tail
	sleeves(t, orange, rgb(52, 56, 84)) boots(t, rgb(40, 42, 60))
	add(t, "RHand", "Egg", v(1.1, 1.1, 1.1), v(0, -0.7, -0.2), nil, rgb(150, 230, 255), N) -- a ball of wind, always half formed
	add(t, "RHand", "Cylinder", v(0.08, 1.7, 1.7), v(0, -0.7, -0.2), v(0, 0, 70), rgb(230, 250, 255), G)
end }

Looks.Rulia = { rgb(240, 214, 200), rgb(236, 226, 204), rgb(94, 86, 90), function(t)
	local hair, cloth, gold, glass = rgb(228, 206, 150), rgb(240, 230, 208), rgb(220, 164, 60), rgb(178, 232, 255)
	eyes(t, rgb(40, 170, 150)) cap(t, hair) bangs(t, hair, 3, 0.5)
	add(t, "Head", "Wedge", v(0.7, 0.5, 2.6), v(0, -0.6, 1.0), v(-100, 0, 0), hair)
	coat(t, cloth, gold, 1.7) sleeves(t, cloth, gold) boots(t, rgb(110, 84, 62))
	add(t, "LArm", "Block", v(1.35, 0.3, 1.35), v(-0.1, 1.0, 0), v(0, 0, 14), glass, G)
	add(t, "LArm", "Wedge", v(1.2, 0.8, 0.5), v(-0.75, 1.15, 0), v(0, 90, 0), glass, G)
	add(t, "Torso", "Block", v(0.4, 0.4, 0.12), v(0, 0.75, -0.62), v(0, 0, 45), glass, N)
	haft(t, 1.4, 0.7, rgb(110, 84, 62))
	add(t, "RHand", "Block", v(1.6, 0.3, 0.3), v(0, 0, -0.8), nil, gold, M)
	add(t, "RHand", "Block", v(0.14, 0.45, 3.8), v(0, 0, -2.8), nil, glass, G)
	add(t, "RHand", "Wedge", v(0.14, 0.45, 1.2), v(0, 0, -5.3), nil, glass, G)
	add(t, "RHand", "Block", v(0.2, 0.12, 4), v(0, 0, -2.8), nil, rgb(225, 246, 255), N)
	add(t, "RHand", "Block", v(0.06, 0.16, 2.4), v(0, -0.5, 1.2), v(-35, 0, 0), rgb(250, 250, 255), F) -- ribbon
end }

Looks.Ishita = { rgb(110, 76, 58), rgb(228, 218, 196), rgb(64, 70, 98), function(t)
	local hair, blue, gold = rgb(38, 38, 62), rgb(96, 156, 246), rgb(220, 164, 60)
	eyes(t, blue) cap(t, hair)
	spikes(t, hair, { { 35, 35, 0.7 }, { -20, 50, 0.7 }, { 90, 40, 0.6 }, { -90, 40, 0.6 }, { 180, 30, 0.8 } })
	add(t, "Head", "Block", v(0.14, 0.5, 0.14), v(0.72, -0.3, 0), nil, blue, N) -- fork earring
	add(t, "Torso", "Block", v(2.1, 1.2, 1.1), v(0, 0.35, 0), nil, rgb(238, 228, 206), F)
	add(t, "Torso", "Block", v(2.2, 0.55, 1.25), v(0, 0.95, 0), nil, blue, F) -- scarf
	add(t, "Torso", "Wedge", v(0.6, 0.14, 2.4), v(-0.5, 0.2, 1.3), v(-55, -10, 0), blue, F)
	add(t, "Torso", "Block", v(2.14, 0.3, 1.14), v(0, -0.6, 0), nil, gold, F)
	boots(t, rgb(92, 72, 58))
	-- bow of lamplight. It runs front to back at rest, so it stands upright when the arm comes up to aim
	add(t, "LHand", "Block", v(0.3, 0.3, 0.9), v(0, -0.2, 0), nil, DARK, W)
	for _, s in { -1, 1 } do
		add(t, "LHand", "Block", v(0.2, 0.24, 1.5), v(0, -0.1, 1.05 * s), v(-12 * s, 0, 0), blue, N)
		add(t, "LHand", "Block", v(0.18, 0.2, 1.5), v(0, 0.5, 2.25 * s), v(-48 * s, 0, 0), blue, N)
		add(t, "LHand", "Block", v(0.3, 0.45, 0.45), v(0, 0, 1.75 * s), v(45, 0, 0), gold, M)
	end
	add(t, "LHand", "Block", v(0.05, 0.05, 5.4), v(0, 1.02, 0), nil, rgb(220, 236, 255), N)
	add(t, "Torso", "Cylinder", v(1.8, 0.7, 0.7), v(0.4, 0.3, 0.85), v(0, 0, 70), gold, M) -- lamp quiver
	add(t, "Torso", "Egg", v(0.6, 0.6, 0.6), v(0.75, 1.2, 0.85), nil, blue, N)
end }

Looks.Aizel = { rgb(240, 208, 182), rgb(240, 238, 244), rgb(236, 234, 240), function(t)
	local hair, white, violet = rgb(96, 64, 48), rgb(240, 238, 244), rgb(150, 96, 220)
	eyes(t, rgb(120, 72, 40)) cap(t, hair)
	spikes(t, hair, { { 160, 10, 0.5 }, { -160, 10, 0.5 }, { 180, 25, 0.5 } }) -- swept back
	add(t, "Head", "Wedge", v(0.18, 0.7, 0.2), v(0.15, 0.3, -0.66), v(180, 0, 16), hair) -- one loose strand
	coat(t, white, violet, 2.0) sleeves(t, white, violet) boots(t, rgb(60, 50, 70))
	add(t, "Torso", "Block", v(2.4, 0.5, 1.4), v(0, 0.98, 0.1), nil, white, F)
	add(t, "Torso", "Block", v(0.5, 0.5, 0.14), v(0, 0.55, -0.62), v(0, 0, 45), violet, N)
	for i = -1, 1 do -- shards of mirage, hanging in the air behind him
		add(t, "Torso", "Block", v(0.7, 1.3, 0.06), v(i * 1.4, 1.5 - math.abs(i) * 0.4, 1.5), v(0, i * -20, i * 18), rgb(226, 206, 255), G)
	end
	haft(t, 1.1, 0.5, rgb(220, 164, 60))
	add(t, "RHand", "Block", v(0.7, 0.2, 0.2), v(0, 0, -0.6), nil, rgb(220, 164, 60), M)
	add(t, "RHand", "Block", v(0.1, 0.32, 3.4), v(0, 0, -2.4), nil, rgb(250, 244, 230), M) -- plain blade, lit from within
	add(t, "RHand", "Block", v(0.14, 0.08, 3.4), v(0, -0.14, -2.4), nil, rgb(170, 120, 240), N)
end }

Looks.Ichiko = { rgb(240, 200, 164), rgb(36, 34, 44), rgb(34, 32, 42), function(t)
	local hair, black = rgb(240, 122, 40), rgb(40, 38, 50)
	eyes(t, rgb(130, 80, 40)) cap(t, hair)
	spikes(t, hair, { { 10, 60, 0.5 }, { 60, 50, 0.6 }, { -60, 50, 0.6 }, { 120, 30, 0.6 }, { -120, 30, 0.6 }, { 180, 40, 0.6 } })
	for _, s in { -1, 1 } do add(t, "Head", "Block", v(0.36, 0.09, 0.08), v(0.25 * s, 0.22, -0.65), v(0, 0, -16 * s), rgb(190, 90, 30)) end -- scowl
	coat(t, black, rgb(240, 236, 226), 1.5) sleeves(t, black, rgb(240, 236, 226)) boots(t, rgb(30, 28, 34))
	add(t, "Torso", "Block", v(0.3, 2.3, 0.1), v(0, 0.1, -0.64), v(0, 0, 38), rgb(170, 50, 50), F) -- blade strap
	add(t, "Torso", "Block", v(0.7, 0.12, 1.8), v(0.7, -0.9, 1.4), v(-35, 14, 0), rgb(170, 50, 50), F)
	haft(t, 1.8, 1.3, rgb(92, 66, 48), 0.3)
	add(t, "RHand", "Egg", v(0.7, 0.8, 0.7), v(0, 0, 1.4), nil, BRASS, M) -- bell on the pommel
	add(t, "RHand", "Block", v(0.24, 1.5, 4.4), v(0, 0.2, -2.7), nil, rgb(58, 56, 72), M) -- slab of a cleaver
	add(t, "RHand", "Wedge", v(0.24, 1.5, 1.4), v(0, 0.2, -5.6), nil, rgb(58, 56, 72), M)
	add(t, "RHand", "Block", v(0.28, 0.16, 4.4), v(0, -0.55, -2.7), nil, rgb(170, 160, 250), N)
	for i = 0, 2 do add(t, "RHand", "Block", v(0.34, 1.6, 0.4), v(0, 0.2, -1 - i * 0.6), v(12, 0, 0), rgb(236, 228, 210), F) end -- wrappings
end }

Looks.Gozo = { rgb(248, 220, 202), rgb(40, 38, 60), rgb(34, 32, 50), function(t)
	local hair, robe = rgb(244, 246, 252), rgb(44, 42, 68)
	eyes(t, rgb(90, 190, 255)) cap(t, hair)
	spikes(t, hair, { { 0, 75, 0.6 }, { 50, 60, 0.7 }, { -50, 60, 0.7 }, { 120, 45, 0.6 }, { -120, 45, 0.6 }, { 180, 55, 0.6 } })
	for _, s in { -1, 1 } do add(t, "Head", "Cylinder", v(0.08, 0.5, 0.5), v(0.28 * s, 0.0, -0.72), v(0, 90, 0), rgb(24, 24, 40)) end -- round smoked glasses
	add(t, "Head", "Block", v(0.2, 0.06, 0.06), v(0, 0.02, -0.72), nil, STEEL, M)
	coat(t, robe, rgb(70, 66, 110), 1.2) sleeves(t, robe, rgb(70, 66, 110)) boots(t, rgb(24, 22, 34))
	add(t, "Torso", "Cylinder", v(0.45, 1.6, 1.6), v(0, 1.0, 0), v(0, 0, 90), robe, F) -- high collar
	add(t, "RHand", "Egg", v(0.9, 0.9, 0.9), v(0, -0.6, -0.5), nil, rgb(255, 80, 90), N) -- red in one hand, blue in the other
	add(t, "LHand", "Egg", v(0.9, 0.9, 0.9), v(0, -0.6, -0.5), nil, rgb(80, 140, 255), N)
end }

Looks.Itatori = { rgb(242, 202, 170), rgb(44, 44, 66), rgb(40, 40, 58), function(t)
	local hair, navy, red = rgb(236, 140, 136), rgb(44, 44, 70), rgb(214, 60, 56)
	eyes(t, rgb(150, 90, 50))
	add(t, "Head", "Egg", v(1.46, 0.9, 1.45), v(0, 0.02, 0.2), nil, rgb(70, 50, 50)) -- dark sides, bright top
	add(t, "Head", "Egg", v(1.4, 1.0, 1.4), v(0, 0.45, 0.1), nil, hair)
	spikes(t, hair, { { 0, 60, 0.5 }, { 50, 55, 0.5 }, { -50, 55, 0.5 }, { 180, 45, 0.5 } })
	coat(t, navy, rgb(60, 60, 92), 0.3) sleeves(t, navy, red)
	add(t, "Torso", "Egg", v(2.0, 0.9, 1.5), v(0, 0.95, 0.35), nil, red, F) -- hood
	add(t, "Torso", "Block", v(0.14, 1.4, 0.06), v(0, 0.2, -0.62), nil, rgb(244, 200, 80), M)
	boots(t, red)
	for _, h in { "RHand", "LHand" } do -- wrapped fists, knuckles alight
		add(t, h, "Block", v(1.2, 0.9, 1.2), v(0, 0, 0), nil, rgb(240, 232, 220), F)
		for i = -1, 1 do add(t, h, "Cylinder", v(0.14, 0.4, 0.4), v(i * 0.36, -0.15, -0.66), v(0, 90, 0), rgb(80, 170, 255), N) end
	end
end }

Looks.Sukuma = { rgb(244, 212, 190), rgb(70, 62, 96), rgb(48, 46, 66), function(t)
	local hair, cloth, mir = rgb(240, 240, 246), rgb(92, 78, 128), rgb(255, 150, 150)
	eyes(t, rgb(220, 50, 60)) cap(t, hair) bangs(t, hair, 5, 0.6)
	add(t, "Head", "Wedge", v(0.35, 0.4, 0.8), v(-0.6, 0.1, -0.25), v(-90, 0, 0), rgb(54, 46, 70)) -- dark streak
	spikes(t, hair, { { 160, 5, 0.6 }, { -160, 5, 0.6 }, { 180, 35, 0.6 } })
	add(t, "Torso", "Block", v(2.1, 0.9, 1.1), v(0, 0.5, 0), nil, cloth, F)
	add(t, "Torso", "Block", v(2.3, 0.6, 1.3), v(0, 0.95, 0.05), v(0, 0, 0), rgb(54, 46, 70), F)
	add(t, "Torso", "Block", v(1.6, 2.4, 0.12), v(0.4, -0.5, 0.65), v(-8, 0, 6), rgb(54, 46, 70), F) -- half cape
	for i, p in { v(-0.6, 0.4, -0.6), v(0.1, 0.2, -0.6), v(0.7, 0.5, -0.6), v(0.3, -0.4, -0.56) } do
		add(t, "Torso", "Block", v(0.34, 0.34, 0.08), p, v(0, 0, i * 33), mir, G)
	end
	for _, l in { "RLeg", "LLeg" } do add(t, l, "Block", v(1.06, 1.1, 1.06), v(0, -0.4, 0), nil, rgb(54, 46, 70), F) end
	for _, h in { "RHand", "LHand" } do -- mirror shards
		add(t, h, "Block", v(0.2, 0.2, 0.7), v(0, 0, 0), nil, DARK)
		add(t, h, "Wedge", v(0.1, 0.8, 1.9), v(0, 0.1, -1.2), nil, mir, G)
	end
	for _, s in { -1, 1 } do -- broken-mirror crown
		add(t, "Head", "Wedge", v(0.12, 0.7, 0.35), v(0.3 * s, 1.05, -0.2), v(-10, 0, -10 * s), mir, G)
		add(t, "Head", "Block", v(0.3, 0.05, 0.05), v(0.32 * s, -0.16, -0.68), v(0, 0, 18 * s), rgb(220, 50, 60), N)
	end
	add(t, "Head", "Wedge", v(0.12, 1.0, 0.4), v(0, 1.15, -0.2), v(-10, 0, 0), mir, G)
end }

Looks.Mezumi = { rgb(240, 212, 190), rgb(60, 58, 96), rgb(50, 48, 72), function(t)
	local hair, coatc, bolt = rgb(30, 30, 44), rgb(48, 46, 74), rgb(150, 170, 255)
	eyes(t, rgb(110, 120, 250))
	cap(t, rgb(30, 30, 44)) spikes(t, rgb(30, 30, 44), { { 0, 70, 0.8 }, { 55, 45, 0.9 }, { -55, 45, 0.9 }, { 110, 25, 0.8 }, { -110, 25, 0.8 }, { 180, 35, 0.9 } })
	coat(t, coatc, rgb(72, 44, 104), 1.0) sleeves(t, coatc, rgb(72, 44, 104)) boots(t, rgb(72, 44, 104))
	for i = -1, 1 do -- bottle belt
		add(t, "Torso", "Cylinder", v(0.55, 0.42, 0.42), v(i * 0.6, -0.75, -0.72), v(0, 0, 90), if i == 0 then rgb(250, 220, 120) else bolt, N)
		add(t, "Torso", "Cylinder", v(0.18, 0.2, 0.2), v(i * 0.6, -0.4, -0.72), v(0, 0, 90), rgb(170, 120, 80), W)
	end
	for _, s in { -1, 1 } do -- hound-ear hood
		add(t, "Head", "Wedge", v(0.35, 0.8, 0.5), v(0.5 * s, 1.3, 0.1), v(0, 0, -14 * s), rgb(72, 44, 104), F)
	end
	-- storm jar on a pole
	haft(t, 3.4, 0.8, rgb(96, 70, 54))
	add(t, "RHand", "Cylinder", v(1.2, 1.2, 1.2), v(0, 0, -3), v(0, 90, 0), rgb(190, 210, 240), G)
	add(t, "RHand", "Egg", v(0.7, 0.7, 0.8), v(0, 0, -3), nil, bolt, N)
	add(t, "RHand", "Cylinder", v(0.3, 0.7, 0.7), v(0, 0, -3.75), v(0, 90, 0), rgb(170, 120, 80), W)
end }

Costume.Looks = Looks

-- building ---------------------------------------------------------------------
local function toCFrame(piece)
	local r = piece.rot
	if typeof(r) == "CFrame" then
		return CFrame.new(piece.pos) * r
	end
	return CFrame.new(piece.pos) * CFrame.Angles(0, math.rad(r.Y), 0) * CFrame.Angles(math.rad(r.X), 0, 0) * CFrame.Angles(0, 0, math.rad(r.Z))
end

function Costume.makePart(shape, size, color, mat)
	local p
	if shape == "Wedge" then
		p = Instance.new("WedgePart")
	else
		p = Instance.new("Part")
		if shape == "Cylinder" then
			p.Shape = Enum.PartType.Cylinder
		elseif shape == "Egg" then
			local m = Instance.new("SpecialMesh")
			m.MeshType = Enum.MeshType.Sphere
			m.Parent = p
		end
	end
	p.Size = size
	p.Color = color
	p.Material = mat or P
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	if mat == G then
		p.Transparency = 0.25
		p.Reflectance = 0.15
	end
	return p
end

-- where each costume limb lives on R15 and R6 rigs
local LIMBS = {
	Head = { { "Head", CFrame.new() } },
	Torso = { { "UpperTorso", CFrame.new(0, -0.2, 0) }, { "Torso", CFrame.new() } },
	RArm = { { "RightUpperArm", CFrame.new(0, -0.4, 0) }, { "Right Arm", CFrame.new() } },
	LArm = { { "LeftUpperArm", CFrame.new(0, -0.4, 0) }, { "Left Arm", CFrame.new() } },
	RHand = { { "RightHand", CFrame.new() }, { "Right Arm", CFrame.new(0, -0.9, 0) } },
	LHand = { { "LeftHand", CFrame.new() }, { "Left Arm", CFrame.new(0, -0.9, 0) } },
	RLeg = { { "RightLowerLeg", CFrame.new(0, 0.2, 0) }, { "Right Leg", CFrame.new() } },
	LLeg = { { "LeftLowerLeg", CFrame.new(0, 0.2, 0) }, { "Left Leg", CFrame.new() } },
}

function Costume.apply(model: Model, id: string)
	local look = Looks[id]
	local pieces = {}
	look[4](pieces)
	local folder = Instance.new("Folder")
	folder.Name = "Costume"
	for _, piece in pieces do
		for _, option in LIMBS[piece.limb] do
			local limb = model:FindFirstChild(option[1])
			if limb and limb:IsA("BasePart") then
				local p = Costume.makePart(piece.shape, piece.size, piece.color, piece.mat)
				p.Name = piece.limb
				p.CanCollide = false
				p.CanQuery = false
				p.CanTouch = false
				p.Massless = true
				p.CastShadow = piece.size.Magnitude > 1
				local offset = option[2] * toCFrame(piece)
				p.CFrame = limb.CFrame * offset
				local w = Instance.new("Weld")
				w.Part0 = limb
				w.Part1 = p
				w.C0 = offset
				w.Parent = p
				p.Parent = folder
				break
			end
		end
	end
	folder.Parent = model
	return folder
end

function Costume.description(id: string)
	local look = Looks[id]
	local d = Instance.new("HumanoidDescription")
	d.HeadColor, d.LeftArmColor, d.RightArmColor = look[1], look[1], look[1]
	d.TorsoColor = look[2]
	d.LeftLegColor, d.RightLegColor = look[3], look[3]
	return d
end

-- A static mannequin for menus.
function Costume.dummy(id: string): Model
	local look = Looks[id]
	local m = Instance.new("Model")
	m.Name = id
	local function limb(name, size, cf, color, shape)
		local p = Costume.makePart(shape or "Block", size, color, P)
		p.Name = name
		p.CFrame = cf
		p.Anchored = true
		p.Parent = m
		return p
	end
	m.PrimaryPart = limb("Torso", v(2, 2, 1), CFrame.new(0, 3, 0), look[2])
	limb("Head", v(1.25, 1.25, 1.25), CFrame.new(0, 4.6, 0), look[1], "Egg")
	limb("Right Arm", v(1, 2, 1), CFrame.new(1.55, 3.95, 0) * CFrame.Angles(math.rad(35), 0, math.rad(6)) * CFrame.new(0, -0.95, 0), look[1])
	limb("Left Arm", v(1, 2, 1), CFrame.new(-1.55, 3.95, 0) * CFrame.Angles(math.rad(6), 0, math.rad(-8)) * CFrame.new(0, -0.95, 0), look[1])
	limb("Right Leg", v(1, 2, 1), CFrame.new(0.52, 1, 0), look[3])
	limb("Left Leg", v(1, 2, 1), CFrame.new(-0.52, 1, 0), look[3])
	for _, p in Costume.apply(m, id):GetChildren() do
		(p :: BasePart).Anchored = true
	end
	return m
end

return Costume

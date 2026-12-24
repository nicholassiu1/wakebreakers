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

Looks.Juno = { rgb(150, 98, 68), rgb(120, 62, 42), rgb(52, 60, 74), function(t)
	eyes(t, rgb(190, 110, 30)) cap(t, rgb(48, 30, 32)) bangs(t, rgb(48, 30, 32), 4, 0.5)
	add(t, "Head", "Egg", v(0.7, 0.7, 0.7), v(-0.55, 0.85, 0.3), nil, rgb(48, 30, 32))
	add(t, "Head", "Egg", v(0.7, 0.7, 0.7), v(0.55, 0.85, 0.3), nil, rgb(48, 30, 32))
	coat(t, rgb(150, 74, 44), BRASS, 1.1) sleeves(t, rgb(150, 74, 44), BRASS) boots(t, rgb(70, 48, 40))
	for i = 0, 7 do -- riveted diving collar
		local a = i * math.pi / 4
		add(t, "Torso", "Block", v(0.95, 0.5, 0.25), v(math.sin(a) * 1.05, 1.0, math.cos(a) * 0.95), v(0, math.deg(a), 0), BRASS, M)
	end
	add(t, "Torso", "Cylinder", v(1.5, 0.75, 0.75), v(0.45, 0.1, 0.95), v(0, 0, 90), BRASS, M)
	add(t, "Torso", "Cylinder", v(1.5, 0.75, 0.75), v(-0.45, 0.1, 0.95), v(0, 0, 90), BRASS, M)
	haft(t, 3.4, 0.6, STEEL, 0.3)
	add(t, "RHand", "Block", v(0.4, 0.4, 1.2), v(0.7, 0, -2.5), v(0, 50, 0), STEEL, M)
	add(t, "RHand", "Block", v(0.4, 0.4, 1.2), v(-0.7, 0, -2.5), v(0, -50, 0), STEEL, M)
end }

Looks.Tobiah = { rgb(226, 178, 146), rgb(70, 66, 74), rgb(66, 58, 60), function(t)
	eyes(t, rgb(220, 90, 30)) cap(t, rgb(206, 72, 36))
	spikes(t, rgb(230, 92, 40), { { 0, 60, 0.7 }, { 60, 50, 0.6 }, { -60, 50, 0.6 }, { 180, 40, 0.7 }, { 130, 25, 0.6 }, { -130, 25, 0.6 } })
	add(t, "Head", "Block", v(1.3, 0.18, 0.3), v(0, 0.42, -0.55), nil, DARK) -- goggles
	add(t, "Head", "Cylinder", v(0.2, 0.42, 0.42), v(0.28, 0.45, -0.74), v(0, 90, 0), rgb(255, 170, 60), N)
	add(t, "Head", "Cylinder", v(0.2, 0.42, 0.42), v(-0.28, 0.45, -0.74), v(0, 90, 0), rgb(255, 170, 60), N)
	add(t, "Torso", "Block", v(1.5, 1.7, 0.1), v(0, -0.2, -0.56), nil, rgb(120, 78, 48), F) -- apron
	add(t, "Torso", "Cylinder", v(1.7, 1.3, 1.3), v(0, 0.15, 1.05), v(0, 0, 90), rgb(92, 70, 66), M) -- boiler
	add(t, "Torso", "Block", v(0.6, 0.4, 0.1), v(0, -0.1, 1.72), nil, rgb(255, 120, 40), N)
	add(t, "Torso", "Cylinder", v(1.4, 0.35, 0.35), v(0.45, 1.5, 1.1), v(0, 0, 90), STEEL, M)
	for _, l in { "RArm", "LArm" } do add(t, l, "Block", v(1.15, 0.8, 1.15), v(0, -0.55, 0), nil, rgb(120, 78, 48), F) end
	boots(t, DARK) haft(t, 3.6, 0.8, rgb(110, 76, 50))
	add(t, "RHand", "Block", v(1.1, 0.15, 1.2), v(0, 0, -3.2), v(8, 0, 0), STEEL, M) -- shovel
end }

Looks.Perpetua = { rgb(240, 200, 170), rgb(236, 226, 206), rgb(70, 116, 150), function(t)
	local hair = rgb(110, 206, 226)
	eyes(t, rgb(40, 140, 180)) cap(t, hair) bangs(t, hair, 5, 0.55)
	add(t, "Head", "Wedge", v(0.6, 0.6, 2.2), v(0.2, 0.2, 1.5), v(-150, 12, 0), hair)
	add(t, "Head", "Block", v(1.42, 0.22, 1.4), v(0, 0.42, 0.1), nil, rgb(214, 92, 48), F)
	add(t, "Torso", "Block", v(2.1, 0.35, 1.1), v(0, 0.3, 0), v(0, 0, 24), rgb(214, 92, 48), F)
	add(t, "Torso", "Block", v(2.14, 0.3, 1.14), v(0, -0.8, 0), nil, rgb(110, 70, 48), F)
	for _, s in { -1, 1 } do -- folded kite wings
		add(t, "Torso", "Wedge", v(0.12, 1.6, 2.6), v(1.0 * s, 0.7, 1.7), v(25, 28 * s, 0), rgb(236, 110, 60), F)
		add(t, "Torso", "Block", v(0.14, 0.14, 3), v(1.0 * s, 0.0, 1.6), v(25, 28 * s, 0), rgb(110, 70, 48), W)
	end
	boots(t, rgb(110, 70, 48))
	haft(t, 2.6, 0.4, rgb(110, 70, 48))
	add(t, "RHand", "Wedge", v(0.12, 0.9, 1.6), v(0, 0.35, -2.4), v(0, 180, 0), STEEL, M) -- sail knife
end }

Looks.Nils = { rgb(214, 160, 130), rgb(78, 100, 96), rgb(96, 82, 62), function(t)
	local beard = rgb(222, 226, 216)
	eyes(t, rgb(80, 110, 90))
	add(t, "Head", "Egg", v(1.4, 1.3, 0.9), v(0, -0.6, -0.36), nil, beard)
	add(t, "Head", "Block", v(0.8, 0.16, 0.2), v(0, -0.2, -0.66), nil, beard)
	add(t, "Head", "Egg", v(1.5, 1.1, 1.5), v(0, 0.55, 0.05), nil, rgb(190, 90, 52), F) -- wool cap
	add(t, "Head", "Cylinder", v(0.3, 1.5, 1.5), v(0, 0.4, 0.04), v(0, 0, 90), rgb(236, 214, 176), F)
	coat(t, rgb(92, 120, 104), rgb(214, 188, 130), 0.7) sleeves(t, rgb(92, 120, 104), rgb(214, 188, 130)) boots(t, rgb(74, 60, 48))
	for i, p in { v(0.85, 0.75, -0.5), v(1.0, 0.3, 0.5), v(-0.95, 0.8, 0.3) } do -- barnacles
		add(t, "Torso", "Egg", v(0.45, 0.35, 0.45), p, nil, rgb(206, 214, 190 + i * 5))
	end
	haft(t, 3.6, 0.9, rgb(130, 92, 58), 0.28)
	add(t, "RHand", "Block", v(1, 2, 1), v(0, 0, -2.8), nil, rgb(120, 126, 130), M)
end }

Looks.Isao = { rgb(236, 206, 180), rgb(66, 84, 92), rgb(52, 60, 66), function(t)
	eyes(t, rgb(70, 90, 100)) cap(t, rgb(222, 230, 234))
	spikes(t, rgb(222, 230, 234), { { 150, 10, 0.9 }, { 180, 20, 1.1 }, { -150, 10, 0.9 } })
	-- heron mask pushed up on the head
	add(t, "Head", "Egg", v(1.0, 0.7, 0.9), v(0, 0.75, -0.35), nil, rgb(246, 246, 240))
	add(t, "Head", "Wedge", v(0.28, 0.24, 1.3), v(0, 0.78, -1.3), v(8, 0, 0), rgb(236, 170, 60))
	add(t, "Torso", "Block", v(2.1, 0.5, 1.1), v(0, 0.8, 0), nil, rgb(222, 230, 234), F)
	for i = -2, 2 do -- feather cape
		add(t, "Torso", "Wedge", v(0.5, 0.14, 2.0), v(i * 0.42, -0.2, 0.75), v(-78, i * 6, 0), if i % 2 == 0 then rgb(196, 210, 218) else rgb(108, 128, 140), F)
	end
	add(t, "Torso", "Block", v(2.1, 0.25, 1.1), v(0, -0.75, 0), nil, rgb(108, 158, 74), F)
	for _, l in { "RLeg", "LLeg" } do add(t, l, "Block", v(1.06, 0.9, 1.06), v(0, -0.45, 0), nil, rgb(200, 206, 200), F) end
	haft(t, 6.4, 2, rgb(86, 110, 70), 0.18)
	add(t, "RHand", "Wedge", v(0.14, 0.5, 1.5), v(0, 0.05, -5), nil, STEEL, M)
end }

Looks.Mirei = { rgb(246, 220, 206), rgb(92, 76, 112), rgb(66, 56, 82), function(t)
	local hair = rgb(120, 96, 150)
	eyes(t, rgb(150, 100, 200)) cap(t, hair) bangs(t, hair, 3, 0.6)
	add(t, "Head", "Block", v(1.3, 1.5, 0.35), v(0, -0.35, 0.55), nil, hair)
	for _, s in { -1, 1 } do
		add(t, "Head", "Block", v(0.3, 1.2, 0.5), v(0.66 * s, -0.25, 0.1), nil, hair)
		add(t, "Head", "Wedge", v(0.08, 0.3, 1.0), v(0.35 * s, 1.15, -0.35), v(50, 20 * s, 0), rgb(236, 222, 180)) -- antennae
		-- moth wings
		add(t, "Torso", "Egg", v(1.9, 2.4, 0.14), v(1.25 * s, 0.6, 0.9), v(0, 24 * s, -32 * s), rgb(206, 186, 160), F)
		add(t, "Torso", "Egg", v(0.7, 0.8, 0.18), v(1.35 * s, 0.75, 0.92), v(0, 24 * s, 0), rgb(130, 84, 130), F)
		add(t, "Torso", "Egg", v(1.3, 1.7, 0.14), v(0.95 * s, -0.7, 0.85), v(0, 24 * s, 30 * s), rgb(184, 160, 150), F)
	end
	add(t, "Torso", "Egg", v(2.4, 0.8, 1.6), v(0, 0.9, 0), nil, rgb(238, 230, 214), F)
	add(t, "Torso", "Block", v(2.1, 0.5, 1.1), v(0, -0.5, 0), nil, rgb(206, 186, 160), F)
	sleeves(t, rgb(92, 76, 112), rgb(206, 186, 160))
	add(t, "RHand", "Wedge", v(0.12, 0.5, 1.8), v(0, 0, -1.1), nil, rgb(210, 200, 220), M)
end }

Looks.Goro = { rgb(198, 146, 110), rgb(98, 112, 84), rgb(70, 66, 56), function(t)
	local stone = rgb(142, 144, 136)
	eyes(t, rgb(90, 70, 40))
	add(t, "Head", "Egg", v(0.6, 0.6, 0.6), v(0, 0.85, 0.1), nil, DARK)
	add(t, "Head", "Block", v(0.5, 0.12, 0.1), v(-0.27, 0.28, -0.62), v(0, 0, -12), DARK)
	add(t, "Head", "Block", v(0.5, 0.12, 0.1), v(0.27, 0.28, -0.62), v(0, 0, 12), DARK)
	add(t, "Torso", "Block", v(2.3, 1.3, 1.3), v(0, 0.3, 0), nil, rgb(82, 98, 70), F)
	add(t, "Torso", "Cylinder", v(2.5, 0.5, 0.5), v(0, -0.65, -0.4), nil, rgb(214, 196, 150), F) -- rope belt
	-- stone shrine lantern carried on the back
	add(t, "Torso", "Block", v(1.2, 1.1, 1.0), v(0, 0.5, 1.2), nil, stone, Enum.Material.Slate)
	add(t, "Torso", "Block", v(0.7, 0.6, 1.06), v(0, 0.5, 1.22), nil, rgb(255, 190, 90), N)
	add(t, "Torso", "Block", v(2.0, 0.3, 1.6), v(0, 1.2, 1.2), nil, stone, Enum.Material.Slate)
	add(t, "Torso", "Block", v(1.2, 0.3, 1.0), v(0, 1.45, 1.2), nil, stone, Enum.Material.Slate)
	for _, l in { "RArm", "LArm" } do
		add(t, l, "Egg", v(1.6, 1.0, 1.5), v(0, 0.75, 0), nil, stone, Enum.Material.Slate)
		add(t, l, "Block", v(1.14, 0.7, 1.14), v(0, -0.5, 0), nil, rgb(214, 196, 150), F)
	end
	boots(t, rgb(92, 78, 58)) haft(t, 3.2, 0.8, rgb(96, 70, 48), 0.32)
	add(t, "RHand", "Block", v(1.2, 1.2, 1.5), v(0, 0, -2.6), nil, stone, Enum.Material.Slate)
end }

Looks.Suzu = { rgb(250, 216, 194), rgb(214, 74, 96), rgb(58, 44, 60), function(t)
	local hair, red = rgb(54, 40, 58), rgb(226, 84, 104)
	eyes(t, rgb(210, 60, 90)) cap(t, hair) bangs(t, hair, 6, 0.45)
	for _, s in { -1, 1 } do
		add(t, "Head", "Egg", v(0.65, 0.65, 0.65), v(0.72 * s, 0.7, 0.35), nil, hair)
		add(t, "Head", "Wedge", v(0.4, 0.4, 1.7), v(0.95 * s, -0.35, 0.5), v(-85, 0, 10 * s), hair)
	end
	add(t, "Torso", "Block", v(2.1, 1.1, 1.1), v(0, 0.4, 0), nil, red, F)
	add(t, "Torso", "Block", v(0.4, 1.3, 0.08), v(0.12, 0.4, -0.57), v(0, 0, -24), rgb(250, 236, 226), F)
	add(t, "Torso", "Block", v(2.14, 0.55, 1.14), v(0, -0.45, 0), nil, rgb(108, 158, 74), F)
	add(t, "Torso", "Block", v(1.2, 0.9, 0.4), v(0, -0.35, 0.7), nil, rgb(150, 196, 104), F)
	for _, s in { -1, 1 } do add(t, "Torso", "Block", v(1.05, 0.9, 1.3), v(0.56 * s, -1.2, 0), v(0, 0, 5 * s), red, F) end
	sleeves(t, red, rgb(250, 236, 226))
	-- parasol, half open, blades on the rim
	haft(t, 3.4, 0.5, rgb(120, 82, 56), 0.16)
	for i = 0, 7 do
		local a = i * 45
		local d = CFrame.Angles(0, 0, math.rad(a)).UpVector
		add(t, "RHand", "Wedge", v(0.8, 0.1, 1.5), v(0, 0, -2.5) + d * 0.6, (CFrame.Angles(0, 0, math.rad(a)) * CFrame.Angles(math.rad(-50), 0, 0)), if i % 2 == 0 then red else rgb(250, 236, 226), F)
	end
end }

Looks.Ilse = { rgb(240, 214, 200), rgb(236, 226, 204), rgb(94, 86, 90), function(t)
	local hair, cloth, gold, glass = rgb(228, 206, 150), rgb(240, 230, 208), rgb(220, 164, 60), rgb(150, 236, 222)
	eyes(t, rgb(40, 170, 150)) cap(t, hair) bangs(t, hair, 3, 0.5)
	add(t, "Head", "Wedge", v(0.7, 0.5, 2.6), v(0, -0.6, 1.0), v(-100, 0, 0), hair)
	coat(t, cloth, gold, 1.7) sleeves(t, cloth, gold) boots(t, rgb(110, 84, 62))
	add(t, "LArm", "Block", v(1.35, 0.3, 1.35), v(-0.1, 1.0, 0), v(0, 0, 14), glass, G)
	add(t, "LArm", "Wedge", v(1.2, 0.8, 0.5), v(-0.75, 1.15, 0), v(0, 90, 0), glass, G)
	add(t, "Torso", "Block", v(0.4, 0.4, 0.12), v(0, 0.75, -0.62), v(0, 0, 45), glass, N)
	haft(t, 1.4, 0.7, rgb(110, 84, 62))
	add(t, "RHand", "Block", v(1.6, 0.3, 0.3), v(0, 0, -0.8), nil, gold, M)
	add(t, "RHand", "Block", v(0.16, 1.1, 3.8), v(0, 0, -2.8), nil, glass, G)
	add(t, "RHand", "Wedge", v(0.16, 1.1, 1.2), v(0, 0, -5.3), nil, glass, G)
	add(t, "RHand", "Block", v(0.2, 0.12, 4), v(0, 0, -2.8), nil, rgb(220, 255, 250), N)
end }

Looks.Caspian = { rgb(110, 76, 58), rgb(228, 218, 196), rgb(64, 70, 98), function(t)
	local hair, blue, gold = rgb(38, 38, 62), rgb(96, 156, 246), rgb(220, 164, 60)
	eyes(t, blue) cap(t, hair)
	spikes(t, hair, { { 35, 35, 0.7 }, { -20, 50, 0.7 }, { 90, 40, 0.6 }, { -90, 40, 0.6 }, { 180, 30, 0.8 } })
	add(t, "Head", "Block", v(0.14, 0.5, 0.14), v(0.72, -0.3, 0), nil, blue, N) -- fork earring
	add(t, "Torso", "Block", v(2.1, 1.2, 1.1), v(0, 0.35, 0), nil, rgb(238, 228, 206), F)
	add(t, "Torso", "Block", v(2.2, 0.55, 1.25), v(0, 0.95, 0), nil, blue, F) -- scarf
	add(t, "Torso", "Wedge", v(0.6, 0.14, 2.4), v(-0.5, 0.2, 1.3), v(-55, -10, 0), blue, F)
	add(t, "Torso", "Block", v(2.14, 0.3, 1.14), v(0, -0.6, 0), nil, gold, F)
	boots(t, rgb(92, 72, 58))
	for _, h in { "RHand", "LHand" } do -- tuning-fork blades
		add(t, h, "Block", v(0.24, 0.24, 1.0), v(0, 0, 0), nil, DARK, W)
		add(t, h, "Block", v(0.16, 0.8, 0.3), v(0, 0, -0.6), nil, STEEL, M)
		add(t, h, "Block", v(0.14, 0.2, 2.4), v(0, 0.3, -1.9), nil, STEEL, M)
		add(t, h, "Block", v(0.14, 0.2, 2.4), v(0, -0.3, -1.9), nil, STEEL, M)
		add(t, h, "Block", v(0.06, 0.1, 2.0), v(0, 0, -1.8), nil, blue, N)
	end
end }

Looks.Edda = { rgb(250, 224, 204), rgb(246, 236, 214), rgb(226, 206, 170), function(t)
	local hair, wax, flame = rgb(236, 130, 70), rgb(250, 240, 216), rgb(255, 196, 90)
	eyes(t, rgb(200, 120, 40)) cap(t, hair) bangs(t, hair, 4, 0.45)
	add(t, "Head", "Block", v(1.4, 1.0, 0.4), v(0, -0.3, 0.5), nil, hair)
	add(t, "Head", "Cylinder", v(0.14, 1.7, 1.7), v(0, 0.75, 0.1), v(0, 0, 90), rgb(220, 164, 60), M) -- candle crown
	for i = 0, 4 do
		local a = math.rad(i * 72)
		local x, z = math.sin(a) * 0.7, math.cos(a) * -0.7 + 0.1
		add(t, "Head", "Cylinder", v(0.5, 0.2, 0.2), v(x, 1.05, z), v(0, 0, 90), wax)
		add(t, "Head", "Egg", v(0.18, 0.32, 0.18), v(x, 1.42, z), nil, flame, N)
	end
	coat(t, wax, rgb(220, 164, 60), 1.8) sleeves(t, wax, rgb(220, 164, 60))
	haft(t, 1.2, 0.5, rgb(220, 164, 60))
	add(t, "RHand", "Block", v(0.3, 0.4, 2.8), v(0, 0, -2), nil, wax)
	add(t, "RHand", "Egg", v(0.4, 0.5, 1.0), v(0, 0.05, -3.8), nil, flame, N)
end }

Looks.Bram = { rgb(188, 136, 104), rgb(206, 190, 160), rgb(80, 66, 58), function(t)
	local cloth, bronze = rgb(232, 218, 188), rgb(186, 124, 54)
	eyes(t, rgb(120, 80, 30))
	add(t, "Head", "Block", v(1.2, 0.4, 0.3), v(0, -0.5, -0.5), nil, rgb(84, 58, 44))
	add(t, "Head", "Egg", v(1.75, 1.5, 1.75), v(0, 0.45, 0.32), nil, cloth, F) -- hood
	coat(t, cloth, bronze, 1.3) sleeves(t, cloth, bronze) boots(t, rgb(72, 56, 48))
	for _, l in { "RArm", "LArm" } do -- bell pauldrons
		add(t, l, "Egg", v(1.7, 1.2, 1.6), v(0, 0.75, 0), nil, bronze, M)
		add(t, l, "Cylinder", v(0.2, 1.75, 1.75), v(0, 0.45, 0), v(0, 0, 90), rgb(220, 164, 60), M)
	end
	haft(t, 4.2, 1.1, rgb(92, 66, 48), 0.3)
	add(t, "RHand", "Cylinder", v(1.8, 1.7, 1.7), v(0, 0, -3), v(0, 0, 90), bronze, M)
	add(t, "RHand", "Cylinder", v(0.3, 2.2, 2.2), v(0, -0.95, -3), v(0, 0, 90), rgb(220, 164, 60), M)
	add(t, "RHand", "Egg", v(0.6, 0.6, 0.6), v(0, -1.2, -3), nil, STEEL, M)
end }

Looks.Odile = { rgb(222, 180, 156), rgb(62, 58, 84), rgb(46, 42, 62), function(t)
	local hair, robe, chalk = rgb(196, 200, 212), rgb(72, 58, 104), rgb(244, 244, 250)
	eyes(t, rgb(90, 80, 140)) cap(t, hair) bangs(t, hair, 2, 0.5)
	add(t, "Head", "Egg", v(0.85, 0.85, 0.85), v(0, 0.75, 0.6), nil, hair)
	add(t, "Head", "Block", v(0.1, 0.1, 1.6), v(0, 0.8, 0.6), v(0, 70, 20), chalk) -- chalk hairpin
	for _, s in { -1, 1 } do -- half-moon glasses
		add(t, "Head", "Block", v(0.42, 0.06, 0.06), v(0.27 * s, -0.17, -0.68), nil, rgb(220, 180, 90), M)
	end
	coat(t, robe, rgb(196, 160, 230), 1.7) sleeves(t, robe, rgb(196, 160, 230)) boots(t, DARK)
	add(t, "Torso", "Block", v(1.2, 0.08, 0.08), v(0.5, -1.4, -0.62), v(0, 0, 60), chalk)
	add(t, "LHand", "Block", v(0.35, 1.5, 1.2), v(0, 0.1, -0.5), nil, rgb(110, 60, 70)) -- textbook
	add(t, "LHand", "Block", v(0.28, 1.35, 1.25), v(0, 0.1, -0.52), nil, chalk)
	add(t, "RHand", "Cylinder", v(3.4, 0.3, 0.3), v(0, 0, -1.3), v(0, 90, 0), chalk)
	add(t, "RHand", "Cylinder", v(0.5, 0.42, 0.42), v(0, 0, 0.1), v(0, 90, 0), rgb(220, 180, 90), M)
end }

Looks.Teo = { rgb(206, 158, 124), rgb(66, 48, 84), rgb(58, 50, 70), function(t)
	local hair, suit, gold = rgb(70, 46, 40), rgb(84, 56, 112), rgb(246, 200, 74)
	eyes(t, rgb(190, 140, 30)) cap(t, hair)
	add(t, "Head", "Cylinder", v(0.1, 1.9, 1.9), v(0, 0.75, 0.1), v(0, 0, 84), suit, F) -- brimmed hat
	add(t, "Head", "Cylinder", v(0.7, 1.25, 1.25), v(-0.04, 1.1, 0.1), v(0, 0, 84), suit, F)
	add(t, "Head", "Cylinder", v(0.18, 1.32, 1.32), v(0, 0.88, 0.1), v(0, 0, 84), gold, F)
	coat(t, suit, rgb(240, 232, 220), 0.8) sleeves(t, suit, gold) boots(t, DARK)
	add(t, "Torso", "Wedge", v(0.3, 0.9, 0.1), v(0, 0.3, -0.62), v(180, 0, 0), gold, F)
	for i = -3, 3 do -- coin sash
		add(t, "Torso", "Cylinder", v(0.1, 0.42, 0.42), v(i * 0.28, 0.1 + i * 0.2, -0.65), v(0, 90, 0), gold, M)
	end
	add(t, "LHand", "Block", v(0.3, 1.2, 0.95), v(0, 0, -0.45), nil, rgb(120, 44, 52)) -- ledger
	haft(t, 3.6, 0.6, DARK, 0.2) -- cane
	add(t, "RHand", "Cylinder", v(0.2, 0.9, 0.9), v(0, 0, -3.1), nil, gold, M)
end }

Looks.Wren = { rgb(244, 212, 190), rgb(70, 62, 96), rgb(48, 46, 66), function(t)
	local hair, cloth, mir = rgb(240, 240, 246), rgb(92, 78, 128), rgb(176, 226, 250)
	eyes(t, rgb(100, 180, 230)) cap(t, hair) bangs(t, hair, 5, 0.6)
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
end }

Looks.Dusk = { rgb(132, 92, 72), rgb(60, 58, 96), rgb(50, 48, 72), function(t)
	local hair, coatc, bolt = rgb(94, 100, 214), rgb(214, 176, 74), rgb(150, 170, 255)
	eyes(t, rgb(110, 120, 250))
	for i, p in { v(0, 0.7, 0.1), v(0.5, 0.55, 0), v(-0.5, 0.55, 0), v(0.3, 0.6, 0.5), v(-0.3, 0.6, 0.5), v(0.25, 0.7, -0.4), v(-0.25, 0.7, -0.4), v(0, 0.3, 0.6) } do
		add(t, "Head", "Egg", v(0.85, 0.8, 0.85), p, nil, hair:Lerp(rgb(150, 160, 250), i % 3 * 0.2)) -- thundercloud hair
	end
	coat(t, coatc, rgb(72, 44, 104), 1.0) sleeves(t, coatc, rgb(72, 44, 104)) boots(t, rgb(72, 44, 104))
	for i = -1, 1 do -- bottle belt
		add(t, "Torso", "Cylinder", v(0.55, 0.42, 0.42), v(i * 0.6, -0.75, -0.72), v(0, 0, 90), if i == 0 then rgb(250, 220, 120) else bolt, N)
		add(t, "Torso", "Cylinder", v(0.18, 0.2, 0.2), v(i * 0.6, -0.4, -0.72), v(0, 0, 90), rgb(170, 120, 80), W)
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

--!strict
-- O quintal da base: gramado, caminhos, cerca, portal, canteiro de obras dos lotes vazios e os
-- enfeites que aparecem conforme a base cresce. `at(u, v)` devolve o chão do ponto da base, com o
-- +Z apontando para a piscina (u = de lado, v = para o fundo).

local BaseModels = require(script.Parent.BaseModels)

local block, column, oval = BaseModels.block, BaseModels.column, BaseModels.oval

local BaseYard = {}

local WHITE = Color3.fromRGB(245, 247, 250)
local STONE = Color3.fromRGB(200, 196, 188)
local DARKSTONE = Color3.fromRGB(140, 140, 150)
local WOOD = Color3.fromRGB(170, 115, 68)
local DARKWOOD = Color3.fromRGB(110, 72, 45)
local GRASS = Color3.fromRGB(105, 190, 80)
local LEAF = Color3.fromRGB(65, 160, 70)
local DARK = Color3.fromRGB(55, 60, 80)
local GOLD = Color3.fromRGB(255, 200, 50)
local CREAM = Color3.fromRGB(255, 240, 190)
local RED = Color3.fromRGB(230, 75, 70)
local BLUE = Color3.fromRGB(55, 135, 235)
local PINK = Color3.fromRGB(255, 120, 185)
local PURPLE = Color3.fromRGB(165, 100, 240)
local FLOWERS = { RED, GOLD, PINK, PURPLE, WHITE }

export type At = (number, number) -> CFrame
-- Partes que mudam com a cor de piso escolhida; `light` = quanto clareia a cor.
export type Paved = { { part: Part, light: number } }
export type Yard = { paved: Paved, sign: BasePart }

local function lamp(parent: Instance, cf: CFrame, height: number)
	column(parent, 0.9, 0.5, cf * CFrame.new(0, 0.55, 0), DARKSTONE, Enum.Material.Concrete, true)
	column(parent, 0.35, height, cf * CFrame.new(0, height / 2 + 0.3, 0), DARK, Enum.Material.Metal, true)
	local top = cf * CFrame.new(0, height + 0.8, 0)
	local glow = oval(parent, Vector3.new(0.85, 1, 0.85), top, CREAM, Enum.Material.Neon, true)
	column(parent, 1.15, 0.25, top * CFrame.new(0, 0.6, 0), DARK, Enum.Material.Metal)
	oval(parent, Vector3.one * 0.3, top * CFrame.new(0, 0.85, 0), GOLD, Enum.Material.Metal)
	local light = Instance.new("PointLight")
	light.Color = CREAM
	light.Range = 12
	light.Brightness = 0.7
	light.Parent = glow
end

local function bush(parent: Instance, cf: CFrame, size: number, flower: Color3?)
	oval(parent, Vector3.new(1.3, 1, 1.3) * size, cf * CFrame.new(0, 0.7 * size, 0), LEAF, Enum.Material.Grass, true)
	for _, side in { -1, 1 } do
		oval(parent, Vector3.new(0.9, 0.75, 0.9) * size, cf * CFrame.new(side * 0.65 * size, 0.55 * size, 0.15 * size), GRASS, Enum.Material.Grass)
	end
	if flower then
		for i = -1, 1 do
			oval(parent, Vector3.one * 0.28 * size, cf * CFrame.new(i * 0.42 * size, (1.05 - math.abs(i) * 0.2) * size, 0.52 * size), flower)
		end
	end
end

local function tree(parent: Instance, cf: CFrame, fruit: Color3)
	column(parent, 0.9, 4, cf * CFrame.new(0, 2.2, 0), DARKWOOD, Enum.Material.Wood, true)
	for _, root in { Vector3.new(0.45, 0.45, 0), Vector3.new(-0.4, 0.4, 0.25), Vector3.new(0, 0.4, -0.45) } do
		oval(parent, Vector3.new(0.7, 0.6, 0.7), cf * CFrame.new(root), DARKWOOD, Enum.Material.Wood)
	end
	oval(parent, Vector3.new(4.4, 3.4, 4.4), cf * CFrame.new(0, 5, 0), LEAF, Enum.Material.Grass, true)
	oval(parent, Vector3.new(3.2, 2.6, 3.2), cf * CFrame.new(1.1, 5.9, 0.4), GRASS, Enum.Material.Grass)
	oval(parent, Vector3.new(2.8, 2.4, 2.8), cf * CFrame.new(-1.1, 6.2, -0.3), GRASS:Lerp(CREAM, 0.15), Enum.Material.Grass)
	for _, spot in { Vector3.new(-1.5, 4.6, 1.4), Vector3.new(1.6, 4.4, 1.3), Vector3.new(0.4, 5.9, 2), Vector3.new(-0.6, 7, 0.9) } do
		oval(parent, Vector3.one * 0.55, cf * CFrame.new(spot), fruit)
	end
end

local function flowerBed(parent: Instance, cf: CFrame, length: number)
	block(parent, Vector3.new(length, 0.55, 1.9), cf * CFrame.new(0, 0.55, 0), STONE, Enum.Material.Cobblestone, true)
	block(parent, Vector3.new(length - 0.4, 0.15, 1.5), cf * CFrame.new(0, 0.85, 0), DARKWOOD, Enum.Material.Ground)
	local count = math.floor(length / 1.1)
	for i = 1, count do
		local flower = cf * CFrame.new(-length / 2 + (i - 0.5) * length / count, 0.9, if i % 2 == 0 then 0.35 else -0.35)
		oval(parent, Vector3.new(0.8, 0.35, 0.8), flower * CFrame.new(0, 0.1, 0), LEAF)
		column(parent, 0.12, 0.55, flower * CFrame.new(0, 0.4, 0), LEAF)
		local color = FLOWERS[(i - 1) % #FLOWERS + 1]
		for petal = 0, 4 do
			oval(parent, Vector3.new(0.34, 0.16, 0.34), flower * CFrame.new(0, 0.72, 0) * CFrame.Angles(0, petal * math.rad(72), 0) * CFrame.new(0, 0, 0.22), color)
		end
		oval(parent, Vector3.one * 0.24, flower * CFrame.new(0, 0.78, 0), if color == GOLD then DARKWOOD else GOLD)
	end
end

-- Portal de entrada: dois pilares, viga em arco e a placa de madeira com o nome do dono.
local function gate(parent: Instance, at: At): BasePart
	for _, side in { -1, 1 } do
		local foot = at(side * 7.5, 1)
		block(parent, Vector3.new(2.4, 1.4, 2.4), foot * CFrame.new(0, 1, 0), DARKSTONE, Enum.Material.Cobblestone, true)
		block(parent, Vector3.new(1.7, 7.4, 1.7), foot * CFrame.new(0, 5.2, 0), STONE, Enum.Material.Brick, true)
		block(parent, Vector3.new(2.3, 0.5, 2.3), foot * CFrame.new(0, 9.1, 0), WHITE, Enum.Material.Marble, true)
		oval(parent, Vector3.one * 1.3, foot * CFrame.new(0, 9.9, 0), GOLD, Enum.Material.Metal)
		bush(parent, at(side * 9.9, 1.2), 1.1, PINK)
	end
	local top = at(0, 1)
	block(parent, Vector3.new(13.6, 0.7, 1), top * CFrame.new(0, 8.5, 0), DARKWOOD, Enum.Material.Wood, true)
	for i = -6, 6 do
		oval(parent, Vector3.new(1.5, 0.8, 1.1), top * CFrame.new(i * 1.02, 9.1 + (1 - (i / 6) ^ 2) * 1.3, 0), if i % 2 == 0 then LEAF else GRASS)
		if i % 2 == 0 then
			oval(parent, Vector3.one * 0.45, top * CFrame.new(i * 1.02, 9.4 + (1 - (i / 6) ^ 2) * 1.3, 0.55), FLOWERS[(i + 6) / 2 % #FLOWERS + 1])
		end
	end
	for _, side in { -1, 1 } do
		column(parent, 0.18, 0.9, top * CFrame.new(side * 4, 7.8, 0), DARK, Enum.Material.Metal)
	end
	block(parent, Vector3.new(10.8, 2.9, 0.4), top * CFrame.new(0, 6.2, 0), DARKWOOD, Enum.Material.Wood)
	local sign = block(parent, Vector3.new(10.2, 2.3, 0.55), top * CFrame.new(0, 6.2, 0), WOOD, Enum.Material.WoodPlanks)
	for _, side in { -1, 1 } do
		for _, y in { -1, 1 } do
			oval(parent, Vector3.new(0.35, 0.35, 0.75), top * CFrame.new(side * 4.9, 6.2 + y * 0.95, 0), GOLD, Enum.Material.Metal)
		end
	end
	return sign
end

local function fence(parent: Instance, from: CFrame, to: CFrame, posts: number)
	for i = 0, posts do
		local p = from.Position:Lerp(to.Position, i / posts)
		block(parent, Vector3.new(0.9, 2, 0.9), CFrame.new(p + Vector3.new(0, 1.3, 0)), STONE, Enum.Material.Brick, true)
		block(parent, Vector3.new(1.2, 0.3, 1.2), CFrame.new(p + Vector3.new(0, 2.45, 0)), WHITE, Enum.Material.Marble)
		oval(parent, Vector3.one * 0.6, CFrame.new(p + Vector3.new(0, 2.85, 0)), WHITE, Enum.Material.Marble)
		if i < posts then
			local q = from.Position:Lerp(to.Position, (i + 1) / posts)
			local middle = CFrame.lookAt(p:Lerp(q, 0.5), q)
			local length = (q - p).Magnitude
			for _, y in { 1, 1.9 } do
				block(parent, Vector3.new(0.25, 0.3, length), middle * CFrame.new(0, y, 0), WHITE, nil, true)
			end
			for k = 1, 4 do
				local picket = middle * CFrame.new(0, 0, -length / 2 + k * length / 5)
				block(parent, Vector3.new(0.18, 1.8, 0.45), picket * CFrame.new(0, 1.2, 0), WHITE, nil, true)
				oval(parent, Vector3.new(0.2, 0.5, 0.47), picket * CFrame.new(0, 2.1, 0), WHITE)
			end
		end
	end
end

local function paving(parent: Instance, paved: Paved, size: Vector3, cf: CFrame, light: number): Part
	local part = block(parent, size, cf, STONE, Enum.Material.SmoothPlastic)
	table.insert(paved, { part = part, light = light })
	return part
end

-- Caminho de lajotas entre dois pontos retos, com meio-fio branco.
local function path(parent: Instance, paved: Paved, at: At, u1: number, v1: number, u2: number, v2: number, width: number)
	local a, b = at(u1, v1).Position, at(u2, v2).Position
	local length = (b - a).Magnitude
	local frame = CFrame.lookAt(a:Lerp(b, 0.5) + Vector3.new(0, 0.36, 0), b + Vector3.new(0, 0.36, 0))
	paving(parent, paved, Vector3.new(width, 0.1, length), frame, 0)
	local tiles = math.max(1, math.floor(length / 2.2))
	for i = 1, tiles do
		local z = -length / 2 + (i - 0.5) * length / tiles
		for _, side in { -1, 1 } do
			if (i % 2 == 0) == (side == 1) then
				paving(parent, paved, Vector3.new(width / 2 - 0.15, 0.04, length / tiles - 0.15),
					frame * CFrame.new(side * width / 4, 0.06, z), 0.4)
			end
		end
	end
	for _, side in { -1, 1 } do
		block(parent, Vector3.new(0.35, 0.22, length), frame * CFrame.new(side * (width / 2 + 0.17), 0.02, 0), WHITE, Enum.Material.Concrete)
	end
end

-- `spots`: posição {u, v} de cada lote.
function BaseYard.build(parent: Instance, at: At, width: number, depth: number, spots: { { number } }, bank: { number }): Yard
	local paved: Paved = {}
	local middle = at(0, depth / 2)
	block(parent, Vector3.new(width, 0.3, depth), middle * CFrame.new(0, 0.15, 0), GRASS, Enum.Material.Grass, true)
	-- listras de grama aparada
	for i = 0, 3 do
		block(parent, Vector3.new(width / 8, 0.04, depth), middle * CFrame.new(-width / 2 + width / 16 + i * width / 4, 0.3, 0),
			GRASS:Lerp(CREAM, 0.16), Enum.Material.Grass)
	end

	path(parent, paved, at, 0, 0, 0, 34, 6)
	path(parent, paved, at, -12, 22, 12, 22, 4)
	for _, side in { -1, 1 } do
		path(parent, paved, at, side * 3, 13, side * 11, 13, 4)
		path(parent, paved, at, side * 3, 33, side * 11, 33, 4)
	end
	-- praça redonda no meio
	local plaza = column(parent, 17, 0.12, at(0, 22) * CFrame.new(0, 0.38, 0), STONE)
	table.insert(paved, { part = plaza, light = 0 })
	for i = 0, 23 do
		local rim = at(0, 22) * CFrame.Angles(0, i * math.rad(15), 0) * CFrame.new(0, 0.42, 8.5)
		block(parent, Vector3.new(2.25, 0.16, 0.55), rim, WHITE, Enum.Material.Concrete)
	end

	-- lotes com borda de pedra
	for _, spot in spots do
		local lot = at(spot[1], spot[2])
		paving(parent, paved, Vector3.new(13, 0.12, 11), lot * CFrame.new(0, 0.4, 0), 0.25)
		for _, side in { -1, 1 } do
			block(parent, Vector3.new(0.5, 0.35, 11.5), lot * CFrame.new(side * 6.75, 0.45, 0), STONE, Enum.Material.Concrete)
			block(parent, Vector3.new(14, 0.35, 0.5), lot * CFrame.new(0, 0.45, side * 5.75), STONE, Enum.Material.Concrete)
			for _, z in { -1, 1 } do
				block(parent, Vector3.new(0.9, 0.55, 0.9), lot * CFrame.new(side * 6.75, 0.5, z * 5.75), WHITE, Enum.Material.Marble)
			end
		end
	end

	-- cofre: base de metal com moedas empilhadas nos cantos
	local safe = at(bank[1], bank[2])
	block(parent, Vector3.new(7.8, 0.18, 7.8), safe * CFrame.new(0, 0.42, 0), DARK, Enum.Material.Metal)
	for _, x in { -1, 1 } do
		for i = 0, 3 do
			column(parent, 1.1, 0.22, safe * CFrame.new(x * 3.1, 0.65 + i * 0.24, -3.1 + (i % 2) * 0.12), GOLD, Enum.Material.Metal, true)
		end
		column(parent, 1.1, 0.22, safe * CFrame.new(x * 2.1, 0.65, -3.3), GOLD, Enum.Material.Metal, true)
	end

	local half = width / 2
	for _, side in { -1, 1 } do
		fence(parent, at(side * half, 1), at(side * half, depth), 6)
		lamp(parent, at(side * 4.6, 7.5 + (if side == 1 then 0 else 8)), 3.6)
		lamp(parent, at(side * 8, 31), 3.6)
		tree(parent, at(side * (half - 3), depth - 3.2), if side == 1 then RED else GOLD)
		bush(parent, at(side * (half - 2.4), 3), 1.4, GOLD)
		for _, u in { 9.5, 13.5, 17.5 } do
			bush(parent, at(side * u, depth - 1.8), 1.2, if u == 13.5 then PINK else nil)
		end
	end
	fence(parent, at(-half, depth), at(half, depth), 8)

	return { paved = paved, sign = gate(parent, at) }
end

function BaseYard.paint(yard: Yard, color: Color3)
	for _, entry in yard.paved do
		entry.part.Color = color:Lerp(WHITE, entry.light)
	end
end

-- Lote ainda vazio: terra, estacas com fita, material empilhado e um cone.
function BaseYard.site(parent: Instance, cf: CFrame)
	block(parent, Vector3.new(11.6, 0.16, 9.6), cf * CFrame.new(0, 0.46, 0), Color3.fromRGB(160, 120, 80), Enum.Material.Ground)
	for _, x in { -1, 1 } do
		for _, z in { -1, 1 } do
			column(parent, 0.35, 1.9, cf * CFrame.new(x * 5.4, 1.35, z * 4.4), WOOD, Enum.Material.Wood, true)
			oval(parent, Vector3.one * 0.45, cf * CFrame.new(x * 5.4, 2.4, z * 4.4), RED)
		end
		for i = 0, 7 do
			block(parent, Vector3.new(0.1, 0.28, 1.12), cf * CFrame.new(x * 5.4, 1.9, -3.85 + i * 1.1), if i % 2 == 0 then GOLD else DARK)
		end
	end
	for i = 0, 9 do
		block(parent, Vector3.new(1.1, 0.28, 0.1), cf * CFrame.new(-4.85 + i * 1.078, 1.9, -4.4), if i % 2 == 0 then GOLD else DARK)
	end
	-- tábuas, tijolos e monte de areia
	for i = 0, 2 do
		block(parent, Vector3.new(4.4, 0.3, 0.7), cf * CFrame.new(-2.4, 0.7 + i * 0.32, -2.4 + i * 0.1) * CFrame.Angles(0, i * 0.12, 0), WOOD, Enum.Material.WoodPlanks, true)
	end
	for row = 0, 2 do
		for i = 0, 2 - row do
			block(parent, Vector3.new(1.1, 0.5, 0.6), cf * CFrame.new(1.6 + i * 1.18 + row * 0.59, 0.8 + row * 0.52, -2.6), Color3.fromRGB(200, 95, 70), Enum.Material.Brick, true)
		end
	end
	oval(parent, Vector3.new(3.4, 1.8, 3), cf * CFrame.new(-2.8, 0.55, 1.6), Color3.fromRGB(235, 205, 135), Enum.Material.Sand, true)
	column(parent, 0.18, 2.2, cf * CFrame.new(-2.2, 1.9, 1.6) * CFrame.Angles(0, 0, -0.35), DARKWOOD, Enum.Material.Wood)
	-- cone
	local cone = cf * CFrame.new(3.2, 0.5, 2)
	block(parent, Vector3.new(1.6, 0.2, 1.6), cone * CFrame.new(0, 0.1, 0), Color3.fromRGB(255, 125, 35), nil, true)
	for i = 0, 3 do
		column(parent, 1.15 - i * 0.25, 0.45, cone * CFrame.new(0, 0.42 + i * 0.45, 0), if i == 2 then WHITE else Color3.fromRGB(255, 125, 35), nil, true)
	end
end

-- Enfeites do quintal. `stage` = quantos marcos a base já alcançou (0 a 5).
function BaseYard.decorate(parent: Instance, at: At, width: number, depth: number, stage: number)
	local half = width / 2
	if stage >= 1 then -- canteiros nas laterais
		for _, side in { -1, 1 } do
			flowerBed(parent, at(side * (half - 1.8), 25) * CFrame.Angles(0, math.rad(90), 0), 11)
		end
	end
	if stage >= 2 then -- piquenique de um lado, descanso do outro
		local picnic = at(-18, 25)
		column(parent, 0.4, 1.6, picnic * CFrame.new(0, 1.1, 0), DARKWOOD, Enum.Material.Wood, true)
		column(parent, 4, 0.3, picnic * CFrame.new(0, 2, 0), WOOD, Enum.Material.WoodPlanks, true)
		column(parent, 0.2, 3.6, picnic * CFrame.new(0, 3.8, 0), WHITE, Enum.Material.Metal)
		for i = 0, 7 do
			local slice = picnic * CFrame.new(0, 5.5, 0) * CFrame.Angles(0, i * math.rad(45), 0) * CFrame.new(0, 0, 1.4) * CFrame.Angles(math.rad(18), 0, 0)
			oval(parent, Vector3.new(2.4, 0.3, 3.2), slice, if i % 2 == 0 then RED else WHITE, Enum.Material.Fabric)
		end
		oval(parent, Vector3.one * 0.5, picnic * CFrame.new(0, 6.1, 0), GOLD)
		for _, side in { -1, 1 } do
			column(parent, 1.4, 0.9, picnic * CFrame.new(side * 3, 0.75, 0), WOOD, Enum.Material.Wood, true)
		end
		for _, x in { -1.9, 1.9 } do
			local chair = at(18 + x, 25)
			block(parent, Vector3.new(2, 0.3, 3.4), chair * CFrame.new(0, 1, 0), BLUE, Enum.Material.Fabric, true)
			block(parent, Vector3.new(2, 0.3, 2), chair * CFrame.new(0, 1.75, -2.35) * CFrame.Angles(math.rad(50), 0, 0), BLUE, Enum.Material.Fabric, true)
			block(parent, Vector3.new(0.5, 0.34, 3.42), chair * CFrame.new(0, 1, 0), WHITE, Enum.Material.Fabric)
			for _, z in { -1.3, 1.3 } do
				block(parent, Vector3.new(1.8, 0.6, 0.3), chair * CFrame.new(0, 0.6, z), WHITE, nil, true)
			end
		end
	end
	if stage >= 3 then -- bandeirinhas
		for _, v in { 19.5, 46 } do
			local reach = if v > 30 then half - 3 else half - 1
			for _, side in { -1, 1 } do
				column(parent, 0.35, 8, at(side * reach, v) * CFrame.new(0, 4.3, 0), DARKWOOD, Enum.Material.Wood, true)
				oval(parent, Vector3.one * 0.6, at(side * reach, v) * CFrame.new(0, 8.4, 0), GOLD, Enum.Material.Metal)
			end
			local count = 22
			for i = 0, count do
				local t = i / count
				local point = at(-reach + 2 * reach * t, v) * CFrame.new(0, 8.1 - math.sin(t * math.pi) * 1.1, 0)
				block(parent, Vector3.new(2 * reach / count, 0.1, 0.1), point, DARK)
				oval(parent, Vector3.new(0.85, 1.15, 0.12), point * CFrame.new(0, -0.55, 0), FLOWERS[i % #FLOWERS + 1], Enum.Material.Fabric)
			end
		end
	end
	if stage >= 4 then -- palmeiras na entrada
		for _, side in { -1, 1 } do
			local foot = at(side * (half - 3), 6.5)
			local point = foot * CFrame.new(0, 0.3, 0)
			for i = 1, 6 do
				point *= CFrame.Angles(0, 0, side * 0.035)
				column(parent, 1.2 - i * 0.07, 1.25, point * CFrame.new(0, 0.6, 0), if i % 2 == 0 then WOOD else DARKWOOD, Enum.Material.Wood, true)
				point *= CFrame.new(0, 1.15, 0)
			end
			for i = 0, 6 do
				local leaf = point * CFrame.Angles(0, i * math.rad(51.4), 0)
				oval(parent, Vector3.new(1.2, 0.25, 3), leaf * CFrame.new(0, 0.35, 1.2) * CFrame.Angles(math.rad(-12), 0, 0), LEAF, Enum.Material.Grass)
				oval(parent, Vector3.new(0.9, 0.2, 2.4), leaf * CFrame.new(0, -0.15, 3.2) * CFrame.Angles(math.rad(34), 0, 0), GRASS, Enum.Material.Grass)
			end
			for i = 0, 2 do
				oval(parent, Vector3.one * 0.8, point * CFrame.Angles(0, i * 2.1, 0) * CFrame.new(0, -0.1, 0.55), DARKWOOD)
			end
		end
	end
	if stage >= 5 then -- base completa: coroa no portal e brilhos
		local crown = at(0, 1) * CFrame.new(0, 11.05, 0)
		block(parent, Vector3.new(3.4, 0.8, 0.9), crown, GOLD, Enum.Material.Metal)
		for i = -2, 2 do
			local height = if i % 2 == 0 then 1.8 else 1.1
			oval(parent, Vector3.new(0.6, height, 0.6), crown * CFrame.new(i * 0.75, height / 2 + 0.2, 0), GOLD, Enum.Material.Metal)
			oval(parent, Vector3.one * 0.45, crown * CFrame.new(i * 0.75, height + 0.2, 0), if i % 2 == 0 then RED else BLUE, Enum.Material.Neon)
		end
		local sparkle = Instance.new("Sparkles")
		sparkle.SparkleColor = GOLD
		sparkle.Parent = block(parent, Vector3.new(0.4, 0.4, 0.4), crown, GOLD, Enum.Material.Neon)
		for _, side in { -1, 1 } do
			local topiary = at(side * 5.4, depth - 2.4)
			column(parent, 1.8, 1.2, topiary * CFrame.new(0, 0.9, 0), WHITE, Enum.Material.Marble, true)
			for i = 0, 2 do
				oval(parent, Vector3.one * (2 - i * 0.55), topiary * CFrame.new(0, 2.2 + i * 1.25, 0), GOLD, Enum.Material.Metal, true)
			end
		end
	end
end

return BaseYard

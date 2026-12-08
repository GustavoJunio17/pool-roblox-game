--!strict
-- O Jardim das Estátuas atrás de cada piscina: gramado, caminhos, cerca, portal e os pedestais
-- com as estátuas do dono. `at(u, v)` devolve o chão do ponto do jardim, com o +Z apontando
-- para a piscina (u = de lado, v = para o fundo). Só desenha; as regras ficam no GameService.

local TweenService = game:GetService("TweenService")

local StatueGarden = {}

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

local UPRIGHT = CFrame.Angles(0, 0, math.rad(90)) -- cilindro em pé

export type At = (number, number) -> CFrame
export type Pedestal = { cf: CFrame, model: Model }
export type Garden = { sign: BasePart, pedestals: { Pedestal }, shown: { string } }

local RARITY_COLORS: { [string]: Color3 } = {
	["Comum"] = Color3.fromRGB(110, 125, 165),
	["Raro"] = Color3.fromRGB(40, 150, 245),
	["Épico"] = Color3.fromRGB(165, 80, 240),
	["Lendário"] = Color3.fromRGB(255, 130, 20),
}

local function setup(p: BasePart, parent: Instance, size: Vector3, cf: CFrame, color: Color3, material: Enum.Material?, solid: boolean?)
	p.Anchored = true
	p.CanCollide = solid == true
	p.CanTouch = false
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = material or Enum.Material.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.CastShadow = size.Magnitude > 1.2
	p.Parent = parent
end

local function block(parent: Instance, size: Vector3, cf: CFrame, color: Color3, material: Enum.Material?, solid: boolean?): Part
	local p = Instance.new("Part")
	setup(p, parent, size, cf, color, material, solid)
	return p
end

local function column(parent: Instance, diameter: number, height: number, at: CFrame, color: Color3, material: Enum.Material?, solid: boolean?): Part
	local p = block(parent, Vector3.new(height, diameter, diameter), at * UPRIGHT, color, material, solid)
	p.Shape = Enum.PartType.Cylinder
	return p
end

local function oval(parent: Instance, size: Vector3, cf: CFrame, color: Color3, material: Enum.Material?, solid: boolean?): Part
	local p = block(parent, size, cf, color, material, solid)
	local mesh = Instance.new("SpecialMesh")
	mesh.MeshType = Enum.MeshType.Sphere
	mesh.Parent = p
	return p
end

local function peak(parent: Instance, width: number, height: number, depth: number, cf: CFrame, color: Color3, material: Enum.Material?)
	for _, side in { -1, 1 } do
		local p = Instance.new("WedgePart")
		local at = cf * CFrame.new(0, height / 2, side * depth / 4)
		if side == 1 then
			at *= CFrame.Angles(0, math.pi, 0)
		end
		setup(p, parent, Vector3.new(width, height, depth / 2), at, color, material)
	end
end

local function parseKey(key: string): (string, string, number)
	local id, rarity, grade = string.match(key, "^(.-):(.-):(%d)$")
	return id or key, rarity or "Comum", tonumber(grade) or 0
end

-- Uma estátua sobre o pedestal: anel da raridade embaixo e uma forma distinta por tipo.
-- `cf` é o topo do pedestal. Grade 1 doura o metal; grau 2 pinta de arco-íris.
local function figure(parent: Instance, key: string, cf: CFrame)
	local id, rarity, grade = parseKey(key)
	local ringColor = RARITY_COLORS[rarity] or RARITY_COLORS["Comum"]
	local ring = column(parent, 2.6, 0.18, cf * CFrame.new(0, 0.09, 0), ringColor,
		if rarity == "Lendário" or rarity == "Épico" then Enum.Material.Neon else nil)
	ring.Name = "Ring"

	local colors: { [string]: Color3 } = {
		Coletor = Color3.fromRGB(90, 200, 255),
		Moeda = GOLD,
		Mochila = Color3.fromRGB(255, 140, 60),
		Alcance = Color3.fromRGB(120, 220, 90),
		Sorte = Color3.fromRGB(80, 220, 130),
		Velocidade = Color3.fromRGB(255, 220, 80),
		Tesouro = Color3.fromRGB(140, 200, 255),
		Pet = Color3.fromRGB(255, 130, 190),
	}
	local color = colors[id] or WHITE
	local top = cf * CFrame.new(0, 0.18, 0)
	local main: BasePart? = nil

	if id == "Coletor" then -- funil com bocal
		main = column(parent, 1.6, 1.4, top * CFrame.new(0, 0.7, 0), color, Enum.Material.Metal)
		peak(parent, 1.8, 1, 1.8, top * CFrame.new(0, 1.4, 0), color)
		oval(parent, Vector3.one * 0.7, top * CFrame.new(0, 2.9, 0), WHITE)
	elseif id == "Moeda" then -- pilha de moedas
		for i = 0, 2 do
			local coin = column(parent, 2, 0.35, top * CFrame.new(0, 0.18 + i * 0.38, 0), GOLD, Enum.Material.Metal)
			if i == 2 then
				main = coin
			end
		end
		column(parent, 1.2, 0.3, top * CFrame.new(0, 1.25, 0), Color3.fromRGB(255, 240, 160), Enum.Material.Metal)
	elseif id == "Mochila" then -- mochila com aba
		main = oval(parent, Vector3.new(1.8, 2.2, 1.2), top * CFrame.new(0, 1.2, 0), color)
		block(parent, Vector3.new(1.9, 0.9, 0.4), top * CFrame.new(0, 1.9, -0.6), color:Lerp(DARK, 0.3))
		block(parent, Vector3.new(0.5, 1.4, 0.3), top * CFrame.new(0, 1.2, 0.7), DARK)
	elseif id == "Alcance" then -- alvo de três anéis
		main = column(parent, 2.4, 0.3, top * CFrame.new(0, 0.15, 0), WHITE)
		column(parent, 1.7, 0.34, top * CFrame.new(0, 0.17, 0), RED)
		column(parent, 1, 0.38, top * CFrame.new(0, 0.19, 0), WHITE)
		column(parent, 0.45, 0.42, top * CFrame.new(0, 0.21, 0), RED)
		peak(parent, 0.5, 1.2, 0.5, top * CFrame.new(0, 0.4, 0), color)
	elseif id == "Sorte" then -- trevo de quatro folhas
		for i = 0, 3 do
			local leaf = top * CFrame.Angles(0, i * math.rad(90), 0) * CFrame.new(0, 1.9, 0.75)
			oval(parent, Vector3.new(1.1, 1.3, 0.35), leaf, color)
		end
		main = column(parent, 0.25, 1.6, top * CFrame.new(0, 0.8, 0), LEAF)
		oval(parent, Vector3.one * 0.9, top * CFrame.new(0, 2, 0), GOLD, Enum.Material.Metal)
	elseif id == "Velocidade" then -- raio
		peak(parent, 1, 1.6, 0.5, top * CFrame.new(0.3, 1.6, 0), color, Enum.Material.Neon)
		peak(parent, 1, 1.4, 0.5, top * CFrame.new(-0.3, 0.7, 0) * CFrame.Angles(0, 0, math.pi), color, Enum.Material.Neon)
		main = oval(parent, Vector3.one * 0.6, top * CFrame.new(0, 2.6, 0), WHITE, Enum.Material.Neon)
	elseif id == "Tesouro" then -- baú com tampa
		main = block(parent, Vector3.new(2, 1.2, 1.4), top * CFrame.new(0, 0.6, 0), WOOD, Enum.Material.WoodPlanks)
		oval(parent, Vector3.new(2, 1, 1.4), top * CFrame.new(0, 1.4, 0), WOOD:Lerp(WHITE, 0.2), Enum.Material.WoodPlanks)
		block(parent, Vector3.new(2.1, 0.25, 1.5), top * CFrame.new(0, 1.15, 0), GOLD, Enum.Material.Metal)
		block(parent, Vector3.new(0.4, 0.6, 0.2), top * CFrame.new(0, 1, -0.75), GOLD, Enum.Material.Metal)
	elseif id == "Pet" then -- patinha
		main = oval(parent, Vector3.new(1.6, 1.3, 0.6), top * CFrame.new(0, 0.9, 0), color)
		for i = -1, 1 do
			oval(parent, Vector3.new(0.55, 0.7, 0.5), top * CFrame.new(i * 0.6, 1.85, 0), color)
		end
		oval(parent, Vector3.one * 0.5, top * CFrame.new(-0.9, 1.7, 0), color)
	else
		main = oval(parent, Vector3.one * 1.6, top * CFrame.new(0, 1, 0), color)
	end

	if grade == 1 then
		for _, piece in parent:GetChildren() do
			if piece:IsA("BasePart") and piece ~= ring then
				piece.Color = GOLD:Lerp(piece.Color, 0.18)
				piece.Material = Enum.Material.Metal
			end
		end
	elseif grade == 2 then
		local i = 0
		for _, piece in parent:GetChildren() do
			if piece:IsA("BasePart") and piece ~= ring then
				i += 1
				piece.Color = Color3.fromHSV((i * 0.13) % 1, 0.75, 1)
			end
		end
	end
	if grade > 0 and main then
		local sparkle = Instance.new("Sparkles")
		sparkle.SparkleColor = if grade == 1 then GOLD else Color3.fromRGB(190, 230, 255)
		sparkle.Parent = main
	end
end

local function lamp(parent: Instance, cf: CFrame, height: number)
	column(parent, 0.9, 0.5, cf * CFrame.new(0, 0.55, 0), DARKSTONE, Enum.Material.Concrete, true)
	column(parent, 0.35, height, cf * CFrame.new(0, height / 2 + 0.3, 0), DARK, Enum.Material.Metal, true)
	local top = cf * CFrame.new(0, height + 0.8, 0)
	local glow = oval(parent, Vector3.new(0.85, 1, 0.85), top, CREAM, Enum.Material.Neon, true)
	column(parent, 1.15, 0.25, top * CFrame.new(0, 0.6, 0), DARK, Enum.Material.Metal)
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

-- Portal de entrada: dois pilares, viga e a placa de madeira com o nome do dono.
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
		end
	end
end

-- `spots`: posição {u, v} de cada pedestal.
function StatueGarden.build(parent: Instance, at: At, width: number, depth: number, spots: { { number } }): Garden
	local middle = at(0, depth / 2)
	block(parent, Vector3.new(width, 0.3, depth), middle * CFrame.new(0, 0.15, 0), GRASS, Enum.Material.Grass, true)
	for i = 0, 3 do
		block(parent, Vector3.new(width / 8, 0.04, depth), middle * CFrame.new(-width / 2 + width / 16 + i * width / 4, 0.3, 0),
			GRASS:Lerp(CREAM, 0.16), Enum.Material.Grass)
	end

	-- caminho de lajotas da entrada até o fundo
	local function path(u1: number, v1: number, u2: number, v2: number, pathWidth: number)
		local a, b = at(u1, v1).Position, at(u2, v2).Position
		local length = (b - a).Magnitude
		local frame = CFrame.lookAt(a:Lerp(b, 0.5) + Vector3.new(0, 0.36, 0), b + Vector3.new(0, 0.36, 0))
		block(parent, Vector3.new(pathWidth, 0.1, length), frame, STONE, Enum.Material.SmoothPlastic)
		for _, side in { -1, 1 } do
			block(parent, Vector3.new(0.35, 0.22, length), frame * CFrame.new(side * (pathWidth / 2 + 0.17), 0.02, 0), WHITE, Enum.Material.Concrete)
		end
	end
	path(0, 0, 0, depth, 6)
	for _, v in { 12, 28 } do
		path(-24, v, 24, v, 4)
	end

	-- praça redonda no meio
	column(parent, 12, 0.12, at(0, 20) * CFrame.new(0, 0.38, 0), STONE)
	for i = 0, 15 do
		local rim = at(0, 20) * CFrame.Angles(0, i * math.rad(22.5), 0) * CFrame.new(0, 0.42, 6)
		block(parent, Vector3.new(2.4, 0.16, 0.55), rim, WHITE, Enum.Material.Concrete)
	end

	-- pedestais
	local pedestals: { Pedestal } = {}
	for i, spot in spots do
		local cf = at(spot[1], spot[2])
		local model = Instance.new("Model")
		model.Name = "Pedestal" .. i
		model.Parent = parent
		block(model, Vector3.new(3.4, 0.5, 3.4), cf * CFrame.new(0, 0.25, 0), STONE, Enum.Material.Marble, true)
		column(model, 2.4, 1.2, cf * CFrame.new(0, 1.1, 0), WHITE, Enum.Material.Marble, true)
		block(model, Vector3.new(3, 0.3, 3), cf * CFrame.new(0, 1.85, 0), STONE, Enum.Material.Marble, true)
		table.insert(pedestals, { cf = cf * CFrame.new(0, 2, 0), model = model })
	end

	local half = width / 2
	for _, side in { -1, 1 } do
		fence(parent, at(side * half, 1), at(side * half, depth), 6)
		lamp(parent, at(side * 4.6, 7.5), 3.6)
		lamp(parent, at(side * 8, 31), 3.6)
		bush(parent, at(side * (half - 2.4), 3), 1.4, GOLD)
		flowerBed(parent, at(side * (half - 1.8), 40) * CFrame.Angles(0, math.rad(90), 0), 11)
		for _, u in { 9.5, 13.5, 17.5 } do
			bush(parent, at(side * u, depth - 1.8), 1.2, if u == 13.5 then PINK else nil)
		end
	end
	fence(parent, at(-half, depth), at(half, depth), 8)

	return { sign = gate(parent, at), pedestals = pedestals, shown = {} }
end

-- Redesenha só os pedestais que mudaram. `slots` = quantos pedestais estão liberados.
-- Estátua nova nasce pequena e cresce no pedestal (Back); a que sai encolhe e some.
-- O tween é no servidor mas não trava nada: é só visual, um tween por peça.
local function popIn(model: Model)
	local parts: { { part: BasePart, size: Vector3 } } = {}
	for _, descendant in model:GetDescendants() do
		if descendant:IsA("BasePart") then
			table.insert(parts, { part = descendant, size = descendant.Size })
			descendant.Size = descendant.Size * 0.05
		end
	end
	for _, entry in parts do
		TweenService:Create(entry.part, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
			{ Size = entry.size }):Play()
	end
end

local function popOut(model: Model)
	-- renomeia para o próximo update não confundir a estátua que sai com a nova
	model.Name = "StatueLeaving"
	local parts: { { part: BasePart, size: Vector3 } } = {}
	for _, descendant in model:GetDescendants() do
		if descendant:IsA("BasePart") then
			table.insert(parts, { part = descendant, size = descendant.Size })
		end
	end
	for _, entry in parts do
		TweenService:Create(entry.part, TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
			{ Size = entry.size * 0.05 }):Play()
	end
	task.delay(0.25, function()
		model:Destroy()
	end)
end

function StatueGarden.update(garden: Garden, pedestals: { string }, slots: number)
	for i, pedestal in garden.pedestals do
		local key = if i <= slots then pedestals[i] or "" else ""
		if garden.shown[i] ~= key then
			garden.shown[i] = key
			local old = pedestal.model:FindFirstChild("Statue")
			if old then
				popOut(old :: Model)
			end
			if key ~= "" then
				local model = Instance.new("Model")
				model.Name = "Statue"
				model.Parent = pedestal.model
				figure(model, key, pedestal.cf)
				popIn(model)
			end
		end
	end
end

StatueGarden.figure = figure

return StatueGarden

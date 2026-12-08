--!strict
-- Modelos das construções da base, montados por código. `cf` é o chão do lote, com o +Z apontando
-- para a piscina. Cada nível acrescenta coisas ao anterior. Tudo que tem corpo colide; só detalhes
-- finos (flores, frisos, vidros encostados na parede) são atravessáveis.

local BaseModels = {}

local WHITE = Color3.fromRGB(245, 247, 250)
local CREAM = Color3.fromRGB(255, 240, 205)
local RED = Color3.fromRGB(230, 75, 70)
local BLUE = Color3.fromRGB(55, 135, 235)
local AQUA = Color3.fromRGB(90, 210, 235)
local YELLOW = Color3.fromRGB(255, 200, 50)
local WOOD = Color3.fromRGB(170, 115, 68)
local DARKWOOD = Color3.fromRGB(110, 72, 45)
local LEAF = Color3.fromRGB(70, 170, 70)
local STONE = Color3.fromRGB(200, 196, 188)
local SLATE = Color3.fromRGB(125, 128, 140)
local DARK = Color3.fromRGB(55, 60, 80)
local PINK = Color3.fromRGB(255, 120, 185)
local PURPLE = Color3.fromRGB(165, 100, 240)
local GREEN = Color3.fromRGB(80, 210, 110)

local UPRIGHT = CFrame.Angles(0, 0, math.rad(90)) -- cilindro em pé
local ALONG_Z = CFrame.Angles(0, math.rad(90), 0) -- cilindro deitado no eixo Z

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

-- Cilindro deitado: `at` é o centro e o comprimento segue o eixo X de `at`.
local function log(parent: Instance, diameter: number, length: number, at: CFrame, color: Color3, material: Enum.Material?, solid: boolean?): Part
	local p = block(parent, Vector3.new(length, diameter, diameter), at, color, material, solid)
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

-- Telhado de duas águas: cumeeira ao longo do X, base apoiada em `cf`.
local function gable(parent: Instance, width: number, rise: number, depth: number, cf: CFrame, color: Color3, ridge: Color3)
	for _, side in { -1, 1 } do
		local p = Instance.new("WedgePart")
		local at = cf * CFrame.new(0, rise / 2, side * depth / 4)
		if side == 1 then
			at *= CFrame.Angles(0, math.pi, 0)
		end
		setup(p, parent, Vector3.new(width, rise, depth / 2), at, color, nil, true)
		-- fileiras de telha
		local slope = math.atan2(rise, depth / 2)
		for i = 1, 3 do
			local t = i / 4
			block(parent, Vector3.new(width + 0.1, 0.12, 0.35),
				cf * CFrame.new(0, rise * t + 0.05, side * depth / 2 * (1 - t)) * CFrame.Angles(side * slope, 0, 0), color:Lerp(DARK, 0.18))
		end
		block(parent, Vector3.new(width + 0.3, 0.25, 0.4), cf * CFrame.new(0, 0.05, side * depth / 2), ridge)
	end
	log(parent, 0.45, width + 0.3, cf * CFrame.new(0, rise, 0), ridge)
end

local function wedge(parent: Instance, size: Vector3, cf: CFrame, color: Color3, material: Enum.Material?, solid: boolean?): WedgePart
	local p = Instance.new("WedgePart")
	setup(p, parent, size, cf, color, material, solid)
	return p
end

-- Ponta com base em `cf` e bico para +Y.
local function peak(parent: Instance, width: number, height: number, depth: number, cf: CFrame, color: Color3, material: Enum.Material?)
	wedge(parent, Vector3.new(width, height, depth / 2), cf * CFrame.new(0, height / 2, -depth / 4), color, material)
	wedge(parent, Vector3.new(width, height, depth / 2), cf * CFrame.new(0, height / 2, depth / 4) * CFrame.Angles(0, math.pi, 0), color, material)
end

-- Cristal lapidado: duas pontas cruzadas para cima e duas para baixo.
local function crystal(parent: Instance, width: number, height: number, cf: CFrame, color: Color3)
	for _, turn in { 0, math.rad(90) } do
		local facing = cf * CFrame.Angles(0, turn, 0)
		peak(parent, width * 0.7, height * 0.6, width, facing, color:Lerp(Color3.new(1, 1, 1), 0.3), Enum.Material.Neon)
		peak(parent, width * 0.7, height * 0.4, width, facing * CFrame.Angles(0, 0, math.pi), color, Enum.Material.Neon)
	end
end

-- Janela com moldura e travessas, virada para o +Z de `cf`.
local function window(parent: Instance, width: number, height: number, cf: CFrame, frame: Color3)
	block(parent, Vector3.new(width + 0.35, height + 0.35, 0.16), cf, frame)
	local glass = block(parent, Vector3.new(width, height, 0.22), cf, Color3.fromRGB(140, 215, 250), Enum.Material.Glass)
	glass.Reflectance = 0.15
	block(parent, Vector3.new(0.12, height, 0.28), cf, frame)
	block(parent, Vector3.new(width, 0.12, 0.28), cf, frame)
end

local function particles(parent: BasePart, color: Color3, size: number, rate: number, speed: number, gravity: number, life: number)
	local emitter = Instance.new("ParticleEmitter")
	emitter.Color = ColorSequence.new(color)
	emitter.Size = NumberSequence.new(size, size * 0.4)
	emitter.Transparency = NumberSequence.new(0.25, 1)
	emitter.Lifetime = NumberRange.new(life * 0.8, life)
	emitter.Rate = rate
	emitter.Speed = NumberRange.new(speed * 0.8, speed)
	emitter.SpreadAngle = Vector2.new(18, 18)
	emitter.Acceleration = Vector3.new(0, gravity, 0)
	emitter.EmissionDirection = Enum.NormalId.Right -- o cilindro em pé tem o X para cima
	emitter.Parent = parent
end

local builders: { [string]: (Instance, number, CFrame) -> () } = {}

-- Usina de reciclagem: galpão, chaminés listradas, esteira com caixas, canos e engrenagem.
builders.Plant = function(parent, level, cf)
	local wall = Color3.fromRGB(75, 175, 190)
	block(parent, Vector3.new(10.6, 0.5, 7.6), cf * CFrame.new(-0.4, 0.25, -1.2), SLATE, Enum.Material.Concrete, true)
	block(parent, Vector3.new(10, 5, 7), cf * CFrame.new(-0.4, 3, -1.2), wall, nil, true)
	for _, sx in { -1, 1 } do
		for _, sz in { -1, 1 } do
			block(parent, Vector3.new(0.6, 5.2, 0.6), cf * CFrame.new(-0.4 + sx * 4.95, 3.1, -1.2 + sz * 3.45), DARK, Enum.Material.Metal, true)
		end
	end
	block(parent, Vector3.new(10.8, 0.6, 7.8), cf * CFrame.new(-0.4, 5.8, -1.2), DARK, Enum.Material.Metal, true)
	-- telhado em serra, com vidro na face alta
	for i = 0, 2 do
		local tooth = cf * CFrame.new(-4 + i * 3.6, 6.95, -1.2)
		wedge(parent, Vector3.new(7.6, 1.7, 3.5), tooth * CFrame.Angles(0, math.rad(90), 0), Color3.fromRGB(235, 130, 60), Enum.Material.Metal, true)
		local glass = block(parent, Vector3.new(0.12, 1.2, 7), tooth * CFrame.new(1.77, -0.05, 0), Color3.fromRGB(150, 225, 255), Enum.Material.Glass)
		glass.Reflectance = 0.15
		for z = -1, 1 do
			block(parent, Vector3.new(0.18, 1.3, 0.2), tooth * CFrame.new(1.78, -0.05, z * 2.3), DARK, Enum.Material.Metal)
		end
	end
	-- placa redonda de reciclagem
	local badge = cf * CFrame.new(-2.8, 4.45, 2.45)
	log(parent, 1.5, 0.2, badge * ALONG_Z, WHITE)
	for i = 0, 2 do
		local arrow = badge * CFrame.Angles(0, 0, i * math.rad(120)) * CFrame.new(0, 0.42, 0.14)
		block(parent, Vector3.new(0.55, 0.18, 0.1), arrow, GREEN)
		peak(parent, 0.1, 0.28, 0.42, arrow * CFrame.new(0.28, 0, 0) * CFrame.Angles(0, 0, math.rad(-110)), GREEN)
	end
	-- barris coloridos ao lado do portão
	for i, spot in { Vector3.new(-4.9, 0, 3.4), Vector3.new(-3.7, 0, 4.2), Vector3.new(-5, 0, 4.7) } do
		local barrel = cf * CFrame.new(spot)
		local paint = ({ GREEN, BLUE, YELLOW })[i]
		column(parent, 1.1, 1.5, barrel * CFrame.new(0, 0.75, 0), paint, nil, true)
		for _, y in { 0.35, 1.15 } do
			column(parent, 1.2, 0.14, barrel * CFrame.new(0, y, 0), DARK, Enum.Material.Metal)
		end
		column(parent, 0.8, 0.1, barrel * CFrame.new(0, 1.53, 0), paint:Lerp(WHITE, 0.4))
	end
	block(parent, Vector3.new(10.2, 0.4, 0.1), cf * CFrame.new(-0.4, 4.9, 2.34), YELLOW)
	-- portão com batente listrado
	block(parent, Vector3.new(3.2, 3.4, 0.18), cf * CFrame.new(-2.8, 2.2, 2.36), SLATE, Enum.Material.DiamondPlate)
	for i = 0, 5 do
		for _, sx in { -1, 1 } do
			block(parent, Vector3.new(0.35, 0.6, 0.24), cf * CFrame.new(-2.8 + sx * 1.8, 0.8 + i * 0.6, 2.37), if i % 2 == 0 then YELLOW else DARK)
		end
	end
	window(parent, 1.6, 1.3, cf * CFrame.new(0.6, 3.4, 2.36), WHITE)
	-- engrenagem
	local gear = cf * CFrame.new(3, 3, 2.55)
	log(parent, 2.2, 0.35, gear * ALONG_Z, YELLOW, Enum.Material.Metal)
	for i = 0, 7 do
		block(parent, Vector3.new(0.5, 0.5, 0.35), gear * CFrame.Angles(0, 0, i * math.rad(45)) * CFrame.new(0, 1.3, 0), YELLOW, Enum.Material.Metal)
	end
	log(parent, 0.8, 0.5, gear * ALONG_Z, DARK, Enum.Material.Metal)
	-- chaminés: uma por nível
	for i = 1, level do
		local x = -4.6 + i * 2.3
		local height = 2.6 + i * 0.9
		local base = cf * CFrame.new(x, 6.1, -2.6)
		column(parent, 1.5, height, base * CFrame.new(0, height / 2, 0), WHITE, nil, true)
		for band = 1, 2 do
			column(parent, 1.58, 0.45, base * CFrame.new(0, height * band / 2.6, 0), RED)
		end
		local cap = column(parent, 1.85, 0.35, base * CFrame.new(0, height + 0.15, 0), DARK, Enum.Material.Metal, true)
		particles(cap, WHITE, 1, 3, 3, 1, 2.5)
	end
	-- cano lateral
	column(parent, 0.6, 4, cf * CFrame.new(5, 2.6, -2.5), SLATE, Enum.Material.Metal, true)
	log(parent, 0.6, 1.2, cf * CFrame.new(4.8, 4.6, -2.5), SLATE, Enum.Material.Metal)
	-- esteira com roletes e caixas (mais caixas por nível)
	block(parent, Vector3.new(2.2, 0.35, 3.4), cf * CFrame.new(3, 1.1, 3.8), DARK, nil, true)
	for i = 0, 3 do
		log(parent, 0.45, 2.5, cf * CFrame.new(3, 1.05, 2.5 + i * 0.9), SLATE, Enum.Material.Metal)
	end
	for _, sx in { -1, 1 } do
		block(parent, Vector3.new(0.25, 1, 3.2), cf * CFrame.new(3 + sx * 1.1, 0.5, 3.8), SLATE, Enum.Material.Metal, true)
	end
	for i = 1, level do
		local color = ({ GREEN, BLUE, RED })[i]
		block(parent, Vector3.new(0.9, 0.8, 0.8), cf * CFrame.new(3, 1.7, 2.6 + (i - 1) * 1.1), color, nil, true)
		block(parent, Vector3.new(0.5, 0.1, 0.5), cf * CFrame.new(3, 2.15, 2.6 + (i - 1) * 1.1), WHITE)
	end
end

-- Casa: um andar por nível, com janelas floridas, toldo, telhado e chaminé.
builders.House = function(parent, level, cf)
	local walls = { CREAM, Color3.fromRGB(255, 200, 215), Color3.fromRGB(195, 230, 255) }
	block(parent, Vector3.new(11.4, 0.7, 8.4), cf * CFrame.new(0, 0.35, 0), SLATE, Enum.Material.Cobblestone, true)
	for floor = 0, level - 1 do
		local y = 0.7 + floor * 4
		local width = 10.6 - floor * 1
		block(parent, Vector3.new(width, 3.7, 7.4), cf * CFrame.new(0, y + 1.85, 0), walls[floor + 1], nil, true)
		block(parent, Vector3.new(width + 0.5, 0.3, 7.9), cf * CFrame.new(0, y + 3.85, 0), WHITE, nil, true)
		for _, sx in { -1, 1 } do
			block(parent, Vector3.new(0.35, 3.7, 0.35), cf * CFrame.new(sx * width / 2, y + 1.85, 3.7), WHITE)
			local at = cf * CFrame.new(sx * (width / 2 - 2), y + 2.1, 3.75)
			window(parent, 1.7, 1.6, at, WHITE)
			for _, edge in { -1, 1 } do
				block(parent, Vector3.new(0.45, 1.85, 0.18), at * CFrame.new(edge * 1.3, 0, 0), RED:Lerp(DARK, 0.15), Enum.Material.Wood)
			end
			block(parent, Vector3.new(2.2, 0.4, 0.6), at * CFrame.new(0, -1.15, 0.25), DARKWOOD, Enum.Material.Wood)
			for i = -2, 2 do
				oval(parent, Vector3.one * 0.38, at * CFrame.new(i * 0.4, -0.85, 0.3), if i % 2 == 0 then PINK else YELLOW)
			end
			window(parent, 1.6, 1.5, cf * CFrame.new(sx * (width / 2 + 0.05), y + 2.1, -0.5) * CFrame.Angles(0, sx * math.rad(90), 0), WHITE)
		end
	end
	-- porta, degrau e toldo
	block(parent, Vector3.new(2.3, 3.1, 0.16), cf * CFrame.new(0, 2.2, 3.75), WHITE)
	block(parent, Vector3.new(1.9, 2.9, 0.24), cf * CFrame.new(0, 2.15, 3.78), WOOD, Enum.Material.WoodPlanks)
	oval(parent, Vector3.one * 0.3, cf * CFrame.new(0.6, 2.1, 3.98), YELLOW, Enum.Material.Metal)
	block(parent, Vector3.new(2.8, 0.35, 1.2), cf * CFrame.new(0, 0.55, 4.7), STONE, Enum.Material.Concrete, true)
	for i = 0, 4 do
		block(parent, Vector3.new(0.6, 0.18, 1.3), cf * CFrame.new(-1.2 + i * 0.6, 4, 4.2) * CFrame.Angles(math.rad(22), 0, 0),
			if i % 2 == 0 then RED else WHITE, Enum.Material.Fabric)
	end
	-- telhado, janelinha redonda e chaminé
	local top = 0.7 + level * 4
	local width = 10.6 - (level - 1) * 1
	gable(parent, width + 0.8, 3, 9, cf * CFrame.new(0, top, 0), RED, WHITE)
	block(parent, Vector3.new(1.3, 3, 1.3), cf * CFrame.new(width / 3, top + 2.2, -1.6), Color3.fromRGB(175, 90, 70), Enum.Material.Brick, true)
	block(parent, Vector3.new(1.7, 0.35, 1.7), cf * CFrame.new(width / 3, top + 3.85, -1.6), SLATE, Enum.Material.Concrete, true)
	-- caixa de correio
	column(parent, 0.3, 1.8, cf * CFrame.new(5.4, 0.9, 4.8), DARKWOOD, Enum.Material.Wood, true)
	block(parent, Vector3.new(0.9, 0.7, 1.1), cf * CFrame.new(5.4, 2.1, 4.8), BLUE, nil, true)
	block(parent, Vector3.new(0.1, 0.6, 0.35), cf * CFrame.new(5.9, 2.5, 4.8), RED)
end

local function tulip(parent: Instance, at: CFrame, color: Color3)
	column(parent, 0.14, 1.1, at * CFrame.new(0, 0.55, 0), LEAF)
	for _, side in { -1, 1 } do
		oval(parent, Vector3.new(0.5, 0.12, 0.22), at * CFrame.new(side * 0.25, 0.45, 0) * CFrame.Angles(0, 0, side * 0.6), LEAF)
	end
	oval(parent, Vector3.new(0.6, 0.7, 0.6), at * CFrame.new(0, 1.3, 0), color)
	for i = 0, 2 do
		oval(parent, Vector3.new(0.22, 0.5, 0.22), at * CFrame.Angles(0, i * 2.1, 0) * CFrame.new(0, 1.55, 0.22), color:Lerp(WHITE, 0.25))
	end
end

-- Jardim: canteiros de tulipas, cerquinha, banco e, no fim, um arco florido.
builders.Garden = function(parent, level, cf)
	local colors = { RED, YELLOW, PINK, PURPLE, WHITE, Color3.fromRGB(255, 140, 40) }
	block(parent, Vector3.new(12.6, 0.18, 10.6), cf * CFrame.new(0, 0.42, 0), LEAF:Lerp(YELLOW, 0.25), Enum.Material.Grass)
	for bed = 1, level + 1 do
		local x = (bed - (level + 2) / 2) * 3
		block(parent, Vector3.new(2.4, 0.7, 6.4), cf * CFrame.new(x, 0.55, -1), WOOD, Enum.Material.WoodPlanks, true)
		block(parent, Vector3.new(2, 0.12, 6), cf * CFrame.new(x, 0.92, -1), DARKWOOD, Enum.Material.Ground)
		for i = 0, 5 do
			local at = cf * CFrame.new(x + (if i % 2 == 0 then -0.45 else 0.45), 0.92, -3.5 + i * 1)
			tulip(parent, at, colors[(bed + i) % #colors + 1])
			oval(parent, Vector3.new(0.9, 0.35, 0.9), at * CFrame.new(0, 0.12, 0), LEAF)
		end
	end
	-- arbustos floridos nos cantos de trás
	for _, sx in { -1, 1 } do
		local bush = cf * CFrame.new(sx * 5.4, 0.5, -3.9)
		oval(parent, Vector3.new(1.8, 1.8, 1.8), bush * CFrame.new(0, 0.7, 0), LEAF, Enum.Material.Grass, true)
		oval(parent, Vector3.new(1.3, 1.3, 1.3), bush * CFrame.new(-sx * 0.5, 0.45, 0.7), LEAF:Lerp(YELLOW, 0.2), Enum.Material.Grass)
		for _, spot in { Vector3.new(-0.4, 1.4, 0.6), Vector3.new(0.45, 1.05, 0.75), Vector3.new(0, 1.65, 0.2) } do
			oval(parent, Vector3.one * 0.4, bush * CFrame.new(spot), if sx == 1 then PINK else WHITE)
		end
	end
	-- regador
	local can = cf * CFrame.new(4.4, 0.5, 4)
	column(parent, 1.1, 1, can * CFrame.new(0, 0.5, 0), AQUA, Enum.Material.Metal, true)
	log(parent, 0.28, 1.2, can * CFrame.new(0.8, 0.8, 0) * CFrame.Angles(0, 0, 0.55), AQUA, Enum.Material.Metal)
	oval(parent, Vector3.new(0.3, 0.6, 0.6), can * CFrame.new(1.35, 1.15, 0) * CFrame.Angles(0, 0, 0.55), YELLOW, Enum.Material.Metal)
	for i = 0, 4 do
		local angle = math.pi * i / 4
		block(parent, Vector3.new(0.45, 0.14, 0.18), can * CFrame.new(-math.cos(angle) * 0.45, 1.05 + math.sin(angle) * 0.45, 0)
			* CFrame.Angles(0, 0, math.rad(90) - angle), YELLOW, Enum.Material.Metal)
	end
	-- cerca branca atrás
	for i = 0, 12 do
		block(parent, Vector3.new(0.35, 1.6, 0.2), cf * CFrame.new(-6 + i, 0.8, -5), WHITE, nil, true)
		oval(parent, Vector3.new(0.4, 0.4, 0.22), cf * CFrame.new(-6 + i, 1.65, -5), WHITE)
	end
	block(parent, Vector3.new(12.4, 0.2, 0.12), cf * CFrame.new(0, 1.1, -5.1), WHITE, nil, true)
	if level >= 2 then
		local bench = cf * CFrame.new(-3.8, 0, 4)
		block(parent, Vector3.new(3.4, 0.25, 1.2), bench * CFrame.new(0, 1.2, 0), WOOD, Enum.Material.Wood, true)
		block(parent, Vector3.new(3.4, 0.9, 0.2), bench * CFrame.new(0, 2, -0.6), WOOD, Enum.Material.Wood, true)
		for _, sx in { -1, 1 } do
			block(parent, Vector3.new(0.25, 1.1, 1.1), bench * CFrame.new(sx * 1.5, 0.55, 0), DARK, Enum.Material.Metal, true)
		end
	end
	if level >= 3 then
		for _, side in { -1, 1 } do
			column(parent, 0.45, 5.4, cf * CFrame.new(1.5 + side * 2.2, 2.7, 4.2), WHITE, nil, true)
		end
		for i = 0, 10 do
			local angle = math.pi * i / 10
			local at = cf * CFrame.new(1.5 - math.cos(angle) * 2.2, 5.4 + math.sin(angle) * 1.8, 4.2)
			oval(parent, Vector3.one * 0.95, at, LEAF)
			oval(parent, Vector3.one * 0.45, at * CFrame.new(0, 0.2, 0.45), if i % 2 == 0 then PINK else WHITE)
		end
	end
end

-- Fonte da sorte: bacia de pedra, taças de água e um cacho de cristais que brilha.
builders.Fountain = function(parent, level, cf)
	column(parent, 9, 0.4, cf * CFrame.new(0, 0.2, 0), STONE, Enum.Material.Marble, true)
	for i = 0, 15 do
		local at = cf * CFrame.Angles(0, i * math.rad(22.5), 0) * CFrame.new(0, 0.75, 4.2)
		block(parent, Vector3.new(1.75, 1.1, 0.6), at, STONE, Enum.Material.Marble, true)
		block(parent, Vector3.new(1.85, 0.2, 0.8), at * CFrame.new(0, 0.65, 0), WHITE, Enum.Material.Marble)
	end
	local water = column(parent, 8, 0.2, cf * CFrame.new(0, 0.95, 0), Color3.fromRGB(100, 230, 200), Enum.Material.Glass)
	water.Transparency = 0.25
	local height = 1.4 + level * 1.4
	column(parent, 1.4, height, cf * CFrame.new(0, height / 2 + 0.4, 0), STONE, Enum.Material.Marble, true)
	for i = 1, level do
		local diameter = 6 - i * 1.3
		local y = 0.4 + i * 1.4
		column(parent, diameter, 0.45, cf * CFrame.new(0, y, 0), STONE, Enum.Material.Marble, true)
		local pool = column(parent, diameter - 0.4, 0.1, cf * CFrame.new(0, y + 0.27, 0), AQUA, Enum.Material.Glass)
		pool.Transparency = 0.2
		column(parent, 1.8, 0.25, cf * CFrame.new(0, y - 0.4, 0), YELLOW, Enum.Material.Metal)
	end
	-- jatos caindo da taça de cima até a bacia
	local lip = (6 - level * 1.3) / 2
	local from = 0.7 + level * 1.4
	for side = 0, 3 do
		local face = cf * CFrame.Angles(0, side * math.rad(90) + math.rad(45), 0)
		local previous = face * CFrame.new(0, from, lip - 0.1)
		for i = 1, 6 do
			local t = i / 6
			local point = face * CFrame.new(0, from + 1.1 * t - (from - 1.05 + 1.1) * t * t, lip + (3.5 - lip) * t)
			local stream = log(parent, 0.26, (point.Position - previous.Position).Magnitude + 0.08,
				CFrame.lookAt(previous.Position:Lerp(point.Position, 0.5), point.Position) * ALONG_Z, Color3.fromRGB(190, 240, 255), Enum.Material.Glass)
			stream.Transparency = 0.3
			previous = point
		end
		oval(parent, Vector3.new(1, 0.2, 1), previous, WHITE).Transparency = 0.25
		-- moedas da sorte no fundo
		column(parent, 0.55, 0.08, face * CFrame.new(1, 1.08, 2.9), YELLOW, Enum.Material.Metal)
	end
	local size = 0.8 + level * 0.25
	local heart = cf * CFrame.new(0, height + 1.7 + level * 0.15, 0)
	local mouth = column(parent, 0.7, 0.3, cf * CFrame.new(0, height + 0.55, 0), YELLOW, Enum.Material.Metal)
	crystal(parent, size, size * 2.2, heart, GREEN)
	for i = 0, 2 do
		crystal(parent, size * 0.45, size, heart * CFrame.Angles(0, i * 2.1, 0) * CFrame.new(0, -size * 0.5, size * 0.85) * CFrame.Angles(math.rad(25), 0, 0), AQUA)
	end
	local glow = block(parent, Vector3.one * 0.3, heart, GREEN, Enum.Material.Neon)
	local light = Instance.new("PointLight")
	light.Color = GREEN
	light.Range = 14
	light.Parent = glow
	particles(mouth, GREEN:Lerp(WHITE, 0.4), 0.4, 6 * level, 8, -14, 1.1)
end

-- Cantinho pet: uma casinha por nível, potes de ração, brinquedos e cerquinha.
builders.PetHouse = function(parent, level, cf)
	block(parent, Vector3.new(12.4, 0.25, 10), cf * CFrame.new(0, 0.12, 0), LEAF:Lerp(YELLOW, 0.3), Enum.Material.Grass, true)
	local colors = { RED, BLUE, PURPLE }
	for i = 1, level do
		local at = cf * CFrame.new((i - (level + 1) / 2) * 4, 0.25, -2.4)
		block(parent, Vector3.new(3, 2.3, 2.8), at * CFrame.new(0, 1.15, 0), WOOD, Enum.Material.WoodPlanks, true)
		oval(parent, Vector3.new(1.5, 1.9, 0.25), at * CFrame.new(0, 0.9, 1.4), DARK)
		-- telhado virado de frente (cumeeira apontando para a piscina)
		gable(parent, 3.4, 1.5, 3.6, at * CFrame.new(0, 2.3, 0) * CFrame.Angles(0, math.rad(90), 0), colors[i], WHITE)
		-- plaquinha de osso
		block(parent, Vector3.new(0.8, 0.22, 0.1), at * CFrame.new(0, 2.05, 1.46), WHITE)
		for _, sx in { -1, 1 } do
			oval(parent, Vector3.new(0.3, 0.45, 0.12), at * CFrame.new(sx * 0.45, 2.05, 1.46), WHITE)
		end
		column(parent, 1.3, 0.4, at * CFrame.new(0, 0.2, 3.2), colors[i], nil, true)
		column(parent, 1, 0.1, at * CFrame.new(0, 0.42, 3.2), DARKWOOD, Enum.Material.Ground)
	end
	oval(parent, Vector3.one * 1.3, cf * CFrame.new(4.8, 0.9, 3.8), RED, nil, true)
	oval(parent, Vector3.new(1.34, 0.4, 1.34), cf * CFrame.new(4.8, 0.9, 3.8), WHITE)
	for _, sx in { -1, 1 } do
		for i = 0, 4 do
			column(parent, 0.3, 1.2, cf * CFrame.new(sx * 6, 0.85, -4.6 + i * 1.6), WHITE, nil, true)
		end
		block(parent, Vector3.new(0.15, 0.2, 6.6), cf * CFrame.new(sx * 6, 1.1, -1.4), WHITE, nil, true)
	end
	if level >= 2 then
		column(parent, 0.5, 3.4, cf * CFrame.new(-4.8, 1.95, 3.8), CREAM, Enum.Material.Fabric, true)
		column(parent, 2.2, 0.35, cf * CFrame.new(-4.8, 3.8, 3.8), PINK, Enum.Material.Fabric, true)
		oval(parent, Vector3.one * 0.5, cf * CFrame.new(-3.9, 3, 3.8), YELLOW)
	end
	if level >= 3 then
		local rainbow = { RED, Color3.fromRGB(255, 145, 40), YELLOW, GREEN, AQUA, BLUE, PURPLE, PINK, RED }
		for i = 0, 8 do
			local angle = math.pi * i / 8
			block(parent, Vector3.new(0.66, 0.35, 1.8), cf * CFrame.new(-math.cos(angle) * 1.5, 0.25 + math.sin(angle) * 1.5, 3.9)
				* CFrame.Angles(0, 0, math.rad(90) - angle), rainbow[i + 1], Enum.Material.Fabric, true)
		end
	end
end

-- Estátua do sugador: pedestal com placa e um aspirador gigante, dourado no nível 3.
builders.Statue = function(parent, level, cf)
	local metal = if level >= 3 then YELLOW elseif level == 2 then WHITE else Color3.fromRGB(205, 140, 85)
	for i = 1, level do
		local size = 9 - i * 1.4
		block(parent, Vector3.new(size, 0.9, size), cf * CFrame.new(0, i * 0.9 - 0.45, 0), STONE, Enum.Material.Marble, true)
		block(parent, Vector3.new(size + 0.2, 0.2, size + 0.2), cf * CFrame.new(0, i * 0.9 - 0.1, 0), WHITE, Enum.Material.Marble)
	end
	block(parent, Vector3.new(2.6, 0.6, 0.15), cf * CFrame.new(0, 0.45, (9 - 1.4) / 2 + 0.05), YELLOW, Enum.Material.Metal)
	local base = cf * CFrame.new(0, level * 0.9, 0)
	-- rodinhas e corpo redondo
	for _, sx in { -1, 1 } do
		log(parent, 1.3, 0.55, base * CFrame.new(sx * 1.75, 0.65, -0.2), DARK, nil, true)
		log(parent, 0.55, 0.62, base * CFrame.new(sx * 1.78, 0.65, -0.2), metal, Enum.Material.Metal)
		oval(parent, Vector3.new(1.1, 0.6, 1.4), base * CFrame.new(sx * 0.8, 0.3, 0.9), DARK, nil, true)
	end
	local belly = base * CFrame.new(0, 2.6, 0)
	oval(parent, Vector3.new(3.6, 4.4, 3.4), belly, metal, Enum.Material.SmoothPlastic, true)
	column(parent, 3.55, 0.35, belly * CFrame.new(0, -0.75, 0), DARK, Enum.Material.Metal)
	-- rosto
	for _, sx in { -1, 1 } do
		local eye = belly * CFrame.new(sx * 0.7, 0.65, 1.55)
		oval(parent, Vector3.new(0.75, 0.95, 0.4), eye, Color3.fromRGB(25, 22, 35))
		oval(parent, Vector3.one * 0.3, eye * CFrame.new(-0.14, 0.2, 0.18), Color3.new(1, 1, 1), Enum.Material.Neon)
		oval(parent, Vector3.new(0.6, 0.32, 0.2), belly * CFrame.new(sx * 1.22, 0.05, 1.3) * CFrame.Angles(0, sx * 0.55, 0), PINK)
	end
	for i = -2, 2 do
		oval(parent, Vector3.new(0.3, 0.16, 0.16), belly * CFrame.new(i * 0.2, -0.12 + i * i * 0.05, 1.7 - i * i * 0.015) * CFrame.Angles(0, 0, i * 0.3), Color3.fromRGB(60, 25, 40))
	end
	-- mangueira sanfonada saindo do topo e descendo para o lado
	local points = {}
	for i = 0, 10 do
		local t = i / 10
		points[i] = base * CFrame.new(3.1 * t, 4.6 + math.sin(t * math.pi) * 2.1 - t * 1.4, 0.9 * t)
	end
	column(parent, 1.4, 0.5, base * CFrame.new(0, 4.75, 0), DARK, Enum.Material.Metal)
	for i = 0, 10 do
		oval(parent, Vector3.one * (if i % 2 == 0 then 1 else 0.82), points[i], if i % 2 == 0 then DARK else SLATE)
	end
	local nozzle = points[10] * CFrame.Angles(math.rad(25), 0, math.rad(-125))
	column(parent, 1.3, 0.7, nozzle * CFrame.new(0, 0.5, 0), metal, Enum.Material.Metal)
	column(parent, 2.1, 0.4, nozzle * CFrame.new(0, 1, 0), metal, Enum.Material.Metal)
	column(parent, 1.7, 0.1, nozzle * CFrame.new(0, 1.22, 0), Color3.fromRGB(25, 22, 35))
	-- bolinhas sendo puxadas em espiral
	for i, color in { RED, AQUA, GREEN, PINK, PURPLE, YELLOW } do
		local reach = 1.5 + i * 0.34
		oval(parent, Vector3.one * (0.35 + i * 0.08), nozzle * CFrame.new(math.sin(i * 1.4) * i * 0.17, reach, math.cos(i * 1.4) * i * 0.17), color)
	end
	if level >= 2 then
		peak(parent, 0.5, 1, 1, base * CFrame.new(-1.1, 4.4, 0) * CFrame.Angles(0, 0, 0.45), RED)
		oval(parent, Vector3.one * 0.45, base * CFrame.new(-1.52, 5.3, 0), YELLOW, Enum.Material.Neon)
	end
	if level >= 3 then
		for _, sx in { -1, 1 } do
			local post = cf * CFrame.new(sx * 4.6, 0, 3.8)
			column(parent, 0.4, 2, post * CFrame.new(0, 1, 0), DARK, Enum.Material.Metal, true)
			local lamp = oval(parent, Vector3.one * 0.9, post * CFrame.new(0, 2.4, 0), CREAM, Enum.Material.Neon, true)
			local light = Instance.new("PointLight")
			light.Color = CREAM
			light.Range = 12
			light.Parent = lamp
		end
	end
end

function BaseModels.build(parent: Instance, id: string, level: number, cf: CFrame)
	local builder = builders[id]
	if builder then
		builder(parent, level, cf)
	end
end

BaseModels.block = block
BaseModels.column = column
BaseModels.oval = oval

return BaseModels

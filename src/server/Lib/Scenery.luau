--!strict
-- Cenário de parque aquático, todo montado por código: céu e luz, calçadas, barracas de venda,
-- palmeiras, guarda-sóis, postes com bandeirinhas, cerca, morros, chafariz, toboágua e portais.
-- Só enfeite: nada aqui muda as regras do jogo.

local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Slide = require(ReplicatedStorage.Shared.Logic.Slide)

local Scenery = {}

local WHITE = Color3.fromRGB(245, 247, 250)
local RED = Color3.fromRGB(235, 70, 70)
local BLUE = Color3.fromRGB(45, 130, 230)
local AQUA = Color3.fromRGB(60, 200, 220)
local YELLOW = Color3.fromRGB(255, 205, 50)
local WOOD = Color3.fromRGB(165, 110, 65)
local LEAF = Color3.fromRGB(55, 150, 60)
local STONE = Color3.fromRGB(205, 200, 190)
local DARK = Color3.fromRGB(55, 60, 75)
local PARTY = { RED, YELLOW, AQUA, Color3.fromRGB(180, 90, 255), Color3.fromRGB(80, 210, 100) }

local Smooth = Enum.Material.SmoothPlastic
local UPRIGHT = CFrame.Angles(0, 0, math.rad(90)) -- o eixo do cilindro do Roblox é o X

-- Peça fixa. Enfeites não colidem, a menos que `solid` seja pedido.
local function block(parent: Instance, size: Vector3, cf: CFrame, color: Color3, material: Enum.Material?, solid: boolean?): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = solid == true
	p.CanTouch = false
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = material or Smooth
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.CastShadow = size.Magnitude > 1.2
	p.Parent = parent
	return p
end

-- Cilindro em pé.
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

local function surfaceText(part: BasePart, text: string, color: Color3)
	for _, face in { Enum.NormalId.Front, Enum.NormalId.Back } do
		local gui = Instance.new("SurfaceGui")
		gui.Face = face
		gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
		gui.PixelsPerStud = 30
		gui.Parent = part
		local label = Instance.new("TextLabel")
		label.Size = UDim2.fromScale(1, 1)
		label.BackgroundTransparency = 1
		label.Font = Enum.Font.FredokaOne
		label.TextScaled = true
		label.TextColor3 = color
		label.TextStrokeTransparency = 0.2
		label.Text = text
		label.Parent = gui
	end
end

function Scenery.lighting()
	-- sol mais baixo e menos luz ambiente: sombras compridas e com contraste
	Lighting.Brightness = 3
	Lighting.ClockTime = 15.4
	Lighting.GeographicLatitude = 30
	Lighting.GlobalShadows = true
	Lighting.ShadowSoftness = 0.15
	Lighting.Ambient = Color3.fromRGB(95, 100, 125) -- o fundo dos poços ainda precisa aparecer
	Lighting.OutdoorAmbient = Color3.fromRGB(115, 125, 155)
	Lighting.ColorShift_Top = Color3.fromRGB(255, 236, 200)
	Lighting.EnvironmentDiffuseScale = 0.6
	Lighting.EnvironmentSpecularScale = 0.8

	local sky = Instance.new("Sky")
	sky.SunAngularSize = 16
	sky.MoonAngularSize = 9
	sky.Parent = Lighting

	local atmosphere = Instance.new("Atmosphere")
	atmosphere.Density = 0.3
	atmosphere.Offset = 0.1
	atmosphere.Color = Color3.fromRGB(180, 210, 255)
	atmosphere.Decay = Color3.fromRGB(90, 125, 200)
	atmosphere.Glare = 0.25
	atmosphere.Haze = 0.8
	atmosphere.Parent = Lighting

	local color = Instance.new("ColorCorrectionEffect")
	color.Saturation = 0.2
	color.Contrast = 0.12
	color.TintColor = Color3.fromRGB(255, 250, 242)
	color.Parent = Lighting

	local bloom = Instance.new("BloomEffect")
	bloom.Intensity = 0.25
	bloom.Size = 18
	bloom.Threshold = 1.9 -- só o que é muito claro; mais que isso vira clarão
	bloom.Parent = Lighting

	local rays = Instance.new("SunRaysEffect")
	rays.Intensity = 0.07
	rays.Spread = 0.8
	rays.Parent = Lighting

	local clouds = Instance.new("Clouds")
	clouds.Cover = 0.6
	clouds.Density = 0.6
	clouds.Color = Color3.fromRGB(255, 250, 245)
	clouds.Parent = workspace.Terrain
end

local function palm(parent: Instance, x: number, z: number, rng: Random)
	local base = CFrame.new(x, 0, z) * CFrame.Angles(0, rng:NextNumber(0, 6.28), 0)
	local lean = rng:NextNumber(0.03, 0.07)
	local top = base
	for i = 1, 6 do
		local segment = top * CFrame.Angles(0, 0, lean)
		column(parent, 1.7 - i * 0.12, 2.5, segment * CFrame.new(0, 1.2, 0), if i % 2 == 0 then WOOD else WOOD:Lerp(DARK, 0.15),
			Enum.Material.Wood, true)
		top = segment * CFrame.new(0, 2.3, 0)
	end
	for i = 0, 6 do
		local out = top * CFrame.Angles(0, i * math.rad(360 / 7), 0)
		local inner = out * CFrame.Angles(0.15, 0, 0) * CFrame.new(0, 0.3, -2.2)
		oval(parent, Vector3.new(2, 0.35, 4.6), inner, LEAF, Enum.Material.Grass)
		oval(parent, Vector3.new(1.4, 0.3, 3.8), inner * CFrame.new(0, 0, -2.2) * CFrame.Angles(-0.55, 0, 0) * CFrame.new(0, 0, -1.4),
			LEAF:Lerp(YELLOW, 0.15), Enum.Material.Grass)
	end
	for i = 0, 2 do
		oval(parent, Vector3.one * 0.9, top * CFrame.Angles(0, i * 2.1, 0) * CFrame.new(0, -0.4, -0.7), WOOD:Lerp(DARK, 0.4))
	end
end

-- Espreguiçadeira de madeira com colchão listrado e travesseiro. `at` é o centro
-- do assento, com a cabeceira para +Z: gire para apontar para a piscina.
local function lounger(parent: Instance, at: CFrame, color: Color3)
	local back = at * CFrame.new(0, 1.2, 1.5) * CFrame.Angles(math.rad(-38), 0, 0)
	for _, sx in { -1, 1 } do
		block(parent, Vector3.new(0.3, 0.35, 5), at * CFrame.new(sx * 1.25, 0.85, 0), WOOD, Enum.Material.Wood, true)
		for _, sz in { -1.9, 1.7 } do
			block(parent, Vector3.new(0.35, 0.9, 0.35), at * CFrame.new(sx * 1.25, 0.45, sz), WOOD, Enum.Material.Wood, true)
		end
	end
	block(parent, Vector3.new(2.3, 0.35, 3.8), at * CFrame.new(0, 1.15, -0.5), color, Enum.Material.Fabric, true)
	block(parent, Vector3.new(2.3, 0.35, 2.4), back * CFrame.new(0, 0, 1.15), color, Enum.Material.Fabric, true)
	for _, sx in { -0.55, 0.55 } do
		block(parent, Vector3.new(0.4, 0.38, 3.82), at * CFrame.new(sx, 1.15, -0.5), WHITE, Enum.Material.Fabric)
		block(parent, Vector3.new(0.4, 0.38, 2.42), back * CFrame.new(sx, 0, 1.15), WHITE, Enum.Material.Fabric)
	end
	oval(parent, Vector3.new(1.7, 0.5, 0.9), back * CFrame.new(0, 0.35, 1.85), WHITE, Enum.Material.Fabric)
end

local function umbrella(parent: Instance, x: number, z: number, color: Color3)
	local at = CFrame.new(x, 0, z)
	column(parent, 2.2, 0.4, at * CFrame.new(0, 0.2, 0), STONE, Enum.Material.Concrete, true)
	column(parent, 0.35, 8, at * CFrame.new(0, 4, 0), WHITE, Enum.Material.Metal, true)
	-- gomos caindo para fora, com franja na ponta
	for i = 0, 9 do
		local slice = at * CFrame.new(0, 7.9, 0) * CFrame.Angles(0, i * math.rad(36), 0)
		local paint = if i % 2 == 0 then color else WHITE
		oval(parent, Vector3.new(2.6, 0.4, 4.8), slice * CFrame.new(0, -0.45, 2.05) * CFrame.Angles(math.rad(17), 0, 0), paint, Enum.Material.Fabric)
		oval(parent, Vector3.new(1.5, 0.7, 0.25), slice * CFrame.new(0, -1.35, 4.25), paint, Enum.Material.Fabric)
	end
	column(parent, 3.4, 0.35, at * CFrame.new(0, 7.8, 0), color, Enum.Material.Fabric, true)
	oval(parent, Vector3.one * 0.65, at * CFrame.new(0, 8.4, 0), YELLOW, Enum.Material.Metal)
	lounger(parent, at * CFrame.new(4, 0, 0), color)
end

local function bush(parent: Instance, x: number, z: number, rng: Random)
	for i = 1, 3 do
		local size = rng:NextNumber(2.2, 3.4)
		local at = CFrame.new(x + (i - 2) * 1.5, size * 0.32, z + rng:NextNumber(-0.6, 0.6))
		local color = LEAF:Lerp(DARK, rng:NextNumber(0, 0.2))
		oval(parent, Vector3.new(size, size * 0.85, size), at, color, Enum.Material.Grass, true)
		for _ = 1, 3 do
			local turn = CFrame.Angles(0, rng:NextNumber(0, 6.28), 0)
			oval(parent, Vector3.one * size * 0.5, at * turn * CFrame.new(0, size * 0.18, size * 0.32), color:Lerp(YELLOW, 0.12), Enum.Material.Grass)
		end
	end
	for _ = 1, 6 do
		local at = CFrame.new(x + rng:NextNumber(-2, 2), rng:NextNumber(1.5, 2.4), z + rng:NextNumber(-1.2, 1.2))
		local color = PARTY[rng:NextInteger(1, #PARTY)]
		for petal = 0, 3 do
			oval(parent, Vector3.new(0.35, 0.2, 0.35), at * CFrame.Angles(0, petal * math.rad(90), 0) * CFrame.new(0, 0, 0.24), color)
		end
		oval(parent, Vector3.one * 0.26, at * CFrame.new(0, 0.08, 0), YELLOW)
	end
end

local function tree(parent: Instance, x: number, z: number, rng: Random)
	local height = rng:NextNumber(7, 10)
	local base = CFrame.new(x, 0, z) * CFrame.Angles(0, rng:NextNumber(0, 6.28), 0)
	column(parent, 1.5, height, base * CFrame.new(0, height / 2, 0), WOOD, Enum.Material.Wood, true)
	for i = 0, 3 do
		local root = base * CFrame.Angles(0, i * math.rad(90), 0)
		block(parent, Vector3.new(0.7, 0.6, 1.6), root * CFrame.new(0, 0.25, 0.9) * CFrame.Angles(math.rad(18), 0, 0), WOOD, Enum.Material.Wood)
	end
	local green = LEAF:Lerp(DARK, rng:NextNumber(0, 0.15))
	oval(parent, Vector3.new(7.4, 5.6, 7.4), base * CFrame.new(0, height + 0.6, 0), green, Enum.Material.Grass, true)
	for i = 0, 4 do
		local turn = base * CFrame.Angles(0, i * math.rad(72), 0)
		local size = rng:NextNumber(3.6, 4.8)
		column(parent, 0.5, 3, turn * CFrame.new(0, height - 0.9, 1.1) * CFrame.Angles(math.rad(50), 0, 0), WOOD, Enum.Material.Wood)
		oval(parent, Vector3.new(size, size * 0.85, size), turn * CFrame.new(0, height + rng:NextNumber(0, 1.2), 2.9), green:Lerp(YELLOW, 0.08), Enum.Material.Grass)
	end
	oval(parent, Vector3.new(5, 4.2, 5), base * CFrame.new(0, height + 3.4, 0), green:Lerp(YELLOW, 0.2), Enum.Material.Grass)
end

local function lamp(parent: Instance, x: number, z: number)
	local at = CFrame.new(x, 0, z)
	column(parent, 1.8, 0.5, at * CFrame.new(0, 0.25, 0), DARK, Enum.Material.Metal, true)
	column(parent, 1.1, 0.7, at * CFrame.new(0, 0.8, 0), DARK, Enum.Material.Metal, true)
	column(parent, 0.5, 10, at * CFrame.new(0, 6, 0), DARK, Enum.Material.Metal, true)
	column(parent, 0.8, 0.25, at * CFrame.new(0, 3.4, 0), YELLOW, Enum.Material.Metal)
	column(parent, 1.4, 0.3, at * CFrame.new(0, 11, 0), DARK, Enum.Material.Metal)
	local glass = column(parent, 1.2, 1.3, at * CFrame.new(0, 11.8, 0), Color3.fromRGB(255, 236, 170), Enum.Material.Neon)
	glass.Transparency = 0.15
	column(parent, 1.9, 0.3, at * CFrame.new(0, 12.6, 0), DARK, Enum.Material.Metal)
	column(parent, 1.2, 0.3, at * CFrame.new(0, 12.9, 0), DARK, Enum.Material.Metal)
	oval(parent, Vector3.one * 0.45, at * CFrame.new(0, 13.25, 0), YELLOW, Enum.Material.Metal)
end

-- Banco de praça virado para o +Z de `at`.
local function bench(parent: Instance, at: CFrame)
	for i = 0, 2 do
		block(parent, Vector3.new(5, 0.2, 0.5), at * CFrame.new(0, 1.35, -0.55 + i * 0.55), WOOD, Enum.Material.Wood, true)
	end
	for i = 0, 1 do
		block(parent, Vector3.new(5, 0.45, 0.2), at * CFrame.new(0, 2 + i * 0.6, -0.95), WOOD, Enum.Material.Wood, true)
	end
	for _, side in { -1, 1 } do
		block(parent, Vector3.new(0.3, 1.3, 1.7), at * CFrame.new(side * 2.2, 0.65, 0), DARK, Enum.Material.Metal, true)
		block(parent, Vector3.new(0.3, 1.8, 0.2), at * CFrame.new(side * 2.2, 2.1, -1.05), DARK, Enum.Material.Metal, true)
	end
end

-- Vaso grande com flores.
local function planter(parent: Instance, x: number, z: number, rng: Random)
	local at = CFrame.new(x, 0, z)
	column(parent, 2.8, 1.8, at * CFrame.new(0, 0.9, 0), Color3.fromRGB(210, 115, 75), Enum.Material.Brick, true)
	column(parent, 3.3, 0.4, at * CFrame.new(0, 1.9, 0), STONE, Enum.Material.Marble, true)
	oval(parent, Vector3.new(2.8, 1.8, 2.8), at * CFrame.new(0, 2.6, 0), LEAF, Enum.Material.Grass, true)
	local color = PARTY[rng:NextInteger(1, #PARTY)]
	for i = 0, 6 do
		local turn = at * CFrame.Angles(0, i * math.rad(360 / 7), 0)
		oval(parent, Vector3.one * 0.6, turn * CFrame.new(0, 3.2, 0.85), color)
		oval(parent, Vector3.one * 0.25, turn * CFrame.new(0, 3.4, 1.05), YELLOW)
	end
	oval(parent, Vector3.one * 0.8, at * CFrame.new(0, 3.7, 0), WHITE)
end

-- Cordão de bandeirinhas com barriga no meio.
local function bunting(parent: Instance, from: Vector3, to: Vector3)
	local count = 14
	local previous = from
	for i = 1, count do
		local t = i / count
		local point = from:Lerp(to, t) - Vector3.new(0, math.sin(math.pi * t) * 1.8, 0)
		block(parent, Vector3.new(0.08, 0.08, (point - previous).Magnitude), CFrame.lookAt((point + previous) / 2, point), DARK)
		if i < count then
			block(parent, Vector3.new(0.9, 1.2, 0.08), CFrame.new(point - Vector3.new(0, 0.65, 0)), PARTY[(i - 1) % #PARTY + 1], Enum.Material.Fabric)
		end
		previous = point
	end
end

-- Barraca de venda sobre a área verde: toldo listrado, balcão ao lado e pilhas de moedas.
function Scenery.stall(parent: Instance, x: number, z: number, padSize: number)
	local half = padSize / 2 + 0.8
	for _, sx in { -1, 1 } do
		for _, sz in { -1, 1 } do
			column(parent, 0.6, 10, CFrame.new(x + sx * half, 5, z + sz * half), WHITE, Enum.Material.Metal, true)
		end
	end
	local stripes = 8
	local width = (half * 2 + 1.6) / stripes
	for i = 1, stripes do
		local sx = x - half - 0.8 + width * (i - 0.5)
		local color = if i % 2 == 0 then WHITE else RED
		block(parent, Vector3.new(width, 0.4, half * 2 + 1.6), CFrame.new(sx, 10.2, z), color, Enum.Material.Fabric)
		for _, sz in { -1, 1 } do
			block(parent, Vector3.new(width, 1, 0.2), CFrame.new(sx, 9.5, z + sz * (half + 0.8)), color, Enum.Material.Fabric)
			oval(parent, Vector3.new(width, 0.9, 0.22), CFrame.new(sx, 9, z + sz * (half + 0.8)), color, Enum.Material.Fabric)
		end
	end
	-- teto em dois degraus e um moedão em cima
	for i = 1, stripes - 2 do
		local sx = x - half - 0.8 + width * (i + 0.5)
		block(parent, Vector3.new(width, 0.5, half * 2 - 2), CFrame.new(sx, 10.65, z), if i % 2 == 0 then RED else WHITE, Enum.Material.Fabric)
	end
	column(parent, 0.7, 1.4, CFrame.new(x, 11.5, z), WHITE, Enum.Material.Metal)
	local coin = CFrame.new(x, 13.8, z)
	local function face(diameter: number, thickness: number, color: Color3)
		local disc = block(parent, Vector3.new(thickness, diameter, diameter), coin * CFrame.Angles(0, math.rad(90), 0), color, Enum.Material.Metal)
		disc.Shape = Enum.PartType.Cylinder
	end
	face(4, 0.7, YELLOW)
	face(3.1, 0.8, Color3.fromRGB(235, 165, 30))
	for _, turn in { -1, 1 } do
		block(parent, Vector3.new(0.4, 2, 0.95), coin, WHITE)
		oval(parent, Vector3.new(1.3, 0.5, 0.95), coin * CFrame.new(turn * 0.25, turn * 0.45, 0), WHITE)
	end
	local counter = CFrame.new(x - half - 2.4, 0, z)
	for i = -2, 2 do
		block(parent, Vector3.new(0.15, 2, padSize / 6), counter * CFrame.new(1.25, 1.4, i * padSize / 5.2), WOOD:Lerp(WHITE, 0.3), Enum.Material.Wood)
	end
	for _, sz in { -1, 1 } do
		local bag = counter * CFrame.new(2.2, 0, sz * (padSize / 2 + 0.2))
		oval(parent, Vector3.new(1.9, 2, 1.9), bag * CFrame.new(0, 1, 0), Color3.fromRGB(190, 150, 100), Enum.Material.Fabric, true)
		column(parent, 0.8, 0.35, bag * CFrame.new(0, 2.05, 0), RED, Enum.Material.Fabric)
		oval(parent, Vector3.new(1.1, 0.7, 1.1), bag * CFrame.new(0, 2.45, 0), Color3.fromRGB(190, 150, 100), Enum.Material.Fabric)
		oval(parent, Vector3.new(0.2, 0.8, 0.8), bag * CFrame.new(0.95, 1.1, 0), YELLOW, Enum.Material.Metal)
	end
	block(parent, Vector3.new(2.4, 2.8, padSize), counter * CFrame.new(0, 1.4, 0), WOOD, Enum.Material.WoodPlanks, true)
	block(parent, Vector3.new(3, 0.3, padSize + 0.6), counter * CFrame.new(0, 2.95, 0), WHITE, Enum.Material.Marble, true)
	for i, pile in { 5, 3, 7 } do
		for level = 1, pile do
			column(parent, 1.1, 0.2, counter * CFrame.new(0, 3.1 + level * 0.22, (i - 2) * 2.4), YELLOW, Enum.Material.Metal, true)
		end
	end
end

-- Cor de bolinha do tema: roda pelas cores do tema atual. Sem água em lugar nenhum:
-- mini-piscina e spa são poços de bolinhas, não de água (ver D-065).
local DEFAULT_BALLS: { { number } } = { { 255, 75, 75 }, { 255, 200, 40 }, { 70, 200, 90 }, { 60, 150, 255 }, { 180, 90, 255 } }
local function ballColor(colors: { { number } }?, i: number): Color3
	local list = colors or DEFAULT_BALLS
	local c = list[(i - 1) % #list + 1]
	return Color3.fromRGB(c[1], c[2], c[3])
end

-- Tocha tiki: poste fino de bambu com chama e luz. Sem colisão: fica na quina do deck.
local function torch(parent: Instance, x: number, z: number)
	local at = CFrame.new(x, 0, z)
	column(parent, 0.35, 5, at * CFrame.new(0, 2.5, 0), Color3.fromRGB(150, 105, 55), Enum.Material.Wood, true)
	oval(parent, Vector3.new(0.9, 1.1, 0.9), at * CFrame.new(0, 5.3, 0), Color3.fromRGB(255, 140, 40), Enum.Material.Neon)
	local flame = oval(parent, Vector3.one * 0.55, at * CFrame.new(0, 5.9, 0), Color3.fromRGB(255, 220, 90), Enum.Material.Neon)
	local light = Instance.new("PointLight")
	light.Color = Color3.fromRGB(255, 180, 80)
	light.Brightness = 1
	light.Range = 12
	light.Parent = flame
end

-- Fogueira: anel de pedras com fogo no meio e 3 bancos em volta, virados para o fogo.
local function firePit(parent: Instance, x: number, z: number)
	local at = CFrame.new(x, 0, z)
	for i = 0, 7 do
		local turn = at * CFrame.Angles(0, i * math.rad(45), 0)
		oval(parent, Vector3.new(1.6, 1, 1.6), turn * CFrame.new(0, 0.5, 2.6), STONE, Enum.Material.Slate)
	end
	oval(parent, Vector3.new(2.6, 1.2, 2.6), at * CFrame.new(0, 0.7, 0), Color3.fromRGB(255, 140, 40), Enum.Material.Neon)
	local flame = oval(parent, Vector3.one * 1.4, at * CFrame.new(0, 1.5, 0), Color3.fromRGB(255, 210, 80), Enum.Material.Neon)
	local light = Instance.new("PointLight")
	light.Color = Color3.fromRGB(255, 170, 70)
	light.Brightness = 1.2
	light.Range = 16
	light.Parent = flame
	for i = 0, 2 do
		local angle = i * math.rad(120) + math.rad(60)
		bench(parent, at * CFrame.Angles(0, angle, 0) * CFrame.new(0, 0, -5.5))
	end
end

-- Mini-piscina de bolinhas com pedras (v0.21.0): poço decorativo redondo, borda de
-- pedras cinzas e bolinhas da cor do tema, estáticas. NADA de água: não entra na
-- economia, não é coletável e não conta no HUD — as bolinhas são Parts do cenário,
-- não itens da grade (ver D-065).
local function miniPool(parent: Instance, x: number, z: number, colors: { { number } }?)
	local at = CFrame.new(x, 0, z)
	-- bacia rasa de pedra e o fundo (pedra, não água)
	column(parent, 11, 0.6, at * CFrame.new(0, 0.3, 0), STONE, Enum.Material.Concrete, true)
	column(parent, 9.6, 0.4, at * CFrame.new(0, 0.7, 0), STONE, Enum.Material.Concrete)
	-- borda de pedras: esferas achatadas em círculo
	for i = 0, 11 do
		local turn = at * CFrame.Angles(0, i * math.rad(30), 0)
		oval(parent, Vector3.new(2, 1.4, 2), turn * CFrame.new(0, 0.9, 5.2), Color3.fromRGB(150, 145, 135), Enum.Material.Slate, true)
	end
	-- bolinhas do tema, paradas: anel de fora, anel de dentro e uma no meio
	local n = 0
	for ring = 0, 1 do
		local count = if ring == 0 then 8 else 5
		for i = 1, count do
			n += 1
			local turn = at * CFrame.Angles(0, (i - 1) * math.rad(360 / count) + ring * 0.4, 0)
			local r = if ring == 0 then 3.4 else 1.6
			oval(parent, Vector3.one * 1.7, turn * CFrame.new(0, 1.3 + ring * 1.1, r), ballColor(colors, n))
		end
	end
	n += 1
	oval(parent, Vector3.one * 1.7, at * CFrame.new(0, 2.5, 0), ballColor(colors, n))
	-- plantinhas na borda
	for _, side in { -1, 1 } do
		oval(parent, Vector3.new(1.6, 1.1, 1.6), at * CFrame.new(side * 5.6, 1.4, -2), LEAF, Enum.Material.Grass)
	end
end

-- Spa de bolinhas (v0.21.0): poço redondo elevado grudado na borda de trás da
-- piscina, cheio de bolinhas do tema, com uma calha curta de bolinhas descendo
-- para a piscina principal. Efeito estático de propósito: sem animação, sem água
-- e sem mexer na economia — as bolinhas são Parts do cenário (ver D-065).
local function spa(parent: Instance, x: number, z: number, front: number, colors: { { number } }?)
	local at = CFrame.new(x, 0, z)
	-- parede redonda do poço, 2 studs acima do chão
	column(parent, 9, 2.4, at * CFrame.new(0, 1.2, 0), Color3.fromRGB(240, 242, 246), Enum.Material.Marble, true)
	column(parent, 7.6, 0.4, at * CFrame.new(0, 2.2, 0), STONE, Enum.Material.Concrete)
	-- borda: esferas achatadas em círculo no topo
	for i = 0, 9 do
		local turn = at * CFrame.Angles(0, i * math.rad(36), 0)
		oval(parent, Vector3.new(1.6, 1, 1.6), turn * CFrame.new(0, 2.6, 4.2), WHITE, Enum.Material.Marble, true)
	end
	-- bolinhas do tema dentro do poço
	local n = 0
	for i = 1, 7 do
		n += 1
		local turn = at * CFrame.Angles(0, (i - 1) * math.rad(360 / 7), 0)
		oval(parent, Vector3.one * 1.7, turn * CFrame.new(0, 2.9, 2.2), ballColor(colors, n))
	end
	n += 1
	oval(parent, Vector3.one * 1.7, at * CFrame.new(0, 3.2, 0), ballColor(colors, n))
	-- calha de bolinhas descendo da borda para a piscina: 4 bolinhas, da altura do
	-- spa até dentro do poço. A frente é +front (para a piscina).
	for i = 1, 4 do
		n += 1
		local t = (i - 1) / 3
		oval(parent, Vector3.one * 1.5,
			at * CFrame.new(0, 2.6 - t * 3.2, front * (4.6 + t * 2.2)), ballColor(colors, n))
	end
end

-- Calçada de madeira em volta de uma piscina e o caminho até a barraca.
-- `wide` (deck ampliado, v0.21.0): deck mais largo, caminho de entrada mais largo
-- e um canto de descanso com 2 bancos na faixa de trás, virados para a piscina.
function Scenery.deck(parent: Instance, x: number, z: number, front: number, half: number, entrance: number, sellZ: number, wide: boolean?)
	local width = if wide then 9 else 5
	local color = Color3.fromRGB(205, 155, 100)
	local outer = half + 1
	for _, side in { -1, 1 } do
		block(parent, Vector3.new(width, 0.2, outer * 2 + width * 2), CFrame.new(x + side * (outer + width / 2), 0.1, z),
			color, Enum.Material.WoodPlanks, true)
		block(parent, Vector3.new(outer * 2, 0.2, width), CFrame.new(x, 0.1, z + side * (outer + width / 2)),
			color, Enum.Material.WoodPlanks, true)
	end
	local start = z + front * (outer + width)
	local finish = sellZ + front * 9
	if (finish - start) * front > 0 then
		local pathWidth = if wide then entrance + 6 else entrance
		block(parent, Vector3.new(pathWidth, 0.2, math.abs(finish - start)), CFrame.new(x, 0.1, (start + finish) / 2),
			color, Enum.Material.WoodPlanks, true)
	end
	if wide then
		local backZ = z - front * (outer + width / 2)
		local turn = if front == 1 then 0 else math.pi
		for _, side in { -1, 1 } do
			bench(parent, CFrame.new(x + side * 8, 0, backZ) * CFrame.Angles(0, turn, 0))
		end
	end
end

-- Enfeites do terreno de um jogador, fora da piscina e do caminho.
function Scenery.plot(parent: Instance, index: number, x: number, z: number, front: number, half: number)
	local rng = Random.new(index * 97)
	palm(parent, x - half - 11, z - front * 8, rng)
	palm(parent, x - half - 11, z + front * 6, rng)
	umbrella(parent, x + half + 11, z - front * 3, PARTY[(index - 1) % #PARTY + 1])
	-- boia
	local ring = CFrame.new(x + half + 11, 0.6, z + front * 10)
	local color = PARTY[index % #PARTY + 1]
	for i = 0, 11 do
		local at = ring * CFrame.Angles(0, i * math.rad(30), 0) * CFrame.new(0, 0, 2)
		oval(parent, Vector3.new(1.5, 1.1, 1.1), at, if i % 2 == 0 then color else WHITE, nil, true)
	end
end

-- Enfeites compráveis do lote (v0.21.0, ver D-065): o deck (ampliado ou não) e cada
-- item comprado, nas âncoras de Layout.decorSpots. `owned` é o mapa
-- state.decorations; `themeColors` são as cores RGB do tema atual, para as
-- bolinhas da mini-piscina e do spa. `index` escolhe a cor do tecido (a mesma do
-- guarda-sol do lote). Reconstruído a cada compra e a cada troca de fase (o tema
-- muda e as bolinhas decorativas mudam junto).
function Scenery.decor(parent: Instance, plot: any, half: number, entrance: number, spots: { [string]: any }, owned: { [string]: boolean }, themeColors: { { number } }?, index: number)
	Scenery.deck(parent, plot.x, plot.z, plot.front, half, entrance, plot.sellZ, owned.Deck == true)
	if owned.Torch then
		for _, spot in spots.torches do
			torch(parent, spot.x, spot.z)
		end
	end
	if owned.Lounger then
		local color = PARTY[(index - 1) % #PARTY + 1]
		for _, spot in spots.loungers do
			-- cabeceira para fora (+X), pés para a piscina
			lounger(parent, CFrame.new(spot.x, 0, spot.z) * CFrame.Angles(0, math.pi / 2, 0), color)
		end
	end
	if owned.FirePit then
		firePit(parent, spots.firePit.x, spots.firePit.z)
	end
	if owned.MiniPool then
		miniPool(parent, spots.miniPool.x, spots.miniPool.z, themeColors)
	end
	if owned.Spa then
		spa(parent, spots.spa.x, spots.spa.z, plot.front, themeColors)
	end
end

local function fountain(parent: Instance, x: number, z: number)
	local at = CFrame.new(x, 0, z)
	column(parent, 11.4, 0.5, at * CFrame.new(0, 0.25, 0), STONE, Enum.Material.Marble, true)
	for i = 0, 17 do
		local side = at * CFrame.Angles(0, i * math.rad(20), 0) * CFrame.new(0, 0, 5.4)
		block(parent, Vector3.new(1.95, 1.3, 0.7), side * CFrame.new(0, 1, 0), STONE, Enum.Material.Marble, true)
		block(parent, Vector3.new(2.1, 0.3, 1), side * CFrame.new(0, 1.75, 0), WHITE, Enum.Material.Marble, true)
		oval(parent, Vector3.new(0.7, 0.7, 0.25), side * CFrame.new(0, 1, 0.4), if i % 2 == 0 then AQUA else WHITE)
	end
	column(parent, 10.4, 0.25, at * CFrame.new(0, 1.5, 0), AQUA, Enum.Material.Glass)
	column(parent, 2.6, 0.8, at * CFrame.new(0, 1.8, 0), WHITE, Enum.Material.Marble, true)
	column(parent, 1.7, 3.4, at * CFrame.new(0, 3.4, 0), STONE, Enum.Material.Marble, true)
	column(parent, 3, 0.5, at * CFrame.new(0, 4.6, 0), WHITE, Enum.Material.Marble, true)
	column(parent, 5.4, 0.6, at * CFrame.new(0, 5.1, 0), STONE, Enum.Material.Marble, true)
	column(parent, 4.8, 0.2, at * CFrame.new(0, 5.45, 0), AQUA, Enum.Material.Glass)
	-- patão de borracha no topo, jorrando água
	local duck = at * CFrame.new(0, 6.5, 0)
	oval(parent, Vector3.new(2.8, 2.1, 3.1), duck, YELLOW, nil, true)
	oval(parent, Vector3.one * 2, duck * CFrame.new(0, 1.5, 0.7), YELLOW, nil, true)
	oval(parent, Vector3.new(1, 0.45, 0.9), duck * CFrame.new(0, 1.3, 1.75), Color3.fromRGB(255, 135, 35))
	oval(parent, Vector3.new(0.9, 0.9, 1), duck * CFrame.new(0, 0.55, -1.5) * CFrame.Angles(math.rad(35), 0, 0), YELLOW)
	for _, sx in { -1, 1 } do
		oval(parent, Vector3.new(0.5, 1.2, 1.9), duck * CFrame.new(sx * 1.35, 0.1, -0.2), YELLOW)
		oval(parent, Vector3.new(0.34, 0.45, 0.25), duck * CFrame.new(sx * 0.45, 1.8, 1.6), DARK)
		oval(parent, Vector3.one * 0.14, duck * CFrame.new(sx * 0.4, 1.92, 1.72), WHITE, Enum.Material.Neon)
	end
	-- jatos em arco da taça até a bacia
	for i = 0, 5 do
		local face = at * CFrame.Angles(0, i * math.rad(60), 0)
		local previous = face * CFrame.new(0, 5.5, 2.5)
		for step = 1, 6 do
			local t = step / 6
			local point = face * CFrame.new(0, 5.5 + 1.2 * t - 5 * t * t, 2.5 + 2 * t)
			local stream = block(parent, Vector3.new(0.22, 0.22, (point.Position - previous.Position).Magnitude + 0.06),
				CFrame.lookAt(previous.Position:Lerp(point.Position, 0.5), point.Position), Color3.fromRGB(200, 240, 255), Enum.Material.Glass)
			stream.Transparency = 0.3
			previous = point
		end
	end
	local top = oval(parent, Vector3.one * 0.5, duck * CFrame.new(0, 2.6, 0.7), AQUA, Enum.Material.Glass)
	local water = Instance.new("ParticleEmitter")
	water.Color = ColorSequence.new(Color3.fromRGB(190, 235, 255))
	water.Size = NumberSequence.new(0.5, 0.2)
	water.Transparency = NumberSequence.new(0.2, 0.9)
	water.Lifetime = NumberRange.new(0.8, 1.1)
	water.Rate = 55
	water.Speed = NumberRange.new(11, 14)
	water.SpreadAngle = Vector2.new(20, 20)
	water.Acceleration = Vector3.new(0, -28, 0)
	water.Parent = top
end

-- Toboágua de verdade: escada até a cabana, calha sólida em espiral com água e uma bacia no fim.
local function slide(parent: Instance, spec: Slide.Spec)
	local x, z = spec.X, spec.Z
	local height = 34
	for _, sx in { -1, 1 } do
		for _, sz in { -1, 1 } do
			column(parent, 1.2, height, CFrame.new(x + sx * 5, height / 2, z + sz * 5), WHITE, Enum.Material.Metal, true)
		end
	end
	block(parent, Vector3.new(13, 1, 13), CFrame.new(x, height - 0.2, z), WOOD, Enum.Material.WoodPlanks, true)
	-- passarela da cabana até a entrada da calha
	block(parent, Vector3.new(spec.Radius - 8.5, 0.4, 5), CFrame.new(x + (spec.Radius + 4.5) / 2 - 0.2, spec.Height - 0.2, z + 1),
		WOOD, Enum.Material.WoodPlanks, true)

	local ladder = Instance.new("TrussPart")
	ladder.Anchored = true
	ladder.Size = Vector3.new(2, height + 2, 2)
	ladder.Position = Vector3.new(x - 7.5, (height + 2) / 2, z)
	ladder.Color = YELLOW
	ladder.Parent = parent

	for _, side in { -1, 1 } do
		block(parent, Vector3.new(14, 0.8, 9), CFrame.new(x, height + 9, z + side * 3.4) * CFrame.Angles(side * math.rad(35), 0, 0), RED, nil, true)
		column(parent, 0.6, 8, CFrame.new(x + side * 5, height + 4, z - 5), WHITE, nil, true)
		column(parent, 0.6, 8, CFrame.new(x + side * 5, height + 4, z + 5), WHITE, nil, true)
	end

	local steps = 56
	local function point(i: number): Vector3
		local px, py, pz = Slide.point(spec, i / steps)
		return Vector3.new(px, py, pz)
	end
	for i = 1, steps do
		local a, b = point(i - 1), point(i)
		local frame = CFrame.lookAt((a + b) / 2, b)
		local length = (b - a).Magnitude + 0.4
		local color = if i % 2 == 0 then BLUE else AQUA
		block(parent, Vector3.new(5.4, 0.4, length), frame * CFrame.new(0, -0.2, 0), color, Smooth, true)
		local water = block(parent, Vector3.new(4.4, 0.1, length), frame * CFrame.new(0, 0.06, 0), Color3.fromRGB(170, 230, 255), Enum.Material.Glass)
		water.Transparency = 0.45
		for _, side in { -1, 1 } do
			local entrance = i <= 4 and side == 1 -- o lado da passarela fica aberto na entrada
			if not entrance then
				block(parent, Vector3.new(0.4, 1.6, length), frame * CFrame.new(side * 2.7, 0.6, 0), color, Smooth, true)
			end
		end
	end

	local finish = point(steps)
	local ahead = (finish - point(steps - 1)) * Vector3.new(1, 0, 1)
	local splash = finish + ahead.Unit * 7
	column(parent, 15, 1.2, CFrame.new(splash.X, 0.6, splash.Z), BLUE, Smooth, true)
	local pond = column(parent, 13.5, 0.2, CFrame.new(splash.X, 1.3, splash.Z), AQUA, Enum.Material.Glass)
	pond.Transparency = 0.2

	local sign = block(parent, Vector3.new(10, 3, 0.6), CFrame.new(x - 18, 7, z - 9) * CFrame.Angles(0, math.rad(90), 0), DARK, nil, true)
	column(parent, 0.6, 5.5, CFrame.new(x - 18, 2.75, z - 9), DARK, Smooth, true)
	surfaceText(sign, "TOBOÁGUA ▲ escada", YELLOW)
end

local function gate(parent: Instance, x: number)
	for _, side in { -1, 1 } do
		column(parent, 2.4, 20, CFrame.new(x, 10, side * 14), BLUE, Smooth, true)
		oval(parent, Vector3.one * 3.4, CFrame.new(x, 21, side * 14), YELLOW)
	end
	local board = block(parent, Vector3.new(30, 6, 1), CFrame.new(x, 18, 0) * CFrame.Angles(0, math.rad(90), 0), DARK)
	surfaceText(board, "POOL CLEANING TYCOON", YELLOW)
	for i = 0, 12 do
		oval(parent, Vector3.one * 2.2, CFrame.new(x, 22 + math.sin(i / 12 * math.pi) * 2.5, -12 + i * 2), PARTY[i % #PARTY + 1])
	end
end

-- Balão de ar quente parado no céu.
local function balloon(parent: Instance, position: Vector3, color: Color3)
	local at = CFrame.new(position)
	oval(parent, Vector3.new(26, 30, 26), at, color, Enum.Material.Fabric)
	for i = 0, 2 do
		oval(parent, Vector3.new(7, 30.4, 26.4), at * CFrame.Angles(0, i * math.rad(60), 0), WHITE, Enum.Material.Fabric)
	end
	oval(parent, Vector3.new(12, 8, 12), at * CFrame.new(0, -14, 0), color, Enum.Material.Fabric)
	block(parent, Vector3.new(6, 4, 6), at * CFrame.new(0, -24, 0), WOOD, Enum.Material.WoodPlanks)
	for _, sx in { -1, 1 } do
		for _, sz in { -1, 1 } do
			block(parent, Vector3.new(0.25, 8, 0.25), at * CFrame.new(sx * 2.8, -18.5, sz * 2.8), DARK)
		end
	end
end

-- Praça dos placares ("Hall da Fama") na ponta oeste, no fim da rua, virada para o leste.
local function hall(parent: Instance, hallX: number)
	local near = hallX + 16
	local function at(x: number, y: number, z: number): CFrame
		return CFrame.new(x, y, z)
	end
	block(parent, Vector3.new(34, 0.4, 82), at(hallX + 2, 0.2, 0), Color3.fromRGB(225, 222, 214), Enum.Material.Marble, true)
	block(parent, Vector3.new(36, 0.3, 84), at(hallX + 2, 0.15, 0), BLUE, Smooth, true)
	block(parent, Vector3.new(30, 0.1, 10), at(hallX + 4, 0.45, 0), RED, Enum.Material.Fabric)
	block(parent, Vector3.new(math.max(1, -150 - near), 0.2, 12), at((near - 150) / 2, 0.12, 0), STONE, Enum.Material.Cobblestone, true)

	for _, side in { -1, 1 } do
		column(parent, 1.8, 14, at(near, 7, side * 9), Color3.fromRGB(240, 242, 246), Enum.Material.Marble, true)
		oval(parent, Vector3.one * 2.4, at(near, 14.8, side * 9), YELLOW, Enum.Material.Metal)
		lamp(parent, near - 2, side * 37)
		bush(parent, hallX - 9, side * 33, Random.new(side + 11))
		-- troféus
		local base = at(hallX + 5, 0.4, side * 37)
		column(parent, 4, 3, base * CFrame.new(0, 1.5, 0), Color3.fromRGB(240, 242, 246), Enum.Material.Marble, true)
		column(parent, 1.8, 0.5, base * CFrame.new(0, 3.25, 0), YELLOW, Enum.Material.Metal, true)
		column(parent, 0.6, 1.6, base * CFrame.new(0, 4.3, 0), YELLOW, Enum.Material.Metal, true)
		oval(parent, Vector3.new(3, 3.4, 3), base * CFrame.new(0, 6.4, 0), YELLOW, Enum.Material.Metal, true)
		for _, handle in { -1, 1 } do
			oval(parent, Vector3.new(1, 2, 0.5), base * CFrame.new(0, 6.6, handle * 1.7), YELLOW, Enum.Material.Metal)
		end
	end
	local title = block(parent, Vector3.new(19.8, 3.4, 0.8), at(near, 14.6, 0) * CFrame.Angles(0, math.rad(90), 0), DARK)
	surfaceText(title, "HALL DA FAMA", YELLOW)
end

-- Praça central (v0.17.0): piso redondo de pedra ao redor do chafariz, com postes e
-- bancos virados para ele. É aqui que o jogador nasce e escolhe a piscina. Custo:
-- ~90 parts fixas (piso, 4 postes, 4 bancos), sem luzes nem scripts — o mapa maior
-- não pesa no FPS por aqui; os caminhos abaixo são só 8 parts.
function Scenery.plaza(parent: Instance, radius: number)
	local at = CFrame.new(0, 0, 0)
	column(parent, radius * 2 + 1.6, 0.32, at * CFrame.new(0, 0.16, 0), BLUE, Enum.Material.Marble, true)
	column(parent, radius * 2, 0.3, at * CFrame.new(0, 0.15, 0), Color3.fromRGB(225, 222, 214), Enum.Material.Marble, true)
	for i = 0, 3 do
		local angle = i * math.pi / 2
		local lx, lz = math.cos(angle) * (radius - 8), math.sin(angle) * (radius - 8)
		lamp(parent, lx, lz)
		local bx, bz = math.cos(angle + math.pi / 4) * (radius - 10), math.sin(angle + math.pi / 4) * (radius - 10)
		bench(parent, CFrame.new(bx, 0.2, bz) * CFrame.Angles(0, math.atan2(-bx, -bz), 0))
	end
end

-- Caminhos de pedra da rua até a área de venda de cada lote: o jogador vê para onde ir
-- a partir da praça. Uma peça por caminho (8 no total); o deck do lote já liga a venda
-- à piscina. O caminho fica 0,05 mais baixo que o deck para não piscar onde se cruzam.
function Scenery.paths(parent: Instance, plots: { any })
	local streetEdge = 12
	for _, plot in plots do
		local from = plot.front * streetEdge
		local to = plot.sellZ
		local length = math.abs(to - from)
		if length > 1 then
			block(parent, Vector3.new(8, 0.2, length), CFrame.new(plot.x, 0.05, (from + to) / 2),
				STONE, Enum.Material.Cobblestone, true)
		end
	end
end

-- Praça central, cerca, morros e árvores em volta do parque.
-- `plots` são os lotes ({ x, z, front, sellX, sellZ, rx, rz } — rx/rz é o retângulo
-- reservado do lote, para nenhuma árvore nascer em cima de piscina, deck ou jardim).
function Scenery.park(parent: Instance, playX: number, playZ: number, slideSpec: Slide.Spec, hallX: number, plots: { any })
	local rng = Random.new(2026)
	local edgeX, edgeZ = playX - 4, playZ - 4

	-- rua central: vai de cerca a cerca (antes tinha 300 studs e parava no meio do mapa)
	block(parent, Vector3.new(edgeX * 2, 0.2, 24), CFrame.new(0, 0.1, 0), STONE, Enum.Material.Cobblestone, true)
	for _, side in { -1, 1 } do
		block(parent, Vector3.new(edgeX * 2, 0.3, 1), CFrame.new(0, 0.15, side * 12.5), BLUE, Smooth, true)
	end
	local posts = {}
	for _, f in { -0.78, -0.49, -0.21, 0.21, 0.49, 0.78 } do
		table.insert(posts, math.floor(f * playX))
	end
	for _, x in posts do
		lamp(parent, x, -11)
		lamp(parent, x, 11)
		bunting(parent, Vector3.new(x, 11, -11), Vector3.new(x, 11, 11))
	end
	for i = 1, #posts - 1 do
		if posts[i + 1] - posts[i] < 50 then
			for _, z in { -11, 11 } do
				bunting(parent, Vector3.new(posts[i], 11, z), Vector3.new(posts[i + 1], 11, z))
			end
		end
	end

	-- bancos e vasos ao longo da rua, fora dos caminhos dos lotes (que passam em
	-- x = ±80 e ±240): bancos em ±120/±168, vasos em ±36/±132/±264
	for _, x in { -168, -120, 120, 168 } do
		for _, side in { -1, 1 } do
			bench(parent, CFrame.new(x, 0.2, side * 10.4) * CFrame.Angles(0, if side == 1 then math.pi else 0, 0))
		end
	end
	for _, x in { -264, -132, -36, 36, 132, 264 } do
		for _, side in { -1, 1 } do
			planter(parent, x, side * 10.4, rng)
		end
	end

	for i, position in {
		Vector3.new(-230, 130, -190),
		Vector3.new(120, 165, -260),
		Vector3.new(270, 120, 90),
		Vector3.new(-90, 150, 250),
		Vector3.new(-290, 175, 60),
	} do
		balloon(parent, position, PARTY[(i - 1) % #PARTY + 1])
	end

	hall(parent, hallX)
	gate(parent, -(edgeX - 6))
	gate(parent, edgeX - 6)
	Scenery.plaza(parent, 48)
	Scenery.paths(parent, plots)
	fountain(parent, 0, 0)
	slide(parent, slideSpec)

	-- cerca
	local function fence(from: Vector3, to: Vector3)
		local length = (to - from).Magnitude
		local count = math.floor(length / 8)
		for i = 0, count do
			column(parent, 0.7, 4.5, CFrame.new(from:Lerp(to, i / count) + Vector3.new(0, 2.25, 0)), WHITE, Smooth, true)
		end
		for _, y in { 1.8, 3.4 } do
			local lift = Vector3.new(0, y, 0)
			block(parent, Vector3.new(0.35, 0.6, length), CFrame.lookAt((from + to) / 2 + lift, to + lift), WHITE, Smooth, true)
		end
	end
	local corners = {
		Vector3.new(-edgeX, 0, -edgeZ),
		Vector3.new(edgeX, 0, -edgeZ),
		Vector3.new(edgeX, 0, edgeZ),
		Vector3.new(-edgeX, 0, edgeZ),
	}
	for i, corner in corners do
		local to = corners[i % 4 + 1]
		fence(corner, to)
		-- a cerca é baixa: uma parede invisível impede pular para fora do mapa
		local lift = Vector3.new(0, 40, 0)
		local wall = block(parent, Vector3.new(1, 80, (to - corner).Magnitude), CFrame.lookAt((corner + to) / 2 + lift, to + lift), WHITE, Smooth, true)
		wall.Name = "Barrier"
		wall.Transparency = 1
		wall.CastShadow = false
		wall.CanQuery = false
	end

	-- árvores perto da cerca e morros logo depois dela; nenhuma nasce dentro do
	-- retângulo reservado de um lote (piscina, deck, jardim), mesmo que o espaçamento mude
	for x = -edgeX + 14, edgeX - 14, 26 do
		for _, side in { -1, 1 } do
			local tx, tz = x + rng:NextNumber(-6, 6), side * (edgeZ - rng:NextNumber(4, 14))
			local inside = false
			for _, plot in plots do
				if math.abs(tx - plot.x) <= plot.rx and math.abs(tz - plot.z) <= plot.rz then
					inside = true
					break
				end
			end
			if not inside then
				tree(parent, tx, tz, rng)
			end
		end
	end
	for i = 0, 27 do
		local angle = i / 28 * math.pi * 2
		local width = rng:NextNumber(110, 190)
		local height = rng:NextNumber(45, 100)
		local at = CFrame.new(math.cos(angle) * (playX + 115), -6, math.sin(angle) * (playZ + 115))
		oval(parent, Vector3.new(width, height, width), at, LEAF:Lerp(Color3.fromRGB(90, 140, 170), rng:NextNumber(0.1, 0.45)), Enum.Material.Grass)
	end
end

return Scenery

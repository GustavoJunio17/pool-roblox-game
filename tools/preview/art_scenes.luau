-- Poses e objetos usados nas artes de publicação (ícone, miniaturas, passes e produtos).
local WHITE = Color3.new(1, 1, 1)
local INK = Color3.fromRGB(25, 22, 35)
local GOLD = Color3.fromRGB(255, 200, 45)
local DARKGOLD = Color3.fromRGB(230, 155, 25)
local RED = Color3.fromRGB(235, 65, 65)
local BLUE = Color3.fromRGB(50, 140, 240)
local GREEN = Color3.fromRGB(80, 205, 95)
local PURPLE = Color3.fromRGB(170, 95, 245)
local AQUA = Color3.fromRGB(70, 215, 235)
local PINK = Color3.fromRGB(255, 120, 185)
local WOOD = Color3.fromRGB(165, 105, 60)
local SKIN = Color3.fromRGB(255, 204, 153)
local BALLS = { RED, GOLD, GREEN, BLUE, PURPLE, PINK }

local function ball(m, at, d, color)
	Shapes.ball(m, d, CFrame.new(at), color)
	Shapes.ball(m, d * 0.2, CFrame.new(at + Vector3.new(-0.2, 0.34, -0.28) * d), color:Lerp(WHITE, 0.8))
end

-- Boneco estilo avatar com o sugador, de frente para a câmera (-Z).
local function hero(m, at)
	local cf = CFrame.new(at)
	for _, sx in { -1, 1 } do
		Shapes.block(m, Vector3.new(0.95, 2, 1), cf * CFrame.new(sx * 0.52, 1, 0), Color3.fromRGB(45, 70, 140))
	end
	Shapes.block(m, Vector3.new(2, 2.1, 1.1), cf * CFrame.new(0, 3, 0), BLUE)
	Shapes.block(m, Vector3.new(2.02, 0.35, 1.12), cf * CFrame.new(0, 3.1, 0), WHITE)
	Shapes.block(m, Vector3.new(0.85, 1.9, 0.9), cf * CFrame.new(-1.52, 3.05, 0) * CFrame.Angles(0, 0, -0.22), SKIN)
	Shapes.block(m, Vector3.new(0.85, 0.85, 1.9), cf * CFrame.new(1.35, 3.1, -0.85), SKIN)
	local head = cf * CFrame.new(0, 4.95, 0)
	Shapes.oval(m, Vector3.new(1.95, 1.8, 1.8), head, SKIN)
	for _, sx in { -1, 1 } do
		Shapes.oval(m, Vector3.new(0.34, 0.48, 0.2), head * CFrame.new(sx * 0.4, 0.05, -0.85), INK)
		Shapes.ball(m, 0.13, head * CFrame.new(sx * 0.4 - 0.07, 0.17, -0.95), WHITE, Enum.Material.Neon)
	end
	Shapes.oval(m, Vector3.new(0.7, 0.42, 0.2), head * CFrame.new(0, -0.42, -0.8), Color3.fromRGB(120, 30, 50))
	Shapes.oval(m, Vector3.new(0.4, 0.18, 0.12), head * CFrame.new(0, -0.52, -0.89), PINK)
	for _, sx in { -1, 1 } do
		Shapes.oval(m, Vector3.new(0.34, 0.2, 0.1), head * CFrame.new(sx * 0.68, -0.25, -0.67) * CFrame.Angles(0, -sx * 0.6, 0), PINK)
	end
	Shapes.oval(m, Vector3.new(2.1, 1.1, 2), head * CFrame.new(0, 0.65, 0.05), RED)
	Shapes.oval(m, Vector3.new(1.4, 0.22, 1), head * CFrame.new(0, 0.55, -1.05), RED)
	-- tanque nas costas
	Shapes.disc(m, 1.5, 2.1, cf * CFrame.new(-0.2, 3.4, 1.15), Color3.fromRGB(190, 195, 205))
	Shapes.oval(m, Vector3.new(1.5, 0.9, 1.5), cf * CFrame.new(-0.2, 4.45, 1.15), RED)
	-- mangueira e bocal
	local from, to = at + Vector3.new(-0.2, 2.4, 1.4), at + Vector3.new(1.4, 3.1, -1.8)
	for i = 0, 14 do
		local t = i / 14
		local p = from:Lerp(to, t) + Vector3.new(math.sin(t * math.pi) * 2.1, -math.sin(t * math.pi) * 1.1, 0)
		Shapes.ball(m, if i % 2 == 0 then 0.62 else 0.5, CFrame.new(p), Color3.fromRGB(45, 50, 65))
	end
	local mouth = CFrame.lookAt(to, to + Vector3.new(0.55, -0.45, -0.8)) * CFrame.Angles(math.rad(-90), 0, 0)
	Shapes.disc(m, 0.9, 0.6, mouth * CFrame.new(0, 0.3, 0), GOLD)
	Shapes.disc(m, 1.55, 0.35, mouth * CFrame.new(0, 0.75, 0), GOLD)
	Shapes.disc(m, 1.2, 0.1, mouth * CFrame.new(0, 0.95, 0), INK)
	for i = 1, 8 do
		local p = to + Vector3.new(0.55, -0.45, -0.8) * (0.9 + i * 0.36) + Vector3.new(math.sin(i * 1.8), math.cos(i * 1.8), 0) * (i * 0.12)
		ball(m, p, 0.42 + i * 0.045, BALLS[i % #BALLS + 1])
	end
end

local function pile(m, center, radiusX, radiusZ, count, d, seed)
	local rng = Random.new(seed)
	for i = 1, count do
		local angle, r = rng:NextNumber(0, 6.28), math.sqrt(rng:NextNumber())
		local x, z = math.cos(angle) * r * radiusX, math.sin(angle) * r * radiusZ
		ball(m, center + Vector3.new(x, rng:NextNumber(-0.1, 0.5) * d, z), d, BALLS[rng:NextInteger(1, #BALLS)])
	end
end

local function coin(m, cf, d)
	Shapes.disc(m, d, d * 0.2, cf, GOLD, Enum.Material.Metal)
	Shapes.disc(m, d * 0.7, d * 0.22, cf, DARKGOLD, Enum.Material.Metal)
	-- cifrão (x positivo aparece à esquerda na tela)
	Shapes.block(m, Vector3.new(d * 0.06, d * 0.24, d * 0.56), cf, WHITE)
	for _, z in { -0.17, 0, 0.17 } do
		Shapes.block(m, Vector3.new(d * 0.3, d * 0.245, d * 0.08), cf * CFrame.new(0, 0, d * z), WHITE)
	end
	Shapes.block(m, Vector3.new(d * 0.08, d * 0.246, d * 0.17), cf * CFrame.new(d * 0.12, 0, -d * 0.085), WHITE)
	Shapes.block(m, Vector3.new(d * 0.08, d * 0.246, d * 0.17), cf * CFrame.new(-d * 0.12, 0, d * 0.085), WHITE)
end

local function facing(at, tilt)
	return CFrame.new(at) * CFrame.Angles(math.rad(90) + (tilt or 0), 0, 0)
end

local function stack(m, at, count)
	for i = 0, count - 1 do
		coin(m, CFrame.new(at + Vector3.new(if i % 2 == 0 then 0 else 0.07, i * 0.3, 0)), 1.5)
	end
end

local function chest(m)
	Shapes.block(m, Vector3.new(4, 1.9, 2.6), CFrame.new(0, 0.95, 0), WOOD)
	local lid = CFrame.new(0, 1.9, 1.3) * CFrame.Angles(math.rad(55), 0, 0)
	Shapes.block(m, Vector3.new(4, 0.9, 2.6), lid * CFrame.new(0, 0.45, -1.3), WOOD)
	for _, x in { -1.7, 0, 1.7 } do
		Shapes.block(m, Vector3.new(0.35, 1.95, 2.7), CFrame.new(x, 0.95, 0), GOLD)
		Shapes.block(m, Vector3.new(0.35, 0.95, 2.7), lid * CFrame.new(x, 0.45, -1.3), GOLD)
	end
	Shapes.block(m, Vector3.new(0.7, 0.8, 0.2), CFrame.new(0, 1.4, -1.4), DARKGOLD)
	local rng = Random.new(4)
	for _ = 1, 26 do
		coin(m, CFrame.new(rng:NextNumber(-1.5, 1.5), rng:NextNumber(1.9, 2.5), rng:NextNumber(-0.9, 0.7)) * CFrame.Angles(rng:NextNumber(-0.7, 0.7), rng:NextNumber(0, 3), rng:NextNumber(-0.7, 0.7)), 1)
	end
	for _, p in { Vector3.new(-2.5, 0.3, -1.4), Vector3.new(2.3, 0.3, -1.7) } do
		stack(m, p, 3)
	end
end

local function vault(m)
	Shapes.block(m, Vector3.new(4.4, 4.4, 3), CFrame.new(0, 2.2, 0.2), Color3.fromRGB(120, 135, 165))
	Shapes.block(m, Vector3.new(3.6, 3.6, 0.3), CFrame.new(0, 2.2, -1.35), Color3.fromRGB(165, 180, 210))
	local wheel = facing(Vector3.new(0, 2.2, -1.6))
	Shapes.disc(m, 1.7, 0.25, wheel, GOLD)
	Shapes.disc(m, 1.1, 0.3, wheel, DARKGOLD)
	for i = 0, 3 do
		Shapes.block(m, Vector3.new(0.22, 2.3, 0.2), CFrame.new(0, 2.2, -1.8) * CFrame.Angles(0, 0, i * math.rad(45)), GOLD)
	end
	Shapes.ball(m, 0.6, CFrame.new(0, 2.2, -1.95), GOLD)
	for _, x in { -2.9, 2.9 } do
		stack(m, Vector3.new(x, 0.15, -1), 8)
		stack(m, Vector3.new(x * 0.75, 0.15, -2.4), 4)
	end
	stack(m, Vector3.new(0.4, 4.55, 0), 5)
	stack(m, Vector3.new(-1.2, 4.55, 0.4), 3)
end

local function backpack(m)
	Shapes.oval(m, Vector3.new(4.2, 5, 2.8), CFrame.new(0, 2.5, 0), RED)
	Shapes.oval(m, Vector3.new(3, 2.2, 1.4), CFrame.new(0, 1.7, -1.1), Color3.fromRGB(255, 120, 90))
	Shapes.block(m, Vector3.new(1.9, 0.18, 0.15), CFrame.new(0, 2.25, -1.8), GOLD)
	for _, sx in { -1, 1 } do
		Shapes.oval(m, Vector3.new(0.7, 4, 0.9), CFrame.new(sx * 1.35, 2.7, -0.9) * CFrame.Angles(0, 0, sx * 0.12), Color3.fromRGB(160, 40, 50))
		Shapes.oval(m, Vector3.new(1, 2, 1.8), CFrame.new(sx * 2.05, 1.7, 0), BLUE)
	end
	for i = 1, 14 do
		local a = i * 2.4
		ball(m, Vector3.new(math.cos(a) * (0.3 + i * 0.08), 5 + (i % 3) * 0.35, math.sin(a) * 0.7), 1.05, BALLS[i % #BALLS + 1])
	end
end

local function crown(m)
	Shapes.disc(m, 4, 1.1, CFrame.new(0, 0.55, 0), GOLD, Enum.Material.Metal)
	Shapes.disc(m, 4.15, 0.25, CFrame.new(0, 0.15, 0), DARKGOLD)
	for i = 0, 7 do
		local a = i * math.rad(45)
		local at = Vector3.new(math.sin(a) * 1.8, 1.1, math.cos(a) * 1.8)
		Shapes.oval(m, Vector3.new(0.8, 2.2, 0.8), CFrame.new(at + Vector3.new(0, 0.6, 0)), GOLD)
		Shapes.ball(m, 0.6, CFrame.new(at + Vector3.new(0, 1.75, 0)), GOLD)
		Shapes.ball(m, 0.55, CFrame.new(math.sin(a) * 2, 0.6, math.cos(a) * 2), if i % 2 == 0 then AQUA else RED)
	end
	Shapes.gem(m, 1.4, CFrame.new(0, 3.2, 0), AQUA, Enum.Material.Neon)
end

local function vacuum(m)
	Shapes.oval(m, Vector3.new(2.8, 3.4, 2.6), CFrame.new(-1.4, 1.9, 0), Color3.fromRGB(60, 200, 235))
	Shapes.disc(m, 2.75, 0.3, CFrame.new(-1.4, 1.3, 0), INK)
	for _, sx in { -1, 1 } do
		Shapes.oval(m, Vector3.new(0.55, 0.75, 0.3), CFrame.new(-1.4 + sx * 0.55, 2.4, -1.2), INK)
		Shapes.ball(m, 0.22, CFrame.new(-1.5 + sx * 0.55, 2.55, -1.37), WHITE, Enum.Material.Neon)
	end
	for i = 0, 10 do
		local t = i / 10
		Shapes.ball(m, if i % 2 == 0 then 0.85 else 0.7, CFrame.new(-1.4 + t * 3.2, 3.6 + math.sin(t * math.pi) * 1.3 - t * 1.6, -t * 0.3), INK)
	end
	local mouth = CFrame.new(1.8, 2, -0.3) * CFrame.Angles(0, 0, math.rad(-120))
	Shapes.disc(m, 1.3, 0.6, mouth * CFrame.new(0, 0.3, 0), GOLD)
	Shapes.disc(m, 2.2, 0.45, mouth * CFrame.new(0, 0.8, 0), GOLD)
	for i = 1, 7 do
		ball(m, Vector3.new(2.8 + i * 0.4, 1.4 - i * 0.2 + math.sin(i * 2) * 0.5, -0.4 + math.cos(i * 2) * 0.6), 0.5 + i * 0.09, BALLS[i % #BALLS + 1])
	end
end

function SCENES.art()
	local function sprite(name, view, draw)
		draw(Instance.new("Model"))
		EXPORT(name .. "|" .. view)
	end
	for _, pet in Game.Pets.List do
		PetModels.create(pet.Id .. ":0", Instance.new("Model"))
		EXPORT(pet.Id .. "|-0.35,0.22,-1")
	end
	PetModels.create("Dragão:1", Instance.new("Model"))
	EXPORT("DragaoDourado|-0.35,0.22,-1")
	for _, egg in Game.Pets.Eggs do
		PetModels.egg(egg)
		EXPORT("Ovo" .. egg.Id .. "|-0.15,0.18,-1")
	end
	sprite("heroi", "-0.2,0.2,-1", function(m) hero(m, Vector3.zero) end)
	sprite("piscina", "0,0.62,-1", function(m)
		-- borda branca e azul em volta de um monte de bolinhas
		local w, d = 17, 11
		for i = -w, w, 2 do
			for _, z in { -d, d } do
				Shapes.block(m, Vector3.new(2, 1.6, 1.4), CFrame.new(i, 0.5, z), if (i + w) % 4 == 0 then WHITE else AQUA)
			end
		end
		for i = -d + 2, d - 2, 2 do
			for _, x in { -w, w } do
				Shapes.block(m, Vector3.new(1.4, 1.6, 2), CFrame.new(x, 0.5, i), if (i + d) % 4 == 0 then WHITE else AQUA)
			end
		end
		local rng = Random.new(8)
		for layer = 0, 1 do
			for x = -w + 1.6 + layer * 0.7, w - 1.6, 1.55 do
				for z = -d + 1.5 + layer * 0.7, d - 1.5, 1.55 do
					ball(m, Vector3.new(x + rng:NextNumber(-0.25, 0.25), layer * 0.8 + rng:NextNumber(-0.15, 0.25), z), 1.65, BALLS[rng:NextInteger(1, #BALLS)])
				end
			end
		end
	end)
	sprite("monte", "0,0.45,-1", function(m) pile(m, Vector3.zero, 9, 3, 150, 1.5, 5) end)
	sprite("bolinha", "0,0.1,-1", function(m) ball(m, Vector3.zero, 2, RED) end)
	for i, color in BALLS do
		sprite("bola" .. i, "0,0.1,-1", function(m) ball(m, Vector3.zero, 2, color) end)
	end
	wholeBase(3, 5)
	EXPORT("base|0.3,0.8,1")
	sprite("moeda", "-0.35,0.15,-1", function(m) coin(m, facing(Vector3.zero), 3) end)
	sprite("moedas", "-0.2,0.45,-1", function(m)
		stack(m, Vector3.new(-1.4, 0, 0.5), 6)
		stack(m, Vector3.new(0.3, 0, 0.9), 9)
		stack(m, Vector3.new(1.7, 0, 0), 4)
		stack(m, Vector3.new(0, 0, -0.9), 3)
		coin(m, facing(Vector3.new(-1.9, 0.7, -1.2), -0.2), 1.6)
	end)
	sprite("bau", "-0.35,0.42,-1", chest)
	sprite("cofre", "-0.3,0.3,-1", vault)
	sprite("mochila", "-0.25,0.25,-1", backpack)
	sprite("coroa", "-0.2,0.32,-1", crown)
	sprite("sugador", "-0.15,0.18,-1", vacuum)
end

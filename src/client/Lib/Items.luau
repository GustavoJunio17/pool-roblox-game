--!strict
-- Aparência dos itens de cada tema. `create` faz a peça principal (todas as camadas); `decorate`
-- acrescenta os detalhes como filhos dela (só no item do topo). A escolha do tipo é sorteada com um
-- Random semeado pela posição, então cada lugar da piscina tem sempre o mesmo item.

local Shapes = require(script.Parent.Shapes)

local Items = {}

type Make = (parent: Instance, cf: CFrame, d: number, color: Color3, rng: Random) -> BasePart
type Detail = (item: BasePart, up: CFrame, d: number, rng: Random) -> ()
type Kind = { make: Make, detail: Detail, color: Color3? }

local WHITE = Color3.new(1, 1, 1)
local BLACK = Color3.new(0, 0, 0)
local LEAF = Color3.fromRGB(60, 160, 55)
local STEM = Color3.fromRGB(100, 70, 40)
local Smooth = Enum.Material.SmoothPlastic

local function shine(part: BasePart, amount: number): BasePart
	part.Reflectance = amount
	return part
end

local function yaw(angle: number): CFrame
	return CFrame.Angles(0, angle, 0)
end

-- fabricantes das peças principais
local function ball(scale: number, material: Enum.Material?, gloss: number?): Make
	return function(parent, cf, d, color)
		return shine(Shapes.ball(parent, d * scale, cf, color, material), gloss or 0)
	end
end

local function oval(x: number, y: number, z: number): Make
	return function(parent, cf, d, color)
		return Shapes.oval(parent, Vector3.new(x, y, z) * d, cf, color)
	end
end

local function disc(diameter: number, height: number, material: Enum.Material?, gloss: number?): Make
	return function(parent, cf, d, color)
		return shine(Shapes.disc(parent, diameter * d, height * d, cf, color, material), gloss or 0)
	end
end

local function box(x: number, y: number, z: number, material: Enum.Material?, gloss: number?): Make
	return function(parent, cf, d, color)
		return shine(Shapes.block(parent, Vector3.new(x, y, z) * d, cf, color, material), gloss or 0)
	end
end

-- BOLINHAS: plástico liso, sem detalhe nenhum. Os detalhes antigos liam como textura
-- bugada na captura da fase 1: 1 em cada 7 bolinhas do topo ganhava uma faixa BRANCA
-- (disco de 0.24d em volta do equador, igual a listra de bola de praia), TODA bolinha do
-- topo ganhava um ponto quase branco colado em cima (a "mancha" branca) e a emenda do
-- molde (disco fino escuro) aparecia como linha clara sob o sol. Não era decal nem
-- textura: eram peças brancas filhas da bolinha. O brilho fica só no Reflectance 0.08
-- do material — um reflexo suave, que não deixa marca fixa na bolinha.
local plastic: Kind = {
	make = ball(1, Smooth, 0.08),
	detail = function() end,
}

-- DOCES
local wrapped: Kind = {
	make = ball(0.82, Smooth, 0.15),
	detail = function(item, up, d)
		Shapes.disc(item, d * 0.832, d * 0.16, up * CFrame.Angles(0, 0, math.rad(90)), WHITE)
		for _, side in { -1, 1 } do
			Shapes.peak(item, d * 0.14, d * 0.32, d * 0.6, up * CFrame.new(side * d * 0.68, 0, 0)
				* CFrame.Angles(0, 0, side * math.rad(90)), item.Color:Lerp(WHITE, 0.3))
		end
	end,
}
local lollipop: Kind = {
	make = disc(1, 0.28, Smooth, 0.15),
	detail = function(item, up, d)
		Shapes.disc(item, d * 0.7, d * 0.3, up, WHITE)
		Shapes.disc(item, d * 0.38, d * 0.32, up, item.Color)
		Shapes.block(item, Vector3.new(0.1, 0.1, 0.75) * d, up * CFrame.new(0, 0, d * 0.82), Color3.fromRGB(250, 245, 230))
	end,
}
local donut: Kind = {
	color = Color3.fromRGB(220, 165, 100),
	make = disc(1.05, 0.42),
	detail = function(item, up, d, rng)
		local icings = { Color3.fromRGB(255, 120, 185), Color3.fromRGB(110, 65, 40), Color3.fromRGB(150, 220, 255) }
		Shapes.disc(item, d * 0.92, d * 0.12, up * CFrame.new(0, d * 0.2, 0), icings[rng:NextInteger(1, #icings)])
		Shapes.disc(item, d * 0.3, d * 0.02, up * CFrame.new(0, d * 0.27, 0), Color3.fromRGB(150, 100, 60))
		for i = 1, 2 do
			Shapes.block(item, Vector3.new(0.06, 0.05, 0.2) * d, up * yaw(i * 2.6 + rng:NextNumber(0, 1))
				* CFrame.new(0, d * 0.28, d * 0.3), Color3.fromHSV(rng:NextNumber(), 0.7, 1))
		end
	end,
}

-- FRUTAS
local apple: Kind = {
	color = Color3.fromRGB(215, 35, 40),
	make = ball(0.95, Smooth, 0.12),
	detail = function(item, up, d)
		Shapes.block(item, Vector3.new(0.08, 0.32, 0.08) * d, up * CFrame.new(0, d * 0.56, 0) * CFrame.Angles(0, 0, 0.25), STEM)
		Shapes.oval(item, Vector3.new(0.42, 0.07, 0.22) * d, up * CFrame.new(d * 0.2, d * 0.55, 0) * CFrame.Angles(0, 0, 0.35), LEAF)
	end,
}
local orange: Kind = {
	color = Color3.fromRGB(255, 145, 20),
	make = ball(0.95, Enum.Material.Plastic),
	detail = function(item, up, d)
		Shapes.disc(item, d * 0.2, d * 0.04, up * CFrame.new(0, d * 0.47, 0), LEAF)
		Shapes.oval(item, Vector3.new(0.36, 0.06, 0.2) * d, up * CFrame.new(-d * 0.18, d * 0.5, 0), LEAF)
	end,
}
local watermelon: Kind = {
	color = Color3.fromRGB(95, 175, 60),
	make = ball(1.08, Smooth, 0.05),
	detail = function(item, up, d)
		local dark = Color3.fromRGB(30, 95, 35)
		for _, turn in { 0, 1.05, 2.1 } do
			Shapes.disc(item, d * 1.09, d * 0.09, up * yaw(turn) * CFrame.Angles(0, 0, math.rad(90)), dark)
		end
	end,
}
local strawberry: Kind = {
	color = Color3.fromRGB(235, 40, 60),
	make = oval(0.85, 1.05, 0.85),
	detail = function(item, up, d)
		for i = 0, 2 do
			Shapes.oval(item, Vector3.new(0.65, 0.07, 0.2) * d, up * CFrame.new(0, d * 0.5, 0) * yaw(i * math.rad(60)), LEAF)
		end
		for i = 0, 1 do
			Shapes.ball(item, d * 0.08, up * yaw(i * 2.4 + 0.5) * CFrame.new(0, d * 0.2, d * 0.37), Color3.fromRGB(255, 225, 120))
		end
	end,
}
local banana: Kind = {
	color = Color3.fromRGB(255, 220, 50),
	make = oval(0.45, 0.42, 0.9),
	detail = function(item, up, d)
		for _, side in { -1, 1 } do
			Shapes.oval(item, Vector3.new(0.36, 0.34, 0.65) * d, up * CFrame.new(0, d * 0.12, side * d * 0.5)
				* CFrame.Angles(-side * 0.45, 0, 0), item.Color)
			Shapes.ball(item, d * 0.14, up * CFrame.new(0, d * 0.27, side * d * 0.78), STEM)
		end
	end,
}
local grapes: Kind = {
	color = Color3.fromRGB(125, 50, 150),
	make = ball(0.7, Smooth, 0.12),
	detail = function(item, up, d)
		for i = 0, 2 do
			local color = item.Color:Lerp(WHITE, 0.08 * i)
			Shapes.ball(item, d * 0.52, up * yaw(i * math.rad(120)) * CFrame.new(0, d * 0.08, d * 0.36), color)
		end
		Shapes.ball(item, d * 0.46, up * CFrame.new(0, d * 0.4, 0), item.Color:Lerp(WHITE, 0.18))
		Shapes.block(item, Vector3.new(0.07, 0.24, 0.07) * d, up * CFrame.new(0, d * 0.7, 0), STEM)
	end,
}

-- GELO
local ice: Kind = {
	make = box(0.84, 0.84, 0.84, Enum.Material.Ice, 0.1),
	detail = function(item, up, d, rng)
		Shapes.oval(item, Vector3.new(0.8, 0.2, 0.8) * d, up * CFrame.new(0, d * 0.42, 0), Color3.fromRGB(245, 253, 255))
		Shapes.block(item, Vector3.new(0.07, 0.5, 0.02) * d, up * CFrame.new(-d * 0.24, 0, -d * 0.43) * CFrame.Angles(0, 0, -0.5), WHITE)
		Shapes.block(item, Vector3.new(0.04, 0.24, 0.02) * d, up * CFrame.new(-d * 0.1, -d * 0.06, -d * 0.43) * CFrame.Angles(0, 0, -0.5), WHITE)
		if rng:NextInteger(1, 10) == 1 then -- um peixinho congelado
			item.Transparency = 0.45
			Shapes.oval(item, Vector3.new(0.2, 0.26, 0.45) * d, up, Color3.fromRGB(255, 130, 50))
			Shapes.peak(item, d * 0.04, d * 0.18, d * 0.26, up * CFrame.new(0, 0, d * 0.34) * CFrame.Angles(math.rad(-90), 0, 0),
				Color3.fromRGB(255, 160, 80))
		end
	end,
}

-- OURO
local coin: Kind = {
	make = disc(1.05, 0.18, Enum.Material.Metal, 0.2),
	detail = function(item, up, d)
		Shapes.disc(item, d * 0.76, d * 0.21, up, item.Color:Lerp(BLACK, 0.18), Enum.Material.Metal)
		for _, turn in { 0, math.rad(90) } do
			Shapes.block(item, Vector3.new(0.12, 0.04, 0.46) * d, up * CFrame.new(0, d * 0.11, 0) * yaw(turn),
				item.Color:Lerp(WHITE, 0.45), Enum.Material.Metal)
		end
	end,
}
local bar: Kind = {
	make = box(1.25, 0.42, 0.68, Enum.Material.Metal, 0.2),
	detail = function(item, up, d)
		Shapes.block(item, Vector3.new(1.05, 0.14, 0.5) * d, up * CFrame.new(0, d * 0.25, 0), item.Color:Lerp(WHITE, 0.2), Enum.Material.Metal)
		Shapes.block(item, Vector3.new(0.45, 0.03, 0.18) * d, up * CFrame.new(0, d * 0.325, 0), item.Color:Lerp(BLACK, 0.2), Enum.Material.Metal)
	end,
}
local nugget: Kind = {
	make = ball(0.72, Enum.Material.Metal, 0.15),
	detail = function(item, up, d, rng)
		for i = 0, 2 do
			Shapes.block(item, Vector3.one * d * rng:NextNumber(0.28, 0.42), up * yaw(i * 2.1)
				* CFrame.new(0, d * 0.1 * i, d * 0.25) * CFrame.Angles(0.6, 0.7, 0.4), item.Color, Enum.Material.Metal)
		end
	end,
}

-- CRISTAIS
local crystal: Kind = {
	make = box(0.46, 0.95, 0.46, Smooth, 0.25),
	detail = function(item, up, d, rng)
		local light = item.Color:Lerp(WHITE, 0.4)
		Shapes.peak(item, d * 0.46, d * 0.4, d * 0.46, up * CFrame.new(0, d * 0.475, 0), light)
		for _, side in { -1, 1 } do
			shine(Shapes.block(item, Vector3.new(0.22, rng:NextNumber(0.45, 0.7), 0.22) * d,
				up * CFrame.new(side * d * 0.34, -d * 0.12, 0) * CFrame.Angles(0, 0.7, -side * 0.5), item.Color), 0.2)
		end
		if rng:NextInteger(1, 5) == 1 then -- poucas pontas acesas, para não virar um clarão
			Shapes.ball(item, d * 0.13, up * CFrame.new(0, d * 0.9, 0), light, Enum.Material.Neon)
		end
	end,
}

-- PLANETAS
local earth: Kind = {
	color = Color3.fromRGB(45, 115, 220),
	make = ball(1, Smooth, 0.08),
	detail = function(item, up, d, rng)
		for i = 0, 2 do
			local at = up * yaw(i * 2.1) * CFrame.Angles(rng:NextNumber(-1.1, 0.2), 0, 0) * CFrame.new(0, 0, -d * 0.45)
			Shapes.oval(item, Vector3.new(rng:NextNumber(0.35, 0.55), rng:NextNumber(0.25, 0.45), 0.14) * d, at, LEAF)
		end
		Shapes.oval(item, Vector3.new(0.5, 0.14, 0.5) * d, up * CFrame.new(0, d * 0.45, 0), WHITE)
	end,
}
local saturn: Kind = {
	color = Color3.fromRGB(225, 190, 125),
	make = ball(0.76, Smooth),
	detail = function(item, up, d)
		local tilted = up * CFrame.Angles(0.35, 0, 0.25)
		Shapes.disc(item, d * 1.4, d * 0.04, tilted, Color3.fromRGB(205, 175, 135)).Transparency = 0.2
		Shapes.disc(item, d * 1.0, d * 0.06, tilted, Color3.fromRGB(150, 115, 85))
	end,
}
local moon: Kind = {
	color = Color3.fromRGB(175, 175, 185),
	make = ball(0.85, Enum.Material.Slate),
	detail = function(item, up, d, rng)
		for i = 0, 2 do
			local size = d * rng:NextNumber(0.18, 0.3)
			local at = up * yaw(i * 2.2) * CFrame.Angles(rng:NextNumber(-1.2, -0.2), 0, 0) * CFrame.new(0, 0, -(d * 0.425 - size * 0.4))
			Shapes.ball(item, size, at, Color3.fromRGB(120, 120, 130))
		end
	end,
}
local giant: Kind = {
	color = Color3.fromRGB(215, 135, 80),
	make = ball(1.08, Smooth),
	detail = function(item, up, d)
		local radius = d * 0.54
		for i, height in { -0.18, 0.12, 0.34 } do
			local y = height * d
			local width = 2 * math.sqrt(math.max(0, radius * radius - y * y))
			Shapes.disc(item, width + d * 0.02, d * 0.1, up * CFrame.new(0, y, 0),
				if i % 2 == 0 then Color3.fromRGB(245, 215, 170) else Color3.fromRGB(150, 80, 50))
		end
		Shapes.ball(item, d * 0.22, up * CFrame.new(0, -d * 0.02, -d * 0.45), Color3.fromRGB(185, 55, 45))
	end,
}

-- chave = nome do item no tema (Config.Themes[].Item)
local SETS: { [string]: { Kind } } = {
	["bolinhas"] = { plastic },
	["doces"] = { wrapped, wrapped, lollipop, donut },
	["frutas"] = { apple, orange, watermelon, strawberry, banana, grapes },
	["cubos de gelo"] = { ice },
	["pepitas"] = { coin, coin, bar, nugget },
	["cristais"] = { crystal },
	["planetas"] = { earth, saturn, moon, giant },
}
local DISCS: { [Kind]: boolean } = { [lollipop] = true, [donut] = true, [coin] = true }

local function setOf(theme: any): { Kind }
	return SETS[theme.Item] or SETS["bolinhas"]
end

function Items.create(parent: Instance, theme: any, position: Vector3, diameter: number, rng: Random): BasePart
	local set = setOf(theme)
	local index = rng:NextInteger(1, #set)
	local kind = set[index]
	local rgb = theme.Colors[rng:NextInteger(1, #theme.Colors)]
	local color = kind.color or Color3.fromRGB(rgb[1], rgb[2], rgb[3])
	-- quase em pé, para os detalhes ficarem à vista de quem olha de cima
	local cf = CFrame.new(position) * yaw(rng:NextNumber(0, 6.28)) * CFrame.Angles(rng:NextNumber(-0.3, 0.3), 0, rng:NextNumber(-0.3, 0.3))
	local item = kind.make(parent, cf, diameter, color, rng)
	item:SetAttribute("Kind", index)
	item:SetAttribute("Diameter", diameter)
	return item
end

function Items.decorate(item: BasePart, theme: any, rng: Random)
	local kind = setOf(theme)[(item:GetAttribute("Kind") :: number?) or 1]
	-- discos são cilindros deitados em 90°; desfaz o giro para ter o "para cima" do item
	local up = if DISCS[kind] then item.CFrame * CFrame.Angles(0, 0, math.rad(-90)) else item.CFrame
	kind.detail(item, up, item:GetAttribute("Diameter") :: number, rng)
end

return Items

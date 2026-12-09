--!strict
-- Posições dos terrenos. Puro: devolve números, o servidor e o cliente criam as Parts.
-- Duas fileiras de piscinas, de frente uma para a outra, com um corredor no meio (z = 0).

local Layout = {}

-- Praça central (v0.17.0): o jogador nasce aqui, sem lote, e escolhe a piscina no menu.
-- Raio do piso de pedra; o chafariz fica no meio e os pontos de nascimento em volta dele.
Layout.PLAZA_RADIUS = 48
Layout.PLAZA_SPAWN_RADIUS = 24
Layout.PLAZA_SPAWNS = 4

export type Plot = { x: number, z: number, front: number, sellX: number, sellZ: number }

-- Centro da praça (sempre a origem) e o raio do piso.
function Layout.plaza(_config: any): { x: number, z: number, radius: number }
	return { x = 0, z = 0, radius = Layout.PLAZA_RADIUS }
end

-- Pontos de nascimento na praça: em círculo ao redor do chafariz, um por quadrante,
-- para os jogadores não nascerem empilhados no mesmo lugar.
function Layout.plazaSpawn(_config: any, index: number): { x: number, z: number }
	local angle = (index - 1) * (math.pi * 2 / Layout.PLAZA_SPAWNS) + math.pi / 4
	return {
		x = math.cos(angle) * Layout.PLAZA_SPAWN_RADIUS,
		z = math.sin(angle) * Layout.PLAZA_SPAWN_RADIUS,
	}
end

-- Caminho da rua (z = ±12, a beira da rua central) até a área de venda de um lote:
-- uma faixa reta na mesma coluna x do lote. O deck do lote já liga a venda à piscina.
function Layout.pathToPlot(config: any, index: number): { x: number, z1: number, z2: number }
	local p = Layout.plot(config, index)
	local streetEdge = 12
	return { x = p.x, z1 = p.front * streetEdge, z2 = p.sellZ }
end

-- Meia largura e meio comprimento do gramado, derivados dos lotes: cabem as piscinas,
-- os decks, os jardins atrás delas e uma margem de grama até a cerca. Antes era fixo
-- (350 x 290) e já sobrava vazio; agora acompanha o espaçamento.
function Layout.groundHalf(config: any): { x: number, z: number }
	local half = config.Pool.Cells * config.Pool.CellSize / 2
	local perRow = math.ceil(config.Server.Plots / 2)
	local maxPlotX = ((perRow - 1) / 2) * config.World.PlotSpacingX
	return {
		x = math.ceil(maxPlotX + half + 130),
		z = math.ceil(config.World.RowDistance + half + config.Statues.Gap + config.Statues.Depth + 95),
	}
end

-- Meia largura e meio comprimento da cerca (o que dá para andar): o gramado vai 60
-- studs além da cerca de cada lado, com os morros logo depois.
function Layout.playHalf(config: any): { x: number, z: number }
	local g = Layout.groundHalf(config)
	return { x = g.x - 60, z = g.z - 60 }
end

function Layout.plot(config: any, index: number): Plot
	local perRow = math.ceil(config.Server.Plots / 2)
	local row = if index <= perRow then 1 else 2
	local col = (index - 1) % perRow
	local x = (col - (perRow - 1) / 2) * config.World.PlotSpacingX
	local z = if row == 1 then -config.World.RowDistance else config.World.RowDistance
	local front = if row == 1 then 1 else -1 -- direção z que aponta para o corredor
	local half = config.Pool.Cells * config.Pool.CellSize / 2
	return { x = x, z = z, front = front, sellX = x, sellZ = z + front * (half + config.World.SellPadGap) }
end

-- Longe do próprio terreno (só então o botão de voltar teleporta).
function Layout.isAway(config: any, index: number, x: number, z: number): boolean
	local p = Layout.plot(config, index)
	local half = config.Pool.Cells * config.Pool.CellSize / 2
	local forward = (z - p.z) * p.front
	local margin = 14
	return math.abs(x - p.x) > half + margin
		or forward < -half - config.Statues.Gap - config.Statues.Depth - margin
		or forward > half + config.World.SellPadGap + margin
end

-- Ponto dentro do jardim: `u` de lado a partir do meio, `v` para o fundo a partir do começo.
function Layout.gardenSpot(config: any, index: number, u: number, v: number): (number, number)
	local p = Layout.plot(config, index)
	local half = config.Pool.Cells * config.Pool.CellSize / 2
	return p.x + u, p.z - p.front * (half + config.Statues.Gap + v)
end

-- Âncoras dos enfeites do lote (v0.21.0, ver D-065): posições fixas, fora da grade
-- da piscina (meia largura máxima `half`), fora do caminho até a área de venda
-- (faixa x ±7 na frente) e fora dos pedestais do jardim (u ±7/±21, v 12/28).
-- O spa fica grudado na borda de trás: o centro está fora da grade e só a calha
-- de bolinhas cruza a borda. As tochas ficam nas 4 quinas do deck, dos dois lados.
function Layout.decorSpots(config: any, index: number): { [string]: any }
	local p = Layout.plot(config, index)
	local half = config.Pool.Cells * config.Pool.CellSize / 2
	return {
		loungers = {
			{ x = p.x + half + 12, z = p.z + p.front * 18 },
			{ x = p.x + half + 12, z = p.z + p.front * 26 },
		},
		torches = {
			{ x = p.x - (half + 7), z = p.z - (half + 7) },
			{ x = p.x + (half + 7), z = p.z - (half + 7) },
			{ x = p.x - (half + 7), z = p.z + (half + 7) },
			{ x = p.x + (half + 7), z = p.z + (half + 7) },
		},
		firePit = { x = p.x - (half + 18), z = p.z + p.front * 12 },
		miniPool = { x = p.x - (half + 20), z = p.z - p.front * 10 },
		spa = { x = p.x + half * 0.45, z = p.z - p.front * (half + 4.5) },
	}
end

function Layout.onSellPad(config: any, index: number, x: number, z: number): boolean
	local p = Layout.plot(config, index)
	local half = config.World.SellPadSize / 2
	return math.abs(x - p.sellX) <= half and math.abs(z - p.sellZ) <= half
end

return Layout

--!strict
-- Posições dos terrenos. Puro: devolve números, o servidor e o cliente criam as Parts.
-- Duas fileiras de piscinas, de frente uma para a outra, com um corredor no meio (z = 0).

local Layout = {}

export type Plot = { x: number, z: number, front: number, sellX: number, sellZ: number }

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
		or forward < -half - config.Base.Gap - config.Base.Depth - margin
		or forward > half + config.World.SellPadGap + margin
end

-- Ponto dentro da base: `u` de lado a partir do meio, `v` para o fundo a partir do começo.
function Layout.baseSpot(config: any, index: number, u: number, v: number): (number, number)
	local p = Layout.plot(config, index)
	local half = config.Pool.Cells * config.Pool.CellSize / 2
	return p.x + u, p.z - p.front * (half + config.Base.Gap + v)
end

function Layout.onBankPad(config: any, index: number, x: number, z: number): boolean
	local px, pz = Layout.baseSpot(config, index, config.Base.BankSpot[1], config.Base.BankSpot[2])
	return math.abs(x - px) <= 3.5 and math.abs(z - pz) <= 3.5
end

function Layout.onSellPad(config: any, index: number, x: number, z: number): boolean
	local p = Layout.plot(config, index)
	local half = config.World.SellPadSize / 2
	return math.abs(x - p.sellX) <= half and math.abs(z - p.sellZ) <= half
end

return Layout

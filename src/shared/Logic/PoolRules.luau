--!strict
-- A piscina como DADOS: uma grade de colunas; cada coluna guarda quantos itens empilhados tem, e a
-- soma das colunas é exatamente o que falta. Cada bolinha desenhada vale `unit` itens (1 nas piscinas
-- pequenas; mais nas gigantes, para o poço não ficar fundo demais nem pesado). Módulo puro.
--
-- Coordenadas locais: (0, 0) é o centro da piscina; x e z em studs.
-- Índice da célula: (linha z) * cells + (coluna x) + 1.

local PoolRules = {}

export type Pool = { cells: number, cellSize: number, total: number, remaining: number, unit: number, counts: { number } }

-- Quantos itens cada bolinha desenhada vale numa piscina de `total` itens.
function PoolRules.unit(total: number, maxBalls: number): number
	return math.max(1, math.ceil(total / maxBalls))
end

-- Quantas bolinhas desenhar para `count` itens.
function PoolRules.balls(count: number, unit: number): number
	return math.ceil(count / unit)
end

function PoolRules.new(cells: number, cellSize: number, total: number, maxBalls: number?): Pool
	local n = cells * cells
	local unit = if maxBalls then PoolRules.unit(total, maxBalls) else 1
	local balls = total // unit
	local counts = table.create(n, (balls // n) * unit)
	-- a camada incompleta fica espalhada, não só numa borda (389 é primo)
	for i = 0, balls % n - 1 do
		counts[(i * 389) % n + 1] += unit
	end
	counts[1] += total - balls * unit
	return { cells = cells, cellSize = cellSize, total = total, remaining = total, unit = unit, counts = counts }
end

function PoolRules.cellCenter(pool: Pool, index: number): (number, number)
	local col = (index - 1) % pool.cells
	local row = (index - 1) // pool.cells
	local half = pool.cells * pool.cellSize / 2
	return (col + 0.5) * pool.cellSize - half, (row + 0.5) * pool.cellSize - half
end

function PoolRules.contains(pool: Pool, x: number, z: number): boolean
	local half = pool.cells * pool.cellSize / 2
	return math.abs(x) <= half and math.abs(z) <= half
end

-- Camadas e profundidade de uma piscina cheia com `total` bolinhas.
function PoolRules.depth(total: number, cells: number, layerHeight: number): (number, number)
	local layers = math.ceil(total / (cells * cells))
	return layers, layers * layerHeight
end

-- Quantas camadas por coluna de distância tem a cratera que o sugador abre.
local DIG_SLOPE = 3

-- Tira até `amount` itens ao alcance de (x, z), abrindo uma cratera em cone: o centro desce mais que as
-- bordas, e depois `settle` faz os vizinhos escorrerem para dentro.
-- `anywhere` ignora o raio (ímã e pets). Retorna (quantidade, colunas alteradas).
function PoolRules.collect(pool: Pool, x: number, z: number, radius: number, amount: number, anywhere: boolean): (number, { number })
	amount = math.floor(math.min(amount, pool.remaining))
	local changed: { number } = {}
	if amount <= 0 then
		return 0, changed
	end

	local near: { { i: number, d: number, off: number } } = {}
	-- a meia célula extra garante que a coluna sob o jogador sempre conta
	local reach = radius + pool.cellSize / 2
	for i, count in pool.counts do
		if count > 0 then
			local cx, cz = PoolRules.cellCenter(pool, i)
			local d = (cx - x) ^ 2 + (cz - z) ^ 2
			if anywhere or d <= reach * reach then
				table.insert(near, { i = i, d = d, off = DIG_SLOPE * pool.unit * math.sqrt(d) / pool.cellSize })
			end
		end
	end
	table.sort(near, function(a, b)
		if a.d == b.d then
			return a.i < b.i
		end
		return a.d < b.d
	end)

	local left = amount
	-- coletas grandes saem em punhados, para o servidor não contar item por item
	local handful = math.max(1, math.ceil(amount / 160))
	local touched: { [number]: boolean } = {}
	while left > 0 do
		local best = 0
		local bestScore = -math.huge
		for _, entry in near do
			local count = pool.counts[entry.i]
			if count > 0 and count - entry.off > bestScore then
				best, bestScore = entry.i, count - entry.off
			end
		end
		if best == 0 then
			break
		end
		local grab = math.min(handful, left, pool.counts[best])
		pool.counts[best] -= grab
		left -= grab
		if not touched[best] then
			touched[best] = true
			table.insert(changed, best)
		end
	end

	local taken = amount - left
	pool.remaining -= taken
	return taken, changed
end

-- Escorrimento: enquanto uma coluna estiver mais de `maxStep` itens acima de uma vizinha, o item do topo
-- rola para a vizinha mais baixa. Faz no máximo `maxMoves` por chamada, então o monte desmorona aos
-- poucos. Retorna os movimentos em pares (origem, destino), na ordem em que aconteceram.
function PoolRules.settle(pool: Pool, maxStep: number, maxMoves: number): { number }
	local moves: { number } = {}
	local cells = pool.cells
	local counts = pool.counts
	local n = cells * cells
	local made = 0
	local ball = pool.unit -- escorre uma bolinha desenhada por vez
	maxStep *= ball
	local moved = true
	while moved and made < maxMoves do
		moved = false
		for k = 0, n - 1 do
			-- ordem embaralhada, para não escorrer sempre para o mesmo lado
			local i = (k * 389 + pool.remaining) % n + 1
			local height = counts[i]
			if height > maxStep then
				local col = (i - 1) % cells
				local target, low = 0, height - maxStep
				if col > 0 and counts[i - 1] < low then
					target, low = i - 1, counts[i - 1]
				end
				if col < cells - 1 and counts[i + 1] < low then
					target, low = i + 1, counts[i + 1]
				end
				if i > cells and counts[i - cells] < low then
					target, low = i - cells, counts[i - cells]
				end
				if i <= n - cells and counts[i + cells] < low then
					target, low = i + cells, counts[i + cells]
				end
				if target ~= 0 then
					counts[i] -= ball
					counts[target] += ball
					table.insert(moves, i)
					table.insert(moves, target)
					made += 1
					moved = true
					if made >= maxMoves then
						break
					end
				end
			end
		end
	end
	return moves
end

-- Reconstrói uma piscina a partir das contagens salvas; dados inválidos viram piscina cheia.
function PoolRules.restore(cells: number, cellSize: number, total: number, saved: any, maxBalls: number?): Pool
	local pool = PoolRules.new(cells, cellSize, total, maxBalls)
	if type(saved) ~= "table" or #saved ~= cells * cells then
		return pool
	end
	local remaining = 0
	local counts = table.create(cells * cells, 0)
	for i = 1, cells * cells do
		local v = saved[i]
		if type(v) ~= "number" or v ~= v or v < 0 or v > total then
			return pool
		end
		counts[i] = math.floor(v)
		remaining += counts[i]
	end
	if remaining <= 0 or remaining > total then
		return pool
	end
	pool.counts = counts
	pool.remaining = remaining
	return pool
end

return PoolRules

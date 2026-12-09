--!strict
-- Variantes raras das bolinhas (v0.18.0): uma célula mutada vale mais na venda. O
-- multiplicador é no VALOR, nunca na contagem: 1 item coletado continua sendo 1 item
-- na mochila e na venda. A mutação é da CÉLULA: enquanto ela tiver itens, tudo que
-- sair dali vale x. Quando a célula esvazia, a mutação some. O escorrimento não cria
-- mutação: item que entra numa célula mutada vale x só enquanto estiver nela, porque
-- o valor é calculado na coleta, não no item. Módulo puro.

local Mutations = {}

export type Variant = { Id: string, Chance: number, Mult: number, Color: { number } }

function Mutations.new(config: any): any
	local M = {}
	local defs = config.Mutations
	local variants: { Variant } = defs.Variants

	function M.variant(id: string): Variant?
		for _, v in variants do
			if v.Id == id then
				return v
			end
		end
		return nil
	end

	local function count(mutations: { [number]: string }): number
		local n = 0
		for _ in mutations do
			n += 1
		end
		return n
	end

	local function maxCells(): number
		return defs.MaxCells or 12
	end

	-- Sorteia uma variante pelo peso da Chance (Festiva tem Chance 0 e nunca sai aqui).
	local function pickVariant(random: () -> number): Variant?
		local total = 0
		for _, v in variants do
			total += v.Chance
		end
		if total <= 0 then
			return nil
		end
		local at = random() * total
		for _, v in variants do
			at -= v.Chance
			if at < 0 then
				return v
			end
		end
		return variants[#variants]
	end

	-- Mutações iniciais de uma piscina nova: uma chance por célula ativa, na ordem da
	-- config (Dourada 1% e, se ela falhar, Arco-íris 0,2%). `random` em [0, 1); sem
	-- ele, math.random. Retorna { [célula] = variante }.
	function M.roll(active: { number }, random: (() -> number)?): { [number]: string }
		local roll: () -> number = random or math.random
		local out: { [number]: string } = {}
		for _, cell in active do
			if count(out) >= maxCells() then
				break
			end
			for _, v in variants do
				if v.Chance > 0 and roll() < v.Chance then
					out[cell] = v.Id
					break
				end
			end
		end
		return out
	end

	-- Uma célula nova mutada (o respawn do servidor): célula ativa com itens e sem
	-- mutação. Retorna (célula, variante) ou (nil, nil) quando não há onde mutar.
	function M.spawnOne(active: { number }, counts: { number }, mutations: { [number]: string }, random: (() -> number)?): (number?, string?)
		local roll: () -> number = random or math.random
		if count(mutations) >= maxCells() or #active == 0 then
			return nil, nil
		end
		for _ = 1, 20 do
			local cell = active[math.floor(roll() * #active) + 1]
			if counts[cell] > 0 and mutations[cell] == nil then
				local variant = pickVariant(roll)
				if variant then
					return cell, variant.Id
				end
				return nil, nil
			end
		end
		return nil, nil
	end

	-- Aplica `n` células Festiva (evento): células ativas com itens e sem mutação.
	-- Retorna as células aplicadas.
	function M.applyEvent(active: { number }, counts: { number }, mutations: { [number]: string }, n: number, random: (() -> number)?): { number }
		local roll: () -> number = random or math.random
		local applied: { number } = {}
		for _ = 1, n * 20 do
			if #applied >= n or count(mutations) >= maxCells() then
				break
			end
			local cell = active[math.floor(roll() * #active) + 1]
			if counts[cell] > 0 and mutations[cell] == nil then
				mutations[cell] = "Festiva"
				table.insert(applied, cell)
			end
		end
		return applied
	end

	-- Valor EXTRA (além do valor base) de `mutated` coletado: count * itemValue * (Mult - 1).
	function M.extraValue(mutated: { [string]: number }, itemValue: number): number
		local extra = 0
		for id, n in mutated do
			local v = M.variant(id)
			if v then
				extra += n * itemValue * (v.Mult - 1)
			end
		end
		return extra
	end

	-- Valor TOTAL mutado (para o jackpot): count * itemValue * Mult.
	function M.mutatedValue(mutated: { [string]: number }, itemValue: number): number
		local total = 0
		for id, n in mutated do
			local v = M.variant(id)
			if v then
				total += n * itemValue * v.Mult
			end
		end
		return total
	end

	-- A variante que mais valeu numa coleta (para o anúncio do jackpot), ou nil.
	function M.topMutated(mutated: { [string]: number }, itemValue: number): { variant: string, value: number }?
		local best: { variant: string, value: number }? = nil
		for id, n in mutated do
			local v = M.variant(id)
			if v then
				local value = n * itemValue * v.Mult
				if best == nil or value > best.value then
					best = { variant = id, value = value }
				end
			end
		end
		return best
	end

	-- Valida mutações salvas: só variantes conhecidas, células ativas com itens, teto.
	-- Aceita chave numérica ou string (o DataStore devolve número como string).
	function M.restore(saved: any, activeSet: { [number]: boolean }, counts: { number }): { [number]: string }
		local out: { [number]: string } = {}
		if type(saved) ~= "table" then
			return out
		end
		for cell, id in saved do
			if count(out) >= maxCells() then
				break
			end
			local cellNum = if type(cell) == "number"
				then cell
				elseif type(cell) == "string" then tonumber(cell)
				else nil
			if cellNum ~= nil and type(id) == "string" and M.variant(id)
				and activeSet[cellNum] and counts[cellNum] and counts[cellNum] > 0 then
				out[cellNum] = id
			end
		end
		return out
	end

	return M
end

return Mutations

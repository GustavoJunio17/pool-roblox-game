--!strict
-- Mutações das bolinhas (v0.18.0): valor, não contagem.
local Config = require("../../src/shared/Config/Game")
local GameRules = require("../../src/shared/Logic/GameRules")
local PoolRules = require("../../src/shared/Logic/PoolRules")
local PetRules = require("../../src/shared/Logic/PetRules")
local MetaRules = require("../../src/shared/Logic/MetaRules")
local StatueRules = require("../../src/shared/Logic/StatueRules")
local Mutations = require("../../src/shared/Logic/Mutations")
local SocialRules = require("../../src/shared/Logic/SocialRules")

local R = GameRules.new(Config, PoolRules, PetRules, MetaRules, StatueRules, Mutations, SocialRules)
local M = R.Mutations

local function seeded(seed: number): () -> number
	local s = seed
	return function()
		s = (s * 1103515245 + 12345) % 2147483648
		return s / 2147483648
	end
end

-- uma piscina com 1 célula só, para medir o valor exato da mutação
local function singleCellPool(variant: string, items: number): any
	local pool = PoolRules.new(28, Config.Pool.CellSize, items, "Quadrada", 1, 0)
	PoolRules.concentrate(pool, { 400 }) -- só a célula 400 tem itens
	pool.mutations = { [400] = variant }
	return pool
end

return function(test: (string, () -> ()) -> ())
	test("mutação nasce em poucas células, só em variante conhecida e com teto", function()
		local active = {}
		for i = 1, 784 do
			table.insert(active, i)
		end
		-- 200 piscinas de 100 células: Dourada ~1%, Arco-íris ~0,2%
		local gold, rainbow = 0, 0
		for seed = 1, 200 do
			local small = {}
			for i = 1, 100 do
				table.insert(small, i)
			end
			for _, variant in M.roll(small, seeded(seed)) do
				if variant == "Dourada" then
					gold += 1
				elseif variant == "Arco-íris" then
					rainbow += 1
				else
					error("variante desconhecida: " .. variant)
				end
			end
		end
		assert(gold >= 100 and gold <= 300, "Dourada: " .. gold .. " em 20000 chances")
		assert(rainbow >= 10 and rainbow <= 100, "Arco-íris: " .. rainbow .. " em 20000 chances")
		assert(rainbow < gold, "Arco-íris é mais rara que Dourada")
		-- o teto vale: nunca passa de MaxCells
		local rolled = M.roll(active, seeded(7))
		local n = 0
		for _ in rolled do
			n += 1
		end
		assert(n <= Config.Mutations.MaxCells, "mutações: " .. n)
		-- mesmo seed, mesmo sorteio
		local again = M.roll(active, seeded(7))
		for cell, variant in rolled do
			assert(again[cell] == variant)
		end
	end)

	test("coletar de célula mutada multiplica o VALOR, não a contagem", function()
		local s = R.newState()
		-- só a célula 400 tem itens, e ela é Dourada (x10)
		s.pool = singleCellPool("Dourada", 200)
		local x, z = PoolRules.cellCenter(s.pool, 400)
		local taken, _, top = R.collect(s, x, z, 1)
		assert(taken == 24, "coletou " .. taken)
		assert(s.carried == taken, "1 item coletado = 1 item na mochila")
		assert(s.carriedValue == 240, "24 itens Dourada x10 = 240, não " .. s.carriedValue)
		assert(top ~= nil and top.variant == "Dourada" and top.value == 240)
		-- Arco-íris (x50) no mesmo cenário
		s = R.newState()
		s.pool = singleCellPool("Arco-íris", 200)
		x, z = PoolRules.cellCenter(s.pool, 400)
		taken, _, top = R.collect(s, x, z, 1)
		assert(s.carriedValue == 24 * 50, "24 itens Arco-íris x50 = 1200, não " .. s.carriedValue)
		assert(top ~= nil and top.variant == "Arco-íris" and top.value == 1200)
	end)

	test("mutação some quando a célula esvazia", function()
		local pool = PoolRules.new(28, Config.Pool.CellSize, 8000, "Quadrada", 1, 0)
		local cell = pool.active[1]
		local x, z = PoolRules.cellCenter(pool, cell)
		pool.mutations = { [cell] = "Dourada" }
		local total = pool.counts[cell]
		local taken, _, mutated = PoolRules.collect(pool, x, z, 0, total, true)
		assert(taken == total and mutated.Dourada == total)
		assert(pool.mutations[cell] == nil, "a mutação sumiu com os últimos itens")
	end)

	test("respawn cria no máximo MaxCells e só em célula com itens", function()
		local pool = PoolRules.new(28, Config.Pool.CellSize, 8000, "Quadrada", 1, 0)
		pool.mutations = {}
		local cell, variant = M.spawnOne(pool.active, pool.counts, pool.mutations, seeded(3))
		assert(cell ~= nil and variant ~= nil)
		assert(pool.counts[cell] > 0 and pool.mutations[cell] == nil)
		-- no teto, não nasce mais nada
		for i = 1, Config.Mutations.MaxCells do
			pool.mutations[pool.active[i]] = "Dourada"
		end
		assert(M.spawnOne(pool.active, pool.counts, pool.mutations, seeded(3)) == nil)
	end)

	test("evento aplica Festiva em células com itens e sem mutação", function()
		local pool = PoolRules.new(28, Config.Pool.CellSize, 8000, "Quadrada", 1, 0)
		pool.mutations = { [pool.active[1]] = "Dourada" }
		local applied = M.applyEvent(pool.active, pool.counts, pool.mutations, 2, seeded(11))
		assert(#applied == 2, "aplicou " .. #applied)
		for _, cell in applied do
			assert(pool.mutations[cell] == "Festiva")
			assert(pool.counts[cell] > 0)
			assert(cell ~= pool.active[1], "não sobrescreve mutação que já existe")
		end
	end)

	test("mutações salvas voltam só se válidas; o resto some sem quebrar", function()
		local pool = PoolRules.new(28, Config.Pool.CellSize, 8000, "Quadrada", 1, 0)
		local activeSet: { [number]: boolean } = {}
		for _, cell in pool.active do
			activeSet[cell] = true
		end
		local cell = pool.active[5]
		pool.counts[cell] = 0 -- célula vazia: a mutação salva não volta
		local restored = M.restore({
			[pool.active[1]] = "Dourada",
			[cell] = "Dourada",
			[pool.active[2]] = "Inexistente",
			["3"] = "Arco-íris", -- chave string (DataStore) vale
		}, activeSet, pool.counts)
		assert(restored[pool.active[1]] == "Dourada")
		assert(restored[cell] == nil)
		assert(restored[pool.active[2]] == nil)
		assert(restored[3] == "Arco-íris")
		-- ida e volta pelo save (numa célula que tem itens, senão o restore descarta)
		local s = R.newState()
		local withItems = 0
		for _, cell in s.pool.active do
			if s.pool.counts[cell] > 0 then
				withItems = cell
				break
			end
		end
		assert(withItems > 0)
		s.pool.mutations = { [withItems] = "Dourada" }
		local back = R.deserialize(R.serialize(s))
		assert(back.pool.mutations[withItems] == "Dourada")
	end)

	test("sem o módulo de mutações, a coleta vale exatamente o valor base", function()
		local Plain = GameRules.new(Config, PoolRules, PetRules, MetaRules, StatueRules)
		local s = Plain.newState()
		s.pool = singleCellPool("Dourada", 200) -- a mutação está no dado, mas ninguém lê
		local x, z = PoolRules.cellCenter(s.pool, 400)
		local taken = Plain.collect(s, x, z, 1)
		assert(taken == 24 and s.carriedValue == 24, "sem mutação: 24 itens = 24 moedas")
	end)
end

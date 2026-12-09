--!strict
-- Jardim das Estátuas: drop, colocar/tirar, fusão, buffs, teto, rebirth e saves antigos.
local Config = require("../../src/shared/Config/Game")
local GameRules = require("../../src/shared/Logic/GameRules")
local PoolRules = require("../../src/shared/Logic/PoolRules")
local PetRules = require("../../src/shared/Logic/PetRules")
local MetaRules = require("../../src/shared/Logic/MetaRules")
local StatueRules = require("../../src/shared/Logic/StatueRules")

local R = GameRules.new(Config, PoolRules, PetRules, MetaRules, StatueRules)
local S = R.Statues

local function seqRng(values: { number }): () -> number
	local i = 0
	return function()
		i += 1
		return values[i] or 0
	end
end

local function close(a: number, b: number): boolean
	return math.abs(a - b) < 1e-6
end

return function(test: (string, () -> ()) -> ())
	test("chance de drop: 55% sem passe, 65% com o passe Colecionador", function()
		assert(close(S.dropChance(1, false), 0.55))
		assert(close(S.dropChance(1, true), 0.65))
		assert(close(S.dropChance(9, false), 0.55), "a fase melhora a raridade, não a chance")
	end)

	test("pesos de raridade começam 55/27/13/5 e melhoram com a fase, até o teto", function()
		local w1 = S.weights(1)
		assert(w1["Comum"] == 55 and w1["Raro"] == 27 and w1["Épico"] == 13 and w1["Lendário"] == 5)
		local w10 = S.weights(10)
		assert(close(w10["Lendário"], 7.7) and close(w10["Épico"], 14.8) and close(w10["Comum"], 50.5))
		assert(w10["Raro"] == 27)
		local w100 = S.weights(100)
		assert(w100["Lendário"] == 12 and w100["Épico"] == 20 and w100["Comum"] == 41)
		for _, w in { w1, w10, w100 } do
			local sum = 0
			for _, weight in w do
				sum += weight
			end
			assert(close(sum, 100))
		end
	end)

	test("rollDrop sorteia tipo e raridade, ou nada, conforme o rng", function()
		assert(S.rollDrop(1, false, function() return 0.99 end) == nil, "acima da chance não cai nada")
		local first = S.rollDrop(1, false, seqRng({ 0.1, 0.0, 0.0 }))
		assert(first and first.id == "Coletor" and first.rarity == "Comum" and first.grade == 0)
		local rare = S.rollDrop(1, false, seqRng({ 0.1, 0.60, 0.5 }))
		assert(rare and rare.id == "Sorte" and rare.rarity == "Raro" and rare.grade == 0)
		local legendary = S.rollDrop(1, false, seqRng({ 0.1, 0.96, 0.99 }))
		assert(legendary and legendary.rarity == "Lendário")
	end)

	test("chaves, títulos e validade", function()
		assert(S.key("Coletor", "Lendário", 0) == "Coletor:Lendário:0")
		local id, rarity, grade = S.parse("Moeda:Épico:1")
		assert(id == "Moeda" and rarity == "Épico" and grade == 1)
		assert(S.valid("Coletor:Lendário:0") and S.valid("Pet:Comum:2"))
		assert(not S.valid("Coletor:Lendário:3") and not S.valid("Nada:Comum:0") and not S.valid("Coletor:Comum"))
		assert(S.title("Coletor:Lendário:1") == "Coletor Lendário Dourada")
		assert(S.title("Moeda:Comum:0") == "Moeda Comum")
	end)

	test("inventário: soma, conta e tira, sem ficar negativo", function()
		local inv = S.newInventory()
		assert(S.count(inv, "Coletor:Comum:0") == 0)
		assert(S.add(inv, "Coletor", "Comum", 0) and S.count(inv, "Coletor:Comum:0") == 1)
		S.add(inv, "Coletor", "Comum", 0)
		assert(S.count(inv, "Coletor:Comum:0") == 2)
		assert(not S.add(inv, "Nada", "Comum", 0))
		assert(S.remove(inv, "Coletor:Comum:0", 1) and S.count(inv, "Coletor:Comum:0") == 1)
		assert(not S.remove(inv, "Coletor:Comum:0", 2) and S.count(inv, "Coletor:Comum:0") == 1)
		assert(S.remove(inv, "Coletor:Comum:0", 1) and S.count(inv, "Coletor:Comum:0") == 0)
	end)

	test("colocar e tirar do pedestal", function()
		local inv = S.newInventory()
		local pedestals = S.newPedestals(6)
		S.add(inv, "Moeda", "Raro", 0)
		assert(not S.place(inv, pedestals, "Moeda:Raro:0", 0))
		assert(not S.place(inv, pedestals, "Moeda:Raro:0", 7))
		assert(not S.place(inv, pedestals, "Coletor:Comum:0", 1), "não tem no inventário")
		assert(S.place(inv, pedestals, "Moeda:Raro:0", 1))
		assert(pedestals[1] == "Moeda:Raro:0" and S.count(inv, "Moeda:Raro:0") == 0)
		assert(not S.place(inv, pedestals, "Moeda:Raro:0", 1), "pedestal ocupado")
		assert(S.take(pedestals, 1) == "Moeda:Raro:0" and pedestals[1] == "")
		assert(S.take(pedestals, 1) == nil)
		assert(S.take(pedestals, 9) == nil)
	end)

	test("fusão: 3 iguais viram 1 do grau acima, até Arco-íris", function()
		local inv = S.newInventory()
		for _ = 1, 3 do
			S.add(inv, "Coletor", "Comum", 0)
		end
		local ok, result = S.fuse(inv, "Coletor:Comum:0")
		assert(ok and result == "Coletor:Comum:1")
		assert(S.count(inv, "Coletor:Comum:0") == 0 and S.count(inv, "Coletor:Comum:1") == 1)
		assert(not S.fuse(inv, "Coletor:Comum:1"), "só 1 dourada, precisa de 3")
		for _ = 1, 2 do
			S.add(inv, "Coletor", "Comum", 1)
		end
		local ok2, result2 = S.fuse(inv, "Coletor:Comum:1")
		assert(ok2 and result2 == "Coletor:Comum:2")
		assert(not S.fuse(inv, "Coletor:Comum:2"), "Arco-íris não funde")
		assert(not S.fuse(inv, "Moeda:Comum:0"), "não tem no inventário")
	end)

	test("buffs somam só os pedestais, com base x raridade x grau", function()
		local empty = S.newPedestals(6)
		local buffs = S.buffs(empty)
		assert(buffs.Collector == 0 and buffs.Range == 0)
		-- só no inventário não vale
		local inv = S.newInventory()
		S.add(inv, "Coletor", "Comum", 0)
		assert(S.buffs(empty).Collector == 0)
		local one = { "Coletor:Comum:0", "", "", "", "", "" }
		assert(close(S.buffs(one).Collector, 0.08))
		local golden = { "Coletor:Lendário:1", "", "", "", "", "" }
		assert(close(S.buffs(golden).Collector, 0.08 * 5 * 2.2))
		local mixed = { "Coletor:Comum:0", "Moeda:Épico:0", "Alcance:Raro:0", "", "", "" }
		local got = S.buffs(mixed)
		assert(close(got.Collector, 0.08) and close(got.Sell, 0.08 * 3) and close(got.Range, 0.5 * 1.8))
	end)

	test("teto: +200% por tipo, Alcance +6 studs", function()
		local full: { string } = {}
		for _ = 1, 8 do
			table.insert(full, "Coletor:Lendário:2")
		end
		assert(close(S.buffs(full).Collector, 2))
		local reach: { string } = {}
		for _ = 1, 8 do
			table.insert(reach, "Alcance:Lendário:2")
		end
		assert(close(S.buffs(reach).Range, 6))
	end)

	test("pedestais: 6 iniciais, 7 com o passe, nunca mais que 8", function()
		local s = R.newState()
		assert(R.statueSlots(s) == 6)
		S.add(s.statues, "Coletor", "Comum", 0)
		assert(not R.placeStatue(s, "Coletor:Comum:0", 7), "sem passe, o 7º não abre")
		s.passes.Collector = true
		assert(R.statueSlots(s) == 7)
		assert(R.placeStatue(s, "Coletor:Comum:0", 7))
		assert(R.takeStatue(s, 7))
		assert(S.count(s.statues, "Coletor:Comum:0") == 1, "tirar devolve ao inventário")
		assert(not R.takeStatue(s, 7))
	end)

	test("buffs entram em coleta, venda, mochila, alcance, sorte, velocidade e limpeza", function()
		local s = R.newState(true) -- fase 1 cheia (sem a piscina de treino)
		local baseCollector = R.stat(s, "Collector")
		S.add(s.statues, "Coletor", "Comum", 0)
		assert(R.placeStatue(s, "Coletor:Comum:0", 1))
		assert(close(R.stat(s, "Collector"), baseCollector * 1.08))
		S.add(s.statues, "Moeda", "Comum", 0)
		R.placeStatue(s, "Moeda:Comum:0", 2)
		s.carried, s.carriedValue = 100, 100
		assert(R.sell(s) == 108)
		S.add(s.statues, "Mochila", "Comum", 0)
		R.placeStatue(s, "Mochila:Comum:0", 3)
		assert(math.floor(R.stat(s, "Backpack")) == 165, "Mochila 150 + 10% da estátua")
		S.add(s.statues, "Alcance", "Comum", 0)
		R.placeStatue(s, "Alcance:Comum:0", 4)
		assert(close(R.stat(s, "Range"), 3.5))
		S.add(s.statues, "Sorte", "Comum", 0)
		R.placeStatue(s, "Sorte:Comum:0", 5)
		assert(close(R.luck(s), 1.1))
		S.add(s.statues, "Velocidade", "Comum", 0)
		R.placeStatue(s, "Velocidade:Comum:0", 6)
		assert(close(R.stat(s, "Speed"), 18 * 1.05))
		-- Tesouro no 7º pedestal não entra sem o passe
		S.add(s.statues, "Tesouro", "Comum", 0)
		assert(not R.placeStatue(s, "Tesouro:Comum:0", 7))
		s.passes.Collector = true
		assert(R.placeStatue(s, "Tesouro:Comum:0", 7))
		s.pool.remaining = 0
		local clear = R.tryAdvance(s, function() return 0.99 end)
		assert(clear and clear.bonus == 2200 and clear.statue == nil, "bônus 2000 + 10% do Tesouro")
	end)

	test("estátua Pet aumenta a força e o XP dos pets", function()
		local function withPet(statue: boolean): (number, number)
			local s = R.newState(true) -- fase 1 cheia (sem a piscina de treino)
			s.gems = 100
			assert(R.hatch(s, "Praia", 0.1))
			local key = s.equipped[1]
			assert(key == "Patinho:0")
			if statue then
				S.add(s.statues, "Pet", "Comum", 0)
				R.placeStatue(s, "Pet:Comum:0", 1)
			end
			local after = R.petBonus(s).helper
			-- a fase 1 é Quadrada cheia: o centro (0,0) é ativo, coleta-se no meio da piscina
			local cell = s.pool.active[math.floor(#s.pool.active / 2)]
			local x, z = PoolRules.cellCenter(s.pool, cell)
			R.collect(s, x, z, 1)
			return after, s.pets[key].xp
		end
		local plain, xpPlain = withPet(false)
		local buffed, xpBuffed = withPet(true)
		assert(close(plain, 0.06) and close(buffed, 0.06 * 1.08))
		-- 1 s a 24 bolinhas/s (Coletor 6 / 0,25 s): 24 de XP sem estátua, +8% com ela
		assert(close(xpPlain, 24) and close(xpBuffed, 24 * 1.08))
	end)

	test("limpar a piscina pode dar estátua (sorteio no servidor)", function()
		local s = R.newState(true) -- fase 1 cheia (sem a piscina de treino)
		s.pool.remaining = 0
		local with = R.tryAdvance(s, seqRng({ 0.1, 0.0, 0.0 }))
		assert(with and with.statue and with.statue.id == "Coletor" and with.statue.rarity == "Comum")
		assert(S.count(s.statues, "Coletor:Comum:0") == 1)
		local s2 = R.newState(true)
		s2.pool.remaining = 0
		local without = R.tryAdvance(s2, function() return 0.99 end)
		assert(without and without.statue == nil and next(s2.statues) == nil)
	end)

	test("estátuas não zeram no rebirth", function()
		local s = R.newState()
		S.add(s.statues, "Coletor", "Comum", 0)
		S.add(s.statues, "Moeda", "Raro", 1)
		R.placeStatue(s, "Coletor:Comum:0", 1)
		R.placeStatue(s, "Moeda:Raro:1", 2)
		s.coins, s.upgrades.Collector = 5000, 5
		s.phase = R.rebirthPhase(0)
		assert(R.rebirth(s))
		assert(s.coins == 0 and s.upgrades.Collector == nil and s.phase == 1)
		assert(S.count(s.statues, "Moeda:Raro:1") == 0, "a do pedestal não volta ao inventário")
		assert(s.pedestals[1] == "Coletor:Comum:0" and s.pedestals[2] == "Moeda:Raro:1")
		assert(R.statueBuffs(s).Collector > 0, "o buff continua depois do rebirth")
	end)

	test("save antigo (v1) com base é ignorado sem quebrar; v2 salva as estátuas", function()
		local old = R.deserialize({ version = 1, coins = 10, buildings = { Plant = 3, Statue = 2 },
			baseColor = 2, bank = 100, lastSeen = 5 })
		assert(old.coins == 10 and next(old.statues) == nil)
		for _, key in old.pedestals do
			assert(key == "")
		end
		local s = R.newState()
		S.add(s.statues, "Sorte", "Épico", 2)
		R.placeStatue(s, "Sorte:Épico:2", 3)
		local data = R.serialize(s)
		assert(data.version == 2 and data.buildings == nil and data.bank == nil)
		local back = R.deserialize(data)
		assert(back.pedestals[3] == "Sorte:Épico:2" and S.count(back.statues, "Sorte:Épico:2") == 0)
		local bad = R.deserialize({ statues = { ["Coletor:Comum:0"] = 2, ["Nada:Comum:0"] = 5, ["Coletor:Comum:0x"] = 1 },
			pedestals = { "Coletor:Lendário:0", "Ruim", "", "" } })
		assert(S.count(bad.statues, "Coletor:Comum:0") == 2 and bad.statues["Nada:Comum:0"] == nil)
		assert(bad.pedestals[1] == "Coletor:Lendário:0" and bad.pedestals[2] == "")
	end)
end

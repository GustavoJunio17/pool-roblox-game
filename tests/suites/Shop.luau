--!strict
local Config = require("../../src/shared/Config/Game")
local GameRules = require("../../src/shared/Logic/GameRules")
local PoolRules = require("../../src/shared/Logic/PoolRules")
local PetRules = require("../../src/shared/Logic/PetRules")
local MetaRules = require("../../src/shared/Logic/MetaRules")
local StatueRules = require("../../src/shared/Logic/StatueRules")

local R = GameRules.new(Config, PoolRules, PetRules, MetaRules, StatueRules)
local S = R.Statues -- instância real de StatueRules (chave "Id:Raridade:Grau")

return function(test: (string, () -> ()) -> ())
	test("Mochilona dobra a capacidade", function()
		local s = R.newState()
		local before = R.freeSpace(s)
		s.passes.Backpack = true
		assert(R.freeSpace(s) == before * Config.Shop.BackpackMultiplier)
	end)

	test("Venda em dobro paga o dobro", function()
		local normal, paid = R.newState(), R.newState()
		paid.passes.Sell = true
		for _, s in { normal, paid } do
			s.carried = 10
			s.carriedValue = 10
		end
		assert(R.sell(paid) == 2 * R.sell(normal))
	end)

	test("Pet extra equipa mais um", function()
		local s = R.newState()
		s.pets["Patinho:0"] = { n = 10, xp = 0 }
		R.Pets.equipBest(s.pets, s.equipped, R.petSlots(s))
		assert(#s.equipped == Config.Pets.MaxEquipped)
		s.passes.PetSlot = true
		R.Pets.equipBest(s.pets, s.equipped, R.petSlots(s))
		assert(#s.equipped == Config.Pets.MaxEquipped + 1)
	end)

	test("quem usa passe não marca tempo no ranking", function()
		for _, paid in { false, true } do
			local s = R.newState(true) -- fase 1 cheia (sem a piscina de treino)
			if paid then
				s.passes.Sell = true
			end
			s.phaseTime = 200
			PoolRules.collect(s.pool, 0, 0, 0, s.pool.total, true)
			local clear = R.tryAdvance(s)
			assert(clear and clear.assisted == paid)
			assert(s.bestTime == (if paid then 0 else 200))
		end
	end)

	test("passe não vai para o salvamento e continua no rebirth", function()
		local s = R.newState()
		s.passes.Backpack = true
		assert(R.serialize(s).passes == nil)
		assert(next(R.deserialize(R.serialize(s)).passes) == nil)
		s.phase = R.rebirthPhase(0)
		assert(R.rebirth(s) and s.passes.Backpack)
	end)

	test("Turbo suga o dobro, VIP aumenta a venda e libera o visual", function()
		local s = R.newState()
		local base = R.stat(s, "Collector")
		local ok, reason = R.Meta.useCosmetic(s, "SkinDiamond")
		assert(not ok and reason == "NeedVip")
		s.passes.Turbo, s.passes.Vip = true, true
		assert(R.stat(s, "Collector") == base * 2)
		s.carried, s.carriedValue = 100, 100
		assert(R.sell(s) == 125)
		assert(R.Meta.useCosmetic(s, "SkinDiamond") and R.Meta.useCosmetic(s, "TrailDiamond"))
		assert(R.deserialize(R.serialize(s)).skin == "SkinDiamond")
	end)

	test("produto pago é entregue uma vez só por compra, e fica salvo", function()
		local s = R.newState()
		assert(R.grantProduct(s, "CoinsSmall", "a"))
		local once = s.coins
		assert(once == 3 * R.phaseItems(1) * R.itemValue(1, 0) and s.paid)
		assert(not R.grantProduct(s, "CoinsSmall", "a") and s.coins == once)
		local loaded = R.deserialize(R.serialize(s))
		assert(loaded.paid and not R.grantProduct(loaded, "CoinsSmall", "a"))
		assert(R.grantProduct(loaded, "CoinsSmall", "b") and loaded.coins == once * 2)
		assert(not R.grantProduct(loaded, "Falso", "c"))
	end)

	test("festa e pet pagos entregam o que prometem, sem gemas", function()
		local s = R.newState()
		R.grantProduct(s, "Party", "p")
		assert(s.boosts.Coins == 1800 and s.boosts.Turbo == 1800 and s.boosts.Bag == 1800 and not s.boosts.Luck)
		R.grantProduct(s, "PetDragon", "d")
		assert(s.pets["Dragão:0"].n == 1 and s.equipped[1] == "Dragão:0" and s.gems == 0)
	end)

	test("quem comprou produto não marca tempo no ranking", function()
		local s = R.newState(true) -- fase 1 cheia (sem a piscina de treino)
		R.grantProduct(s, "CoinsSmall", "a")
		s.phaseTime = 200
		PoolRules.collect(s.pool, 0, 0, 0, s.pool.total, true)
		local clear = R.tryAdvance(s)
		assert(clear and clear.assisted and s.bestTime == 0)
	end)

	test("passe Colecionador chega ao estado e tira do ranking", function()
		local s = R.newState(true) -- fase 1 cheia (sem a piscina de treino)
		assert(not R.hasPass(s, "Collector"))
		s.passes.Collector = true
		assert(R.hasPass(s, "Collector"))
		s.phaseTime = 200
		PoolRules.collect(s.pool, 0, 0, 0, s.pool.total, true)
		local clear = R.tryAdvance(s)
		assert(clear and clear.assisted and s.bestTime == 0)
	end)

	test("produto de estátua entrega 1 lendária garantida, uma vez só, e fica salvo", function()
		local s = R.newState(true) -- fase 1 cheia (sem a piscina de treino)
		assert(R.grantProduct(s, "StatueLegendaryCollector", "s1"))
		assert(S.count(s.statues, "Coletor:Lendário:0") == 1 and s.paid)
		assert(not R.grantProduct(s, "StatueLegendaryCollector", "s1"))
		assert(S.count(s.statues, "Coletor:Lendário:0") == 1)
		assert(R.grantProduct(s, "StatueLegendaryCollector", "s2"))
		assert(S.count(s.statues, "Coletor:Lendário:0") == 2)
		local loaded = R.deserialize(R.serialize(s))
		assert(S.count(loaded.statues, "Coletor:Lendário:0") == 2)
		assert(not R.grantProduct(loaded, "StatueLegendaryCollector", "s1"))
		s.phaseTime = 200
		PoolRules.collect(s.pool, 0, 0, 0, s.pool.total, true)
		local clear = R.tryAdvance(s)
		assert(clear and clear.assisted and s.bestTime == 0)
	end)

	test("sem StatueRules ligado, a estátua fica pendente sem quebrar a compra", function()
		local plain = GameRules.new(Config, PoolRules, PetRules, MetaRules)
		local s = plain.newState()
		assert(plain.grantProduct(s, "StatueLegendaryCollector", "p1"))
		assert(s.paid and #s.pendingStatues == 1)
		assert(s.pendingStatues[1].id == "Coletor" and s.pendingStatues[1].rarity == "Lendário")
		assert(plain.deliverPendingStatues(s) == 0) -- sem o módulo, continua pendente
		local loaded = plain.deserialize(plain.serialize(s))
		assert(#loaded.pendingStatues == 1)
	end)

	test("produtos têm nomes únicos e apontam para coisas que existem", function()
		local seen: { [string]: boolean } = {}
		for _, product in Config.Shop.Products do
			assert(not seen[product.Id], product.Id)
			seen[product.Id] = true
			local item = product :: any
			assert(item.Pools or item.Boosts or item.Pet or item.Statue, product.Id)
			if item.Pet then
				assert(R.Pets.definition(item.Pet), item.Pet)
			end
			if item.Statue then
				assert(type(item.Statue.Id) == "string" and item.Statue.Id ~= "", product.Id)
				assert(type(item.Statue.Rarity) == "string" and type(item.Statue.Grade) == "number", product.Id)
			end
		end
	end)

	test("passes têm nomes únicos e a regra de cada um existe", function()
		-- SeasonPass (v0.19.0): a regra vive no SeasonPassService, que lê
		-- state.passes.SeasonPass na hora do resgate do track premium.
		local known = { Backpack = true, Sell = true, PetSlot = true, Turbo = true, Vip = true, Collector = true, SeasonPass = true }
		local seen: { [string]: boolean } = {}
		for _, pass in Config.Shop.Passes do
			assert(known[pass.Id] and not seen[pass.Id], pass.Id)
			seen[pass.Id] = true
		end
	end)
end

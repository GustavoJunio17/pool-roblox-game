--!strict
-- Pets, ovos e itens raros.
local Config = require("../../src/shared/Config/Game")
local GameRules = require("../../src/shared/Logic/GameRules")
local PoolRules = require("../../src/shared/Logic/PoolRules")
local PetRules = require("../../src/shared/Logic/PetRules")
local MetaRules = require("../../src/shared/Logic/MetaRules")
local StatueRules = require("../../src/shared/Logic/StatueRules")

local R = GameRules.new(Config, PoolRules, PetRules, MetaRules, StatueRules)
local P = R.Pets

local function fixed(v: number): () -> number
	return function()
		return v
	end
end

return function(test: (string, () -> ()) -> ())
	test("cada ovo soma 100% e o sorteio respeita as chances", function()
		for _, egg in Config.Pets.Eggs do
			local total = 0
			for _, option in egg.Pets do
				assert(P.definition(option.Id), option.Id)
				total += option.Chance
			end
			assert(total == 100, egg.Id)
			local counts: { [string]: number } = {}
			for i = 0, 999 do
				local id = P.roll(egg, (i + 0.5) / 1000)
				counts[id] = (counts[id] or 0) + 1
			end
			for _, option in egg.Pets do
				assert(counts[option.Id] == option.Chance * 10, option.Id)
			end
		end
	end)

	test("ovo cobra gemas, recusa sem saldo e o pet entra na vaga livre", function()
		local s = R.newState()
		assert(R.hatch(s, "Praia", 0) == nil and R.hatch(s, "Falso", 0) == nil)
		s.gems = 13
		assert(R.hatch(s, "Praia", 0) == "Patinho:0" and s.gems == 3)
		assert(s.pets["Patinho:0"].n == 1 and s.equipped[1] == "Patinho:0")
	end)

	test("equipar respeita vagas e quantidade; melhores escolhem os fortes", function()
		local s = R.newState()
		P.add(s.pets, "Patinho:0")
		P.add(s.pets, "Dragão:0")
		assert(P.equip(s.pets, s.equipped, "Patinho:0", 3))
		assert(not P.equip(s.pets, s.equipped, "Patinho:0", 3), "só tem um")
		assert(P.unequip(s.equipped, "Patinho:0") and #s.equipped == 0)
		P.equipBest(s.pets, s.equipped, 1)
		assert(#s.equipped == 1 and s.equipped[1] == "Dragão:0")
	end)

	test("três iguais viram um dourado mais forte", function()
		local s = R.newState()
		for _ = 1, 4 do
			P.add(s.pets, "Polvo:0")
		end
		P.equipBest(s.pets, s.equipped, 3)
		assert(P.fuse(s.pets, s.equipped, "Polvo:0", 3) == "Polvo:1")
		assert(s.pets["Polvo:0"].n == 1 and s.pets["Polvo:1"].n == 1)
		assert(table.find(s.equipped, "Polvo:1") and #s.equipped == 2)
		assert(P.power("Polvo:1", 0) > 2 * P.power("Polvo:0", 0))
		assert(P.fuse(s.pets, s.equipped, "Polvo:0", 3) == nil)
		s.pets["Polvo:2"] = { n = 3, xp = 0 }
		assert(P.fuse(s.pets, s.equipped, "Polvo:2", 3) == nil, "não existe grau acima do arco-íris")
	end)

	test("pets sobem de nível coletando, até o máximo", function()
		local s = R.newState()
		P.add(s.pets, "Patinho:0")
		P.equipBest(s.pets, s.equipped, 3)
		assert(P.level(0) == 1)
		P.train(s.pets, s.equipped, Config.Pets.XpBase)
		assert(P.level(s.pets["Patinho:0"].xp) == 2)
		assert(P.level(1e12) == Config.Pets.MaxLevel)
		local before = s.pets["Patinho:0"].xp
		-- a fase 1 é Quadrada cheia: o centro (0,0) é ativo
		local x, z = PoolRules.cellCenter(s.pool, s.pool.active[1])
		R.collect(s, x, z, 1)
		assert(s.pets["Patinho:0"].xp > before)
	end)

	test("pets coletam sozinhos e aumentam a venda", function()
		local s = R.newState()
		assert(R.helperCollect(s, 1, fixed(0.5)) == 0)
		P.add(s.pets, "Dragão:0")
		P.equipBest(s.pets, s.equipped, 3)
		local taken = R.helperCollect(s, 10, fixed(0.5))
		-- Dragão:0 ajuda 40% da taxa de 24/s (Coletor 6 / 0,25 s): 24 x 0,4 x 10 = 96
		assert(taken == 96 and s.carried == taken and s.pool.remaining == s.pool.total - taken)
		assert(R.sell(s) >= math.floor(taken * 1.6))
		s.carried = math.floor(R.stat(s, "Backpack"))
		assert(R.helperCollect(s, 10, fixed(0.5)) == 0, "mochila cheia")
	end)

	test("raros aparecem uma vez por piscina e só são pegos de perto", function()
		local s = R.newState()
		R.fillRares(s, fixed(0.5))
		assert(#s.rares == Config.Rares.MaxPerPool and not R.spawnRare(s, fixed(0.5)))
		local x, z = PoolRules.cellCenter(s.pool, s.rares[1].cell)
		assert(#R.grabRares(s, 100, 100) == 0)
		local got = R.grabRares(s, x, z)
		assert(#got == Config.Rares.MaxPerPool and s.gems == Config.Rares.MaxPerPool)
		R.fillRares(s, fixed(0.5))
		assert(#s.rares == 0, "não reaparecem todos na mesma piscina")
	end)

	test("gemas e pets sobrevivem ao rebirth e ao salvamento; formato antigo é aceito", function()
		local s = R.newState()
		s.gems = 7
		P.add(s.pets, "Polvo:1", 500)
		P.equipBest(s.pets, s.equipped, 3)
		s.phase = R.rebirthPhase(0)
		assert(R.rebirth(s) and s.gems == 7 and s.pets["Polvo:1"].n == 1)
		R.fillRares(s, fixed(0.99))
		local loaded = R.deserialize(R.serialize(s))
		assert(loaded.gems == 7 and loaded.pets["Polvo:1"].xp == 500 and loaded.equipped[1] == "Polvo:1")
		assert(#loaded.rares == #s.rares and not loaded.needsRares)
		local old = R.deserialize({ pets = { Polvo = 2 } })
		assert(old.pets["Polvo:0"].n == 2 and #old.equipped == 2)
		local bad = R.deserialize({ gems = -1, pets = { Hack = 5, ["Polvo:9"] = 1 }, equipped = { "Hack:0" },
			rares = { { cell = 9999, kind = "Gem" }, 3 } })
		assert(bad.gems == 0 and next(bad.pets) == nil and #bad.equipped == 0 and #bad.rares == 0)
	end)
end

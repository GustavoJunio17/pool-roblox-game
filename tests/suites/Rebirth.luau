--!strict
-- Rebirth mais cedo e com desbloqueio (v0.18.0): fase 3, não 5.
local Config = require("../../src/shared/Config/Game")
local GameRules = require("../../src/shared/Logic/GameRules")
local PoolRules = require("../../src/shared/Logic/PoolRules")
local PetRules = require("../../src/shared/Logic/PetRules")
local MetaRules = require("../../src/shared/Logic/MetaRules")
local StatueRules = require("../../src/shared/Logic/StatueRules")
local Mutations = require("../../src/shared/Logic/Mutations")
local SocialRules = require("../../src/shared/Logic/SocialRules")

local R = GameRules.new(Config, PoolRules, PetRules, MetaRules, StatueRules, Mutations, SocialRules)

local function seeded(seed: number): () -> number
	local s = seed
	return function()
		s = (s * 1103515245 + 12345) % 2147483648
		return s / 2147483648
	end
end

local function hasUnlock(unlocks: { { Id: string } }, id: string): boolean
	for _, u in unlocks do
		if u.Id == id then
			return true
		end
	end
	return false
end

local function close(a: number, b: number): boolean
	return math.abs(a - b) < 1e-9
end

return function(test: (string, () -> ()) -> ())
	test("primeiro rebirth é na fase 3, depois 5, 7, 9...", function()
		assert(R.rebirthPhase(0) == 3)
		assert(R.rebirthPhase(1) == 5)
		assert(R.rebirthPhase(2) == 7)
		local s = R.newState()
		s.phase = 2
		assert(not R.rebirth(s), "fase 2 não dá rebirth")
		s.phase = 3
		assert(R.rebirth(s))
		assert(s.rebirths == 1 and s.phase == 1)
	end)

	test("cada rebirth dá um desbloqueio novo: pedestal, vaga, coletor...", function()
		local s = R.newState()
		assert(R.statueSlots(s) == 6 and R.petSlots(s) == 3)
		s.phase = R.rebirthPhase(0)
		assert(R.rebirth(s))
		assert(hasUnlock(R.rebirthUnlocks(s), "Pedestal"), "rebirth 1: +1 pedestal")
		assert(R.statueSlots(s) == 7)
		s.phase = R.rebirthPhase(1)
		assert(R.rebirth(s))
		assert(hasUnlock(R.rebirthUnlocks(s), "PetSlot"), "rebirth 2: +1 vaga de pet")
		assert(R.petSlots(s) == 4)
		s.phase = R.rebirthPhase(2)
		assert(R.rebirth(s))
		assert(hasUnlock(R.rebirthUnlocks(s), "AutoCollector"), "rebirth 3: coletor automático")
		assert(close(R.autoCollectorRate(s.rebirths), 0.10))
		s.phase = R.rebirthPhase(3)
		assert(R.rebirth(s))
		assert(hasUnlock(R.rebirthUnlocks(s), "Pedestal"), "rebirth 4: +1 pedestal")
		assert(R.statueSlots(s) == 8, "o jardim tem 8 lugares: é o teto")
		s.phase = R.rebirthPhase(4)
		assert(R.rebirth(s))
		assert(hasUnlock(R.rebirthUnlocks(s), "PetSlot"), "rebirth 5: +1 vaga de pet")
		assert(R.petSlots(s) == 5)
	end)

	test("com o passe Colecionador, o pedestal do rebirth 4 não some: vira +5% no coletor", function()
		local s = R.newState()
		s.passes.Collector = true
		assert(R.statueSlots(s) == 7)
		s.phase = R.rebirthPhase(0)
		assert(R.rebirth(s))
		assert(R.statueSlots(s) == 8, "passe + rebirth 1 já chegam no teto")
		s.phase = R.rebirthPhase(1)
		assert(R.rebirth(s))
		s.phase = R.rebirthPhase(2)
		assert(R.rebirth(s))
		assert(close(R.autoCollectorRate(s.rebirths), 0.10))
		s.phase = R.rebirthPhase(3)
		assert(R.rebirth(s))
		assert(R.statueSlots(s) == 8)
		local unlocks = R.rebirthUnlocks(s)
		assert(not hasUnlock(unlocks, "Pedestal"), "o pedestal já estava no teto")
		assert(hasUnlock(unlocks, "AutoCollector"), "mas o coletor melhora +5%")
		assert(close(R.autoCollectorRate(s.rebirths), 0.15))
	end)

	test("coletor automático: 10% no 3º rebirth, +5pp por rebirth, teto 25%", function()
		assert(close(R.autoCollectorRate(0), 0))
		assert(close(R.autoCollectorRate(1), 0))
		assert(close(R.autoCollectorRate(2), 0))
		assert(close(R.autoCollectorRate(3), 0.10))
		assert(close(R.autoCollectorRate(4), 0.15))
		assert(close(R.autoCollectorRate(5), 0.20))
		assert(close(R.autoCollectorRate(6), 0.25))
		assert(close(R.autoCollectorRate(10), 0.25))
	end)

	test("coletor automático coleta sozinho mesmo parado; sem rebirth, nada", function()
		local s = R.newState()
		assert(R.autoCollect(s, 1, seeded(5)) == 0)
		s.rebirths = 3
		-- o ritmo já inclui o bônus de rebirth: 6 x 1,75 / 0,25 s = 42/s; 10% = 4,2
		local taken, _ = R.autoCollect(s, 1, seeded(5))
		assert(taken == 4, "10% de 42/s por 1s = 4 itens, não " .. taken)
		assert(s.carried == 4)
		-- mochila cheia: não coleta
		s.carried = math.floor(R.stat(s, "Backpack"))
		assert(R.autoCollect(s, 1, seeded(5)) == 0)
	end)

	test("rebirth mantém pets, gemas e estátuas e nunca volta para a piscina de treino", function()
		local s = R.newState()
		assert(s.tutorialPool == true)
		R.Pets.add(s.pets, "Patinho:0")
		s.gems = 40
		s.phase = R.rebirthPhase(0)
		assert(R.rebirth(s))
		assert(s.tutorialPool == false)
		assert(s.pool.total == R.phaseItems(1))
		assert(s.pets["Patinho:0"] ~= nil and s.gems == 40)
	end)
end

--!strict
-- Fase 5: medalhas, agenda de eventos e corrida.
local Config = require("../../src/shared/Config/Game")
local CompetitionRules = require("../../src/shared/Logic/CompetitionRules")
local GameRules = require("../../src/shared/Logic/GameRules")
local PoolRules = require("../../src/shared/Logic/PoolRules")
local PetRules = require("../../src/shared/Logic/PetRules")
local MetaRules = require("../../src/shared/Logic/MetaRules")
local StatueRules = require("../../src/shared/Logic/StatueRules")

local R = GameRules.new(Config, PoolRules, PetRules, MetaRules, StatueRules)

local function finish(s: GameRules.State, seconds: number)
	s.phaseTime = seconds
	PoolRules.collect(s.pool, 0, 0, 0, s.pool.total, true)
	local clear = R.tryAdvance(s)
	assert(clear)
	return clear
end

return function(test: (string, () -> ()) -> ())
	test("medalha depende do tempo e soma bônus", function()
		local fast = finish(R.newState(true), 150)
		assert(fast.medal == "Ouro" and fast.medalBonus == fast.bonus)
		assert(finish(R.newState(true), 200).medal == "Prata")
		assert(finish(R.newState(true), 350).medal == "Bronze")
		local slow = finish(R.newState(true), 5000)
		assert(slow.medal == nil and slow.medalBonus == 0)
	end)

	test("medalha respeita os limites exatos (180/270/420)", function()
		assert(finish(R.newState(true), 180).medal == "Ouro")
		assert(finish(R.newState(true), 181).medal == "Prata")
		assert(finish(R.newState(true), 270).medal == "Prata")
		assert(finish(R.newState(true), 271).medal == "Bronze")
		assert(finish(R.newState(true), 420).medal == "Bronze")
		assert(finish(R.newState(true), 421).medal == nil)
	end)

	test("o melhor tempo da fase 1 só melhora e o cronômetro zera", function()
		local s = R.newState(true) -- fase 1 cheia (sem a piscina de treino)
		finish(s, 200)
		assert(s.bestTime == 200 and s.phaseTime == 0)
		finish(s, 50) -- fase 2 não conta
		assert(s.bestTime == 200)
		s.phase = R.rebirthPhase(0)
		s.phaseTime = 33
		assert(R.rebirth(s) and s.phaseTime == 0)
		finish(s, 300)
		assert(s.bestTime == 200)
		local loaded = R.deserialize(R.serialize(s))
		assert(loaded.bestTime == 200)
	end)

	test("piscina começada antes das medalhas não ganha medalha", function()
		local s = R.newState(true) -- fase 1 cheia (sem a piscina de treino)
		-- a fase 1 é Quadrada cheia: o centro (0,0) é ativo
		local x, z = PoolRules.cellCenter(s.pool, s.pool.active[1])
		PoolRules.collect(s.pool, x, z, 4, 500, false)
		local old = R.serialize(s)
		old.phaseTime = nil
		local loaded = R.deserialize(old)
		assert(R.medal(loaded.phaseTime) == nil)
		assert(finish(loaded, loaded.phaseTime).medal == nil and loaded.bestTime == 0)
		assert(R.deserialize({}).phaseTime == 0)
	end)

	test("agenda de eventos alterna espera e evento", function()
		local function at(t: number)
			return CompetitionRules.slot(t, 120, 90, 240)
		end
		assert(not at(0).running and at(0).remaining == 120 and at(0).index == 1)
		assert(at(120).running and at(120).index == 1 and at(120).remaining == 90)
		assert(not at(210).running and at(210).index == 2 and at(210).remaining == 240)
		assert(at(450).running and at(450).index == 2)
	end)

	test("corrida mede aproveitamento, não o tamanho do coletor", function()
		local novice = CompetitionRules.raceScore(0, 250 * 60, 250, 90)
		local veteran = CompetitionRules.raceScore(0, 5000 * 30, 5000, 90)
		assert(novice > veteran)
		assert(CompetitionRules.raceScore(0.9, 1e9, 1, 90) == 1)
		local list = CompetitionRules.ranking({ { name = "b", score = 0.5 }, { name = "c", score = 0.9 }, { name = "a", score = 0.5 } })
		assert(list[1].name == "c" and list[2].name == "a" and list[3].name == "b")
		assert(CompetitionRules.clock(65.9) == "1:05")
	end)
end

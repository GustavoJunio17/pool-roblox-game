--!strict
-- Fase 4: tutorial, desenho das peças, botão de voltar e sons.
local Audio = require("../../src/shared/Config/Audio")
local Config = require("../../src/shared/Config/Game")
local GameRules = require("../../src/shared/Logic/GameRules")
local Layout = require("../../src/shared/Logic/Layout")
local PoolRules = require("../../src/shared/Logic/PoolRules")
local PetRules = require("../../src/shared/Logic/PetRules")
local MetaRules = require("../../src/shared/Logic/MetaRules")
local StatueRules = require("../../src/shared/Logic/StatueRules")
local Tutorial = require("../../src/shared/Logic/Tutorial")

local R = GameRules.new(Config, PoolRules, PetRules, MetaRules, StatueRules)

return function(test: (string, () -> ()) -> ())
	test("tutorial segue coletar, encher, vender, comprar", function()
		local step = 1
		for _, event in { "collected", "full", "sold", "bought" } do
			local nextStep = Tutorial.advance(step, event)
			assert(nextStep == step + 1, event)
			step = nextStep
		end
		assert(step == Tutorial.DONE)
		assert(Tutorial.advance(Tutorial.DONE, "collected") == Tutorial.DONE)
		assert(Tutorial.advance(2, "sold") == 4, "vender antes de encher também vale")
		assert(Tutorial.advance(1, "bought") == 1)
		assert(#Tutorial.Texts == Tutorial.DONE - 1)
	end)

	test("tutorial é salvo e veterano não o vê", function()
		local s = R.newState()
		s.tutorial = 3
		assert(R.deserialize(R.serialize(s)).tutorial == 3)
		assert(R.deserialize({ totalCollected = 50 }).tutorial == Tutorial.DONE)
		assert(R.deserialize({}).tutorial == 1)
	end)

	test("começa com mil bolinhas pegando 1 por vez", function()
		local s = R.newState()
		assert(s.pool.total == 1000 and s.pool.remaining == 1000)
		assert(R.stat(s, "Collector") == 1)
		-- o centro da fase 1 (Anel) é inativo: coleta-se de uma célula ativa do formato
		local x, z = PoolRules.cellCenter(s.pool, s.pool.active[1])
		local grabs = {}
		for _ = 1, 20 do -- 4 segundos em ticks de 0,2 s
			local taken = R.collect(s, x, z, 0.2)
			table.insert(grabs, taken)
			assert(taken <= 1, "pegou mais de uma de uma vez")
		end
		assert(s.carried == 16 and s.pool.remaining == R.phaseItems(1) - 16)
		s.upgrades.Collector = 4
		assert(R.collect(s, x, z, 0.25) == R.statAt("Collector", 4))
	end)

	test("a piscina inicial é rasa e as seguintes afundam, até o teto do tier", function()
		assert(R.phaseDepth(1) < 10, "fase 1: " .. R.phaseDepth(1))
		assert(R.phaseDepth(4) > 40, "fase 4: " .. R.phaseDepth(4))
		assert(R.phaseDepth(9) <= 80, "fase 9: " .. R.phaseDepth(9))
		assert(R.phaseDepth(24) <= 80, "fase 24: " .. R.phaseDepth(24))
	end)

	test("voltar só teleporta quem está longe", function()
		for i = 1, Config.Server.Plots do
			local p = Layout.plot(Config, i)
			assert(not Layout.isAway(Config, i, p.x, p.z))
			assert(not Layout.isAway(Config, i, p.x + 23, p.z - 23))
			assert(not Layout.isAway(Config, i, p.sellX, p.sellZ))
			assert(Layout.isAway(Config, i, p.x + 72, p.z))
			assert(Layout.isAway(Config, i, p.x, p.z + p.front * 60))
		end
	end)

	test("temas e sons estão completos", function()
		for _, theme in Config.Themes do
			assert(#theme.Colors > 0 and theme.Item ~= "", theme.Name)
		end
		for _, name in { "Collect", "Full", "Sold", "Bought", "NoCoins", "Cleared", "Rebirth" } do
			local cue = Audio.Cues[name]
			assert(cue and #cue.Notes > 0, name)
		end
	end)
end

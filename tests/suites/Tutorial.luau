--!strict
-- Primeiros 10 minutos (v0.18.0): piscina de treino, primeira venda e ovo grátis.
local Config = require("../../src/shared/Config/Game")
local GameRules = require("../../src/shared/Logic/GameRules")
local PoolRules = require("../../src/shared/Logic/PoolRules")
local PetRules = require("../../src/shared/Logic/PetRules")
local MetaRules = require("../../src/shared/Logic/MetaRules")
local StatueRules = require("../../src/shared/Logic/StatueRules")

local R = GameRules.new(Config, PoolRules, PetRules, MetaRules, StatueRules)

return function(test: (string, () -> ()) -> ())
	test("jogador novo começa na piscina de treino de 200 itens, rasa e Quadrada", function()
		local s = R.newState()
		assert(s.tutorialPool == true)
		assert(s.pool.total == Config.Tutorial.PoolItems)
		assert(s.pool.total == 200)
		assert(s.pool.shape == "Quadrada")
		assert(s.phase == 1)
		-- a treino é rasa (1 camada) e a fase 1 normal é funda
		assert(R.poolDepthFor(s.pool.total, 1, 0) == Config.Pool.LayerHeight)
		assert(R.phaseDepth(1, 0) > 10)
		-- os itens ficam no meio (6x6 central), não espalhados: a borda está vazia
		local start = math.floor((s.pool.cells - 6) / 2) + 1
		local middle, edge = 0, 0
		for i, count in s.pool.counts do
			local row = (i - 1) // s.pool.cells + 1
			local col = (i - 1) % s.pool.cells + 1
			if row >= start and row < start + 6 and col >= start and col < start + 6 then
				middle += count
			else
				edge += count
			end
		end
		assert(middle == 200, "no meio: " .. middle)
		assert(edge == 0, "na borda: " .. edge)
	end)

	test("primeira venda e primeiro upgrade cabem no primeiro minuto", function()
		local s = R.newState()
		-- o jogador anda em volta do monte no meio da piscina de treino
		local spots = {}
		for _, rc in { { 13, 13 }, { 13, 16 }, { 16, 13 }, { 16, 16 }, { 14, 14 } } do
			local x, z = PoolRules.cellCenter(s.pool, (rc[1] - 1) * s.pool.cells + rc[2])
			table.insert(spots, { x, z })
		end
		local t = 0
		local i = 1
		while R.freeSpace(s) > 0 and t < 60 do
			local spot = spots[i]
			i = i % #spots + 1
			R.collect(s, spot[1], spot[2], 0.2)
			t += 0.2
		end
		assert(R.freeSpace(s) == 0, "mochila não encheu em 60s")
		assert(t <= 30, "mochila cheia em " .. t .. "s")
		local gained = R.sell(s)
		local cost = R.upgradeCost("Collector", 0)
		assert(cost ~= nil and gained >= cost, "venda " .. gained .. " < upgrade " .. tostring(cost))
		assert(R.buyUpgrade(s, "Collector"))
	end)

	test("limpar a piscina de treino vira a fase 1 sem medalha, recorde ou estátua", function()
		local s = R.newState()
		s.phaseTime = 100
		PoolRules.collect(s.pool, 0, 0, 0, s.pool.total, true)
		local clear = R.tryAdvance(s)
		assert(clear and clear.tutorial)
		assert(clear.bonus > 0, "a treino paga o bônus de limpeza")
		assert(s.phase == 1)
		assert(s.pool.total == R.phaseItems(1))
		assert(s.pool.remaining == R.phaseItems(1))
		assert(clear.medal == nil and clear.statue == nil)
		assert(s.bestTime == 0, "a treino não dá recorde")
		assert(s.tutorialPool == false)
	end)

	test("ovo grátis da primeira venda: garantido, sem gemas, uma vez só", function()
		local s = R.newState()
		assert(s.starterClaimed == false)
		local key = R.grantStarterPet(s, 0.5)
		assert(key ~= nil, "não deu o pet")
		assert(s.pets[key] ~= nil)
		assert(s.starterClaimed == true)
		assert(s.gems == 0, "o ovo grátis não custa gema")
		assert(R.grantStarterPet(s, 0.5) == nil, "só uma vez")
	end)

	test("save no meio da piscina de treino volta como piscina de treino", function()
		local s = R.newState()
		local data = R.serialize(s)
		local back = R.deserialize(data)
		assert(back.tutorialPool == true)
		assert(back.pool.total == 200)
		assert(back.pool.remaining == 200)
		-- save antigo (sem o campo) nunca volta para a treino
		data.tutorialPool = nil
		local old = R.deserialize(data)
		assert(old.tutorialPool == false)
	end)
end

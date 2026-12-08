--!strict
-- Simula um jogador ativo para calibrar o ritmo: coleta sem parar, vende quando a mochila enche,
-- compra o upgrade mais barato e faz rebirth assim que pode. Execução: luau tests/sim_economy.luau

local Config = require("../src/shared/Config/Game")
local GameRules = require("../src/shared/Logic/GameRules")
local PoolRules = require("../src/shared/Logic/PoolRules")
local PetRules = require("../src/shared/Logic/PetRules")
local MetaRules = require("../src/shared/Logic/MetaRules")
local StatueRules = require("../src/shared/Logic/StatueRules")

local R = GameRules.new(Config, PoolRules, PetRules, MetaRules, StatueRules)
local HOURS = 3

local s = R.newState()
local t = 0
local lastPhaseAt = 0
local cursor = 1

while t < HOURS * 3600 do
	-- vai até a próxima célula com itens
	while s.pool.counts[cursor] == 0 do
		cursor = cursor % #s.pool.counts + 1
	end
	local x, z = PoolRules.cellCenter(s.pool, cursor)
	R.collect(s, x, z, 0.2)
	t += 0.2
	s.phaseTime += 0.2

	if R.freeSpace(s) == 0 then
		-- ida e volta até a venda: do centro ao pad (metade máxima da grade + vão) e de volta
		local walk = 2 * (Config.Pool.Cells * Config.Pool.CellSize / 2 + Config.World.SellPadGap) / R.stat(s, "Speed")
		t += walk
		s.phaseTime += walk
		R.sell(s)
		while true do
			local best: string? = nil
			local price = math.huge
			for _, def in Config.Upgrades do
				local cost = R.upgradeCost(def.Id, s.upgrades[def.Id] or 0)
				if cost and cost < price then
					best, price = def.Id, cost
				end
			end
			if not best or not R.buyUpgrade(s, best) then
				break
			end
		end
	end

	if R.tryAdvance(s) then
		print(string.format("rebirth %d | fase %2d limpa em %5.1f min (total %6.1f min)",
			s.rebirths, s.phase - 1, (t - lastPhaseAt) / 60, t / 60))
		lastPhaseAt = t
		cursor = 1
		if R.rebirth(s) then
			print(string.format("---- REBIRTH %d aos %.1f min", s.rebirths, t / 60))
		end
	end
end

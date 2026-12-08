--!strict
-- Quando as coisas novas ficam ao alcance: ovos, pets, construções. Jogador ativo que pega raros,
-- cumpre missões, abre ovos assim que pode e compra sempre o que for mais barato (melhoria ou
-- construção). Execução: luau tests/sim_progress.luau

local Config = require("../src/shared/Config/Game")
local GameRules = require("../src/shared/Logic/GameRules")
local PoolRules = require("../src/shared/Logic/PoolRules")
local PetRules = require("../src/shared/Logic/PetRules")
local MetaRules = require("../src/shared/Logic/MetaRules")

local R = GameRules.new(Config, PoolRules, PetRules, MetaRules)
local M, P = R.Meta, R.Pets
local HOURS = 3
local STEP = 0.2

local seed = 7
local function random(): number
	seed = (seed * 1103515245 + 12345) % 2147483648
	return seed / 2147483648
end

local s = R.newState()
local t, cursor, rareClock = 0, 1, 0
local gemsEarned, eggs = 0, 0
local seen: { [string]: boolean } = {}
local nextReport = 300

local function first(what: string)
	if not seen[what] then
		seen[what] = true
		print(string.format("  %6.1f min  %s", t / 60, what))
	end
end

local function spend()
	while true do
		local price, buy = math.huge, nil :: (() -> boolean)?
		for _, def in Config.Upgrades do
			local cost = R.upgradeCost(def.Id, s.upgrades[def.Id] or 0)
			if cost and cost < price then
				price, buy = cost, function()
					return (R.buyUpgrade(s, def.Id))
				end
			end
		end
		for _, def in Config.Base.Buildings do
			local cost = M.buildCost(s, def.Id)
			if cost and cost < price then
				price, buy = cost, function()
					local ok = M.build(s, def.Id)
					if ok then
						first(string.format("%s nível %d", def.Name, s.buildings[def.Id]))
					end
					return ok
				end
			end
		end
		if not buy or not buy() then
			return
		end
	end
end

print("Marcos (primeira vez):")
while t < HOURS * 3600 do
	while s.pool.counts[cursor] == 0 do
		cursor = cursor % #s.pool.counts + 1
	end
	-- vai atrás de um raro se houver
	local cell = if s.rares[1] then s.rares[1].cell else cursor
	if s.pool.counts[cell] == 0 then
		cell = cursor
	end
	local x, z = PoolRules.cellCenter(s.pool, cell)
	R.fillRares(s, random)
	R.collect(s, x, z, STEP)
	R.helperCollect(s, STEP, random)
	local before = s.gems
	R.grabRares(s, x, z)
	gemsEarned += s.gems - before
	t += STEP
	s.phaseTime += STEP
	M.produce(s, R.itemValue(s.phase, s.rebirths), STEP)
	rareClock += STEP * R.luck(s)
	if rareClock >= Config.Rares.RespawnSeconds then
		rareClock = 0
		R.spawnRare(s, random)
	end

	for i = #s.missions, 1, -1 do
		gemsEarned += M.claimMission(s, i)
	end

	-- abre o melhor ovo que dá, guardando para o melhor depois de 20 ovos
	for i = #Config.Pets.Eggs, 1, -1 do
		local egg = Config.Pets.Eggs[i]
		local wanted = if eggs < 6 then 1 elseif eggs < 20 then 2 else 3
		if i <= wanted and s.gems >= egg.Gems then
			local key = R.hatch(s, egg.Id, random())
			if key then
				eggs += 1
				first("primeiro ovo " .. egg.Id)
				for variant in table.clone(s.pets) do
					if P.fuse(s.pets, s.equipped, variant, R.petSlots(s)) then
						first("primeira fusão")
					end
				end
				P.equipBest(s.pets, s.equipped, R.petSlots(s))
			end
			break
		end
	end

	if R.freeSpace(s) == 0 then
		-- ida e volta até a venda: do centro ao pad (metade máxima da grade + vão) e de volta
		local walk = 2 * (Config.Pool.Cells * Config.Pool.CellSize / 2 + Config.World.SellPadGap) / R.stat(s, "Speed")
		t += walk
		s.phaseTime += walk
		R.sell(s)
		M.collectBank(s)
		spend()
	end

	if R.tryAdvance(s) then
		cursor = 1
		if R.rebirth(s) then
			first("rebirth " .. s.rebirths)
		end
	end

	if t >= nextReport then
		local bonus = R.petBonus(s)
		local built = 0
		for _, level in s.buildings do
			built += level
		end
		print(string.format("%3.0f min | rebirth %d fase %2d | gemas ganhas %4d, ovos %3d | pets +%3.0f%% coleta +%3.0f%% venda | base %2d/18",
			t / 60, s.rebirths, s.phase, gemsEarned, eggs, bonus.helper * 100, bonus.value * 100, built))
		nextReport += if nextReport < 1800 then 300 else 1800
	end
end

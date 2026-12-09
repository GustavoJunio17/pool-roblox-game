--!strict
-- Decorações do lote e Charme (v0.21.0, ver D-065): catálogo, compra, Charme,
-- venda, save, rebirth e as posições dos enfeites (fora da grade, fora do
-- caminho de venda e fora dos pedestais do jardim).

local Config = require("../../src/shared/Config/Game")
local GameRules = require("../../src/shared/Logic/GameRules")
local PoolRules = require("../../src/shared/Logic/PoolRules")
local PetRules = require("../../src/shared/Logic/PetRules")
local MetaRules = require("../../src/shared/Logic/MetaRules")
local StatueRules = require("../../src/shared/Logic/StatueRules")
local Layout = require("../../src/shared/Logic/Layout")

local R = GameRules.new(Config, PoolRules, PetRules, MetaRules, StatueRules)
local M = R.Meta

local function buyAll(s: any)
	for _, item in Config.Decorations do
		assert(M.buyDecoration(s, item.Id))
	end
end

return function(test: (string, () -> ()) -> ())
	test("catálogo de decorações: 6 itens, preços padrão e ids únicos", function()
		local seen: { [string]: boolean } = {}
		local prices: { [string]: number } = { Torch = 300, Lounger = 500, FirePit = 800, Deck = 1500, MiniPool = 2500, Spa = 3000 }
		assert(#Config.Decorations == 6)
		for _, item in Config.Decorations do
			assert(not seen[item.Id], "id duplicado: " .. item.Id)
			seen[item.Id] = true
			assert(item.Price == prices[item.Id], "preço de " .. item.Id .. " mudou: " .. item.Price)
			assert(item.Name ~= "" and item.Description ~= "")
		end
	end)

	test("Charme: +2% por enfeite, teto de +10%", function()
		local s = R.newState()
		assert(M.charmPercent(s) == 0)
		assert(M.charmBonus(s) == 0)
		s.decorations.Torch = true
		assert(M.charmPercent(s) == 2)
		s.decorations.Lounger = true
		s.decorations.FirePit = true
		assert(M.charmPercent(s) == 6)
		assert(M.charmBonus(s) == 0.06)
		s.decorations.Deck = true
		s.decorations.MiniPool = true
		assert(M.charmPercent(s) == 10)
		s.decorations.Spa = true
		assert(M.charmPercent(s) == 10, "o 6º enfeite não pode passar do teto")
		assert(M.charmBonus(s) == 0.1)
	end)

	test("comprar enfeite cobra o preço e marca a posse", function()
		local s = R.newState()
		s.coins = 1000
		local ok, reason = M.buyDecoration(s, "FirePit")
		assert(ok and reason == nil)
		assert(s.coins == 200)
		assert(s.decorations.FirePit == true)
	end)

	test("comprar sem moedas falha e não debita", function()
		local s = R.newState()
		s.coins = 100
		local ok, reason = M.buyDecoration(s, "Torch")
		assert(not ok and reason == "NoCoins")
		assert(s.coins == 100)
		assert(not s.decorations.Torch)
	end)

	test("comprar id desconhecido falha", function()
		local s = R.newState()
		s.coins = 10000
		local ok, reason = M.buyDecoration(s, "Castelo")
		assert(not ok and reason == "Unknown")
		assert(s.coins == 10000)
	end)

	test("comprar duas vezes falha e não cobra de novo", function()
		local s = R.newState()
		s.coins = 1000
		assert(M.buyDecoration(s, "Torch"))
		local ok, reason = M.buyDecoration(s, "Torch")
		assert(not ok and reason == "Owned")
		assert(s.coins == 700)
	end)

	test("venda com Charme: 2 enfeites pagam +4%", function()
		local plain, charm = R.newState(), R.newState()
		charm.decorations.Torch = true
		charm.decorations.Lounger = true
		for _, s in { plain, charm } do
			s.carried = 100
			s.carriedValue = 100
		end
		assert(R.sell(plain) == 100)
		assert(R.sell(charm) == 104)
	end)

	test("venda com todos os enfeites paga +10% (teto)", function()
		local s = R.newState()
		s.coins = 10000
		buyAll(s)
		s.carried = 100
		s.carriedValue = 100
		assert(R.sell(s) == 110)
	end)

	test("decorações sobrevivem ao save e ao rebirth", function()
		local s = R.newState()
		s.coins = 10000
		assert(M.buyDecoration(s, "Spa"))
		assert(M.buyDecoration(s, "Deck"))
		local back = R.deserialize(R.serialize(s))
		assert(back.decorations.Spa == true and back.decorations.Deck == true)
		assert(back.decorations.Torch == nil)
		s.phase = R.rebirthPhase(0)
		assert(R.rebirth(s))
		assert(s.decorations.Spa == true and s.decorations.Deck == true)
	end)

	test("save antigo sem decorações volta vazio e id desconhecido é ignorado", function()
		local data = R.serialize(R.newState())
		data.decorations = nil
		assert(next(R.deserialize(data).decorations) == nil)
		data.decorations = { Torch = true, Castelo = true }
		local back = R.deserialize(data)
		assert(back.decorations.Torch == true)
		assert(back.decorations.Castelo == nil)
	end)

	test("comprar tudo não muda a piscina nem a coleta", function()
		local s = R.newState(true) -- fase 1 cheia
		local total, remaining = s.pool.total, s.pool.remaining
		s.coins = 10000
		buyAll(s)
		assert(s.pool.total == total and s.pool.remaining == remaining)
		local taken = R.collect(s, 0, 0, 1)
		assert(taken > 0)
	end)

	test("âncoras dos enfeites ficam fora da grade da piscina", function()
		local half = Config.Pool.Cells * Config.Pool.CellSize / 2
		for index = 1, Config.Server.Plots do
			local p = Layout.plot(Config, index)
			local spots = Layout.decorSpots(Config, index)
			local anchors: { { x: number, z: number } } = {}
			for _, spot in spots.loungers do
				table.insert(anchors, spot)
			end
			for _, spot in spots.torches do
				table.insert(anchors, spot)
			end
			table.insert(anchors, spots.firePit)
			table.insert(anchors, spots.miniPool)
			table.insert(anchors, spots.spa)
			assert(#anchors == 9, "9 âncoras por lote")
			for _, a in anchors do
				local outside = math.abs(a.x - p.x) > half or math.abs(a.z - p.z) > half
				assert(outside, "âncora dentro da grade no lote " .. index)
			end
			-- mini-piscina: o centro está um raio inteiro fora da grade
			assert(math.abs(spots.miniPool.x - p.x) >= half + 6)
			-- spa: a borda da frente encosta na borda da piscina, sem entrar nela
			assert(math.abs(math.abs(spots.spa.z - p.z) - 4.5 - half) < 0.01)
		end
	end)

	test("âncoras não bloqueiam o caminho de venda nem os pedestais do jardim", function()
		local half = Config.Pool.Cells * Config.Pool.CellSize / 2
		for index = 1, Config.Server.Plots do
			local p = Layout.plot(Config, index)
			local spots = Layout.decorSpots(Config, index)
			local anchors: { { x: number, z: number } } = {}
			for _, spot in spots.loungers do
				table.insert(anchors, spot)
			end
			for _, spot in spots.torches do
				table.insert(anchors, spot)
			end
			table.insert(anchors, spots.firePit)
			table.insert(anchors, spots.miniPool)
			table.insert(anchors, spots.spa)
			-- caminho de venda: faixa x ±7 da frente da piscina até a área de venda
			for _, a in anchors do
				local forward = (a.z - p.z) * p.front
				if forward > half and forward < half + Config.World.SellPadGap + Config.World.SellPadSize then
					assert(math.abs(a.x - p.x) > 7, "âncora no caminho de venda no lote " .. index)
				end
			end
			-- pedestais do jardim: u ±7/±21, v 12/28
			for _, a in anchors do
				for _, u in { -21, -7, 7, 21 } do
					for _, v in { 12, 28 } do
						local gx, gz = Layout.gardenSpot(Config, index, u, v)
						local d = math.sqrt((a.x - gx) ^ 2 + (a.z - gz) ^ 2)
						assert(d > 6, "âncora perto demais do pedestal no lote " .. index)
					end
				end
			end
			-- âncoras não se sobrepõem (as 2 espreguiçadeiras ficam a 8 studs)
			for i = 1, #anchors do
				for j = i + 1, #anchors do
					local d = math.sqrt((anchors[i].x - anchors[j].x) ^ 2 + (anchors[i].z - anchors[j].z) ^ 2)
					assert(d >= 8, "âncoras sobrepostas no lote " .. index)
				end
			end
		end
	end)
end

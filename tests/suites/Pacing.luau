--!strict
-- Auditoria de ritmo (v0.19.0): uma mecânica por formato e por tema, com gating
-- por rebirth/missões e avô para quem já completou a escada 1-9.
local Config = require("../../src/shared/Config/Game")
local GameRules = require("../../src/shared/Logic/GameRules")
local PoolRules = require("../../src/shared/Logic/PoolRules")
local PoolShapes = require("../../src/shared/Logic/PoolShapes")
local PetRules = require("../../src/shared/Logic/PetRules")
local MetaRules = require("../../src/shared/Logic/MetaRules")
local StatueRules = require("../../src/shared/Logic/StatueRules")
local Mutations = require("../../src/shared/Logic/Mutations")
local SocialRules = require("../../src/shared/Logic/SocialRules")
local ZoneMechanics = require("../../src/shared/Logic/ZoneMechanics")

local Z = ZoneMechanics.new(Config)
-- com a mecânica ligada: o 8º argumento injeta o módulo (sem ele, tudo é 1.0)
local RZ = GameRules.new(Config, PoolRules, PetRules, MetaRules, StatueRules, Mutations, SocialRules, ZoneMechanics)
-- sem a mecânica: o ritmo é exatamente o de antes
local R = GameRules.new(Config, PoolRules, PetRules, MetaRules, StatueRules, Mutations, SocialRules)

local function close(a: number, b: number): boolean
	return math.abs(a - b) < 1e-6
end

-- contexto mínimo para Z.multipliers
local function ctx(shape: string, theme: string, x: number, z: number, extra: any?): any
	local c: any = {
		shape = shape,
		theme = theme,
		x = x,
		z = z,
		cells = 28,
		cellSize = 1.6,
		rebirths = 0,
		missionsDone = 0,
		phase = 1,
	}
	if extra then
		for k, v in pairs(extra) do
			c[k] = v
		end
	end
	return c
end

-- centro da célula (col, row) 1-based, em studs
local function atCell(col: number, row: number): (number, number)
	return PoolRules.cellCenter(PoolRules.new(28, 1.6, 0, "Quadrada", 1, 0), (row - 1) * 28 + col)
end

return function(test: (string, () -> ()) -> ())
	test("cada formato tem uma mecânica distinta (e a Quadrada é a base)", function()
		local seen: { [string]: boolean } = {}
		for _, def in Z.listFormats() do
			local key = def.Id .. "|" .. def.Zone .. "|" .. tostring(def.Rate) .. "|" .. tostring(def.Value)
			assert(not seen[key], "mecânica repetida: " .. def.Id)
			seen[key] = true
		end
		assert(#Z.listFormats() == 11, "são 11 formatos")
		local q = Z.listFormats()[1]
		assert(q.Id == "Quadrada" and q.Rate == 1 and q.Value == 1 and q.Gate == nil)
	end)

	test("cada tema tem uma mecânica distinta (e Bolinhas é a base)", function()
		local seen: { [string]: boolean } = {}
		for _, def in Z.listThemes() do
			local key = def.Id .. "|" .. tostring(def.Rate) .. "|" .. tostring(def.Value) .. "|" .. tostring(def.Speed) .. "|" .. tostring(def.Pristine)
			assert(not seen[key], "mecânica repetida: " .. def.Id)
			seen[key] = true
		end
		assert(#Z.listThemes() == 7, "são 7 temas")
		local b = Z.listThemes()[1]
		assert(b.Id == "Bolinhas" and b.Rate == 1 and b.Value == 1 and b.Speed == 1)
	end)

	test("Quadrada/Bolinhas é 1.0 em qualquer ponto", function()
		local rate, value, speed = Z.multipliers(ctx("Quadrada", "Bolinhas", 0, 0))
		assert(close(rate, 1) and close(value, 1) and close(speed, 1))
		local x, z = atCell(1, 1)
		rate, value, speed = Z.multipliers(ctx("Quadrada", "Bolinhas", x, z))
		assert(close(rate, 1) and close(value, 1) and close(speed, 1))
	end)

	test("Redonda: correnteza só no centro (+25% coleta)", function()
		local rate, value = Z.multipliers(ctx("Redonda", "Bolinhas", 0, 0))
		assert(close(rate, 1.25) and close(value, 1), "centro: " .. rate)
		local x, z = atCell(1, 1) -- canto, fora do centro
		rate, value = Z.multipliers(ctx("Redonda", "Bolinhas", x, z))
		assert(close(rate, 1) and close(value, 1), "canto: " .. rate)
	end)

	test("Retangular: pista só na faixa central (+20% coleta)", function()
		local x, z = atCell(14, 14) -- meio da faixa
		local rate = Z.multipliers(ctx("Retangular", "Bolinhas", x, z))
		assert(close(rate, 1.2), "faixa: " .. rate)
		x, z = atCell(14, 1) -- fora da faixa
		rate = Z.multipliers(ctx("Retangular", "Bolinhas", x, z))
		assert(close(rate, 1), "fora: " .. rate)
	end)

	test("Cruz: encruzilhada só no cruzamento (+30% coleta)", function()
		local c = ctx("Cruz", "Bolinhas", 0, 0, { rebirths = 1 })
		local rate = Z.multipliers(c)
		assert(close(rate, 1.3), "cruzamento: " .. rate)
		local x, z = atCell(1, 14) -- braço, fora do cruzamento
		rate = Z.multipliers(ctx("Cruz", "Bolinhas", x, z, { rebirths = 1 }))
		assert(close(rate, 1), "braço: " .. rate)
	end)

	test("Losango: fundo profundo só no centro (+25% valor)", function()
		local c = ctx("Losango", "Bolinhas", 0, 0, { rebirths = 1 })
		local _, value = Z.multipliers(c)
		assert(close(value, 1.25), "fundo: " .. value)
		local x, z = atCell(1, 1)
		_, value = Z.multipliers(ctx("Losango", "Bolinhas", x, z, { rebirths = 1 }))
		assert(close(value, 1), "borda: " .. value)
	end)

	test("L: bolso do canto só no canto (+30% valor)", function()
		local x, z = atCell(1, 28) -- canto inferior esquerdo, onde os braços se encontram
		local _, value = Z.multipliers(ctx("L", "Bolinhas", x, z, { rebirths = 2 }))
		assert(close(value, 1.3), "bolso: " .. value)
		x, z = atCell(28, 1) -- canto oposto
		_, value = Z.multipliers(ctx("L", "Bolinhas", x, z, { rebirths = 2 }))
		assert(close(value, 1), "oposto: " .. value)
	end)

	test("Coração: lóbulos só nos dois círculos de cima (+20% coleta)", function()
		local x, z = atCell(8, 9) -- lóbulo esquerdo
		local rate = Z.multipliers(ctx("Coração", "Bolinhas", x, z, { rebirths = 2 }))
		assert(close(rate, 1.2), "lóbulo: " .. rate)
		x, z = atCell(14, 14) -- meio, fora dos lóbulos
		rate = Z.multipliers(ctx("Coração", "Bolinhas", x, z, { rebirths = 2 }))
		assert(close(rate, 1), "meio: " .. rate)
	end)

	test("Pino: cabeça só no círculo de cima (+30% coleta)", function()
		local x, z = atCell(15, 7) -- cabeça
		local rate = Z.multipliers(ctx("Pino", "Bolinhas", x, z, { rebirths = 1 }))
		assert(close(rate, 1.3), "cabeça: " .. rate)
		x, z = atCell(15, 19) -- corpo, fora da cabeça
		rate = Z.multipliers(ctx("Pino", "Bolinhas", x, z, { rebirths = 1 }))
		assert(close(rate, 1), "corpo: " .. rate)
	end)

	test("Gato: orelhas só nos triângulos de cima (+30% valor)", function()
		local x, z = atCell(9, 5) -- orelha esquerda
		local _, value = Z.multipliers(ctx("Gato", "Bolinhas", x, z, { rebirths = 2 }))
		assert(close(value, 1.3), "orelha: " .. value)
		x, z = atCell(14, 14) -- corpo, fora das orelhas
		_, value = Z.multipliers(ctx("Gato", "Bolinhas", x, z, { rebirths = 2 }))
		assert(close(value, 1), "corpo: " .. value)
	end)

	test("Serpentina: crista só no meio da faixa (+20% coleta)", function()
		local x, z = atCell(14, 14) -- meio da faixa, na crista
		local rate = Z.multipliers(ctx("Serpentina", "Bolinhas", x, z, { rebirths = 1 }))
		assert(close(rate, 1.2), "crista: " .. rate)
		x, z = atCell(14, 17) -- na faixa, mas fora da crista
		rate = Z.multipliers(ctx("Serpentina", "Bolinhas", x, z, { rebirths = 1 }))
		assert(close(rate, 1), "borda da faixa: " .. rate)
	end)

	test("Orgânica: spa só no círculo acoplado (+30% valor)", function()
		local x, z = atCell(14, 23) -- spa
		local _, value = Z.multipliers(ctx("Orgânica", "Bolinhas", x, z, { rebirths = 2 }))
		assert(close(value, 1.3), "spa: " .. value)
		x, z = atCell(14, 14) -- corpo, fora do spa
		_, value = Z.multipliers(ctx("Orgânica", "Bolinhas", x, z, { rebirths = 2 }))
		assert(close(value, 1), "corpo: " .. value)
	end)

	test("Doces: grudento (-10% coleta, +15% valor)", function()
		local rate, value = Z.multipliers(ctx("Quadrada", "Doces", 0, 0))
		assert(close(rate, 0.9) and close(value, 1.15))
	end)

	test("Frutas: suculenta (+10% valor)", function()
		local rate, value = Z.multipliers(ctx("Quadrada", "Frutas", 0, 0))
		assert(close(rate, 1) and close(value, 1.1))
	end)

	test("Gelo: escorregadio (+15% velocidade de movimento)", function()
		local _, _, speed = Z.multipliers(ctx("Quadrada", "Gelo", 0, 0, { rebirths = 1 }))
		assert(close(speed, 1.15))
		assert(close(Z.speedMult("Gelo", 1, 0, 1), 1.15))
		assert(close(Z.speedMult("Bolinhas", 1, 0, 1), 1))
	end)

	test("Ouro: pesado (-15% coleta, +25% valor)", function()
		local rate, value = Z.multipliers(ctx("Quadrada", "Ouro", 0, 0, { rebirths = 1 }))
		assert(close(rate, 0.85) and close(value, 1.25))
	end)

	test("Cristais: frágil (+20% valor só na coluna íntegra)", function()
		-- piscina de 28x28 = 784 ativas, 7840 itens: média 10 por célula
		local pool = PoolRules.new(28, 1.6, 7840, "Quadrada", 1, 0)
		local x, z = atCell(14, 14)
		local index = (14 - 1) * 28 + 14
		local c = ctx("Quadrada", "Cristais", x, z, {
			rebirths = 2, counts = pool.counts, total = pool.total, activeCount = #pool.active,
		})
		local _, value = Z.multipliers(c)
		assert(close(value, 1.2), "íntegra: " .. value)
		pool.counts[index] = 4 -- abaixo da metade da média: já não é íntegra
		_, value = Z.multipliers(c)
		assert(close(value, 1), "gasta: " .. value)
	end)

	test("Planetas: gravidade baixa (+15% coleta)", function()
		local rate = Z.multipliers(ctx("Quadrada", "Planetas", 0, 0, { rebirths = 2 }))
		assert(close(rate, 1.15))
	end)

	test("gating: Cruz/Losango/Gelo/Ouro pedem rebirth 1 ou missões; L/Cristais/Planetas, rebirth 2; os orgânicos seguem a mesma escada", function()
		assert(not Z.formatUnlocked("Cruz", 0, 0, 1))
		assert(Z.formatUnlocked("Cruz", 1, 0, 1))
		assert(Z.formatUnlocked("Cruz", 0, 8, 1))
		assert(not Z.formatUnlocked("Cruz", 0, 7, 1))
		assert(not Z.formatUnlocked("Losango", 0, 11, 1))
		assert(Z.formatUnlocked("Losango", 0, 12, 1))
		assert(not Z.formatUnlocked("L", 1, 0, 1))
		assert(Z.formatUnlocked("L", 2, 0, 1))
		assert(Z.formatUnlocked("L", 0, 18, 1))
		-- orgânicos: Pino como a Cruz (rebirth 1 / 8 missões), Serpentina como o
		-- Losango (rebirth 1 / 12), Orgânica e Coração como o L (rebirth 2 / 18),
		-- Gato como os Planetas (rebirth 2 / 24)
		assert(not Z.formatUnlocked("Pino", 0, 0, 1))
		assert(Z.formatUnlocked("Pino", 1, 0, 1))
		assert(Z.formatUnlocked("Pino", 0, 8, 1))
		assert(not Z.formatUnlocked("Serpentina", 0, 11, 1))
		assert(Z.formatUnlocked("Serpentina", 0, 12, 1))
		assert(not Z.formatUnlocked("Orgânica", 1, 0, 1))
		assert(Z.formatUnlocked("Orgânica", 2, 0, 1))
		assert(Z.formatUnlocked("Orgânica", 0, 18, 1))
		assert(not Z.formatUnlocked("Coração", 1, 0, 1))
		assert(Z.formatUnlocked("Coração", 2, 0, 1))
		assert(not Z.formatUnlocked("Gato", 0, 23, 1))
		assert(Z.formatUnlocked("Gato", 0, 24, 1))
		assert(not Z.themeUnlocked("Gelo", 0, 0, 1))
		assert(Z.themeUnlocked("Gelo", 1, 0, 1))
		assert(not Z.themeUnlocked("Planetas", 1, 0, 1))
		assert(Z.themeUnlocked("Planetas", 2, 0, 1))
		assert(Z.themeUnlocked("Planetas", 0, 24, 1))
		assert(Z.formatUnlocked("Quadrada", 0, 0, 1))
		assert(Z.themeUnlocked("Bolinhas", 0, 0, 1))
	end)

	test("mecânica trancada fica dormente: sem bônus, sem penalidade", function()
		local rate, value, speed = Z.multipliers(ctx("Cruz", "Ouro", 0, 0))
		assert(close(rate, 1) and close(value, 1) and close(speed, 1))
		local c = ctx("Cruz", "Ouro", 0, 0, { rebirths = 1 })
		rate, value, speed = Z.multipliers(c)
		-- Cruz +30% de taxa e Ouro −15% de taxa se multiplicam: 1,3 x 0,85 = 1,105
		assert(close(rate, 1.105) and close(value, 1.25) and close(speed, 1))
	end)

	test("avô: quem completou a escada 1-9 destrava tudo, mesmo com 0 rebirths", function()
		assert(Z.formatUnlocked("L", 0, 0, 9))
		assert(Z.themeUnlocked("Planetas", 0, 0, 9))
		assert(not Z.formatUnlocked("L", 0, 0, 8))
		assert(not Z.themeUnlocked("Planetas", 0, 0, 8))
		-- rebirth 1 já é fase 3 alcançada; rebirth 2, fase 5
		assert(Z.highestPhaseReached(1, 0) == 1)
		assert(Z.highestPhaseReached(1, 1) == 3)
		assert(Z.highestPhaseReached(1, 2) == 5)
		assert(Z.highestPhaseReached(7, 2) == 7)
	end)

	test("missionsDone deriva de issued (3 ativas no início)", function()
		local s = R.newState()
		assert(Z.missionsDone(s) == 0, "novo: " .. Z.missionsDone(s))
		s.issued = 11
		assert(Z.missionsDone(s) == 8)
	end)

	test("formato/tema desconhecido cai na base, nunca quebra", function()
		local rate, value, speed = Z.multipliers(ctx("Anel", "Desconhecido", 0, 0))
		assert(close(rate, 1) and close(value, 1) and close(speed, 1))
		assert(Z.themeId({ Name = "Piscina de Gelo" }) == "Gelo")
		assert(Z.themeId("Ouro") == "Ouro")
		assert(Z.themeId(nil) == "Bolinhas")
	end)

	test("no toque o efeito cai para 60% do desvio", function()
		local rate = Z.multipliers(ctx("Redonda", "Bolinhas", 0, 0, { touch = true }))
		assert(close(rate, 1.15), "1.25 -> 1.15: " .. rate)
		rate = Z.multipliers(ctx("Quadrada", "Doces", 0, 0, { touch = true }))
		assert(close(rate, 0.94), "0.9 -> 0.94: " .. rate)
	end)

	test("piscina de treino não tem mecânica", function()
		local rate, value, speed = Z.multipliers(ctx("Quadrada", "Bolinhas", 0, 0, { tutorial = true }))
		assert(close(rate, 1) and close(value, 1) and close(speed, 1))
	end)

	test("shapeForPhase continua determinístico e fases 1-2 são Quadrada", function()
		assert(PoolShapes.shapeForPhase(1, 0) == "Quadrada")
		assert(PoolShapes.shapeForPhase(2, 5) == "Quadrada")
		assert(PoolShapes.shapeForPhase(3, 0) == "Pino")
		assert(PoolShapes.shapeForPhase(4, 0) == "Serpentina")
		assert(PoolShapes.shapeForPhase(5, 0) == "Orgânica")
		assert(PoolShapes.shapeForPhase(6, 0) == "L")
		assert(PoolShapes.shapeForPhase(7, 0) == "Losango")
		assert(PoolShapes.shapeForPhase(8, 0) == "Cruz")
		assert(PoolShapes.shapeForPhase(9, 0) == "Retangular")
		assert(PoolShapes.shapeForPhase(10, 0) == "Redonda")
		assert(PoolShapes.shapeForPhase(11, 0) == "Quadrada")
		assert(PoolShapes.shapeForPhase(12, 0) == "Coração")
		assert(PoolShapes.shapeForPhase(13, 0) == "Gato")
		assert(PoolShapes.shapeForPhase(14, 0) == "Pino")
		assert(PoolShapes.shapeForPhase(3, 1) == "Gato") -- cada rebirth desloca 1 casa
		for phase = 1, 30 do
			assert(PoolShapes.shapeForPhase(phase, 0) == PoolShapes.shapeForPhase(phase, 0))
		end
	end)

	test("ciclo de temas não muda: fase 1 Bolinhas, 7 Planetas, 8 Bolinhas", function()
		assert(RZ.theme(1).Name == "Piscina de Bolinhas")
		assert(RZ.theme(2).Name == "Piscina de Doces")
		assert(RZ.theme(7).Name == "Piscina de Planetas")
		assert(RZ.theme(8).Name == "Piscina de Bolinhas")
	end)

	test("sem injeção o ritmo é exatamente o de antes", function()
		local s = R.newState()
		assert(s.tutorialPool)
		local x, z = atCell(14, 14)
		local taken = R.collect(s, x, z, 1)
		assert(taken == 24, "base 6/0,25s: " .. taken) -- 6 por pegada, 4 pegadas/s
	end)

	test("com injeção, a treino continua na base", function()
		local s = RZ.newState()
		assert(s.tutorialPool)
		local x, z = atCell(14, 14)
		local taken = RZ.collect(s, x, z, 1)
		assert(taken == 24, "treino sem mecânica: " .. taken)
	end)

	test("com injeção, Cruz destravada coleta 30% mais rápido no cruzamento", function()
		local s = RZ.newState()
		s.tutorialPool = false
		s.phase = 3
		s.rebirths = 1
		-- força Cruz para medir a zona: a mecânica é do formato, não do hash
		s.pool = PoolRules.new(28, 1.6, RZ.phaseItems(3), "Cruz", 3, 1)
		PoolRules.concentrate(s.pool, { (14 - 1) * 28 + 14 })
		local x, z = atCell(14, 14)
		local taken = RZ.collect(s, x, z, 1)
		-- 24/s base x 1,25 (rebirth) x 1,3 (Cruz) = 39/s; Frutas (fase 3) não mexe na taxa
		assert(taken == 39, "Cruz destravada: " .. taken)
		local s2 = RZ.newState()
		s2.tutorialPool = false
		s2.phase = 3
		s2.rebirths = 0
		s2.pool = PoolRules.new(28, 1.6, RZ.phaseItems(3), "Cruz", 3, 0)
		PoolRules.concentrate(s2.pool, { (14 - 1) * 28 + 14 })
		local taken2 = RZ.collect(s2, x, z, 1)
		assert(taken2 == 24, "Cruz trancada: " .. taken2)
	end)

	test("com injeção, Losango destravado paga 25% a mais no fundo", function()
		local s = RZ.newState()
		s.tutorialPool = false
		s.phase = 4 -- Losango no hash; tema Gelo (só mexe na velocidade)
		s.rebirths = 1
		s.pool = PoolRules.new(28, 1.6, RZ.phaseItems(4), "Losango", 4, 1)
		PoolRules.concentrate(s.pool, { (14 - 1) * 28 + 14 })
		local x, z = atCell(14, 14)
		RZ.collect(s, x, z, 0.05) -- ~1 item
		assert(s.carried >= 1, "coletou: " .. s.carried)
		local perItem = s.carriedValue / s.carried
		local expected = RZ.itemValue(4, 1) * 1.25
		assert(close(perItem, expected), perItem .. " ~= " .. expected)
		local gained = RZ.sell(s)
		assert(gained == 2, "venda de 1 item a 2,17 moedas: " .. gained)
	end)

	test("com injeção, Gelo destravado anda 15% mais rápido", function()
		local s = RZ.newState()
		s.phase = 4 -- tema Gelo
		s.rebirths = 1
		assert(close(RZ.stat(s, "Speed"), 18 * 1.15), "Gelo: " .. RZ.stat(s, "Speed"))
		s.rebirths = 0
		assert(close(RZ.stat(s, "Speed"), 18), "trancado: " .. RZ.stat(s, "Speed"))
	end)

	test("a contagem continua real: 1 item = 1 item na mochila e na venda", function()
		local s = RZ.newState()
		s.tutorialPool = false
		s.phase = 4
		s.rebirths = 1
		s.pool = PoolRules.new(28, 1.6, RZ.phaseItems(4), "Losango", 4, 1)
		PoolRules.concentrate(s.pool, { (14 - 1) * 28 + 14 })
		local x, z = atCell(14, 14)
		local before = s.pool.remaining
		local taken = RZ.collect(s, x, z, 1)
		assert(s.carried == taken, "mochila = coletado")
		assert(s.pool.remaining == before - taken, "piscina perdeu exatamente o coletado")
		assert(s.totalCollected == taken)
	end)

	test("describe lista as duas mecânicas da piscina atual", function()
		local list = Z.describe(ctx("Cruz", "Gelo", 0, 0, { rebirths = 1 }))
		assert(#list == 2)
		assert(list[1].Id == "Cruz" and list[1].Active)
		assert(list[2].Id == "Gelo" and list[2].Active)
		local locked = Z.describe(ctx("Cruz", "Gelo", 0, 0))
		assert(not locked[1].Active and not locked[2].Active)
	end)
end

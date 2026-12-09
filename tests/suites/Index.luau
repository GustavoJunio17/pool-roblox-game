--!strict
-- Índice de coleção / bestiário (v0.19.0): % de conclusão, selos, lista do que
-- falta com a fonte, Brilhante ortogonal ao grau e fusão com Brilhante, e
-- compatibilidade com saves antigos.
local Config = require("../../src/shared/Config/Game")
local GameRules = require("../../src/shared/Logic/GameRules")
local PoolRules = require("../../src/shared/Logic/PoolRules")
local PoolShapes = require("../../src/shared/Logic/PoolShapes")
local PetRules = require("../../src/shared/Logic/PetRules")
local MetaRules = require("../../src/shared/Logic/MetaRules")
local StatueRules = require("../../src/shared/Logic/StatueRules")
local Mutations = require("../../src/shared/Logic/Mutations")
local SocialRules = require("../../src/shared/Logic/SocialRules")
local IndexRules = require("../../src/shared/Logic/IndexRules")

local R = GameRules.new(Config, PoolRules, PetRules, MetaRules, StatueRules, Mutations, SocialRules)
local P = R.Pets
local Index = IndexRules.new(Config, PoolShapes)

local function close(a: number, b: number): boolean
	return math.abs(a - b) < 1e-9
end

local function missingIds(idx: any, category: string): { [string]: boolean }
	local found: { [string]: boolean } = {}
	for _, entry in Index.missing(idx) do
		if entry.category == category then
			found[entry.id] = true
		end
	end
	return found
end

local function missingSource(idx: any, category: string, id: string): string
	for _, entry in Index.missing(idx) do
		if entry.category == category and entry.id == id then
			return entry.source
		end
	end
	return ""
end

return function(test: (string, () -> ()) -> ())
	test("índice vazio: 57 entradas (27 pets + 9 brilhantes + 3 variantes + 7 temas + 11 formatos), 0%", function()
		local idx = Index.newState()
		local c = Index.counts(idx)
		assert(c.pets.total == 27, "pets: " .. c.pets.total)
		assert(c.shiny.total == 9, "brilhantes: " .. c.shiny.total)
		assert(c.variants.total == 3, "variantes: " .. c.variants.total)
		assert(c.themes.total == 7, "temas: " .. c.themes.total)
		assert(c.formats.total == 11, "formatos: " .. c.formats.total)
		assert(c.total.total == 57, "total: " .. c.total.total)
		assert(c.total.found == 0 and c.pct == 0, "vazio: " .. c.total.found .. " / " .. c.pct .. "%")
		assert(#Index.missing(idx) == 57, "faltando: " .. #Index.missing(idx))
	end)

	test("descobrir pet marca espécie e grau; Brilhante é uma entrada separada", function()
		local idx = Index.newState()
		Index.markPet(idx, "Patinho", 0)
		Index.markPet(idx, "Patinho", 1)
		Index.markPet(idx, "Dragão", 2, true)
		local c = Index.counts(idx)
		assert(c.pets.found == 3, "pets: " .. c.pets.found)
		assert(c.shiny.found == 1, "brilhantes: " .. c.shiny.found)
		assert(c.total.found == 4 and c.pct == math.floor(4 / 57 * 100), "pct: " .. c.pct)
		-- desconhecido não marca nada
		Index.markPet(idx, "Inexistente", 0)
		Index.markPet(idx, "Patinho", 9)
		assert(Index.counts(idx).total.found == 4, "lixo não contou")
	end)

	test("derive retroativo: inventário antigo vira progresso do índice", function()
		local inv = P.restore({
			Patinho = 2, -- formato antigo { Id = quantidade }
			["Tubarão:1"] = { n = 1, xp = 0 },
			["Dragão:2*"] = { n = 1, xp = 0 }, -- Brilhante novo
		})
		local idx = Index.newState()
		Index.derive(idx, { pets = inv, phase = 1, rebirths = 0, bestTime = 0 })
		local c = Index.counts(idx)
		assert(c.pets.found == 3, "pets: " .. c.pets.found)
		assert(c.shiny.found == 1 and idx.shiny["Dragão"] == true, "brilhante do Dragão")
		assert(idx.pets["Patinho:0"] == true and idx.pets["Tubarão:1"] == true and idx.pets["Dragão:2"] == true)
		-- derive só soma, nunca tira
		Index.derive(idx, { pets = {}, phase = 1, rebirths = 0, bestTime = 0 })
		assert(Index.counts(idx).pets.found == 3, "derive não apagou")
	end)

	test("derive: fase 5 vê o tema Ouro; fase 1 limpa dá Quadrada e o selo do tema Bolinhas", function()
		local idx = Index.newState()
		Index.derive(idx, { pets = {}, phase = 5, rebirths = 0, bestTime = 100 })
		-- tema da fase 5 é o 5º da lista (Ouro); o formato da fase 5 é Orgânica, mas
		-- ainda não foi limpo, então não conta como formato
		assert(idx.themes["Piscina de Ouro"] == true, "tema da fase 5")
		assert(idx.formats["Orgânica"] == nil, "formato atual não conta como limpo")
		assert(idx.formats["Quadrada"] == true, "fase 1 limpa -> Quadrada")
		assert(idx.themesCleared["Piscina de Bolinhas"] == true, "selo do tema da fase 1")
		assert(Index.counts(idx).formats.found == 1, "formatos: " .. Index.counts(idx).formats.found)
	end)

	test("Brilhante: ~1% ao chocar e força x1,5 multiplicando com o grau", function()
		assert(P.rollShiny(0.005) == true, "0,5% é Brilhante")
		assert(P.rollShiny(0.05) == false, "5% não é Brilhante")
		assert(P.rollShiny(0.0099) == true and P.rollShiny(0.0101) == false, "o corte é 1%")
		assert(close(P.power("Patinho:0", 0), 1), "normal: 1")
		assert(close(P.power("Patinho:0*", 0), 1.5), "brilhante: 1,5")
		assert(close(P.power("Patinho:1", 0), 2.2), "dourado: 2,2")
		assert(close(P.power("Patinho:1*", 0), 2.2 * 1.5), "dourado brilhante: 3,3")
		assert(close(P.power("Patinho:2*", 0), 5 * 1.5), "arco-íris brilhante: 7,5")
	end)

	test("chaves antigas continuam válidas; Brilhante é só um '*' no fim", function()
		assert(P.valid("Patinho:0") == true, "chave antiga vale")
		assert(P.valid("Patinho:2*") == true, "chave brilhante vale")
		assert(P.valid("Patinho:3") == false, "grau 3 não existe")
		assert(P.valid("Patinho:0**") == false, "dois '*' não valem")
		assert(P.valid("Inexistente:0") == false, "pet inexistente")
		assert(P.valid("Patinho") == false, "sem grau não vale")
		local id, tier, shiny = P.parse("Dragão:1*")
		assert(id == "Dragão" and tier == 1 and shiny == true, "parse brilhante")
		id, tier, shiny = P.parse("Peixinho:0")
		assert(id == "Peixinho" and tier == 0 and shiny == false, "parse normal")
		assert(P.key("Polvo", 1, true) == "Polvo:1*", "key brilhante")
		assert(P.key("Polvo", 1) == "Polvo:1", "key normal")
		assert(P.isShiny("Foca:2*") == true and P.isShiny("Foca:2") == false)
		assert(P.baseKey("Foca:2*") == "Foca:2" and P.shinyKey("Foca:2") == "Foca:2*")
	end)

	test("restore aceita save antigo ({Id = n} e 'Id:grau') e o novo com '*'", function()
		local inv = P.restore({
			Patinho = 3,
			["Peixinho:2"] = { n = 1, xp = 10 },
			["Foca:0*"] = { n = 2, xp = 0 },
			["Inexistente:0"] = 1,
			["Tubarão:9"] = 1,
			["Baleia:1*"] = { n = 0, xp = 0 }, -- quantidade 0 não volta
		})
		assert(inv["Patinho:0"] ~= nil and inv["Patinho:0"].n == 3, "formato antigo")
		assert(inv["Peixinho:2"] ~= nil and inv["Peixinho:2"].xp == 10, "grau 2")
		assert(inv["Foca:0*"] ~= nil and inv["Foca:0*"].n == 2, "brilhante salvo")
		assert(inv["Inexistente:0"] == nil and inv["Tubarão:9"] == nil and inv["Baleia:1*"] == nil, "lixo fora")
	end)

	test("fusão: 3 Brilhantes viram Brilhante do grau acima; sem Brilhante não cria Brilhante", function()
		local inv: any = {}
		local equipped: { string } = {}
		P.add(inv, "Polvo:0*", 0)
		P.add(inv, "Polvo:0*", 0)
		P.add(inv, "Polvo:0*", 0)
		local result = P.fuse(inv, equipped, "Polvo:0*", 3)
		assert(result == "Polvo:1*", "fundiu para " .. tostring(result))
		assert(inv["Polvo:0*"] == nil and inv["Polvo:1*"] ~= nil and inv["Polvo:1*"].n == 1)
		-- sem Brilhante, o resultado também não é Brilhante
		inv = {}
		equipped = {}
		P.add(inv, "Polvo:0", 0)
		P.add(inv, "Polvo:0", 0)
		P.add(inv, "Polvo:0", 0)
		assert(P.fuse(inv, equipped, "Polvo:0", 3) == "Polvo:1")
		assert(inv["Polvo:1*"] == nil, "fusão normal não cria Brilhante")
		-- grau máximo não funde; menos de 3 não funde
		inv = {}
		equipped = {}
		P.add(inv, "Polvo:2*", 0)
		P.add(inv, "Polvo:2*", 0)
		P.add(inv, "Polvo:2*", 0)
		assert(P.fuse(inv, equipped, "Polvo:2*", 3) == nil, "grau 2 é o teto")
		inv = {}
		P.add(inv, "Polvo:0*", 0)
		P.add(inv, "Polvo:0*", 0)
		assert(P.fuse(inv, equipped, "Polvo:0*", 3) == nil, "2 não fundem")
	end)

	test("fusão não muda a contagem de itens: 3 pets entram, 1 sai", function()
		local inv: any = {}
		local equipped: { string } = {}
		for _ = 1, 3 do
			P.add(inv, "Tartaruga:1*", 0)
		end
		local before = 0
		for _, entry in inv do
			before += entry.n
		end
		P.fuse(inv, equipped, "Tartaruga:1*", 3)
		local after = 0
		for _, entry in inv do
			after += entry.n
		end
		assert(before == 3 and after == 1, "3 -> 1")
	end)

	test("missing diz onde conseguir: ovo do pet, fusão do grau, evento da Festiva", function()
		local idx = Index.newState()
		local petSource = missingSource(idx, "Pets", "Patinho:0")
		assert(string.find(petSource, "Ovo Praia") ~= nil, "ovo do Patinho: " .. petSource)
		assert(string.find(petSource, "50%%") ~= nil, "chance do ovo: " .. petSource)
		local fuseSource = missingSource(idx, "Pets", "Polvo:1")
		assert(string.find(fuseSource, "Fundir 3 Polvo") ~= nil, "fusão: " .. fuseSource)
		local festiva = missingSource(idx, "Variantes", "Festiva")
		assert(string.find(festiva, "evento") ~= nil, "festiva: " .. festiva)
		local dourada = missingSource(idx, "Variantes", "Dourada")
		assert(string.find(dourada, "1%%") ~= nil, "dourada: " .. dourada)
		local arcoiris = missingSource(idx, "Variantes", "Arco-íris")
		assert(string.find(arcoiris, "0,2%%") ~= nil, "arco-íris: " .. arcoiris)
		local tema = missingSource(idx, "Temas", "Piscina de Planetas")
		assert(string.find(tema, "Fase 7") ~= nil, "tema planetas: " .. tema)
		local formato = missingSource(idx, "Formatos", "Cruz")
		assert(string.find(formato, "fase 8") ~= nil, "formato cruz: " .. formato)
		local quadrada = missingSource(idx, "Formatos", "Quadrada")
		assert(string.find(quadrada, "Fases 1%-2") ~= nil, "quadrada: " .. quadrada)
		local brilhante = missingSource(idx, "Brilhantes", "Dragão")
		assert(string.find(brilhante, "Ovo Abismo") ~= nil, "ovo do dragão: " .. brilhante)
		assert(string.find(brilhante, "nunca à venda") ~= nil, "brilhante não vende: " .. brilhante)
	end)

	test("selos: tema só com piscina limpa; marcos de % ao completar", function()
		local idx = Index.newState()
		local badges = Index.badges(idx)
		assert(badges.themes["Piscina de Bolinhas"] == false, "sem selo no início")
		for _, m in badges.milestones do
			assert(m.earned == false, "sem marco no início")
		end
		-- ver o tema não dá selo; limpar dá
		Index.markTheme(idx, "Piscina de Bolinhas")
		assert(Index.badges(idx).themes["Piscina de Bolinhas"] == false, "só ver não dá selo")
		Index.markTheme(idx, "Piscina de Bolinhas", true)
		assert(Index.badges(idx).themes["Piscina de Bolinhas"] == true, "limpar dá selo")
		-- coleção completa: 100% e os 4 marcos
		for _, pet in Config.Pets.List do
			for tier = 0, 2 do
				Index.markPet(idx, pet.Id, tier)
			end
			Index.markPet(idx, pet.Id, 0, true)
		end
		for _, v in Config.Mutations.Variants do
			Index.markVariant(idx, v.Id)
		end
		for _, theme in Config.Themes do
			Index.markTheme(idx, theme.Name, true)
		end
		for _, shape in PoolShapes.list() do
			Index.markFormat(idx, shape)
		end
		local c = Index.counts(idx)
		assert(c.total.found == 57 and c.pct == 100, "completo: " .. c.total.found .. " / " .. c.pct .. "%")
		assert(#Index.missing(idx) == 0, "nada faltando")
		for _, m in Index.badges(idx).milestones do
			assert(m.earned == true, "marco " .. m.pct .. "% ganho")
		end
	end)

	test("restore do índice ignora lixo e mantém o válido", function()
		local idx = Index.restore({
			pets = { ["Patinho:0"] = true, ["X:9"] = true, ["Patinho:3"] = true },
			shiny = { ["Dragão"] = true, Inexistente = true },
			formats = { Quadrada = true, Anel = true },
			themes = "nada",
			variants = { Dourada = true },
		})
		assert(idx.pets["Patinho:0"] == true and idx.pets["X:9"] == nil and idx.pets["Patinho:3"] == nil)
		assert(idx.shiny["Dragão"] == true and idx.shiny["Inexistente"] == nil)
		assert(idx.formats["Quadrada"] == true and idx.formats["Anel"] == nil)
		assert(next(idx.themes) == nil, "tema inválido some")
		assert(idx.variants["Dourada"] == true)
		local empty = Index.restore(nil)
		assert(Index.counts(empty).total.found == 0, "restore(nil) é vazio")
	end)

	test("variantes: marcar Dourada, Arco-íris e Festiva soma no total", function()
		local idx = Index.newState()
		Index.markVariant(idx, "Dourada")
		assert(Index.counts(idx).variants.found == 1)
		Index.markVariant(idx, "Festiva")
		Index.markVariant(idx, "Arco-íris")
		assert(Index.counts(idx).variants.found == 3, "3 variantes")
		assert(missingIds(idx, "Variantes")["Dourada"] == nil, "dourada some da lista")
		Index.markVariant(idx, "Inexistente")
		assert(Index.counts(idx).variants.found == 3, "variante inválida não conta")
	end)

	test("nomes para mostrar: grau e Brilhante não se confundem", function()
		assert(Index.displayName("Patinho", 0, false) == "Patinho")
		assert(Index.displayName("Patinho", 1, false) == "Patinho Dourado")
		assert(Index.displayName("Patinho", 2, false) == "Patinho Arco-íris")
		assert(Index.displayName("Patinho", 0, true) == "Patinho Brilhante")
		assert(Index.displayName("Patinho", 1, true) == "Patinho Dourado Brilhante")
		assert(Index.displayName("Dragão", 2, true) == "Dragão Arco-íris Brilhante")
	end)
end

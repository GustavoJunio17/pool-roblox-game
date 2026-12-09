--!strict
-- Troca (v0.19.0): guia de valor, validação de oferta, sessão de dois lados com
-- confirmação dupla, execução atômica, amostras de mutação e cooldown.
local Config = require("../../src/shared/Config/Game")
local TradeRules = require("../../src/shared/Logic/TradeRules")
local PetRules = require("../../src/shared/Logic/PetRules")
local StatueRules = require("../../src/shared/Logic/StatueRules")

local T = TradeRules.new(Config)
local Pets = PetRules.new(Config)
local Statues = StatueRules.new(Config)
local D = TradeRules.DEFAULTS

local function bundle(pets: any, equipped: { string }, statues: any, pedestals: { string }, samples: any): any
	return {
		pets = pets or {},
		equipped = equipped or {},
		statues = statues or {},
		pedestals = pedestals or {},
		samples = samples or {},
	}
end

local function richBundle(): any
	local pets: any = {}
	Pets.add(pets, "Dragão:2", 0)
	Pets.add(pets, "Tubarão:0", 1000)
	Pets.add(pets, "Patinho:0", 0)
	Pets.add(pets, "Patinho:0", 0)
	local statues: any = {}
	Statues.add(statues, "Coletor", "Lendário", 2)
	Statues.add(statues, "Moeda", "Comum", 0)
	return bundle(pets, { "Dragão:2" }, statues, { "Moeda:Comum:0", "", "", "", "", "", "", "" }, { Dourada = 3, ["Arco-íris"] = 1 })
end

local function poorBundle(): any
	local pets: any = {}
	Pets.add(pets, "Peixinho:0", 0)
	return bundle(pets, {}, {}, { "", "", "", "", "", "", "", "" }, { Festiva = 2 })
end

return function(test: (string, () -> ()) -> ())
	test("guia de valor: pet lendário vale mais que épico, que vale mais que comum", function()
		local dragon = T.valuePet("Dragão:0", 0)
		local shark = T.valuePet("Tubarão:0", 0)
		local duck = T.valuePet("Patinho:0", 0)
		assert(dragon > shark, "Dragão > Tubarão")
		assert(shark > duck, "Tubarão > Patinho")
		assert(duck == D.PetRarityBase.Comum, "Patinho Nv 1 vale a base do Comum")
		assert(dragon == D.PetRarityBase["Lendário"], "Dragão Nv 1 vale a base do Lendário")
	end)

	test("guia de valor: grau e nível aumentam o valor do pet", function()
		local normal = T.valuePet("Dragão:0", 0)
		local golden = T.valuePet("Dragão:1", 0)
		local rainbow = T.valuePet("Dragão:2", 0)
		assert(golden > normal and rainbow > golden, "Dourado e Arco-íris multiplicam")
		assert(T.valuePet("Patinho:0", 0) < T.valuePet("Patinho:0", 10000), "nível alto vale mais")
	end)

	test("guia de valor: estátua lendária arco-íris vale mais que comum normal", function()
		local best = T.valueStatue("Coletor:Lendário:2")
		local worst = T.valueStatue("Coletor:Comum:0")
		assert(best > worst)
		assert(worst == D.StatueBase, "Comum Normal vale a base")
		assert(best == D.StatueBase * 5 * 5, "Lendário x5, Arco-íris x5")
		assert(T.valueStatue("Inexistente:Comum:0") == 0, "chave inválida vale 0")
	end)

	test("guia de valor: amostra arco-íris vale mais que dourada, que vale mais que festiva", function()
		assert(T.valueSample("Arco-íris") > T.valueSample("Dourada"))
		assert(T.valueSample("Dourada") > T.valueSample("Festiva"))
		assert(T.valueSample("Dourada") == D.SampleBase * 10)
		assert(T.valueSample("Arco-íris") == D.SampleBase * 50)
		assert(T.valueSample("Festiva") == D.SampleBase * 3)
		assert(T.valueSample("Inexistente") == 0)
	end)

	test("guia de valor: oferta soma as linhas e o total dos dois lados é comparável", function()
		local a = richBundle()
		local offer = {
			{ kind = "pet", key = "Dragão:2", n = 1 },
			{ kind = "sample", key = "Arco-íris", n = 1 },
		}
		local value = T.offerValue(offer, a.pets)
		assert(value == T.valuePet("Dragão:2", 0) + T.valueSample("Arco-íris"))
		assert(T.offerValue({}, a.pets) == 0)
	end)

	test("guia completo lista pets, estátuas e amostras ordenados por valor", function()
		local entries = T.guideEntries()
		assert(#entries == 9 * 3 + 8 * 4 + 3, "27 pets + 32 estátuas + 3 amostras = 62")
		for i = 2, #entries do
			assert(entries[i - 1].value >= entries[i].value, "ordenado do maior para o menor")
		end
		assert(entries[1].key == "Dragão:2", "o mais valioso é o Dragão Arco-íris")
		assert(entries[#entries].value == D.PetRarityBase.Comum, "o menos valioso é um pet Comum Nv 1 (10 pontos)")
	end)

	test("amostras: coleta mutada concede amostras e respeita o teto de 20", function()
		local samples = T.newSamples()
		local granted = T.grantSamples(samples, { Dourada = 20 }, function() return 0 end)
		assert(granted.Dourada == 1, "20 itens x 5% = 1 amostra")
		assert(samples.Dourada == 1)
		-- sem sorte: nada
		local none = T.grantSamples(samples, { Dourada = 1 }, function() return 0.99 end)
		assert(next(none) == nil, "5% não saiu com 0.99")
		assert(samples.Dourada == 1)
		-- teto: 19 amostras guardadas, só cabe 1
		samples["Arco-íris"] = 18
		local capped = T.grantSamples(samples, { Dourada = 100 }, function() return 0 end)
		assert(capped.Dourada == 1, "só cabe 1 até o teto de 20")
		assert(T.sampleCount(samples) == 20)
		assert(next(T.grantSamples(samples, { Dourada = 100 }, function() return 0 end)) == nil, "no teto, nada mais")
	end)

	test("amostras: restore só aceita variantes conhecidas e até o teto", function()
		local back = T.restoreSamples({ Dourada = 5, ["Arco-íris"] = 30, Inexistente = 3, Festiva = "x" })
		assert(back.Dourada == 5)
		assert(back["Arco-íris"] == 15, "15 cabem até o teto de 20")
		assert(back.Inexistente == nil and back.Festiva == nil)
		assert(next(T.restoreSamples(nil)) == nil)
		assert(next(T.restoreSamples("nada")) == nil)
	end)

	test("validação: oferta válida passa; vazia, longa demais ou inválida não", function()
		local a = richBundle()
		assert(T.validateOffer(a, { { kind = "pet", key = "Patinho:0", n = 1 } }))
		assert(not T.validateOffer(a, {}), "oferta vazia")
		local long: any = {}
		for _ = 1, D.MaxOfferLines + 1 do
			table.insert(long, { kind = "sample", key = "Dourada", n = 1 })
		end
		assert(not T.validateOffer(a, long), "mais linhas que o máximo")
		assert(not T.validateOffer(a, { { kind = "pet", key = "Inexistente:0", n = 1 } }))
		assert(not T.validateOffer(a, { { kind = "bola", key = "Dourada", n = 1 } }))
		assert(not T.validateOffer(a, { { kind = "sample", key = "Dourada", n = 0 } }))
	end)

	test("validação: não dá para oferecer mais do que se tem (pet, estátua, amostra)", function()
		local a = richBundle()
		assert(not T.validateOffer(a, { { kind = "pet", key = "Patinho:0", n = 3 } }), "só tem 2 patinhos")
		assert(T.validateOffer(a, { { kind = "pet", key = "Patinho:0", n = 2 } }))
		assert(not T.validateOffer(a, { { kind = "statue", key = "Moeda:Comum:0", n = 3 } }), "1 no inventário + 1 no pedestal = 2")
		assert(not T.validateOffer(a, { { kind = "sample", key = "Dourada", n = 4 } }), "só tem 3 amostras Dourada")
	end)

	test("validação: estátua no pedestal conta como possuída", function()
		local a = richBundle()
		-- Moeda Comum: 1 no inventário (n=1) + 1 no pedestal = 2 disponíveis
		assert(T.validateOffer(a, { { kind = "statue", key = "Moeda:Comum:0", n = 2 } }))
		assert(not T.validateOffer(a, { { kind = "statue", key = "Moeda:Comum:0", n = 3 } }))
		assert(not T.validateOffer(a, { { kind = "sample", key = "Dourada", n = 4 } }), "só tem 3 amostras Dourada")
	end)

	test("sessão: mudar a oferta desconfirma os dois lados", function()
		local s = T.newSession(1, 11, 22, 0)
		assert(T.sideOf(s, 11) == "a" and T.sideOf(s, 22) == "b" and T.sideOf(s, 33) == nil)
		assert(T.addLine(s, "a", { kind = "sample", key = "Dourada", n = 1 }, 1))
		assert(T.addLine(s, "b", { kind = "sample", key = "Festiva", n = 1 }, 1))
		assert(not T.confirm(s, "a", 2), "só um confirmou")
		assert(s.confirmA and not s.confirmB)
		assert(T.addLine(s, "a", { kind = "sample", key = "Dourada", n = 1 }, 3), "adiciona mais")
		assert(not s.confirmA, "mudar a oferta desconfirma")
		T.confirm(s, "a", 4)
		assert(s.confirmA and not s.confirmB, "só A confirmou")
		assert(T.confirm(s, "b", 5), "agora os dois confirmaram")
		assert(T.addLine(s, "a", { kind = "sample", key = "Dourada", n = 1 }, 6), "ainda dá para mudar antes de executar")
		assert(not s.confirmA and not s.confirmB, "mudar depois de confirmar desconfirma de novo")
	end)

	test("sessão: remover linha e expiração por tempo", function()
		local s = T.newSession(1, 11, 22, 0)
		assert(T.addLine(s, "a", { kind = "sample", key = "Dourada", n = 1 }, 1))
		assert(not T.removeLine(s, "a", 2, 2), "índice fora")
		assert(T.removeLine(s, "a", 1, 2))
		assert(#s.offerA == 0)
		assert(not T.expired(s, 2 + D.SessionTimeoutSeconds - 1))
		assert(T.expired(s, 2 + D.SessionTimeoutSeconds))
	end)

	test("execução: troca completa move tudo e desequipa o pet trocado com XP", function()
		local a = richBundle()
		local b = poorBundle()
		local s = T.newSession(1, 11, 22, 0)
		assert(T.addLine(s, "a", { kind = "pet", key = "Dragão:2", n = 1 }, 1))
		assert(T.addLine(s, "a", { kind = "sample", key = "Dourada", n = 2 }, 1))
		assert(T.addLine(s, "b", { kind = "pet", key = "Peixinho:0", n = 1 }, 1))
		assert(T.addLine(s, "b", { kind = "sample", key = "Festiva", n = 1 }, 1))
		T.confirm(s, "a", 2)
		assert(s.confirmA and not s.confirmB, "só um confirmou")
		assert(not T.execute(s, a, b), "só um confirmou: não executa")
		assert(T.confirm(s, "b", 3))
		local ok, reason = T.execute(s, a, b)
		assert(ok, tostring(reason))
		assert(s.status == "done")
		assert(a.pets["Dragão:2"] == nil, "dragão saiu de A")
		assert(#a.equipped == 0, "desequipou ao trocar")
		assert(b.pets["Dragão:2"] ~= nil and b.pets["Dragão:2"].n == 1, "dragão chegou em B")
		assert(a.pets["Peixinho:0"] ~= nil, "peixinho chegou em A")
		assert(b.pets["Peixinho:0"] == nil)
		assert(a.samples.Dourada == 1, "3 - 2 = 1")
		assert(b.samples.Dourada == 2 and b.samples.Festiva == 1, "amostras trocaram de lado")
		assert(a.samples.Festiva == 1)
	end)

	test("execução: estátua no pedestal sai do pedestal e vai para o inventário do outro", function()
		local a = richBundle()
		local b = poorBundle()
		local s = T.newSession(1, 11, 22, 0)
		assert(T.addLine(s, "a", { kind = "statue", key = "Moeda:Comum:0", n = 2 }, 1))
		assert(T.addLine(s, "b", { kind = "sample", key = "Festiva", n = 1 }, 1))
		T.confirm(s, "a", 2)
		assert(T.confirm(s, "b", 3), "os dois confirmaram")
		local ok, reason = T.execute(s, a, b)
		assert(ok, tostring(reason))
		assert(a.statues["Moeda:Comum:0"] == nil, "saiu do inventário")
		assert(a.pedestals[1] == "", "saiu do pedestal")
		assert(b.statues["Moeda:Comum:0"] == 2, "chegou no inventário de B")
	end)

	test("execução atômica: item perdido entre oferta e confirmação cancela tudo", function()
		local a = richBundle()
		local b = poorBundle()
		local s = T.newSession(1, 11, 22, 0)
		assert(T.addLine(s, "a", { kind = "pet", key = "Dragão:2", n = 1 }, 1))
		assert(T.addLine(s, "b", { kind = "pet", key = "Peixinho:0", n = 1 }, 1))
		T.confirm(s, "a", 2)
		assert(T.confirm(s, "b", 3), "os dois confirmaram")
		-- entre a oferta e a execução, A perdeu o dragão (fundiu, vendeu, presenteou)
		a.pets["Dragão:2"] = nil
		a.equipped = {}
		local ok, reason = T.execute(s, a, b)
		assert(not ok, "não pode executar sem o item")
		assert(reason == "notOwned")
		assert(s.status == "open", "sessão continua aberta para corrigir")
		assert(b.pets["Peixinho:0"] ~= nil, "nada saiu de B")
		assert(a.pets["Peixinho:0"] == nil, "nada chegou em A")
	end)

	test("execução: os dois lados precisam oferecer algo", function()
		local a = richBundle()
		local b = poorBundle()
		local s = T.newSession(1, 11, 22, 0)
		assert(T.addLine(s, "a", { kind = "pet", key = "Patinho:0", n = 1 }, 1))
		T.confirm(s, "a", 2)
		assert(T.confirm(s, "b", 3), "os dois confirmaram")
		local ok, reason = T.execute(s, a, b)
		assert(not ok and reason == "empty", "um lado vazio não é troca")
		assert(a.pets["Patinho:0"].n == 2, "nada se moveu")
	end)

	test("cooldown: 10 s entre trocas concluídas, por jogador", function()
		assert(T.cooldownOk(nil, 100), "nunca trocou")
		assert(not T.cooldownOk(100, 105), "5 s depois ainda está em cooldown")
		assert(not T.cooldownOk(100, 109.9))
		assert(T.cooldownOk(100, 110), "10 s depois liberou")
		assert(T.cooldownOk(100, 200))
	end)

	test("snapshot: cliente recebe ofertas com título, valor e totais dos dois lados", function()
		local a = richBundle()
		local b = poorBundle()
		local s = T.newSession(7, 11, 22, 0)
		assert(T.addLine(s, "a", { kind = "pet", key = "Dragão:2", n = 1 }, 1))
		assert(T.addLine(s, "b", { kind = "sample", key = "Festiva", n = 2 }, 1))
		local snap = T.snapshot(s, a, b, "Ana", "Beto")
		assert(snap.id == 7 and snap.nameA == "Ana" and snap.nameB == "Beto")
		assert(snap.offerA[1].title == "Dragão Arco-íris")
		assert(snap.offerA[1].value == T.valuePet("Dragão:2", 0))
		assert(snap.offerB[1].title == "Festiva (Amostra)")
		assert(snap.valueA == snap.offerA[1].value)
		assert(snap.valueB == 2 * T.valueSample("Festiva"))
		assert(snap.confirmA == false and snap.confirmB == false)
	end)

	test("títulos e detalhes: pet com nível, estátua com buff, amostra sem valor de venda", function()
		local a = richBundle()
		assert(T.lineTitle({ kind = "pet", key = "Dragão:2", n = 1 }) == "Dragão Arco-íris")
		assert(T.lineTitle({ kind = "pet", key = "Patinho:0", n = 1 }) == "Patinho")
		assert(T.lineTitle({ kind = "statue", key = "Coletor:Lendário:2", n = 1 }) == "Coletor Lendário Arco-íris")
		local detail = T.lineDetail({ kind = "pet", key = "Tubarão:0", n = 1 }, a.pets)
		assert(string.find(detail, "Épico") ~= nil and string.find(detail, "Nv ") ~= nil)
		assert(string.find(T.lineDetail({ kind = "sample", key = "Dourada", n = 1 }, nil), "sem valor de venda") ~= nil)
	end)
end

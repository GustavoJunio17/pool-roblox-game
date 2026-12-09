--!strict
-- Passe da temporada (v0.19.0): XP, tiers, resgates grátis/premium, virada de temporada.
local Config = require("../../src/shared/Config/Game")
local SeasonPass = require("../../src/shared/Logic/SeasonPass")
local GameRules = require("../../src/shared/Logic/GameRules")
local PoolRules = require("../../src/shared/Logic/PoolRules")
local PetRules = require("../../src/shared/Logic/PetRules")
local MetaRules = require("../../src/shared/Logic/MetaRules")
local StatueRules = require("../../src/shared/Logic/StatueRules")
local Mutations = require("../../src/shared/Logic/Mutations")
local SocialRules = require("../../src/shared/Logic/SocialRules")

local R = GameRules.new(Config, PoolRules, PetRules, MetaRules, StatueRules, Mutations, SocialRules)
local P = SeasonPass.new()
local D = SeasonPass.DEFAULTS

local function fresh(): any
	return P.newState("S1")
end

return function(test: (string, () -> ()) -> ())
	test("tiers: XP acumulado por tier e tier atual", function()
		assert(P.xpForTier(0) == 0)
		assert(P.xpForTier(1) == 150)
		assert(P.xpForTier(10) == 3800)
		assert(P.xpForTier(99) == 3800, "acima do máximo volta o último")
		local pass = fresh()
		assert(P.tierAt(pass) == 0)
		pass.xp = 149
		assert(P.tierAt(pass) == 0)
		pass.xp = 150
		assert(P.tierAt(pass) == 1)
		pass.xp = 3799
		assert(P.tierAt(pass) == 9)
		pass.xp = 3800
		assert(P.tierAt(pass) == 10)
		pass.xp = 99999
		assert(P.tierAt(pass) == 10)
	end)

	test("progresso: XP dentro do tier e quanto falta", function()
		local pass = fresh()
		pass.xp = 200
		local into, needed = P.progress(pass)
		assert(into == 50 and needed == 150, "200 XP = 50 dentro do tier 1, faltam 150 para o 2")
		pass.xp = 3800
		local intoMax, neededMax = P.progress(pass)
		assert(intoMax == 0 and neededMax == 0, "no máximo não falta nada")
	end)

	test("limpar fase dá 15 XP; missão 20; evento 5 com 100+ itens, 0 sem participar", function()
		local pass = fresh()
		assert(P.awardClear(pass) == 15 and pass.xp == 15)
		assert(P.awardMission(pass) == 20 and pass.xp == 35)
		assert(P.awardEvent(pass, 99) == 0 and pass.xp == 35, "99 itens não é participação")
		assert(P.awardEvent(pass, 100) == 5 and pass.xp == 40)
		assert(P.awardEvent(pass, 5000) == 5, "participar mais não dá mais XP")
	end)

	test("coletar: 1 XP a cada 500 itens, teto de 15 por piscina, fração guardada", function()
		local pass = fresh()
		assert(P.awardCollected(pass, 499) == 0, "499 itens ainda não fecham 1 XP")
		assert(P.awardCollected(pass, 1) == 1, "500 itens = 1 XP")
		assert(pass.xp == 1)
		assert(P.awardCollected(pass, 1000) == 2 and pass.xp == 3)
		-- teto: 15 XP por piscina = 7.500 itens; o resto da piscina não dá mais XP
		assert(P.awardCollected(pass, 100000) == 12, "só cabem mais 12 até o teto de 15")
		assert(pass.xp == 15)
		assert(P.awardCollected(pass, 5000) == 0, "teto atingido: coletar mais não dá XP")
		-- piscina nova: o teto recomeça (a fração de 500 que sobrou continua valendo)
		P.onPoolReset(pass)
		assert(P.awardCollected(pass, 500) == 1 and pass.xp == 16)
	end)

	test("ritmo: jogador regular (~160 XP/dia) leva ~3 semanas ao tier 10, não um fim de semana", function()
		local pass = fresh()
		-- um dia regular: 4 fases limpas com a coleta cheia + 1 missão + 4 eventos
		local function day()
			for _ = 1, 4 do
				P.awardClear(pass)
				P.awardCollected(pass, 7500) -- teto de 15 XP por piscina
				P.onPoolReset(pass)
			end
			P.awardMission(pass)
			for _ = 1, 4 do
				P.awardEvent(pass, 500)
			end
		end
		for _ = 1, 7 do
			day()
		end
		assert(pass.xp == 7 * 160, "160 XP por dia regular")
		assert(P.tierAt(pass) == 4, "em 7 dias chega no tier 4, longe do 10")
		for _ = 1, 17 do
			day()
		end
		assert(P.tierAt(pass) == 10, "em 24 dias chega no tier 10, quase no fim da temporada")
	end)

	test("recompensas listadas: grátis soma 165 gemas + Foca; premium 200 gemas + Tubarão e Dragão Dourado", function()
		local freeGems = 0
		local premiumGems = 0
		for tier = 1, 10 do
			local free = P.reward(tier, "free")
			local premium = P.reward(tier, "premium")
			assert(free ~= nil and premium ~= nil, "todo tier tem as duas trilhas")
			freeGems += free.gems or 0
			premiumGems += premium.gems or 0
		end
		assert(freeGems == 165)
		assert(premiumGems == 200)
		local free10 = P.reward(10, "free")
		assert(free10 ~= nil and free10.pet == "Foca:0" and (free10.gems or 0) == 0)
		local prem5 = P.reward(5, "premium")
		assert(prem5 ~= nil and prem5.pet == "Tubarão:0")
		local prem10 = P.reward(10, "premium")
		assert(prem10 ~= nil and prem10.pet == "Dragão:1")
		-- cada pet da recompensa existe de verdade (chave válida no inventário)
		for tier = 1, 10 do
			for _, track in { "free", "premium" } do
				local reward = P.reward(tier, track)
				if reward and reward.pet then
					assert(R.Pets.valid(reward.pet), "recompensa inválida: " .. reward.pet)
				end
			end
		end
		assert(P.reward(0, "free") == nil and P.reward(11, "premium") == nil)
		assert(P.rewardText({ gems = 10 }) == "10 gemas")
		assert(P.rewardText({ pet = "Foca:0" }) == "Pet Foca")
		assert(P.rewardText({ pet = "Dragão:1" }) == "Pet Dragão Dourado")
	end)

	test("resgate grátis: só com tier alcançado, uma vez só", function()
		local pass = fresh()
		local _, locked = P.claim(pass, 1, "free")
		assert(locked == "Locked", "sem XP o tier 1 está trancado")
		pass.xp = 150
		local reward, reason = P.claim(pass, 1, "free")
		assert(reason == nil and reward ~= nil and reward.gems == 5, "tier 1 grátis = 5 gemas, exatas")
		local _, claimed = P.claim(pass, 1, "free")
		assert(claimed == "Claimed", "não resgata duas vezes")
		local _, invalid = P.claim(pass, 0, "free")
		assert(invalid == "Invalid")
		local _, invalidTrack = P.claim(pass, 1, "gold")
		assert(invalidTrack == "Invalid")
	end)

	test("resgate premium: trancado sem o passe; com o passe, libera os tiers já alcançados", function()
		local pass = fresh()
		pass.xp = 3800 -- tier 10 alcançado, mas sem o passe premium
		local _, need = P.claim(pass, 10, "premium")
		assert(need == "NeedPass")
		assert(#P.claimable(pass, "premium") == 0)
		-- comprou o passe no meio da temporada: os 10 tiers premium ficam resgatáveis
		P.setPremium(pass, true)
		assert(#P.claimable(pass, "premium") == 10, "compra retroativa: tudo que já alcançou libera")
		local reward, reason = P.claim(pass, 10, "premium")
		assert(reason == nil and reward ~= nil and reward.pet == "Dragão:1")
		local _, claimed = P.claim(pass, 10, "premium")
		assert(claimed == "Claimed")
		-- a trilha grátis não precisa do passe
		assert(#P.claimable(pass, "free") == 10)
	end)

	test("virada de temporada: progresso zera e recompensa não resgatada expira", function()
		local pass = fresh()
		pass.xp = 3800
		P.setPremium(pass, true)
		P.claim(pass, 1, "free")
		assert(not P.needsRollover(pass, "S1"))
		assert(P.needsRollover(pass, "S2"))
		local next = P.rollover(pass, "S2")
		assert(next.seasonId == "S2" and next.xp == 0 and next.premium == false)
		assert(next.claimedFree[1] == nil, "o resgate da temporada passada não volta")
		assert(P.tierAt(next) == 0)
		-- o save antigo também volta zerado
		local restored = P.restore(P.serialize(pass), "S2")
		assert(restored.xp == 0 and restored.seasonId == "S2")
	end)

	test("salvar e restaurar: guarda XP, resgates e teto de coleta; premium NÃO é salvo", function()
		local pass = fresh()
		pass.xp = 600
		P.setPremium(pass, true)
		P.claim(pass, 1, "free")
		P.claim(pass, 2, "premium")
		P.awardCollected(pass, 1200)
		local saved = P.serialize(pass)
		assert(saved.premium == nil, "a posse do passe vem do Roblox, não do save")
		assert(saved.seasonId == "S1" and saved.xp == 602 and saved.claimedFree[1] == true)
		assert(saved.claimedPremium[2] == true and saved.collectXpPool == 2)
		local back = P.restore(saved, "S1")
		assert(back.xp == 602 and back.claimedFree[1] == true and back.claimedPremium[2] == true)
		assert(back.collectXpPool == 2 and back.premium == false)
		-- save corrompido vira o padrão, sem quebrar
		local broken = P.restore({ seasonId = "S1", xp = "muito", claimedFree = { "x" } }, "S1")
		assert(broken.xp == 0 and broken.claimedFree[1] == nil)
		assert(P.restore(nil, "S1").xp == 0)
	end)

	test("temporada: antes, durante e depois, com tempo restante", function()
		local season = D.Season
		assert(P.status(season, season.StartUnix - 1) == "upcoming")
		assert(P.status(season, season.StartUnix) == "active")
		assert(P.status(season, P.seasonEnd(season) - 1) == "active")
		assert(P.status(season, P.seasonEnd(season)) == "ended")
		assert(P.seasonEnd(season) == season.StartUnix + 30 * 86400, "temporada de 30 dias")
		assert(P.timeLeft(season, season.StartUnix) == 30 * 86400)
		assert(P.timeLeft(season, P.seasonEnd(season)) == 0)
	end)

	test("snapshot: tudo que a janela precisa, com flags de resgate por tier", function()
		local pass = fresh()
		pass.xp = 200 -- tier 1, 50 XP dentro
		P.setPremium(pass, true)
		local snap = P.snapshot(pass, D.Season, D.Season.StartUnix + 100)
		assert(snap.seasonId == "S1" and snap.status == "active" and snap.tier == 1)
		assert(snap.xpIntoTier == 50 and snap.xpForNext == 150)
		assert(#snap.tiers == 10)
		assert(snap.tiers[1].freeClaimable == true and snap.tiers[1].premiumClaimable == true)
		assert(snap.tiers[1].free.gems == 5 and snap.tiers[10].premium.pet == "Dragão:1")
		assert(snap.tiers[2].freeClaimable == false and snap.tiers[2].reached == false)
		P.claim(pass, 1, "free")
		local snap2 = P.snapshot(pass, D.Season, D.Season.StartUnix + 100)
		assert(snap2.tiers[1].freeClaimed == true and snap2.tiers[1].freeClaimable == false)
	end)
end

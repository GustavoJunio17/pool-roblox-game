--!strict
-- Loja (impulsos e visuais), base, prêmio diário e missões.
local Config = require("../../src/shared/Config/Game")
local GameRules = require("../../src/shared/Logic/GameRules")
local PoolRules = require("../../src/shared/Logic/PoolRules")
local PetRules = require("../../src/shared/Logic/PetRules")
local MetaRules = require("../../src/shared/Logic/MetaRules")
local BaseProgress = require("../../src/shared/Logic/BaseProgress")

local R = GameRules.new(Config, PoolRules, PetRules, MetaRules)
local M = R.Meta

return function(test: (string, () -> ()) -> ())
	test("impulso cobra gemas, vale enquanto dura e soma tempo", function()
		local s = R.newState()
		assert(not M.buyBoost(s, "Turbo"))
		s.gems = 100
		local base = R.stat(s, "Collector")
		assert(M.buyBoost(s, "Turbo") and R.stat(s, "Collector") == base * 2)
		assert(M.buyBoost(s, "Turbo") and s.boosts.Turbo == 600)
		assert(not M.tickBoosts(s, 599))
		assert(M.tickBoosts(s, 5) and R.stat(s, "Collector") == base)
	end)

	test("visual é comprado uma vez e pode ser trocado de volta", function()
		local s = R.newState()
		local ok, reason = M.useCosmetic(s, "SkinCandy")
		assert(not ok and reason == "NoCoins")
		s.coins = 2500
		assert(M.useCosmetic(s, "SkinCandy") and s.skin == "SkinCandy" and s.coins == 500)
		assert(M.useCosmetic(s, "SkinClassic") and s.skin == "SkinClassic")
		assert(M.useCosmetic(s, "SkinCandy") and s.coins == 500, "não cobra de novo")
		assert(not M.useCosmetic(s, "Falso"))
	end)

	test("enfeites da base aparecem conforme a soma dos níveis", function()
		local p = BaseProgress.get(Config, {})
		assert(p.total == 0 and p.max == 18 and p.stage == 0 and p.next and p.next.Levels == 3)
		p = BaseProgress.get(Config, { Plant = 3, House = 2, Garden = 1 })
		assert(p.total == 6 and p.stage == 2 and p.next and p.next.Levels == 10)
		p = BaseProgress.get(Config, { Plant = 3, House = 3, Garden = 3, Fountain = 3, PetHouse = 3, Statue = 3 })
		assert(p.stage == #Config.Base.Milestones and p.next == nil)
		assert(Config.Base.Milestones[#Config.Base.Milestones].Levels == p.max, "o último marco é a base completa")
	end)

	test("construções cobram, melhoram até o nível 3 e dão efeito", function()
		local s = R.newState()
		assert(not M.build(s, "Garden"))
		s.coins = 1e9
		assert(M.build(s, "Garden") and M.build(s, "Garden") and M.build(s, "Garden"))
		local ok, reason = M.build(s, "Garden")
		assert(not ok and reason == "MaxLevel")
		s.carried, s.carriedValue, s.coins = 100, 100, 0
		assert(R.sell(s) == 140)
		s.coins = 1e9
		for _ = 1, 3 do
			M.build(s, "PetHouse")
		end
		assert(R.petSlots(s) == Config.Pets.MaxEquipped + 1)
	end)

	test("usina enche o cofre até o limite e rende fora do jogo conforme a casa", function()
		local s = R.newState()
		M.produce(s, 1, 100)
		assert(s.bank == 0)
		s.buildings.Plant = 1
		M.produce(s, 1, 10)
		assert(math.abs(s.bank - 6) < 1e-6)
		M.produce(s, 1, 1e9)
		assert(math.abs(s.bank - 0.6 * Config.Base.BankSeconds) < 1e-6)
		assert(M.collectBank(s) == 540 and s.coins == 540)
		s.coins, s.lastSeen = 0, 1000
		assert(M.offline(s, 1, 1000 + 7200) == 0, "sem casa não rende fora")
		s.buildings.House, s.lastSeen = 1, 1000
		assert(M.offline(s, 1, 1000 + 7200) == math.floor(0.6 * 3600 * 0.5))
	end)

	test("prêmio diário: uma vez por dia, sequência quebra ao faltar", function()
		local s = R.newState()
		local day = 86400
		assert(M.claimDaily(s, 100 * day) == Config.Daily[1])
		assert(M.claimDaily(s, 100 * day + 50) == 0)
		assert(M.claimDaily(s, 101 * day) == Config.Daily[2] and s.streak == 2)
		assert(M.claimDaily(s, 105 * day) == Config.Daily[1] and s.streak == 1)
	end)

	test("missões avançam, pagam gemas e são repostas", function()
		local s = R.newState()
		assert(#s.missions == Config.Missions.Active)
		assert(M.claimMission(s, 1) == 0)
		local first = s.missions[1]
		M.progress(s, first.kind, 1e9)
		assert(first.progress == first.goal)
		assert(M.claimMission(s, 1) > 0 and s.gems > 0 and #s.missions == Config.Missions.Active)
		assert(M.mission(#Config.Missions.List + 1).goal > M.mission(1).goal)
	end)

	test("base, visuais, impulsos e missões sobrevivem ao salvamento e ao rebirth", function()
		local s = R.newState()
		s.coins, s.gems = 1e9, 500
		M.build(s, "Plant")
		M.useCosmetic(s, "SkinGold")
		M.buyBoost(s, "Coins")
		s.baseColor = 3
		M.progress(s, s.missions[1].kind, 2)
		s.phase = R.rebirthPhase(0)
		R.rebirth(s)
		local back = R.deserialize(R.serialize(s))
		assert(back.buildings.Plant == 1 and back.skin == "SkinGold" and back.owned.SkinGold)
		assert(back.boosts.Coins == 300 and back.baseColor == 3)
		assert(back.missions[1].progress == s.missions[1].progress and back.issued == s.issued)
		local bad = R.deserialize({ buildings = { Plant = 99, Hack = 1 }, skin = "SkinGalaxy", baseColor = 500, missions = { 1, { kind = "x" } } })
		assert(bad.buildings.Plant == 3 and bad.buildings.Hack == nil and bad.skin == "SkinClassic")
		assert(bad.baseColor == #Config.Base.Colors and #bad.missions == Config.Missions.Active)
	end)
end

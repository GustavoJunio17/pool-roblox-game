--!strict
-- Loja (impulsos e visuais), prêmio diário e missões.
local Config = require("../../src/shared/Config/Game")
local GameRules = require("../../src/shared/Logic/GameRules")
local PoolRules = require("../../src/shared/Logic/PoolRules")
local PetRules = require("../../src/shared/Logic/PetRules")
local MetaRules = require("../../src/shared/Logic/MetaRules")
local StatueRules = require("../../src/shared/Logic/StatueRules")

local R = GameRules.new(Config, PoolRules, PetRules, MetaRules, StatueRules)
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

	test("visuais, impulsos e missões sobrevivem ao salvamento e ao rebirth", function()
		local s = R.newState()
		s.coins, s.gems = 1e9, 500
		M.useCosmetic(s, "SkinGold")
		M.buyBoost(s, "Coins")
		M.progress(s, s.missions[1].kind, 2)
		s.phase = R.rebirthPhase(0)
		R.rebirth(s)
		local back = R.deserialize(R.serialize(s))
		assert(back.skin == "SkinGold" and back.owned.SkinGold)
		assert(back.boosts.Coins == 300)
		assert(back.missions[1].progress == s.missions[1].progress and back.issued == s.issued)
		-- save antigo (v1) com campos da base é lido sem quebrar e sem trazer a base de volta
		local bad = R.deserialize({ buildings = { Plant = 99, Hack = 1 }, skin = "SkinGalaxy", baseColor = 500,
			bank = 100, missions = { 1, { kind = "x" } } })
		assert(back.skin == "SkinGold" and bad.skin == "SkinClassic")
		assert(#bad.missions == Config.Missions.Active and next(bad.statues) == nil)
	end)
end

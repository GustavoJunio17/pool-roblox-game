--!strict
local Config = require("../../src/shared/Config/Game")
local GameRules = require("../../src/shared/Logic/GameRules")
local PoolRules = require("../../src/shared/Logic/PoolRules")
local PetRules = require("../../src/shared/Logic/PetRules")
local MetaRules = require("../../src/shared/Logic/MetaRules")
local ProfileManager = require("../../src/shared/Logic/ProfileManager")
local SessionLock = require("../../src/shared/Logic/SessionLock")

local R = GameRules.new(Config, PoolRules, PetRules, MetaRules)

return function(test: (string, () -> ()) -> ())
	test("salvar e carregar preserva o progresso e a piscina", function()
		local s = R.newState()
		s.coins, s.phase, s.rebirths = 999, 1, 2
		s.upgrades.Collector = 4
		R.collect(s, 0, 0, 1)
		local loaded = R.deserialize(R.serialize(s))
		assert(loaded.coins == 999 and loaded.rebirths == 2 and loaded.upgrades.Collector == 4)
		assert(loaded.carried == s.carried and loaded.pool.remaining == s.pool.remaining)
	end)

	test("dados corrompidos não quebram o carregamento", function()
		local s = R.deserialize({ coins = -5, phase = "x", upgrades = { Backpack = 1e9, Lixo = 3 }, cells = 7 })
		assert(s.coins == 0 and s.phase == 1)
		assert(s.upgrades.Backpack == R.upgradeDef("Backpack").MaxLevel and s.upgrades.Lixo == nil)
		assert(s.pool.remaining == R.phaseItems(1))
		assert(R.deserialize(nil).phase == 1)
	end)

	-- O DataStore só aceita texto, número finito, booleano e tabelas que sejam lista OU dicionário.
	local function storable(value: any, path: string)
		local kind = type(value)
		if kind == "number" then
			assert(value == value and math.abs(value) ~= math.huge, path .. " não é finito")
		elseif kind == "table" then
			local keys, texts = 0, 0
			for key, child in value do
				keys += 1
				if type(key) == "string" then
					texts += 1
				end
				storable(child, path .. "." .. tostring(key))
			end
			assert(texts == keys or (texts == 0 and keys == #value), path .. " mistura lista e dicionário")
		else
			assert(kind == "string" or kind == "boolean", path .. " é " .. kind)
		end
	end

	test("progresso completo: sair do jogo e entrar de novo devolve tudo", function()
		local records: { [string]: any } = {}
		local store = {
			update = function(key: string, transform: (any) -> any): boolean
				local new = transform(records[key])
				if new ~= nil then
					storable(new, "perfil")
					records[key] = new
				end
				return true
			end,
		}
		local function manager(jobId: string)
			return ProfileManager.new(store, {
				lock = SessionLock, jobId = jobId, lockTimeout = 100, errorRetries = 0, errorDelay = 0,
				lockRetries = 0, lockDelay = 0, now = function() return 1000 end, wait = function() end,
			})
		end

		local first = manager("A")
		assert(first:load("p") == "ok")
		local s = R.newState()
		s.coins, s.gems, s.rebirths, s.tutorial, s.music, s.sfx = 5e6, 500, 2, 5, 3, 0
		s.upgrades.Backpack = 7
		R.fillRares(s, function() return 0.3 end)
		assert(R.Meta.build(s, "House") and R.Meta.useCosmetic(s, "SkinGold") and R.Meta.useCosmetic(s, "TrailFire"))
		assert(R.hatch(s, "Abismo", 0.99) and R.Meta.buyBoost(s, "Coins"))
		s.baseColor, s.lastSeen = 4, 900
		R.Meta.claimDaily(s, 86400 * 10)
		R.collect(s, 0, 0, 1)
		assert(first:save("p", R.serialize(s), true) == "ok")

		local second = manager("B")
		local status, data = second:load("p")
		assert(status == "ok")
		local back = R.deserialize(data)
		assert(back.coins == s.coins and back.gems == s.gems and back.rebirths == 2)
		assert(back.upgrades.Backpack == 7 and back.buildings.House == 1 and back.baseColor == 4)
		assert(back.skin == "SkinGold" and back.trail == "TrailFire" and back.boosts.Coins == s.boosts.Coins)
		assert(back.equipped[1] == s.equipped[1] and back.pets[s.equipped[1]].n == 1)
		assert(back.music == 3 and back.sfx == 0 and back.tutorial == 5 and back.streak == 1)
		assert(back.pool.remaining == s.pool.remaining and back.carried == s.carried and #back.rares == #s.rares)
	end)

	test("outro servidor não rouba um perfil em uso", function()
		local records: { [string]: any } = {}
		local store = {
			update = function(key: string, transform: (any) -> any): boolean
				local new = transform(records[key])
				if new ~= nil then
					records[key] = new
				end
				return true
			end,
		}
		local function manager(jobId: string)
			return ProfileManager.new(store, {
				lock = SessionLock, jobId = jobId, lockTimeout = 100, errorRetries = 0, errorDelay = 0,
				lockRetries = 0, lockDelay = 0, now = function() return 1000 end, wait = function() end,
			})
		end
		local a, b = manager("A"), manager("B")
		assert(a:load("p") == "ok")
		assert(b:load("p") == "locked")
		assert(b:save("p", { coins = 1 }, false) == "lost")
		assert(a:save("p", { coins = 2 }, true) == "ok")
		local status, data = b:load("p")
		assert(status == "ok" and data.coins == 2)
	end)
end

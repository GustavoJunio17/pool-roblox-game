--!strict
-- Social (v0.18.0): bônus de amigos na venda e presente de pet.
local Config = require("../../src/shared/Config/Game")
local GameRules = require("../../src/shared/Logic/GameRules")
local PoolRules = require("../../src/shared/Logic/PoolRules")
local PetRules = require("../../src/shared/Logic/PetRules")
local MetaRules = require("../../src/shared/Logic/MetaRules")
local StatueRules = require("../../src/shared/Logic/StatueRules")
local Mutations = require("../../src/shared/Logic/Mutations")
local SocialRules = require("../../src/shared/Logic/SocialRules")

local R = GameRules.new(Config, PoolRules, PetRules, MetaRules, StatueRules, Mutations, SocialRules)
local S = R.Social

local function close(a: number, b: number): boolean
	return math.abs(a - b) < 1e-9
end

return function(test: (string, () -> ()) -> ())
	test("bônus de amigos: +10% por amigo, teto +40%", function()
		assert(close(S.friendsBonus(0), 0))
		assert(close(S.friendsBonus(1), 0.10))
		assert(close(S.friendsBonus(2), 0.20))
		assert(close(S.friendsBonus(4), 0.40))
		assert(close(S.friendsBonus(5), 0.40))
		assert(close(S.friendsBonus(7), 0.40))
		assert(close(S.friendsBonus(-1), 0))
	end)

	test("venda com amigos paga mais; sem amigos, igual a antes", function()
		local s = R.newState()
		s.carried = 100
		s.carriedValue = 100
		s.friends = 0
		assert(R.sell(s) == 100)
		s.carried = 100
		s.carriedValue = 100
		s.friends = 2
		assert(R.sell(s) == 120, "100 itens com 2 amigos = 120 moedas")
		s.carried = 100
		s.carriedValue = 100
		s.friends = 7
		assert(R.sell(s) == 140, "o teto é +40% mesmo com 7 amigos")
	end)

	test("amigos não são salvos: é da sessão, não do perfil", function()
		local s = R.newState()
		s.friends = 3
		local back = R.deserialize(R.serialize(s))
		assert(back.friends == 0, "quem voltar sozinho não leva o bônus")
	end)

	test("presente de pet transfere com XP, desequipa e só sai de quem tem", function()
		local from = R.newState()
		local to = R.newState()
		R.Pets.add(from.pets, "Patinho:0", 50)
		assert(R.Pets.equip(from.pets, from.equipped, "Patinho:0", R.petSlots(from)))
		assert(S.giftPet(R.Pets, from.pets, from.equipped, to.pets, "Patinho:0"))
		assert(from.pets["Patinho:0"] == nil, "saiu do remetente")
		assert(#from.equipped == 0, "desequipou")
		assert(to.pets["Patinho:0"] ~= nil and to.pets["Patinho:0"].n == 1)
		assert(to.pets["Patinho:0"].xp == 50, "o XP vai junto")
		-- não tem mais: não sai de novo; chave inválida também não
		assert(not S.giftPet(R.Pets, from.pets, from.equipped, to.pets, "Patinho:0"))
		assert(not S.giftPet(R.Pets, from.pets, from.equipped, to.pets, "Inexistente:0"))
		-- quem já tinha o pet ganha uma cópia a mais, com o maior XP
		R.Pets.add(from.pets, "Patinho:0", 10)
		R.Pets.add(to.pets, "Patinho:0", 80)
		assert(S.giftPet(R.Pets, from.pets, from.equipped, to.pets, "Patinho:0"))
		assert(to.pets["Patinho:0"].n == 3 and to.pets["Patinho:0"].xp == 80)
	end)
end

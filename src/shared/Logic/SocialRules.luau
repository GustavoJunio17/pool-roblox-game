--!strict
-- Regras sociais (v0.18.0): bônus de amigos na venda e presente de pet. Puro: não toca
-- em Players nem em RemoteEvents; o servidor resolve quem é amigo de quem e quem está
-- visitando qual lote. O presente é de PET, não de bolinha: bolinha não tem inventário,
-- ela mora na piscina — e o que se transfere é o pet, com o XP que ele já tinha.
-- Módulo puro.

local SocialRules = {}

function SocialRules.new(config: any): any
	local S = {}

	-- Bônus de venda: +PerFriend por amigo no servidor, até o teto Cap.
	function S.friendsBonus(friends: number): number
		return math.min(config.Friends.Cap, math.max(0, friends) * config.Friends.PerFriend)
	end

	-- Presente de pet: tira uma cópia do remetente (desequipa se estava em uso) e dá
	-- ao destinatário, com o XP. Retorna true quando o presente saiu. False se o
	-- remetente não tem o pet ou a chave é inválida.
	function S.giftPet(Pets: any, fromPets: any, fromEquipped: { string }, toPets: any, key: string): boolean
		if not Pets.valid(key) then
			return false
		end
		local entry = fromPets[key]
		if not entry or entry.n <= 0 then
			return false
		end
		local xp = entry.xp
		entry.n -= 1
		if entry.n <= 0 then
			fromPets[key] = nil
		end
		Pets.unequip(fromEquipped, key)
		Pets.add(toPets, key, xp)
		return true
	end

	return S
end

return SocialRules

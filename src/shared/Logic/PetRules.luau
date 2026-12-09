--!strict
-- Regras dos pets. Puro. O inventário é agrupado por variante: chave "Id:grau" (0 normal, 1 dourado,
-- 2 arco-íris), com quantidade e experiência. `equipped` é a lista de chaves em uso.
--
-- Brilhante (v0.19.0): variante ORTOGONAL ao grau — um pet Brilhante é "Id:grau*" (um "*" no
-- fim da chave). O grau de fusão não muda: Dourado e Arco-íris continuam sendo os graus 1 e 2,
-- e as chaves antigas ("Id:grau", sem "*") continuam válidas e carregam como não Brilhante.
-- O Brilhante só nasce no ovo (chance em Pets.ShinyChance, ~1%; nunca à venda) e multiplica
-- a força por Pets.ShinyPower (x1,5), junto com o grau. Fundir 3 Brilhantes dá um Brilhante
-- do grau acima; fundir sem Brilhante nunca cria Brilhante.

local PetRules = {}

export type Entry = { n: number, xp: number }
export type Inventory = { [string]: Entry }
export type Bonus = { helper: number, value: number, range: number, luck: number }

function PetRules.new(config: any)
	local P = {}
	local pets = config.Pets
	local definitions: { [string]: any } = {}
	for _, pet in pets.List do
		definitions[pet.Id] = pet
	end

	function P.definition(id: string): any
		return definitions[id]
	end

	-- Chave do inventário: "Id:grau" ou "Id:grau*" quando Brilhante.
	function P.key(id: string, tier: number, shiny: boolean?): string
		return id .. ":" .. tier .. (if shiny then "*" else "")
	end

	-- "Dragão:1*" -> ("Dragão", 1, true); "Peixinho:0" -> ("Peixinho", 0, false).
	function P.parse(key: string): (string, number, boolean)
		local id, tier, star = string.match(key, "^(.-):(%d)(%*?)$")
		return id or key, tonumber(tier) or 0, star == "*"
	end

	-- Brilhante?
	function P.isShiny(key: string): boolean
		local _, _, shiny = P.parse(key)
		return shiny
	end

	-- A chave sem o "*": "Polvo:1*" -> "Polvo:1".
	function P.baseKey(key: string): string
		local id, tier = P.parse(key)
		return P.key(id, tier)
	end

	-- A versão Brilhante da chave: "Polvo:1" -> "Polvo:1*".
	function P.shinyKey(key: string): string
		local id, tier = P.parse(key)
		return P.key(id, tier, true)
	end

	function P.valid(key: string): boolean
		local id, tier, shiny = P.parse(key)
		return definitions[id] ~= nil and pets.Tiers[tier + 1] ~= nil and key == P.key(id, tier, shiny)
	end

	-- Sorteia se o ovo choca Brilhante; `roll` em [0, 1). Chance em
	-- Pets.ShinyChance (~1%); sem ela na config, 1%.
	function P.rollShiny(roll: number): boolean
		return roll < (pets.ShinyChance or 0.01)
	end

	-- Nível e quanto falta: (nível, xp dentro do nível, xp para o próximo).
	function P.level(xp: number): (number, number, number)
		local level = 1
		local need = pets.XpBase
		while level < pets.MaxLevel and xp >= need do
			xp -= need
			level += 1
			need = math.floor(need * pets.XpGrowth)
		end
		return level, xp, need
	end

	-- Multiplicador do pet: grau (fusão) vezes nível vezes Brilhante (x1,5).
	function P.power(key: string, xp: number): number
		local _, tier, shiny = P.parse(key)
		local level = P.level(xp)
		local power = pets.Tiers[tier + 1].Power * (1 + pets.LevelBonus * (level - 1))
		if shiny then
			power *= pets.ShinyMult or 1.5
		end
		return power
	end

	local function score(key: string, xp: number): number
		local id = P.parse(key)
		local d = definitions[id]
		return (d.Helper + d.Value + d.Range * 0.08 + d.Luck * 0.4) * P.power(key, xp)
	end

	local function used(equipped: { string }, key: string): number
		local count = 0
		for _, other in equipped do
			if other == key then
				count += 1
			end
		end
		return count
	end

	-- Tira da lista o que não existe mais ou passou do número de vagas.
	function P.sanitize(inventory: Inventory, equipped: { string }, slots: number)
		local seen: { [string]: number } = {}
		local kept: { string } = {}
		for _, key in equipped do
			local entry = inventory[key]
			local count = (seen[key] or 0) + 1
			if entry and count <= entry.n and #kept < slots then
				seen[key] = count
				table.insert(kept, key)
			end
		end
		table.clear(equipped)
		for _, key in kept do
			table.insert(equipped, key)
		end
	end

	function P.add(inventory: Inventory, key: string, xp: number?)
		local entry = inventory[key]
		if entry then
			entry.n += 1
			entry.xp = math.max(entry.xp, xp or 0)
		else
			inventory[key] = { n = 1, xp = xp or 0 }
		end
	end

	function P.equip(inventory: Inventory, equipped: { string }, key: string, slots: number): boolean
		local entry = inventory[key]
		if not entry or #equipped >= slots or used(equipped, key) >= entry.n then
			return false
		end
		table.insert(equipped, key)
		return true
	end

	function P.unequip(equipped: { string }, key: string): boolean
		local index = table.find(equipped, key)
		if not index then
			return false
		end
		table.remove(equipped, index)
		return true
	end

	function P.equipBest(inventory: Inventory, equipped: { string }, slots: number)
		local all: { { key: string, score: number } } = {}
		for key, entry in inventory do
			for _ = 1, math.min(entry.n, slots) do
				table.insert(all, { key = key, score = score(key, entry.xp) })
			end
		end
		table.sort(all, function(a, b)
			if a.score == b.score then
				return a.key < b.key
			end
			return a.score > b.score
		end)
		table.clear(equipped)
		for i = 1, math.min(slots, #all) do
			table.insert(equipped, all[i].key)
		end
	end

	-- Junta `FuseCount` iguais num de grau acima. Retorna a chave nova, ou nil.
	-- O Brilhante passa junto: 3 Brilhantes viram 1 Brilhante do grau acima, e
	-- 3 sem Brilhante nunca viram Brilhante.
	function P.fuse(inventory: Inventory, equipped: { string }, key: string, slots: number): string?
		local entry = inventory[key]
		local id, tier, shiny = P.parse(key)
		if not entry or entry.n < pets.FuseCount or not pets.Tiers[tier + 2] then
			return nil
		end
		local xp = entry.xp
		entry.n -= pets.FuseCount
		if entry.n <= 0 then
			inventory[key] = nil
		end
		local result = P.key(id, tier + 1, shiny)
		P.add(inventory, result, xp)
		P.sanitize(inventory, equipped, slots)
		P.equip(inventory, equipped, result, slots)
		return result
	end

	function P.egg(id: string): any
		for _, egg in pets.Eggs do
			if egg.Id == id then
				return egg
			end
		end
		return nil
	end

	-- Sorteia o pet de um ovo; `roll` em [0, 1). Os pesos de cada ovo somam 100 (são as chances).
	function P.roll(egg: any, roll: number): string
		local at = roll * 100
		for _, option in egg.Pets do
			at -= option.Chance
			if at < 0 then
				return option.Id
			end
		end
		return egg.Pets[#egg.Pets].Id
	end

	function P.bonus(inventory: Inventory, equipped: { string }): Bonus
		local total = { helper = 0, value = 0, range = 0, luck = 0 }
		for _, key in equipped do
			local entry = inventory[key]
			if entry then
				local d = definitions[(P.parse(key))]
				local power = P.power(key, entry.xp)
				total.helper += d.Helper * power
				total.value += d.Value * power
				total.range += d.Range * power
				total.luck += d.Luck * power
			end
		end
		return total
	end

	-- Experiência para cada variante em uso.
	function P.train(inventory: Inventory, equipped: { string }, amount: number)
		local done: { [string]: boolean } = {}
		for _, key in equipped do
			local entry = inventory[key]
			if entry and not done[key] then
				done[key] = true
				entry.xp += amount
			end
		end
	end

	-- Lê o que foi salvo. Aceita o formato antigo ({ Id = quantidade }) e as
	-- chaves "Id:grau" — que voltam como não Brilhante — e as novas "Id:grau*",
	-- que voltam Brilhante.
	function P.restore(saved: any): Inventory
		local inventory: Inventory = {}
		if type(saved) ~= "table" then
			return inventory
		end
		for name, value in saved do
			if type(name) ~= "string" then
				continue
			end
			local key = if string.find(name, ":") then name else P.key(name, 0)
			local n = if type(value) == "number" then value elseif type(value) == "table" then value.n else nil
			local xp = if type(value) == "table" then value.xp else 0
			if P.valid(key) and type(n) == "number" and n >= 1 and n < 1e6 then
				local clean = if type(xp) == "number" and xp >= 0 and xp < 1e12 then math.floor(xp) else 0
				inventory[key] = { n = math.floor(n), xp = clean }
			end
		end
		return inventory
	end

	return P
end

return PetRules

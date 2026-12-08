--!strict
-- Regras das estátuas do Jardim das Estátuas. Puro (sem tipos do Roblox), testável como PetRules.
-- O inventário é agrupado por variante: chave "Id:Raridade:Grau" (ex.: "Coletor:Lendário:0"),
-- com quantidade. `pedestals` é a lista de chaves nos pedestais ("" = vazio); só a estátua no
-- pedestal dá buff. Estátuas não zeram no rebirth, como pets e gemas.

local StatueRules = {}

export type Inventory = { [string]: number }
export type Buffs = {
	Collector: number, -- fração: +8% por estátua Comum Normal
	Sell: number,
	Backpack: number,
	Range: number, -- studs
	Luck: number,
	Speed: number,
	Clear: number,
	Pet: number,
}
export type Drop = { id: string, rarity: string, grade: number }

-- 8 tipos, cada um com 1 buff. Buff = fração por estátua Comum Normal (Alcance em studs).
StatueRules.TYPES = {
	{ Id = "Coletor", Buff = "Collector", Base = 0.08, Icon = "🌀", Color = { 90, 200, 255 } },
	{ Id = "Moeda", Buff = "Sell", Base = 0.08, Icon = "💰", Color = { 255, 205, 40 } },
	{ Id = "Mochila", Buff = "Backpack", Base = 0.10, Icon = "🎒", Color = { 255, 140, 60 } },
	{ Id = "Alcance", Buff = "Range", Base = 0.5, Icon = "🎯", Color = { 120, 220, 90 } },
	{ Id = "Sorte", Buff = "Luck", Base = 0.10, Icon = "🍀", Color = { 80, 220, 130 } },
	{ Id = "Velocidade", Buff = "Speed", Base = 0.05, Icon = "⚡", Color = { 255, 220, 80 } },
	{ Id = "Tesouro", Buff = "Clear", Base = 0.10, Icon = "💎", Color = { 140, 200, 255 } },
	{ Id = "Pet", Buff = "Pet", Base = 0.08, Icon = "🐾", Color = { 255, 130, 190 } },
}

-- Raridades: Mult = multiplicador do buff; Weight = peso no sorteio (fase 1).
StatueRules.RARITIES = {
	{ Name = "Comum", Mult = 1, Weight = 55 },
	{ Name = "Raro", Mult = 1.8, Weight = 27 },
	{ Name = "Épico", Mult = 3, Weight = 13 },
	{ Name = "Lendário", Mult = 5, Weight = 5 },
}

-- Graus: 0 Normal, 1 Dourada, 2 Arco-íris.
StatueRules.GRADES = {
	{ Name = "", Mult = 1 },
	{ Name = "Dourada", Mult = 2.2 },
	{ Name = "Arco-íris", Mult = 5 },
}

function StatueRules.new(config: any)
	local S = {}
	local cfg = config.Statues or {}
	local types = cfg.Types or StatueRules.TYPES
	local rarities = cfg.Rarities or StatueRules.RARITIES
	local grades = cfg.Grades or StatueRules.GRADES
	local fuseCount = cfg.FuseCount or 3
	local cap = cfg.Cap or 2 -- teto do buff por tipo: +200%
	local rangeCap = cfg.RangeCap or 6 -- teto do Alcance, em studs
	local dropChance = cfg.DropChance or 0.55
	local passDropBonus = cfg.PassDropBonus or 0.10

	local definitions: { [string]: any } = {}
	for _, type in types do
		definitions[type.Id] = type
	end
	local rarityDefs: { [string]: any } = {}
	for _, rarity in rarities do
		rarityDefs[rarity.Name] = rarity
	end

	function S.definition(id: string): any
		return definitions[id]
	end

	function S.rarityDef(name: string): any
		return rarityDefs[name]
	end

	function S.key(id: string, rarity: string, grade: number): string
		return id .. ":" .. rarity .. ":" .. grade
	end

	-- "Coletor:Lendário:0" -> ("Coletor", "Lendário", 0).
	function S.parse(key: string): (string, string, number)
		local id, rarity, grade = string.match(key, "^(.-):(.-):(%d)$")
		return id or key, rarity or "", tonumber(grade) or 0
	end

	function S.valid(key: string): boolean
		local id, rarity, grade = S.parse(key)
		return definitions[id] ~= nil and rarityDefs[rarity] ~= nil and grades[grade + 1] ~= nil
			and key == S.key(id, rarity, grade)
	end

	-- Nome para mostrar: "Coletor Lendário Dourado".
	function S.title(key: string): string
		local id, rarity, grade = S.parse(key)
		local gradeName = grades[grade + 1].Name
		local name = id .. " " .. rarity
		return if gradeName == "" then name else name .. " " .. gradeName
	end

	function S.newInventory(): Inventory
		return {}
	end

	-- `slots` pedestais vazios ("" = vazio).
	function S.newPedestals(slots: number): { string }
		local pedestals: { string } = {}
		for _ = 1, slots do
			table.insert(pedestals, "")
		end
		return pedestals
	end

	function S.add(inventory: Inventory, id: string, rarity: string, grade: number): boolean
		local key = S.key(id, rarity, grade)
		if not S.valid(key) then
			return false
		end
		inventory[key] = (inventory[key] or 0) + 1
		return true
	end

	function S.count(inventory: Inventory, key: string): number
		return inventory[key] or 0
	end

	function S.remove(inventory: Inventory, key: string, n: number): boolean
		local have = inventory[key] or 0
		if n <= 0 or have < n then
			return false
		end
		if have == n then
			inventory[key] = nil
		else
			inventory[key] = have - n
		end
		return true
	end

	-- Junta `FuseCount` iguais numa do grau acima. Retorna (true, chave nova) ou (false, nil).
	function S.fuse(inventory: Inventory, key: string): (boolean, string?)
		local id, rarity, grade = S.parse(key)
		if not S.valid(key) or (inventory[key] or 0) < fuseCount or not grades[grade + 2] then
			return false, nil
		end
		S.remove(inventory, key, fuseCount)
		local result = S.key(id, rarity, grade + 1)
		S.add(inventory, id, rarity, grade + 1)
		return true, result
	end

	-- Do inventário para o pedestal `slot` (1..#pedestals, vazio). False se não couber.
	function S.place(inventory: Inventory, pedestals: { string }, key: string, slot: number): boolean
		if slot < 1 or slot > #pedestals or pedestals[slot] ~= "" or not S.valid(key) then
			return false
		end
		if not S.remove(inventory, key, 1) then
			return false
		end
		pedestals[slot] = key
		return true
	end

	-- Do pedestal de volta para o inventário (quem chama devolve a estátua com `add`).
	-- Retorna a chave que estava lá, ou nil se o pedestal estava vazio.
	function S.take(pedestals: { string }, slot: number): string?
		if slot < 1 or slot > #pedestals or pedestals[slot] == "" then
			return nil
		end
		local key = pedestals[slot]
		pedestals[slot] = ""
		return key
	end

	-- Soma só as estátuas nos pedestais, com teto +200% por tipo (Alcance: +6 studs).
	function S.buffs(pedestals: { string }): Buffs
		local total: Buffs = {
			Collector = 0, Sell = 0, Backpack = 0, Range = 0,
			Luck = 0, Speed = 0, Clear = 0, Pet = 0,
		}
		for _, key in pedestals do
			if key ~= "" and S.valid(key) then
				local id, rarity, grade = S.parse(key)
				local definition = definitions[id]
				local value = definition.Base * rarityDefs[rarity].Mult * grades[grade + 1].Mult
				total[definition.Buff] += value
			end
		end
		total.Collector = math.min(total.Collector, cap)
		total.Sell = math.min(total.Sell, cap)
		total.Backpack = math.min(total.Backpack, cap)
		total.Range = math.min(total.Range, rangeCap)
		total.Luck = math.min(total.Luck, cap)
		total.Speed = math.min(total.Speed, cap)
		total.Clear = math.min(total.Clear, cap)
		total.Pet = math.min(total.Pet, cap)
		return total
	end

	-- Pesos do sorteio de raridade na fase: Lendário e Épico melhoram levemente com a fase
	-- (tirados do Comum), até os tetos. Raro fica em 27. Retorna { [raridade] = peso }.
	function S.weights(phase: number): { [string]: number }
		local legendary = math.min(cfg.LegendaryCap or 12,
			(rarityDefs["Lendário"].Weight or 5) + (cfg.LegendaryPerPhase or 0.3) * (phase - 1))
		local epic = math.min(cfg.EpicCap or 20,
			(rarityDefs["Épico"].Weight or 13) + (cfg.EpicPerPhase or 0.2) * (phase - 1))
		local rare = rarityDefs["Raro"].Weight or 27
		return {
			["Comum"] = 100 - legendary - epic - rare,
			["Raro"] = rare,
			["Épico"] = epic,
			["Lendário"] = legendary,
		}
	end

	-- Chance de ganhar uma estátua ao limpar a piscina (~55%; +10pp com o passe Colecionador).
	function S.dropChance(_phase: number, collectorPass: boolean): number
		return dropChance + (if collectorPass then passDropBonus else 0)
	end

	-- Sorteia o drop ao limpar a piscina. `rng` é () -> number em [0, 1); sem ele, math.random.
	-- Retorna a estátua (sempre grau 0) ou nil quando não cai nada.
	function S.rollDrop(phase: number, collectorPass: boolean, rng: (() -> number)?): Drop?
		local function nextRoll(): number
			return if rng then rng() else math.random()
		end
		if nextRoll() >= S.dropChance(phase, collectorPass) then
			return nil
		end
		local weights = S.weights(phase)
		local at = nextRoll() * 100
		local rarity = "Comum"
		for _, entry in rarities do
			at -= weights[entry.Name]
			if at < 0 then
				rarity = entry.Name
				break
			end
		end
		local id = types[math.floor(nextRoll() * #types) + 1].Id
		return { id = id, rarity = rarity, grade = 0 }
	end

	-- Lê o que foi salvo: { ["Id:Raridade:Grau"] = quantidade }.
	function S.restore(saved: any): Inventory
		local inventory: Inventory = {}
		if type(saved) ~= "table" then
			return inventory
		end
		for key, n in saved do
			if type(key) == "string" and S.valid(key) and type(n) == "number" and n >= 1 and n < 1e6 then
				inventory[key] = math.floor(n)
			end
		end
		return inventory
	end

	-- Lê os pedestais salvos: lista de chaves ("" = vazio), com `slots` posições.
	function S.restorePedestals(saved: any, slots: number): { string }
		local pedestals = S.newPedestals(slots)
		if type(saved) ~= "table" then
			return pedestals
		end
		for i = 1, slots do
			local key = saved[i]
			if type(key) == "string" and S.valid(key) then
				pedestals[i] = key
			end
		end
		return pedestals
	end

	return S
end

return StatueRules

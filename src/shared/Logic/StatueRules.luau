--!strict
-- SHIM (Frente D, v0.14.0) — AS REGRAS DE ESTÁTUA PERTENCEM À FRENTE A.
-- Este arquivo existe só para a loja não quebrar antes da integração: guarda as estátuas
-- entregues por compra num inventário simples (chave "Id|Raridade:Grau" -> quantidade).
-- A Frente A vai substituí-lo pelo StatueRules de verdade (pedestais, chance de drop ao limpar
-- a piscina, modelos); quando isso acontecer, este arquivo some e o formato do inventário pode
-- mudar — GameRules valida as entradas salvas em restoreMeta e ignora as que não reconhecer.
-- Contrato que GameRules usa daqui: new(), add(inv, id, rarity, grade), key(id, rarity, grade).
-- O passe Colecionador (Game.Shop.Passes) NÃO passa por aqui: a posse dele chega ao estado como
-- `passes.Collector` e a Frente A lê com GameRules.hasPass(state, "Collector").

local StatueRules = {}

export type Entry = { n: number, rarity: string, grade: number }
export type Inventory = { [string]: Entry }

function StatueRules.key(id: string, rarity: string, grade: number): string
	return id .. "|" .. rarity .. ":" .. grade
end

function StatueRules.new(): Inventory
	return {}
end

-- Soma 1 estátua garantida ao inventário (nunca é sorteio).
function StatueRules.add(inv: Inventory, id: string, rarity: string, grade: number)
	local key = StatueRules.key(id, rarity, grade)
	local entry = inv[key]
	if entry then
		entry.n += 1
	else
		inv[key] = { n = 1, rarity = rarity, grade = grade }
	end
end

function StatueRules.count(inv: Inventory, id: string, rarity: string, grade: number): number
	local entry = inv[StatueRules.key(id, rarity, grade)]
	return if entry then entry.n else 0
end

return StatueRules

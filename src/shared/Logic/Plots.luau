--!strict
-- Alocação de terrenos. Puro: só tabelas, sem tipos do Roblox — dá para testar sem o Studio.
-- Um terreno por jogador, sempre o primeiro livre; liberar na saída.
-- O servidor adia a liberação (os outros serviços ainda consultam o terreno ao salvar), então
-- um terreno cujo dono já saiu do jogo é reaproveitado aqui mesmo: sem isso, quem saísse e
-- entrasse rápido num servidor cheio seria expulso mesmo com o próprio terreno livre.
-- `gone` diz se um dono não está mais no jogo (no servidor: `not player.Parent`).

local Plots = {}

export type Allocator = {
	count: number,
	owners: { [number]: any },
	plotOf: { [any]: number },
}

function Plots.new(count: number): Allocator
	return { count = count, owners = {}, plotOf = {} }
end

function Plots.assign(a: Allocator, owner: any, gone: ((any) -> boolean)?): number?
	local existing = a.plotOf[owner]
	if existing then
		return existing
	end
	for index = 1, a.count do
		local current = a.owners[index]
		if current == nil or (gone and gone(current)) then
			if current ~= nil then
				-- o dono antigo não volta: a liberação adiada dele vira no-op
				a.plotOf[current] = nil
			end
			a.owners[index] = owner
			a.plotOf[owner] = index
			return index
		end
	end
	return nil
end

-- Reivindica UM lote específico (escolha do jogador ou lote salvo). Atômico: o teste
-- e a atribuição acontecem na mesma chamada, sem yield no meio, então dois pedidos
-- no mesmo tick não pegam o mesmo lote — o primeiro fica, o segundo recebe nil.
-- Idempotente: quem já tem o lote recebe o mesmo índice de volta. Lote de quem já
-- saiu (`gone`) é reaproveitado como no `assign`. Fora do alcance (1..count) é nil.
function Plots.claim(a: Allocator, owner: any, index: number, gone: ((any) -> boolean)?): number?
	if type(index) ~= "number" or index ~= math.floor(index) or index < 1 or index > a.count then
		return nil
	end
	local existing = a.plotOf[owner]
	if existing then
		return existing
	end
	local current = a.owners[index]
	if current ~= nil then
		if not gone or not gone(current) then
			return nil
		end
		a.plotOf[current] = nil
	end
	a.owners[index] = owner
	a.plotOf[owner] = index
	return index
end

-- Dono atual de um lote (nil se livre). Para o menu de escolha.
function Plots.ownerOf(a: Allocator, index: number): any
	return a.owners[index]
end

-- Lotes ocupados no momento: lista de { index, owner }.
function Plots.list(a: Allocator): { { index: number, owner: any } }
	local out = {}
	for index = 1, a.count do
		local owner = a.owners[index]
		if owner ~= nil then
			table.insert(out, { index = index, owner = owner })
		end
	end
	return out
end

function Plots.release(a: Allocator, owner: any)
	local index = a.plotOf[owner]
	if index and a.owners[index] == owner then
		a.owners[index] = nil
		a.plotOf[owner] = nil
	end
end

function Plots.indexOf(a: Allocator, owner: any): number?
	return a.plotOf[owner]
end

return Plots

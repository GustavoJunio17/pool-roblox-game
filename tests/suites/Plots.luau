--!strict
-- Alocação de terrenos para 8 jogadores e espaçamento das 8 piscinas. Puro, sem Studio.
local Config = require("../../src/shared/Config/Game")
local Layout = require("../../src/shared/Logic/Layout")
local Plots = require("../../src/shared/Logic/Plots")

local function fake(id: number)
	return { id = id, left = false }
end

local function gone(owner: any): boolean
	return owner.left
end

return function(test: (string, () -> ()) -> ())
	test("8 terrenos: 8 alocações distintas, o 9º fica sem terreno", function()
		local a = Plots.new(Config.Server.Plots)
		assert(Config.Server.Plots == 8)
		local seen: { [number]: boolean } = {}
		for i = 1, 8 do
			local index = Plots.assign(a, fake(i), gone)
			assert(index ~= nil and not seen[index], "terreno repetido: " .. tostring(index))
			seen[index] = true
		end
		assert(Plots.assign(a, fake(9), gone) == nil)
	end)

	test("liberar e realocar devolve o mesmo terreno", function()
		local a = Plots.new(8)
		local first, second = fake(1), fake(2)
		assert(Plots.assign(a, first, gone) == 1)
		assert(Plots.assign(a, second, gone) == 2)
		Plots.release(a, first)
		assert(Plots.indexOf(a, first) == nil)
		assert(Plots.assign(a, fake(3), gone) == 1)
		assert(Plots.assign(a, second, gone) == 2)
	end)

	test("alocar duas vezes o mesmo jogador devolve o mesmo terreno", function()
		local a = Plots.new(8)
		local player = fake(1)
		assert(Plots.assign(a, player, gone) == 1)
		assert(Plots.assign(a, player, gone) == 1)
	end)

	test("terreno de quem saiu é reaproveitado antes da liberação adiada", function()
		-- Saiu e entrou rápido: a liberação do servidor é adiada para o salvamento, mas o
		-- terreno não pode ficar preso — senão o jogador seria expulso de um servidor cheio.
		local a = Plots.new(8)
		local players = {}
		for i = 1, 8 do
			players[i] = fake(i)
			Plots.assign(a, players[i], gone)
		end
		players[3].left = true -- saiu; release ainda não rodou
		local back = fake(9)
		assert(Plots.assign(a, back, gone) == 3)
		assert(Plots.indexOf(a, players[3]) == nil)
	end)

	test("liberação adiada de quem saiu não rouba o terreno do novo dono", function()
		local a = Plots.new(8)
		local old = fake(1)
		assert(Plots.assign(a, old, gone) == 1)
		old.left = true
		local new = fake(2)
		assert(Plots.assign(a, new, gone) == 1)
		Plots.release(a, old) -- a liberação adiada chega depois do reaproveitamento
		assert(Plots.indexOf(a, new) == 1)
		assert(Plots.assign(a, fake(3), gone) == 2)
	end)

	test("8 piscinas cabem no espaçamento: sem sobreposição e dentro do mapa", function()
		local half = Config.Pool.Cells * Config.Pool.CellSize / 2
		local plots = {}
		for i = 1, Config.Server.Plots do
			local p = Layout.plot(Config, i)
			assert(math.abs(p.x) + half <= 350 and math.abs(p.z) + half <= 290, "piscina fora do gramado")
			assert(math.abs(p.sellX) <= 350 and math.abs(p.sellZ) <= 290, "área de venda fora do gramado")
			table.insert(plots, p)
		end
		for i = 1, #plots do
			for j = i + 1, #plots do
				local dx = plots[i].x - plots[j].x
				local dz = plots[i].z - plots[j].z
				-- centros a pelo menos uma piscina + 20 studs de folga
				assert(math.sqrt(dx * dx + dz * dz) >= half * 2 + 20, "piscinas perto demais")
			end
		end
	end)
end

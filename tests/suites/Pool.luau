--!strict
local PoolRules = require("../../src/shared/Logic/PoolRules")

local function sum(list: { number }): number
	local s = 0
	for _, v in list do
		s += v
	end
	return s
end

return function(test: (string, () -> ()) -> ())
	test("piscina nova distribui exatamente o total", function()
		local pool = PoolRules.new(16, 3, 1000003)
		assert(#pool.counts == 256)
		assert(sum(pool.counts) == 1000003 and pool.remaining == 1000003)
	end)

	test("coleta respeita a quantidade e mantém a soma", function()
		local pool = PoolRules.new(16, 3, 1000000)
		local taken, changed = PoolRules.collect(pool, 0, 0, 4, 5000, false)
		assert(taken == 5000 and #changed > 0)
		assert(sum(pool.counts) == 995000 and pool.remaining == 995000)
	end)

	test("sem ímã, só coleta ao alcance", function()
		local pool = PoolRules.new(16, 3, 256000)
		local taken, changed = PoolRules.collect(pool, -22, -22, 4, 1000000, false)
		assert(taken < 20000, "pegou demais: " .. taken)
		for _, i in changed do
			local x, z = PoolRules.cellCenter(pool, i)
			assert((x + 22) ^ 2 + (z + 22) ^ 2 <= 5.5 ^ 2)
		end
		local again = PoolRules.collect(pool, -22, -22, 4, 1000000, false)
		assert(again == 0, "área já limpa não deve render")
	end)

	test("com ímã, coleta a piscina inteira", function()
		local pool = PoolRules.new(16, 3, 5000)
		local taken = PoolRules.collect(pool, 0, 0, 4, 999999, true)
		assert(taken == 5000 and pool.remaining == 0)
	end)

	test("células da borda estão dentro da piscina", function()
		local pool = PoolRules.new(16, 3, 256)
		for i = 1, 256 do
			local x, z = PoolRules.cellCenter(pool, i)
			assert(PoolRules.contains(pool, x, z))
		end
		assert(not PoolRules.contains(pool, 25, 0))
	end)

	test("o monte escorre até ficar estável, sem criar nem sumir item", function()
		for _, step in { 1, 2, 4 } do
			local pool = PoolRules.new(8, 1, 0)
			pool.counts[28] = 200
			pool.remaining, pool.total = 200, 200
			local rounds = 0
			while #PoolRules.settle(pool, step, 10) > 0 do
				rounds += 1
				assert(rounds < 1000, "não estabilizou")
			end
			assert(sum(pool.counts) == 200)
			for i = 1, 64 do
				if (i - 1) % 8 < 7 then
					assert(math.abs(pool.counts[i] - pool.counts[i + 1]) <= step)
				end
				if i <= 56 then
					assert(math.abs(pool.counts[i] - pool.counts[i + 8]) <= step)
				end
			end
		end
	end)

	test("cada passo escorre no máximo o limite, e os movimentos batem com as colunas", function()
		local pool = PoolRules.new(8, 1, 0)
		pool.counts[1] = 50
		pool.remaining, pool.total = 50, 50
		local before = table.clone(pool.counts)
		local moves = PoolRules.settle(pool, 1, 7)
		assert(#moves == 14)
		for i = 1, #moves, 2 do
			before[moves[i]] -= 1
			before[moves[i + 1]] += 1
		end
		for i = 1, 64 do
			assert(before[i] == pool.counts[i])
		end
	end)

	test("piscina nova não escorre", function()
		local pool = PoolRules.new(20, 1.6, 10000)
		assert(#PoolRules.settle(pool, 1, 100) == 0)
	end)

	test("o sugador abre uma cratera: o centro desce mais que a borda", function()
		local pool = PoolRules.new(9, 1, 810)
		local x, z = PoolRules.cellCenter(pool, 41)
		PoolRules.collect(pool, x, z, 3, 20, false)
		assert(pool.counts[41] < pool.counts[42] and pool.counts[42] <= pool.counts[43])
	end)

	test("restaurar dados inválidos devolve piscina cheia", function()
		for _, bad in { nil :: any, "x", { 1, 2 }, table.create(256, -1), table.create(256, 0), table.create(256, 0 / 0) } do
			local pool = PoolRules.restore(16, 3, 1000, bad)
			assert(pool.remaining == 1000)
		end
	end)
end

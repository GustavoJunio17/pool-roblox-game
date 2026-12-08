--!strict
-- Caminho do toboágua: uma espiral que desce do alto da torre até a bacia. Puro (só números), para o
-- servidor montar as peças, o cliente escorregar por ele e os testes conferirem.

local Slide = {}

export type Spec = { X: number, Z: number, Radius: number, Height: number, Bottom: number, Sweep: number }

-- Ponto do caminho em t (0 = topo, 1 = bacia). Retorna a superfície por onde se desliza.
function Slide.point(spec: Spec, t: number): (number, number, number)
	local angle = t * spec.Sweep
	return spec.X + math.cos(angle) * spec.Radius, spec.Height - t * (spec.Height - spec.Bottom), spec.Z + math.sin(angle) * spec.Radius
end

function Slide.length(spec: Spec): number
	local flat = spec.Radius * spec.Sweep
	local drop = spec.Height - spec.Bottom
	return math.sqrt(flat * flat + drop * drop)
end

-- Onde alguém em (x, y, z) está em cima do toboágua, ou nil. `y` é o centro do personagem, que fica
-- alguns studs acima da superfície; entre duas voltas empilhadas vale a mais próxima dessa altura.
function Slide.locate(spec: Spec, x: number, y: number, z: number): number?
	local best: number? = nil
	local bestError = math.huge
	local samples = 240
	for i = 0, samples do
		local t = i / samples
		local px, py, pz = Slide.point(spec, t)
		local flat = math.sqrt((px - x) ^ 2 + (pz - z) ^ 2)
		local above = y - py
		if flat <= 2.6 and above >= 0.5 and above <= 5.5 then
			local miss = flat + math.abs(above - 3)
			if miss < bestError then
				best, bestError = t, miss
			end
		end
	end
	return best
end

return Slide

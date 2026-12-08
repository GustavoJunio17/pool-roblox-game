--!strict
-- Formatos da piscina. Puro (sem tipos do Roblox): roda igual no servidor, no cliente e nos testes.
--
-- A piscina é uma grade size x size de células; a máscara diz quais células guardam itens.
-- O formato de uma fase é determinístico a partir de (phase, rebirths), então servidor e cliente
-- concordam sem transmitir nada além desses dois números.
--
-- Máscara: mask[linha][coluna], linhas e colunas 1..size; linha 1 é a borda -Z, coluna 1 é a borda -X.
-- Coordenadas de célula em unidades de célula, centradas: x = coluna - (size + 1) / 2 (idem z).
--
-- Célula de borda garantida: a célula do meio da borda esquerda (linha floor(size/2)+1, coluna 1)
-- é ativa nos 6 formatos. É onde o PlotService ancora as escadas: nenhum formato a deixa
-- debaixo de uma coluna sólida. (Testes: tests/suites/Pool.luau.)

local PoolShapes = {}

local SHAPES = { "Quadrada", "Redonda", "Retangular", "Cruz", "Losango", "L" }

-- Os 6 formatos, nesta ordem. Devolve uma cópia: quem recebe não altera a lista canônica.
function PoolShapes.list(): { string }
	return table.clone(SHAPES)
end

local function checkShape(shape: string): string
	for _, name in SHAPES do
		if name == shape then
			return shape
		end
	end
	-- formato desconhecido (save ou dado de rede estranho): cai no quadrado, nunca quebra
	return "Quadrada"
end

-- Grade size x size de células ativas do formato. `size` é o lado da grade (28/32/36).
function PoolShapes.mask(shape: string, size: number): { { boolean } }
	shape = checkShape(shape)
	size = math.max(1, math.floor(size))
	local half = size / 2
	local mask: { { boolean } } = {}
	for row = 1, size do
		local z = row - (size + 1) / 2
		local line: { boolean } = {}
		for col = 1, size do
			local x = col - (size + 1) / 2
			local active: boolean
			if shape == "Quadrada" then
				active = true
			elseif shape == "Redonda" then
				-- dentro do círculo inscrito na grade
				active = x * x + z * z <= half * half
			elseif shape == "Retangular" then
				-- faixa central mais larga que alta: todas as colunas, 60% das linhas do meio
				active = math.abs(z) <= size * 0.3
			elseif shape == "Cruz" then
				-- faixa vertical + faixa horizontal, cada uma com ~30% do lado
				local arm = math.max(2, math.floor(size * 0.15))
				active = math.abs(x) <= arm or math.abs(z) <= arm
			elseif shape == "Losango" then
				-- |x| + |z| limitado: o losango inscrito na grade
				active = math.abs(x) + math.abs(z) <= half
			else -- "L"
				-- dois braços: coluna(s) da esquerda em todas as linhas + linhas de baixo em todas as colunas
				local arm = math.max(3, math.floor(size * 0.25))
				active = col <= arm or row > size - arm
			end
			line[col] = active
		end
		mask[row] = line
	end
	return mask
end

-- Formato da fase, determinístico: seed = phase + rebirths * 1000. O hash é a multiplicação de
-- Knuth (2654435761) seguida do resto pela quantidade de formatos; para os valores realistas do
-- jogo (phase e rebirths na casa das centenas) o produto cabe no inteiro exato do double (2^53),
-- então servidor e cliente calculam exatamente o mesmo índice. 2654435761 ≡ 1 (mod 6), então o
-- índice é (seed mod 6) + 1 e o sorteio repete a cada 6 fases; cada rebirth desloca o sorteio
-- em 4 casas (1000 ≡ 4 mod 6). Fases 1 e 2 são sempre Quadrada (a primeira piscina é um quadrado
-- aberto, sem ilha no meio). A partir da fase 3, nesta ordem: Cruz, Losango, L, Quadrada,
-- Redonda, Retangular; fase 9 volta a Cruz.
function PoolShapes.shapeForPhase(phase: number, rebirths: number): string
	if phase <= 2 then
		return "Quadrada"
	end
	local seed = phase + rebirths * 1000
	local index = (seed * 2654435761 % #SHAPES) + 1
	return SHAPES[index]
end

-- Lado da grade por fase: piscinas maiores nas fases mais altas.
function PoolShapes.gridSizeForPhase(phase: number): number
	if phase <= 3 then
		return 28
	elseif phase <= 6 then
		return 32
	end
	return 36
end

-- Quantas células da máscara guardam itens.
function PoolShapes.activeCount(mask: { { boolean } }): number
	local count = 0
	for _, line in mask do
		for _, active in line do
			if active then
				count += 1
			end
		end
	end
	return count
end

-- A célula (coluna `x`, linha `z`, 1-based) é ativa? Fora da grade, não.
function PoolShapes.contains(mask: { { boolean } }, x: number, z: number): boolean
	local line = mask[z]
	return line ~= nil and line[x] == true
end

-- Profundidade VISUAL do poço por tier, em studs. É um teto, não uma promessa: a profundidade
-- real do fundo é a altura da pilha desenhada (ver GameRules.phaseDepth), que nunca passa daqui.
--
-- Honestidade sobre escala: desenhar 1 milhão de Parts é impossível no Roblox. O cliente só
-- desenha as camadas do topo de cada coluna (DRAWN_LAYERS em PoolController) e um enchimento
-- sólido abaixo delas; o fundo do poço fica no máximo a esta profundidade, e o nível visual
-- (onde o jogador anda) desce proporcionalmente a remaining/total. O HUD e a economia usam
-- sempre a contagem REAL de itens, nunca a quantidade desenhada.
function PoolShapes.depthForPhase(phase: number): number
	if phase <= 3 then
		return 30
	elseif phase <= 6 then
		return 55
	end
	return 80
end

return PoolShapes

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
-- é ativa nos 11 formatos. É onde o PlotService ancora as escadas: nenhum formato a deixa
-- debaixo de uma coluna sólida. (Testes: tests/suites/Pool.luau.)
-- Os formatos orgânicos (v0.20.0) foram desenhados com isso em mente: o corpo de cada um é
-- largo o bastante no meio para alcançar a borda esquerda — o Pino, o Gato e o Coração teriam
-- o corpo estreito demais se seguissem só a foto, então a elipse do corpo encosta na grade.

local PoolShapes = {}

local SHAPES = { "Quadrada", "Redonda", "Retangular", "Cruz", "Losango", "L", "Orgânica", "Serpentina", "Pino", "Gato", "Coração" }

-- Os 11 formatos, nesta ordem. Devolve uma cópia: quem recebe não altera a lista canônica.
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

-- Ponto (px, pz) dentro do triângulo (ax, az), (bx, bz), (cx, cz)? Método dos
-- sinais: dentro se está do mesmo lado das 3 arestas (borda conta como dentro).
local function pointInTriangle(px: number, pz: number, ax: number, az: number, bx: number, bz: number, cx: number, cz: number): boolean
	local function sign(x1: number, z1: number, x2: number, z2: number, x3: number, z3: number): number
		return (x1 - x3) * (z2 - z3) - (x2 - x3) * (z1 - z3)
	end
	local d1 = sign(px, pz, ax, az, bx, bz)
	local d2 = sign(px, pz, bx, bz, cx, cz)
	local d3 = sign(px, pz, cx, cz, ax, az)
	local hasNeg = d1 < 0 or d2 < 0 or d3 < 0
	local hasPos = d1 > 0 or d2 > 0 or d3 > 0
	return not (hasNeg and hasPos)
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
			-- coordenadas normalizadas (-1..1): os formatos orgânicos são
			-- desenhados nelas, para a silhueta não depender do tamanho da grade
			local u = x / half
			local v = z / half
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
			elseif shape == "Orgânica" then
				-- 3 elipses sobrepostas (o corpo curvilíneo) + o círculo do spa
				-- acoplado embaixo, no meio: a foto de referência é uma piscina
				-- azul curvilínea com um ofurô redondo grudado na borda. A
				-- elipse da esquerda alcança a borda (célula da escada).
				local inA = ((u + 0.1) / 0.6) ^ 2 + ((v - 0.05) / 0.5) ^ 2 <= 1
				local inB = ((u - 0.35) / 0.5) ^ 2 + ((v + 0.15) / 0.45) ^ 2 <= 1
				local inC = ((u + 0.55) / 0.45) ^ 2 + ((v - 0.05) / 0.4) ^ 2 <= 1
				local inSpa = (u + 0.05) ^ 2 + (v - 0.6) ^ 2 <= 0.25 ^ 2
				active = inA or inB or inC or inSpa
			elseif shape == "Serpentina" then
				-- faixa em S: a linha central é 0,42·sin(u·π) e a faixa tem
				-- meia-largura 0,30 — um S completo da esquerda para a direita
				active = math.abs(v - 0.42 * math.sin(u * math.pi)) <= 0.30
			elseif shape == "Pino" then
				-- cabeça (círculo pequeno em cima) + pescoço + corpo (elipse
				-- larga embaixo): a piscina em forma de pino de boliche. O
				-- corpo encosta na grade dos dois lados no meio, para a célula
				-- da escada ficar ativa.
				local inHead = u * u + (v + 0.55) ^ 2 <= 0.3 ^ 2
				local inNeck = (u / 0.32) ^ 2 + ((v + 0.2) / 0.3) ^ 2 <= 1
				local inBody = (u / 1.0) ^ 2 + ((v - 0.1) / 0.5) ^ 2 <= 1
				active = inHead or inNeck or inBody
			elseif shape == "Gato" then
				-- elipse (corpo) + dois triângulos (orelhas) em cima: na grade
				-- lê como um blob com orelhas — é o charme. O corpo encosta na
				-- grade dos dois lados no meio, para a célula da escada ficar ativa.
				local inBody = (u / 1.0) ^ 2 + ((v - 0.05) / 0.55) ^ 2 <= 1
				local inEarL = pointInTriangle(u, v, -0.55, -0.5, -0.25, -0.5, -0.4, -0.95)
				local inEarR = pointInTriangle(u, v, 0.25, -0.5, 0.55, -0.5, 0.4, -0.95)
				active = inBody or inEarL or inEarR
			elseif shape == "L" then
				-- dois braços: coluna(s) da esquerda em todas as linhas + linhas de baixo em todas as colunas
				local arm = math.max(3, math.floor(size * 0.25))
				active = col <= arm or row > size - arm
			else -- "Coração"
				-- dois círculos em cima (os lóbulos) + triângulo invertido
				-- embaixo (a ponta): o coração clássico. O triângulo nasce
				-- largo (encostando na grade) no meio e afunila até a ponta,
				-- para a célula da escada ficar ativa; o vão entre os lóbulos
				-- é o bico do coração.
				local inLobeL = (u + 0.5) ^ 2 + (v + 0.42) ^ 2 <= 0.42 ^ 2
				local inLobeR = (u - 0.5) ^ 2 + (v + 0.42) ^ 2 <= 0.42 ^ 2
				local inHeart = v >= 0 and v <= 0.98 and math.abs(u) <= 1.05 * (1 - v / 0.98)
				active = inLobeL or inLobeR or inHeart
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
-- então servidor e cliente calculam exatamente o mesmo índice. 2654435761 ≡ 10 (mod 11) ≡ -1,
-- então o índice é ((seed mod 11) · 10 mod 11) + 1 = ((-seed) mod 11) + 1 e o sorteio repete a
-- cada 11 fases; cada rebirth desloca o sorteio em 1 casa (1000 ≡ 10 ≡ -1 mod 11). Fases 1 e 2
-- são sempre Quadrada (a primeira piscina é um quadrado aberto, sem ilha no meio). A partir da
-- fase 3, nesta ordem: Pino, Serpentina, Orgânica, L, Losango, Cruz, Retangular, Redonda,
-- Quadrada, Coração, Gato; fase 14 volta a Pino.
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

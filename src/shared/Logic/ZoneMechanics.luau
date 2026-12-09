--!strict
-- Mecânica por zona (v0.19.0, auditoria de ritmo): cada formato de piscina e cada
-- tema tem uma mecânica própria, além do visual — um motivo para jogar a fase, não
-- só um número maior. Puro (sem tipos do Roblox): roda igual no servidor, no
-- cliente e nos testes.
--
-- Regras de ouro (ver D-015/D-043/D-054):
--  * 1 item coletado = 1 item na mochila e na venda. A mecânica muda VELOCIDADE
--    (itens por segundo) ou VALOR (moedas por item), nunca a contagem.
--  * A mutação continua multiplicando só o valor, por cima do valor base.
--  * A piscina de treino é sempre Quadrada/Bolinhas sem mecânica: o jogador novo
--    aprende a base antes de ganhar bônus de zona.
--  * Fases 1-2 continuam Quadrada/Bolinhas (PoolShapes.shapeForPhase não muda).
--
-- Como liga: GameRules recebe o módulo como 8º argumento (como Mutations e
-- SocialRules) e aplica os multiplicadores em R.collect e no Speed de R.stat.
-- Sem ele injetado, tudo é 1.0 e o ritmo é exatamente o de antes.
--
-- Números de afinação: ZoneMechanics.DEFAULTS (o coordenador move para
-- Game.luau na integração; ver DOCS.md).

local ZoneMechanics = {}

-- Tabela de afinação (o coordenador move para Game.luau na integração).
-- Rate = multiplicador da velocidade de coleta na zona; Value = multiplicador do
-- valor de venda da zona; Speed = multiplicador da velocidade de movimento.
-- Gate = o que destrava a mecânica (nil = sempre ligada): Rebirths OU Missions
-- (missões concluídas). Pristine = o bônus de valor só vale em coluna íntegra
-- (ainda com pelo menos metade dos itens iniciais).
export type ZoneGate = { Rebirths: number, Missions: number }
export type ZoneFormat = {
	Id: string,
	Name: string,
	Description: string,
	Zone: string,
	Rate: number,
	Value: number,
	Gate: ZoneGate?,
}
export type ZoneTheme = {
	Id: string,
	Name: string,
	Description: string,
	Rate: number,
	Value: number,
	Speed: number,
	Pristine: boolean,
	Gate: ZoneGate?,
}

-- Listas com tipo fechado (mesmo motivo de Game.luau, ver D-063): sem a anotação,
-- a primeira entrada (`Gate = nil`) fixa o tipo e as entradas com Gate não cabem.
local defaultFormats: { ZoneFormat } = {
	{ Id = "Quadrada", Name = "Praça aberta", Description = "Sem bônus nem penalidade: a base.",
		Zone = "everywhere", Rate = 1, Value = 1, Gate = nil },
	{ Id = "Redonda", Name = "Correnteza", Description = "A corrente leva os itens para o centro: coletar perto do centro é 25% mais rápido.",
		Zone = "center", Rate = 1.25, Value = 1, Gate = nil },
	{ Id = "Retangular", Name = "Pista", Description = "A faixa central é uma pista: coletar nela é 20% mais rápido.",
		Zone = "band", Rate = 1.2, Value = 1, Gate = nil },
	{ Id = "Cruz", Name = "Encruzilhada", Description = "O cruzamento central é o melhor ponto: coletar nele é 30% mais rápido.",
		Zone = "intersection", Rate = 1.3, Value = 1, Gate = { Rebirths = 1, Missions = 8 } },
	{ Id = "Losango", Name = "Fundo profundo", Description = "O fundo, no centro, é o lugar fundo: o que sai de lá vale 25% a mais.",
		Zone = "deep", Rate = 1, Value = 1.25, Gate = { Rebirths = 1, Missions = 12 } },
	{ Id = "L", Name = "Bolso do canto", Description = "O canto onde os braços se encontram é o bolso: o que sai de lá vale 30% a mais.",
		Zone = "pocket", Rate = 1, Value = 1.3, Gate = { Rebirths = 2, Missions = 18 } },
	{ Id = "Orgânica", Name = "Spa", Description = "O spa acoplado é o lugar quente: o que sai de lá vale 30% a mais.",
		Zone = "spa", Rate = 1, Value = 1.3, Gate = { Rebirths = 2, Missions = 18 } },
	{ Id = "Serpentina", Name = "Crista", Description = "A crista central da serpente é o fluxo: coletar nela é 20% mais rápido.",
		Zone = "crest", Rate = 1.2, Value = 1, Gate = { Rebirths = 1, Missions = 12 } },
	{ Id = "Pino", Name = "Cabeça do pino", Description = "A cabeça do pino é o alvo: coletar nela é 30% mais rápido.",
		Zone = "head", Rate = 1.3, Value = 1, Gate = { Rebirths = 1, Missions = 8 } },
	{ Id = "Gato", Name = "Orelhas", Description = "As orelhas do gato são o esconderijo: o que sai de lá vale 30% a mais.",
		Zone = "ears", Rate = 1, Value = 1.3, Gate = { Rebirths = 2, Missions = 24 } },
	{ Id = "Coração", Name = "Lóbulos", Description = "Os lóbulos do coração são o centro da festa: coletar neles é 20% mais rápido.",
		Zone = "lobes", Rate = 1.2, Value = 1, Gate = { Rebirths = 2, Missions = 18 } },
}
local defaultThemes: { ZoneTheme } = {
	{ Id = "Bolinhas", Name = "Base", Description = "Sem bônus nem penalidade: a base.",
		Rate = 1, Value = 1, Speed = 1, Pristine = false, Gate = nil },
	{ Id = "Doces", Name = "Grudento", Description = "Gruda: coleta 10% mais devagar, mas vale 15% a mais.",
		Rate = 0.9, Value = 1.15, Speed = 1, Pristine = false, Gate = nil },
	{ Id = "Frutas", Name = "Suculenta", Description = "Espreminha: o suco respinga e tudo vale 10% a mais.",
		Rate = 1, Value = 1.1, Speed = 1, Pristine = false, Gate = nil },
	{ Id = "Gelo", Name = "Esgorregadio", Description = "Desliza: o jogador anda 15% mais rápido na piscina.",
		Rate = 1, Value = 1, Speed = 1.15, Pristine = false, Gate = { Rebirths = 1, Missions = 8 } },
	{ Id = "Ouro", Name = "Pesado", Description = "Pesa: coleta 15% mais devagar, mas vale 25% a mais.",
		Rate = 0.85, Value = 1.25, Speed = 1, Pristine = false, Gate = { Rebirths = 1, Missions = 12 } },
	{ Id = "Cristais", Name = "Frágil", Description = "Quebra fácil: coluna íntegra (ainda com metade ou mais) vale 20% a mais; o resto vale o normal.",
		Rate = 1, Value = 1.2, Speed = 1, Pristine = true, Gate = { Rebirths = 2, Missions = 18 } },
	{ Id = "Planetas", Name = "Gravidade baixa", Description = "Flutua: os itens sobem até o sugador e a coleta é 15% mais rápida.",
		Rate = 1.15, Value = 1, Speed = 1, Pristine = false, Gate = { Rebirths = 2, Missions = 24 } },
}

ZoneMechanics.DEFAULTS = {
	MobileFactor = 0.6, -- no toque, o desvio do bônus cai para 60% (1.25 vira 1.15)
	LadderPhases = 9, -- quem já completou a escada 1-9 uma vez destrava tudo (avô)
	Formats = defaultFormats,
	Themes = defaultThemes,
}

function ZoneMechanics.new(config: any): any
	local Z = {}
	-- A afinação pode vir da config (Game.Zone, quando o coordenador mover os
	-- DEFAULTS para Game.luau); sem ela, valem os DEFAULTS do módulo.
	local defaults = if config and config.Zone then config.Zone else ZoneMechanics.DEFAULTS
	local missionsActive = 3
	if config and config.Missions and type(config.Missions.Active) == "number" then
		missionsActive = config.Missions.Active
	end

	-- Os 11 formatos, nesta ordem. Devolve uma cópia.
	function Z.listFormats(): { any }
		return table.clone(defaults.Formats)
	end

	-- Os 7 temas, nesta ordem. Devolve uma cópia.
	function Z.listThemes(): { any }
		return table.clone(defaults.Themes)
	end

	local function findFormat(shape: string): any
		for _, def in defaults.Formats do
			if def.Id == shape then
				return def
			end
		end
		return defaults.Formats[1] -- desconhecido cai na base, nunca quebra
	end

	local function findTheme(themeId: string): any
		for _, def in defaults.Themes do
			if def.Id == themeId then
				return def
			end
		end
		return defaults.Themes[1] -- desconhecido cai na base, nunca quebra
	end

	-- Id curto do tema: aceita a tabela de config (Name "Piscina de Gelo"), o id
	-- curto ("Gelo") ou qualquer outra coisa (cai em "Bolinhas").
	function Z.themeId(theme: any): string
		if type(theme) == "string" then
			for _, def in defaults.Themes do
				if def.Id == theme then
					return theme
				end
			end
			return "Bolinhas"
		end
		if type(theme) == "table" and type(theme.Name) == "string" then
			local name: string = theme.Name
			local short = string.gsub(name, "^Piscina de ", "")
			for _, def in defaults.Themes do
				if def.Id == short then
					return short
				end
			end
		end
		return "Bolinhas"
	end

	-- A fase mais alta que o jogador com certeza já alcançou: a atual, ou a que
	-- o rebirth exigiu (rebirth R exige ter chegado na fase 3 + 2*(R-1)). O
	-- rebirth zera a fase, mas não apaga o que ele já alcançou.
	function Z.highestPhaseReached(phase: number, rebirths: number): number
		if rebirths <= 0 then
			return math.max(1, math.floor(phase))
		end
		return math.max(math.floor(phase), 3 + 2 * (math.floor(rebirths) - 1))
	end

	-- Missões concluídas, derivadas do perfil: `issued` conta quantas missões já
	-- foram dadas (3 ativas no início); cada missão entregue e reposta soma 1.
	-- Não precisa de campo novo no save.
	function Z.missionsDone(state: any): number
		local issued = 0
		if type(state) == "table" and type(state.issued) == "number" then
			issued = state.issued
		end
		return math.max(0, math.floor(issued) - missionsActive)
	end

	-- Destrava da mecânica: sem Gate, sempre; com Gate, rebirths OU missões OU
	-- avô (já completou a escada 1-9 uma vez — o jogador veterano que volta não
	-- perde o que já alcançou).
	local function unlocked(gate: any, rebirths: number, missionsDone: number, phase: number): boolean
		if gate == nil then
			return true
		end
		if rebirths >= (gate.Rebirths or math.huge) then
			return true
		end
		if missionsDone >= (gate.Missions or math.huge) then
			return true
		end
		if Z.highestPhaseReached(phase, rebirths) >= defaults.LadderPhases then
			return true
		end
		return false
	end

	-- A mecânica do formato está destravada para este jogador?
	function Z.formatUnlocked(shape: string, rebirths: number, missionsDone: number, phase: number): boolean
		return unlocked(findFormat(shape).Gate, rebirths, missionsDone, phase)
	end

	-- A mecânica do tema está destravada para este jogador?
	function Z.themeUnlocked(theme: any, rebirths: number, missionsDone: number, phase: number): boolean
		return unlocked(findTheme(Z.themeId(theme)).Gate, rebirths, missionsDone, phase)
	end

	-- Coordenadas da célula em unidades de célula, centradas (como PoolShapes):
	-- x = coluna - (size + 1) / 2, z = linha - (size + 1) / 2.
	function Z.cellCoords(cells: number, cellSize: number, x: number, z: number): (number, number)
		local half = cells * cellSize / 2
		local col = math.floor((x + half) / cellSize) + 1
		local row = math.floor((z + half) / cellSize) + 1
		return col - (cells + 1) / 2, row - (cells + 1) / 2
	end

	-- Índice 1-based da célula sob o ponto (x, z), ou nil fora da grade.
	function Z.cellIndex(cells: number, cellSize: number, x: number, z: number): number?
		local half = cells * cellSize / 2
		local col = math.floor((x + half) / cellSize) + 1
		local row = math.floor((z + half) / cellSize) + 1
		if col < 1 or col > cells or row < 1 or row > cells then
			return nil
		end
		return (row - 1) * cells + col
	end

	-- O ponto (cx, cz), em unidades de célula centradas, está na zona do formato?
	-- center = círculo inscrito de raio size/4; band = faixa central (|z| pequeno);
	-- intersection = cruzamento dos braços; deep = losango central (Manhattan);
	-- pocket = canto onde os braços do L se encontram; everywhere = a piscina toda.
	-- As zonas orgânicas usam as coordenadas normalizadas (u = cx/(size/2),
	-- v = cz/(size/2)), com a MESMA geometria de PoolShapes.mask — se mudar lá,
	-- muda aqui: lobes = os dois círculos do Coração; head = o círculo da cabeça
	-- do Pino; ears = os dois triângulos do Gato; crest = a crista central da
	-- faixa da Serpentina (|v - 0,42·sin(u·π)| ≤ 0,12); spa = o círculo do spa da
	-- Orgânica.
	local function inTriangle(px: number, pz: number, ax: number, az: number, bx: number, bz: number, cx: number, cz: number): boolean
		local function sign(x1: number, z1: number, x2: number, z2: number, x3: number, z3: number): number
			return (x1 - x3) * (z2 - z3) - (x2 - x3) * (z1 - z3)
		end
		local d1 = sign(px, pz, ax, az, bx, bz)
		local d2 = sign(px, pz, bx, bz, cx, cz)
		local d3 = sign(px, pz, cx, cz, ax, az)
		return not ((d1 < 0 or d2 < 0 or d3 < 0) and (d1 > 0 or d2 > 0 or d3 > 0))
	end
	function Z.inZone(zone: string, size: number, cx: number, cz: number): boolean
		if zone == "everywhere" then
			return true
		elseif zone == "center" then
			return cx * cx + cz * cz <= (size / 4) * (size / 4)
		elseif zone == "band" then
			return math.abs(cz) <= size * 0.15
		elseif zone == "intersection" then
			local arm = math.max(2, math.floor(size * 0.15))
			return math.abs(cx) <= arm and math.abs(cz) <= arm
		elseif zone == "deep" then
			return math.abs(cx) + math.abs(cz) <= size / 4
		elseif zone == "pocket" then
			local arm = math.max(3, math.floor(size * 0.25))
			return cx <= arm - (size + 1) / 2 and cz > (size - 1) / 2 - arm
		elseif zone == "lobes" then
			local u = cx / (size / 2)
			local v = cz / (size / 2)
			return (u + 0.5) ^ 2 + (v + 0.42) ^ 2 <= 0.42 ^ 2
				or (u - 0.5) ^ 2 + (v + 0.42) ^ 2 <= 0.42 ^ 2
		elseif zone == "head" then
			local u = cx / (size / 2)
			local v = cz / (size / 2)
			return u * u + (v + 0.55) ^ 2 <= 0.3 ^ 2
		elseif zone == "ears" then
			local u = cx / (size / 2)
			local v = cz / (size / 2)
			return inTriangle(u, v, -0.55, -0.5, -0.25, -0.5, -0.4, -0.95)
				or inTriangle(u, v, 0.25, -0.5, 0.55, -0.5, 0.4, -0.95)
		elseif zone == "crest" then
			local u = cx / (size / 2)
			local v = cz / (size / 2)
			return math.abs(v - 0.42 * math.sin(u * math.pi)) <= 0.12
		elseif zone == "spa" then
			local u = cx / (size / 2)
			local v = cz / (size / 2)
			return (u + 0.05) ^ 2 + (v - 0.6) ^ 2 <= 0.25 ^ 2
		end
		return true
	end

	-- No toque o efeito cai para 60% do desvio: 1.25 vira 1.15, 0.85 vira 0.91.
	local function scaled(mult: number, touch: boolean): number
		if not touch or mult == 1 then
			return mult
		end
		return 1 + (mult - 1) * defaults.MobileFactor
	end

	-- Multiplicadores (coleta, valor, velocidade) no ponto (x, z) da piscina.
	-- ctx: { shape, theme, x, z, cells, cellSize, counts?, total?, activeCount?,
	--   rebirths, missionsDone, phase, tutorial?, touch? }.
	-- Retorna (rate, value, speed, detalhe). Na treino, ou com mecânica trancada,
	-- tudo é 1.0: o jogador não perde nada, só ainda não ganhou o bônus.
	function Z.multipliers(ctx: any): (number, number, number, any)
		local detail = {
			format = ctx.shape,
			formatUnlocked = true,
			formatInZone = true,
			theme = Z.themeId(ctx.theme),
			themeUnlocked = true,
			pristine = false,
		}
		if ctx.tutorial then
			return 1, 1, 1, detail
		end
		local size = ctx.cells or 28
		local cx, cz = Z.cellCoords(size, ctx.cellSize or 1.6, ctx.x or 0, ctx.z or 0)
		local formatDef = findFormat(ctx.shape)
		local themeDef = findTheme(detail.theme)
		local formatOpen = Z.formatUnlocked(ctx.shape, ctx.rebirths or 0, ctx.missionsDone or 0, ctx.phase or 1)
		local themeOpen = Z.themeUnlocked(detail.theme, ctx.rebirths or 0, ctx.missionsDone or 0, ctx.phase or 1)
		detail.formatUnlocked = formatOpen
		detail.themeUnlocked = themeOpen
		local inZone = Z.inZone(formatDef.Zone, size, cx, cz)
		detail.formatInZone = inZone
		local formatRate = if formatOpen and inZone then formatDef.Rate else 1
		local formatValue = if formatOpen and inZone then formatDef.Value else 1
		local themeRate = if themeOpen then themeDef.Rate else 1
		local themeValue = if themeOpen then themeDef.Value else 1
		local themeSpeed = if themeOpen then themeDef.Speed else 1
		-- Cristais frágeis: o bônus só vale na coluna íntegra (ainda com metade ou
		-- mais dos itens iniciais); sem contagens, vale o normal (sem bônus).
		if themeDef.Pristine and themeOpen then
			local pristine = false
			if type(ctx.counts) == "table" and type(ctx.total) == "number"
				and type(ctx.activeCount) == "number" and ctx.activeCount > 0 then
				local index = Z.cellIndex(size, ctx.cellSize or 1.6, ctx.x or 0, ctx.z or 0)
				local count = if index then ctx.counts[index] else nil
				local average = ctx.total / ctx.activeCount
				pristine = count ~= nil and count * 2 >= average
			end
			detail.pristine = pristine
			if not pristine then
				themeValue = 1
			end
		end
		local touch = ctx.touch == true
		local rate = scaled(formatRate, touch) * scaled(themeRate, touch)
		local value = scaled(formatValue, touch) * scaled(themeValue, touch)
		local speed = scaled(themeSpeed, touch)
		return rate, value, speed, detail
	end

	-- Multiplicador de velocidade de movimento do tema (só o Gelo mexe nisto).
	function Z.speedMult(theme: any, rebirths: number, missionsDone: number, phase: number, touch: boolean?): number
		if not Z.themeUnlocked(theme, rebirths, missionsDone, phase) then
			return 1
		end
		return scaled(findTheme(Z.themeId(theme)).Speed, touch == true)
	end

	-- O que mostrar no HUD para a piscina atual: cada mecânica, destravada ou não.
	-- Na treino, nada está ativo (o jogador novo aprende a base).
	function Z.describe(ctx: any): { any }
		local _, _, _, detail = Z.multipliers(ctx)
		local formatDef = findFormat(ctx.shape)
		local themeDef = findTheme(detail.theme)
		local tutorial = ctx.tutorial == true
		return {
			{ Kind = "format", Id = formatDef.Id, Name = formatDef.Name, Description = formatDef.Description,
				Active = detail.formatUnlocked and detail.formatInZone and not tutorial },
			{ Kind = "theme", Id = themeDef.Id, Name = themeDef.Name, Description = themeDef.Description,
				Active = detail.themeUnlocked and not tutorial },
		}
	end

	return Z
end

return ZoneMechanics

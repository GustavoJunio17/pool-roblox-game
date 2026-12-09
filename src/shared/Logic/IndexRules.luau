--!strict
-- Índice de coleção / bestiário (v0.19.0). Puro (sem tipos do Roblox), como
-- PetRules e Mutations: roda igual no servidor, no cliente e nos testes.
--
-- O que conta: 9 espécies de pet x 3 graus (Normal, Dourado, Arco-íris) = 27
-- entradas, 9 Brilhantes (um por espécie), 3 variantes de bolinha (Dourada,
-- Arco-íris, Festiva), 7 temas e 11 formatos = 57 entradas. A descoberta fica
-- guardada mesmo que o pet saia do inventário (presente, fusão): o índice é
-- memória, não inventário. Saves antigos ganham o progresso retroativo que dá
-- para derivar (pets que ainda têm, tema atual, fase 1 limpa); o resto só
-- conta daqui para frente — o servidor marca ao chocar, coletar mutação e
-- limpar piscina (ver DOCS.md).
--
-- Formatos contam quando a piscina é LIMPA naquele formato; temas contam
-- quando são VISTOS (entrar numa fase com o tema). O selo de um tema exige
-- limpar uma piscina nele. Brilhante é ortogonal ao grau de fusão (ver
-- PetRules): "Id:grau*" é Brilhante, "Id:grau" não é.

local IndexRules = {}

-- Números de ajuste desta frente. O coordenador move para Game.luau na
-- integração (Game.Pets.ShinyChance / ShinyPower); aqui ficam para os testes
-- e para a janela rodarem sem depender da config nova.
IndexRules.DEFAULTS = {
	ShinyChance = 0.01, -- chance de um ovo chocar Brilhante (~1%)
	ShinyPower = 1.5, -- força do Brilhante; multiplica com o grau (2,2 x 1,5 = 3,3)
	Milestones = { 25, 50, 75, 100 }, -- % que dão selo de colecionador
	MilestoneNames = {
		"Colecionador Iniciante",
		"Colecionador",
		"Colecionador Veterano",
		"Mestre Colecionador",
	},
}

export type State = {
	pets: { [string]: boolean }, -- "Id:grau" descobertos
	shiny: { [string]: boolean }, -- espécie com Brilhante descoberto
	variants: { [string]: boolean }, -- variante de bolinha coletada
	themes: { [string]: boolean }, -- tema visto (fase com o tema)
	themesCleared: { [string]: boolean }, -- tema com piscina limpa (selo)
	formats: { [string]: boolean }, -- formato com piscina limpa
}

function IndexRules.new(config: any, poolShapes: any): any
	local I = {}
	local petsList = config.Pets.List
	local tiers = config.Pets.Tiers
	local variants = config.Mutations.Variants
	local themes = config.Themes
	local eggs = config.Pets.Eggs
	local shapes = if poolShapes then poolShapes.list()
		else { "Quadrada", "Redonda", "Retangular", "Cruz", "Losango", "L", "Orgânica", "Serpentina", "Pino", "Gato", "Coração" }
	local shapeForPhase = if poolShapes then poolShapes.shapeForPhase else nil

	local function count(set: { [string]: boolean }): number
		local n = 0
		for _ in set do
			n += 1
		end
		return n
	end

	local function knownPet(id: string): boolean
		for _, pet in petsList do
			if pet.Id == id then
				return true
			end
		end
		return false
	end

	local function knownVariant(id: string): boolean
		for _, v in variants do
			if v.Id == id then
				return true
			end
		end
		return false
	end

	local function knownTheme(name: string): boolean
		for _, theme in themes do
			if theme.Name == name then
				return true
			end
		end
		return false
	end

	local function knownShape(shape: string): boolean
		for _, name in shapes do
			if name == shape then
				return true
			end
		end
		return false
	end

	function I.newState(): State
		return { pets = {}, shiny = {}, variants = {}, themes = {}, themesCleared = {}, formats = {} }
	end

	-- Nome para mostrar: "Patinho", "Patinho Dourado", "Patinho Brilhante",
	-- "Patinho Dourado Brilhante". O grau Dourado/Arco-íris é o da fusão; o
	-- Brilhante vem por último porque é ortogonal a ele.
	function I.displayName(id: string, tier: number, shiny: boolean?): string
		local name = id
		local tierName = if tiers[tier + 1] then tiers[tier + 1].Name else ""
		if tierName ~= "" then
			name = name .. " " .. tierName
		end
		if shiny then
			name = name .. " Brilhante"
		end
		return name
	end

	function I.markPet(state: State, id: string, tier: number?, shiny: boolean?)
		local t = tier or 0
		if not knownPet(id) or t < 0 or t >= #tiers then
			return
		end
		state.pets[id .. ":" .. t] = true
		if shiny then
			state.shiny[id] = true
		end
	end

	function I.markVariant(state: State, variantId: string)
		if knownVariant(variantId) then
			state.variants[variantId] = true
		end
	end

	-- `cleared` = limpou uma piscina neste tema (vale o selo do tema).
	function I.markTheme(state: State, themeName: string, cleared: boolean?)
		if not knownTheme(themeName) then
			return
		end
		state.themes[themeName] = true
		if cleared then
			state.themesCleared[themeName] = true
		end
	end

	function I.markFormat(state: State, shape: string)
		if knownShape(shape) then
			state.formats[shape] = true
		end
	end

	-- Tema da fase (o ciclo é o mesmo de GameRules.theme).
	function I.themeForPhase(phase: number): string
		return themes[(phase - 1) % #themes + 1].Name
	end

	-- Primeira fase do ciclo em que o tema aparece (1..7).
	function I.themePhase(themeName: string): number?
		for i, theme in themes do
			if theme.Name == themeName then
				return i
			end
		end
		return nil
	end

	-- Primeira fase (a partir da 3) com este formato, sem rebirth. Quadrada
	-- também é as fases 1-2, sempre.
	function I.formatFirstPhase(shape: string): number?
		if shapeForPhase then
			for phase = 3, 13 do
				if shapeForPhase(phase, 0) == shape then
					return phase
				end
			end
			return nil
		end
		local known = { Pino = 3, Serpentina = 4, ["Orgânica"] = 5, L = 6, Losango = 7, Cruz = 8,
			Retangular = 9, Redonda = 10, Quadrada = 11, ["Coração"] = 12, Gato = 13 }
		return known[shape]
	end

	-- Onde conseguir um formato que falta.
	function I.formatSource(shape: string): string
		if shape == "Quadrada" then
			return "Fases 1-2 (sempre) e depois em ciclo a cada 6 fases"
		end
		local first = I.formatFirstPhase(shape)
		if first then
			return string.format("A partir da fase 3 — cai na fase %d (ciclo de 11; cada rebirth desloca 1 casa)", first)
		end
		return "A partir da fase 3 (sorteio por fase)"
	end

	-- Em quais ovos a espécie sai, com as chances ("Ovo Praia (50%) ou Ovo ...").
	function I.eggSource(id: string): string
		local parts: { string } = {}
		for _, egg in eggs do
			for _, option in egg.Pets do
				if option.Id == id then
					table.insert(parts, string.format("Ovo %s (%d%%)", egg.Id, option.Chance))
				end
			end
		end
		if #parts == 0 then
			return "Ovo (ver as chances na tela de Pets)"
		end
		return table.concat(parts, " ou ")
	end

	-- "Id:grau" ou "Id:grau*" -> (id, grau, brilhante). Mesmo formato do PetRules.
	local function parseKey(key: string): (string, number, boolean)
		local id, tier, star = string.match(key, "^(.-):(%d)(%*?)$")
		return id or key, tonumber(tier) or 0, star == "*"
	end

	-- Progresso retroativo do que o perfil já tem: pets no inventário, tema
	-- atual, e a fase 1 limpa (bestTime, fase > 1 ou rebirth > 0). Só soma,
	-- nunca tira. Formatos limpos antes da v0.19.0 (fora a fase 1) não dá para
	-- recuperar — o save não guarda — e começam do zero.
	function I.derive(state: State, snapshot: any)
		if type(snapshot) ~= "table" then
			return
		end
		if type(snapshot.pets) == "table" then
			for key, entry in snapshot.pets do
				local n = if type(entry) == "table" then entry.n
					elseif type(entry) == "number" then entry
					else 0
				if type(key) == "string" and type(n) == "number" and n >= 1 then
					local id, tier, shiny = parseKey(key)
					I.markPet(state, id, tier, shiny)
				end
			end
		end
		local phase = if type(snapshot.phase) == "number" and snapshot.phase >= 1
			then math.floor(snapshot.phase)
			else 1
		local rebirths = if type(snapshot.rebirths) == "number" and snapshot.rebirths >= 0
			then math.floor(snapshot.rebirths)
			else 0
		-- o tema da fase atual o jogador já viu; o formato atual ainda não limpou
		I.markTheme(state, I.themeForPhase(phase))
		local clearedPhase1 = (type(snapshot.bestTime) == "number" and snapshot.bestTime > 0)
			or phase > 1 or rebirths > 0
		if clearedPhase1 then
			I.markFormat(state, "Quadrada")
			I.markTheme(state, I.themeForPhase(1), true)
		end
	end

	-- Contagem por categoria e geral (57 entradas no total).
	function I.counts(state: State): any
		local petsFound = count(state.pets)
		local petsTotal = #petsList * #tiers
		local shinyFound = count(state.shiny)
		local shinyTotal = #petsList
		local variantsFound = count(state.variants)
		local themesFound = count(state.themes)
		local formatsFound = count(state.formats)
		local found = petsFound + shinyFound + variantsFound + themesFound + formatsFound
		local total = petsTotal + shinyTotal + #variants + #themes + #shapes
		return {
			pets = { found = petsFound, total = petsTotal },
			shiny = { found = shinyFound, total = shinyTotal },
			variants = { found = variantsFound, total = #variants },
			themes = { found = themesFound, total = #themes },
			formats = { found = formatsFound, total = #shapes },
			total = { found = found, total = total },
			pct = if total > 0 then math.floor(found / total * 100) else 0,
		}
	end

	-- Selos: um por tema (só com piscina limpa nele) e marcos de % geral.
	function I.badges(state: State): any
		local c = I.counts(state)
		local themeBadges: { [string]: boolean } = {}
		for _, theme in themes do
			themeBadges[theme.Name] = state.themesCleared[theme.Name] == true
		end
		local milestones: { any } = {}
		for i, pct in IndexRules.DEFAULTS.Milestones do
			table.insert(milestones, {
				pct = pct,
				name = IndexRules.DEFAULTS.MilestoneNames[i] or ("Selo " .. pct .. "%"),
				earned = c.pct >= pct,
			})
		end
		return { themes = themeBadges, milestones = milestones }
	end

	-- Tudo que falta, com onde conseguir. Ordem: Pets, Brilhantes, Variantes,
	-- Temas, Formatos (a janela agrupa por aba; a aba Faltando mostra tudo).
	function I.missing(state: State): { any }
		local out: { any } = {}
		for _, pet in petsList do
			for tier = 0, #tiers - 1 do
				local key = pet.Id .. ":" .. tier
				if not state.pets[key] then
					local source = if tier == 0
						then I.eggSource(pet.Id)
						else string.format("Fundir 3 %s", I.displayName(pet.Id, tier - 1, false))
					table.insert(out, {
						category = "Pets",
						id = key,
						label = I.displayName(pet.Id, tier, false),
						source = source,
					})
				end
			end
			if not state.shiny[pet.Id] then
				table.insert(out, {
					category = "Brilhantes",
					id = pet.Id,
					label = I.displayName(pet.Id, 0, true),
					source = I.eggSource(pet.Id)
						.. string.format(" — ~%.0f%% de sair Brilhante ao chocar; nunca à venda",
							IndexRules.DEFAULTS.ShinyChance * 100),
				})
			end
		end
		for _, v in variants do
			if not state.variants[v.Id] then
				local source: string
				if v.Id == "Festiva" then
					source = "Só durante eventos — 2 células por evento"
				elseif (v.Chance or 0) > 0 then
					local pct = string.format("%g", v.Chance * 100):gsub("%.", ",")
					source = string.format("Célula mutada em qualquer piscina (~%s%% das células)", pct)
				else
					source = "Célula mutada em qualquer piscina"
				end
				table.insert(out, {
					category = "Variantes",
					id = v.Id,
					label = v.Id .. " (x" .. v.Mult .. ")",
					source = source,
				})
			end
		end
		for i, theme in themes do
			if not state.themes[theme.Name] then
				table.insert(out, {
					category = "Temas",
					id = theme.Name,
					label = theme.Name,
					source = string.format("Fase %d, %d, %d... (ciclo de %d temas)",
						i, i + #themes, i + 2 * #themes, #themes),
				})
			end
		end
		for _, shape in shapes do
			if not state.formats[shape] then
				table.insert(out, {
					category = "Formatos",
					id = shape,
					label = "Piscina " .. shape,
					source = I.formatSource(shape),
				})
			end
		end
		return out
	end

	-- Lê o que foi salvo: só entradas conhecidas voltam; o resto some sem quebrar.
	function I.restore(saved: any): State
		local state = I.newState()
		if type(saved) ~= "table" then
			return state
		end
		local function restoreSet(savedSet: any, valid: { [string]: boolean }): { [string]: boolean }
			local out: { [string]: boolean } = {}
			if type(savedSet) ~= "table" then
				return out
			end
			for key in savedSet do
				if type(key) == "string" and valid[key] then
					out[key] = true
				end
			end
			return out
		end
		local petKeys: { [string]: boolean } = {}
		for _, pet in petsList do
			for tier = 0, #tiers - 1 do
				petKeys[pet.Id .. ":" .. tier] = true
			end
		end
		local shinyKeys: { [string]: boolean } = {}
		local variantKeys: { [string]: boolean } = {}
		local themeKeys: { [string]: boolean } = {}
		local formatKeys: { [string]: boolean } = {}
		for _, pet in petsList do
			shinyKeys[pet.Id] = true
		end
		for _, v in variants do
			variantKeys[v.Id] = true
		end
		for _, theme in themes do
			themeKeys[theme.Name] = true
		end
		for _, shape in shapes do
			formatKeys[shape] = true
		end
		state.pets = restoreSet(saved.pets, petKeys)
		state.shiny = restoreSet(saved.shiny, shinyKeys)
		state.variants = restoreSet(saved.variants, variantKeys)
		state.themes = restoreSet(saved.themes, themeKeys)
		state.themesCleared = restoreSet(saved.themesCleared, themeKeys)
		state.formats = restoreSet(saved.formats, formatKeys)
		return state
	end

	return I
end

return IndexRules

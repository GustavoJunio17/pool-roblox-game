--!strict
-- Regras do jogador (coleta, venda, upgrades, fases, rebirth, salvamento). Puro: a config e o
-- PoolRules entram por parâmetro, então roda igual no Roblox e nos testes.

local GameRules = {}

-- PoolShapes entra por script.Parent no Roblox e por caminho relativo nos testes (o CLI Luau
-- não tem `script`); os dois jeitos carregam o mesmo módulo.
local PoolShapes = if script ~= nil
	then require(script.Parent.PoolShapes)
	else require("./PoolShapes")

export type State = {
	coins: number,
	carried: number, -- itens na mochila
	carriedValue: number, -- quanto a mochila vale ao vender (preço da fase em que foi coletado)
	phase: number,
	rebirths: number,
	totalCollected: number, -- para o ranking; nunca zera
	upgrades: { [string]: number },
	pool: any, -- PoolRules.Pool
	tutorial: number, -- passo atual (ver Tutorial.luau)
	phaseTime: number, -- segundos jogados na piscina atual
	bestTime: number, -- melhor tempo na fase 1 (0 = nenhum), para o ranking
	gems: number, -- gemas e pets nunca zeram no rebirth
	pets: any, -- PetRules.Inventory
	equipped: { string }, -- chaves dos pets em uso
	boosts: { [string]: number }, -- segundos restantes
	owned: { [string]: boolean }, -- visuais comprados
	decorations: { [string]: boolean }, -- enfeites do lote comprados (v0.21.0)
	skin: string,
	trail: string,
	statues: any, -- StatueRules.Inventory (não zera no rebirth)
	pedestals: { string }, -- chaves das estátuas nos pedestais ("" = vazio)
	dailyDay: number,
	streak: number,
	missions: { any },
	issued: number, -- quantas missões já foram dadas
	rares: { Rare }, -- itens raros na piscina atual
	needsRares: boolean, -- piscina nova esperando os raros aparecerem
	collectCarry: number, -- frações de bolinha acumuladas entre ticks (não são salvas)
	petCarry: number,
	autoCarry: number, -- idem, do Coletor Automático (rebirth 3)
	tutorialPool: boolean, -- piscina de treino de 200 itens (v0.18.0); some ao limpá-la
	starterClaimed: boolean, -- ovo grátis da primeira venda já foi dado (v0.18.0)
	friends: number, -- amigos no servidor agora (só da sessão; não é salvo)
	visiting: number?, -- lote que está visitando, ou nil (só da sessão; não é salvo)
	touch: boolean, -- aparelho de toque (só da sessão; não é salvo; ver ZoneMechanics)
	samples: { [string]: number }, -- amostras de bolinha mutada (só para troca; v0.19.0)
	index: any?, -- progresso do índice de coleção (v0.19.0); nil sem o módulo ligado
	passes: { [string]: boolean }, -- vem do Roblox a cada entrada; não é salvo
	paid: boolean, -- já comprou produto com Robux (não concorre no ranking de tempo)
	receipts: { string }, -- compras já entregues, para nunca entregar duas vezes
	pendingStatues: { any }, -- estátuas de compras pagas sem StatueRules ligado; entregar depois
	music: number, -- volumes de 0 a 10
	sfx: number,
}

export type Rare = { cell: number, kind: string }

export type Clear = { bonus: number, phase: number, time: number, medal: string?, medalBonus: number, assisted: boolean, statue: any?, tutorial: boolean }

-- tempo de quem já tinha a piscina pela metade antes das medalhas: não concorre
local UNTIMED = 1e6

function GameRules.new(config: any, poolRules: any, petRules: any, metaRules: any, statueRules: any?, mutationsRules: any?, socialRules: any?, zoneRules: any?, tradeRules: any?, indexRules: any?)
	local R = {}
	local Pets = petRules.new(config)
	local Meta = metaRules.new(config)
	local Statues = if statueRules then statueRules.new(config) else nil
	local Mutations = if mutationsRules then mutationsRules.new(config) else nil
	local Social = if socialRules then socialRules.new(config) else nil
	local Zone = if zoneRules then zoneRules.new(config) else nil
	local Trade = if tradeRules then tradeRules.new(config) else nil
	local Index = if indexRules then indexRules.new(config, PoolShapes) else nil
	R.Pets = Pets
	R.Meta = Meta
	R.Statues = Statues
	R.Mutations = Mutations
	R.Social = Social
	R.Zone = Zone
	R.Trade = Trade
	R.Index = Index

	function R.phaseItems(phase: number): number
		local sizes = config.Pool.Sizes
		if phase <= #sizes then
			return sizes[phase]
		end
		-- depois da lista: 2.5x, 5x, 10x do último, e assim por diante (ciclo 1-2-5)
		local beyond = phase - #sizes
		local step = ({ 2.5, 5, 10 })[(beyond - 1) % 3 + 1]
		return math.min(1e12, sizes[#sizes] * step * 10 ^ ((beyond - 1) // 3))
	end

	-- Células ativas da fase (o formato depende da fase e dos rebirths; ver PoolShapes).
	local function poolShape(phase: number, rebirths: number): (string, number, number)
		local shape = PoolShapes.shapeForPhase(phase, rebirths)
		local gridSize = PoolShapes.gridSizeForPhase(phase)
		local active = PoolShapes.activeCount(PoolShapes.mask(shape, gridSize))
		return shape, gridSize, active
	end

	-- Quantos itens vale cada bolinha DESENHADA no cliente (só visual; a economia usa itens reais).
	-- A pilha desenhada é limitada ao teto do tier (PoolShapes.depthForPhase): piscinas gigantes
	-- desenham cada bolinha valendo vários itens, mas só na tela — 1 item coletado continua sendo
	-- 1 item na mochila e na venda. `total` é o tamanho da piscina: o da fase, ou o da piscina
	-- de treino (v0.18.0), que é bem menor e por isso bem mais rasa.
	function R.renderUnitFor(total: number, phase: number, rebirths: number?): number
		local _, _, active = poolShape(phase, rebirths or 0)
		local maxLayers = math.max(1, math.floor(PoolShapes.depthForPhase(phase) / config.Pool.LayerHeight))
		local tallest = math.ceil(total / active) -- coluna mais alta, em itens
		return math.max(1, math.ceil(tallest / maxLayers))
	end

	function R.renderUnit(phase: number, rebirths: number?): number
		return R.renderUnitFor(R.phaseItems(phase), phase, rebirths)
	end

	-- Profundidade VISUAL do poço de uma fase: a altura da pilha desenhada, limitada pelo teto do
	-- tier (30 nas fases 1-3, 55 nas 4-6, 80 nas 7+). O fundo fica a esta profundidade; o nível
	-- onde o jogador anda desce proporcionalmente a remaining/total. Não é a economia: o total de
	-- itens da fase não muda com a profundidade.
	function R.poolDepthFor(total: number, phase: number, rebirths: number?): number
		local _, _, active = poolShape(phase, rebirths or 0)
		local tallest = math.ceil(total / active)
		local layers = math.ceil(tallest / R.renderUnitFor(total, phase, rebirths))
		return layers * config.Pool.LayerHeight
	end

	function R.phaseDepth(phase: number, rebirths: number?): number
		return R.poolDepthFor(R.phaseItems(phase), phase, rebirths)
	end

	function R.itemValue(phase: number, rebirths: number): number
		return config.Economy.BaseValue * config.Economy.ValueGrowth ^ (phase - 1) * (1 + config.Rebirth.ValueBonus * rebirths)
	end

	function R.theme(phase: number): any
		return config.Themes[(phase - 1) % #config.Themes + 1]
	end

	function R.upgradeDef(id: string): any
		for _, def in config.Upgrades do
			if def.Id == id then
				return def
			end
		end
		return nil
	end

	function R.statAt(id: string, level: number): number
		local def = R.upgradeDef(id)
		if def.Mode == "mult" then
			return def.Base * def.Growth ^ level
		elseif def.Mode == "mixed" then
			return math.floor((def.Base + def.Step * level) * def.Growth ^ level)
		end
		return def.Base + def.Step * level
	end

	function R.petBonus(state: State): any
		local bonus = Pets.bonus(state.pets, state.equipped)
		local pet = R.statueBuffs(state).Pet
		if pet > 0 then
			bonus.helper *= 1 + pet
			bonus.value *= 1 + pet
			bonus.range *= 1 + pet
			bonus.luck *= 1 + pet
		end
		return bonus
	end

	-- Posse de um passe (ex.: hasPass(state, "Collector") — a Frente A lê o Colecionador daqui
	-- para dar +1 pedestal e +10% de chance de estátua; ver Game.Shop.CollectorExtraPedestals).
	function R.hasPass(state: State, id: string): boolean
		return state.passes[id] == true
	end

	function R.petSlots(state: State): number
		return config.Pets.MaxEquipped + (if state.passes.PetSlot then config.Shop.ExtraPetSlots else 0)
			+ R.rebirthPetSlots(state.rebirths)
	end

	-- Quantos pedestais o jogador pode usar: 6 iniciais, +1 com o passe Colecionador,
	-- +1 por rebirth com pedestal (v0.18.0), máx. 8 (o jardim tem 8 lugares).
	function R.statueSlots(state: State): number
		return math.min(config.Statues.MaxSlots,
			config.Statues.BaseSlots + (if state.passes.Collector then config.Statues.PassSlots else 0)
				+ R.rebirthPedestals(state.rebirths))
	end

	-- Buffs das estátuas nos pedestais (só os pedestais liberados contam).
	function R.statueBuffs(state: State): any
		if not Statues then
			return { Collector = 0, Sell = 0, Backpack = 0, Range = 0, Luck = 0, Speed = 0, Clear = 0, Pet = 0 }
		end
		local placed: { string } = {}
		for i = 1, R.statueSlots(state) do
			table.insert(placed, state.pedestals[i] or "")
		end
		return Statues.buffs(placed)
	end

	-- Do inventário para o pedestal `slot` (só os liberados). False se não couber.
	function R.placeStatue(state: State, key: string, slot: number): boolean
		if not Statues or slot < 1 or slot > R.statueSlots(state) then
			return false
		end
		return Statues.place(state.statues, state.pedestals, key, slot)
	end

	-- Do pedestal de volta para o inventário. False se o pedestal estava vazio.
	function R.takeStatue(state: State, slot: number): boolean
		if not Statues or slot < 1 or slot > R.statueSlots(state) then
			return false
		end
		local key = Statues.take(state.pedestals, slot)
		if not key then
			return false
		end
		local id, rarity, grade = Statues.parse(key)
		Statues.add(state.statues, id, rarity, grade)
		return true
	end

	-- Funde 3 iguais numa do grau acima. Retorna a chave nova, ou nil.
	function R.fuseStatue(state: State, key: string): string?
		if not Statues then
			return nil
		end
		local ok, result = Statues.fuse(state.statues, key)
		return if ok then result else nil
	end

	-- Valor final de um atributo: melhoria, rebirth, passe, impulso, estátuas e pets.
	function R.stat(state: State, id: string): number
		local value = R.statAt(id, state.upgrades[id] or 0)
		if id == "Collector" then
			value *= 1 + config.Rebirth.SpeedBonus * state.rebirths
			value *= 1 + R.statueBuffs(state).Collector
			if Meta.boostActive(state, "Turbo") then
				value *= 2
			end
			if state.passes.Turbo then
				value *= config.Shop.TurboMultiplier
			end
		elseif id == "Backpack" then
			value *= 1 + R.statueBuffs(state).Backpack
			if state.passes.Backpack then
				value *= config.Shop.BackpackMultiplier
			end
			if Meta.boostActive(state, "Bag") then
				value *= 2
			end
		elseif id == "Range" then
			value += R.petBonus(state).range + R.statueBuffs(state).Range
		elseif id == "Speed" then
			value *= 1 + R.statueBuffs(state).Speed
			-- v0.19.0 (pacing): Gelo escorrega — +15% de velocidade quando o tema
			-- está desbloqueado. Sem o ZoneMechanics injetado, não muda nada.
			if Zone then
				value *= Zone.speedMult(R.theme(state.phase), state.rebirths, Zone.missionsDone(state), state.phase, state.touch)
			end
		end
		return value
	end

	-- Quantas vezes mais rápido os itens raros voltam.
	function R.luck(state: State): number
		local luck = 1 + R.petBonus(state).luck + R.statueBuffs(state).Luck
		return if Meta.boostActive(state, "Luck") then luck * 3 else luck
	end

	-- Experiência dos pets e progresso de missão para `items` recolhidos (itens reais, 1 por 1).
	local function gathered(state: State, items: number)
		if items > 0 then
			Pets.train(state.pets, state.equipped, items * (1 + R.statueBuffs(state).Pet))
			Meta.progress(state, "Collect", items)
		end
	end

	-- bolinhas por segundo (o upgrade diz quantas por pegada)
	function R.rate(state: State): number
		return R.stat(state, "Collector") / config.Pool.GrabSeconds
	end

	function R.upgradeCost(id: string, level: number): number?
		local def = R.upgradeDef(id)
		if def == nil or level >= def.MaxLevel then
			return nil
		end
		return math.floor(def.Cost * def.CostGrowth ^ level)
	end

	-- Uma piscina nova, já com as mutações sorteadas (v0.18.0). `total` só muda na
	-- piscina de treino; sem ele, é o tamanho da fase.
	local function newPool(phase: number, rebirths: number, total: number?, random: (() -> number)?): any
		local shape, gridSize = poolShape(phase, rebirths)
		local pool = poolRules.new(gridSize, config.Pool.CellSize, total or R.phaseItems(phase), shape, phase, rebirths)
		if Mutations then
			pool.mutations = Mutations.roll(pool.active, random)
		end
		return pool
	end

	-- `fullPool`: fase 1 cheia, sem piscina de treino (só para testes que precisam da
	-- fase 1; jogador novo de verdade sempre começa na treino).
	function R.newState(fullPool: boolean?): State
		local tutorialItems = if fullPool or not config.Tutorial then nil else config.Tutorial.PoolItems
		local pool = if tutorialItems then newPool(1, 0, tutorialItems) else newPool(1, 0)
		if tutorialItems then
			-- as bolinhas da treino ficam no meio da piscina: o jogador nasce de frente
			-- para elas e enche a mochila em segundos, em vez de caçar 1 bolinha por célula
			-- na grade toda (ver PoolRules.concentrate)
			local activeSet: { [number]: boolean } = {}
			for _, cell in pool.active do
				activeSet[cell] = true
			end
			local middle: { number } = {}
			local start = math.floor((pool.cells - 6) / 2) + 1
			for row = start, start + 5 do
				for col = start, start + 5 do
					local cell = (row - 1) * pool.cells + col
					if activeSet[cell] then
						table.insert(middle, cell)
					end
				end
			end
			poolRules.concentrate(pool, middle)
		end
		local state: State = {
			coins = 0,
			carried = 0,
			carriedValue = 0,
			phase = 1,
			rebirths = 0,
			totalCollected = 0,
			upgrades = {},
			-- quem nunca jogou começa na piscina de treino (200 itens), não nos 8 mil da
			-- fase 1: a primeira venda, o primeiro upgrade e a primeira limpeza cabem no
			-- primeiro minuto (v0.18.0). Ao limpá-la, a piscina vira a fase 1 normal.
			pool = pool,
			tutorial = 1,
			phaseTime = 0,
			bestTime = 0,
			gems = 0,
			pets = {},
			equipped = {},
			boosts = {},
			owned = {},
			decorations = {},
			skin = "SkinClassic",
			trail = "TrailNone",
			statues = if Statues then Statues.newInventory() else {},
			pedestals = if Statues then Statues.newPedestals(config.Statues.MaxSlots) else {},
			dailyDay = 0,
			streak = 0,
			missions = {},
			issued = 0,
			rares = {},
			needsRares = true,
			collectCarry = 0,
			petCarry = 0,
			autoCarry = 0,
			tutorialPool = tutorialItems ~= nil,
			starterClaimed = false,
			friends = 0,
			visiting = nil,
			touch = false,
			samples = {},
			index = if Index then Index.newState() else nil,
			passes = {},
			paid = false,
			receipts = {},
			pendingStatues = {},
			music = 5,
			sfx = 8,
		}
		Meta.fillMissions(state)
		return state
	end

	local function pick(list: { any }, field: string, roll: number): any
		local total = 0
		for _, item in list do
			total += item[field]
		end
		local at = roll * total
		for _, item in list do
			at -= item[field]
			if at < 0 then
				return item
			end
		end
		return list[#list]
	end

	-- Abre um ovo. `roll` em [0, 1) vem do servidor. `shinyRoll` é um segundo
	-- sorteio independente (v0.19.0): sem ele, nunca nasce Brilhante. Retorna a
	-- chave do pet, ou nil sem gemas.
	function R.hatch(state: State, eggId: string, roll: number, shinyRoll: number?): string?
		local egg = Pets.egg(eggId)
		if not egg or state.gems < egg.Gems then
			return nil
		end
		state.gems -= egg.Gems
		local key = Pets.key(Pets.roll(egg, roll), 0, if shinyRoll ~= nil then Pets.rollShiny(shinyRoll) else false)
		Pets.add(state.pets, key)
		Pets.equip(state.pets, state.equipped, key, R.petSlots(state)) -- vaga livre: já entra
		Meta.progress(state, "Egg", 1)
		return key
	end

	-- Ovo grátis da primeira venda (v0.18.0): garantido, sem gemas, uma vez só. Não é
	-- compra nem sorteio pago: o ovo é dado, e o pet que sai dele é o prêmio. `roll` em
	-- [0, 1) vem do servidor; `shinyRoll` é o segundo sorteio do Brilhante (v0.19.0).
	-- Retorna a chave do pet, ou nil se já foi dado.
	function R.grantStarterPet(state: State, roll: number, shinyRoll: number?): string?
		if state.starterClaimed then
			return nil
		end
		local egg = Pets.egg(config.Tutorial.StarterEgg or "Praia")
		if not egg then
			return nil
		end
		state.starterClaimed = true
		local key = Pets.key(Pets.roll(egg, roll), 0, if shinyRoll ~= nil then Pets.rollShiny(shinyRoll) else false)
		Pets.add(state.pets, key)
		Pets.equip(state.pets, state.equipped, key, R.petSlots(state))
		Meta.progress(state, "Egg", 1)
		return key
	end

	-- Uma célula nova mutada (o respawn do servidor). Retorna a célula, ou nil.
	function R.spawnMutation(state: State, random: (() -> number)?): number?
		if not Mutations then
			return nil
		end
		local cell, variant = Mutations.spawnOne(state.pool.active, state.pool.counts, state.pool.mutations, random)
		if cell then
			state.pool.mutations[cell] = variant
		end
		return cell
	end

	-- O evento aplica Festiva em algumas células. Retorna as células aplicadas.
	function R.applyEventMutations(state: State, random: (() -> number)?): { number }
		if not Mutations then
			return {}
		end
		return Mutations.applyEvent(state.pool.active, state.pool.counts, state.pool.mutations, config.Mutations.EventCells or 0, random)
	end

	function R.rareKind(id: string): any
		for _, kind in config.Rares.Kinds do
			if kind.Id == id then
				return kind
			end
		end
		return nil
	end

	function R.spawnRare(state: State, random: () -> number): boolean
		if #state.rares >= config.Rares.MaxPerPool then
			return false
		end
		-- os raros só nascem em células ativas do formato atual
		local cell = state.pool.active[math.floor(random() * #state.pool.active) + 1]
		table.insert(state.rares, { cell = cell, kind = pick(config.Rares.Kinds, "Weight", random()).Id })
		return true
	end

	function R.fillRares(state: State, random: () -> number)
		if state.needsRares then
			state.needsRares = false
			while R.spawnRare(state, random) do
			end
		end
	end

	-- Pega os raros ao alcance de quem está em (x, z). Retorna o que foi ganho.
	function R.grabRares(state: State, x: number, z: number): { { kind: string, gems: number, coins: number } }
		local got = {}
		if not poolRules.contains(state.pool, x, z) then
			return got
		end
		local reach = R.stat(state, "Range") + config.Pool.CellSize / 2
		for i = #state.rares, 1, -1 do
			local rare = state.rares[i]
			local cx, cz = poolRules.cellCenter(state.pool, rare.cell)
			if (cx - x) ^ 2 + (cz - z) ^ 2 <= reach * reach then
				local kind = R.rareKind(rare.kind)
				local coins = math.floor(kind.Bags * R.stat(state, "Backpack") * R.itemValue(state.phase, state.rebirths))
				state.gems += kind.Gems
				state.coins += coins
				table.insert(got, { kind = kind.Id, gems = kind.Gems, coins = coins })
				table.remove(state.rares, i)
				Meta.progress(state, "Rare", 1)
			end
		end
		return got
	end

	-- Coleta passiva de uma célula sorteada: os pets e o Coletor Automático usam o mesmo
	-- caminho — só muda de onde vem a fração do ritmo e onde sobram as frações de item.
	-- Bolinha mutada vale mais para quem quer que a pegue (o extra é no valor, não na
	-- contagem). Retorna (itens, células alteradas, fração acumulada).
	local function passiveCollect(state: State, fraction: number, dt: number, random: () -> number, carry: number): (number, { number }, number)
		if fraction <= 0 or state.pool.remaining <= 0 then
			return 0, {}, carry
		end
		carry += R.rate(state) * fraction * dt
		local ready = math.floor(carry + 1e-6)
		carry -= ready
		local amount = math.min(ready, R.freeSpace(state))
		-- o ponto sorteado é uma célula ativa do formato atual
		local cell = state.pool.active[math.floor(random() * #state.pool.active) + 1]
		local x, z = poolRules.cellCenter(state.pool, cell)
		local taken, changed, mutated = poolRules.collect(state.pool, x, z, 0, amount, true)
		local itemValue = R.itemValue(state.phase, state.rebirths)
		state.carried += taken
		state.carriedValue += taken * itemValue
		if Mutations and mutated then
			state.carriedValue += Mutations.extraValue(mutated, itemValue)
		end
		state.totalCollected += taken
		gathered(state, taken)
		return taken, changed, carry
	end

	-- Os pets coletam sozinhos para a mochila, de um ponto sorteado da piscina.
	function R.helperCollect(state: State, dt: number, random: () -> number): (number, { number })
		local taken, changed, carry = passiveCollect(state, R.petBonus(state).helper, dt, random, state.petCarry)
		state.petCarry = carry
		return taken, changed
	end

	-- O Coletor Automático (rebirth 3, v0.18.0) coleta sozinho, mesmo longe da piscina:
	-- uma fração do ritmo do jogador, sem precisar de pet. Não é mochila infinita: o
	-- que ele pega ocupa espaço na mochila como qualquer coleta.
	function R.autoCollect(state: State, dt: number, random: () -> number): (number, { number })
		local taken, changed, carry = passiveCollect(state, R.autoCollectorRate(state.rebirths), dt, random, state.autoCarry)
		state.autoCarry = carry
		return taken, changed
	end

	function R.freeSpace(state: State): number
		return math.max(0, math.floor(R.stat(state, "Backpack")) - state.carried)
	end

	-- Um passo de coleta com o jogador em (x, z) da própria piscina. Retorna (itens,
	-- células alteradas, mutação que mais valeu nesta coleta, ou nil, mapa de
	-- mutações coletadas): o terceiro valor é o que o servidor usa para o anúncio
	-- do jackpot (v0.18.0); o quarto é o que vira amostras de troca (v0.19.0).
	function R.collect(state: State, x: number, z: number, dt: number): (number, { number }, { variant: string, value: number }?, { [string]: number }?)
		if not poolRules.contains(state.pool, x, z) then
			return 0, {}, nil, nil
		end
		-- v0.19.0 (pacing): a mecânica da zona (formato + tema) muda a VELOCIDADE
		-- e o VALOR da coleta — nunca a contagem (1 item = 1 item). Sem o módulo
		-- injetado, os dois multiplicadores são 1.0 e o ritmo é o de antes. A
		-- coleta passiva (pets e Coletor Automático) não usa a mecânica: ela
		-- premia quem coleta posicionado.
		local zoneRate, zoneValue = 1, 1
		if Zone then
			zoneRate, zoneValue = Zone.multipliers({
				shape = state.pool.shape,
				theme = R.theme(state.phase),
				x = x, z = z,
				cells = state.pool.cells,
				cellSize = state.pool.cellSize,
				counts = state.pool.counts,
				total = state.pool.total,
				activeCount = #state.pool.active,
				rebirths = state.rebirths,
				missionsDone = Zone.missionsDone(state),
				phase = state.phase,
				tutorial = state.tutorialPool,
				touch = state.touch,
			})
		end
		state.collectCarry += R.rate(state) * zoneRate * dt
		local ready = math.floor(state.collectCarry + 1e-6)
		state.collectCarry -= ready
		local amount = math.min(ready, R.freeSpace(state))
		local magnet = state.pool.remaining <= state.pool.total * config.Pool.MagnetFraction
		local taken, changed, mutated = poolRules.collect(state.pool, x, z, R.stat(state, "Range"), amount, magnet)
		local itemValue = R.itemValue(state.phase, state.rebirths)
		state.carried += taken
		state.carriedValue += taken * itemValue * zoneValue
		local top = nil
		if Mutations and mutated then
			state.carriedValue += Mutations.extraValue(mutated, itemValue)
			top = Mutations.topMutated(mutated, itemValue)
		end
		state.totalCollected += taken
		gathered(state, taken)
		return taken, changed, top, mutated
	end

	-- Bônus de venda por amigos no servidor (v0.18.0): +10% por amigo, até +40%.
	-- É de graça para todo mundo, então vale para o ranking de tempo como os impulsos
	-- de gemas (ver D-027) — nada comprado entra aqui.
	function R.friendsBonus(state: State): number
		if not Social then
			return 0
		end
		return Social.friendsBonus(state.friends)
	end

	-- Bônus de venda por Charme (v0.21.0): +2% por enfeite comprado, teto de +10%.
	-- Comprado com moedas que qualquer um ganha jogando, então vale para o ranking
	-- de tempo como o bônus de pet e de estátua (ver D-027).
	function R.charmBonus(state: State): number
		return Meta.charmBonus(state)
	end

	function R.charmPercent(state: State): number
		return Meta.charmPercent(state)
	end

	-- Vende a mochila. Retorna as moedas ganhas.
	function R.sell(state: State): number
		if state.carried <= 0 then
			return 0
		end
		local multiplier = if state.passes.Sell then config.Shop.SellMultiplier else 1
		if Meta.boostActive(state, "Coins") then
			multiplier *= 2
		end
		local vip = if state.passes.Vip then config.Shop.VipSellBonus else 0
		local bonus = 1 + R.petBonus(state).value + R.statueBuffs(state).Sell + vip + R.friendsBonus(state) + R.charmBonus(state)
		local gained = math.floor(state.carriedValue * bonus * multiplier)
		state.coins += gained
		state.carried = 0
		state.carriedValue = 0
		Meta.progress(state, "Sell", 1)
		return gained
	end

	function R.medal(seconds: number): any
		for _, medal in config.Competition.Medals do
			if seconds <= medal.Seconds then
				return medal
			end
		end
		return nil
	end

	-- Se a piscina acabou, paga os bônus, sorteia uma estátua e passa de fase.
	-- `random` em [0, 1) vem do servidor; sem ele, math.random. Retorna o resumo, ou nil.
	-- A piscina de treino (v0.18.0) não passa de fase: ela vira a fase 1 normal (8 mil),
	-- paga só o bônus de limpeza e não dá medalha, recorde nem estátua — e o servidor
	-- não reporta essa limpeza para a competição (`tutorial = true`).
	function R.tryAdvance(state: State, random: (() -> number)?): Clear?
		if state.pool.remaining > 0 then
			return nil
		end
		local bonus = math.floor(state.pool.total * R.itemValue(state.phase, state.rebirths)
			* config.Economy.ClearBonusFraction * (1 + R.statueBuffs(state).Clear))
		if state.tutorialPool then
			state.tutorialPool = false
			state.coins += bonus
			state.phaseTime = 0
			state.pool = newPool(1, state.rebirths, nil, random)
			state.rares = {}
			state.needsRares = true
			return {
				bonus = bonus,
				phase = 1,
				time = 0,
				medal = nil,
				medalBonus = 0,
				assisted = false,
				statue = nil,
				tutorial = true,
			}
		end
		local time = state.phaseTime
		local medal = R.medal(time)
		local medalBonus = if medal then math.floor(bonus * medal.Bonus) else 0
		local assisted = state.paid or next(state.passes) ~= nil
		local result: Clear = {
			bonus = bonus,
			phase = state.phase,
			time = time,
			medal = if medal then medal.Name else nil,
			medalBonus = medalBonus,
			assisted = assisted,
			statue = nil,
			tutorial = false,
		}
		if Statues then
			local drop = Statues.rollDrop(state.phase, state.passes.Collector == true, random)
			if drop then
				Statues.add(state.statues, drop.id, drop.rarity, drop.grade)
				result.statue = drop
			end
		end
		if state.phase == 1 and not assisted and time > 0 and time < UNTIMED and (state.bestTime == 0 or time < state.bestTime) then
			state.bestTime = time
		end
		state.coins += bonus + medalBonus
		state.phase += 1
		state.phaseTime = 0
		state.pool = newPool(state.phase, state.rebirths, nil, random)
		state.rares = {}
		state.needsRares = true
		return result
	end

	function R.buyUpgrade(state: State, id: string): (boolean, string?)
		if R.upgradeDef(id) == nil then
			return false, "Unknown"
		end
		local level = state.upgrades[id] or 0
		local cost = R.upgradeCost(id, level)
		if cost == nil then
			return false, "MaxLevel"
		end
		if state.coins < cost then
			return false, "NoCoins"
		end
		state.coins -= cost
		state.upgrades[id] = level + 1
		Meta.progress(state, "Upgrade", 1)
		return true, nil
	end

	function R.product(id: string): any
		for _, product in config.Shop.Products do
			if product.Id == id then
				return product
			end
		end
		return nil
	end

	-- Quantas moedas um produto de moedas entrega agora (cresce com a fase e os rebirths).
	function R.productCoins(state: State, product: any): number
		return math.floor((product.Pools or 0) * R.phaseItems(state.phase) * R.itemValue(state.phase, state.rebirths))
	end

	-- Entrega um produto pago. `receipt` é o número da compra no Roblox: se já foi entregue, não repete.
	-- Retorna true quando este pedido entregou agora.
	function R.grantProduct(state: State, id: string, receipt: string): boolean
		local product = R.product(id)
		if not product or table.find(state.receipts, receipt) then
			return false
		end
		state.coins += R.productCoins(state, product)
		for _, boost in product.Boosts or {} do
			state.boosts[boost] = math.min((state.boosts[boost] or 0) + product.Seconds, 86400)
		end
		if product.Pet then
			local key = Pets.key(product.Pet, 0)
			Pets.add(state.pets, key)
			Pets.equip(state.pets, state.equipped, key, R.petSlots(state))
		end
		if product.Statue then
			-- estátua garantida, não é sorteio. Sem StatueRules ligado, fica pendente em vez
			-- de se perder (ver deliverPendingStatues).
			if Statues then
				Statues.add(state.statues, product.Statue.Id, product.Statue.Rarity, product.Statue.Grade)
			else
				table.insert(state.pendingStatues, {
					id = product.Statue.Id,
					rarity = product.Statue.Rarity,
					grade = product.Statue.Grade,
				})
			end
		end
		state.paid = true
		table.insert(state.receipts, receipt)
		while #state.receipts > 60 do
			table.remove(state.receipts, 1)
		end
		return true
	end

	-- Entrega as estátuas que ficaram pendentes sem StatueRules. Sem efeito sem o módulo.
	function R.deliverPendingStatues(state: State): number
		if not Statues or #state.pendingStatues == 0 then
			return 0
		end
		local delivered = #state.pendingStatues
		for _, statue in state.pendingStatues do
			Statues.add(state.statues, statue.id, statue.rarity, statue.grade)
		end
		table.clear(state.pendingStatues)
		return delivered
	end

	function R.rebirthPhase(rebirths: number): number
		return config.Rebirth.BasePhase + config.Rebirth.PhaseStep * rebirths
	end

	-- Quantos pedestais extras os rebirths já deram (antes do teto MaxSlots).
	function R.rebirthPedestals(rebirths: number): number
		local n = 0
		for _, at in config.Rebirth.PedestalAt or {} do
			if rebirths >= at then
				n += 1
			end
		end
		return n
	end

	-- Quantas vagas de pet extras os rebirths já deram.
	function R.rebirthPetSlots(rebirths: number): number
		local n = 0
		for _, at in config.Rebirth.PetSlotAt or {} do
			if rebirths >= at then
				n += 1
			end
		end
		return n
	end

	-- Ritmo do Coletor Automático (fração do ritmo do jogador): 10% no 3º rebirth,
	-- +5pp por rebirth depois dele, teto 25%. Antes do 3º, é 0.
	function R.autoCollectorRate(rebirths: number): number
		local auto = config.Rebirth.AutoCollector
		if not auto or rebirths < auto.AtRebirth then
			return 0
		end
		return math.min(auto.Cap, auto.Base + auto.Step * (rebirths - auto.AtRebirth))
	end

	-- Desbloqueios do rebirth `state.rebirths` (a contagem DEPOIS do rebirth): o que
	-- realmente melhorou. Pedestal comido pelo teto MaxSlots não aparece, e o Coletor
	-- Automático aparece como "+5pp" nos rebirths depois do 3º — todo rebirth tem
	-- alguma coisa nova para mostrar, além dos +50%/+25%.
	function R.rebirthUnlocks(state: State): { { Id: string, Name: string, Description: string } }
		local list = {}
		local before = state.rebirths - 1
		if R.rebirthPedestals(state.rebirths) > R.rebirthPedestals(before)
			and R.statueSlots(state) > math.min(config.Statues.MaxSlots,
				config.Statues.BaseSlots + (if state.passes.Collector then config.Statues.PassSlots else 0)
					+ R.rebirthPedestals(before)) then
			table.insert(list, { Id = "Pedestal", Name = "Jardim Maior", Description = "+1 pedestal de estátua" })
		end
		if R.rebirthPetSlots(state.rebirths) > R.rebirthPetSlots(before) then
			table.insert(list, { Id = "PetSlot", Name = "Equipe Maior", Description = "+1 pet equipado" })
		end
		local auto = config.Rebirth.AutoCollector
		if auto then
			if state.rebirths == auto.AtRebirth then
				table.insert(list, {
					Id = "AutoCollector",
					Name = "Coletor Automático",
					Description = string.format("coleta sozinho %.0f%% do seu ritmo", auto.Base * 100),
				})
			elseif state.rebirths > auto.AtRebirth and R.autoCollectorRate(state.rebirths) > R.autoCollectorRate(before) then
				table.insert(list, {
					Id = "AutoCollector",
					Name = "Coletor Automático",
					Description = string.format("agora coleta sozinho %.0f%% do seu ritmo", R.autoCollectorRate(state.rebirths) * 100),
				})
			end
		end
		return list
	end

	function R.rebirth(state: State): boolean
		if state.phase < R.rebirthPhase(state.rebirths) then
			return false
		end
		state.rebirths += 1
		state.phase = 1
		state.coins = 0
		state.carried = 0
		state.carriedValue = 0
		state.upgrades = {}
		state.phaseTime = 0
		state.tutorialPool = false -- rebirth volta para a fase 1 normal, nunca para a de treino
		state.autoCarry = 0
		state.pool = newPool(1, state.rebirths)
		state.rares = {}
		state.needsRares = true
		return true
	end

	function R.serialize(state: State): any
		return {
			version = 2, -- v2: sem base; estátuas e pedestais no lugar
			paid = state.paid,
			receipts = table.clone(state.receipts),
			pendingStatues = table.clone(state.pendingStatues),
			coins = state.coins,
			carried = state.carried,
			carriedValue = state.carriedValue,
			phase = state.phase,
			rebirths = state.rebirths,
			totalCollected = state.totalCollected,
			upgrades = table.clone(state.upgrades),
			cells = table.clone(state.pool.counts),
			tutorial = state.tutorial,
			tutorialPool = state.tutorialPool,
			starterClaimed = state.starterClaimed,
			mutations = table.clone(state.pool.mutations),
			samples = table.clone(state.samples),
			index = state.index,
			music = state.music,
			sfx = state.sfx,
			phaseTime = state.phaseTime,
			bestTime = state.bestTime,
			gems = state.gems,
			pets = state.pets,
			equipped = table.clone(state.equipped),
			boosts = table.clone(state.boosts),
			owned = table.clone(state.owned),
			decorations = table.clone(state.decorations),
			skin = state.skin,
			trail = state.trail,
			statues = table.clone(state.statues),
			pedestals = table.clone(state.pedestals),
			dailyDay = state.dailyDay,
			streak = state.streak,
			missions = state.missions,
			issued = state.issued,
			rares = if state.needsRares then nil else table.clone(state.rares),
		}
	end

	local function num(v: any, default: number, min: number): number
		if type(v) ~= "number" or v ~= v or v == math.huge or v < min then
			return default
		end
		return v
	end

	-- Pets, loja, estátuas, diário e missões salvos, descartando o que não existe.
	-- Saves da v1 (com `buildings`, `baseColor`, `bank`, `lastSeen`) são lidos sem quebrar:
	-- os campos da base são só ignorados.
	function R.restoreMeta(state: State, data: any)
		if Statues then
			state.statues = Statues.restore(data.statues)
			state.pedestals = Statues.restorePedestals(data.pedestals, config.Statues.MaxSlots)
		end
		state.pets = Pets.restore(data.pets)
		if type(data.equipped) == "table" then
			for _, key in data.equipped do
				if type(key) == "string" then
					table.insert(state.equipped, key)
				end
			end
			Pets.sanitize(state.pets, state.equipped, config.Pets.MaxEquipped + 2 + R.rebirthPetSlots(state.rebirths)) -- o passe chega depois; rebirth dá vaga
		else
			Pets.equipBest(state.pets, state.equipped, R.petSlots(state))
		end
		if type(data.boosts) == "table" then
			for _, def in config.Boosts do
				local left = num(data.boosts[def.Id], 0, 0)
				if left > 0 then
					state.boosts[def.Id] = math.min(left, 86400)
				end
			end
		end
		if type(data.owned) == "table" then
			for _, item in config.Cosmetics do
				if data.owned[item.Id] == true then
					state.owned[item.Id] = true
				end
			end
		end
		-- Enfeites do lote (v0.21.0): só ids do catálogo; save antigo (sem o campo)
		-- começa sem nenhum, e id desconhecido é ignorado.
		if type(data.decorations) == "table" then
			for _, item in config.Decorations do
				if data.decorations[item.Id] == true then
					state.decorations[item.Id] = true
				end
			end
		end
		state.paid = data.paid == true
		if type(data.receipts) == "table" then
			for _, receipt in data.receipts do
				if type(receipt) == "string" then
					table.insert(state.receipts, receipt)
				end
			end
		end
		-- Estátuas do inventário já foram restauradas acima por Statues.restore
		-- (formato "Id:Raridade:Grau" -> quantidade; entradas inválidas são ignoradas).
		if type(data.pendingStatues) == "table" then
			for _, statue in data.pendingStatues do
				if type(statue) == "table" and type(statue.id) == "string" and type(statue.rarity) == "string" then
					table.insert(state.pendingStatues, {
						id = statue.id,
						rarity = statue.rarity,
						grade = math.floor(num(statue.grade, 0, 0)),
					})
				end
			end
		end
		for _, item in config.Cosmetics do
			-- o passe só chega depois do perfil; quem salvou usando o visual VIP continua com ele
			local usable = state.owned[item.Id] or (item.Coins == 0 and item.Gems == 0)
			if usable and item.Slot == "Skin" and data.skin == item.Id then
				state.skin = item.Id
			elseif usable and item.Slot == "Trail" and data.trail == item.Id then
				state.trail = item.Id
			end
		end
		state.dailyDay = math.floor(num(data.dailyDay, 0, 0))
		state.streak = math.floor(num(data.streak, 0, 0))
		if type(data.missions) == "table" then
			state.issued = math.floor(num(data.issued, 0, 0))
			table.clear(state.missions)
			for _, mission in data.missions do
				if #state.missions >= config.Missions.Active then
					break
				end
				if type(mission) == "table" and type(mission.kind) == "string" and Meta.missionDef(mission.kind) then
					local goal = math.floor(num(mission.goal, 1, 1))
					local progress = math.floor(math.min(goal, num(mission.progress, 0, 0)))
					table.insert(state.missions, { kind = mission.kind, goal = goal, progress = progress })
				end
			end
			Meta.fillMissions(state)
		end
	end

	function R.deserialize(data: any): State
		local state = R.newState()
		if type(data) ~= "table" then
			return state
		end
		state.coins = num(data.coins, 0, 0)
		state.carried = math.floor(num(data.carried, 0, 0))
		state.carriedValue = num(data.carriedValue, 0, 0)
		state.phase = math.floor(num(data.phase, 1, 1))
		state.rebirths = math.floor(num(data.rebirths, 0, 0))
		state.totalCollected = math.floor(num(data.totalCollected, 0, 0))
		if type(data.upgrades) == "table" then
			for _, def in config.Upgrades do
				local level = math.floor(num(data.upgrades[def.Id], 0, 0))
				if level > 0 then
					state.upgrades[def.Id] = math.min(level, def.MaxLevel)
				end
			end
		end
		-- perfis de antes do tutorial que já jogaram não o veem
		local played = state.phase > 1 or state.rebirths > 0 or state.totalCollected > 0
		state.tutorial = math.floor(num(data.tutorial, if played then 5 else 1, 1))
		-- a grade muda com a fase (28/32/36) e o formato com fase+rebirths: um save antigo cuja
		-- grade não bate com a atual vira piscina cheia, como já acontecia com dados inválidos.
		-- Saves das fases 1-3 (grade 28) restauram exatos; o campo `unit` antigo é ignorado.
		-- A piscina de treino salva volta como piscina de treino (200 itens), não como fase 1
		-- de 8 mil: o total do save é o da treino. Save antigo (sem o campo) nunca é piscina
		-- de treino — quem já jogou não volta para ela.
		state.tutorialPool = data.tutorialPool == true
		state.starterClaimed = data.starterClaimed == true
		local poolTotal = if state.tutorialPool and config.Tutorial then config.Tutorial.PoolItems else R.phaseItems(state.phase)
		state.pool = poolRules.restore(PoolShapes.gridSizeForPhase(state.phase), config.Pool.CellSize,
			poolTotal, data.cells, PoolShapes.shapeForPhase(state.phase, state.rebirths),
			state.phase, state.rebirths)
		if Mutations then
			local activeSet: { [number]: boolean } = {}
			for _, cell in state.pool.active do
				activeSet[cell] = true
			end
			state.pool.mutations = Mutations.restore(data.mutations, activeSet, state.pool.counts)
		end
		local untouched = state.pool.remaining == state.pool.total
		state.phaseTime = num(data.phaseTime, if untouched then 0 else UNTIMED, 0)
		state.bestTime = num(data.bestTime, 0, 0)
		state.music = math.floor(math.min(10, num(data.music, state.music, 0)))
		state.sfx = math.floor(math.min(10, num(data.sfx, state.sfx, 0)))
		state.gems = math.floor(num(data.gems, 0, 0))
		R.restoreMeta(state, data)
		-- Amostras de troca (v0.19.0): só variantes conhecidas, até o teto.
		if Trade then
			state.samples = Trade.restoreSamples(data.samples)
		end
		-- Índice de coleção (v0.19.0): restaura e deriva o progresso retroativo
		-- que dá para tirar do save (pets, tema atual, fase 1 limpa).
		if Index then
			state.index = Index.restore(data.index)
			Index.derive(state.index, { pets = state.pets, phase = state.phase, rebirths = state.rebirths, bestTime = state.bestTime })
		end
		if type(data.rares) == "table" then
			state.needsRares = false
			for _, rare in data.rares do
				if #state.rares >= config.Rares.MaxPerPool then
					break
				end
				if type(rare) == "table" and R.rareKind(rare.kind) and num(rare.cell, 0, 1) >= 1 and rare.cell <= #state.pool.counts then
					table.insert(state.rares, { cell = math.floor(rare.cell), kind = rare.kind })
				end
			end
		end
		return state
	end

	return R
end

return GameRules

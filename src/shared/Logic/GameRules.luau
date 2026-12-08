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
	passes: { [string]: boolean }, -- vem do Roblox a cada entrada; não é salvo
	paid: boolean, -- já comprou produto com Robux (não concorre no ranking de tempo)
	receipts: { string }, -- compras já entregues, para nunca entregar duas vezes
	statues: any, -- StatueRules.Inventory: estátuas (inventário "Id:Raridade:Grau" -> quantidade)
	pendingStatues: { any }, -- estátuas de compras pagas sem StatueRules ligado; entregar depois
	music: number, -- volumes de 0 a 10
	sfx: number,
}

export type Rare = { cell: number, kind: string }

export type Clear = { bonus: number, phase: number, time: number, medal: string?, medalBonus: number, assisted: boolean, statue: any? }

-- tempo de quem já tinha a piscina pela metade antes das medalhas: não concorre
local UNTIMED = 1e6

function GameRules.new(config: any, poolRules: any, petRules: any, metaRules: any, statueRules: any?)
	local R = {}
	local Pets = petRules.new(config)
	local Meta = metaRules.new(config)
	local Statues = if statueRules then statueRules.new(config) else nil
	R.Pets = Pets
	R.Meta = Meta
	R.Statues = Statues

	function R.phaseItems(phase: number): number
		local sizes = config.Pool.Sizes
		if phase <= #sizes then
			return sizes[phase]
		end
		-- depois da lista: 2x, 5x, 10x do último, e assim por diante
		local beyond = phase - #sizes
		local step = ({ 2, 5, 10 })[(beyond - 1) % 3 + 1]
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
	-- 1 item na mochila e na venda.
	function R.renderUnit(phase: number, rebirths: number?): number
		local total = R.phaseItems(phase)
		local _, _, active = poolShape(phase, rebirths or 0)
		local maxLayers = math.max(1, math.floor(PoolShapes.depthForPhase(phase) / config.Pool.LayerHeight))
		local tallest = math.ceil(total / active) -- coluna mais alta, em itens
		return math.max(1, math.ceil(tallest / maxLayers))
	end

	-- Profundidade VISUAL do poço de uma fase: a altura da pilha desenhada, limitada pelo teto do
	-- tier (30 nas fases 1-3, 55 nas 4-6, 80 nas 7+). O fundo fica a esta profundidade; o nível
	-- onde o jogador anda desce proporcionalmente a remaining/total. Não é a economia: o total de
	-- itens da fase não muda com a profundidade.
	function R.phaseDepth(phase: number, rebirths: number?): number
		local total = R.phaseItems(phase)
		local _, _, active = poolShape(phase, rebirths or 0)
		local tallest = math.ceil(total / active)
		local layers = math.ceil(tallest / R.renderUnit(phase, rebirths))
		return layers * config.Pool.LayerHeight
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
	end

	-- Quantos pedestais o jogador pode usar: 6 iniciais, +1 com o passe Colecionador, máx. 8.
	function R.statueSlots(state: State): number
		return math.min(config.Statues.MaxSlots,
			config.Statues.BaseSlots + (if state.passes.Collector then config.Statues.PassSlots else 0))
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

	local function newPool(phase: number, rebirths: number): any
		local shape, gridSize = poolShape(phase, rebirths)
		return poolRules.new(gridSize, config.Pool.CellSize, R.phaseItems(phase), shape, phase, rebirths)
	end

	function R.newState(): State
		local state: State = {
			coins = 0,
			carried = 0,
			carriedValue = 0,
			phase = 1,
			rebirths = 0,
			totalCollected = 0,
			upgrades = {},
			pool = newPool(1, 0),
			tutorial = 1,
			phaseTime = 0,
			bestTime = 0,
			gems = 0,
			pets = {},
			equipped = {},
			boosts = {},
			owned = {},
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

	-- Abre um ovo. `roll` em [0, 1) vem do servidor. Retorna a chave do pet, ou nil sem gemas.
	function R.hatch(state: State, eggId: string, roll: number): string?
		local egg = Pets.egg(eggId)
		if not egg or state.gems < egg.Gems then
			return nil
		end
		state.gems -= egg.Gems
		local key = Pets.key(Pets.roll(egg, roll), 0)
		Pets.add(state.pets, key)
		Pets.equip(state.pets, state.equipped, key, R.petSlots(state)) -- vaga livre: já entra
		Meta.progress(state, "Egg", 1)
		return key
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

	-- Os pets coletam sozinhos para a mochila, de um ponto sorteado da piscina.
	function R.helperCollect(state: State, dt: number, random: () -> number): (number, { number })
		local helper = R.petBonus(state).helper
		if helper <= 0 or state.pool.remaining <= 0 then
			return 0, {}
		end
		state.petCarry += R.rate(state) * helper * dt
		local ready = math.floor(state.petCarry + 1e-6)
		state.petCarry -= ready
		local amount = math.min(ready, R.freeSpace(state))
		-- o ponto sorteado é uma célula ativa do formato atual
		local cell = state.pool.active[math.floor(random() * #state.pool.active) + 1]
		local x, z = poolRules.cellCenter(state.pool, cell)
		local taken, changed = poolRules.collect(state.pool, x, z, 0, amount, true)
		state.carried += taken
		state.carriedValue += taken * R.itemValue(state.phase, state.rebirths)
		state.totalCollected += taken
		gathered(state, taken)
		return taken, changed
	end

	function R.freeSpace(state: State): number
		return math.max(0, math.floor(R.stat(state, "Backpack")) - state.carried)
	end

	-- Um passo de coleta com o jogador em (x, z) da própria piscina.
	function R.collect(state: State, x: number, z: number, dt: number): (number, { number })
		if not poolRules.contains(state.pool, x, z) then
			return 0, {}
		end
		state.collectCarry += R.rate(state) * dt
		local ready = math.floor(state.collectCarry + 1e-6)
		state.collectCarry -= ready
		local amount = math.min(ready, R.freeSpace(state))
		local magnet = state.pool.remaining <= state.pool.total * config.Pool.MagnetFraction
		local taken, changed = poolRules.collect(state.pool, x, z, R.stat(state, "Range"), amount, magnet)
		state.carried += taken
		state.carriedValue += taken * R.itemValue(state.phase, state.rebirths)
		state.totalCollected += taken
		gathered(state, taken)
		return taken, changed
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
		local bonus = 1 + R.petBonus(state).value + R.statueBuffs(state).Sell + vip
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
	function R.tryAdvance(state: State, random: (() -> number)?): Clear?
		if state.pool.remaining > 0 then
			return nil
		end
		local bonus = math.floor(state.pool.total * R.itemValue(state.phase, state.rebirths)
			* config.Economy.ClearBonusFraction * (1 + R.statueBuffs(state).Clear))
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
		state.pool = newPool(state.phase, state.rebirths)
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
			music = state.music,
			sfx = state.sfx,
			phaseTime = state.phaseTime,
			bestTime = state.bestTime,
			gems = state.gems,
			pets = state.pets,
			equipped = table.clone(state.equipped),
			boosts = table.clone(state.boosts),
			owned = table.clone(state.owned),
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
			Pets.sanitize(state.pets, state.equipped, config.Pets.MaxEquipped + 2) -- o passe chega depois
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
		state.pool = poolRules.restore(PoolShapes.gridSizeForPhase(state.phase), config.Pool.CellSize,
			R.phaseItems(state.phase), data.cells, PoolShapes.shapeForPhase(state.phase, state.rebirths),
			state.phase, state.rebirths)
		local untouched = state.pool.remaining == state.pool.total
		state.phaseTime = num(data.phaseTime, if untouched then 0 else UNTIMED, 0)
		state.bestTime = num(data.bestTime, 0, 0)
		state.music = math.floor(math.min(10, num(data.music, state.music, 0)))
		state.sfx = math.floor(math.min(10, num(data.sfx, state.sfx, 0)))
		state.gems = math.floor(num(data.gems, 0, 0))
		R.restoreMeta(state, data)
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

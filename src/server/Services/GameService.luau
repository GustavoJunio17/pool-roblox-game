--!strict
-- Dono do estado de cada jogador. A cada tick: coleta (se estiver na própria piscina), venda
-- (se estiver na área de venda), troca de fase. A posição vem do personagem no servidor.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Game = require(ReplicatedStorage.Shared.Config.Game)
local Layout = require(ReplicatedStorage.Shared.Logic.Layout)
local Rules = require(ReplicatedStorage.Shared.Logic.Rules)
local GameRules = require(ReplicatedStorage.Shared.Logic.GameRules)
local PoolRules = require(ReplicatedStorage.Shared.Logic.PoolRules)
local PoolShapes = require(ReplicatedStorage.Shared.Logic.PoolShapes)
local TradeRules = require(ReplicatedStorage.Shared.Logic.TradeRules)
local Tutorial = require(ReplicatedStorage.Shared.Logic.Tutorial)
local Logger = require(ReplicatedStorage.Shared.Util.Logger)
local Net = require(ReplicatedStorage.Shared.Net)
local NumberFormat = require(ReplicatedStorage.Shared.Util.NumberFormat)
local Validate = require(ReplicatedStorage.Shared.Util.Validate)
local PlotService = require(script.Parent.PlotService)
local CompetitionService = require(script.Parent.CompetitionService)
local StatueService = require(script.Parent.StatueService)
local TrailModel = require(script.Parent.Parent.Lib.TrailModel)
local TestMode = require(script.Parent.Parent.Lib.TestMode)
local Backpack = require(script.Parent.Parent.Lib.BackpackModel)

local GameService = {}

local log = Logger.new("GameService")

-- Passe da Temporada (v0.19.0): carregado no Init, não no topo — o
-- SeasonPassService requer o GameService, e o ciclo no topo travaria a carga.
-- O IndexRules vive no Rules (Rules.Index), uma instância só para o servidor.
local SeasonPassService: any = nil
local Index = Rules.Index
-- Troca (v0.19.0): grantSamples é método da instância, não do módulo (D-062).
local Trade = TradeRules.new(Game)

local states: { [Player]: GameRules.State } = {}
local rareTimers: { [Player]: number } = {}
local mutationTimers: { [Player]: number } = {} -- respawn de mutação (v0.18.0)
local giftCooldowns: { [Player]: number } = {} -- presente: 10 s por remetente
local jackpotCooldowns: { [Player]: number } = {} -- anúncio de jackpot: 30 s por jogador
local passes: { [Player]: { [string]: boolean } } = {} -- pode chegar antes do perfil
local saving: { [Player]: boolean } = {} -- perfil ligado ao banco de dados
local milestones: { [Player]: { missions: number, levels: number, team: string } } = {}
local rng = Random.new()

local function random(): number
	return rng:NextNumber()
end

local upgradeIds: { string } = {}
for _, def in Game.Upgrades do
	table.insert(upgradeIds, def.Id)
end

-- Quem o jogador está visitando (v0.18.0): dono, fase e rebirths do lote visitado,
-- para o HUD mostrar "Visitando a piscina de X". Nil se não está visitando.
local function visitingInfo(player: Player, state: GameRules.State): any?
	local index = state.visiting
	if not index then
		return nil
	end
	for _, entry in PlotService.PlotStates() do
		if entry.index == index then
			local owner = Players:GetPlayerByUserId(entry.userId)
			local ownerState = owner and states[owner]
			return {
				plot = index,
				owner = if owner then owner.DisplayName else "Jogador",
				phase = if ownerState then ownerState.phase else 1,
				rebirths = if ownerState then ownerState.rebirths else 0,
			}
		end
	end
	return nil
end

local function sendState(player: Player, state: GameRules.State)
	TestMode.topUp(state)
	Net.FireClient("State", player, {
		test = TestMode.Enabled,
		saving = saving[player] == true,
		coins = state.coins,
		carried = state.carried,
		phase = state.phase,
		rebirths = state.rebirths,
		friends = state.friends,
		visiting = visitingInfo(player, state),
		upgrades = state.upgrades,
		remaining = state.pool.remaining,
		total = state.pool.total,
		tutorial = state.tutorial,
		phaseTime = state.phaseTime,
		gems = state.gems,
		pets = state.pets,
		equipped = state.equipped,
		slots = Rules.petSlots(state),
		index = state.index,
		boosts = state.boosts,
		owned = state.owned,
		skin = state.skin,
		trail = state.trail,
		decorations = state.decorations,
		charm = Rules.charmPercent(state),
		statues = state.statues,
		pedestals = state.pedestals,
		statueSlots = Rules.statueSlots(state),
		dailyReady = (Rules.Meta.daily(state, os.time())),
		dailyDay = select(2, Rules.Meta.daily(state, os.time())),
		missions = state.missions,
		stats = {
			Collector = Rules.stat(state, "Collector"),
			Backpack = math.floor(Rules.stat(state, "Backpack")),
			Range = Rules.stat(state, "Range"),
			Speed = Rules.stat(state, "Speed"),
		},
		rares = state.rares,
		passes = state.passes,
		music = state.music,
		sfx = state.sfx,
	})
end

local function sendPool(player: Player, state: GameRules.State)
	local index = PlotService.IndexOf(player)
	if index then
		-- a profundidade é a do TAMANHO da piscina, não a da fase: a piscina de treino
		-- (200 itens) é rasa, a fase 1 normal é funda (v0.18.0)
		PlotService.SetPool(index, state.pool.shape, state.pool.cells, Rules.poolDepthFor(state.pool.total, state.phase, state.rebirths))
		-- Enfeites do lote (v0.21.0): o tema pode ter mudado com a fase, então as
		-- bolinhas decorativas da mini-piscina e do spa são refeitas junto.
		PlotService.SetDecor(index, state.decorations, Rules.theme(state.phase).Colors)
	end
	Net.FireClient("PoolFull", player, {
		plot = index,
		phase = state.phase,
		rebirths = state.rebirths,
		shape = state.pool.shape,
		gridSize = state.pool.cells,
		total = state.pool.total,
		depth = Rules.poolDepthFor(state.pool.total, state.phase, state.rebirths),
		counts = state.pool.counts,
		mutations = state.pool.mutations,
	})
end

local function leaderstat(folder: Instance, className: string, name: string): any
	local existing = folder:FindFirstChild(name)
	if existing then
		return existing
	end
	local value = Instance.new(className) :: Instance
	value.Name = name
	value.Parent = folder
	return value
end

local function statsFolder(player: Player): Instance
	local existing = player:FindFirstChild("leaderstats")
	if existing then
		return existing
	end
	local folder = Instance.new("Folder")
	folder.Name = "leaderstats"
	folder.Parent = player
	return folder
end

-- Placar nativo do Roblox (canto da tela): é a competição visível entre os jogadores.
local function updateLeaderstats(player: Player, state: GameRules.State)
	local folder = statsFolder(player)
	leaderstat(folder, "IntValue", "Rebirths").Value = state.rebirths
	leaderstat(folder, "IntValue", "Fase").Value = state.phase
	leaderstat(folder, "StringValue", "Coletado").Value = NumberFormat.compact(state.totalCollected)
end

local function applySpeed(player: Player)
	local state = states[player]
	local character = player.Character
	if not state or not character then
		return
	end
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if humanoid then
		humanoid.WalkSpeed = Rules.stat(state, "Speed")
	end
end

local function updateBag(player: Player, state: GameRules.State)
	if player.Character then
		local rgb = Rules.theme(state.phase).Colors[1]
		Backpack.update(player.Character, state.carried / math.floor(Rules.stat(state, "Backpack")),
			Color3.fromRGB(rgb[1], rgb[2], rgb[3]))
	end
end

-- Avisa quando uma missão fica pronta ou um pet em uso sobe de nível.
local function announce(player: Player, state: GameRules.State)
	local missions = 0
	for _, mission in state.missions do
		if mission.progress >= mission.goal then
			missions += 1
		end
	end
	local levels = 0
	for _, key in state.equipped do
		local entry = state.pets[key]
		if entry then
			levels += (Rules.Pets.level(entry.xp))
		end
	end
	local team = table.concat(state.equipped, ",")
	local before = milestones[player]
	milestones[player] = { missions = missions, levels = levels, team = team }
	if not before then
		return
	end
	if missions > before.missions then
		Net.FireClient("Notice", player, "MissionDone")
	end
	if team == before.team and levels > before.levels then
		Net.FireClient("Notice", player, "PetLevel")
	end
end

-- Os clientes desenham pets e sugador de todos a partir destes atributos.
local function updateLook(player: Player, state: GameRules.State)
	player:SetAttribute("Pets", table.concat(state.equipped, ","))
	player:SetAttribute("VacuumLevel", state.upgrades.Collector or 0)
	player:SetAttribute("VacuumSkin", state.skin)
	if player.Character then
		TrailModel.apply(player.Character, state.trail)
	end
end

local function refresh(player: Player, state: GameRules.State)
	Rules.fillRares(state, random)
	updateLook(player, state)
	updateBag(player, state)
	sendState(player, state)
	updateLeaderstats(player, state)
	local index = PlotService.IndexOf(player)
	if index then
		StatueService.Update(index, player, state)
	end
	-- Aplica o WalkSpeed de novo: o buff de Velocidade de estátua no pedestal muda
	-- em qualquer ação de estado (colocar/tirar/fundir), não só em BuyUpgrade e
	-- Rebirth, e o refresh é o ponto único por onde todas as ações passam.
	applySpeed(player)
	announce(player, state)
end

-- Bônus de amigos (v0.18.0): conta, para cada jogador, quantos amigos estão no
-- servidor agora. IsFriendsWith pode falhar (rede); falha = não conta. Roda fora do
-- tick (entrada/saída de jogador), e só atualiza quem mudou.
local function refreshFriends()
	for player, state in states do
		local count = 0
		for other in states do
			if other ~= player then
				local ok, friends = pcall(function()
					return player:IsFriendsWithAsync(other.UserId)
				end)
				if ok and friends then
					count += 1
				end
			end
		end
		if count ~= state.friends then
			state.friends = count
			refresh(player, state)
		end
	end
end

function GameService.Get(player: Player): GameRules.State?
	return states[player]
end

-- Refresh público (v0.19.0): o SeasonPassService chama depois de entregar uma
-- recompensa, para as gemas/pets do HUD atualizarem na hora.
function GameService.Refresh(player: Player)
	local state = states[player]
	if state then
		refresh(player, state)
	end
end

function GameService.All(): { [Player]: GameRules.State }
	return states
end

local function passesOf(player: Player): { [string]: boolean }
	local existing = passes[player]
	if existing then
		return existing
	end
	local created = {}
	passes[player] = created
	return created
end

-- Chamado pelo MonetizationService, que já confirmou a posse com o Roblox.
function GameService.GrantPass(player: Player, id: string)
	if not player.Parent then
		return
	end
	passesOf(player)[id] = true
	local state = states[player]
	if state then
		refresh(player, state)
	end
end

-- Entrega de produto pago (chamado pelo ProcessReceipt). Falso se o jogador ainda não carregou.
function GameService.GrantProduct(player: Player, id: string, receipt: string): boolean
	local state = states[player]
	if not state then
		return false
	end
	if Rules.grantProduct(state, id, receipt) then
		refresh(player, state)
		Net.FireClient("Notice", player, "ProductBought", Rules.product(id).Name)
	end
	return true
end

function GameService.Attach(player: Player, state: GameRules.State, saves: boolean?)
	saving[player] = saves == true
	states[player] = state
	state.passes = passesOf(player)
	-- Índice de coleção (v0.19.0): o tema da fase atual já foi visto.
	if Index and state.index then
		Index.markTheme(state.index, Rules.theme(state.phase).Name)
	end
	player.CharacterAdded:Connect(function(character: Model)
		character:WaitForChild("Humanoid")
		task.wait() -- deixa os scripts padrão do personagem rodarem antes
		applySpeed(player)
		local current = states[player]
		if current then
			updateBag(player, current)
			updateLook(player, current)
		end
	end)
	applySpeed(player)
	sendPool(player, state)
	refresh(player, state)
	task.spawn(refreshFriends)
end

function GameService.Detach(player: Player)
	states[player] = nil
	rareTimers[player] = nil
	mutationTimers[player] = nil
	giftCooldowns[player] = nil
	jackpotCooldowns[player] = nil
	passes[player] = nil
	milestones[player] = nil
	saving[player] = nil
	task.spawn(refreshFriends)
end

local function step(player: Player, state: GameRules.State, dt: number)
	state.phaseTime += dt
	local boostEnded = Rules.Meta.tickBoosts(state, dt)
	local index = PlotService.IndexOf(player)
	local character = player.Character
	if not index or not character then
		return
	end
	local root = character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if not root or not humanoid or humanoid.Health <= 0 then
		return
	end

	local position = root.Position
	local plot = Layout.plot(Game, index)
	local changedState = boostEnded

	rareTimers[player] = (rareTimers[player] or 0) + dt * Rules.luck(state)
	if rareTimers[player] >= Game.Rares.RespawnSeconds then
		rareTimers[player] = 0
		changedState = Rules.spawnRare(state, random) or changedState
	end

	-- Mutação nova de tempos em tempos (v0.18.0): mais rápido durante evento. O
	-- cliente recebe o mapa novo e pinta a célula.
	mutationTimers[player] = (mutationTimers[player] or 0) + dt
	local mutationInterval = if CompetitionService.IsEventRunning()
		then Game.Mutations.EventRespawnSeconds
		else Game.Mutations.RespawnSeconds
	if mutationTimers[player] >= mutationInterval then
		mutationTimers[player] = 0
		if Rules.spawnMutation(state, random) then
			changedState = true
			Net.FireClient("PoolMutations", player, state.pool.mutations)
		end
	end

	local function sendDelta(changed: { number }, fromPets: boolean)
		local delta: { number } = {} -- pares (índice, contagem)
		for _, cell in changed do
			table.insert(delta, cell)
			table.insert(delta, state.pool.counts[cell])
		end
		Net.FireClient("PoolDelta", player, delta, fromPets)
	end

	local helped, helpedCells = Rules.helperCollect(state, dt, random)
	if helped > 0 then
		changedState = true
		sendDelta(helpedCells, true)
	end

	-- Coletor Automático (rebirth 3, v0.18.0): coleta sozinho, mesmo longe da piscina
	local autoTaken, autoCells = Rules.autoCollect(state, dt, random)
	if autoTaken > 0 then
		changedState = true
		sendDelta(autoCells, true)
	end

	local sucking = false
	-- Dentro da própria piscina (ou perto dela): o sugador só aparece aí (D-062).
	-- Fora dela, o jogador anda com as mãos livres e o som de sucção fica mudo.
	local inPool = false
	if position.Y < 20 then
		local lx, lz = position.X - plot.x, position.Z - plot.z
		local half = state.pool.cells * Game.Pool.CellSize / 2 + 8 -- 8 studs de margem
		inPool = math.abs(lx) <= half and math.abs(lz) <= half
	end
	-- Proximidade das bolinhas (0..1): liga o som do aspirador quando o jogador CHEGA
	-- PERTO, antes de sugar a primeira. 1 em cima das bolinhas, 0 na borda do alcance de
	-- coleta + 6 studs de margem. Só dentro da própria piscina (Y < 20 e dentro da grade);
	-- fora dela, 0. Com a mochila cheia é 0 mesmo em cima das bolinhas (ver
	-- PoolRules.vacuumNear): a coleta já parava, mas o som continuava — agora o cliente
	-- recebe 0 e faz o mesmo fade-out de quando o jogador sai da piscina. O atributo
	-- "VacuumNear" vai junto com o "Sucking" abaixo.
	local vacuumNear = 0
	if position.Y < 20 then
		local lx, lz = position.X - plot.x, position.Z - plot.z
		local half = state.pool.cells * Game.Pool.CellSize / 2
		if math.abs(lx) <= half and math.abs(lz) <= half then
			vacuumNear = PoolRules.vacuumNear(state.pool, lx, lz, Rules.stat(state, "Range") + 6, Rules.freeSpace(state))
		end
		local boost = CompetitionService.CollectMultiplier()
		local taken, changed, top, mutated = Rules.collect(state, position.X - plot.x, position.Z - plot.z, dt * boost)
		sucking = taken > 0
		if taken > 0 then
			CompetitionService.AddCollected(player, taken, Rules.rate(state))
			-- Passe da Temporada (v0.19.0): XP por item coletado.
			if SeasonPassService then
				SeasonPassService.AddCollected(player, taken)
			end
			-- Amostras de troca (v0.19.0): só a coleta manual dá amostra — pet
			-- ajudante e Coletor Automático não.
			if mutated then
				Trade.grantSamples(state.samples, mutated, random)
			end
			-- Índice de coleção (v0.19.0): coletar da célula mutada descobre a variante.
			if top and Index and state.index then
				Index.markVariant(state.index, top.variant)
			end
			changedState = true
			state.tutorial = Tutorial.advance(state.tutorial, "collected")
			if Rules.freeSpace(state) == 0 then
				state.tutorial = Tutorial.advance(state.tutorial, "full")
			end
			sendDelta(changed, false)
			-- Jackpot (v0.18.0): uma coleta com bastante valor mutado anuncia para o
			-- servidor inteiro. O teto escala com o valor do item da fase, e há um
			-- cooldown de 30 s por jogador para não virar spam.
			if top and top.value >= Game.Mutations.JackpotValue * Rules.itemValue(state.phase, state.rebirths) then
				local now = os.clock()
				if not jackpotCooldowns[player] or now - jackpotCooldowns[player] >= 30 then
					jackpotCooldowns[player] = now
					Net.FireAll("Notice", "Jackpot", {
						userId = player.UserId,
						name = player.DisplayName,
						variant = top.variant,
						value = top.value,
					})
				end
			end
		end

		for _, got in Rules.grabRares(state, position.X - plot.x, position.Z - plot.z) do
			changedState = true
			Net.FireClient("Notice", player, "Rare", got)
		end

		if Layout.onSellPad(Game, index, position.X, position.Z) then
			local gained = Rules.sell(state)
			if gained > 0 then
				local extra = math.floor(gained * (CompetitionService.SellMultiplier() - 1))
				state.coins += extra
				gained += extra
				changedState = true
				state.tutorial = Tutorial.advance(state.tutorial, "sold")
				Net.FireClient("Notice", player, "Sold", gained)
				-- Ovo grátis da primeira venda (v0.18.0): garantido, sem gemas, uma vez só.
				-- O segundo sorteio é o do Brilhante (v0.19.0): ~1% ao chocar.
				local starter = Rules.grantStarterPet(state, random(), random())
				if starter then
					if Index and state.index then
						local id, tier, shiny = Rules.Pets.parse(starter)
						Index.markPet(state.index, id, tier, shiny)
					end
					Net.FireClient("Notice", player, "StarterPet", starter)
				end
			end
		end
	end

	player:SetAttribute("Sucking", sucking) -- os clientes ligam o redemoinho do sugador
	player:SetAttribute("VacuumNear", vacuumNear) -- 0..1: o som do aspirador liga por perto
	player:SetAttribute("InPool", inPool) -- o sugador só aparece dentro/perto da própria piscina

	-- o que ficou alto demais escorre para o buraco, no jeito de cada tema
	local flow = Rules.theme(state.phase).Flow
	local moves = PoolRules.settle(state.pool, flow.Step, flow.Moves)
	if #moves > 0 then
		Net.FireClient("PoolFlow", player, moves)
	end

	local clear = Rules.tryAdvance(state, random)
	if clear then
		changedState = true
		-- tira o jogador do fundo antes de a piscina encher de novo
		state.visiting = nil
		PlotService.TeleportHome(player)
		sendPool(player, state)
		Net.FireClient("Notice", player, "Cleared", clear.bonus + clear.medalBonus)
		if clear.tutorial then
			-- a piscina de treino virou a fase 1 normal: sem medalha, recorde, estátua
			-- ou competição — só o aviso de que agora é a piscina de verdade
			Net.FireClient("Notice", player, "TutorialDone", clear.bonus)
		else
			-- Passe da Temporada (v0.19.0): XP ao limpar uma fase (a treino não conta).
			if SeasonPassService then
				SeasonPassService.OnClear(player, clear.tutorial)
			end
			-- Índice de coleção (v0.19.0): limpar descobre o formato e dá o selo do
			-- tema; entrar na fase nova marca o tema como visto.
			if Index and state.index then
				Index.markFormat(state.index, PoolShapes.shapeForPhase(clear.phase, state.rebirths))
				Index.markTheme(state.index, Rules.theme(clear.phase).Name, true)
				Index.markTheme(state.index, Rules.theme(state.phase).Name)
			end
			if clear.statue then
				-- o Hud mostra o aviso, o AudioController toca "StatueDrop" e o
				-- EffectsController faz o burst com a cor da raridade
				Net.FireClient("Notice", player, "StatueDrop", clear.statue)
			end
			CompetitionService.ReportClear(player, clear)
		end
	end

	if changedState then
		refresh(player, state)
	end
end

local function summary(): { any }
	local list = {}
	for player, state in states do
		local index = PlotService.IndexOf(player)
		if index then
			local fraction = state.pool.remaining / state.pool.total
			table.insert(list, { plot = index, userId = player.UserId, phase = state.phase, rebirths = state.rebirths, fraction = fraction })
			local cleared = math.floor((1 - fraction) * 100)
			PlotService.SetSign(index, string.format("%s\nFase %d · %d%% limpa%s", player.DisplayName, state.phase, cleared,
				if state.rebirths > 0 then " · R" .. state.rebirths else ""))
		end
	end
	return list
end

-- Prêmio da corrida: vale o que o próprio jogador coletaria numa corrida perfeita, vezes a fração.
local function payRace(player: Player, place: number, fraction: number)
	local state = states[player]
	if not state then
		return
	end
	local perfect = Rules.rate(state) * Game.Competition.DurationSeconds
	local prize = math.floor(perfect * Rules.itemValue(state.phase, state.rebirths) * fraction)
	state.coins += prize
	refresh(player, state)
	Net.FireClient("Notice", player, "RacePrize", { place = place, coins = prize })
end

function GameService.Init()
	CompetitionService.SetRacePayer(payRace)
	-- Passe da Temporada (v0.19.0): carregado aqui (ver o comentário no topo) —
	-- o SeasonPassService requer o GameService, então o require no topo travaria.
	SeasonPassService = require(script.Parent.SeasonPassService) :: any -- ciclo: ver D-063
	-- Quando um evento começa (v0.18.0), ele aplica mutações Festiva nas piscinas de
	-- todo mundo — é o "clima" que deixa as bolinhas mais valiosas por um tempo.
	CompetitionService.SetEventStartListener(function(_definition: any)
		for player, state in states do
			local applied = Rules.applyEventMutations(state, random)
			if #applied > 0 then
				Net.FireClient("PoolMutations", player, state.pool.mutations)
			end
		end
	end)
	Net.OnServerEvent("RequestState", function(player: Player)
		local state = states[player]
		if state then
			sendPool(player, state)
			refresh(player, state)
		end
	end)

	Net.OnServerEvent("BuyUpgrade", function(player: Player, rawId: any)
		local state = states[player]
		local id = Validate.oneOf(rawId, upgradeIds)
		if not state or not id then
			return
		end
		local ok, reason = Rules.buyUpgrade(state, id)
		if ok then
			applySpeed(player)
			state.tutorial = Tutorial.advance(state.tutorial, "bought")
			refresh(player, state)
			Net.FireClient("Notice", player, "Bought")
		else
			Net.FireClient("Notice", player, reason)
		end
	end)

	Net.OnServerEvent("Rebirth", function(player: Player)
		local state = states[player]
		if state and Rules.rebirth(state) then
			applySpeed(player)
			state.visiting = nil
			PlotService.TeleportHome(player)
			sendPool(player, state)
			refresh(player, state)
			-- Passe da Temporada (v0.19.0): o rebirth zera o progresso de coleta por piscina.
			if SeasonPassService then
				SeasonPassService.OnPoolReset(player)
			end
			Net.FireClient("Notice", player, "Rebirth", { count = state.rebirths, unlocks = Rules.rebirthUnlocks(state) })
		end
	end)

	Net.OnServerEvent("GoHome", function(player: Player)
		local index = PlotService.IndexOf(player)
		local character = player.Character
		if states[player] and index and character then
			local position = character:GetPivot().Position
			if Layout.isAway(Game, index, position.X, position.Z) then
				states[player].visiting = nil
				PlotService.TeleportHome(player)
			end
		end
	end)

	-- Escolha de lote (menu da praça): reivindica o lote e manda o jogador para lá.
	-- O claim é atômico no servidor (ver Plots.claim): se outro jogador pegou o lote
	-- antes, este recebe "taken" e volta à escolha, sem travar e sem duplicar lote.
	-- Depois do claim, o lote é gravado na hora para o save já guardar o lote novo.
	Net.OnServerEvent("ClaimPlot", function(player: Player, rawIndex: any)
		local state = states[player]
		local index = Validate.integer(rawIndex, 1, Game.Server.Plots)
		if not state or not index then
			return
		end
		if PlotService.IndexOf(player) then
			Net.FireClient("PlotClaimed", player, { ok = false, reason = "owned" })
			return
		end
		if PlotService.TryClaim(player, index) then
			sendPool(player, state)
			refresh(player, state)
			-- require tardio: DataService requer GameService; no topo seria ciclo
			local DataService = require(script.Parent.DataService) :: any -- ciclo: ver D-063
			DataService.SaveNow(player)
			Net.FireClient("PlotClaimed", player, { ok = true, plot = index })
		else
			Net.FireClient("PlotClaimed", player, { ok = false, reason = "taken" })
		end
	end)

	-- Volta à praça central, sem perder o lote (o nascimento continua sendo o lote).
	Net.OnServerEvent("GoPlaza", function(player: Player)
		if states[player] and player.Character then
			PlotService.TeleportPlaza(player)
		end
	end)

	-- Presente de pet (v0.18.0): transfere uma cópia do remetente para outro jogador
	-- no servidor, com o XP. Não é troca nem venda: o pet sai de um inventário e entra
	-- no outro. Cooldown de 10 s por remetente (anti-spam).
	Net.OnServerEvent("GiftPet", function(player: Player, rawTarget: any, rawKey: any)
		local state = states[player]
		if not state or not Rules.Social then
			return
		end
		local now = os.clock()
		if giftCooldowns[player] and now - giftCooldowns[player] < 10 then
			return
		end
		local target = if type(rawTarget) == "number" then Players:GetPlayerByUserId(rawTarget) else nil
		local targetState = target and states[target]
		local key = if type(rawKey) == "string" and Rules.Pets.valid(rawKey) then rawKey else nil
		if not targetState or target == player or not key then
			return
		end
		if Rules.Social.giftPet(Rules.Pets, state.pets, state.equipped, targetState.pets, key) then
			giftCooldowns[player] = now
			-- Índice de coleção (v0.19.0): quem recebe descobre o pet.
			if Index and targetState.index then
				local id, tier, shiny = Rules.Pets.parse(key)
				Index.markPet(targetState.index, id, tier, shiny)
			end
			refresh(player, state)
			refresh(target, targetState)
			Net.FireClient("Notice", player, "GiftSent", key)
			Net.FireClient("Notice", target, "GiftReceived", key)
		end
	end)

	-- Visita à piscina de outro jogador (v0.18.0): teleporta para o lote dele, sem
	-- perder o próprio. A visita não para a própria piscina: os pets continuam
	-- coletando, e "Voltar à minha piscina" traz de volta. Sem roubo: visitar é só
	-- ver o jardim e a piscina do outro (o roubo fica para um evento opt-in depois).
	Net.OnServerEvent("VisitPlot", function(player: Player, rawIndex: any)
		local state = states[player]
		local index = Validate.integer(rawIndex, 1, Game.Server.Plots)
		if not state or not index then
			return
		end
		local myIndex = PlotService.IndexOf(player)
		if not myIndex or myIndex == index then
			return
		end
		local owner: Player? = nil
		for _, entry in PlotService.PlotStates() do
			if entry.index == index then
				owner = Players:GetPlayerByUserId(entry.userId)
			end
		end
		if not owner then
			return
		end
		state.visiting = index
		PlotService.TeleportVisit(player, index)
		refresh(player, state)
	end)

	-- sai do fundo do próprio poço para a entrada da piscina
	Net.OnServerEvent("GoUp", function(player: Player)
		local index = PlotService.IndexOf(player)
		local character = player.Character
		if states[player] and index and character then
			local position = character:GetPivot().Position
			local plot = Layout.plot(Game, index)
			local half = Game.Pool.Cells * Game.Pool.CellSize / 2
			if position.Y < -3 and math.abs(position.X - plot.x) <= half and math.abs(position.Z - plot.z) <= half then
				character:PivotTo(CFrame.new(plot.x, 5, plot.z + plot.front * (half + 3)))
			end
		end
	end)

	-- Ação do menu: roda, e se mudou algo manda o estado novo e o aviso.
	local function action(name: string, run: (Player, GameRules.State, any, any) -> (string?, any))
		Net.OnServerEvent(name, function(player: Player, first: any, second: any)
			local state = states[player]
			if not state then
				return
			end
			local notice, detail = run(player, state, first, second)
			if notice then
				refresh(player, state)
				Net.FireClient("Notice", player, notice, detail)
			end
		end)
	end

	local function petKey(value: any): string?
		return if type(value) == "string" and Rules.Pets.valid(value) then value else nil
	end

	action("HatchEgg", function(_player, state, eggId: any)
		local egg = if type(eggId) == "string" then Rules.Pets.egg(eggId) else nil
		if not egg then
			return nil
		end
		-- O segundo sorteio é o do Brilhante (v0.19.0): ~1% ao chocar.
		local key = Rules.hatch(state, egg.Id, random(), random())
		if not key then
			return "NoGems"
		end
		if Index and state.index then
			local id, tier, shiny = Rules.Pets.parse(key)
			Index.markPet(state.index, id, tier, shiny)
		end
		local id = Rules.Pets.parse(key)
		return "Hatched", { id = id, rarity = Rules.Pets.definition(id).Rarity }
	end)

	action("EquipPet", function(_player, state, rawKey: any, wear: any)
		local key = petKey(rawKey)
		if not key then
			return nil
		end
		local ok = if wear == true
			then Rules.Pets.equip(state.pets, state.equipped, key, Rules.petSlots(state))
			else Rules.Pets.unequip(state.equipped, key)
		return if ok then "Team" else nil
	end)

	action("EquipBest", function(_player, state)
		Rules.Pets.equipBest(state.pets, state.equipped, Rules.petSlots(state))
		return "Team"
	end)

	action("FusePet", function(_player, state, rawKey: any)
		local key = petKey(rawKey)
		local result = if key then Rules.Pets.fuse(state.pets, state.equipped, key, Rules.petSlots(state)) else nil
		if not result then
			return nil
		end
		-- Índice de coleção (v0.19.0): a fusão descobre o grau novo.
		if Index and state.index then
			local id, tier, shiny = Rules.Pets.parse(result)
			Index.markPet(state.index, id, tier, shiny)
		end
		local id, tier = Rules.Pets.parse(result)
		return "Fused", { id = id, tier = tier }
	end)

	action("BuyBoost", function(_player, state, id: any)
		local def = if type(id) == "string" then Rules.Meta.boostDef(id) else nil
		if not def then
			return nil
		end
		if not Rules.Meta.buyBoost(state, def.Id) then
			return "NoGems"
		end
		return "Boost", def.Name
	end)

	action("UseCosmetic", function(_player, state, id: any)
		if type(id) ~= "string" then
			return nil
		end
		local ok, reason = Rules.Meta.useCosmetic(state, id)
		return if ok then "Cosmetic" else reason
	end)

	-- Enfeite do lote (v0.21.0): compra com moedas, soma Charme e aparece no lote
	-- na hora. O aviso leva o nome do item ("Enfeite comprado: Fogueira!").
	action("BuyDecoration", function(player, state, id: any)
		if type(id) ~= "string" then
			return nil
		end
		local def = Rules.Meta.decorDef(id)
		if not def then
			return "Unknown"
		end
		local ok, reason = Rules.Meta.buyDecoration(state, id)
		if not ok then
			return reason
		end
		local index = PlotService.IndexOf(player)
		if index then
			PlotService.SetDecor(index, state.decorations, Rules.theme(state.phase).Colors)
		end
		return "Decorated", def.Name
	end)

	local function statueKey(value: any): string?
		return if type(value) == "string" and Rules.Statues.valid(value) then value else nil
	end

	action("PlaceStatue", function(_player, state, rawKey: any, rawSlot: any)
		local key = statueKey(rawKey)
		local slot = Validate.integer(rawSlot, 1, Rules.statueSlots(state))
		if not key or not slot then
			return nil
		end
		if Rules.placeStatue(state, key, slot) then
			return "StatuePlaced", key
		end
		return nil
	end)

	action("TakeStatue", function(_player, state, rawSlot: any)
		local slot = Validate.integer(rawSlot, 1, Rules.statueSlots(state))
		if not slot then
			return nil
		end
		local key = state.pedestals[slot]
		if Rules.takeStatue(state, slot) then
			return "StatueTaken", key
		end
		return nil
	end)

	action("FuseStatue", function(_player, state, rawKey: any)
		local key = statueKey(rawKey)
		local result = if key then Rules.fuseStatue(state, key) else nil
		if not result then
			return nil
		end
		local id, rarity, grade = Rules.Statues.parse(result)
		return "StatueFused", { id = id, rarity = rarity, grade = grade }
	end)

	action("ClaimDaily", function(_player, state)
		local gems = Rules.Meta.claimDaily(state, os.time())
		return if gems > 0 then "Daily" else nil, gems
	end)

	action("ClaimMission", function(_player, state, raw: any)
		local index = Validate.integer(raw, 1, Game.Missions.Active)
		local gems = if index then Rules.Meta.claimMission(state, index) else 0
		-- Passe da Temporada (v0.19.0): XP ao cumprir uma missão.
		if gems > 0 and SeasonPassService then
			SeasonPassService.OnMission(_player)
		end
		return if gems > 0 then "Mission" else nil, gems
	end)

	Net.OnServerEvent("GoGarden", function(player: Player)
		local index = PlotService.IndexOf(player)
		local character = player.Character
		if states[player] and index and character then
			local x, z = Layout.gardenSpot(Game, index, 0, 6)
			character:PivotTo(CFrame.new(x, 5, z))
		end
	end)

	Net.OnServerEvent("SetSettings", function(player: Player, rawMusic: any, rawSfx: any)
		local state = states[player]
		local music = Validate.integer(rawMusic, 0, 10)
		local sfx = Validate.integer(rawSfx, 0, 10)
		if state and music and sfx then
			state.music, state.sfx = music, sfx
		end
	end)

	Net.OnServerEvent("SkipTutorial", function(player: Player)
		local state = states[player]
		if state then
			state.tutorial = Tutorial.DONE
			sendState(player, state)
		end
	end)
end

function GameService.Start()
	local sinceSummary = 0
	while true do
		local dt = math.min(task.wait(Game.Server.TickSeconds), 0.5)
		for player, state in states do
			-- Um erro num tick não pode matar o loop do jogo inteiro (v0.19.2):
			-- registra e continua. Sem isso, um único erro travava a coleta de
			-- todo o servidor para sempre.
			local ok, err = pcall(function()
				step(player, state, dt)
				return nil
			end)
			if not ok then
				log:error(string.format("tick falhou para %s: %s", player.DisplayName, tostring(err)))
			end
		end
		sinceSummary += dt
		if sinceSummary >= Game.Server.SummarySeconds then
			sinceSummary = 0
			Net.FireAll("Pools", summary())
		end
	end
end

return GameService

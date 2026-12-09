--!strict
-- Serviço de troca (v0.19.0): sessões de troca entre dois jogadores do mesmo servidor.
-- O cliente só envia intenções; o servidor valida tudo e executa pela TradeRules
-- (pura e testada). A troca nunca mexe em moedas, gemas, Robux, tempo de fase nem
-- medalha — só itens trocam de inventário.
--
-- Nomes dos remotes (strings locais: o coordenador adiciona todas em Remotes.luau):
--   cliente -> servidor: TradeInvite, TradeAccept, TradeDecline, TradeAdd,
--     TradeRemove, TradeConfirm, TradeCancel
--   servidor -> cliente: TradeInvited, TradeUpdate
-- Depois de uma troca concluída, cada cliente pede o estado novo com RequestState
-- (o handler já existe no GameService) — o serviço não precisa conhecer o `refresh`
-- interno do GameService.
--
-- Amostras: o inventário de amostras vive no estado do jogador (`state.samples`,
-- criado aqui quando o save ainda não tem). A concessão na coleta manual é feita
-- pelo GameService (ver DOCS.md) — este serviço só move as amostras que já existem.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Game = require(ReplicatedStorage.Shared.Config.Game)
local TradeRules = require(ReplicatedStorage.Shared.Logic.TradeRules)
local Net = require(ReplicatedStorage.Shared.Net)
local Validate = require(ReplicatedStorage.Shared.Util.Validate)
local GameService = require(script.Parent.GameService)

local TradeService = {}

-- Nomes dos RemoteEvents (a registrar em Remotes.luau na integração).
local REMOTE_INVITE = "TradeInvite"
local REMOTE_ACCEPT = "TradeAccept"
local REMOTE_DECLINE = "TradeDecline"
local REMOTE_ADD = "TradeAdd"
local REMOTE_REMOVE = "TradeRemove"
local REMOTE_CONFIRM = "TradeConfirm"
local REMOTE_CANCEL = "TradeCancel"
local REMOTE_INVITED = "TradeInvited"
local REMOTE_UPDATE = "TradeUpdate"

local Trade = TradeRules.new(Game)
local MAX_SESSION_ID = 1000000

local sessions: { [number]: any } = {}
local nextId = 0
local cooldowns: { [Player]: number } = {} -- última troca concluída, por jogador

local function ensureSamples(state: any): { [string]: number }
	if state.samples == nil then
		state.samples = Trade.newSamples()
	end
	return state.samples
end

local function bundleOf(state: any): any
	return {
		pets = state.pets,
		equipped = state.equipped,
		statues = state.statues,
		pedestals = state.pedestals,
		samples = ensureSamples(state),
	}
end

local function playerOf(userId: number): Player?
	return Players:GetPlayerByUserId(userId)
end

local function sessionOf(player: Player): any?
	for _, session in sessions do
		if session.status == "open" and (session.a == player.UserId or session.b == player.UserId) then
			return session
		end
	end
	return nil
end

-- Manda a visão atual da sessão para um lado ("a", "b") ou para os dois ("both").
local function sendUpdate(session: any, toWhom: string)
	local stateA = GameService.Get(playerOf(session.a) :: Player)
	local stateB = GameService.Get(playerOf(session.b) :: Player)
	if not stateA or not stateB then
		return
	end
	local snap = Trade.snapshot(session, bundleOf(stateA), bundleOf(stateB),
		(playerOf(session.a) :: Player).DisplayName, (playerOf(session.b) :: Player).DisplayName)
	if toWhom == "a" or toWhom == "both" then
		Net.FireClient(REMOTE_UPDATE, playerOf(session.a) :: Player, snap)
	end
	if toWhom == "b" or toWhom == "both" then
		Net.FireClient(REMOTE_UPDATE, playerOf(session.b) :: Player, snap)
	end
end

-- Avisa os dois lados que a sessão acabou sem troca (recusa, cancelamento, saída
-- ou tempo esgotado). O cliente limpa a janela com isto.
local function notifyCancelled(session: any, reason: string)
	for _, userId in { session.a, session.b } do
		local player = playerOf(userId)
		if player then
			Net.FireClient(REMOTE_UPDATE, player, { id = session.id, status = "cancelled", reason = reason })
		end
	end
end

local function closeSession(id: number, reason: string)
	local session = sessions[id]
	if session then
		sessions[id] = nil
		notifyCancelled(session, reason)
	end
end

function TradeService.Init()
	Net.OnServerEvent(REMOTE_INVITE, function(player: Player, rawTarget: any)
		local state = GameService.Get(player)
		if not state then
			return
		end
		if sessionOf(player) then
			Net.FireClient("Notice", player, "TradeBusy")
			return
		end
		local target = if type(rawTarget) == "number" then playerOf(rawTarget) else nil
		local targetState = target and GameService.Get(target)
		if not targetState or target == player then
			return
		end
		if sessionOf(target :: Player) then
			Net.FireClient("Notice", player, "TradeBusy")
			return
		end
		nextId += 1
		local session = Trade.newSession(nextId, player.UserId, (target :: Player).UserId, os.clock())
		sessions[nextId] = session
		Net.FireClient(REMOTE_INVITED, target :: Player, {
			id = nextId,
			from = player.DisplayName,
			fromUserId = player.UserId,
		})
		sendUpdate(session, "a")
	end)

	Net.OnServerEvent(REMOTE_ACCEPT, function(player: Player, rawId: any)
		local id = Validate.integer(rawId, 1, MAX_SESSION_ID)
		if not id then
			return
		end
		local session = sessions[id]
		if not session or session.status ~= "open" then
			return
		end
		if Trade.sideOf(session, player.UserId) ~= "b" then
			return
		end
		sendUpdate(session, "both")
	end)

	Net.OnServerEvent(REMOTE_DECLINE, function(player: Player, rawId: any)
		local id = Validate.integer(rawId, 1, MAX_SESSION_ID)
		if not id then
			return
		end
		local session = sessions[id]
		if not session or session.status ~= "open" then
			return
		end
		if Trade.sideOf(session, player.UserId) ~= "b" then
			return
		end
		closeSession(id, "declined")
	end)

	Net.OnServerEvent(REMOTE_ADD, function(player: Player, rawId: any, rawKind: any, rawKey: any, rawN: any)
		local id = Validate.integer(rawId, 1, MAX_SESSION_ID)
		if not id then
			return
		end
		local session = sessions[id]
		local state = GameService.Get(player)
		if not session or session.status ~= "open" or not state then
			return
		end
		local side = Trade.sideOf(session, player.UserId)
		if not side then
			return
		end
		local kind = Validate.oneOf(rawKind, { "pet", "statue", "sample" })
		local n = Validate.integer(rawN, 1, 99)
		if not kind or not n or type(rawKey) ~= "string" then
			return
		end
		local line = { kind = kind, key = rawKey, n = n }
		-- Validação suave na hora de oferecer (a definitiva é na execução): a
		-- oferta resultante tem que passar contra o inventário atual.
		local offer = if side == "a" then session.offerA else session.offerB
		local trial: { any } = {}
		for _, existing in offer do
			table.insert(trial, existing)
		end
		table.insert(trial, line)
		if not Trade.validateOffer(bundleOf(state), trial) then
			Net.FireClient("Notice", player, "TradeInvalid")
			return
		end
		if Trade.addLine(session, side, line, os.clock()) then
			sendUpdate(session, "both")
		end
	end)

	Net.OnServerEvent(REMOTE_REMOVE, function(player: Player, rawId: any, rawIndex: any)
		local id = Validate.integer(rawId, 1, MAX_SESSION_ID)
		if not id then
			return
		end
		local session = sessions[id]
		if not session or session.status ~= "open" then
			return
		end
		local side = Trade.sideOf(session, player.UserId)
		if not side then
			return
		end
		local offer = if side == "a" then session.offerA else session.offerB
		local index = Validate.integer(rawIndex, 1, #offer)
		if not index then
			return
		end
		if Trade.removeLine(session, side, index, os.clock()) then
			sendUpdate(session, "both")
		end
	end)

	Net.OnServerEvent(REMOTE_CONFIRM, function(player: Player, rawId: any)
		local id = Validate.integer(rawId, 1, MAX_SESSION_ID)
		if not id then
			return
		end
		local session = sessions[id]
		if not session or session.status ~= "open" then
			return
		end
		local side = Trade.sideOf(session, player.UserId)
		if not side then
			return
		end
		if not Trade.confirm(session, side, os.clock()) then
			sendUpdate(session, "both")
			return
		end
		-- Os dois confirmaram: valida o cooldown e executa atomicamente.
		local playerA = playerOf(session.a)
		local playerB = playerOf(session.b)
		local stateA = playerA and GameService.Get(playerA)
		local stateB = playerB and GameService.Get(playerB)
		if not playerA or not playerB or not stateA or not stateB then
			closeSession(id, "left")
			return
		end
		local now = os.clock()
		if not Trade.cooldownOk(cooldowns[playerA], now) or not Trade.cooldownOk(cooldowns[playerB], now) then
			session.confirmA = false
			session.confirmB = false
			Net.FireClient("Notice", player, "TradeCooldown")
			sendUpdate(session, "both")
			return
		end
		local ok, reason = Trade.execute(session, bundleOf(stateA), bundleOf(stateB))
		if not ok then
			-- Algo mudou desde a oferta (item vendido, fundido, presenteado):
			-- nada se moveu; os dois confirmam de novo com a oferta corrigida.
			session.confirmA = false
			session.confirmB = false
			Net.FireClient("Notice", playerA, "TradeFailed", reason)
			Net.FireClient("Notice", playerB, "TradeFailed", reason)
			sendUpdate(session, "both")
			return
		end
		cooldowns[playerA] = now
		cooldowns[playerB] = now
		sessions[id] = nil
		local snap = Trade.snapshot(session, bundleOf(stateA), bundleOf(stateB),
			playerA.DisplayName, playerB.DisplayName)
		Net.FireClient(REMOTE_UPDATE, playerA, snap)
		Net.FireClient(REMOTE_UPDATE, playerB, snap)
		Net.FireClient("Notice", playerA, "TradeDone")
		Net.FireClient("Notice", playerB, "TradeDone")
	end)

	Net.OnServerEvent(REMOTE_CANCEL, function(player: Player, rawId: any)
		local id = Validate.integer(rawId, 1, MAX_SESSION_ID)
		if not id then
			return
		end
		local session = sessions[id]
		if not session or session.status ~= "open" then
			return
		end
		if not Trade.sideOf(session, player.UserId) then
			return
		end
		closeSession(id, "cancelled")
	end)

	Players.PlayerRemoving:Connect(function(player: Player)
		cooldowns[player] = nil
		local session = sessionOf(player)
		if session then
			sessions[session.id] = nil
			notifyCancelled(session, "left")
		end
	end)
end

-- Limpa sessões paradas: 120 s sem ação e a troca expira sozinha.
function TradeService.Start()
	while true do
		task.wait(30)
		local now = os.clock()
		for id, session in sessions do
			if Trade.expired(session, now) then
				sessions[id] = nil
				notifyCancelled(session, "timeout")
			end
		end
	end
end

return TradeService

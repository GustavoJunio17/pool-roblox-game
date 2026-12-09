--!strict
-- Passe da temporada no servidor (v0.19.0). O progresso é calculado aqui, a partir de
-- ações que o próprio servidor já validou (limpar fase, coletar, missão, evento):
-- o cliente só pede o resgate de um tier ("ClaimPassTier") e recebe o estado do
-- passe ("PassState"). Nenhum número vindo do cliente vira XP.
--
-- Nomes de remotes (constantes locais: o coordenador registra em Remotes.luau):
--   ClaimPassTier (cliente -> servidor): (tier: number, track: "free" | "premium")
--   PassState (servidor -> cliente): snapshot do passe (ver SeasonPass.snapshot)
--
-- Integração (ver DOCS.md): GameService chama Attach no Attach, Detach no Detach,
-- AddCollected no passo de coleta, OnClear quando a fase limpa, OnMission quando a
-- missão é resgatada e OnPoolReset quando a piscina recomeça. A posse do passe
-- premium chega por state.passes.SeasonPass (MonetizationService, como os outros
-- passes) e é lida na hora do resgate — nunca é salva no perfil.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Game = require(ReplicatedStorage.Shared.Config.Game)
local SeasonPass = require(ReplicatedStorage.Shared.Logic.SeasonPass)
local Rules = require(ReplicatedStorage.Shared.Logic.Rules)
local Net = require(ReplicatedStorage.Shared.Net)
local Validate = require(ReplicatedStorage.Shared.Util.Validate)
local Logger = require(ReplicatedStorage.Shared.Util.Logger)
local GameService = require(script.Parent.GameService) :: any -- ciclo: ver D-063
local CompetitionService = require(script.Parent.CompetitionService)

local log = Logger.new("SeasonPass")

local REMOTE_CLAIM = "ClaimPassTier"
local REMOTE_STATE = "PassState"

local SeasonPassService = {}

-- A config vive em Game.SeasonPass depois da integração; antes disso, os DEFAULTS
-- do módulo puro (mesmos números) valem, para o serviço funcionar sozinho.
local Pass = SeasonPass.new((Game :: any).SeasonPass or SeasonPass.DEFAULTS)
local SEASON = Pass.config().Season

local passes: { [Player]: SeasonPass.PassState } = {}
local eventCollected: { [Player]: number } = {} -- itens coletados durante o evento atual

local function seasonNow(): number
	return os.time()
end

local function sendPassState(player: Player)
	local pass = passes[player]
	if pass then
		Net.FireClient(REMOTE_STATE, player, Pass.snapshot(pass, SEASON, seasonNow()))
	end
end

-- Restaura o passe salvo (ou começa um novo) e aplica o rollover se a temporada
-- mudou. A posse premium é lida do perfil na hora (não é salva).
function SeasonPassService.Attach(player: Player, savedPass: any)
	local pass = Pass.restore(savedPass, SEASON.Id)
	passes[player] = pass
	eventCollected[player] = 0
	local state = GameService.Get(player)
	if state then
		Pass.setPremium(pass, state.passes.SeasonPass == true)
	end
	sendPassState(player)
end

function SeasonPassService.Detach(player: Player)
	passes[player] = nil
	eventCollected[player] = nil
end

function SeasonPassService.Get(player: Player): SeasonPass.PassState?
	return passes[player]
end

-- Para o salvamento: o que vai para o perfil (ver GameRules.serialize na integração).
function SeasonPassService.Serialize(player: Player): any?
	local pass = passes[player]
	if not pass then
		return nil
	end
	return Pass.serialize(pass)
end

local function active(): boolean
	return Pass.status(SEASON, seasonNow()) == "active"
end

-- Itens coletados (chamado pelo passo de coleta do GameService, com o `taken` que
-- o servidor mesmo calculou). Também acumula para a participação no evento.
function SeasonPassService.AddCollected(player: Player, items: number)
	local pass = passes[player]
	if not pass or not active() then
		return
	end
	if items > 0 then
		eventCollected[player] = (eventCollected[player] or 0) + items
		Pass.awardCollected(pass, items)
	end
end

-- Fase limpa (o GameService chama com o resultado de tryAdvance). A piscina de
-- treino não dá XP: não é uma fase de verdade.
function SeasonPassService.OnClear(player: Player, tutorial: boolean)
	local pass = passes[player]
	if not pass or not active() then
		return
	end
	Pass.onPoolReset(pass)
	if not tutorial then
		Pass.awardClear(pass)
	end
	sendPassState(player)
end

-- Piscina nova sem limpeza (rebirth): só recomeça o teto de XP de coleta.
function SeasonPassService.OnPoolReset(player: Player)
	local pass = passes[player]
	if pass then
		Pass.onPoolReset(pass)
	end
end

-- Missão resgatada (o GameService chama quando ClaimMission pagou as gemas).
function SeasonPassService.OnMission(player: Player)
	local pass = passes[player]
	if not pass or not active() then
		return
	end
	Pass.awardMission(pass)
	sendPassState(player)
end

-- Fim de um evento: quem coletou o bastante durante ele ganha XP de participação.
local function awardEventEnd()
	for player, pass in passes do
		if active() and Pass.awardEvent(pass, eventCollected[player] or 0) > 0 then
			sendPassState(player)
		end
		eventCollected[player] = 0
	end
end

-- Entrega a recompensa exata do tier no perfil do jogador. Nada aqui é sorteio:
-- gemas somam, pet entra no inventário (e equipa se houver vaga livre).
local function grantReward(player: Player, state: any, reward: SeasonPass.Reward): string
	if reward.gems and reward.gems > 0 then
		state.gems += reward.gems
	end
	if reward.pet then
		Rules.Pets.add(state.pets, reward.pet)
		Rules.Pets.equip(state.pets, state.equipped, reward.pet, Rules.petSlots(state))
		-- Índice de coleção (v0.19.0): o pet do passe é descoberto ao resgatar.
		if Rules.Index and state.index then
			local id, tier, shiny = Rules.Pets.parse(reward.pet)
			Rules.Index.markPet(state.index, id, tier, shiny)
		end
	end
	return Pass.rewardText(reward)
end

function SeasonPassService.Init()
	Net.OnServerEvent(REMOTE_CLAIM, function(player: Player, rawTier: any, rawTrack: any)
		local pass = passes[player]
		local state = GameService.Get(player)
		if not pass or not state then
			return
		end
		local tier = Validate.integer(rawTier, 1, Pass.tiers())
		local track = if rawTrack == "premium" then "premium" elseif rawTrack == "free" then "free" else nil
		if not tier or not track then
			return
		end
		if not active() then
			Net.FireClient("Notice", player, if Pass.status(SEASON, seasonNow()) == "ended" then "PassEnded" else "PassSoon")
			return
		end
		-- A posse premium é conferida na hora, no estado do servidor: o cliente não
		-- decide nada. (MonetizationService mantém state.passes.SeasonPass atualizado.)
		Pass.setPremium(pass, state.passes.SeasonPass == true)
		local reward, reason = Pass.claim(pass, tier, track)
		if not reward then
			Net.FireClient("Notice", player, "PassClaim", reason or "Locked")
			return
		end
		local text = grantReward(player, state, reward)
		GameService.Refresh(player)
		sendPassState(player)
		Net.FireClient("Notice", player, "PassClaimed", { tier = tier, track = track, text = text })
		-- Grava na hora: o resgate não pode se perder se o jogador sair em seguida.
		-- (require tardio: DataService requer GameService; no topo seria ciclo.)
		local DataService = require(script.Parent.DataService) :: any -- ciclo: ver D-063
		local ok = pcall(function()
			return DataService.SaveNow(player)
		end)
		if not ok then
			log:warn("não consegui gravar o resgate do passe agora; o autosave cobre")
		end
	end)
end

function SeasonPassService.Start()
	-- Vigia o fim dos eventos (CompetitionService não tem gancho de fim): quando um
	-- evento termina, quem participou ganha o XP. Também faz o rollover de quem
	-- estava jogando quando a temporada virou.
	local wasRunning = CompetitionService.IsEventRunning()
	while true do
		task.wait(1)
		local running = CompetitionService.IsEventRunning()
		if wasRunning and not running then
			awardEventEnd()
		elseif running and not wasRunning then
			for player in passes do
				eventCollected[player] = 0
			end
		end
		wasRunning = running
		for player, pass in passes do
			if Pass.needsRollover(pass, SEASON.Id) then
				passes[player] = Pass.rollover(pass, SEASON.Id)
				eventCollected[player] = 0
				sendPassState(player)
			end
		end
	end
end

return SeasonPassService

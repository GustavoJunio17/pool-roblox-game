--!strict
-- Eventos do servidor (corrida, hora do ouro, super coletor) e recordes de tempo por fase.
-- Não depende do GameService: o GameService o consulta e entrega a função que paga os prêmios.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Game = require(ReplicatedStorage.Shared.Config.Game)
local CompetitionRules = require(ReplicatedStorage.Shared.Logic.CompetitionRules)
local GameRules = require(ReplicatedStorage.Shared.Logic.GameRules)
local Net = require(ReplicatedStorage.Shared.Net)

local cfg = Game.Competition

local CompetitionService = {}

local active: any = nil -- definição do evento em andamento
local scores: { [Player]: number } = {}
local records: { [number]: number } = {} -- fase -> melhor tempo neste servidor
local payRace: ((Player, number, number) -> ())? = nil
local eventStartListener: ((definition: any) -> ())? = nil

function CompetitionService.SetRacePayer(payer: (Player, number, number) -> ())
	payRace = payer
end

-- Chamado quando um evento COMEÇA (v0.18.0: o GameService aplica as mutações
-- Festiva nas piscinas). Não é chamado quando o evento termina.
function CompetitionService.SetEventStartListener(listener: (definition: any) -> ())
	eventStartListener = listener
end

function CompetitionService.IsEventRunning(): boolean
	return active ~= nil
end

function CompetitionService.CollectMultiplier(): number
	return if active then active.Collect else 1
end

function CompetitionService.SellMultiplier(): number
	return if active then active.Sell else 1
end

function CompetitionService.AddCollected(player: Player, items: number, rate: number)
	if active and active.Id == "Race" then
		scores[player] = CompetitionRules.raceScore(scores[player] or 0, items, rate, cfg.DurationSeconds)
	end
end

-- Avisa todo mundo quando alguém ganha medalha ou bate o recorde do servidor.
function CompetitionService.ReportClear(player: Player, clear: GameRules.Clear)
	local best = records[clear.phase]
	local record = not clear.assisted and clear.medal ~= nil and (best == nil or clear.time < best)
	if record then
		records[clear.phase] = clear.time
	end
	if clear.medal then
		Net.FireAll("Notice", "Medal", {
			userId = player.UserId,
			name = player.DisplayName,
			phase = clear.phase,
			time = clear.time,
			medal = clear.medal,
			record = record,
		})
	end
end

local function standings(): { any }
	local entries: { any } = {}
	for player, score in scores do
		if player.Parent then
			table.insert(entries, { name = player.DisplayName, score = score, player = player })
		end
	end
	return CompetitionRules.ranking(entries)
end

local function finishRace()
	for place, entry in standings() :: { any } do
		local fraction = cfg.RacePrizes[place]
		if fraction and entry.score >= cfg.RaceMinScore and payRace then
			payRace(entry.player, place, fraction)
		end
	end
	table.clear(scores)
end

function CompetitionService.Start()
	local started = os.clock()
	while true do
		local slot = CompetitionRules.slot(os.clock() - started, cfg.FirstEventSeconds, cfg.DurationSeconds, cfg.GapSeconds)
		local definition = cfg.Events[(slot.index - 1) % #cfg.Events + 1]
		local nowActive = if slot.running then definition else nil

		if nowActive ~= active then
			if active and active.Id == "Race" then
				finishRace()
			end
			active = nowActive
			table.clear(scores)
			if nowActive and eventStartListener then
				eventStartListener(nowActive)
			end
		end

		local top = {}
		if active and active.Id == "Race" then
			for place, entry in standings() :: { any } do
				if place > #cfg.RacePrizes then
					break
				end
				table.insert(top, { name = entry.name, score = entry.score })
			end
		end
		Net.FireAll("Event", {
			running = slot.running,
			id = definition.Id,
			remaining = slot.remaining,
			top = top,
		})
		task.wait(1)
	end
end

return CompetitionService

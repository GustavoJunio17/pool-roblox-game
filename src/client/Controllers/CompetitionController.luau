--!strict
-- Painel de competição: cronômetro da piscina (com a medalha ainda possível), evento em andamento ou
-- próximo, placar da corrida e os anúncios de medalhas.
--
-- v0.17.0: painel mais largo (240px) com todas as linhas em fitText e o detalhe do evento em
-- 2 linhas; o anúncio saiu do topo (onde batia no toast) para o centro de baixo, acima dos
-- botões Subir/Voltar, e some em telas baixas como o painel.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Game = require(ReplicatedStorage.Shared.Config.Game)
local CompetitionRules = require(ReplicatedStorage.Shared.Logic.CompetitionRules)
local Rules = require(ReplicatedStorage.Shared.Logic.Rules)
local Net = require(ReplicatedStorage.Shared.Net)
local Format = require(ReplicatedStorage.Shared.Util.NumberFormat)
local UI = require(script.Parent.Parent.Lib.UI)

local CompetitionController = {}

local function line(parent: Instance, order: number, height: number, textSize: number, color: Color3, font: Enum.Font?): TextLabel
	local t = UI.label(parent, UDim2.new(1, 0, 0, height), UDim2.new(), textSize, color, font)
	t.LayoutOrder = order
	t.TextXAlignment = Enum.TextXAlignment.Left
	return t
end

function CompetitionController.Start()
	local C = UI.Colors
	local gui = UI.screen("Competition")

	-- anúncio no centro de baixo, acima dos botões Subir/Voltar (antes ficava no topo,
	-- onde batia no toast do HUD); o showIfFits do painel também o esconde em tela baixa
	local news = UI.label(gui, UDim2.new(0.8, 0, 0, 26), UDim2.new(0.5, 0, 1, -216), 18, C.white, UI.Title)
	news.AnchorPoint = Vector2.new(0.5, 1)
	news.TextStrokeColor3 = C.ink
	news.TextStrokeTransparency = 0
	UI.fitText(news, 12)

	local panel = UI.card(gui, UDim2.fromOffset(240, 0), UDim2.new(1, -12, 0.55, 0))
	panel.AnchorPoint = Vector2.new(1, 0.5)
	-- em telas muito baixas (celular deitado) o cartão atrapalharia o botão de pular
	local camera = workspace.CurrentCamera
	if camera then
		local function showIfFits()
			local fits = camera.ViewportSize.Y >= 500
			panel.Visible = fits
			news.Visible = fits
		end
		showIfFits()
		camera:GetPropertyChangedSignal("ViewportSize"):Connect(showIfFits)
	end
	panel.AutomaticSize = Enum.AutomaticSize.Y
	UI.fit(panel)
	local padding = Instance.new("UIPadding")
	padding.PaddingTop = UDim.new(0, 8)
	padding.PaddingBottom = UDim.new(0, 8)
	padding.PaddingLeft = UDim.new(0, 12)
	padding.PaddingRight = UDim.new(0, 12)
	padding.Parent = panel
	local layout = Instance.new("UIListLayout")
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Padding = UDim.new(0, 2)
	layout.Parent = panel

	local title = line(panel, 1, 22, 15, C.ink, UI.Title)
	title.Text = "★ Competição"
	UI.fitText(title, 11)
	local timer = line(panel, 2, 20, 13, C.ink, UI.Title)
	UI.fitText(timer, 10)
	local event = line(panel, 3, 20, 14, C.orange, UI.Title)
	UI.fitText(event, 11)
	local detail = line(panel, 4, 30, 11, C.muted)
	detail.TextWrapped = true
	local places = { line(panel, 5, 18, 12, C.ink), line(panel, 6, 18, 12, C.ink), line(panel, 7, 18, 12, C.ink) }
	for _, place in places do
		UI.fitText(place, 10)
	end
	local PLACE_COLORS = { C.gold, Color3.fromRGB(140, 155, 190), C.orange }

	local newsId = 0
	local function announce(message: string)
		newsId += 1
		local id = newsId
		news.Text = message
		UI.pulse(news)
		task.delay(6, function()
			if id == newsId then
				news.Text = ""
			end
		end)
	end

	local phaseStart: number? = nil
	Net.OnClientEvent("State", function(s: any)
		phaseStart = os.clock() - s.phaseTime
	end)
	task.spawn(function()
		while true do
			if phaseStart then
				local elapsed = os.clock() - phaseStart
				local medal = Rules.medal(elapsed)
				timer.Text = if medal
					then string.format("Tempo %s · %s até %s", CompetitionRules.clock(elapsed), medal.Name, CompetitionRules.clock(medal.Seconds))
					else "Tempo — sem medalha aqui"
			end
			task.wait(0.5)
		end
	end)

	-- só a virada de evento vira anúncio: o servidor manda "Event" a cada segundo
	local wasRunning: boolean? = nil
	Net.OnClientEvent("Event", function(data: any)
		local definition: any = nil
		for _, e in Game.Competition.Events do
			if e.Id == data.id then
				definition = e
			end
		end
		if not definition then
			return
		end
		if wasRunning == nil then
			wasRunning = data.running == true
		elseif (data.running == true) ~= wasRunning then
			wasRunning = data.running == true
			if wasRunning then
				announce("Evento começou: " .. definition.Name .. "!")
				UI.pulse(panel)
			else
				announce("Evento terminou!")
			end
		end
		local left = CompetitionRules.clock(data.remaining)
		if data.running then
			event.Text = string.format("%s  %s", definition.Name, left)
			detail.Text = definition.Description
		else
			event.Text = "Próximo evento em " .. left
			detail.Text = definition.Name
		end
		for i, label in places do
			local entry = data.top[i]
			label.Visible = entry ~= nil
			if entry then
				label.TextColor3 = PLACE_COLORS[i] or C.ink
				label.Text = string.format("%dº %s — %d%%", i, entry.name, math.floor(entry.score * 100))
			end
		end
	end)
	for _, label in places do
		label.Visible = false
	end

	Net.OnClientEvent("Notice", function(kind: string, info: any)
		if kind == "Medal" then
			local what = if info.record then "RECORDE do servidor" else "medalha de " .. info.medal
			announce(string.format("%s limpou a fase %d em %s: %s!", info.name, info.phase, CompetitionRules.clock(info.time), what))
		elseif kind == "RacePrize" then
			announce(string.format("Você ficou em %dº na corrida: +$ %s", info.place, Format.compact(info.coins)))
		end
	end)
end

return CompetitionController

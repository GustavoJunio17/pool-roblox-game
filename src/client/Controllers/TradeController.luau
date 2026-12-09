--!strict
-- Janela de troca (v0.19.0): convidar outro jogador do servidor, montar a oferta dos
-- dois lados com o guia de valor, confirmar e cancelar. O cliente só mostra e envia
-- intenções — quem valida e executa é o TradeService.
--
-- A janela tem duas abas: "Trocar" (convite, ofertas e confirmação) e "Guia de valor"
-- (todos os itens trocáveis com os pontos, do maior para o menor). Os pontos são
-- relativos, para comparar os dois lados — nunca dinheiro real. No celular é a mesma
-- janela, com as listas rolando (o modal já encolhe sozinho).
--
-- Depois de uma troca concluída, o cliente pede o estado novo (RequestState) para
-- os inventários — pets, estátuas e amostras — aparecerem atualizados.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Game = require(ReplicatedStorage.Shared.Config.Game)
local TradeRules = require(ReplicatedStorage.Shared.Logic.TradeRules)
local Net = require(ReplicatedStorage.Shared.Net)
local UI = require(script.Parent.Parent.Lib.UI)

local TradeController = {}

local C = UI.Colors
local Trade = TradeRules.new(Game)
local localPlayer = Players.LocalPlayer

local function tradeWindow()
	local window = UI.modal("Trade", "Trocar", 640, 480, C.blue, "swirl")
	UI.menuButton(8, "swirl", "Trocar", C.blue, window.toggle)
	local pages = UI.tabs(window.body, { "Trocar", "Guia de valor" }, C.blue)
	local page = pages[1]
	local guidePage = pages[2]

	local latest: any = nil
	local session: any = nil
	local inviteId: number? = nil

	local status = UI.label(page, UDim2.new(1, 0, 0, 26), UDim2.new(), 15, C.muted)
	status.TextWrapped = true
	UI.fitText(status, 11)
	status.Text = "Troque pets, estátuas e amostras com outro jogador do servidor."

	-- Sem sessão: lista de quem está no servidor para convidar.
	local playersScroll = UI.scroll(page, UDim2.new(1, 0, 1, -30), UDim2.fromOffset(0, 28))
	local playersEmpty = UI.label(page, UDim2.new(1, 0, 0, 30), UDim2.fromOffset(0, 60), 15, C.muted)
	playersEmpty.Text = "Ninguém mais no servidor agora."

	-- Com sessão: as duas ofertas, a comparação e os seus itens para adicionar.
	local sessionView = UI.group(page, UDim2.new(1, 0, 1, -30), UDim2.fromOffset(0, 28))
	local myLabel = UI.label(sessionView, UDim2.new(0.5, -6, 0, 22), UDim2.new(), 15, C.ink, UI.Title)
	myLabel.TextXAlignment = Enum.TextXAlignment.Left
	UI.fitText(myLabel, 11)
	local theirLabel = UI.label(sessionView, UDim2.new(0.5, -6, 0, 22), UDim2.new(0.5, 6, 0, 0), 15, C.ink, UI.Title)
	theirLabel.TextXAlignment = Enum.TextXAlignment.Left
	UI.fitText(theirLabel, 11)
	local myScroll = UI.scroll(sessionView, UDim2.new(0.5, -6, 0, 110), UDim2.fromOffset(0, 24))
	local theirScroll = UI.scroll(sessionView, UDim2.new(0.5, -6, 0, 110), UDim2.new(0.5, 6, 0, 24))
	local compare = UI.label(sessionView, UDim2.new(1, 0, 0, 22), UDim2.fromOffset(0, 138), 14, C.muted)
	compare.TextWrapped = true
	UI.fitText(compare, 11)
	local addLabel = UI.label(sessionView, UDim2.new(1, 0, 0, 22), UDim2.fromOffset(0, 160), 14, C.ink, UI.Title)
	addLabel.TextXAlignment = Enum.TextXAlignment.Left
	addLabel.Text = "Adicionar dos seus itens (toque para oferecer):"
	UI.fitText(addLabel, 11)
	local addScroll = UI.scroll(sessionView, UDim2.new(1, 0, 1, -232), UDim2.fromOffset(0, 184))
	local confirmButton
	confirmButton = UI.button(sessionView, UDim2.new(0.5, -6, 0, 40), UDim2.new(0, 0, 1, -44), C.green, function()
		if session then
			UI.flash(confirmButton)
			Net.FireServer("TradeConfirm", session.id)
		end
	end)
	confirmButton.Text = "Confirmar troca"
	confirmButton.TextSize = 16
	UI.fitText(confirmButton, 12)
	local cancelButton = UI.button(sessionView, UDim2.new(0.5, -6, 0, 40), UDim2.new(0.5, 6, 1, -44), C.red, function()
		if session then
			Net.FireServer("TradeCancel", session.id)
		end
	end)
	cancelButton.Text = "Cancelar"
	cancelButton.TextSize = 16
	UI.fitText(cancelButton, 12)

	local function isMine(): boolean
		return session ~= nil and session.a == localPlayer.UserId
	end

	local function myOffer(): { any }
		return if isMine() then session.offerA else session.offerB
	end

	local function theirOffer(): { any }
		return if isMine() then session.offerB else session.offerA
	end

	local function myValue(): number
		return if isMine() then session.valueA else session.valueB
	end

	local function theirValue(): number
		return if isMine() then session.valueB else session.valueA
	end

	local function iConfirmed(): boolean
		return if isMine() then session.confirmA else session.confirmB
	end

	local function theyConfirmed(): boolean
		return if isMine() then session.confirmB else session.confirmA
	end

	local function theirName(): string
		return if isMine() then session.nameB else session.nameA
	end

	local function clearScroll(scroll: ScrollingFrame)
		for _, child in scroll:GetChildren() do
			if child:IsA("TextButton") or child:IsA("TextLabel") then
				child:Destroy()
			end
		end
	end

	local function row(parent: Instance, text: string, detail: string, color: Color3, onClick: (() -> ())?): TextButton
		local button = UI.button(parent, UDim2.new(1, 0, 0, 36), UDim2.new(), color, onClick)
		button.TextXAlignment = Enum.TextXAlignment.Left
		button.Text = text
		button.TextSize = 15
		UI.fitText(button, 11)
		if detail ~= "" then
			local tag = UI.label(button, UDim2.fromOffset(150, 36), UDim2.new(1, -158, 0, 0), 13, C.muted)
			tag.TextXAlignment = Enum.TextXAlignment.Right
			tag.Text = detail
			UI.fitText(tag, 10)
		end
		return button
	end

	-- Seus itens que dá para oferecer: pets do inventário, estátuas do inventário
	-- e do pedestal, e amostras. Um toque oferece 1 unidade.
	local function renderAddList()
		clearScroll(addScroll)
		if not latest then
			return
		end
		local offered: { [string]: number } = {}
		for _, line in myOffer() do
			offered[line.kind .. ":" .. line.key] = (offered[line.kind .. ":" .. line.key] or 0) + line.n
		end
		local function addRow(kind: string, key: string, have: number, title: string, detail: string, value: number)
			local already = offered[kind .. ":" .. key] or 0
			if have - already <= 0 then
				return
			end
			row(addScroll, string.format("%s  x%d", title, have - already), detail .. " · " .. value .. " pts", C.card, function()
				Net.FireServer("TradeAdd", session.id, kind, key, 1)
			end)
		end
		local pets = latest.pets or {}
		local petKeys: { string } = {}
		for key in pets do
			table.insert(petKeys, key)
		end
		table.sort(petKeys)
		for _, key in petKeys do
			local line = Trade.describeLine({ kind = "pet", key = key, n = 1 }, pets)
			addRow("pet", key, pets[key].n, line.title, line.detail, line.value)
		end
		local statues = latest.statues or {}
		local statueHave: { [string]: number } = {}
		for key, n in statues do
			statueHave[key] = (statueHave[key] or 0) + (n :: number)
		end
		for _, key in latest.pedestals or {} do
			if key ~= "" then
				statueHave[key] = (statueHave[key] or 0) + 1
			end
		end
		local statueKeys: { string } = {}
		for key in statueHave do
			table.insert(statueKeys, key)
		end
		table.sort(statueKeys)
		for _, key in statueKeys do
			local line = Trade.describeLine({ kind = "statue", key = key, n = 1 }, nil)
			local onPedestal = (statues[key] or 0) == 0
			addRow("statue", key, statueHave[key], line.title,
				line.detail .. if onPedestal then " · no pedestal" else "", line.value)
		end
		local samples = latest.samples or {}
		local sampleKeys: { string } = {}
		for key in samples do
			table.insert(sampleKeys, key)
		end
		table.sort(sampleKeys)
		for _, key in sampleKeys do
			local line = Trade.describeLine({ kind = "sample", key = key, n = 1 }, nil)
			addRow("sample", key, samples[key], line.title, line.detail, line.value)
		end
	end

	local function renderOffers()
		clearScroll(myScroll)
		clearScroll(theirScroll)
		myLabel.Text = string.format("Você · %d pts%s", myValue(), if iConfirmed() then " ✓" else "")
		theirLabel.Text = string.format("%s · %d pts%s", theirName(), theirValue(), if theyConfirmed() then " ✓" else "")
		local mine = myOffer()
		if #mine == 0 then
			local empty = UI.label(myScroll, UDim2.new(1, 0, 0, 30), UDim2.new(), 13, C.muted)
			empty.Text = "Nada oferecido ainda."
		end
		for i, line in mine do
			row(myScroll, string.format("%s%s", line.title, if line.n > 1 then "  x" .. line.n else ""),
				line.detail .. " · " .. line.value .. " pts", C.card, function()
					Net.FireServer("TradeRemove", session.id, i)
				end)
		end
		local theirs = theirOffer()
		if #theirs == 0 then
			local empty = UI.label(theirScroll, UDim2.new(1, 0, 0, 30), UDim2.new(), 13, C.muted)
			empty.Text = "Nada oferecido ainda."
		end
		for _, line in theirs do
			row(theirScroll, string.format("%s%s", line.title, if line.n > 1 then "  x" .. line.n else ""),
				line.detail .. " · " .. line.value .. " pts", C.card, nil)
		end
		local mineValue = myValue()
		local otherValue = theirValue()
		if mineValue > 0 and otherValue > 0 then
			if mineValue == otherValue then
				compare.Text = "Troca equilibrada: os dois lados valem o mesmo."
			elseif mineValue > otherValue then
				compare.Text = string.format("Você oferece %d pts a mais.", mineValue - otherValue)
			else
				compare.Text = string.format("%s oferece %d pts a mais.", theirName(), otherValue - mineValue)
			end
		elseif mineValue == 0 and otherValue == 0 then
			compare.Text = "Ofereçam itens dos dois lados para trocar."
		else
			compare.Text = "Só um lado ofereceu até agora."
		end
		confirmButton.BackgroundColor3 = if mineValue > 0 and otherValue > 0 then C.green else C.gray
		confirmButton.Text = if iConfirmed()
			then "Você confirmou — esperando " .. theirName()
			else "Confirmar troca"
	end

	local function renderPlayers()
		clearScroll(playersScroll)
		local others: { Player } = {}
		for _, player in Players:GetPlayers() do
			if player ~= localPlayer then
				table.insert(others, player)
			end
		end
		playersEmpty.Visible = #others == 0
		for _, player in others do
			local button = row(playersScroll, "Convidar " .. player.DisplayName, "pets, estátuas e amostras", C.card, function()
				Net.FireServer("TradeInvite", player.UserId)
			end)
			button.TextXAlignment = Enum.TextXAlignment.Left
		end
	end

	local function render()
		local inSession = session ~= nil
		playersScroll.Visible = not inSession
		sessionView.Visible = inSession
		if inSession then
			if session.status == "open" and #myOffer() == 0 and #theirOffer() == 0
				and not session.confirmA and not session.confirmB then
				status.Text = "Esperando " .. theirName() .. " aceitar…"
			elseif iConfirmed() and not theyConfirmed() then
				status.Text = "Você confirmou. Esperando " .. theirName() .. " confirmar."
			elseif theyConfirmed() and not iConfirmed() then
				status.Text = theirName() .. " já confirmou. Confira a oferta e confirme."
			else
				status.Text = "Toque num item seu para oferecer; toque numa linha sua para tirar."
			end
			renderOffers()
			renderAddList()
		else
			status.Text = "Troque pets, estátuas e amostras com outro jogador do servidor."
			renderPlayers()
		end
	end

	-- Guia de valor: a tabela completa, do maior para o menor.
	local guideHead = UI.label(guidePage, UDim2.new(1, 0, 0, 40), UDim2.new(), 14, C.muted)
	guideHead.TextWrapped = true
	guideHead.Text = "Pontos relativos para comparar os dois lados — não valem dinheiro de verdade. O nível do pet e o grau da estátua aumentam o valor."
	UI.fitText(guideHead, 11)
	local guideScroll = UI.scroll(guidePage, UDim2.new(1, 0, 1, -44), UDim2.fromOffset(0, 44))
	for _, entry in Trade.guideEntries() do
		row(guideScroll, entry.title, entry.detail .. " · " .. entry.value .. " pts", C.card, nil)
	end

	-- Convite recebido: aceitar abre a troca, recusar dispensa.
	local inviteWindow = UI.modal("TradeInvite", "Convite de troca", 360, 220, C.blue, "swirl")
	local inviteLabel = UI.label(inviteWindow.body, UDim2.new(1, -20, 0, 60), UDim2.fromOffset(10, 10), 17, C.ink)
	inviteLabel.TextWrapped = true
	UI.fitText(inviteLabel, 13)
	local acceptButton = UI.button(inviteWindow.body, UDim2.new(1, -20, 0, 44), UDim2.fromOffset(10, 84), C.green, function()
		if inviteId then
			Net.FireServer("TradeAccept", inviteId)
		end
		inviteWindow.close()
	end)
	acceptButton.Text = "Aceitar troca"
	acceptButton.TextSize = 17
	UI.fitText(acceptButton, 13)
	local declineButton = UI.button(inviteWindow.body, UDim2.new(1, -20, 0, 44), UDim2.fromOffset(10, 138), C.red, function()
		if inviteId then
			Net.FireServer("TradeDecline", inviteId)
		end
		inviteWindow.close()
	end)
	declineButton.Text = "Recusar"
	declineButton.TextSize = 17
	UI.fitText(declineButton, 13)

	Net.OnClientEvent("State", function(s: any)
		latest = s
		if window.isOpen() then
			render()
		end
	end)

	Net.OnClientEvent("TradeInvited", function(invite: any)
		inviteId = invite.id
		inviteLabel.Text = invite.from .. " quer trocar com você."
		inviteWindow.open()
	end)

	Net.OnClientEvent("TradeUpdate", function(snap: any)
		if snap.status == "done" then
			session = nil
			status.Text = "Troca concluída!"
			render()
			Net.FireServer("RequestState")
		elseif snap.status == "cancelled" then
			session = nil
			if snap.reason == "declined" then
				status.Text = "O convite foi recusado."
			elseif snap.reason == "timeout" then
				status.Text = "A troca expirou sem ação."
			elseif snap.reason == "left" then
				status.Text = "O outro jogador saiu."
			else
				status.Text = "Troca cancelada."
			end
			render()
		else
			session = snap
			render()
		end
	end)

	Net.OnClientEvent("Notice", function(kind: string, value: any)
		if kind == "TradeFailed" then
			status.Text = "Não deu para trocar agora (o item mudou de dono ou acabou). Confira a oferta."
			render()
		elseif kind == "TradeCooldown" then
			status.Text = "Espere 10 segundos entre uma troca e a próxima."
			render()
		elseif kind == "TradeInvalid" then
			status.Text = "Não dá para oferecer esse item."
			render()
		elseif kind == "TradeBusy" then
			status.Text = "Esse jogador já está em outra troca."
			render()
		elseif kind == "TradeDone" then
			status.Text = "Troca concluída!"
			render()
		end
	end)

	-- Fechada, a janela não é desenhada; desenha ao abrir.
	task.spawn(function()
		local open = false
		while true do
			if window.isOpen() ~= open then
				open = window.isOpen()
				if open then
					render()
				end
			end
			task.wait(0.1)
		end
	end)
end

function TradeController.Start()
	tradeWindow()
end

return TradeController

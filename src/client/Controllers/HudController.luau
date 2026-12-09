--!strict
-- O que fica sempre na tela: moedas e gemas, impulsos ativos, fase com progresso e mochila, atalhos
-- (subir / voltar) e avisos. Só mostra o que o servidor mandou e envia intenções.
--
-- v0.17.0: carteira virou um cartão único com duas fileiras (valor grande + rótulo MOEDAS/GEMAS);
-- o painel da fase cresceu e ganhou hierarquia (título com emblema, barra da piscina, barra da
-- mochila e, só quando cheia, uma faixa de alerta própria — o texto "MOCHILA CHEIA! Vá vender"
-- não vive mais espremido dentro da barra); o toast mede o texto antes de dimensionar.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Game = require(ReplicatedStorage.Shared.Config.Game)
local Layout = require(ReplicatedStorage.Shared.Logic.Layout)
local Rules = require(ReplicatedStorage.Shared.Logic.Rules)
local Net = require(ReplicatedStorage.Shared.Net)
local Format = require(ReplicatedStorage.Shared.Util.NumberFormat)
local UI = require(script.Parent.Parent.Lib.UI)

local HudController = {}

local C = UI.Colors

-- Ícone desenhado de cada impulso (o Config guarda emoji em `Icon`; o desenho é o
-- mesmo, sem tocar no Game.luau).
local BOOST_ICONS: { [string]: string } = { Coins = "coin", Turbo = "swirl", Bag = "bag", Luck = "clover" }

-- Fileira da carteira: emblema redondo com o ícone, valor grande e o rótulo embaixo.
-- O valor encolhe (fitText) quando o número cresce ("10.000.000" de gemas continua cabendo).
local function walletRow(card: Frame, y: number, kind: string, color: Color3, caption: string): TextLabel
	UI.badge(card, 36, UDim2.fromOffset(10, y + 2), color, kind)
	local value = UI.label(card, UDim2.new(1, -64, 0, 24), UDim2.fromOffset(54, y), 20, C.ink, UI.Title)
	value.TextXAlignment = Enum.TextXAlignment.Left
	UI.fitText(value, 12)
	local tag = UI.label(card, UDim2.new(1, -64, 0, 14), UDim2.fromOffset(54, y + 24), 11, C.muted)
	tag.TextXAlignment = Enum.TextXAlignment.Left
	tag.Text = caption
	return value
end

function HudController.Start()
	local gui = UI.screen("Hud")

	-- moedas e gemas: um cartão só, com divisória entre as fileiras
	local wallet = UI.group(gui, UDim2.fromOffset(340, 140), UDim2.fromOffset(12, 56))
	UI.fit(wallet)
	if UI.isShort() then
		wallet.Position = UDim2.fromOffset(12, 6) -- libera espaço para o menu
	end
	local walletCard = UI.panel(wallet, UDim2.fromOffset(208, 100), UDim2.new())
	local coins = walletRow(walletCard, 8, "coin", C.gold, "MOEDAS")
	local divider = UI.frame(walletCard, UDim2.new(1, -24, 0, 2), UDim2.fromOffset(12, 49), C.line, 1)
	divider.BorderSizePixel = 0
	local gems = walletRow(walletCard, 54, "gem", C.aqua, "GEMAS")
	local lastCoins = -1
	local lastGems = -1

	-- impulsos ativos, com o tempo que falta
	local chips: { [string]: { frame: Frame, label: TextLabel } } = {}
	local holder = UI.group(wallet, UDim2.fromOffset(124, 100), UDim2.fromOffset(216, 6))
	local list = Instance.new("UIListLayout")
	list.Padding = UDim.new(0, 5)
	list.Parent = holder
	for _, boost in Game.Boosts do
		local chip = UI.frame(holder, UDim2.fromOffset(124, 28), UDim2.new(), C.purple, 14)
		UI.stroke(chip, C.ink, 2)
		chip.Visible = false
		UI.icon(chip, BOOST_ICONS[boost.Id] or UI.iconForEmoji(boost.Icon), 18, C.white, C.purple, UDim2.new(0, 6, 0.5, 0)).AnchorPoint =
			Vector2.new(0, 0.5)
		local label = UI.outlined(chip, UDim2.new(1, -30, 1, 0), UDim2.fromOffset(28, 0), 14)
		label.TextXAlignment = Enum.TextXAlignment.Left
		UI.fitText(label, 10)
		chips[boost.Id] = { frame = chip, label = label }
	end
	local boosts: { [string]: number } = {}
	local received = 0
	local function renderBoosts()
		for _, boost in Game.Boosts do
			local left = (boosts[boost.Id] or 0) - (os.clock() - received)
			local chip = chips[boost.Id]
			chip.frame.Visible = left > 0
			if left > 0 then
				chip.label.Text = string.format("%d:%02d", left // 60, math.floor(left % 60))
			end
		end
	end

	-- fase, piscina e mochila: um painel que cresce com o conteúdo (a faixa de alerta só
	-- existe quando a mochila está cheia; escondida, o layout a ignora e o painel encolhe)
	local top = UI.card(gui, UDim2.fromOffset(420, 0), UDim2.new(0.5, 0, 0, 12))
	top.AnchorPoint = Vector2.new(0.5, 0)
	top.AutomaticSize = Enum.AutomaticSize.Y
	-- escala pela altura (como UI.fit) E pela largura: em janela estreita o painel
	-- encolhe para não cobrir a carteira (esquerda) nem a competição (direita)
	local topScale = Instance.new("UIScale")
	topScale.Parent = top
	local function fitTop()
		local camera = workspace.CurrentCamera
		if not camera then
			return
		end
		local size = camera.ViewportSize
		local s = math.clamp(size.Y / 760, 0.55, 1.2)
		local side = 250 * s -- carteira à esquerda
		if size.Y >= 500 then
			side += 260 * s -- competição à direita
		end
		local w = math.clamp((size.X - side - 24) / (420 * s), 0.45, 1)
		topScale.Scale = s * w
	end
	fitTop()
	local topCamera = workspace.CurrentCamera
	if topCamera then
		topCamera:GetPropertyChangedSignal("ViewportSize"):Connect(fitTop)
	end
	local topPad = Instance.new("UIPadding")
	topPad.PaddingTop = UDim.new(0, 12)
	topPad.PaddingBottom = UDim.new(0, 12)
	topPad.PaddingLeft = UDim.new(0, 12)
	topPad.PaddingRight = UDim.new(0, 12)
	topPad.Parent = top
	local topList = Instance.new("UIListLayout")
	topList.SortOrder = Enum.SortOrder.LayoutOrder
	topList.Padding = UDim.new(0, 8)
	topList.Parent = top

	local titleRow = UI.group(top, UDim2.new(1, 0, 0, 34), UDim2.new())
	titleRow.LayoutOrder = 1
	UI.badge(titleRow, 34, UDim2.new(), C.aqua, "droplet")
	local title = UI.label(titleRow, UDim2.new(1, -44, 1, 0), UDim2.fromOffset(44, 0), 18, C.ink, UI.Title)
	title.TextXAlignment = Enum.TextXAlignment.Left
	UI.fitText(title, 12)

	local poolWrap = UI.group(top, UDim2.new(1, 0, 0, 30), UDim2.new())
	poolWrap.LayoutOrder = 2

	local setPool = UI.bar(poolWrap, UDim2.new(1, 0, 1, 0), UDim2.new(), C.aqua, "droplet")
	local bagWrap = UI.group(top, UDim2.new(1, 0, 0, 30), UDim2.new())
	bagWrap.LayoutOrder = 3
	local setBag = UI.bar(bagWrap, UDim2.new(1, 0, 1, 0), UDim2.new(), C.orange, "bag")

	-- faixa de alerta da mochila cheia: fora da barra, com espaço próprio e ícone
	local alert = UI.frame(top, UDim2.new(1, 0, 0, 32), UDim2.new(), C.orange, 10)
	alert.LayoutOrder = 4
	UI.shade(alert)
	UI.stroke(alert, C.ink, 2)
	alert.Visible = false
	UI.icon(alert, "bag", 22, C.white, C.orange, UDim2.new(0, 10, 0.5, 0)).AnchorPoint = Vector2.new(0, 0.5)
	local alertText = UI.outlined(alert, UDim2.new(1, -44, 1, 0), UDim2.fromOffset(38, 0), 15)
	alertText.Text = "MOCHILA CHEIA! Vá vender"
	UI.fitText(alertText, 11)

	-- faixa de visita (v0.18.0): aparece quando está na piscina de outro jogador
	local visit = UI.label(top, UDim2.new(1, 0, 0, 22), UDim2.new(), 14, C.purple, UI.Title)
	visit.LayoutOrder = 5
	visit.Visible = false
	UI.fitText(visit, 11)

	-- atalhos no centro de baixo
	local up = UI.button(gui, UDim2.fromOffset(170, 48), UDim2.new(0.5, 0, 1, -150), C.green, function()
		Net.FireServer("GoUp")
	end)
	up.AnchorPoint = Vector2.new(0.5, 1)
	up.Text = "▲  Subir"
	up.TextSize = 22
	UI.fitText(up, 14)
	up.Visible = false
	-- só aparece longe do próprio terreno: perto dele, andar (e o Tênis) é que conta
	local home = UI.button(gui, UDim2.fromOffset(280, 48), UDim2.new(0.5, 0, 1, -150), C.aqua, function()
		Net.FireServer("GoHome")
	end)
	home.AnchorPoint = Vector2.new(0.5, 1)
	UI.attachIcon(home, "home", 24, C.white, C.aqua)
	home.Text = "Voltar à minha piscina"
	home.TextSize = 20
	UI.fitText(home, 13)
	home.Visible = false

	local plotIndex: number? = nil
	Net.OnClientEvent("PoolFull", function(data: any)
		plotIndex = data.plot
	end)
	task.spawn(function()
		while true do
			local character = Players.LocalPlayer.Character
			if plotIndex and character then
				local position = character:GetPivot().Position
				home.Visible = Layout.isAway(Game, plotIndex, position.X, position.Z)
				up.Visible = position.Y < -3 and not home.Visible
			end
			renderBoosts()
			task.wait(0.5)
		end
	end)

	-- no canto de baixo: se o progresso está sendo salvo
	local statusDot = UI.frame(gui, UDim2.fromOffset(12, 12), UDim2.new(0, 14, 1, -24), C.green, 6)
	local status = UI.outlined(gui, UDim2.fromOffset(360, 22), UDim2.new(0, 32, 1, -28), 15)
	status.TextXAlignment = Enum.TextXAlignment.Left
	UI.fitText(status, 11)

	-- avisos: ícone por tipo de aviso, entrada deslizando de cima. A largura é medida
	-- pelo texto (o mais longo é "Gemas insuficientes — pegue itens raros e faça missões"),
	-- então nenhum aviso estoura o cartão.
	-- [tipo do aviso] = { kind = ícone desenhado, color = cor }. Estrutura em vez
	-- de tupla `{ string, Color3 }`: o verificador infere a tupla pela primeira
	-- entrada e rejeita as outras (ver D-063).
	type ToastIcon = { kind: string, color: Color3 }
	local TOAST_ICONS: { [string]: ToastIcon } = {
		Sold = { kind = "coin", color = C.gold },
		Cleared = { kind = "droplet", color = C.aqua },
		Rebirth = { kind = "sparkle", color = C.purple },
		StatueDrop = { kind = "statue", color = C.gold },
		StatueFused = { kind = "statue", color = C.gold },
		StatuePlaced = { kind = "statue", color = C.gold },
		StatueTaken = { kind = "statue", color = C.gray },
		Cosmetic = { kind = "star", color = C.pink },
		Decorated = { kind = "star", color = C.green },
		Owned = { kind = "star", color = C.gray },
		Team = { kind = "paw", color = C.pink },
		Boost = { kind = "bolt", color = C.purple },
		Daily = { kind = "gem", color = C.aqua },
		Mission = { kind = "gem", color = C.aqua },
		MissionDone = { kind = "check", color = C.green },
		PetLevel = { kind = "star", color = C.pink },
		ProductBought = { kind = "gift", color = C.green },
		PassBought = { kind = "crown", color = C.gold },
		Jackpot = { kind = "coin", color = C.gold },
		StarterPet = { kind = "paw", color = C.pink },
		TutorialDone = { kind = "droplet", color = C.aqua },
		GiftSent = { kind = "gift", color = C.green },
		GiftReceived = { kind = "gift", color = C.green },
		NoCoins = { kind = "coin", color = C.red },
		NoGems = { kind = "gem", color = C.red },
	}
	local toast = UI.card(gui, UDim2.fromOffset(400, 46), UDim2.new(0.5, 0, 0, 200))
	toast.AnchorPoint = Vector2.new(0.5, 0)
	toast.Visible = false
	UI.fit(toast)
	local toastIcon = UI.frame(toast, UDim2.fromOffset(30, 30), UDim2.fromOffset(8, 8), C.aqua, 15)
	UI.stroke(toastIcon, C.ink, 2)
	local toastIconKind = "" -- vazio: o primeiro aviso sempre desenha o ícone
	local notice = UI.label(toast, UDim2.new(1, -52, 1, 0), UDim2.fromOffset(44, 0), 16, C.ink, UI.Title)
	notice.TextXAlignment = Enum.TextXAlignment.Left
	UI.fitText(notice, 11)
	local noticeId = 0
	local function say(message: string, kind: string?)
		noticeId += 1
		local id = noticeId
		local icon = TOAST_ICONS[kind or ""] or { kind = "star", color = C.aqua }
		if icon.kind ~= toastIconKind then
			toastIconKind = icon.kind
			for _, child in toastIcon:GetChildren() do
				if child:IsA("Frame") then
					child:Destroy()
				end
			end
			UI.icon(toastIcon, icon.kind, 22, C.white, icon.color, UDim2.fromScale(0.5, 0.5)).AnchorPoint = Vector2.new(0.5, 0.5)
		end
		toastIcon.BackgroundColor3 = icon.color
		notice.Text = message
		-- largura pelo texto medido (ícone + padding + margem), dentro de 300..600px
		-- e de 86% da largura da tela
		local camera = workspace.CurrentCamera
		local maxWidth = 600
		if camera then
			maxWidth = math.min(600, camera.ViewportSize.X * 0.86)
		end
		local width = math.clamp(UI.measure(message, UI.Title, 16) + 64, 300, maxWidth)
		toast.Size = UDim2.fromOffset(width, 46)
		toast.Visible = true
		toast.Position = UDim2.new(0.5, 0, 0, 184)
		UI.tween(toast, 0.25, { Position = UDim2.new(0.5, 0, 0, 200) }, Enum.EasingStyle.Back)
		UI.pulse(toast)
		task.delay(3.5, function()
			if id == noticeId then
				toast.Visible = false
			end
		end)
	end

	local wasFull = false
	Net.OnClientEvent("State", function(s: any)
		Players.LocalPlayer:SetAttribute("Ready", true) -- a tela de carregamento espera por isto
		local theme = Rules.theme(s.phase)
		title.Text = string.format("Fase %d · %s%s%s", s.phase, theme.Name,
			if s.rebirths > 0 then " · Rebirth " .. s.rebirths else "",
			if s.charm and s.charm > 0 then " · Charme +" .. s.charm .. "%" else "")
		if s.visiting then
			visit.Text = string.format("Visitando: %s · Fase %d%s", s.visiting.owner, s.visiting.phase,
				if s.visiting.rebirths > 0 then " · R" .. s.visiting.rebirths else "")
			visit.Visible = true
		else
			visit.Visible = false
		end
		setPool(1 - s.remaining / s.total, string.format("Faltam %s %s", Format.full(s.remaining), theme.Item))
		coins.Text = Format.compact(s.coins)
		gems.Text = Format.full(s.gems)
		if s.coins > lastCoins then
			UI.pulse(walletCard)
		end
		if s.gems > lastGems then
			UI.pulse(walletCard)
		end
		lastCoins, lastGems = s.coins, s.gems
		local capacity = s.stats.Backpack
		local full = s.carried >= capacity
		setBag(s.carried / capacity, string.format("%s / %s", Format.full(s.carried), Format.full(capacity)))
		if full and not wasFull then
			UI.pulse(alert)
		end
		alert.Visible = full
		wasFull = full
		local saving = s.saving
		status.Text = if s.test then "TESTE ∞ · " .. (if saving then "Salvando seu progresso" else "SEM SALVAR (jogo não publicado)")
			else (if saving then "Salvando seu progresso" else "SEM SALVAR (jogo não publicado)")
		status.TextColor3 = if saving then C.white else Color3.fromRGB(255, 190, 90)
		statusDot.BackgroundColor3 = if saving then C.green else Color3.fromRGB(255, 190, 90)
		if saving then
			UI.tween(statusDot, 0.6, { BackgroundTransparency = 0.4 })
			task.delay(0.6, function()
				if statusDot.Parent then
					UI.tween(statusDot, 0.6, { BackgroundTransparency = 0 })
				end
			end)
		end
		boosts, received = s.boosts, os.clock()
		renderBoosts()
	end)

	local texts: { [string]: (any) -> string } = {
		Sold = function(v)
			return "Vendido! +$ " .. Format.compact(v or 0)
		end,
		Cleared = function(v)
			return "PISCINA LIMPA! Bônus de $ " .. Format.compact(v or 0)
		end,
		Rebirth = function(v)
			if type(v) == "table" then
				local unlock = ""
				if type(v.unlocks) == "table" and #v.unlocks > 0 then
					local names = {}
					for _, u in v.unlocks do
						table.insert(names, u.Description or u.Name)
					end
					unlock = " Desbloqueou: " .. table.concat(names, " · ")
				end
				return "REBIRTH " .. tostring(v.count or v) .. "!" .. unlock
			end
			return "REBIRTH " .. tostring(v) .. "!"
		end,
		Jackpot = function(v)
			return string.format("JACKPOT! %s tirou %s (+$ %s)", v.name or "Alguém", v.variant or "Dourada", Format.compact(v.value or 0))
		end,
		StarterPet = function(v)
			local id = if type(v) == "string" then Rules.Pets.parse(v) else "Pet"
			return "Pet grátis! " .. id .. " entrou para o time"
		end,
		TutorialDone = function()
			return "Piscina de treino limpa! Agora é a de verdade"
		end,
		GiftSent = function(v)
			local id = if type(v) == "string" then Rules.Pets.parse(v) else "Pet"
			return "Você presenteou um " .. id .. "!"
		end,
		GiftReceived = function(v)
			local id = if type(v) == "string" then Rules.Pets.parse(v) else "Pet"
			return "Você ganhou um " .. id .. " de presente!"
		end,
		TradeDone = function()
			return "Troca concluída!"
		end,
		TradeFailed = function()
			return "Não deu para trocar agora."
		end,
		TradeCooldown = function()
			return "Espere 10 segundos entre trocas."
		end,
		TradeInvalid = function()
			return "A oferta mudou — confirme de novo."
		end,
		TradeBusy = function()
			return "Um dos dois já está em outra troca."
		end,
		PassClaimed = function(v)
			return "Passe: " .. (if type(v) == "table" then v.text or "recompensa resgatada" else "recompensa resgatada") .. "!"
		end,
		PassClaim = function(v)
			if v == "NeedPass" then return "Este tier é da trilha premium" end
			if v == "Locked" then return "Alcance este tier primeiro" end
			return "Este tier já foi resgatado"
		end,
		PassEnded = function()
			return "A temporada acabou — as recompensas expiraram"
		end,
		PassSoon = function()
			return "A temporada ainda não começou"
		end,
		StatueDrop = function(v)
			return string.format("Nova estátua: %s (%s)!", v.id, v.rarity)
		end,
		StatueFused = function(v)
			return string.format("Fusão! %s %s", v.id, v.rarity)
		end,
		StatuePlaced = function()
			return "Estátua colocada no pedestal!"
		end,
		StatueTaken = function()
			return "Estátua guardada no inventário"
		end,
		Cosmetic = function()
			return "Visual trocado!"
		end,
		Decorated = function(v)
			return "Enfeite comprado: " .. v .. "!"
		end,
		Owned = function()
			return "Você já tem este enfeite"
		end,
		Team = function()
			return "Time de pets atualizado!"
		end,
		Boost = function(v)
			return v .. " ativado!"
		end,
		Daily = function(v)
			return "Prêmio do dia: +" .. v .. " gemas"
		end,
		Mission = function(v)
			return "Missão paga: +" .. v .. " gemas"
		end,
		MissionDone = function()
			return "Missão concluída! Abra Missões"
		end,
		PetLevel = function()
			return "Seu pet subiu de nível!"
		end,
		ProductBought = function(v)
			return v .. " entregue! Obrigado"
		end,
		NeedVip = function()
			return "Visual exclusivo do passe VIP"
		end,
		PassBought = function()
			return "Passe ativado! Obrigado"
		end,
		PassPending = function()
			return "Compra não confirmada. Saia e entre de novo"
		end,
		NoCoins = function()
			return "Moedas insuficientes"
		end,
		NoGems = function()
			return "Gemas insuficientes — pegue itens raros e faça missões"
		end,
	}
	Net.OnClientEvent("Notice", function(kind: string, value: any)
		local text = texts[kind]
		if text then
			say(text(value), kind)
		end
	end)
end

return HudController

--!strict
-- O que fica sempre na tela: moedas e gemas, impulsos ativos, fase com progresso e mochila, atalhos
-- (subir / voltar) e avisos. Só mostra o que o servidor mandou e envia intenções.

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

-- "Pílula" de recurso: emblema redondo com o ícone desenhado e o número. Retorna o
-- valor e o cartão, para pulsar quando o valor sobe.
local function pill(parent: Instance, y: number, kind: string, color: Color3): (TextLabel, Frame)
	local card = UI.card(parent, UDim2.fromOffset(176, 40), UDim2.fromOffset(14, y))
	UI.badge(card, 46, UDim2.fromOffset(-16, -3), color, kind)
	local value = UI.label(card, UDim2.new(1, -46, 1, 0), UDim2.fromOffset(40, 0), 23, C.ink, UI.Title)
	value.TextXAlignment = Enum.TextXAlignment.Left
	return value, card
end

function HudController.Start()
	local gui = UI.screen("Hud")

	-- moedas e gemas
	local wallet = UI.group(gui, UDim2.fromOffset(310, 140), UDim2.fromOffset(12, 64))
	UI.fit(wallet)
	if UI.isShort() then
		wallet.Position = UDim2.fromOffset(12, 6) -- libera espaço para o menu
	end
	local coins, coinsCard = pill(wallet, 0, "coin", C.gold)
	local gems, gemsCard = pill(wallet, 52, "gem", C.aqua)
	local lastCoins = -1
	local lastGems = -1

	-- impulsos ativos, com o tempo que falta
	local chips: { [string]: { frame: Frame, label: TextLabel } } = {}
	local holder = UI.group(wallet, UDim2.fromOffset(130, 140), UDim2.fromOffset(204, 0))
	local list = Instance.new("UIListLayout")
	list.Padding = UDim.new(0, 5)
	list.Parent = holder
	for _, boost in Game.Boosts do
		local chip = UI.frame(holder, UDim2.fromOffset(124, 28), UDim2.new(), C.purple, 10)
		UI.stroke(chip, C.ink, 2)
		chip.Visible = false
		UI.icon(chip, BOOST_ICONS[boost.Id] or UI.iconForEmoji(boost.Icon), 20, C.white, C.purple, UDim2.new(0, 5, 0.5, 0)).AnchorPoint =
			Vector2.new(0, 0.5)
		local label = UI.outlined(chip, UDim2.new(1, -30, 1, 0), UDim2.fromOffset(28, 0), 15)
		label.TextXAlignment = Enum.TextXAlignment.Left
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

	-- fase, piscina e mochila
	local top = UI.card(gui, UDim2.fromOffset(400, 96), UDim2.new(0.5, 0, 0, 20))
	top.AnchorPoint = Vector2.new(0.5, 0)
	UI.fit(top)
	local ribbon = UI.frame(top, UDim2.fromOffset(250, 32), UDim2.new(0.5, 0, 0, -16), C.blue, 12)
	ribbon.AnchorPoint = Vector2.new(0.5, 0)
	UI.shade(ribbon)
	UI.stroke(ribbon)
	local title = UI.outlined(ribbon, UDim2.fromScale(1, 1), UDim2.new(), 18)
	local setPool = UI.bar(top, UDim2.new(1, -28, 0, 28), UDim2.fromOffset(14, 24), C.aqua, "droplet")
	local setBag = UI.bar(top, UDim2.new(1, -28, 0, 28), UDim2.fromOffset(14, 60), C.orange, "bag")

	-- atalhos no centro de baixo
	local up = UI.button(gui, UDim2.fromOffset(180, 52), UDim2.new(0.5, 0, 1, -160), C.green, function()
		Net.FireServer("GoUp")
	end)
	up.AnchorPoint = Vector2.new(0.5, 1)
	up.Text = "▲  Subir"
	up.TextSize = 24
	up.Visible = false
	-- só aparece longe do próprio terreno: perto dele, andar (e o Tênis) é que conta
	local home = UI.button(gui, UDim2.fromOffset(270, 52), UDim2.new(0.5, 0, 1, -160), C.aqua, function()
		Net.FireServer("GoHome")
	end)
	home.AnchorPoint = Vector2.new(0.5, 1)
	UI.attachIcon(home, "home", 24, C.white, C.aqua)
	home.Text = "Voltar à minha piscina"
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
	local status = UI.outlined(gui, UDim2.fromOffset(330, 22), UDim2.new(0, 32, 1, -28), 15)
	status.TextXAlignment = Enum.TextXAlignment.Left

	-- avisos: ícone por tipo de aviso, entrada deslizando de cima
	local TOAST_ICONS = { -- [tipo do aviso] = { ícone desenhado, cor } (sem anotação: tupla não aceita `{ string, Color3 }` aqui)
		Sold = { "coin", C.gold },
		Cleared = { "droplet", C.aqua },
		Rebirth = { "sparkle", C.purple },
		StatueDrop = { "statue", C.gold },
		StatueFused = { "statue", C.gold },
		StatuePlaced = { "statue", C.gold },
		StatueTaken = { "statue", C.gray },
		Cosmetic = { "star", C.pink },
		Team = { "paw", C.pink },
		Boost = { "bolt", C.purple },
		Daily = { "gem", C.aqua },
		Mission = { "gem", C.aqua },
		MissionDone = { "check", C.green },
		PetLevel = { "star", C.pink },
		ProductBought = { "gift", C.green },
		PassBought = { "crown", C.gold },
		NoCoins = { "coin", C.red },
		NoGems = { "gem", C.red },
	}
	local toast = UI.card(gui, UDim2.fromOffset(400, 42), UDim2.new(0.5, 0, 0, 148))
	toast.AnchorPoint = Vector2.new(0.5, 0)
	toast.Visible = false
	UI.fit(toast)
	local toastIcon = UI.frame(toast, UDim2.fromOffset(30, 30), UDim2.fromOffset(6, 6), C.aqua, 15)
	UI.stroke(toastIcon, C.ink, 2)
	local toastIconKind = "" -- vazio: o primeiro aviso sempre desenha o ícone
	local notice = UI.label(toast, UDim2.new(1, -52, 1, 0), UDim2.fromOffset(44, 0), 18, C.ink, UI.Title)
	notice.TextXAlignment = Enum.TextXAlignment.Left
	local noticeId = 0
	local function say(message: string, kind: string?)
		noticeId += 1
		local id = noticeId
		local icon = TOAST_ICONS[kind or ""] or { "star", C.aqua }
		if icon[1] ~= toastIconKind then
			toastIconKind = icon[1]
			for _, child in toastIcon:GetChildren() do
				if child:IsA("Frame") then
					child:Destroy()
				end
			end
			UI.icon(toastIcon, icon[1], 22, C.white, icon[2], UDim2.fromScale(0.5, 0.5)).AnchorPoint = Vector2.new(0.5, 0.5)
		end
		toastIcon.BackgroundColor3 = icon[2]
		notice.Text = message
		toast.Visible = true
		toast.Position = UDim2.new(0.5, 0, 0, 132)
		UI.tween(toast, 0.25, { Position = UDim2.new(0.5, 0, 0, 148) }, Enum.EasingStyle.Back)
		UI.pulse(toast)
		task.delay(3.5, function()
			if id == noticeId then
				toast.Visible = false
			end
		end)
	end

	Net.OnClientEvent("State", function(s: any)
		Players.LocalPlayer:SetAttribute("Ready", true) -- a tela de carregamento espera por isto
		local theme = Rules.theme(s.phase)
		title.Text = string.format("Fase %d · %s", s.phase, theme.Name)
		setPool(1 - s.remaining / s.total, string.format("Faltam %s %s", Format.full(s.remaining), theme.Item))
		coins.Text = Format.compact(s.coins)
		gems.Text = Format.full(s.gems)
		if s.coins > lastCoins then
			UI.pulse(coinsCard)
		end
		if s.gems > lastGems then
			UI.pulse(gemsCard)
		end
		lastCoins, lastGems = s.coins, s.gems
		local capacity = s.stats.Backpack
		setBag(s.carried / capacity, if s.carried >= capacity
			then "MOCHILA CHEIA! Vá vender"
			else string.format("%s / %s", Format.full(s.carried), Format.full(capacity)))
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
			return "REBIRTH " .. tostring(v) .. "!"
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

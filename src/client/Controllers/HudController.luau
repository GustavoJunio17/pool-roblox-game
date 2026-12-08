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

-- "Pílula" de recurso: ícone redondo e o número.
local function pill(parent: Instance, y: number, icon: string, color: Color3): TextLabel
	local card = UI.card(parent, UDim2.fromOffset(176, 40), UDim2.fromOffset(14, y))
	local badge = UI.frame(card, UDim2.fromOffset(46, 46), UDim2.fromOffset(-16, -3), color, 23)
	UI.shade(badge)
	UI.stroke(badge)
	UI.outlined(badge, UDim2.fromScale(1, 1), UDim2.new(), 24).Text = icon
	local value = UI.label(card, UDim2.new(1, -46, 1, 0), UDim2.fromOffset(40, 0), 23, C.ink, UI.Title)
	value.TextXAlignment = Enum.TextXAlignment.Left
	return value
end

function HudController.Start()
	local gui = UI.screen("Hud")

	-- moedas e gemas
	local wallet = UI.group(gui, UDim2.fromOffset(310, 140), UDim2.fromOffset(12, 64))
	UI.fit(wallet)
	if UI.isShort() then
		wallet.Position = UDim2.fromOffset(12, 6) -- libera espaço para o menu
	end
	local coins = pill(wallet, 0, "$", C.gold)
	local gems = pill(wallet, 52, "💎", C.aqua)

	-- impulsos ativos, com o tempo que falta
	local chips: { [string]: { frame: Frame, label: TextLabel } } = {}
	local holder = UI.group(wallet, UDim2.fromOffset(100, 140), UDim2.fromOffset(204, 0))
	local list = Instance.new("UIListLayout")
	list.Padding = UDim.new(0, 5)
	list.Parent = holder
	for _, boost in Game.Boosts do
		local chip = UI.frame(holder, UDim2.fromOffset(92, 28), UDim2.new(), C.purple, 10)
		UI.stroke(chip, C.ink, 2)
		chip.Visible = false
		chips[boost.Id] = { frame = chip, label = UI.outlined(chip, UDim2.fromScale(1, 1), UDim2.new(), 15) }
	end
	local boosts: { [string]: number } = {}
	local received = 0
	local function renderBoosts()
		for _, boost in Game.Boosts do
			local left = (boosts[boost.Id] or 0) - (os.clock() - received)
			local chip = chips[boost.Id]
			chip.frame.Visible = left > 0
			if left > 0 then
				chip.label.Text = string.format("%s %d:%02d", boost.Icon, left // 60, math.floor(left % 60))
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
	local setPool = UI.bar(top, UDim2.new(1, -28, 0, 28), UDim2.fromOffset(14, 24), C.aqua)
	local setBag = UI.bar(top, UDim2.new(1, -28, 0, 28), UDim2.fromOffset(14, 60), C.orange)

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
	home.Text = "🏠  Voltar à minha piscina"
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
	local status = UI.outlined(gui, UDim2.fromOffset(330, 22), UDim2.new(0, 12, 1, -28), 15)
	status.TextXAlignment = Enum.TextXAlignment.Left

	-- avisos
	local toast = UI.card(gui, UDim2.fromOffset(400, 42), UDim2.new(0.5, 0, 0, 148))
	toast.AnchorPoint = Vector2.new(0.5, 0)
	toast.Visible = false
	UI.fit(toast)
	local notice = UI.label(toast, UDim2.new(1, -16, 1, 0), UDim2.fromOffset(8, 0), 18, C.ink, UI.Title)
	local noticeId = 0
	local function say(message: string)
		noticeId += 1
		local id = noticeId
		notice.Text = message
		toast.Visible = true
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
		local capacity = s.stats.Backpack
		setBag(s.carried / capacity, if s.carried >= capacity
			then "MOCHILA CHEIA! Vá vender"
			else string.format("🎒 %s / %s", Format.full(s.carried), Format.full(capacity)))
		local save = if s.saving then "💾 Salvando seu progresso" else "⚠ SEM SALVAR (jogo não publicado)"
		status.Text = if s.test then "TESTE ∞ · " .. save else save
		status.TextColor3 = if s.saving then C.white else Color3.fromRGB(255, 190, 90)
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
			return "Estátua colocada no pedestal! 🗿"
		end,
		StatueTaken = function()
			return "Estátua guardada no inventário"
		end,
		Cosmetic = function()
			return "Visual trocado!"
		end,
		Team = function()
			return "Time de pets atualizado! 🐾"
		end,
		Boost = function(v)
			return v .. " ativado!"
		end,
		Daily = function(v)
			return "Prêmio do dia: +" .. v .. " 💎"
		end,
		Mission = function(v)
			return "Missão paga: +" .. v .. " 💎"
		end,
		MissionDone = function()
			return "Missão concluída! Abra Missões"
		end,
		PetLevel = function()
			return "Seu pet subiu de nível! ⭐"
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
			say(text(value))
		end
	end)
end

return HudController

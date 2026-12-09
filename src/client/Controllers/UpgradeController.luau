--!strict
-- Janela de melhorias e rebirth.
--
-- v0.17.0: fileiras com emblema maior, nome/efeito com fitText e botão de compra com
-- preço que encolhe em vez de sair do botão; o Rebirth continua com cadeado/✦ e
-- confirmação em dois toques.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Game = require(ReplicatedStorage.Shared.Config.Game)
local Rules = require(ReplicatedStorage.Shared.Logic.Rules)
local Net = require(ReplicatedStorage.Shared.Net)
local Format = require(ReplicatedStorage.Shared.Util.NumberFormat)
local UI = require(script.Parent.Parent.Lib.UI)

local UpgradeController = {}

local C = UI.Colors
-- Ícones desenhados (UI.icon) no lugar dos emojis antigos.
local ICONS: { [string]: string } = { Collector = "swirl", Backpack = "bag", Range = "target", Speed = "bolt" }
local TINTS: { [string]: Color3 } = { Collector = C.aqua, Backpack = C.orange, Range = C.pink, Speed = C.blue }

type Row = { name: TextLabel, effect: TextLabel, buy: TextButton }

function UpgradeController.Start()
	local count = #Game.Upgrades
	local window = UI.modal("Upgrades", "Melhorias", 500, 76 + count * 80 + 72, C.green, "arrowUp")
	local notify = UI.menuButton(1, "arrowUp", "Melhorar", C.green, window.toggle)
	local body = window.body

	local rows: { [string]: Row } = {}
	for i, def in Game.Upgrades do
		local row = UI.frame(body, UDim2.new(1, 0, 0, 72), UDim2.fromOffset(0, (i - 1) * 80), C.card, 14)
		UI.stroke(row, C.line, 1.5)
		local badge = UI.frame(row, UDim2.fromOffset(56, 56), UDim2.fromOffset(8, 8), TINTS[def.Id] or C.blue, 14)
		UI.shade(badge)
		UI.stroke(badge, C.ink, 2)
		UI.icon(badge, ICONS[def.Id] or "star", 40, C.white, TINTS[def.Id] or C.blue, UDim2.fromScale(0.5, 0.5)).AnchorPoint =
			Vector2.new(0.5, 0.5)
		local name = UI.label(row, UDim2.new(1, -212, 0, 24), UDim2.fromOffset(76, 12), 19, C.ink, UI.Title)
		name.TextXAlignment = Enum.TextXAlignment.Left
		UI.fitText(name, 14)
		local effect = UI.label(row, UDim2.new(1, -212, 0, 20), UDim2.fromOffset(76, 40), 13, C.muted)
		effect.TextXAlignment = Enum.TextXAlignment.Left
		UI.fitText(effect, 11)
		local buy
		buy = UI.button(row, UDim2.fromOffset(120, 48), UDim2.new(1, -130, 0, 12), C.gray, function()
			UI.pulse(row)
			UI.flash(buy)
			Net.FireServer("BuyUpgrade", def.Id)
		end)
		buy.TextSize = 18
		UI.fitText(buy, 12)
		rows[def.Id] = { name = name, effect = effect, buy = buy }
	end

	local state: any = nil
	local confirming = false
	local rebirth: TextButton
	local lockIcon: Frame
	local sparkleIcon: Frame
	local function renderRebirth()
		if not state then
			return
		end
		local needed = Rules.rebirthPhase(state.rebirths)
		local ready = state.phase >= needed
		lockIcon.Visible = not ready
		sparkleIcon.Visible = ready
		-- o que o PRÓXIMO rebirth desbloqueia (v0.18.0): cada rebirth dá algo novo,
		-- além dos +50%/+25%
		local preview = table.clone(state)
		preview.rebirths = state.rebirths + 1
		local unlocks = Rules.rebirthUnlocks(preview)
		local descriptions = {}
		for _, u in unlocks do
			table.insert(descriptions, u.Description)
		end
		local unlockText = if #descriptions > 0 then " · " .. table.concat(descriptions, " · ") else ""
		if not ready then
			rebirth.Text = string.format("Rebirth libera na fase %d%s", needed, unlockText)
			rebirth.BackgroundColor3 = C.gray
		elseif confirming then
			rebirth.Text = "Zera moedas e melhorias. Toque de novo!"
			rebirth.BackgroundColor3 = C.purple
		else
			rebirth.Text = string.format("REBIRTH  (+%d%% moedas%s)", Game.Rebirth.ValueBonus * 100, unlockText)
			rebirth.BackgroundColor3 = C.purple
		end
	end
	rebirth = UI.button(body, UDim2.new(1, 0, 0, 56), UDim2.new(0, 0, 1, -58), C.gray, function()
		if not state or state.phase < Rules.rebirthPhase(state.rebirths) then
			return
		end
		if confirming then
			confirming = false
			Net.FireServer("Rebirth")
		else
			confirming = true
			task.delay(3, function()
				confirming = false
				renderRebirth()
			end)
		end
		renderRebirth()
	end)
	rebirth.TextSize = 18
	UI.fitText(rebirth, 13)
	lockIcon = UI.attachIcon(rebirth, "lock", 24, C.white, C.gray)
	sparkleIcon = UI.attachIcon(rebirth, "sparkle", 24, C.white, C.purple)
	lockIcon.Visible = true
	sparkleIcon.Visible = false

	Net.OnClientEvent("State", function(s: any)
		state = s
		local affordable = false
		for _, def in Game.Upgrades do
			local level = s.upgrades[def.Id] or 0
			local cost = Rules.upgradeCost(def.Id, level)
			local row = rows[def.Id]
			local stat = s.stats[def.Id]
			row.name.Text = string.format("%s · Nv %d", def.Name, level)
			row.effect.Text = string.format("%g %s", math.floor(stat * 10) / 10, def.Description)
			row.buy.Text = if cost then "$ " .. Format.compact(cost) else "MÁX"
			local can = cost ~= nil and s.coins >= cost
			UI.setAfford(row.buy, can, C.green)
			affordable = affordable or can
		end
		notify(affordable)
		renderRebirth()
	end)
end

return UpgradeController

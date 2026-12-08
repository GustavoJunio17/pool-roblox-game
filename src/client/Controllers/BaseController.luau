--!strict
-- Janela da base: construir e melhorar, escolher a cor do piso e ir até lá.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Game = require(ReplicatedStorage.Shared.Config.Game)
local Net = require(ReplicatedStorage.Shared.Net)
local BaseProgress = require(ReplicatedStorage.Shared.Logic.BaseProgress)
local Format = require(ReplicatedStorage.Shared.Util.NumberFormat)
local UI = require(script.Parent.Parent.Lib.UI)

local BaseController = {}

local C = UI.Colors

type Row = { name: TextLabel, effect: TextLabel, buy: TextButton }

-- O botão de construir só aparece na própria base (o servidor também confere).
local function ownPromptsOnly()
	local bases = workspace:WaitForChild("Bases")
	while true do
		for _, base in bases:GetChildren() do
			local mine = base:GetAttribute("OwnerId") == Players.LocalPlayer.UserId
			for _, item in base:GetDescendants() do
				if item:IsA("ProximityPrompt") then
					item.MaxActivationDistance = if mine then 9 else 0
				end
			end
		end
		task.wait(2)
	end
end

function BaseController.Start()
	task.spawn(ownPromptsOnly)
	local window = UI.modal("Base", "🏠 Minha base", 560, 480, C.blue)
	local notify = UI.menuButton(4, "🏠", "Base", C.blue, window.toggle)
	local body = window.body

	local go = UI.button(body, UDim2.fromOffset(150, 40), UDim2.fromOffset(2, 2), C.green, function()
		window.close()
		Net.FireServer("GoBase")
	end)
	go.Text = "Ir para a base"
	go.TextSize = 16

	local swatches: { UIStroke } = {}
	local label = UI.label(body, UDim2.fromOffset(48, 40), UDim2.fromOffset(162, 2), 14, C.ink, UI.Title)
	label.Text = "Piso:"

	for i, color in Game.Base.Colors do
		local swatch = UI.button(body, UDim2.fromOffset(30, 30), UDim2.fromOffset(208 + (i - 1) * 39, 7),
			Color3.fromRGB(color[1], color[2], color[3]), function()
				Net.FireServer("SetBaseColor", i)
			end)
		local stroke = swatch:FindFirstChildOfClass("UIStroke")
		if stroke then
			swatches[i] = stroke
		end
	end

	-- progresso da base: quanto falta para o próximo enfeite do quintal
	local bar = UI.frame(body, UDim2.new(1, 0, 0, 28), UDim2.fromOffset(0, 50), C.card, 10)
	UI.stroke(bar, C.ink, 2)
	local fill = UI.frame(bar, UDim2.fromScale(0, 1), UDim2.new(), C.green, 10)
	local progressText = UI.label(bar, UDim2.fromScale(1, 1), UDim2.new(), 13, C.ink, UI.Title)
	progressText.ZIndex = 2

	local list = UI.scroll(body, UDim2.new(1, 0, 1, -86), UDim2.fromOffset(0, 86))
	local rows: { [string]: Row } = {}
	for i, def in Game.Base.Buildings do
		local row = UI.frame(list, UDim2.new(1, 0, 0, 72), UDim2.new(), C.card, 14)
		row.LayoutOrder = i
		local badge = UI.frame(row, UDim2.fromOffset(54, 54), UDim2.fromOffset(9, 9), C.blue, 14)
		UI.shade(badge)
		UI.stroke(badge, C.ink, 2)
		UI.label(badge, UDim2.fromScale(1, 1), UDim2.new(), 30).Text = def.Icon
		local name = UI.label(row, UDim2.new(1, -206, 0, 24), UDim2.fromOffset(74, 10), 18, C.ink, UI.Title)
		name.TextXAlignment = Enum.TextXAlignment.Left
		local effect = UI.label(row, UDim2.new(1, -206, 0, 32), UDim2.fromOffset(74, 34), 12, C.muted)
		effect.TextXAlignment = Enum.TextXAlignment.Left
		effect.TextWrapped = true
		local buy = UI.button(row, UDim2.fromOffset(112, 46), UDim2.new(1, -122, 0, 13), C.gray, function()
			Net.FireServer("UpgradeBuilding", def.Id)
		end)
		buy.TextSize = 16
		rows[def.Id] = { name = name, effect = effect, buy = buy }
	end

	Net.OnClientEvent("State", function(s: any)
		local affordable = false
		for _, def in Game.Base.Buildings do
			local level = s.buildings[def.Id] or 0
			local cost = def.Costs[level + 1]
			local row = rows[def.Id]
			row.name.Text = string.format("%s · %s", def.Name, if level > 0 then "Nv " .. level else "não construído")
			local text = string.format(def.Text, def.Values[math.max(level, 1)])
			if level > 0 and cost then
				text ..= string.format("  →  próximo: %g", def.Values[level + 1])
			end
			row.effect.Text = text
			row.buy.Text = if cost then "$ " .. Format.compact(cost) else "MÁX"
			local can = cost ~= nil and s.coins >= cost
			row.buy.BackgroundColor3 = if can then C.green else C.gray
			affordable = affordable or can
		end
		notify(affordable)
		local progress = BaseProgress.get(Game, s.buildings)
		fill.Size = UDim2.fromScale(progress.total / progress.max, 1)
		fill.Visible = progress.total > 0
		local upcoming = progress.next
		progressText.Text = if upcoming
			then string.format("Base %d/%d · %s em %d nível(is)", progress.total, progress.max, upcoming.Name, upcoming.Levels - progress.total)
			else string.format("Base %d/%d · completa! 👑", progress.total, progress.max)
		for i, stroke in swatches do
			stroke.Color = if i == s.baseColor then C.green else C.ink
			stroke.Thickness = if i == s.baseColor then 5 else 2.5
		end
	end)
end

return BaseController

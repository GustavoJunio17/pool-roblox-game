--!strict
-- Efeitos de comemoração: confete e números que sobem. Só visual, só no próprio jogador.

local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Rules = require(ReplicatedStorage.Shared.Logic.Rules)
local Net = require(ReplicatedStorage.Shared.Net)
local Format = require(ReplicatedStorage.Shared.Util.NumberFormat)

local EffectsController = {}

local function root(): BasePart?
	local character = Players.LocalPlayer.Character
	return character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
end

local function burst(color: Color3, amount: number, speed: number)
	local base = root()
	if not base then
		return
	end
	local emitter = Instance.new("ParticleEmitter")
	emitter.Enabled = false
	emitter.Color = ColorSequence.new(color, Color3.new(1, 1, 1))
	emitter.Size = NumberSequence.new(0.6, 0)
	emitter.Lifetime = NumberRange.new(0.6, 1.2)
	emitter.Speed = NumberRange.new(speed * 0.5, speed)
	emitter.SpreadAngle = Vector2.new(180, 180)
	emitter.Acceleration = Vector3.new(0, -20, 0)
	emitter.LightEmission = 0.6
	emitter.Parent = base
	emitter:Emit(amount)
	Debris:AddItem(emitter, 2)
end

local function floating(text: string, color: Color3)
	local base = root()
	if not base then
		return
	end
	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromOffset(240, 46)
	gui.StudsOffset = Vector3.new(0, 3, 0)
	gui.AlwaysOnTop = true
	gui.Adornee = base
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.FredokaOne
	label.TextScaled = true
	label.TextColor3 = color
	label.TextStrokeTransparency = 0
	label.Text = text
	label.Parent = gui
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	TweenService:Create(gui, TweenInfo.new(1.2, Enum.EasingStyle.Quad), { StudsOffset = Vector3.new(0, 8, 0) }):Play()
	Debris:AddItem(gui, 1.3)
end

function EffectsController.Start()
	Net.OnClientEvent("Notice", function(kind: string, amount: any)
		local gold = Color3.fromRGB(255, 215, 50)
		if kind == "Rare" then
			local rare = Rules.rareKind(amount.kind)
			local color = Color3.fromRGB(rare.Color[1], rare.Color[2], rare.Color[3])
			local prize = if amount.gems > 0 then "+" .. amount.gems .. " gema(s)" else "+$ " .. Format.compact(amount.coins)
			floating(rare.Name .. "! " .. prize, color)
			burst(color, 40, 20)
		elseif kind == "Hatched" then
			floating(string.format("%s (%s)!", amount.id, amount.rarity), Color3.fromRGB(255, 150, 220))
			burst(Color3.fromRGB(255, 150, 220), 80, 30)
		elseif kind == "Bank" then
			floating("+$ " .. Format.compact(amount), gold)
			burst(gold, 50, 22)
		elseif kind == "Built" then
			floating("CONSTRUÍDO!", Color3.fromRGB(90, 200, 255))
			burst(Color3.fromRGB(90, 200, 255), 60, 28)
		elseif kind == "Fused" then
			floating("FUSÃO!", gold)
			burst(gold, 100, 32)
		elseif kind == "Daily" or kind == "Mission" then
			floating("+" .. amount .. " 💎", Color3.fromRGB(90, 220, 255))
			burst(Color3.fromRGB(90, 220, 255), 50, 24)
		elseif kind == "Sold" then
			floating("+$ " .. Format.compact(amount or 0), gold)
			burst(gold, 30, 18)
		elseif kind == "Bought" then
			burst(Color3.fromRGB(80, 230, 120), 20, 12)
		elseif kind == "Cleared" then
			floating("FASE COMPLETA!", Color3.fromRGB(90, 220, 255))
			for i = 0, 3 do
				task.delay(i * 0.25, burst, Color3.fromHSV(i / 4, 0.8, 1), 60, 35)
			end
		elseif kind == "Rebirth" then
			floating("REBIRTH!", Color3.fromRGB(230, 90, 255))
			burst(Color3.fromRGB(230, 90, 255), 120, 40)
		end
	end)
end

return EffectsController

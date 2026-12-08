--!strict
-- Efeitos de comemoração: confete e números que sobem. Quase tudo só no próprio jogador;
-- o burst de limpar piscina aceita também outro jogador ou um ponto no mundo.

local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Rules = require(ReplicatedStorage.Shared.Logic.Rules)
local Net = require(ReplicatedStorage.Shared.Net)
local Format = require(ReplicatedStorage.Shared.Util.NumberFormat)

local EffectsController = {}

-- Celular (só toque) fica com menos partículas, mesmo padrão do PoolController.
-- Efeitos longe da câmera também rodam reduzidos: nada em full detail por jogador distante.
local DETAILED = not (UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled)
local MOBILE_PARTICLE_SCALE = 0.4 -- fração de partículas mantida no celular
local FAR_DISTANCE = 80 -- além disso, efeitos de outros jogadores rodam reduzidos
local FAR_PARTICLE_SCALE = 0.4

-- Cor do brilho da estátua por raridade.
local RARITY_COLORS: { [string]: Color3 } = {
	Comum = Color3.fromRGB(220, 255, 220), -- branco/verde
	Raro = Color3.fromRGB(60, 150, 255), -- azul
	["Épico"] = Color3.fromRGB(180, 90, 255), -- roxo
	["Lendário"] = Color3.fromRGB(255, 205, 40), -- dourado
}
-- A estátua tem 3 níveis; o nível vira a raridade do brilho (o Lendário fica reservado).
local STATUE_RARITY_BY_LEVEL = { "Comum", "Raro", "Épico" }

local function root(): BasePart?
	local character = Players.LocalPlayer.Character
	return character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
end

-- Âncora invisível para soltar partículas num ponto do mundo (efeito de outro jogador).
local function anchorAt(position: Vector3): BasePart
	local part = Instance.new("Part")
	part.Anchored = true
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	part.CastShadow = false
	part.Transparency = 1
	part.Size = Vector3.one
	part.CFrame = CFrame.new(position)
	part.Parent = workspace
	Debris:AddItem(part, 2)
	return part
end

-- Fração de partículas mantida para um efeito num ponto: celular e distância reduzem.
local function scaleFor(position: Vector3): number
	local scale = if DETAILED then 1 else MOBILE_PARTICLE_SCALE
	local camera = workspace.CurrentCamera
	if camera and (camera.CFrame.Position - position).Magnitude > FAR_DISTANCE then
		scale *= FAR_PARTICLE_SCALE
	end
	return scale
end

local function burstAt(color: Color3, amount: number, speed: number, position: Vector3?)
	local base = root()
	local anchor: Instance
	if position then
		anchor = anchorAt(position)
	else
		if not base then
			return
		end
		anchor = base
		position = base.Position
	end
	local scaled = math.max(1, math.floor(amount * scaleFor(position)))
	local emitter = Instance.new("ParticleEmitter")
	emitter.Enabled = false
	emitter.Color = ColorSequence.new(color, Color3.new(1, 1, 1))
	emitter.Size = NumberSequence.new(0.6, 0)
	emitter.Lifetime = NumberRange.new(0.6, 1.2)
	emitter.Speed = NumberRange.new(speed * 0.5, speed)
	emitter.SpreadAngle = Vector2.new(180, 180)
	emitter.Acceleration = Vector3.new(0, -20, 0)
	emitter.LightEmission = 0.6
	emitter.Parent = anchor
	emitter:Emit(scaled)
	Debris:AddItem(emitter, 2)
end

local function burst(color: Color3, amount: number, speed: number)
	burstAt(color, amount, speed, nil)
end

-- Posição do efeito de limpar piscina: jogador, ponto no mundo ou o próprio jogador.
local function clearPosition(playerOrPosition: Player | Vector3?): Vector3?
	if typeof(playerOrPosition) == "Vector3" then
		return playerOrPosition
	elseif typeof(playerOrPosition) == "Instance" and playerOrPosition:IsA("Player") then
		local character = playerOrPosition.Character
		local part = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
		return part and part.Position
	end
	return nil
end

-- Piscina limpa: chuva de confete colorida no jogador (ou no ponto dado).
function EffectsController.burstClear(playerOrPosition: Player | Vector3?)
	local position = clearPosition(playerOrPosition)
	for i = 0, 3 do
		task.delay(i * 0.25, burstAt, Color3.fromHSV(i / 4, 0.8, 1), 60, 35, position)
	end
	if playerOrPosition == nil or playerOrPosition == Players.LocalPlayer then
		floating("FASE COMPLETA!", Color3.fromRGB(90, 220, 255))
	end
end

-- Estátua ganha: brilho na cor da raridade (Comum branco/verde, Raro azul, Épico roxo,
-- Lendário dourado) com um toque de ouro por cima.
function EffectsController.burstStatue(rarity: string)
	local color = RARITY_COLORS[rarity] or RARITY_COLORS.Comum
	floating("ESTÁTUA " .. string.upper(rarity) .. "!", color)
	burst(color, 100, 32)
	burst(Color3.fromRGB(255, 215, 50), 40, 24)
end

-- Fusão de pet: explosão dourada.
function EffectsController.burstFuse()
	floating("FUSÃO!", Color3.fromRGB(255, 215, 50))
	burst(Color3.fromRGB(255, 215, 50), 100, 32)
end

-- Medalha de tempo ganha: explosão dourada.
function EffectsController.burstMedal()
	floating("MEDALHA!", Color3.fromRGB(255, 215, 50))
	burst(Color3.fromRGB(255, 215, 50), 80, 30)
end

-- Item raro coletado (versão genérica, sem o tipo do raro): brilho verde-água.
function EffectsController.burstRare()
	floating("RARO!", Color3.fromRGB(60, 255, 200))
	burst(Color3.fromRGB(60, 255, 200), 40, 20)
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
			if amount.name == "Estátua do Sugador" then
				EffectsController.burstStatue(STATUE_RARITY_BY_LEVEL[amount.level] or "Comum")
			else
				floating("CONSTRUÍDO!", Color3.fromRGB(90, 200, 255))
				burst(Color3.fromRGB(90, 200, 255), 60, 28)
			end
		elseif kind == "Fused" then
			EffectsController.burstFuse()
		elseif kind == "Medal" then
			-- o servidor avisa todo mundo; só quem ganhou vê o burst da medalha
			if type(amount) == "table" and amount.name == Players.LocalPlayer.Name then
				EffectsController.burstMedal()
			end
		elseif kind == "Daily" or kind == "Mission" then
			floating("+" .. amount .. " 💎", Color3.fromRGB(90, 220, 255))
			burst(Color3.fromRGB(90, 220, 255), 50, 24)
		elseif kind == "Sold" then
			floating("+$ " .. Format.compact(amount or 0), gold)
			burst(gold, 30, 18)
		elseif kind == "Bought" then
			burst(Color3.fromRGB(80, 230, 120), 20, 12)
		elseif kind == "Cleared" then
			EffectsController.burstClear()
		elseif kind == "Rebirth" then
			floating("REBIRTH!", Color3.fromRGB(230, 90, 255))
			burst(Color3.fromRGB(230, 90, 255), 120, 40)
		end
	end)
end

return EffectsController

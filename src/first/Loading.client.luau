--!strict
-- Tela de carregamento animada. Roda antes de tudo (ReplicatedFirst), por isso não depende de nenhum
-- outro módulo. Some quando o jogo carregou e o primeiro estado chegou do servidor.

local Players = game:GetService("Players")
local ReplicatedFirst = game:GetService("ReplicatedFirst")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local MINIMUM = 3.5 -- segundos na tela, para não piscar
local TIMEOUT = 25

local player = Players.LocalPlayer
local WHITE = Color3.new(1, 1, 1)
local BALLS = {
	Color3.fromRGB(255, 80, 80),
	Color3.fromRGB(255, 200, 40),
	Color3.fromRGB(70, 205, 95),
	Color3.fromRGB(60, 150, 255),
	Color3.fromRGB(180, 90, 255),
}
local TIPS = {
	"Ande na piscina: o sugador puxa sozinho",
	"Mochila cheia? Venda na barraca",
	"Limpe a piscina inteira para passar de fase",
	"Procure as gemas para abrir ovos de pets",
	"Suba a escada do toboágua e escorregue",
}

local gui = Instance.new("ScreenGui")
gui.Name = "Loading"
gui.IgnoreGuiInset = true
gui.ResetOnSpawn = false
gui.DisplayOrder = 100

local root = Instance.new("CanvasGroup")
root.Size = UDim2.fromScale(1, 1)
root.BackgroundColor3 = WHITE
root.BorderSizePixel = 0
root.Parent = gui

local gradient = Instance.new("UIGradient")
gradient.Rotation = 90
gradient.Color = ColorSequence.new(Color3.fromRGB(70, 185, 245), Color3.fromRGB(25, 60, 150))
gradient.Parent = root

local function round(target: GuiObject)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(1, 0)
	corner.Parent = target
end

local function circle(parent: Instance, size: number, color: Color3, transparency: number): Frame
	local f = Instance.new("Frame")
	f.AnchorPoint = Vector2.new(0.5, 0.5)
	f.Size = UDim2.fromOffset(size, size)
	f.BackgroundColor3 = color
	f.BackgroundTransparency = transparency
	f.BorderSizePixel = 0
	f.Parent = parent
	round(f)
	return f
end

-- bolinhas subindo ao fundo
type Floating = { frame: Frame, x: number, speed: number, phase: number }
local rng = Random.new()
local floating: { Floating } = {}
for i = 1, 36 do
	local size = rng:NextInteger(26, 90)
	local ball = circle(root, size, BALLS[(i - 1) % #BALLS + 1], 0.15)
	local shine = circle(ball, math.floor(size * 0.24), WHITE, 0.3)
	shine.Position = UDim2.fromScale(0.34, 0.3)
	table.insert(floating, { frame = ball, x = rng:NextNumber(), speed = rng:NextNumber(0.05, 0.14), phase = rng:NextNumber() })
end

local function label(text: string, y: number, height: number, textSize: number, color: Color3): TextLabel
	local t = Instance.new("TextLabel")
	t.AnchorPoint = Vector2.new(0.5, 0.5)
	t.Position = UDim2.fromScale(0.5, y)
	t.Size = UDim2.new(0.9, 0, 0, height)
	t.BackgroundTransparency = 1
	t.Font = Enum.Font.FredokaOne
	t.TextSize = textSize
	t.TextColor3 = color
	t.Text = text
	t.Parent = root
	local stroke = Instance.new("UIStroke")
	stroke.Color = Color3.fromRGB(20, 40, 100)
	stroke.Thickness = 3
	stroke.Parent = t
	return t
end

local title = label("POOL", 0.4, 150, 100, Color3.fromRGB(255, 205, 55))
title.TextScaled = true
local pulse = Instance.new("UIScale")
pulse.Parent = title

local track = Instance.new("Frame")
track.AnchorPoint = Vector2.new(0.5, 0.5)
track.Position = UDim2.fromScale(0.5, 0.68)
track.Size = UDim2.new(0.4, 0, 0, 18)
track.BackgroundColor3 = Color3.fromRGB(18, 30, 80)
track.BorderSizePixel = 0
track.Parent = root
round(track)
local fill = Instance.new("Frame")
fill.Size = UDim2.fromScale(0.04, 1)
fill.BackgroundColor3 = Color3.fromRGB(255, 205, 55)
fill.BorderSizePixel = 0
fill.Parent = track
round(fill)

local status = label("Enchendo a piscina...", 0.74, 28, 22, WHITE)
local tip = label(TIPS[1], 0.9, 28, 18, Color3.fromRGB(215, 235, 255))
tip.TextWrapped = true

gui.Parent = player:WaitForChild("PlayerGui")
ReplicatedFirst:RemoveDefaultLoadingScreen()

local started = os.clock()
local animation = RunService.RenderStepped:Connect(function()
	local t = os.clock() - started
	for _, ball in floating do
		local rise = (ball.phase + t * ball.speed) % 1
		ball.frame.Position = UDim2.fromScale(ball.x + math.sin(t * 1.4 + ball.phase * 6) * 0.02, 1.1 - rise * 1.2)
	end
	pulse.Scale = 1 + math.sin(t * 3) * 0.04
	title.Rotation = math.sin(t * 2) * 2
	tip.Text = TIPS[math.floor(t / 2.2) % #TIPS + 1]
end)

local function ready(): boolean
	return game:IsLoaded() and player:GetAttribute("Ready") == true
end

while os.clock() - started < MINIMUM or (not ready() and os.clock() - started < TIMEOUT) do
	-- a barra anda até perto do fim e só completa quando está tudo pronto
	local progress = math.min(0.92, (os.clock() - started) / MINIMUM * 0.85)
	fill.Size = UDim2.fromScale(math.max(0.04, progress), 1)
	task.wait(0.1)
end

status.Text = "Pronto!"
TweenService:Create(fill, TweenInfo.new(0.3), { Size = UDim2.fromScale(1, 1) }):Play()
task.wait(0.5)
local fade = TweenService:Create(root, TweenInfo.new(0.6), { GroupTransparency = 1 })
fade:Play()
fade.Completed:Wait()
animation:Disconnect()
gui:Destroy()

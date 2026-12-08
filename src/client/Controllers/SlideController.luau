--!strict
-- Escorregar no toboágua. O personagem pertence ao próprio cliente, então é aqui que ele é conduzido
-- pelo caminho: ganha velocidade na descida, sai voando para a bacia e pode pular fora no meio.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Game = require(ReplicatedStorage.Shared.Config.Game)
local Slide = require(ReplicatedStorage.Shared.Logic.Slide)

local SlideController = {}

local START_SPEED = 16
local MAX_SPEED = 55
local ACCELERATION = 22 -- studs por segundo, a cada segundo
local HEIGHT = 2.2 -- do chão do toboágua ao centro do personagem sentado

local spec: Slide.Spec = Game.World.Slide
local player = Players.LocalPlayer

local travelled: number? = nil -- studs já percorridos; nil = não está escorregando
local speed = 0
local cooldown = 0
local spray: ParticleEmitter? = nil

local function parts(): (Humanoid?, BasePart?)
	local character = player.Character
	if not character then
		return nil, nil
	end
	return character:FindFirstChildOfClass("Humanoid"), character:FindFirstChild("HumanoidRootPart") :: BasePart?
end

local function pathPoint(t: number): Vector3
	local x, y, z = Slide.point(spec, t)
	return Vector3.new(x, y + HEIGHT, z)
end

local function direction(t: number): Vector3
	return (pathPoint(math.min(1, t + 0.005)) - pathPoint(math.max(0, t - 0.005))).Unit
end

local function stop(launch: Vector3?)
	travelled = nil
	cooldown = os.clock() + 1.5
	if spray then
		spray:Destroy()
		spray = nil
	end
	local humanoid, root = parts()
	if humanoid then
		humanoid.Sit = false
	end
	if root and launch then
		root.AssemblyLinearVelocity = launch
	end
end

local function begin(t: number, humanoid: Humanoid, root: BasePart)
	travelled = t * Slide.length(spec)
	speed = math.max(START_SPEED, root.AssemblyLinearVelocity.Magnitude)
	humanoid.Sit = true
	local water = Instance.new("ParticleEmitter")
	water.Color = ColorSequence.new(Color3.fromRGB(190, 235, 255))
	water.Size = NumberSequence.new(0.6, 0)
	water.Transparency = NumberSequence.new(0.2, 1)
	water.Lifetime = NumberRange.new(0.3, 0.6)
	water.Rate = 60
	water.Speed = NumberRange.new(6, 12)
	water.SpreadAngle = Vector2.new(50, 50)
	water.Parent = root
	spray = water
end

function SlideController.Start()
	UserInputService.JumpRequest:Connect(function()
		if travelled then
			local _, root = parts()
			stop(if root then root.AssemblyLinearVelocity + Vector3.new(0, 35, 0) else nil)
		end
	end)

	RunService.Heartbeat:Connect(function(dt: number)
		local humanoid, root = parts()
		if not humanoid or not root or humanoid.Health <= 0 then
			if travelled then
				stop(nil)
			end
			return
		end

		local distance = travelled
		if not distance then
			local flat = Vector2.new(root.Position.X - spec.X, root.Position.Z - spec.Z).Magnitude
			if os.clock() < cooldown or math.abs(flat - spec.Radius) > 3 then
				return
			end
			local t = Slide.locate(spec, root.Position.X, root.Position.Y, root.Position.Z)
			if t and t < 0.92 then
				begin(t, humanoid, root)
			end
			return
		end

		speed = math.min(MAX_SPEED, speed + ACCELERATION * dt)
		distance += speed * dt
		travelled = distance
		local t = distance / Slide.length(spec)
		if t >= 1 then
			stop(direction(1) * speed + Vector3.new(0, 22, 0))
			return
		end
		local position = pathPoint(t)
		local forward = direction(t)
		root.CFrame = CFrame.lookAt(position, position + forward) * CFrame.Angles(math.rad(12), 0, 0)
		root.AssemblyLinearVelocity = forward * speed
		root.AssemblyAngularVelocity = Vector3.zero
		humanoid.Sit = true
	end)
end

return SlideController

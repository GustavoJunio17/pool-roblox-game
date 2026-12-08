--!strict
-- O sugador: bocal na mão, mangueira até a mochila, redemoinho de ar enquanto suga e os itens
-- entrando em espiral pelo bocal e viajando pela mangueira. Só visual, desenhado para todos os
-- jogadores a partir dos atributos "Sucking" e "VacuumLevel" que o servidor põe em cada um.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Game = require(ReplicatedStorage.Shared.Config.Game)
local Shapes = require(script.Parent.Parent.Lib.Shapes)

local VacuumController = {}

local HOSE_PARTS = 12
local STREAKS = 14
local FLIGHT = 0.32 -- segundos do item até o bocal
local GULP = 0.28 -- segundos do bocal até a mochila
local HOLD = 0.5 -- quanto o redemoinho continua depois da última sugada
local VIEW_DISTANCE = 160

-- cores do visual comprado na loja
local function skinColors(id: string): (Color3, Color3)
	for _, item in Game.Cosmetics do
		if item.Id == id and item.Slot == "Skin" then
			return Color3.fromRGB(item.Body[1], item.Body[2], item.Body[3]), Color3.fromRGB(item.Hose[1], item.Hose[2], item.Hose[3])
		end
	end
	return Color3.fromRGB(190, 195, 205), Color3.fromRGB(45, 50, 65)
end
-- cor do anel do bocal conforme o nível do Coletor (uma faixa a cada 10 níveis)
local TIERS = {
	Color3.fromRGB(255, 150, 30),
	Color3.fromRGB(70, 200, 90),
	Color3.fromRGB(60, 150, 255),
	Color3.fromRGB(180, 90, 255),
	Color3.fromRGB(255, 205, 40),
}

type Gulp = { age: number, color: Color3 }
type Piece = { part: BasePart, offset: CFrame }
type Rig = {
	folder: Folder,
	nozzle: { Piece },
	accents: { BasePart },
	hose: { BasePart },
	streaks: { BasePart },
	gulps: { Gulp },
	mouth: CFrame, -- boca do sugador no mundo; -Z aponta para fora
	activeUntil: number,
	level: number,
	skin: string,
	body: Color3,
	tube: Color3,
}
type Extra = { part: BasePart, offset: CFrame, size: Vector3 }
type Flight = { part: BasePart, size: Vector3, from: CFrame, extras: { Extra }, rig: Rig, age: number, spin: number }

local rigs: { [Player]: Rig } = {}
local flights: { Flight } = {}
local root3: Folder

-- Peças do bocal em coordenadas locais: origem na empunhadura, -Z para a boca.
local function buildNozzle(rig: Rig, scale: number)
	for _, piece in rig.nozzle do
		piece.part:Destroy()
	end
	table.clear(rig.nozzle)
	table.clear(rig.accents)
	local METAL, HOSE = rig.body, rig.tube

	local forward = CFrame.Angles(math.rad(-90), 0, 0) -- deita os discos ao longo do eixo Z
	local function add(part: BasePart)
		part.CastShadow = true
		table.insert(rig.nozzle, { part = part, offset = part.CFrame })
	end
	local function tube(diameter: number, length: number, z: number, color: Color3, material: Enum.Material?): Part
		local part = Shapes.disc(rig.folder, diameter * scale, length * scale, CFrame.new(0, 0, z * scale) * forward, color, material)
		add(part)
		return part
	end

	tube(0.42, 0.5, 0.45, HOSE) -- encaixe da mangueira
	tube(0.62, 0.9, -0.1, METAL, Enum.Material.Metal) -- motor
	table.insert(rig.accents, tube(0.72, 0.16, 0.2, TIERS[1]))
	table.insert(rig.accents, tube(0.72, 0.16, -0.4, TIERS[1]))
	tube(0.36, 0.7, -0.85, HOSE) -- pescoço
	tube(0.7, 0.2, -1.25, METAL, Enum.Material.Metal) -- boca em funil
	tube(0.98, 0.2, -1.43, METAL, Enum.Material.Metal)
	table.insert(rig.accents, tube(1.3, 0.14, -1.58, TIERS[1]))
	tube(1.05, 0.02, -1.66, Color3.fromRGB(10, 10, 15)) -- fundo escuro da boca
	-- empunhadura
	add(Shapes.block(rig.folder, Vector3.new(0.18, 0.55, 0.22) * scale, CFrame.new(0, -0.45 * scale, 0.05 * scale), HOSE))
	add(Shapes.ball(rig.folder, 0.16 * scale, CFrame.new(0, 0.36 * scale, -0.1 * scale), Color3.fromRGB(90, 255, 160), Enum.Material.Neon))
end

local function scaleFor(level: number): number
	return 1 + math.min(level, 49) / 100
end

local function createRig(player: Player): Rig
	local folder = Instance.new("Folder")
	folder.Name = player.Name
	folder.Parent = root3
	local rig: Rig = {
		folder = folder,
		nozzle = {},
		accents = {},
		hose = {},
		streaks = {},
		gulps = {},
		mouth = CFrame.identity,
		activeUntil = 0,
		level = -1,
		skin = "",
		body = Color3.new(),
		tube = Color3.new(),
	}
	for _ = 1, HOSE_PARTS do
		local part = Shapes.disc(folder, 0.3, 0.3, CFrame.identity, Color3.new())
		table.insert(rig.hose, part)
	end
	for _ = 1, STREAKS do
		local part = Shapes.block(folder, Vector3.new(0.07, 0.07, 0.5), CFrame.identity, Color3.fromRGB(220, 245, 255))
		part.Transparency = 1
		table.insert(rig.streaks, part)
	end
	rigs[player] = rig
	return rig
end

local function removeRig(player: Player)
	local rig = rigs[player]
	if rig then
		rig.folder:Destroy()
		rigs[player] = nil
	end
end

local function bezier(a: Vector3, b: Vector3, c: Vector3, t: number): Vector3
	return a:Lerp(b, t):Lerp(b:Lerp(c, t), t)
end

local function hide(rig: Rig)
	rig.folder.Parent = nil
end

local function update(player: Player, rig: Rig, dt: number, now: number)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local camera = workspace.CurrentCamera
	if not character or not root or not camera or (camera.CFrame.Position - root.Position).Magnitude > VIEW_DISTANCE then
		hide(rig)
		return
	end
	rig.folder.Parent = root3

	if player:GetAttribute("Sucking") then
		rig.activeUntil = now + HOLD
	end
	local active = now < rig.activeUntil

	local level = (player:GetAttribute("VacuumLevel") :: number?) or 0
	local skin = (player:GetAttribute("VacuumSkin") :: string?) or "SkinClassic"
	if level ~= rig.level or skin ~= rig.skin then
		rig.level = level
		rig.skin = skin
		rig.body, rig.tube = skinColors(skin)
		buildNozzle(rig, scaleFor(level))
		local color = TIERS[math.min(#TIERS, level // 10 + 1)]
		for _, part in rig.accents do
			part.Color = color
		end
	end

	-- empunhadura na mão direita (ou ao lado do corpo em avatares R6)
	local hand = character:FindFirstChild("RightHand") :: BasePart?
	local grip = if hand then hand.Position else root.CFrame:PointToWorldSpace(Vector3.new(1.5, -0.6, -0.4))
	local aim = root.CFrame:PointToWorldSpace(Vector3.new(0.6, -3.2, -4.5))
	local shake = if active then Vector3.new(math.noise(now * 25, 0), math.noise(0, now * 25), 0) * 0.12 else Vector3.zero
	local pose = CFrame.lookAt(grip + shake, aim)
	for _, piece in rig.nozzle do
		piece.part.CFrame = pose * piece.offset
	end
	local scale = scaleFor(level)
	rig.mouth = pose * CFrame.new(0, 0, -1.66 * scale)

	-- mangueira: sai do bocal, faz a curva por fora do corpo e entra na mochila
	local bag = character:FindFirstChild("PoolBackpack")
	local port = bag and bag:FindFirstChild("HosePort") :: BasePart?
	local finish = if port then port.Position else root.CFrame:PointToWorldSpace(Vector3.new(0.6, 0, 1))
	local start = pose:PointToWorldSpace(Vector3.new(0, 0, 0.7 * scale))
	local bend = root.CFrame:PointToWorldSpace(Vector3.new(3, -1.4, 0.9))

	for i = #rig.gulps, 1, -1 do
		local gulp = rig.gulps[i]
		gulp.age += dt
		if gulp.age >= GULP then
			table.remove(rig.gulps, i)
		end
	end

	local previous = start
	for i, part in rig.hose do
		local t = i / HOSE_PARTS
		local point = bezier(start, bend, finish, t)
		local diameter = if i % 2 == 0 then 0.34 else 0.28 -- sanfona
		local color = rig.tube
		for _, gulp in rig.gulps do
			local near = 1 - math.abs(gulp.age / GULP - t) * HOSE_PARTS / 2
			if near > 0 then
				diameter += 0.35 * near
				color = gulp.color
			end
		end
		part.Color = color
		Shapes.placeTube(part, previous, point, diameter)
		previous = point
	end

	-- redemoinho de ar convergindo para a boca
	for i, streak in rig.streaks do
		if active then
			local t = (now * 2.4 + i / STREAKS) % 1
			local radius = (1 - t) * 1.7 + 0.15
			local angle = t * 7 + i * 2.4
			local offset = Vector3.new(math.cos(angle) * radius, math.sin(angle) * radius, -(1 - t) * 3.4)
			local position = rig.mouth:PointToWorldSpace(offset)
			streak.CFrame = CFrame.lookAt(position, rig.mouth.Position)
			streak.Transparency = 0.85 - t * 0.5
		else
			streak.Transparency = 1
		end
	end
end

local function updateFlights(dt: number)
	for i = #flights, 1, -1 do
		local flight = flights[i]
		flight.age += dt
		local t = flight.age / FLIGHT
		if t >= 1 or not flight.rig.folder.Parent then
			table.insert(flight.rig.gulps, { age = 0, color = flight.part.Color })
			flight.part:Destroy()
			table.remove(flights, i)
			continue
		end
		-- acelera em direção à boca, girando em espiral e encolhendo
		local pull = t * t
		local mouth = flight.rig.mouth.Position
		local swirl = flight.spin + t * 12
		local radius = (1 - t) * t * 3
		local position = flight.from.Position:Lerp(mouth, pull)
			+ Vector3.new(math.cos(swirl) * radius, math.sin(math.pi * t) * 1.4, math.sin(swirl) * radius)
		local scale = 1 - 0.75 * pull
		local cf = CFrame.new(position) * flight.from.Rotation * CFrame.Angles(swirl * 0.7, swirl, 0)
		flight.part.Size = flight.size * scale
		flight.part.CFrame = cf
		for _, extra in flight.extras do
			extra.part.Size = extra.size * scale
			extra.part.CFrame = cf * (extra.offset.Rotation + extra.offset.Position * scale)
		end
	end
end

-- Chamado pela piscina quando o jogador local recolhe um item que estava desenhado.
function VacuumController.Suck(item: BasePart)
	local rig = rigs[Players.LocalPlayer]
	if not rig or not rig.folder.Parent then
		item:Destroy()
		return
	end
	local extras: { Extra } = {}
	for _, child in item:GetChildren() do
		if child:IsA("BasePart") then
			table.insert(extras, { part = child, offset = item.CFrame:ToObjectSpace(child.CFrame), size = child.Size })
		end
	end
	rig.activeUntil = os.clock() + HOLD
	table.insert(flights, {
		part = item,
		size = item.Size,
		from = item.CFrame,
		extras = extras,
		rig = rig,
		age = 0,
		spin = math.random() * 6,
	})
end

function VacuumController.Init()
	root3 = Instance.new("Folder")
	root3.Name = "Vacuums"
	root3.Parent = workspace
end

function VacuumController.Start()
	Players.PlayerRemoving:Connect(removeRig)
	RunService.RenderStepped:Connect(function(dt: number)
		local now = os.clock()
		for _, player in Players:GetPlayers() do
			update(player, rigs[player] or createRig(player), dt, now)
		end
		updateFlights(dt)
	end)
end

return VacuumController

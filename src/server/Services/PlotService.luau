--!strict
-- Monta o mundo por código (chão, piscinas, áreas de venda) e distribui um terreno por jogador.
-- Nenhuma bolinha é criada aqui: elas são desenhadas no cliente (ver PoolController).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Game = require(ReplicatedStorage.Shared.Config.Game)
local Layout = require(ReplicatedStorage.Shared.Logic.Layout)
local Plots = require(ReplicatedStorage.Shared.Logic.Plots)
local PoolRules = require(ReplicatedStorage.Shared.Logic.PoolRules)
local Scenery = require(script.Parent.Parent.Lib.Scenery)

local PlotService = {}

local alloc = Plots.new(Game.Server.Plots) -- um terreno por jogador; ver Logic/Plots.luau
local spawns: { SpawnLocation } = {}
local signs: { TextLabel } = {}

local RIM = 1 -- borda baixa em volta do buraco
local ENTRANCE = 14
local GROUND = { x = 350, z = 290 } -- meia largura e meio comprimento do gramado
local PLAY = { x = 226, z = 148 } -- até onde vai a cerca

local floors: { Part } = {}
local _, MAX_DEPTH = PoolRules.depth(Game.Pool.MaxBalls, Game.Pool.Cells, Game.Pool.LayerHeight)
local _, BASE_DEPTH = PoolRules.depth(Game.Pool.Sizes[1], Game.Pool.Cells, Game.Pool.LayerHeight)

local function part(parent: Instance, name: string, size: Vector3, position: Vector3, color: Color3): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.Size = size
	p.Position = position
	p.Color = color
	p.Material = Enum.Material.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = parent
	return p
end

local function label(adornee: BasePart, text: string, offset: number, width: number): TextLabel
	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromScale(width, width / 4)
	gui.StudsOffsetWorldSpace = Vector3.new(0, offset, 0)
	gui.MaxDistance = 300
	gui.Parent = adornee
	local t = Instance.new("TextLabel")
	t.Size = UDim2.fromScale(1, 1)
	t.BackgroundTransparency = 1
	t.Font = Enum.Font.FredokaOne
	t.TextScaled = true
	t.TextColor3 = Color3.new(1, 1, 1)
	t.TextStrokeTransparency = 0
	t.Text = text
	t.Parent = gui
	return t
end

local function buildPlot(folder: Folder, index: number)
	local plot = Layout.plot(Game, index)
	local size = Game.Pool.Cells * Game.Pool.CellSize
	local half = size / 2
	local wall = Color3.fromRGB(40, 120, 220)

	local model = Instance.new("Model")
	model.Name = "Plot" .. index
	model.Parent = folder

	-- fundo (desce a cada fase) e paredes do buraco
	floors[index] = part(model, "PoolFloor", Vector3.new(size, 1, size),
		Vector3.new(plot.x, -BASE_DEPTH - 0.5, plot.z), Color3.fromRGB(150, 215, 255))
	local depth = MAX_DEPTH + 2
	local tile = Color3.fromRGB(70, 170, 225)
	for _, dir in { -1, 1 } do
		local sideWall = part(model, "PitSide", Vector3.new(1, depth, size + 2), Vector3.new(plot.x + dir * (half + 0.5), -depth / 2, plot.z), tile)
		local endWall = part(model, "PitEnd", Vector3.new(size, depth, 1), Vector3.new(plot.x, -depth / 2, plot.z + dir * (half + 0.5)), tile)
		sideWall.Material = Enum.Material.Marble
		endWall.Material = Enum.Material.Marble
	end

	-- faixas a cada 5 studs: dá para ver o quanto já desceu
	for mark = 1, math.floor(MAX_DEPTH / 5) do
		local y = -mark * 5
		local color = if mark % 2 == 0 then Color3.fromRGB(245, 247, 250) else Color3.fromRGB(35, 100, 190)
		for _, dir in { -1, 1 } do
			part(model, "Mark", Vector3.new(0.1, 0.5, size), Vector3.new(plot.x + dir * (half - 0.05), y, plot.z), color).CanCollide = false
			part(model, "Mark", Vector3.new(size, 0.5, 0.1), Vector3.new(plot.x, y, plot.z + dir * (half - 0.05)), color).CanCollide = false
		end
	end

	-- luminárias nas paredes para o fundo não ficar escuro
	for y = -9, -MAX_DEPTH, -18 do
		for _, dir in { -1, 1 } do
			local light = part(model, "PitLamp", Vector3.new(0.3, 1.2, 2.4), Vector3.new(plot.x + dir * (half - 0.15), y, plot.z),
				Color3.fromRGB(255, 240, 200))
			light.CanCollide = false
			local glow = Instance.new("PointLight")
			glow.Color = light.Color
			glow.Brightness = 0.9
			glow.Range = 24
			glow.Parent = light
		end
	end

	-- escadas nos cantos para subir do fundo
	for _, cx in { -1, 1 } do
		for _, cz in { -1, 1 } do
			local ladder = Instance.new("TrussPart")
			ladder.Name = "Ladder"
			ladder.Anchored = true
			ladder.Size = Vector3.new(2, MAX_DEPTH + 2, 2)
			ladder.Position = Vector3.new(plot.x + cx * (half - 1), (2 - MAX_DEPTH) / 2, plot.z + cz * (half - 1))
			ladder.Color = Color3.fromRGB(235, 235, 235)
			ladder.Parent = model
		end
	end

	-- borda de mármore com friso azul; a frente tem uma entrada no meio
	local function rim(rimSize: Vector3, x: number, z: number)
		local edge = part(model, "Rim", rimSize, Vector3.new(x, RIM / 2, z), Color3.fromRGB(240, 242, 246))
		edge.Material = Enum.Material.Marble
		part(model, "RimTrim", Vector3.new(rimSize.X + 0.05, 0.25, rimSize.Z + 0.05), Vector3.new(x, RIM - 0.4, z), wall).CanCollide = false
	end
	rim(Vector3.new(size + 2, RIM, 1), plot.x, plot.z - plot.front * (half + 0.5))
	rim(Vector3.new(1, RIM, size), plot.x - half - 0.5, plot.z)
	rim(Vector3.new(1, RIM, size), plot.x + half + 0.5, plot.z)
	local side = (size + 2 - ENTRANCE) / 2
	for _, dir in { -1, 1 } do
		rim(Vector3.new(side, RIM, 1), plot.x + dir * (ENTRANCE / 2 + side / 2), plot.z + plot.front * (half + 0.5))
	end

	local padSize = Game.World.SellPadSize
	local pad = part(model, "SellPad", Vector3.new(padSize, 0.4, padSize),
		Vector3.new(plot.sellX, 0.2, plot.sellZ), Color3.fromRGB(70, 190, 95))
	pad.CanCollide = false
	-- só o contorno brilha: a área inteira em Neon ofuscava
	for _, dir in { -1, 1 } do
		for _, edge in {
			{ size = Vector3.new(0.4, 0.45, padSize), at = Vector3.new(plot.sellX + dir * padSize / 2, 0.22, plot.sellZ) },
			{ size = Vector3.new(padSize, 0.45, 0.4), at = Vector3.new(plot.sellX, 0.22, plot.sellZ + dir * padSize / 2) },
		} do
			local line = part(model, "SellEdge", edge.size, edge.at, Color3.fromRGB(110, 255, 140))
			line.Material = Enum.Material.Neon
			line.CanCollide = false
		end
	end
	label(pad, "VENDER", 13, 8)

	Scenery.deck(model, plot.x, plot.z, plot.front, half, ENTRANCE, plot.sellZ)
	Scenery.stall(model, plot.sellX, plot.sellZ, padSize)
	Scenery.plot(model, index, plot.x, plot.z, plot.front, half)

	local spawn = Instance.new("SpawnLocation")
	spawn.Name = "Spawn"
	spawn.Anchored = true
	spawn.Neutral = true
	spawn.Duration = 0
	spawn.Size = Vector3.new(6, 0.4, 6)
	spawn.Position = Vector3.new(plot.sellX + 12, 0.2, plot.sellZ)
	spawn.Color = Color3.fromRGB(255, 255, 255)
	spawn.Parent = model
	spawns[index] = spawn

	local post = part(model, "SignAnchor", Vector3.new(1, 1, 1), Vector3.new(plot.x, 12, plot.z - plot.front * half), wall)
	post.Transparency = 1
	post.CanCollide = false
	signs[index] = label(post, "Piscina livre", 0, 28)
end

function PlotService.IndexOf(player: Player): number?
	return Plots.indexOf(alloc, player)
end

function PlotService.SetDepth(index: number, depth: number)
	local floor = floors[index]
	floor.Position = Vector3.new(floor.Position.X, -depth - 0.5, floor.Position.Z)
end

-- Gramado em pedaços, deixando um buraco onde fica cada piscina.
local function buildGround(folder: Folder)
	-- o recorte vai até o lado de fora das paredes (1 stud): no mesmo plano, a grama atravessava o azul
	local half = Game.Pool.Cells * Game.Pool.CellSize / 2 + 1
	local perRow = math.ceil(Game.Server.Plots / 2)
	local function slab(x0: number, x1: number, z0: number, z1: number)
		if x1 - x0 > 0.01 and z1 - z0 > 0.01 then
			local p = part(folder, "Ground", Vector3.new(x1 - x0, 4, z1 - z0),
				Vector3.new((x0 + x1) / 2, -2, (z0 + z1) / 2), Color3.fromRGB(100, 180, 75))
			p.Material = Enum.Material.Grass
		end
	end
	local rowZ = Game.World.RowDistance
	slab(-GROUND.x, GROUND.x, -GROUND.z, -rowZ - half)
	slab(-GROUND.x, GROUND.x, -rowZ + half, rowZ - half)
	slab(-GROUND.x, GROUND.x, rowZ + half, GROUND.z)
	for row = 0, 1 do
		local first = row * perRow + 1
		local z = Layout.plot(Game, first).z
		local from = -GROUND.x
		for index = first, first + perRow - 1 do
			local x = Layout.plot(Game, index).x
			slab(from, x - half, z - half, z + half)
			from = x + half
		end
		slab(from, GROUND.x, z - half, z + half)
	end
end

function PlotService.SetSign(index: number, text: string)
	signs[index].Text = text
end

-- Leva o personagem de volta ao ponto de nascimento do próprio terreno.
function PlotService.TeleportHome(player: Player)
	local index = Plots.indexOf(alloc, player)
	local character = player.Character
	if index and character then
		character:PivotTo(spawns[index].CFrame + Vector3.new(0, 4, 0))
	end
end

local function assign(player: Player)
	-- Terreno de quem já saiu do jogo é reaproveitado: a liberação é adiada para o salvamento,
	-- então sem isso quem saísse e entrasse rápido num servidor cheio seria expulso.
	local index = Plots.assign(alloc, player, function(owner: Player)
		return not owner.Parent
	end)
	if not index then
		player:Kick("Servidor cheio. Entre novamente para achar outro.")
		return
	end
	player.RespawnLocation = spawns[index]
	signs[index].Text = player.DisplayName
	-- o personagem pode ter nascido antes de definirmos o RespawnLocation
	if player.Character then
		player.Character:PivotTo(spawns[index].CFrame + Vector3.new(0, 4, 0))
	end
end

local function release(player: Player)
	local index = Plots.indexOf(alloc, player)
	Plots.release(alloc, player)
	-- se o terreno já foi reaproveitado por outro jogador, a placa fica com o nome dele
	if index and alloc.owners[index] == nil then
		signs[index].Text = "Piscina livre"
	end
end

function PlotService.Init()
	local folder = Instance.new("Folder")
	folder.Name = "World"
	folder.Parent = workspace

	Scenery.lighting()
	buildGround(folder)
	Scenery.park(folder, PLAY.x, PLAY.z, Game.World.Slide, Game.World.HallX)
	for index = 1, Game.Server.Plots do
		buildPlot(folder, index)
	end

	Players.PlayerAdded:Connect(assign)
	Players.PlayerRemoving:Connect(function(player: Player)
		-- adiado: os outros serviços ainda consultam o terreno ao salvar
		task.defer(release, player)
	end)
	for _, player in Players:GetPlayers() do
		assign(player)
	end
end

return PlotService

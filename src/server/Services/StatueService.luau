--!strict
-- O Jardim das Estátuas atrás de cada piscina: gramado, caminhos e pedestais com as estátuas
-- do dono. Só desenha; as regras ficam no GameService/GameRules.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Game = require(ReplicatedStorage.Shared.Config.Game)
local Layout = require(ReplicatedStorage.Shared.Logic.Layout)
local Rules = require(ReplicatedStorage.Shared.Logic.Rules)
local StatueGarden = require(script.Parent.Parent.Lib.StatueGarden)

local cfg = Game.Statues

type Garden = {
	folder: Folder,
	garden: StatueGarden.Garden,
	owner: Player?,
	sign: { TextLabel },
}

local gardens: { Garden } = {}

local StatueService = {}

local function plaque(board: BasePart, face: Enum.NormalId): TextLabel
	local gui = Instance.new("SurfaceGui")
	gui.Face = face
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 40
	gui.LightInfluence = 0.3
	gui.Parent = board
	local text = Instance.new("TextLabel")
	text.Position = UDim2.fromScale(0.05, 0.12)
	text.Size = UDim2.fromScale(0.9, 0.76)
	text.BackgroundTransparency = 1
	text.Font = Enum.Font.FredokaOne
	text.TextScaled = true
	text.TextColor3 = Color3.fromRGB(255, 245, 210)
	text.TextStrokeTransparency = 0
	text.TextStrokeColor3 = Color3.fromRGB(80, 45, 20)
	text.Parent = gui
	return text
end

local function build(root: Folder, index: number): Garden
	local folder = Instance.new("Folder")
	folder.Name = "Garden" .. index
	folder.Parent = root
	local plot = Layout.plot(Game, index)
	local turn = CFrame.Angles(0, if plot.front == 1 then 0 else math.pi, 0)
	local function spot(u: number, v: number): CFrame
		local x, z = Layout.gardenSpot(Game, index, u, v)
		return CFrame.new(x, 0, z) * turn
	end
	local garden = StatueGarden.build(folder, spot, cfg.Width, cfg.Depth, cfg.Spots)
	local sign = { plaque(garden.sign, Enum.NormalId.Back), plaque(garden.sign, Enum.NormalId.Front) }
	return { folder = folder, garden = garden, owner = nil, sign = sign }
end

local function clear(garden: Garden)
	garden.owner = nil
	garden.folder:SetAttribute("OwnerId", 0)
	for _, text in garden.sign do
		text.Text = "Jardim livre"
	end
	StatueGarden.update(garden.garden, {}, 0)
end

function StatueService.Update(index: number, player: Player, state: any)
	local garden = gardens[index]
	garden.owner = player
	garden.folder:SetAttribute("OwnerId", player.UserId)
	for _, text in garden.sign do
		text.Text = "Jardim de " .. player.DisplayName
	end
	StatueGarden.update(garden.garden, state.pedestals, Rules.statueSlots(state))
end

function StatueService.Init()
	local root = Instance.new("Folder")
	root.Name = "Gardens"
	root.Parent = workspace
	for index = 1, Game.Server.Plots do
		gardens[index] = build(root, index)
		clear(gardens[index])
	end
	Players.PlayerRemoving:Connect(function(player: Player)
		for _, garden in gardens do
			if garden.owner == player then
				clear(garden)
			end
		end
	end)
end

return StatueService

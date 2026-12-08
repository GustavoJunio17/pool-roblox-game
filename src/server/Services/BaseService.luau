--!strict
-- A base atrás de cada piscina: quintal com caminhos na cor escolhida, um lote por construção (com
-- botão de construir no próprio mapa) e a placa do cofre. Só desenha; as regras ficam no GameService.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Game = require(ReplicatedStorage.Shared.Config.Game)
local Layout = require(ReplicatedStorage.Shared.Logic.Layout)
local BaseProgress = require(ReplicatedStorage.Shared.Logic.BaseProgress)
local NumberFormat = require(ReplicatedStorage.Shared.Util.NumberFormat)
local BaseModels = require(script.Parent.Parent.Lib.BaseModels)
local BaseYard = require(script.Parent.Parent.Lib.BaseYard)

local cfg = Game.Base
local block = BaseModels.block

type Slot = {
	cf: CFrame,
	level: number,
	model: Model?,
	title: TextLabel,
	detail: TextLabel,
	prompt: ProximityPrompt,
}

type Base = {
	folder: Folder,
	yard: BaseYard.Yard,
	at: BaseYard.At,
	stage: number,
	decor: Model?,
	owner: Player?,
	slots: { [string]: Slot },
	bank: TextLabel,
	sign: { TextLabel },
}

local bases: { Base } = {}
local builder: ((Player, string) -> ())? = nil

local BaseService = {}

local function color(rgb: { number }): Color3
	return Color3.fromRGB(rgb[1], rgb[2], rgb[3])
end

local function billboard(adornee: BasePart, height: number, width: number): (TextLabel, TextLabel)
	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromScale(width, width * 0.34)
	gui.StudsOffsetWorldSpace = Vector3.new(0, height, 0)
	gui.MaxDistance = 90
	gui.Parent = adornee
	local function line(y: number, h: number, textColor: Color3): TextLabel
		local t = Instance.new("TextLabel")
		t.Position = UDim2.fromScale(0, y)
		t.Size = UDim2.fromScale(1, h)
		t.BackgroundTransparency = 1
		t.Font = Enum.Font.FredokaOne
		t.TextScaled = true
		t.TextColor3 = textColor
		t.TextStrokeTransparency = 0
		t.Text = ""
		t.Parent = gui
		return t
	end
	return line(0, 0.58, Color3.new(1, 1, 1)), line(0.6, 0.4, Color3.fromRGB(255, 220, 90))
end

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

local function build(root: Folder, index: number): Base
	local folder = Instance.new("Folder")
	folder.Name = "Base" .. index
	folder.Parent = root
	local plot = Layout.plot(Game, index)
	local turn = CFrame.Angles(0, if plot.front == 1 then 0 else math.pi, 0)
	local function spot(u: number, v: number): CFrame
		local x, z = Layout.baseSpot(Game, index, u, v)
		return CFrame.new(x, 0, z) * turn
	end

	local spots = {}
	for _, def in cfg.Buildings do
		table.insert(spots, def.Spot)
	end
	local yard = BaseYard.build(folder, spot, cfg.Width, cfg.Depth, spots, cfg.BankSpot)
	local sign = { plaque(yard.sign, Enum.NormalId.Back), plaque(yard.sign, Enum.NormalId.Front) }

	local slots: { [string]: Slot } = {}
	for _, def in cfg.Buildings do
		local at = spot(def.Spot[1], def.Spot[2])
		local anchor = block(folder, Vector3.new(1, 1, 1), at * CFrame.new(0, 2.5, 4.5), Color3.new(1, 1, 1))
		anchor.Transparency = 1
		local title, detail = billboard(anchor, 3, 10)

		local prompt = Instance.new("ProximityPrompt")
		prompt.HoldDuration = 0.5
		prompt.MaxActivationDistance = 9
		prompt.RequiresLineOfSight = false
		prompt.Enabled = false
		prompt.Parent = anchor
		prompt.Triggered:Connect(function(player: Player)
			local base = bases[index]
			if base.owner == player and builder then
				builder(player, def.Id)
			end
		end)

		slots[def.Id] = { cf = at, level = -1, model = nil, title = title, detail = detail, prompt = prompt }
	end

	local bankAt = spot(cfg.BankSpot[1], cfg.BankSpot[2])
	local pad = block(folder, Vector3.new(7, 0.3, 7), bankAt * CFrame.new(0, 0.4, 0), Color3.fromRGB(255, 205, 55), Enum.Material.Metal)
	local bankTitle, bankDetail = billboard(pad, 3.5, 7)
	bankTitle.Text = "💰 COFRE"

	return { folder = folder, yard = yard, at = spot, stage = 0, decor = nil, owner = nil, slots = slots, bank = bankDetail, sign = sign }
end

-- Quem estava em cima do lote quando a construção apareceu ficaria preso dentro dela.
local function unstick(player: Player?, cf: CFrame)
	local character = if player then player.Character else nil
	if not character then
		return
	end
	local at = cf:PointToObjectSpace(character:GetPivot().Position)
	if math.abs(at.X) < 7 and math.abs(at.Z) < 6 and at.Y < 14 then
		character:PivotTo(cf * CFrame.new(0, 4, 8))
	end
end

local function setLevel(base: Base, id: string, level: number)
	local slot = base.slots[id]
	if slot.level == level then
		return
	end
	slot.level = level
	if slot.model then
		slot.model:Destroy()
	end
	local model = Instance.new("Model")
	model.Name = id
	model.Parent = base.folder
	if level > 0 then
		BaseModels.build(model, id, level, slot.cf)
		unstick(base.owner, slot.cf)
	else
		BaseYard.site(model, slot.cf)
	end
	slot.model = model
end

local function decorate(base: Base, stage: number)
	if base.stage == stage then
		return
	end
	base.stage = stage
	if base.decor then
		base.decor:Destroy()
		base.decor = nil
	end
	if stage > 0 then
		local model = Instance.new("Model")
		model.Name = "Enfeites"
		model.Parent = base.folder
		BaseYard.decorate(model, base.at, cfg.Width, cfg.Depth, stage)
		base.decor = model
	end
end

local function describe(base: Base, state: any?)
	decorate(base, if state then BaseProgress.get(Game, state.buildings).stage else 0)
	for _, def in cfg.Buildings do
		local slot = base.slots[def.Id]
		local level = if state then state.buildings[def.Id] or 0 else 0
		setLevel(base, def.Id, level)
		local cost = def.Costs[level + 1]
		slot.title.Text = def.Icon .. " " .. def.Name .. (if level > 0 then " Nv " .. level else "")
		slot.detail.Text = if cost then NumberFormat.compact(cost) .. " moedas" else "Nível máximo"
		slot.prompt.Enabled = state ~= nil and cost ~= nil
		slot.prompt.ActionText = if level > 0 then "Melhorar" else "Construir"
		slot.prompt.ObjectText = def.Name .. (if cost then " — " .. NumberFormat.compact(cost) else "")
	end
end

local function clear(base: Base)
	base.owner = nil
	base.folder:SetAttribute("OwnerId", 0)
	for _, text in base.sign do
		text.Text = "Base livre"
	end
	base.bank.Text = ""
	BaseYard.paint(base.yard, color(cfg.Colors[1]))
	describe(base, nil)
end

function BaseService.SetBuilder(callback: (Player, string) -> ())
	builder = callback
end

function BaseService.Update(index: number, player: Player, state: any)
	local base = bases[index]
	base.owner = player
	base.folder:SetAttribute("OwnerId", player.UserId)
	for _, text in base.sign do
		text.Text = "Base de " .. player.DisplayName
	end
	BaseYard.paint(base.yard, color(cfg.Colors[state.baseColor] or cfg.Colors[1]))
	describe(base, state)
end

-- Só o texto do cofre (muda o tempo todo).
function BaseService.SetBank(index: number, amount: number, producing: boolean)
	bases[index].bank.Text = if producing then NumberFormat.compact(amount) .. " — pise aqui" else "Construa a Usina"
end

function BaseService.Init()
	local root = Instance.new("Folder")
	root.Name = "Bases"
	root.Parent = workspace
	for index = 1, Game.Server.Plots do
		bases[index] = build(root, index)
		clear(bases[index])
	end
	Players.PlayerRemoving:Connect(function(player: Player)
		for _, base in bases do
			if base.owner == player then
				clear(base)
			end
		end
	end)
end

return BaseService

--!strict
-- Ranking global em três placares no Hall da Fama (OrderedDataStore).
-- Se o DataStore não estiver disponível (Studio sem publicar), mostra o ranking deste servidor.

local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Game = require(ReplicatedStorage.Shared.Config.Game)
local CompetitionRules = require(ReplicatedStorage.Shared.Logic.CompetitionRules)
local GameRules = require(ReplicatedStorage.Shared.Logic.GameRules)
local Logger = require(ReplicatedStorage.Shared.Util.Logger)
local NumberFormat = require(ReplicatedStorage.Shared.Util.NumberFormat)
local GameService = require(script.Parent.GameService)
local TestMode = require(script.Parent.Parent.Lib.TestMode)

local log = Logger.new("Leaderboard")
local cfg = Game.Competition

type Board = {
	store: string,
	title: string,
	icon: string,
	color: Color3,
	ascending: boolean,
	value: (GameRules.State) -> number, -- inteiro; 0 = fora do ranking
	format: (number) -> string,
	rows: { Row },
	note: TextLabel?, -- aviso embaixo ("só este servidor", "ninguém ainda")
}

type Row = { frame: Frame, name: TextLabel, value: TextLabel }

local boards: { Board } = {
	{
		store = "PoolTop_Collected_v1",
		title = "MAIS COLETADOS",
		icon = "★",
		color = Color3.fromRGB(45, 190, 230),
		ascending = false,
		value = function(s)
			return s.totalCollected
		end,
		format = NumberFormat.compact,
		rows = {},
	},
	{
		store = "PoolTop_Rebirths_v1",
		title = "MAIS REBIRTHS",
		icon = "✦",
		color = Color3.fromRGB(175, 95, 240),
		ascending = false,
		value = function(s)
			return s.rebirths
		end,
		format = function(v)
			return tostring(v)
		end,
		rows = {},
	},
	{
		store = "PoolTop_Time_v1",
		title = "FASE 1 MAIS RÁPIDA",
		icon = "⚡",
		color = Color3.fromRGB(245, 150, 40),
		ascending = true,
		value = function(s)
			return math.ceil(s.bestTime)
		end,
		format = CompetitionRules.clock,
		rows = {},
	},
}

local written: { [string]: number } = {} -- evita regravar o mesmo valor
local names: { [number]: string } = {}
local warned = false -- avisa só uma vez que o ranking global está indisponível

local LeaderboardService = {}

local MEDALS = { Color3.fromRGB(255, 200, 40), Color3.fromRGB(200, 212, 230), Color3.fromRGB(222, 140, 80) }
local WHITE = Color3.new(1, 1, 1)
local INK = Color3.fromRGB(20, 26, 46)

local function round(target: GuiObject, radius: number)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, radius)
	corner.Parent = target
end

local function box(parent: Instance, position: UDim2, size: UDim2, color: Color3, radius: number): Frame
	local f = Instance.new("Frame")
	f.Position = position
	f.Size = size
	f.BackgroundColor3 = color
	f.BorderSizePixel = 0
	f.Parent = parent
	round(f, radius)
	return f
end

local function text(parent: Instance, position: UDim2, size: UDim2, color: Color3, font: Enum.Font): TextLabel
	local t = Instance.new("TextLabel")
	t.Position = position
	t.Size = size
	t.BackgroundTransparency = 1
	t.Font = font
	t.TextColor3 = color
	t.TextScaled = true
	t.Text = ""
	t.Parent = parent
	return t
end

local function solid(size: Vector3, cf: CFrame, color: Color3, material: Enum.Material): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = material
	p.Parent = workspace
	return p
end

-- Placar de 20 x 24 studs (800 x 960 px) virado para a rua.
local function build(board: Board, place: number)
	local side = place - 2 -- -1, 0, 1
	local x = Game.World.HallX - 8 + math.abs(side) * 4
	-- virados para o leste (a rua); os das pontas giram um pouco para o meio
	local at = CFrame.new(x, 14.5, side * 24) * CFrame.Angles(0, math.rad(-90 + side * 18), 0)
	local gold = Color3.fromRGB(255, 205, 50)

	local panel = solid(Vector3.new(20, 24, 0.8), at, INK, Enum.Material.SmoothPlastic)
	panel.Name = "Board"
	solid(Vector3.new(21.6, 1, 1.4), at * CFrame.new(0, 12.4, 0), gold, Enum.Material.Metal)
	solid(Vector3.new(21.6, 1, 1.4), at * CFrame.new(0, -12.4, 0), gold, Enum.Material.Metal)
	for _, edge in { -1, 1 } do
		solid(Vector3.new(0.9, 24, 1.4), at * CFrame.new(edge * 10.4, 0, 0), board.color, Enum.Material.SmoothPlastic)
		solid(Vector3.new(1.4, 3, 1.4), at * CFrame.new(edge * 7, -14, 0), Color3.fromRGB(55, 60, 75), Enum.Material.Metal)
	end

	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 40
	gui.LightInfluence = 0.2
	gui.Parent = panel

	local background = box(gui, UDim2.fromScale(0, 0), UDim2.fromScale(1, 1), WHITE, 0)
	local gradient = Instance.new("UIGradient")
	gradient.Rotation = 90
	gradient.Color = ColorSequence.new(Color3.fromRGB(34, 44, 78), INK)
	gradient.Parent = background

	local header = box(background, UDim2.fromOffset(24, 24), UDim2.fromOffset(752, 130), board.color, 28)
	text(header, UDim2.fromOffset(18, 20), UDim2.fromOffset(90, 90), WHITE, Enum.Font.FredokaOne).Text = board.icon
	local title = text(header, UDim2.fromOffset(118, 32), UDim2.fromOffset(610, 66), WHITE, Enum.Font.FredokaOne)
	title.Text = board.title
	title.TextStrokeTransparency = 0.6

	for i = 1, cfg.BoardSize do
		local y = 176 + (i - 1) * 90
		local row = box(background, UDim2.fromOffset(24, y), UDim2.fromOffset(752, 78),
			if i % 2 == 0 then Color3.fromRGB(38, 48, 82) else Color3.fromRGB(48, 60, 100), 20)
		local badge = box(row, UDim2.fromOffset(10, 9), UDim2.fromOffset(60, 60), MEDALS[i] or Color3.fromRGB(80, 95, 140), 30)
		text(badge, UDim2.fromScale(0.15, 0.15), UDim2.fromScale(0.7, 0.7), if MEDALS[i] then INK else WHITE, Enum.Font.FredokaOne).Text =
			tostring(i)
		local name = text(row, UDim2.fromOffset(90, 18), UDim2.fromOffset(430, 42), MEDALS[i] or WHITE, Enum.Font.GothamBold)
		name.TextXAlignment = Enum.TextXAlignment.Left
		local value = text(row, UDim2.fromOffset(530, 18), UDim2.fromOffset(200, 42), WHITE, Enum.Font.FredokaOne)
		value.TextXAlignment = Enum.TextXAlignment.Right
		row.Visible = false
		table.insert(board.rows, { frame = row, name = name, value = value })
	end

	board.note = text(background, UDim2.fromOffset(24, 904), UDim2.fromOffset(752, 36), Color3.fromRGB(150, 168, 205), Enum.Font.GothamMedium)
end

local function nameOf(userId: number): string
	local cached = names[userId]
	if cached then
		return cached
	end
	local ok, name = pcall(function()
		return Players:GetNameFromUserIdAsync(userId)
	end)
	if ok then
		names[userId] = name
		return name
	end
	return "Jogador"
end

local function globalRows(board: Board): { { name: string, value: number } }?
	if TestMode.Enabled then
		return nil
	end
	local ok, result = pcall(function()
		local store = DataStoreService:GetOrderedDataStore(board.store)
		for player, state in GameService.All() do
			local value = board.value(state)
			local key = board.store .. player.UserId
			-- Studio usa ids negativos em testes locais: não entram no ranking
			if value > 0 and written[key] ~= value and player.UserId > 0 then
				store:SetAsync(tostring(player.UserId), value)
				written[key] = value
			end
		end
		return store:GetSortedAsync(board.ascending, cfg.BoardSize):GetCurrentPage()
	end)
	if not ok then
		if not warned then
			warned = true
			log:info("ranking global indisponível: " .. tostring(result))
		end
		return nil
	end
	local rows = {}
	for _, entry in result :: any do
		table.insert(rows, { name = nameOf(tonumber(entry.key) or 0), value = entry.value })
	end
	return rows
end

local function serverRows(board: Board): { { name: string, value: number } }
	local rows = {}
	for player, state in GameService.All() do
		local value = board.value(state)
		if value > 0 then
			table.insert(rows, { name = player.DisplayName, value = value })
		end
	end
	table.sort(rows, function(a, b)
		if board.ascending then
			return a.value < b.value
		end
		return a.value > b.value
	end)
	return rows
end

local function refresh(board: Board)
	local global = globalRows(board)
	local rows = global or serverRows(board)
	for place, slot in board.rows do
		local row = rows[place]
		slot.frame.Visible = row ~= nil
		if row then
			slot.name.Text = row.name
			slot.value.Text = board.format(row.value)
		end
	end
	if board.note then
		board.note.Text = if #rows == 0
			then "Ninguém ainda — seja o primeiro!"
			elseif global then "Ranking mundial"
			else "Só este servidor"
	end
end

function LeaderboardService.Init()
	for i, board in boards do
		build(board, i)
	end
end

function LeaderboardService.Start()
	task.wait(5)
	while true do
		for _, board in boards do
			refresh(board)
		end
		task.wait(cfg.BoardRefreshSeconds)
	end
end

return LeaderboardService

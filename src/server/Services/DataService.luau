--!strict
-- Persistência (adaptada do projeto anterior): carrega ao entrar com lock de sessão, salva de tempos
-- em tempos, ao sair e no desligamento. Se o carregamento falhar, o jogador é expulso em vez de jogar
-- com dados vazios que seriam salvos por cima do perfil real.
-- No Studio sem "API Services", joga sem salvar.

local DataStoreService = game:GetService("DataStoreService")
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Game = require(ReplicatedStorage.Shared.Config.Game)
local ProfileManager = require(ReplicatedStorage.Shared.Logic.ProfileManager)
local Rules = require(ReplicatedStorage.Shared.Logic.Rules)
local SpawnRules = require(ReplicatedStorage.Shared.Logic.SpawnRules)
local SessionLock = require(ReplicatedStorage.Shared.Logic.SessionLock)
local Logger = require(ReplicatedStorage.Shared.Util.Logger)
local Net = require(ReplicatedStorage.Shared.Net)
local GameService = require(script.Parent.GameService) :: any -- ciclo: ver D-063
local PlotService = require(script.Parent.PlotService)
local SeasonPassService = require(script.Parent.SeasonPassService) :: any -- ciclo: ver D-063
local TestMode = require(script.Parent.Parent.Lib.TestMode)

local log = Logger.new("DataService")
local cfg = Game.Data

local DataService = {}

local persistent: { [Player]: boolean } = {} -- perfis carregados que devem ser salvos
local leaving: { [Player]: boolean } = {}
local manager: ProfileManager.ProfileManager? = nil

local function keyOf(player: Player): string
	return "Player_" .. player.UserId
end

local function createManager(): ProfileManager.ProfileManager?
	local ok, store = pcall(function()
		-- no modo de teste, outro banco: o progresso de verdade não se mistura com dinheiro infinito
		return DataStoreService:GetDataStore(if TestMode.Enabled then cfg.StoreName .. "_teste" else cfg.StoreName)
	end)
	if not ok then
		log:warn("DataStore indisponível: " .. tostring(store))
		return nil
	end
	return ProfileManager.new({
		update = function(key: string, transform: (old: any) -> any): boolean
			local success, err = pcall(function()
				store:UpdateAsync(key, transform)
			end)
			if not success then
				log:warn(string.format("DataStore falhou (%s): %s", key, tostring(err)))
			end
			return success
		end,
	}, {
		lock = SessionLock,
		-- game.JobId é vazio no Studio
		jobId = if game.JobId ~= "" then game.JobId else ("studio-" .. HttpService:GenerateGUID(false)),
		lockTimeout = cfg.LockTimeoutSeconds,
		errorRetries = cfg.ErrorRetries,
		errorDelay = cfg.ErrorDelaySeconds,
		lockRetries = cfg.LockRetries,
		lockDelay = cfg.LockDelaySeconds,
		now = function()
			return os.time()
		end,
		wait = function(seconds: number)
			task.wait(seconds)
		end,
	})
end

local function saveProfile(player: Player, release: boolean): boolean
	local state = GameService.Get(player)
	if not state or not manager then
		return false
	end
	-- o lote vai junto no save (campo novo, ignorado por saves antigos na leitura):
	-- é ele que faz quem volta entrar direto no lote dele, sem escolher de novo.
	local data = Rules.serialize(state)
	data.plot = PlotService.IndexOf(player)
	data.pass = SeasonPassService.Serialize(player)
	local status = manager:save(keyOf(player), data, release)
	if status == "lost" then
		persistent[player] = nil
		log:error("lock perdido, dados não gravados: " .. player.Name)
		if not release then
			player:Kick("Sua sessão foi aberta em outro servidor. Entre novamente.")
		end
	elseif status == "error" then
		log:error("não foi possível salvar " .. player.Name)
	else
		log:info("progresso salvo: " .. player.Name)
		return true
	end
	return false
end

-- Grava agora (usado depois de uma compra). Falso se não gravou.
function DataService.SaveNow(player: Player): boolean
	return persistent[player] == true and not leaving[player] and saveProfile(player, false)
end

local function onAdded(player: Player)
	local status, data = "error", nil :: any
	if manager then
		status, data = manager:load(keyOf(player))
	end

	if not player.Parent then
		-- saiu enquanto carregava: solta o lock sem alterar os dados
		if status == "ok" and manager then
			manager:save(keyOf(player), data, true)
		end
		return
	end

	if status == "ok" then
		persistent[player] = true
		log:info(string.format("perfil de %s %s; o progresso será salvo", player.Name, if data then "carregado" else "novo"))
		-- Quem tem lote salvo volta direto para o lote dele (se ainda estiver livre
		-- neste servidor); quem não tem lote — save antigo ou jogador novo — vai para
		-- a praça e escolhe no menu. O claim é antes do Attach para o estado já nascer
		-- com o lote certo (a piscina é enviada junto com o perfil).
		local savedPlot = SpawnRules.savedPlot(data, Game.Server.Plots)
		local restored = savedPlot ~= nil and PlotService.TryClaim(player, savedPlot)
		GameService.Attach(player, Rules.deserialize(data), true)
		SeasonPassService.Attach(player, if type(data) == "table" then data.pass else nil)
		if not restored then
			Net.FireClient("OpenPlotChoice", player, PlotService.PlotStates())
		end
	elseif RunService:IsStudio() and cfg.StudioFallback then
		log:warn("sem DataStore no Studio: jogando SEM salvar (ative 'Enable Studio Access to API Services')")
		GameService.Attach(player, Rules.newState())
		Net.FireClient("OpenPlotChoice", player, PlotService.PlotStates())
	else
		player:Kick("Não foi possível carregar seus dados. Eles estão seguros; tente entrar novamente.")
	end
end

local function onRemoving(player: Player)
	leaving[player] = true
	if persistent[player] then
		saveProfile(player, true)
	end
	persistent[player] = nil
	GameService.Detach(player)
	SeasonPassService.Detach(player)
	leaving[player] = nil
end

function DataService.Start()
	manager = createManager()

	Players.PlayerAdded:Connect(function(player: Player)
		task.spawn(onAdded, player)
	end)
	Players.PlayerRemoving:Connect(onRemoving)
	for _, player in Players:GetPlayers() do
		task.spawn(onAdded, player)
	end

	game:BindToClose(function()
		local pending = 0
		for player in persistent do
			if not leaving[player] then
				pending += 1
				task.spawn(function()
					saveProfile(player, true)
					pending -= 1
				end)
			end
		end
		local deadline = os.clock() + cfg.ShutdownWaitSeconds
		while (pending > 0 or next(leaving) ~= nil) and os.clock() < deadline do
			task.wait(0.2)
		end
	end)

	while true do
		task.wait(cfg.AutosaveSeconds)
		for player in table.clone(persistent) do
			if persistent[player] and not leaving[player] then
				task.spawn(saveProfile, player, false)
			end
		end
	end
end

return DataService

--!strict
-- Cria (servidor) e obtém (cliente) os RemoteEvents declarados em Remotes.
-- O servidor nunca confia no payload: handlers recebem argumentos já sujeitos a rate limit
-- e DEVEM validar tipos/limites por conta própria.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Logger = require(script.Parent.Util.Logger)
local RateLimiter = require(script.Parent.Util.RateLimiter)
local Remotes = require(script.Remotes)

local log = Logger.new("Net")
local FOLDER_NAME = "RemoteEvents"

local Net = {}

local limiter = RateLimiter.new(20, 1)

local function getFolder(): Folder
	if RunService:IsServer() then
		local existing = ReplicatedStorage:FindFirstChild(FOLDER_NAME)
		if existing then
			return existing :: Folder
		end
		local folder = Instance.new("Folder")
		folder.Name = FOLDER_NAME
		folder.Parent = ReplicatedStorage
		for _, name in Remotes.ClientToServer do
			local r = Instance.new("RemoteEvent")
			r.Name = name
			r.Parent = folder
		end
		for _, name in Remotes.ServerToClient do
			local r = Instance.new("RemoteEvent")
			r.Name = name
			r.Parent = folder
		end
		return folder
	end
	return ReplicatedStorage:WaitForChild(FOLDER_NAME) :: Folder
end

-- Servidor: cria a pasta e os remotes. Chamar uma vez no boot.
function Net.Init()
	assert(RunService:IsServer(), "Net.Init só no servidor")
	getFolder()
	-- libera o contador de taxa de quem saiu (evita crescer sem limite em servidores longos)
	Players.PlayerRemoving:Connect(function(player: Player)
		limiter:clear(player.UserId)
	end)
end

-- Servidor: depois do Net.Init(), todos os remotes declarados existem, então um
-- nome fora da lista é erro de programação e deve falhar alto aqui (D-066): na
-- v0.21.0, o WaitForChild de "BuyDecoration" (não declarado em Remotes.luau)
-- travou o GameService.Init para sempre e o PlotService.Init nunca rodou — o
-- mundo não foi construído e o mapa sumiu. No cliente, mantém WaitForChild: a
-- pasta chega por replicação e pode ainda não existir quando o script roda.
function Net.Get(name: string): RemoteEvent
	if RunService:IsServer() then
		local remote = getFolder():FindFirstChild(name)
		if not remote then
			error(string.format("RemoteEvent não declarado: %s (adicione em Remotes.luau)", name))
		end
		return remote :: RemoteEvent
	end
	return getFolder():WaitForChild(name) :: RemoteEvent
end

-- Servidor: conecta um handler com rate limit por jogador.
function Net.OnServerEvent(name: string, handler: (player: Player, ...any) -> ()): RBXScriptConnection
	assert(RunService:IsServer(), "Net.OnServerEvent só no servidor")
	return Net.Get(name).OnServerEvent:Connect(function(player: Player, ...)
		if not limiter:allow(player.UserId) then
			log:warn(string.format("rate limit: %s em %s", player.Name, name))
			return
		end
		local args = table.pack(...)
		local ok, err = pcall(function(): any
			handler(player, table.unpack(args, 1, args.n))
			return nil
		end)
		if not ok then
			log:error(string.format("handler %s falhou: %s", name, tostring(err)))
		end
	end)
end

-- Servidor -> um cliente.
function Net.FireClient(name: string, player: Player, ...: any)
	assert(RunService:IsServer(), "Net.FireClient só no servidor")
	Net.Get(name):FireClient(player, ...)
end

-- Servidor -> todos os clientes.
function Net.FireAll(name: string, ...: any)
	assert(RunService:IsServer(), "Net.FireAll só no servidor")
	Net.Get(name):FireAllClients(...)
end

-- Cliente -> servidor (intenção; o servidor valida tudo).
function Net.FireServer(name: string, ...: any)
	assert(RunService:IsClient(), "Net.FireServer só no cliente")
	Net.Get(name):FireServer(...)
end

-- Cliente: recebe eventos do servidor.
function Net.OnClientEvent(name: string, handler: (...any) -> ()): RBXScriptConnection
	assert(RunService:IsClient(), "Net.OnClientEvent só no cliente")
	return Net.Get(name).OnClientEvent:Connect(handler)
end

return Net

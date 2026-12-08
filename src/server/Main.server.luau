--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Bootstrap = require(ReplicatedStorage.Shared.Util.Bootstrap)
local Net = require(ReplicatedStorage.Shared.Net)
local Game = require(ReplicatedStorage.Shared.Config.Game)
local Logger = require(ReplicatedStorage.Shared.Util.Logger)

Logger.new("Boot"):info(string.format("%s v%s iniciando", Game.Meta.Name, Game.Meta.Version))
Net.Init() -- cria os RemoteEvents antes de qualquer serviço
Bootstrap.run(script.Parent.Services, "Server")

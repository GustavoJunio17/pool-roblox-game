--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Bootstrap = require(ReplicatedStorage.Shared.Util.Bootstrap)
local Net = require(ReplicatedStorage.Shared.Net)

Net.Get("State") -- espera os remotes existirem antes de ligar os controladores
Bootstrap.run(script.Parent.Controllers, "Client")
Net.FireServer("RequestState") -- já com todos os controladores escutando

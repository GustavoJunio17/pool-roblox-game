--!strict
-- Modo de teste: moedas e gemas sem fim. Só existe dentro do Studio — num servidor publicado
-- `Enabled` é sempre falso, mesmo com a opção ligada na configuração.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Game = require(ReplicatedStorage.Shared.Config.Game)

local TestMode = {}

TestMode.Enabled = RunService:IsStudio() and Game.Test.InfiniteMoney

function TestMode.topUp(state: any)
	if TestMode.Enabled then
		state.coins = math.max(state.coins, Game.Test.Coins)
		state.gems = math.max(state.gems, Game.Test.Gems)
	end
end

return TestMode

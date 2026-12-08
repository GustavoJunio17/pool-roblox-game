--!strict
-- Passes e produtos pagos com Robux. A posse é sempre confirmada com o Roblox no servidor; o aviso de "compra
-- concluída" sozinho não libera nada, porque um cliente adulterado consegue dispará-lo.

local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Game = require(ReplicatedStorage.Shared.Config.Game)
local Net = require(ReplicatedStorage.Shared.Net)
local Logger = require(ReplicatedStorage.Shared.Util.Logger)
local GameService = require(script.Parent.GameService)
local DataService = require(script.Parent.DataService)

local log = Logger.new("Monetization")

local ATTEMPTS = 4
local DELAY = 3

local MonetizationService = {}

local checking: { [Player]: { [string]: boolean } } = {} -- evita confirmações repetidas ao mesmo tempo

local function owns(player: Player, gamePassId: number): boolean?
	local ok, result = pcall(function()
		return MarketplaceService:UserOwnsGamePassAsync(player.UserId, gamePassId)
	end)
	if not ok then
		log:warn(string.format("não consegui consultar o passe %d: %s", gamePassId, tostring(result)))
		return nil
	end
	return result
end

local function loadPasses(player: Player)
	for _, pass in Game.Shop.Passes do
		if pass.GamePassId > 0 then
			task.spawn(function()
				for _ = 1, ATTEMPTS do
					local result = owns(player, pass.GamePassId)
					if result ~= nil or not player.Parent then
						if result then
							GameService.GrantPass(player, pass.Id)
						end
						return
					end
					task.wait(DELAY)
				end
			end)
		end
	end
end

local function confirmPurchase(player: Player, id: string, gamePassId: number)
	local mine = checking[player]
	if not mine or mine[id] then
		return
	end
	mine[id] = true
	for _ = 1, ATTEMPTS do
		if owns(player, gamePassId) then
			GameService.GrantPass(player, id)
			Net.FireClient("Notice", player, "PassBought")
			mine[id] = nil
			return
		end
		task.wait(DELAY)
		if not player.Parent then
			return
		end
	end
	mine[id] = nil
	Net.FireClient("Notice", player, "PassPending")
end

-- O Roblox repete esta chamada até receber "PurchaseGranted". Só respondemos isso depois de o
-- progresso com a compra estar gravado; assim uma queda do servidor não faz o jogador perder Robux.
local function processReceipt(info: any): Enum.ProductPurchaseDecision
	local player = Players:GetPlayerByUserId(info.PlayerId)
	if not player then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	for _, product in Game.Shop.Products do
		if product.ProductId == info.ProductId and info.ProductId > 0 then
			if not GameService.GrantProduct(player, product.Id, info.PurchaseId) then
				break
			end
			-- no Studio a compra é de mentira e pode não haver salvamento
			if DataService.SaveNow(player) or RunService:IsStudio() then
				return Enum.ProductPurchaseDecision.PurchaseGranted
			end
			break
		end
	end
	log:warn(string.format("compra %s ainda não concluída", tostring(info.PurchaseId)))
	return Enum.ProductPurchaseDecision.NotProcessedYet
end

local function onAdded(player: Player)
	checking[player] = {}
	loadPasses(player)
end

function MonetizationService.Start()
	MarketplaceService.ProcessReceipt = processReceipt
	MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player: Player, gamePassId: number, bought: boolean)
		if not bought then
			return
		end
		for _, pass in Game.Shop.Passes do
			if pass.GamePassId == gamePassId and gamePassId > 0 then
				confirmPurchase(player, pass.Id, gamePassId)
			end
		end
	end)
	Players.PlayerAdded:Connect(onAdded)
	Players.PlayerRemoving:Connect(function(player: Player)
		checking[player] = nil
	end)
	for _, player in Players:GetPlayers() do
		onAdded(player)
	end
end

return MonetizationService

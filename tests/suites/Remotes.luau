--!strict
-- Remotes declarados (D-066): toda ação que o código usa precisa existir em
-- Remotes.luau. Na v0.21.0, a ação "BuyDecoration" foi criada no GameService e
-- disparada pelo cliente, mas ninguém a declarou em Remotes.luau — o Net.Init()
-- só cria RemoteEvents para os nomes listados, então o WaitForChild travou o
-- GameService.Init para sempre, o PlotService.Init nunca rodou e o mundo não
-- foi construído (mapa sumido, só céu e HUD).
--
-- O harness puro não lê arquivos-fonte, então a lista de nomes usados é literal
-- aqui (auditoria por grep em src/ em 2026-12-09: `action(`, `OnServerEvent(`,
-- `FireServer(`, `FireClient(`, `FireAll(` e as constantes REMOTE_*). Se uma
-- ação nova for criada, ela precisa entrar nas duas listas: na de usados aqui e
-- na declarada em Remotes.luau — o teste falha se faltar a segunda.

local Remotes = require("../../src/shared/Net/Remotes")

-- Cliente -> servidor: tudo que o cliente dispara ou o servidor escuta.
local usedClientToServer: { string } = {
	"RequestState", "BuyUpgrade", "Rebirth", "GoHome", "SkipTutorial", "HatchEgg", "GoUp", "SetSettings",
	"EquipPet", "EquipBest", "FusePet", "BuyBoost", "BuyDecoration", "UseCosmetic", "ClaimDaily", "ClaimMission",
	"PlaceStatue", "TakeStatue", "FuseStatue", "GoGarden", "ClaimPlot", "GoPlaza", "GiftPet", "VisitPlot",
	"TradeInvite", "TradeAccept", "TradeDecline", "TradeAdd", "TradeRemove", "TradeConfirm", "TradeCancel",
	"ClaimPassTier",
}

-- Servidor -> cliente: tudo que o servidor dispara ou o cliente escuta.
local usedServerToClient: { string } = {
	"State", "PoolFull", "PoolDelta", "PoolFlow", "Pools", "Notice", "Event",
	"OpenPlotChoice", "PlotList", "PlotClaimed", "PoolMutations",
	"TradeInvited", "TradeUpdate", "PassState",
}

local function asSet(list: { string }): { [string]: boolean }
	local set: { [string]: boolean } = {}
	for _, name in list do
		assert(not set[name], "nome duplicado: " .. name)
		set[name] = true
	end
	return set
end

return function(test: (string, () -> ()) -> ())
	test("BuyDecoration declarado em Remotes.luau (D-066)", function()
		local declared = asSet(Remotes.ClientToServer)
		assert(declared.BuyDecoration, "BuyDecoration usado pelo GameService e pela loja, mas fora da lista")
	end)

	test("todo nome cliente->servidor usado está declarado", function()
		local declared = asSet(Remotes.ClientToServer)
		for _, name in usedClientToServer do
			assert(declared[name], "RemoteEvent não declarado (cliente->servidor): " .. name)
		end
		assert(#Remotes.ClientToServer == #usedClientToServer,
			"lista declarada e lista de usados divergem: nome declarado sem uso ou sem uso registrado no teste")
	end)

	test("todo nome servidor->cliente usado está declarado", function()
		local declared = asSet(Remotes.ServerToClient)
		for _, name in usedServerToClient do
			assert(declared[name], "RemoteEvent não declarado (servidor->cliente): " .. name)
		end
		assert(#Remotes.ServerToClient == #usedServerToClient,
			"lista declarada e lista de usados divergem: nome declarado sem uso ou sem uso registrado no teste")
	end)
end

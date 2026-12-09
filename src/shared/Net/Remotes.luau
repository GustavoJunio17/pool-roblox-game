--!strict
-- Lista única de RemoteEvents. O cliente só envia intenções; o servidor decide tudo.

return table.freeze({
	ClientToServer = table.freeze({ "RequestState", "BuyUpgrade", "Rebirth", "GoHome", "SkipTutorial", "HatchEgg", "GoUp", "SetSettings",
		"EquipPet", "EquipBest", "FusePet", "BuyBoost", "BuyDecoration", "UseCosmetic", "ClaimDaily", "ClaimMission",
		"PlaceStatue", "TakeStatue", "FuseStatue", "GoGarden", "ClaimPlot", "GoPlaza", "GiftPet", "VisitPlot",
		"TradeInvite", "TradeAccept", "TradeDecline", "TradeAdd", "TradeRemove", "TradeConfirm", "TradeCancel",
		"ClaimPassTier" }),
	ServerToClient = table.freeze({ "State", "PoolFull", "PoolDelta", "PoolFlow", "Pools", "Notice", "Event",
		"OpenPlotChoice", "PlotList", "PlotClaimed", "PoolMutations",
		"TradeInvited", "TradeUpdate", "PassState" }),
})

--!strict
-- Lista única de RemoteEvents. O cliente só envia intenções; o servidor decide tudo.

return table.freeze({
	ClientToServer = table.freeze({ "RequestState", "BuyUpgrade", "Rebirth", "GoHome", "SkipTutorial", "HatchEgg", "GoUp", "SetSettings",
		"EquipPet", "EquipBest", "FusePet", "BuyBoost", "UseCosmetic", "UpgradeBuilding", "SetBaseColor", "ClaimDaily", "ClaimMission", "GoBase" }),
	ServerToClient = table.freeze({ "State", "PoolFull", "PoolDelta", "PoolFlow", "Pools", "Notice", "Event" }),
})

--!strict
-- Sons do jogo. Usam arquivos que já vêm com o Roblox (rbxasset://sounds/...), tocados em tons
-- diferentes. Para usar os seus, troque o Id por "rbxassetid://NUMERO".

export type Cue = { Id: string, Volume: number, Notes: { number }, Gap: number } -- Notes = velocidades

local pop = "rbxasset://sounds/volume_slider.ogg"

local cues: { [string]: Cue } = {
	Collect = { Id = pop, Volume = 0.25, Notes = { 1.5 }, Gap = 0 },
	Full = { Id = pop, Volume = 0.6, Notes = { 0.7, 0.55 }, Gap = 0.14 },
	Sold = { Id = pop, Volume = 0.6, Notes = { 1, 1.26, 1.5, 2 }, Gap = 0.06 },
	Bought = { Id = pop, Volume = 0.6, Notes = { 1.2, 1.8 }, Gap = 0.08 },
	PassBought = { Id = pop, Volume = 0.8, Notes = { 1, 1.5, 2 }, Gap = 0.1 },
	NoCoins = { Id = pop, Volume = 0.5, Notes = { 0.5 }, Gap = 0 },
	Cleared = { Id = pop, Volume = 0.8, Notes = { 1, 1.26, 1.5, 2, 1.5, 2 }, Gap = 0.11 },
	RacePrize = { Id = pop, Volume = 0.8, Notes = { 1.26, 1.5, 2, 2.5 }, Gap = 0.09 },
	Medal = { Id = pop, Volume = 0.45, Notes = { 1.5, 2 }, Gap = 0.12 },
	Rare = { Id = pop, Volume = 0.8, Notes = { 2, 2.5, 3 }, Gap = 0.07 },
	Hatched = { Id = pop, Volume = 0.8, Notes = { 0.8, 1, 1.26, 2 }, Gap = 0.15 },
	Bank = { Id = pop, Volume = 0.7, Notes = { 1.26, 1.5, 2, 2.5 }, Gap = 0.05 },
	Built = { Id = pop, Volume = 0.8, Notes = { 0.8, 0.8, 1.26, 2 }, Gap = 0.12 },
	Fused = { Id = pop, Volume = 0.8, Notes = { 1, 1.26, 1.6, 2, 2.5, 3 }, Gap = 0.08 },
	Daily = { Id = pop, Volume = 0.8, Notes = { 1.5, 2, 2.5 }, Gap = 0.1 },
	Mission = { Id = pop, Volume = 0.8, Notes = { 1.5, 2, 2.5 }, Gap = 0.1 },
	MissionDone = { Id = pop, Volume = 0.6, Notes = { 1.26, 2 }, Gap = 0.12 },
	PetLevel = { Id = pop, Volume = 0.6, Notes = { 1.5, 1.9, 2.4 }, Gap = 0.07 },
	Boost = { Id = pop, Volume = 0.7, Notes = { 0.8, 1.2, 1.8 }, Gap = 0.07 },
	Cosmetic = { Id = pop, Volume = 0.5, Notes = { 1.6 }, Gap = 0 },
	Team = { Id = pop, Volume = 0.5, Notes = { 1.3 }, Gap = 0 },
	NoGems = { Id = pop, Volume = 0.5, Notes = { 0.5 }, Gap = 0 },
	Rebirth = { Id = "rbxasset://sounds/impact_explosion_03.mp3", Volume = 0.35, Notes = { 1 }, Gap = 0 },
}

return {
	-- Músicas gratuitas da APM Music publicadas no Roblox ("Relaxed Scene" e "Happy Song").
	-- Para trocar, cole outro "rbxassetid://NUMERO" de um áudio público.
	Music = { Volume = 0.35, Tracks = { "rbxassetid://1848354536", "rbxassetid://1843404009" } },
	CollectInterval = 0.16, -- intervalo mínimo entre "pops" de coleta
	Cues = cues,
}

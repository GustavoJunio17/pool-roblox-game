--!strict
-- Sons do jogo. Usam arquivos que já vêm com o Roblox (rbxasset://sounds/...), tocados em tons
-- diferentes. Para usar os seus, troque o Id por "rbxassetid://NUMERO".

export type Cue = { Id: string, Volume: number, Notes: { number }, Gap: number, Loop: boolean? } -- Notes = velocidades; Loop = som contínuo gerenciado pelo AudioController

local pop = "rbxasset://sounds/volume_slider.ogg"
-- Som de impacto que já vem com o Roblox; usado pelo Rebirth e reaproveitado aqui como
-- "baque" pesado até existir um ID público próprio de queda de estátua.
local thud = "rbxasset://sounds/impact_explosion_03.mp3"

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
	-- Nomes novos referenciados por outras frentes (efeitos/integração). Regra: só IDs que já
	-- existem no projeto; nenhum ID de asset foi inventado. Onde não há um som próprio
	-- verificado, o campo aponta para o som existente mais próximo, com TODO.
	-- Som de aspirador: "Vacuum Cleaner 3 (SFX)", da Pro Sound Effects,
	-- rbxassetid://9120361375. ID encontrado numa base de terceiros (rblxdb.com, que afirma
	-- ter verificado em 04/12/2026 que o áudio ainda toca e está marcado como public-domain);
	-- NÃO foi confirmado dentro do Studio ainda — o Gustavo precisa ouvir no Studio. Se o
	-- Roblox não tocar por permissão do áudio, o AudioController volta sozinho para o pop
	-- antigo (ver SuctionFallback abaixo e o fallback em AudioController).
	-- É um loop longo de aspirador, então Notes = {1} (pitch perto de 1, modulado só de
	-- 0.9 a 1.15 pela proximidade/taxa) e não 0.5 como o pop.
	Suction = { Id = "rbxassetid://9120361375", Volume = 0.5, Notes = { 1 }, Gap = 0, Loop = true },
	-- Fallback do Suction: o pop que já vem com o Roblox, usado em loop se o aspirador não
	-- carregar (IsLoaded false após ~5s). Nunca toca junto com o aspirador.
	SuctionFallback = { Id = pop, Volume = 0.35, Notes = { 0.5 }, Gap = 0, Loop = true },
	-- Mesmo arpejo do Rare: som de coleta de item raro, com nome próprio para a integração.
	RarePickup = { Id = pop, Volume = 0.8, Notes = { 2, 2.5, 3 }, Gap = 0.07 },
	-- Mesma fanfarra do Cleared: som de piscina limpa, com nome próprio para a integração.
	PoolClear = { Id = pop, Volume = 0.8, Notes = { 1, 1.26, 1.5, 2, 1.5, 2 }, Gap = 0.11 },
	-- TODO: trocar pelo ID público definitivo (baque pesado de estátua; hoje reutiliza o
	-- impacto do Rebirth em pitch baixo, que é o som grave mais próximo do projeto).
	StatueDrop = { Id = thud, Volume = 0.5, Notes = { 0.5 }, Gap = 0 },
	-- Mesma sequência do Fused: som de fusão de pet, com nome próprio para a integração.
	Fuse = { Id = pop, Volume = 0.8, Notes = { 1, 1.26, 1.6, 2, 2.5, 3 }, Gap = 0.08 },
	Hatched = { Id = pop, Volume = 0.8, Notes = { 0.8, 1, 1.26, 2 }, Gap = 0.15 },
	Fused = { Id = pop, Volume = 0.8, Notes = { 1, 1.26, 1.6, 2, 2.5, 3 }, Gap = 0.08 },
	Daily = { Id = pop, Volume = 0.8, Notes = { 1.5, 2, 2.5 }, Gap = 0.1 },
	Mission = { Id = pop, Volume = 0.8, Notes = { 1.5, 2, 2.5 }, Gap = 0.1 },
	MissionDone = { Id = pop, Volume = 0.6, Notes = { 1.26, 2 }, Gap = 0.12 },
	PetLevel = { Id = pop, Volume = 0.6, Notes = { 1.5, 1.9, 2.4 }, Gap = 0.07 },
	Boost = { Id = pop, Volume = 0.7, Notes = { 0.8, 1.2, 1.8 }, Gap = 0.07 },
	Cosmetic = { Id = pop, Volume = 0.5, Notes = { 1.6 }, Gap = 0 },
	Team = { Id = pop, Volume = 0.5, Notes = { 1.3 }, Gap = 0 },
	NoGems = { Id = pop, Volume = 0.5, Notes = { 0.5 }, Gap = 0 },
	Rebirth = { Id = thud, Volume = 0.35, Notes = { 1 }, Gap = 0 },
}

return {
	-- Músicas gratuitas da APM Music publicadas no Roblox ("Relaxed Scene" e "Happy Song").
	-- Para trocar, cole outro "rbxassetid://NUMERO" de um áudio público.
	Music = { Volume = 0.35, Tracks = { "rbxassetid://1848354536", "rbxassetid://1843404009" } },
	CollectInterval = 0.16, -- intervalo mínimo entre "pops" de coleta
	Cues = cues,
}

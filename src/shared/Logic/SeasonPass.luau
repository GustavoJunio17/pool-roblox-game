--!strict
-- Passe da temporada (v0.19.0): trilha grátis + trilha premium, ~10 tiers, ~1 mês.
-- Puro: não toca em Players, RemoteEvents nem DataStore. O servidor alimenta o XP só
-- com ações já validadas (limpar fase, coletar, missão, evento) — nenhum número vindo
-- do cliente é confiado. Recompensas são CERTAS: cada tier lista exatamente o que dá
-- (gemas ou um pet específico); nunca há sorteio no passe.
--
-- Regras que o módulo garante:
-- - 1 item coletado continua sendo 1 item: o passe dá XP e recompensas, nunca
--   multiplica contagem de itens, mochila ou venda.
-- - Gemas só se ganham jogando; o passe premium é um game pass (Robux) por temporada,
--   não vende gemas nem sorteio.
-- - O progresso do passe NÃO alimenta ranking de tempo: quem tem qualquer passe já
--   fica fora do ranking (ver GameRules.tryAdvance: `assisted`), e o XP do passe não
--   entra em totalCollected, bestTime nem nos placares.
-- - Fim da temporada: o progresso zera e as recompensas não resgatadas expiram
--   (ver rollover). A compra premium vale só para a temporada atual.
--
-- Números de ajuste ficam em DEFAULTS (o coordenador move para Game.SeasonPass na
-- integração, junto com a entrada do passe em Game.Shop.Passes com GamePassId = 0).

local SeasonPass = {}

-- Preço do passe premium é SUGESTÃO (o que vale é o do Creator Dashboard, como nos
-- outros passes). GamePassId = 0: sem ID real ainda, o botão mostra "Em breve".
-- Trilhas com tipo fechado (mesmo motivo de Game.luau, ver D-063): sem a
-- anotação, a primeira entrada `{ gems = 5 }` fixa o tipo do array e a entrada
-- `{ pet = ... }` não cabe.
local defaultFree: { Reward } = {
	{ gems = 5 },
	{ gems = 10 },
	{ gems = 15 },
	{ gems = 20 },
	{ gems = 25 },
	{ gems = 15 },
	{ gems = 20 },
	{ gems = 25 },
	{ gems = 30 },
	{ pet = "Foca:0" },
}
local defaultPremium: { Reward } = {
	{ gems = 10 },
	{ gems = 15 },
	{ gems = 20 },
	{ gems = 25 },
	{ pet = "Tubarão:0" },
	{ gems = 25 },
	{ gems = 30 },
	{ gems = 35 },
	{ gems = 40 },
	{ pet = "Dragão:1" },
}

SeasonPass.DEFAULTS = {
	Pass = {
		Id = "SeasonPass",
		Name = "Passe da Temporada",
		Description = "Desbloqueia a trilha premium desta temporada: mais gemas, um Tubarão garantido e um Dragão Dourado no tier 10",
		Price = 349,
		GamePassId = 0,
	},
	-- Temporada 1: 15 dez 2026 a 14 jan 2027 (horário de Brasília). As datas são
	-- PLACEHOLDER: quem lança a temporada define o StartUnix real em Game.SeasonPass.
	Season = { Id = "S1", Name = "Festa na Piscina", StartUnix = 1797303600, DurationDays = 30 },
	Tiers = 10,

	-- XP: limpar fase 15; coletar 1 XP a cada 500 itens, teto de 15 XP por piscina
	-- (uma piscina inteira sempre vale o mesmo, não importa o tamanho da fase);
	-- missão cumprida 20; participar de um evento 5 (precisa ter coletado 100 itens
	-- durante o evento). Ritmo: ~160 XP por dia de jogo regular (30 min) — o tier 10
	-- (3.800 XP) chega por volta do dia 20-24 da temporada, não num fim de semana.
	XpPerClear = 15,
	XpPerItems = 500,
	CollectXpPerPool = 15,
	XpPerMission = 20,
	XpPerEvent = 5,
	EventMinItems = 100,

	-- XP acumulado para ALCANÇAR cada tier (tier 1 = 150, ..., tier 10 = 3.800).
	Thresholds = { 150, 350, 600, 900, 1250, 1650, 2100, 2600, 3150, 3800 },

	-- Trilha grátis: gemas e, no tier 10, uma Foca garantida. Total: 165 gemas + 1 pet.
	Free = defaultFree,
	-- Trilha premium: mais gemas, um Tubarão garantido no tier 5 e um Dragão
	-- Dourado garantido no tier 10. O Dragão Dourado só sai daqui (ou fundindo 3
	-- Dragões): é o item limitado da temporada. Total: 200 gemas + 2 pets.
	Premium = defaultPremium,

	-- Nomes dos graus dos pets (igual a Game.Pets.Tiers), para o texto da recompensa.
	TierNames = { "", "Dourado", "Arco-íris" },
}

export type Reward = { gems: number?, pet: string? }
export type PassState = {
	seasonId: string,
	xp: number,
	premium: boolean, -- só da sessão (vem de state.passes.SeasonPass); NÃO é salvo
	claimedFree: { [number]: boolean },
	claimedPremium: { [number]: boolean },
	collectProgress: number, -- itens contados rumo ao próximo XP de coleta
	collectXpPool: number, -- XP de coleta já dado nesta piscina (teto por piscina)
}

local function num(v: any, default: number, min: number): number
	if type(v) ~= "number" or v ~= v or v == math.huge or v < min then
		return default
	end
	return v
end

function SeasonPass.new(overrides: any?): any
	local cfg = overrides or SeasonPass.DEFAULTS
	local P = {}

	function P.config(): any
		return cfg
	end

	function P.tiers(): number
		return cfg.Tiers
	end

	-- Fim da temporada (segundos Unix).
	function P.seasonEnd(season: any?): number
		local s = season or cfg.Season
		return s.StartUnix + s.DurationDays * 86400
	end

	-- "upcoming" (ainda não começou), "active" ou "ended".
	function P.status(season: any?, now: number): string
		local s = season or cfg.Season
		if now < s.StartUnix then
			return "upcoming"
		elseif now >= P.seasonEnd(s) then
			return "ended"
		end
		return "active"
	end

	-- Segundos até o fim da temporada (0 se já acabou).
	function P.timeLeft(season: any?, now: number): number
		return math.max(0, P.seasonEnd(season) - now)
	end

	function P.newState(seasonId: string): PassState
		return {
			seasonId = seasonId,
			xp = 0,
			premium = false,
			claimedFree = {},
			claimedPremium = {},
			collectProgress = 0,
			collectXpPool = 0,
		}
	end

	-- O estado é de outra temporada: progresso zerado, recompensas não resgatadas
	-- expiradas. O serviço troca o estado por um novo (nada é herdado).
	function P.needsRollover(pass: PassState, seasonId: string): boolean
		return pass.seasonId ~= seasonId
	end

	function P.rollover(_pass: PassState, seasonId: string): PassState
		return P.newState(seasonId)
	end

	-- A posse do passe premium chega do Roblox (state.passes.SeasonPass); a compra
	-- vale só para a temporada atual, então o rollover também zera isto.
	function P.setPremium(pass: PassState, has: boolean)
		pass.premium = has == true
	end

	-- XP acumulado para alcançar o tier (tier 0 = 0; acima do máximo = o último).
	function P.xpForTier(tier: number): number
		if tier <= 0 then
			return 0
		end
		return cfg.Thresholds[math.min(tier, cfg.Tiers)]
	end

	-- Tier alcançado com o XP atual (0..Tiers).
	function P.tierAt(pass: PassState): number
		local tier = 0
		for i = 1, cfg.Tiers do
			if pass.xp >= cfg.Thresholds[i] then
				tier = i
			else
				break
			end
		end
		return tier
	end

	-- (XP dentro do tier atual, XP que falta para o próximo; 0 quando está no máximo).
	function P.progress(pass: PassState): (number, number)
		local tier = P.tierAt(pass)
		if tier >= cfg.Tiers then
			return pass.xp - cfg.Thresholds[cfg.Tiers], 0
		end
		return pass.xp - P.xpForTier(tier), cfg.Thresholds[tier + 1] - pass.xp
	end

	-- GANHO DE XP (só o servidor chama, com números que ele mesmo validou) --------

	-- Limpar uma fase (não vale para a piscina de treino: o serviço não chama).
	function P.awardClear(pass: PassState): number
		pass.xp += cfg.XpPerClear
		return cfg.XpPerClear
	end

	-- Itens coletados: 1 XP a cada XpPerItems, com teto de CollectXpPerPool por
	-- piscina. Retorna o XP dado agora (0 se ainda não fechou 500 ou se o teto
	-- da piscina já foi atingido). A fração que sobra fica em collectProgress.
	function P.awardCollected(pass: PassState, items: number): number
		if items <= 0 then
			return 0
		end
		pass.collectProgress += math.floor(items)
		local whole = math.floor(pass.collectProgress / cfg.XpPerItems)
		if whole <= 0 then
			return 0
		end
		pass.collectProgress -= whole * cfg.XpPerItems
		local room = cfg.CollectXpPerPool - pass.collectXpPool
		local grant = math.min(whole, math.max(0, room))
		if grant > 0 then
			pass.xp += grant
			pass.collectXpPool += grant
		end
		return grant
	end

	-- Piscina nova (fase limpa ou rebirth): o teto de XP de coleta recomeça.
	function P.onPoolReset(pass: PassState)
		pass.collectXpPool = 0
	end

	-- Missão cumprida (o serviço chama quando o resgate da missão deu certo).
	function P.awardMission(pass: PassState): number
		pass.xp += cfg.XpPerMission
		return cfg.XpPerMission
	end

	-- Participar de um evento: 5 XP se coletou pelo menos EventMinItems durante ele.
	function P.awardEvent(pass: PassState, itemsDuringEvent: number): number
		if itemsDuringEvent < cfg.EventMinItems then
			return 0
		end
		pass.xp += cfg.XpPerEvent
		return cfg.XpPerEvent
	end

	-- RECOMPENSAS -----------------------------------------------------------------

	function P.reward(tier: number, track: string): Reward?
		local list = if track == "premium" then cfg.Premium else cfg.Free
		local entry = list[tier]
		if not entry then
			return nil
		end
		-- cópia: quem recebe não mexe na tabela de config
		return { gems = entry.gems, pet = entry.pet }
	end

	-- Texto para a tela ("10 gemas", "Pet Foca", "Dragão Dourado").
	function P.rewardText(reward: Reward?): string
		if not reward then
			return ""
		end
		if reward.pet then
			local id, tier = string.match(reward.pet, "^(.+):(%d+)$")
			local grade = cfg.TierNames[(tonumber(tier) or 0) + 1] or ""
			local name = if grade ~= "" then string.format("%s %s", id or reward.pet, grade) else (id or reward.pet)
			return "Pet " .. name
		end
		return string.format("%d gemas", reward.gems or 0)
	end

	-- (pode resgatar, motivo). Motivos: "Invalid", "Locked", "Claimed", "NeedPass".
	function P.canClaim(pass: PassState, tier: number, track: string): (boolean, string?)
		if tier < 1 or tier > cfg.Tiers or (track ~= "free" and track ~= "premium") then
			return false, "Invalid"
		end
		if track == "premium" and not pass.premium then
			return false, "NeedPass"
		end
		if P.tierAt(pass) < tier then
			return false, "Locked"
		end
		local claimed = if track == "premium" then pass.claimedPremium else pass.claimedFree
		if claimed[tier] then
			return false, "Claimed"
		end
		return true, nil
	end

	-- Marca o resgate e devolve a recompensa exata do tier. Nil + motivo se não pode.
	-- A entrega (gemas/pet no perfil) é do serviço, com esta recompensa — nada aqui
	-- sorteia ou inventa: o que o jogador recebe é o que a tabela lista.
	function P.claim(pass: PassState, tier: number, track: string): (Reward?, string?)
		local ok, reason = P.canClaim(pass, tier, track)
		if not ok then
			return nil, reason
		end
		local claimed = if track == "premium" then pass.claimedPremium else pass.claimedFree
		claimed[tier] = true
		return P.reward(tier, track), nil
	end

	-- Tiers que dá para resgatar agora, nesta trilha.
	function P.claimable(pass: PassState, track: string): { number }
		local list = {}
		for tier = 1, cfg.Tiers do
			if P.canClaim(pass, tier, track) then
				table.insert(list, tier)
			end
		end
		return list
	end

	-- PERSISTÊNCIA ----------------------------------------------------------------
	-- O que o perfil salva: tudo, MENOS `premium` (a posse vem do Roblox a cada
	-- entrada, como nos outros passes). Campos exatos: seasonId, xp, claimedFree,
	-- claimedPremium, collectProgress, collectXpPool.
	function P.serialize(pass: PassState): any
		return {
			seasonId = pass.seasonId,
			xp = pass.xp,
			claimedFree = table.clone(pass.claimedFree),
			claimedPremium = table.clone(pass.claimedPremium),
			collectProgress = pass.collectProgress,
			collectXpPool = pass.collectXpPool,
		}
	end

	-- Lê o save (qualquer dado inválido vira o padrão); se for de outra temporada,
	-- volta zerado — progresso e recompensas não passam de uma temporada para outra.
	function P.restore(saved: any, seasonId: string): PassState
		local pass = P.newState(seasonId)
		if type(saved) ~= "table" or saved.seasonId ~= seasonId then
			return pass
		end
		pass.xp = math.floor(num(saved.xp, 0, 0))
		local function restoreClaimed(raw: any): { [number]: boolean }
			local out: { [number]: boolean } = {}
			if type(raw) == "table" then
				for tier = 1, cfg.Tiers do
					if raw[tier] == true then
						out[tier] = true
					end
				end
			end
			return out
		end
		pass.claimedFree = restoreClaimed(saved.claimedFree)
		pass.claimedPremium = restoreClaimed(saved.claimedPremium)
		pass.collectProgress = math.floor(num(saved.collectProgress, 0, 0)) % cfg.XpPerItems
		pass.collectXpPool = math.min(cfg.CollectXpPerPool, math.floor(num(saved.collectXpPool, 0, 0)))
		return pass
	end

	-- Tudo que o cliente precisa para desenhar a janela do passe.
	function P.snapshot(pass: PassState, season: any?, now: number): any
		local s = season or cfg.Season
		local tier = P.tierAt(pass)
		local into, needed = P.progress(pass)
		local tiers = {}
		for i = 1, cfg.Tiers do
			local freeOk = P.canClaim(pass, i, "free")
			local premOk = P.canClaim(pass, i, "premium")
			table.insert(tiers, {
				tier = i,
				xp = cfg.Thresholds[i],
				reached = tier >= i,
				free = P.reward(i, "free"),
				premium = P.reward(i, "premium"),
				freeClaimed = pass.claimedFree[i] == true,
				premiumClaimed = pass.claimedPremium[i] == true,
				freeClaimable = freeOk,
				premiumClaimable = premOk,
			})
		end
		return {
			seasonId = s.Id,
			seasonName = s.Name,
			status = P.status(s, now),
			timeLeft = P.timeLeft(s, now),
			xp = pass.xp,
			tier = tier,
			xpIntoTier = into,
			xpForNext = needed,
			premium = pass.premium,
			tiers = tiers,
		}
	end

	return P
end

return SeasonPass

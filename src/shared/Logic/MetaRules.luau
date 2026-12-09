--!strict
-- Tudo que fica fora da piscina: impulsos da loja, visuais, prêmio diário e
-- missões. Puro. Opera nos campos do estado do jogador (ver GameRules.State).

local MetaRules = {}

export type Mission = { kind: string, goal: number, progress: number }

function MetaRules.new(config: any)
	local M = {}

	local function find(list: { any }, id: string): any
		for _, item in list do
			if item.Id == id then
				return item
			end
		end
		return nil
	end

	-- IMPULSOS --------------------------------------------------------------
	function M.boostDef(id: string): any
		return find(config.Boosts, id)
	end

	function M.boostActive(state: any, id: string): boolean
		return (state.boosts[id] or 0) > 0
	end

	-- Comprar de novo soma tempo.
	function M.buyBoost(state: any, id: string): boolean
		local def = M.boostDef(id)
		if not def or state.gems < def.Gems then
			return false
		end
		state.gems -= def.Gems
		state.boosts[id] = (state.boosts[id] or 0) + def.Seconds
		return true
	end

	-- Corre o relógio. Retorna true se algum acabou agora.
	function M.tickBoosts(state: any, dt: number): boolean
		local ended = false
		for id, left in state.boosts do
			if left - dt <= 0 then
				state.boosts[id] = nil
				ended = true
			else
				state.boosts[id] = left - dt
			end
		end
		return ended
	end

	-- VISUAIS ---------------------------------------------------------------
	function M.cosmetic(id: string): any
		return find(config.Cosmetics, id)
	end

	-- Compra (se preciso) e passa a usar. Retorna (ok, motivo).
	function M.useCosmetic(state: any, id: string): (boolean, string?)
		local item = M.cosmetic(id)
		if not item then
			return false, "Unknown"
		end
		if item.Pass and not state.passes[item.Pass] then
			return false, "NeedVip"
		end
		local free = item.Coins == 0 and item.Gems == 0
		if not free and not state.owned[id] then
			if state.coins < item.Coins then
				return false, "NoCoins"
			end
			if state.gems < item.Gems then
				return false, "NoGems"
			end
			state.coins -= item.Coins
			state.gems -= item.Gems
			state.owned[id] = true
		end
		if item.Slot == "Skin" then
			state.skin = id
		else
			state.trail = id
		end
		return true, nil
	end

	-- DECORAÇÕES ------------------------------------------------------------
	function M.decorDef(id: string): any
		return find(config.Decorations, id)
	end

	-- Quantos enfeites o jogador já comprou.
	function M.charmCount(state: any): number
		local n = 0
		for _, item in config.Decorations do
			if state.decorations[item.Id] then
				n += 1
			end
		end
		return n
	end

	-- Charme em pontos percentuais inteiros (0..10): +2pp por enfeite, teto de 10pp.
	-- Inteiro de propósito: nada de 0.06 virando 6.0000001% no HUD.
	function M.charmPercent(state: any): number
		local per = math.floor(config.Charm.PerItem * 100 + 0.5)
		local cap = math.floor(config.Charm.Cap * 100 + 0.5)
		return math.min(M.charmCount(state) * per, cap)
	end

	-- Charme como fração para a venda (0..0.10).
	function M.charmBonus(state: any): number
		return M.charmPercent(state) / 100
	end

	-- Compra um enfeite com moedas. Retorna (ok, motivo).
	function M.buyDecoration(state: any, id: string): (boolean, string?)
		local item = M.decorDef(id)
		if not item then
			return false, "Unknown"
		end
		if state.decorations[id] then
			return false, "Owned"
		end
		if state.coins < item.Price then
			return false, "NoCoins"
		end
		state.coins -= item.Price
		state.decorations[id] = true
		return true, nil
	end

	-- PRÊMIO DIÁRIO ----------------------------------------------------------
	local function dayOf(now: number): number
		return math.floor(now / 86400)
	end

	-- (pode pegar hoje, qual dia da sequência será)
	function M.daily(state: any, now: number): (boolean, number)
		local today = dayOf(now)
		if state.dailyDay >= today then
			return false, state.streak
		end
		local streak = if state.dailyDay == today - 1 then state.streak + 1 else 1
		return true, streak
	end

	function M.claimDaily(state: any, now: number): number
		local ready, streak = M.daily(state, now)
		if not ready then
			return 0
		end
		local gems = config.Daily[(streak - 1) % #config.Daily + 1]
		state.dailyDay = dayOf(now)
		state.streak = streak
		state.gems += gems
		return gems
	end

	-- MISSÕES ---------------------------------------------------------------
	function M.missionDef(kind: string): any
		return find(config.Missions.List, kind)
	end

	-- A n-ésima missão é sempre a mesma: roda pelos tipos e a meta cresce a cada volta.
	function M.mission(n: number): Mission
		local list = config.Missions.List
		local def = list[(n - 1) % #list + 1]
		local round = (n - 1) // #list
		local goal = math.floor(def.Goal * (1 + config.Missions.Growth * math.min(round, 20)))
		return { kind = def.Id, goal = goal, progress = 0 }
	end

	function M.fillMissions(state: any)
		while #state.missions < config.Missions.Active do
			state.issued += 1
			table.insert(state.missions, M.mission(state.issued))
		end
	end

	function M.progress(state: any, kind: string, amount: number)
		for _, mission in state.missions do
			if mission.kind == kind then
				mission.progress = math.min(mission.goal, mission.progress + amount)
			end
		end
	end

	-- Retorna as gemas ganhas (0 se ainda não cumpriu).
	function M.claimMission(state: any, index: number): number
		local mission = state.missions[index]
		if not mission or mission.progress < mission.goal then
			return 0
		end
		local gems = M.missionDef(mission.kind).Gems
		state.gems += gems
		table.remove(state.missions, index)
		M.fillMissions(state)
		return gems
	end

	return M
end

return MetaRules

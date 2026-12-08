--!strict
-- Tudo que fica fora da piscina: impulsos da loja, visuais, construções da base, prêmio diário e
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

	-- BASE ------------------------------------------------------------------
	function M.building(id: string): any
		return find(config.Base.Buildings, id)
	end

	function M.level(state: any, id: string): number
		return state.buildings[id] or 0
	end

	-- Efeito de uma construção no nível atual (0 se não existe).
	function M.effect(state: any, id: string): number
		local level = M.level(state, id)
		return if level > 0 then M.building(id).Values[level] else 0
	end

	function M.buildCost(state: any, id: string): number?
		local def = M.building(id)
		return if def then def.Costs[M.level(state, id) + 1] else nil
	end

	function M.build(state: any, id: string): (boolean, string?)
		if not M.building(id) then
			return false, "Unknown"
		end
		local cost = M.buildCost(state, id)
		if not cost then
			return false, "MaxLevel"
		end
		if state.coins < cost then
			return false, "NoCoins"
		end
		state.coins -= cost
		state.buildings[id] = M.level(state, id) + 1
		return true, nil
	end

	-- A usina junta moedas no cofre, até o limite. `value` é quanto vale um item agora.
	function M.produce(state: any, value: number, seconds: number)
		local rate = M.effect(state, "Plant") * value
		if rate <= 0 or seconds <= 0 then
			return
		end
		local cap = rate * config.Base.BankSeconds
		state.bank = math.max(state.bank, math.min(cap, state.bank + rate * seconds))
	end

	function M.collectBank(state: any): number
		local amount = math.floor(state.bank)
		if amount <= 0 then
			return 0
		end
		state.bank -= amount
		state.coins += amount
		return amount
	end

	-- Ganho enquanto estava fora: metade do ritmo da usina, até as horas que a casa guarda.
	function M.offline(state: any, value: number, now: number): number
		local away = if state.lastSeen > 0 then now - state.lastSeen else 0
		local hours = M.effect(state, "House")
		local seconds = math.clamp(away, 0, hours * 3600)
		local gained = math.floor(M.effect(state, "Plant") * value * seconds * config.Base.OfflineFraction)
		state.coins += gained
		state.lastSeen = now
		return gained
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

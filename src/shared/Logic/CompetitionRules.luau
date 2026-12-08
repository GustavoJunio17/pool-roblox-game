--!strict
-- Regras puras dos eventos e das medalhas.

local CompetitionRules = {}

export type Slot = {
	running: boolean,
	index: number, -- número do evento (1, 2, 3...) em andamento ou próximo
	remaining: number, -- segundos até terminar (em andamento) ou começar
}

-- Em que ponto da agenda estamos, `elapsed` segundos depois de o servidor abrir.
function CompetitionRules.slot(elapsed: number, first: number, duration: number, gap: number): Slot
	if elapsed < first then
		return { running = false, index = 1, remaining = first - elapsed }
	end
	local cycle = duration + gap
	local since = elapsed - first
	local done = math.floor(since / cycle)
	local inside = since - done * cycle
	if inside < duration then
		return { running = true, index = done + 1, remaining = duration - inside }
	end
	return { running = false, index = done + 2, remaining = cycle - inside }
end

-- Aproveitamento na corrida (0..1): quanto coletou do máximo que o PRÓPRIO coletor permitia.
-- Assim um iniciante ativo ganha de um veterano parado.
function CompetitionRules.raceScore(current: number, items: number, rate: number, duration: number): number
	return math.min(1, current + items / (rate * duration))
end

export type Entry = { name: string, score: number }

-- Maior pontuação primeiro; empate por nome, para a ordem ser estável.
function CompetitionRules.ranking(scores: { Entry }): { Entry }
	local list = table.clone(scores)
	table.sort(list, function(a, b)
		if a.score == b.score then
			return a.name < b.name
		end
		return a.score > b.score
	end)
	return list
end

function CompetitionRules.clock(seconds: number): string
	local s = math.max(0, math.floor(seconds))
	return string.format("%d:%02d", s // 60, s % 60)
end

return CompetitionRules

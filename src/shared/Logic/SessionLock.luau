--!strict
-- Lock de sessão PURO: garante que só um servidor escreva o perfil de um jogador por vez.
-- O registro guardado no DataStore é { lock = { jobId, time }?, profile = dados? }.
-- `time` é renovado a cada salvamento; um lock sem renovação por `timeout` s é considerado abandonado
-- (o servidor dono caiu) e pode ser tomado.

local SessionLock = {}

export type Lock = { jobId: string, time: number }

export type Record = { lock: Lock?, profile: any? }

-- Tenta adquirir o lock. Retorna (novoRegistro, nil) ou (nil, "Locked").
function SessionLock.tryAcquire(record: Record?, jobId: string, now: number, timeout: number): (Record?, string?)
	local lock = if record then record.lock else nil
	if lock and lock.jobId ~= jobId and now - lock.time < timeout then
		return nil, "Locked"
	end
	return { lock = { jobId = jobId, time = now }, profile = if record then record.profile else nil }, nil
end

-- Grava `profile` se este servidor ainda for o dono (ou o lock estiver livre). `release` solta o lock.
-- Retorna (novoRegistro, nil) ou (nil, "Lost") se outro servidor tomou o lock.
function SessionLock.tryUpdate(record: Record?, jobId: string, now: number, profile: any, release: boolean): (Record?, string?)
	local lock = if record then record.lock else nil
	if lock and lock.jobId ~= jobId then
		return nil, "Lost"
	end
	return { lock = if release then nil else { jobId = jobId, time = now }, profile = profile }, nil
end

return SessionLock

--!strict
-- Fluxo de carregar/salvar perfis com lock de sessão e novas tentativas, SEM depender do Roblox:
-- o DataStore entra por um adaptador (`Store`), então tudo é testável com um armazenamento falso.

local ProfileManager = {}
ProfileManager.__index = ProfileManager

-- `update` executa uma atualização atômica (UpdateAsync). Retorna true se a CHAMADA funcionou
-- (mesmo que o transform tenha cancelado devolvendo nil); false em erro do DataStore.
export type Store = {
	update: (key: string, transform: (old: any) -> any) -> boolean,
}

-- Regras de lock injetadas (SessionLock), para este módulo não depender de `script`.
export type LockApi = {
	tryAcquire: (record: any, jobId: string, now: number, timeout: number) -> (any, string?),
	tryUpdate: (record: any, jobId: string, now: number, profile: any, release: boolean) -> (any, string?),
}

export type Options = {
	lock: LockApi,
	jobId: string,
	lockTimeout: number,
	errorRetries: number,
	errorDelay: number,
	lockRetries: number,
	lockDelay: number,
	now: () -> number,
	wait: (seconds: number) -> (),
}

export type ProfileManager = typeof(setmetatable({} :: { _store: Store, _o: Options }, ProfileManager))

function ProfileManager.new(store: Store, options: Options): ProfileManager
	return setmetatable({ _store = store, _o = options }, ProfileManager)
end

-- Adquire o lock e devolve ("ok", perfilGuardadoOuNil) | ("locked", nil) | ("error", nil).
function ProfileManager.load(self: ProfileManager, key: string): (string, any)
	local o = self._o
	local errors = 0
	local lockedTries = 0
	while true do
		local acquired = false
		local profile: any = nil
		local ok = self._store.update(key, function(old: any): any
			acquired = false -- o transform pode rodar de novo em caso de conflito
			local rec = o.lock.tryAcquire(old, o.jobId, o.now(), o.lockTimeout)
			if rec == nil then
				return nil
			end
			acquired = true
			profile = rec.profile
			return rec
		end)
		if not ok then
			errors += 1
			if errors > o.errorRetries then
				return "error", nil
			end
			o.wait(o.errorDelay * 2 ^ (errors - 1))
		elseif acquired then
			return "ok", profile
		else
			lockedTries += 1
			if lockedTries > o.lockRetries then
				return "locked", nil
			end
			o.wait(o.lockDelay)
		end
	end
end

-- Salva o perfil renovando o lock (ou soltando-o, se `release`).
-- Retorna "ok" | "lost" (outro servidor tomou o lock: NÃO sobrescreve) | "error".
function ProfileManager.save(self: ProfileManager, key: string, profile: any, release: boolean): string
	local o = self._o
	local errors = 0
	while true do
		local saved = false
		local ok = self._store.update(key, function(old: any): any
			saved = false
			local rec = o.lock.tryUpdate(old, o.jobId, o.now(), profile, release)
			if rec == nil then
				return nil
			end
			saved = true
			return rec
		end)
		if not ok then
			errors += 1
			if errors > o.errorRetries then
				return "error"
			end
			o.wait(o.errorDelay * 2 ^ (errors - 1))
		elseif saved then
			return "ok"
		else
			return "lost"
		end
	end
end

return ProfileManager

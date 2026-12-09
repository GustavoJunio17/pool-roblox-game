--!strict
-- Logger leve com níveis. Uso: local log = Logger.new("EconomyService"); log:info("...")

local Logger = {}
Logger.__index = Logger

export type Level = "debug" | "info" | "warn" | "error"
export type Logger = typeof(setmetatable({} :: { _tag: string }, Logger))

local LEVEL_ORDER: { [string]: number } = { debug = 1, info = 2, warn = 3, error = 4 }
local minLevel: number = LEVEL_ORDER.info

-- `warn` existe no Roblox, mas não está declarado nas definições de tipo do
-- projeto (check.ps1 quebra com "Unknown global 'warn'"); pega via _G, com
-- print de fallback fora do Roblox.
local warnGlobal = rawget(_G, "warn") or print

function Logger.setMinLevel(level: Level)
	minLevel = LEVEL_ORDER[level]
end

function Logger.new(tag: string): Logger
	return setmetatable({ _tag = tag }, Logger)
end

local function emit(self: Logger, level: Level, message: string)
	if LEVEL_ORDER[level] < minLevel then
		return
	end
	local line = string.format("[%s][%s] %s", string.upper(level), self._tag, message)
	if level == "warn" or level == "error" then
		warnGlobal(line)
	else
		print(line)
	end
end

function Logger.debug(self: Logger, message: string) emit(self, "debug", message) end
function Logger.info(self: Logger, message: string) emit(self, "info", message) end
function Logger.warn(self: Logger, message: string) emit(self, "warn", message) end
function Logger.error(self: Logger, message: string) emit(self, "error", message) end

return Logger

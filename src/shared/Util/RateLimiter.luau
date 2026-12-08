--!strict
-- Limitador de janela fixa, puro (relógio injetável) para ser testável fora do Roblox.

local RateLimiter = {}
RateLimiter.__index = RateLimiter

type Bucket = { windowStart: number, count: number }
export type RateLimiter = typeof(setmetatable(
	{} :: { _max: number, _window: number, _clock: () -> number, _buckets: { [any]: Bucket } },
	RateLimiter
))

function RateLimiter.new(maxPerWindow: number, windowSeconds: number, clock: (() -> number)?): RateLimiter
	assert(maxPerWindow > 0 and windowSeconds > 0, "RateLimiter: parâmetros inválidos")
	return setmetatable({
		_max = maxPerWindow,
		_window = windowSeconds,
		_clock = clock or os.clock,
		_buckets = {},
	}, RateLimiter)
end

function RateLimiter.allow(self: RateLimiter, key: any): boolean
	local now = self._clock()
	local bucket = self._buckets[key]
	if bucket == nil or now - bucket.windowStart >= self._window then
		self._buckets[key] = { windowStart = now, count = 1 }
		return true
	end
	if bucket.count >= self._max then
		return false
	end
	bucket.count += 1
	return true
end

function RateLimiter.clear(self: RateLimiter, key: any)
	self._buckets[key] = nil
end

return RateLimiter

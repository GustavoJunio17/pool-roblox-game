--!strict
-- Formatação compacta para a UI (1.2K, 3.45M...). Puro.

local NumberFormat = {}

local SUFFIXES = { "", "K", "M", "B", "T", "Qa", "Qi" }

function NumberFormat.compact(n: number): string
	if n ~= n then
		return "0"
	end
	if n < 0 then
		return "-" .. NumberFormat.compact(-n)
	end
	if n == math.huge then
		return "MAX"
	end
	if n < 1000 then
		return string.format("%d", math.floor(n))
	end
	local idx = 1
	local v = n
	while v >= 1000 and idx < #SUFFIXES do
		v /= 1000
		idx += 1
	end
	local text
	if v < 10 then
		text = string.format("%.2f", math.floor(v * 100) / 100)
	elseif v < 100 then
		text = string.format("%.1f", math.floor(v * 10) / 10)
	else
		text = string.format("%d", math.floor(v))
	end
	return text .. SUFFIXES[idx]
end

-- Número inteiro com separador de milhar (9.998), para contagens que precisam ser exatas.
function NumberFormat.full(n: number): string
	local text = tostring(math.max(0, math.floor(n)))
	local result = string.reverse((string.gsub(string.reverse(text), "(%d%d%d)", "%1.")))
	return (string.gsub(result, "^%.", ""))
end

-- Taxa por segundo: uma casa decimal quando pequena.
function NumberFormat.rate(n: number): string
	if n < 10 then
		return string.format("%.1f", math.floor(n * 10) / 10)
	end
	return NumberFormat.compact(n)
end

return NumberFormat

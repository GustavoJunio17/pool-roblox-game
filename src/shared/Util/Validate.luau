--!strict
-- Validação de payloads de remotes (valores vindos do cliente nunca são confiáveis).

local Validate = {}

-- Inteiro finito em [min, max] ou nil.
function Validate.integer(value: any, min: number, max: number): number?
	if type(value) ~= "number" then
		return nil
	end
	if value ~= value or value < min or value > max or math.floor(value) ~= value then
		return nil
	end
	return value
end

-- String presente na lista permitida ou nil.
function Validate.oneOf(value: any, allowed: { string }): string?
	if type(value) ~= "string" then
		return nil
	end
	if table.find(allowed, value) == nil then
		return nil
	end
	return value
end

return Validate

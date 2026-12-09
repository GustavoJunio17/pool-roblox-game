--!strict
-- Regras de spawn e de lote salvo. Puro: só tabelas e números, sem tipos do Roblox.
-- O lote é guardado no save (campo `plot`, ver DataService): quem volta com o lote salvo
-- e livre tem o lote de volta sem escolher; quem não tem lote (save antigo ou novo
-- jogador) nasce na praça e escolhe. A troca de lote nunca é permitida (ver D-050):
-- a piscina, o jardim e o progresso são todos endereçados pelo índice do lote.

local SpawnRules = {}

-- Lote salvo, se for um índice válido (1..count). Qualquer outra coisa — save antigo
-- sem o campo, número fora do alcance, texto — devolve nil e o jogador escolhe.
function SpawnRules.savedPlot(data: any, count: number): number?
	if type(data) ~= "table" then
		return nil
	end
	local plot = data.plot
	if type(plot) ~= "number" or plot ~= math.floor(plot) or plot < 1 or plot > count then
		return nil
	end
	return plot
end

return SpawnRules

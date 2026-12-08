--!strict
-- Passos do tutorial. Puro; o servidor avança o passo conforme o que o jogador realmente fez.

local Tutorial = {}

Tutorial.DONE = 5

Tutorial.Texts = {
	"Entre na sua piscina para começar a coletar",
	"Ande pelas bolinhas até encher a mochila",
	"Mochila cheia! Pise na área verde para vender",
	"Abra Melhorias no menu e compre uma",
}

function Tutorial.advance(step: number, event: string): number
	if event == "collected" and step == 1 then
		return 2
	elseif event == "full" and step <= 2 then
		return 3
	elseif event == "sold" and step <= 3 then
		return 4
	elseif event == "bought" and step == 4 then
		return Tutorial.DONE
	end
	return step
end

return Tutorial

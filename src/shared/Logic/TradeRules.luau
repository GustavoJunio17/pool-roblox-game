--!strict
-- Regras de troca (v0.19.0): Trade Plaza — dois jogadores do mesmo servidor trocam
-- pets, estátuas e amostras de bolinha mutada, com guia de valor em pontos. Puro: não
-- toca em Players nem em RemoteEvents; o servidor (TradeService) resolve quem é quem
-- e executa, e o cliente (TradeController) só mostra a janela.
--
-- AMOSTRA ("Amostra"): a v0.18.0 deixou o presente de bolinha de fora porque bolinha
-- não tem inventário — ela mora na piscina. A troca de bolinha mutada usa o mesmo
-- raciocínio, com um passo a mais: quando o jogador coleta de uma célula mutada, uma
-- parte dos itens mutados vira "Amostra" num inventário só de troca (grantSamples,
-- chamado pelo servidor a partir da coleta manual). A amostra NÃO é bolinha: ela não
-- tem valor de venda, não entra na mochila e não muda a contagem real (1 item
-- coletado continua sendo 1 item). Ela é só o souvenir da mutação — o que circula na
-- troca é a prova de que o jogador pegou aquela mutação, não a bolinha em si. Por
-- isso o valor dela no guia vem só do multiplicador da variante.
--
-- A troca nunca mexe em moedas, gemas, Robux, tempo de fase nem medalha: os dois
-- lados trocam só itens, e o guia de valor é em pontos relativos, nunca em dinheiro
-- real. Pet equipado desequipa sozinho ao sair (como o presente, D-055); estátua no
-- pedestal sai do pedestal sozinha ao sair. A execução é atômica: valida as duas
-- ofertas inteiras antes de mover qualquer item — se algo mudou entre a oferta e a
-- confirmação (vendeu, fundiu, equipou), nada se move.

local PetRulesModule = if script ~= nil then require(script.Parent.PetRules) else require("./PetRules")
local StatueRulesModule = if script ~= nil then require(script.Parent.StatueRules) else require("./StatueRules")
local MutationsModule = if script ~= nil then require(script.Parent.Mutations) else require("./Mutations")

local TradeRules = {}

export type Line = { kind: string, key: string, n: number }
export type Offer = { Line }
-- Bundle = tudo que uma troca pode mover de um jogador. `samples` pode ser nil em
-- saves antigos (a troca ainda não existia): quem lê normaliza para {}.
export type Bundle = {
	pets: any,
	equipped: { string },
	statues: any,
	pedestals: { string },
	samples: { [string]: number }?,
}
export type Session = {
	id: number,
	a: number, -- UserId de quem convidou
	b: number, -- UserId de quem foi convidado
	offerA: Offer,
	offerB: Offer,
	confirmA: boolean,
	confirmB: boolean,
	status: string, -- "open" | "done" | "cancelled"
	createdAt: number,
	updatedAt: number,
}

-- Números de design da troca. Ficam aqui (e não em Game.luau) porque esta frente
-- não pode editar arquivos existentes — o coordenador move a tabela para
-- Game.Trade na integração; os nomes e os valores são os mesmos.
TradeRules.DEFAULTS = {
	MaxOfferLines = 6, -- linhas por lado numa oferta (6 pets, 6 estátuas, 6 amostras...)
	MaxSamples = 20, -- amostras guardadas por jogador (o excedente se perde)
	SampleChancePerItem = 0.05, -- chance de cada item mutado coletado virar 1 amostra
	CooldownSeconds = 10, -- entre uma troca concluída e a próxima, por jogador
	SessionTimeoutSeconds = 120, -- sessão aberta sem ação expira
	PetRarityBase = { Comum = 10, Raro = 25, ["Épico"] = 60, ["Lendário"] = 150 },
	StatueBase = 20, -- pontos de uma estátua Comum Normal (raridade e grau multiplicam)
	SampleBase = 5, -- pontos por unidade de multiplicador da variante (Dourada = 50)
}

function TradeRules.new(config: any): any
	local T = {}
	local D = if config and config.Trade then config.Trade else TradeRules.DEFAULTS
	local Pets = PetRulesModule.new(config)
	local Statues = StatueRulesModule.new(config)
	local Mutations = MutationsModule.new(config)
	T.Pets = Pets
	T.Statues = Statues
	T.Mutations = Mutations

	-- Inventário de amostras vazio: { [variante] = quantidade }.
	function T.newSamples(): { [string]: number }
		return {}
	end

	-- Quantas amostras o jogador guarda (teto: MaxSamples).
	function T.sampleCount(samples: { [string]: number }?): number
		local total = 0
		if samples then
			for _, n in samples do
				total += n
			end
		end
		return total
	end

	-- Lê amostras salvas: só variantes conhecidas, quantidades sãs, até o teto.
	function T.restoreSamples(saved: any): { [string]: number }
		local out: { [string]: number } = {}
		local total = 0
		if type(saved) ~= "table" then
			return out
		end
		for id, n in saved do
			if type(id) == "string" and Mutations.variant(id)
				and type(n) == "number" and n >= 1 then
				local take = math.min(math.floor(n), D.MaxSamples - total)
				if take > 0 then
					out[id] = take
					total += take
				end
			end
		end
		return out
	end

	-- Da coleta manual para o inventário de troca: `mutated` é o mapa { [variante] =
	-- itens coletados } que o PoolRules devolve (o mesmo que alimenta o jackpot).
	-- Cada item mutado tem SampleChancePerItem de virar 1 amostra daquela variante;
	-- o sorteio usa o `rng` injetado (sem ele, math.random). Só a coleta manual dá
	-- amostra — pet ajudante e Coletor Automático não — para a amostra continuar
	-- sendo prova de que o jogador estava lá sugando a célula mutada. Retorna o que
	-- foi concedido, { [variante] = n }; o que passa do teto se perde.
	function T.grantSamples(samples: { [string]: number }, mutated: { [string]: number }, rng: (() -> number)?): { [string]: number }
		local random: () -> number = rng or math.random
		local granted: { [string]: number } = {}
		for variant, count in mutated do
			if Mutations.variant(variant) and count > 0 then
				local expected = count * D.SampleChancePerItem
				local whole = math.floor(expected)
				local n = whole + (if random() < expected - whole then 1 else 0)
				n = math.min(n, D.MaxSamples - T.sampleCount(samples))
				if n > 0 then
					samples[variant] = (samples[variant] or 0) + n
					granted[variant] = n
				end
			end
		end
		return granted
	end

	-- Guia de valor (pontos relativos, nunca dinheiro): o valor de um item é o que
	-- ele custaria para conseguir de novo — raridade e força no pet, raridade e
	-- grau na estátua, multiplicador na amostra. O nível do pet conta (poder =
	-- grau x nível, o mesmo de PetRules.power).
	function T.valuePet(key: string, xp: number): number
		local id, _tier = Pets.parse(key)
		local definition = Pets.definition(id)
		if not definition then
			return 0
		end
		local base = D.PetRarityBase[definition.Rarity] or D.PetRarityBase.Comum
		return math.floor(base * Pets.power(key, xp) + 0.5)
	end

	function T.valueStatue(key: string): number
		if not Statues.valid(key) then
			return 0
		end
		local _id, rarity, grade = Statues.parse(key)
		local rarityDef = Statues.rarityDef(rarity)
		if not rarityDef then
			return 0
		end
		local gradeDef = StatueRulesModule.GRADES[grade + 1]
		if not gradeDef then
			return 0
		end
		return math.floor(D.StatueBase * rarityDef.Mult * gradeDef.Mult + 0.5)
	end

	function T.valueSample(variantId: string): number
		local variant = Mutations.variant(variantId)
		if not variant then
			return 0
		end
		return D.SampleBase * variant.Mult
	end

	-- Valor de uma linha da oferta. `inv` é o inventário de pets de quem oferece
	-- (o XP do pet sai daí); sem ele, o pet vale como nível 1.
	function T.valueLine(line: Line, inv: any?): number
		local n = line.n or 1
		if line.kind == "pet" then
			local xp = 0
			if inv then
				local entry = inv[line.key]
				if entry then
					xp = entry.xp
				end
			end
			return T.valuePet(line.key, xp) * n
		elseif line.kind == "statue" then
			return T.valueStatue(line.key) * n
		elseif line.kind == "sample" then
			return T.valueSample(line.key) * n
		end
		return 0
	end

	function T.offerValue(offer: Offer, inv: any?): number
		local total = 0
		for _, line in offer do
			total += T.valueLine(line, inv)
		end
		return total
	end

	-- Nome para mostrar na janela. Pet: "Dragão Dourado"; estátua: "Coletor Lendário
	-- Dourado"; amostra: "Dourada (Amostra)".
	function T.lineTitle(line: Line): string
		if line.kind == "pet" then
			local id, tier = Pets.parse(line.key)
			local tierName = config.Pets.Tiers[tier + 1].Name
			return if tierName == "" then id else id .. " " .. tierName
		elseif line.kind == "statue" then
			return Statues.title(line.key)
		elseif line.kind == "sample" then
			return line.key .. " (Amostra)"
		end
		return line.key
	end

	-- Segunda linha do cartão: raridade e nível do pet, buff da estátua, ou o que a
	-- amostra prova. `inv` é o inventário de pets de quem oferece.
	function T.lineDetail(line: Line, inv: any?): string
		if line.kind == "pet" then
			local id, _tier = Pets.parse(line.key)
			local definition = Pets.definition(id)
			local xp = 0
			if inv then
				local entry = inv[line.key]
				if entry then
					xp = entry.xp
				end
			end
			local level = Pets.level(xp)
			return (if definition then definition.Rarity else "?") .. " · Nv " .. level
		elseif line.kind == "statue" then
			local id, _rarity, _grade = Statues.parse(line.key)
			local definition = Statues.definition(id)
			return if definition then "Buff: " .. definition.Buff else ""
		elseif line.kind == "sample" then
			local variant = Mutations.variant(line.key)
			return if variant then "Mutação x" .. variant.Mult .. " · sem valor de venda" else ""
		end
		return ""
	end

	-- Uma linha da oferta, pronta para mandar ao cliente.
	function T.describeLine(line: Line, inv: any?): any
		return {
			kind = line.kind,
			key = line.key,
			n = line.n,
			title = T.lineTitle(line),
			detail = T.lineDetail(line, inv),
			value = T.valueLine(line, inv),
		}
	end

	-- Guia de valor completo para a aba da janela: todos os itens trocáveis com o
	-- valor no nível/grau base, do maior para o menor. Pets nos 3 graus, estátuas
	-- no grau Normal (o grau multiplica: Dourada x2,2, Arco-íris x5) e amostras.
	function T.guideEntries(): { any }
		local entries: { any } = {}
		for _, pet in config.Pets.List do
			for tier = 0, 2 do
				local key = Pets.key(pet.Id, tier)
				table.insert(entries, {
					kind = "pet",
					key = key,
					title = T.lineTitle({ kind = "pet", key = key, n = 1 }),
					detail = pet.Rarity .. " · Nv 1",
					value = T.valuePet(key, 0),
				})
			end
		end
		for _, type in config.Statues.Types do
			for _, rarity in config.Statues.Rarities do
				local key = Statues.key(type.Id, rarity.Name, 0)
				table.insert(entries, {
					kind = "statue",
					key = key,
					title = Statues.title(key),
					detail = "Buff: " .. type.Buff,
					value = T.valueStatue(key),
				})
			end
		end
		for _, variant in config.Mutations.Variants do
			table.insert(entries, {
				kind = "sample",
				key = variant.Id,
				title = variant.Id .. " (Amostra)",
				detail = "Mutação x" .. variant.Mult,
				value = T.valueSample(variant.Id),
			})
		end
		table.sort(entries, function(a, b)
			if a.value == b.value then
				return a.title < b.title
			end
			return a.value > b.value
		end)
		return entries
	end

	local function pedestalCount(pedestals: { string }, key: string): number
		local count = 0
		for _, slot in pedestals do
			if slot == key then
				count += 1
			end
		end
		return count
	end

	local function norm(bundle: Bundle): Bundle
		if bundle.samples == nil then
			bundle.samples = {}
		end
		return bundle
	end

	-- Valida UMA oferta contra o inventário atual de quem oferece. Devolve
	-- (true) ou (false, motivo): "empty" (nada oferecido), "tooManyLines",
	-- "badKind"/"badCount"/"badPet"/"badStatue"/"badSample" (linha inválida) ou
	-- "notOwned" (não tem o suficiente — conta o que está equipado/no pedestal,
	-- porque a troca desequipa/tira sozinha).
	function T.validateOffer(bundle: Bundle, offer: Offer): (boolean, string?)
		norm(bundle)
		if #offer == 0 then
			return false, "empty"
		end
		if #offer > D.MaxOfferLines then
			return false, "tooManyLines"
		end
		local petNeed: { [string]: number } = {}
		local statueNeed: { [string]: number } = {}
		local sampleNeed: { [string]: number } = {}
		for _, line in offer do
			if line.kind ~= "pet" and line.kind ~= "statue" and line.kind ~= "sample" then
				return false, "badKind"
			end
			if type(line.n) ~= "number" or line.n < 1 or line.n ~= math.floor(line.n) then
				return false, "badCount"
			end
			if line.kind == "pet" then
				if not Pets.valid(line.key) then
					return false, "badPet"
				end
				petNeed[line.key] = (petNeed[line.key] or 0) + line.n
			elseif line.kind == "statue" then
				if not Statues.valid(line.key) then
					return false, "badStatue"
				end
				statueNeed[line.key] = (statueNeed[line.key] or 0) + line.n
			else
				if not Mutations.variant(line.key) then
					return false, "badSample"
				end
				sampleNeed[line.key] = (sampleNeed[line.key] or 0) + line.n
			end
		end
		for key, need in petNeed do
			local entry = bundle.pets[key]
			if not entry or entry.n < need then
				return false, "notOwned"
			end
		end
		for key, need in statueNeed do
			local have = (bundle.statues[key] or 0) + pedestalCount(bundle.pedestals, key)
			if have < need then
				return false, "notOwned"
			end
		end
		for key, need in sampleNeed do
			if ((bundle.samples :: { [string]: number })[key] or 0) < need then
				return false, "notOwned"
			end
		end
		return true
	end

	-- Sessão: uma troca entre dois jogadores. `now` é os.clock() (servidor).
	function T.newSession(id: number, a: number, b: number, now: number): Session
		return {
			id = id,
			a = a,
			b = b,
			offerA = {},
			offerB = {},
			confirmA = false,
			confirmB = false,
			status = "open",
			createdAt = now,
			updatedAt = now,
		}
	end

	function T.sideOf(session: Session, userId: number): string?
		if userId == session.a then
			return "a"
		elseif userId == session.b then
			return "b"
		end
		return nil
	end

	local function offerOf(session: Session, side: string): Offer
		return if side == "a" then session.offerA else session.offerB
	end

	-- Adiciona uma linha à oferta do lado. Só valida o formato da linha; a posse
	-- é validada de novo na execução (o item pode mudar entre a oferta e o
	-- confirm). Mudar a oferta desconfirma os dois lados: ninguém confirma algo
	-- que não viu. Retorna false se a linha é inválida ou a sessão não está aberta.
	function T.addLine(session: Session, side: string, line: Line, now: number): boolean
		if session.status ~= "open" then
			return false
		end
		if line.kind ~= "pet" and line.kind ~= "statue" and line.kind ~= "sample" then
			return false
		end
		if type(line.n) ~= "number" or line.n < 1 or line.n ~= math.floor(line.n) then
			return false
		end
		if line.kind == "pet" and not Pets.valid(line.key) then
			return false
		elseif line.kind == "statue" and not Statues.valid(line.key) then
			return false
		elseif line.kind == "sample" and not Mutations.variant(line.key) then
			return false
		end
		local offer = offerOf(session, side)
		if #offer >= D.MaxOfferLines then
			return false
		end
		table.insert(offer, { kind = line.kind :: string, key = line.key, n = line.n })
		session.confirmA = false
		session.confirmB = false
		session.updatedAt = now
		return true
	end

	function T.removeLine(session: Session, side: string, index: number, now: number): boolean
		if session.status ~= "open" then
			return false
		end
		local offer = offerOf(session, side)
		if index < 1 or index > #offer then
			return false
		end
		table.remove(offer, index)
		session.confirmA = false
		session.confirmB = false
		session.updatedAt = now
		return true
	end

	-- Confirma o lado. Retorna true quando os dois lados já confirmaram (pronto
	-- para executar). Confirmar não executa: quem executa é o servidor, que
	-- valida tudo de novo na hora.
	function T.confirm(session: Session, side: string, now: number): boolean
		if session.status ~= "open" then
			return false
		end
		if side == "a" then
			session.confirmA = true
		else
			session.confirmB = true
		end
		session.updatedAt = now
		return session.confirmA and session.confirmB
	end

	function T.cancel(session: Session)
		session.status = "cancelled"
	end

	function T.expired(session: Session, now: number): boolean
		return session.status == "open" and now - session.updatedAt >= D.SessionTimeoutSeconds
	end

	-- Pode executar? Sessão aberta, os dois confirmaram e as duas ofertas passam
	-- na validação contra os inventários ATUAIS (não os da hora da oferta).
	function T.canExecute(session: Session, bundleA: Bundle, bundleB: Bundle): (boolean, string?)
		if session.status ~= "open" then
			return false, "notOpen"
		end
		if not session.confirmA or not session.confirmB then
			return false, "notConfirmed"
		end
		local ok, reason = T.validateOffer(bundleA, session.offerA)
		if not ok then
			return false, reason
		end
		return T.validateOffer(bundleB, session.offerB)
	end

	local function movePet(fromB: Bundle, toB: Bundle, key: string)
		local entry = fromB.pets[key]
		local xp = entry.xp
		entry.n -= 1
		if entry.n <= 0 then
			fromB.pets[key] = nil
		end
		-- desequipa sozinho, como o presente (D-055)
		Pets.unequip(fromB.equipped, key)
		Pets.add(toB.pets, key, xp)
	end

	local function moveStatue(fromB: Bundle, toB: Bundle, key: string)
		if (fromB.statues[key] or 0) >= 1 then
			Statues.remove(fromB.statues, key, 1)
		else
			-- estava no pedestal: tira de lá (o pedestal fica vazio, sem buff)
			for i, slot in fromB.pedestals do
				if slot == key then
					fromB.pedestals[i] = ""
					break
				end
			end
		end
		local id, rarity, grade = Statues.parse(key)
		Statues.add(toB.statues, id, rarity, grade)
	end

	local function moveSample(fromB: Bundle, toB: Bundle, key: string, n: number)
		local samples = norm(fromB).samples :: { [string]: number }
		samples[key] -= n
		if samples[key] <= 0 then
			samples[key] = nil
		end
		local toSamples = norm(toB).samples :: { [string]: number }
		toSamples[key] = (toSamples[key] or 0) + n
	end

	-- Executa a troca: valida as duas ofertas inteiras e só depois move os itens.
	-- Se qualquer validação falhar, nada se move e a sessão continua aberta (os
	-- dois lados precisam confirmar de novo). Em sucesso, a sessão fica "done".
	function T.execute(session: Session, bundleA: Bundle, bundleB: Bundle): (boolean, string?)
		norm(bundleA)
		norm(bundleB)
		local ok, reason = T.canExecute(session, bundleA, bundleB)
		if not ok then
			return false, reason
		end
		for _, line in session.offerA do
			for _ = 1, line.n do
				if line.kind == "pet" then
					movePet(bundleA, bundleB, line.key)
				elseif line.kind == "statue" then
					moveStatue(bundleA, bundleB, line.key)
				else
					moveSample(bundleA, bundleB, line.key, 1)
				end
			end
		end
		for _, line in session.offerB do
			for _ = 1, line.n do
				if line.kind == "pet" then
					movePet(bundleB, bundleA, line.key)
				elseif line.kind == "statue" then
					moveStatue(bundleB, bundleA, line.key)
				else
					moveSample(bundleB, bundleA, line.key, 1)
				end
			end
		end
		session.status = "done"
		return true
	end

	-- Cooldown: 10 s por jogador entre uma troca concluída e a próxima.
	function T.cooldownOk(lastTradeAt: number?, now: number): boolean
		return lastTradeAt == nil or now - lastTradeAt >= D.CooldownSeconds
	end

	-- Visão da sessão para mandar ao cliente: ofertas com título, detalhe e valor
	-- por linha, totais dos dois lados e quem já confirmou. `nameA`/`nameB` são os
	-- DisplayNames (o módulo puro não conhece Players).
	function T.snapshot(session: Session, bundleA: Bundle, bundleB: Bundle, nameA: string, nameB: string): any
		local function describe(offer: Offer, inv: any)
			local out: { any } = {}
			for _, line in offer do
				table.insert(out, T.describeLine(line, inv))
			end
			return out
		end
		return {
			id = session.id,
			status = session.status,
			a = session.a,
			b = session.b,
			nameA = nameA,
			nameB = nameB,
			offerA = describe(session.offerA, bundleA.pets),
			offerB = describe(session.offerB, bundleB.pets),
			valueA = T.offerValue(session.offerA, bundleA.pets),
			valueB = T.offerValue(session.offerB, bundleB.pets),
			confirmA = session.confirmA,
			confirmB = session.confirmB,
		}
	end

	return T
end

return TradeRules

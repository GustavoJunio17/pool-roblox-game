--!strict
-- Todos os números de design ficam aqui. Módulo puro (sem tipos do Roblox) para rodar nos testes.
-- Depois de mexer na economia, rode: C:\Tools\luau\luau.exe tests/sim_economy.luau

-- Como o item escorre: Step = degrau que ele aguenta antes de cair (menor = mais líquido);
-- Moves = quantos caem por passo; Seconds = duração da queda; Hop = altura do pulo; Roll = quanto gira;
-- Push = quanto é empurrado por quem passa no meio.
export type Flow = { Step: number, Moves: number, Seconds: number, Hop: number, Roll: number, Push: number }

export type Theme = {
	Name: string,
	Item: string, -- nome no plural; também escolhe os modelos em client/Lib/Items
	Colors: { { number } }, -- RGB 0-255
	Flow: Flow,
}

export type Upgrade = {
	Id: string,
	Name: string,
	Description: string,
	Base: number, -- valor no nível 0
	Growth: number, -- multiplicador por nível (modo "mult")
	Step: number, -- soma por nível (modo "add")
	Mode: "mult" | "add" | "mixed",
	Cost: number,
	CostGrowth: number,
	MaxLevel: number,
}

export type Product = {
	Id: string,
	Name: string,
	Description: string,
	Price: number,
	ProductId: number,
	Pools: number?,
	Boosts: { string }?,
	Seconds: number?,
	Pet: string?,
	Statue: { Id: string, Rarity: string, Grade: number }?,
}

export type Decoration = {
	Id: string,
	Name: string,
	Description: string,
	Price: number, -- moedas; compra única, vale para sempre (rebirth não apaga)
}

local decorations: { Decoration } = {
	{ Id = "Torch", Name = "Tocha tiki", Description = "Chama e luz nas 4 quinas do deck", Price = 300 },
	{ Id = "Lounger", Name = "Espreguiçadeira", Description = "2 espreguiçadeiras de madeira ao lado do deck", Price = 500 },
	{ Id = "FirePit", Name = "Fogueira", Description = "Anel de pedras com fogo e 3 bancos", Price = 800 },
	{ Id = "Deck", Name = "Deck ampliado", Description = "Deck mais largo, canto de descanso e entrada maior", Price = 1500 },
	{ Id = "MiniPool", Name = "Mini-piscina de bolinhas", Description = "Poço decorativo de bolinhas com borda de pedras", Price = 2500 },
	{ Id = "Spa", Name = "Spa de bolinhas", Description = "Poço redondo de bolinhas grudado na piscina", Price = 3000 },
}

export type Cosmetic = {
	Id: string,
	Slot: string,
	Name: string,
	Pass: string?,
	Coins: number,
	Gems: number,
	Body: { number },
	Hose: { number },
}

export type SeasonReward = { gems: number?, pet: string? }
export type ZoneGate = { Rebirths: number, Missions: number }
export type ZoneFormat = {
	Id: string,
	Name: string,
	Description: string,
	Zone: string,
	Rate: number,
	Value: number,
	Gate: ZoneGate?,
}
export type ZoneTheme = {
	Id: string,
	Name: string,
	Description: string,
	Rate: number,
	Value: number,
	Speed: number,
	Pristine: boolean,
	Gate: ZoneGate?,
}

local themes: { Theme } = {
	{ Name = "Piscina de Bolinhas", Item = "bolinhas", Flow = { Step = 1, Moves = 60, Seconds = 0.35, Hop = 0.6, Roll = 1, Push = 1 },
		Colors = { { 255, 75, 75 }, { 255, 200, 40 }, { 70, 200, 90 }, { 60, 150, 255 }, { 180, 90, 255 } } },
	{ Name = "Piscina de Doces", Item = "doces", Flow = { Step = 2, Moves = 35, Seconds = 0.35, Hop = 0.3, Roll = 0.6, Push = 0.6 },
		Colors = { { 255, 120, 190 }, { 255, 240, 250 }, { 120, 230, 220 }, { 255, 90, 120 } } },
	{ Name = "Piscina de Frutas", Item = "frutas", Flow = { Step = 1, Moves = 35, Seconds = 0.45, Hop = 0.4, Roll = 0.8, Push = 0.7 },
		Colors = { { 230, 40, 40 }, { 255, 150, 20 }, { 250, 225, 60 }, { 110, 180, 50 }, { 120, 40, 130 } } },
	{ Name = "Piscina de Gelo", Item = "cubos de gelo", Flow = { Step = 3, Moves = 25, Seconds = 0.25, Hop = 0.1, Roll = 0.15, Push = 0.35 },
		Colors = { { 200, 240, 255 }, { 150, 210, 255 }, { 235, 250, 255 } } },
	{ Name = "Piscina de Ouro", Item = "pepitas", Flow = { Step = 2, Moves = 30, Seconds = 0.22, Hop = 0.15, Roll = 0.5, Push = 0.2 },
		Colors = { { 255, 205, 40 }, { 235, 170, 20 }, { 255, 230, 120 } } },
	{ Name = "Piscina de Cristais", Item = "cristais", Flow = { Step = 4, Moves = 15, Seconds = 0.3, Hop = 0.9, Roll = 0.35, Push = 0.15 },
		Colors = { { 90, 255, 230 }, { 190, 100, 255 }, { 255, 90, 200 } } },
	{ Name = "Piscina de Planetas", Item = "planetas", Flow = { Step = 1, Moves = 45, Seconds = 0.8, Hop = 2.2, Roll = 0.5, Push = 1.4 },
		Colors = { { 200, 110, 60 }, { 70, 120, 220 }, { 210, 180, 130 }, { 120, 200, 190 } } },
}

local upgrades: { Upgrade } = {
	{ Id = "Collector", Name = "Coletor", Description = "por vez",
		Base = 6, Growth = 1.07, Step = 1, Mode = "mixed", Cost = 40, CostGrowth = 1.42, MaxLevel = 49 },
	{ Id = "Backpack", Name = "Mochila", Description = "capacidade",
		Base = 150, Growth = 1.35, Step = 0, Mode = "mult", Cost = 30, CostGrowth = 1.4, MaxLevel = 45 },
	{ Id = "Range", Name = "Alcance", Description = "raio de coleta",
		Base = 3, Growth = 1, Step = 0.3, Mode = "add", Cost = 150, CostGrowth = 1.8, MaxLevel = 20 },
	{ Id = "Speed", Name = "Tênis", Description = "velocidade",
		Base = 18, Growth = 1, Step = 1.5, Mode = "add", Cost = 100, CostGrowth = 1.7, MaxLevel = 20 },
}

local products: { Product } = {
	{ Id = "CoinsSmall", Name = "Saco de moedas", Description = "Valor de 3 piscinas inteiras", Pools = 3, Price = 29, ProductId = 0 },
	{ Id = "CoinsBig", Name = "Baú de moedas", Description = "Valor de 15 piscinas inteiras", Pools = 15, Price = 99, ProductId = 0 },
	{ Id = "CoinsHuge", Name = "Cofre gigante", Description = "Valor de 45 piscinas inteiras", Pools = 45, Price = 229, ProductId = 0 },
	{ Id = "Party", Name = "Festa de impulsos", Description = "Moedas x2, Turbo e Mochila por 30 min", Boosts = { "Coins", "Turbo", "Bag" }, Seconds = 1800, Price = 49, ProductId = 0 },
	{ Id = "PetWhale", Name = "Baleia", Description = "Pet Épico garantido", Pet = "Baleia", Price = 199, ProductId = 0 },
	{ Id = "PetDragon", Name = "Dragão", Description = "Pet Lendário garantido", Pet = "Dragão", Price = 399, ProductId = 0 },
	{ Id = "StatueLegendaryCollector", Name = "Estátua Lendária do Coletor", Description = "Estátua Lendária do Coletor garantida (não é sorteio)", Price = 299, ProductId = 0, Statue = { Id = "Coletor", Rarity = "Lendário", Grade = 0 } },
}

local cosmetics: { Cosmetic } = {
	{ Id = "SkinClassic", Slot = "Skin", Name = "Clássico", Coins = 0, Gems = 0, Body = { 190, 195, 205 }, Hose = { 45, 50, 65 } },
	{ Id = "SkinCandy", Slot = "Skin", Name = "Chiclete", Coins = 2000, Gems = 0, Body = { 255, 130, 190 }, Hose = { 255, 240, 250 } },
	{ Id = "SkinOcean", Slot = "Skin", Name = "Oceano", Coins = 10000, Gems = 0, Body = { 40, 190, 230 }, Hose = { 25, 70, 160 } },
	{ Id = "SkinGold", Slot = "Skin", Name = "Ouro", Coins = 0, Gems = 60, Body = { 255, 200, 40 }, Hose = { 160, 110, 20 } },
	{ Id = "SkinDiamond", Slot = "Skin", Name = "Diamante", Pass = "Vip", Coins = 0, Gems = 0, Body = { 185, 245, 255 }, Hose = { 70, 170, 230 } },
	{ Id = "SkinGalaxy", Slot = "Skin", Name = "Galáxia", Coins = 0, Gems = 120, Body = { 140, 80, 255 }, Hose = { 30, 20, 70 } },
	{ Id = "TrailNone", Slot = "Trail", Name = "Sem rastro", Coins = 0, Gems = 0, Body = { 200, 200, 200 }, Hose = { 200, 200, 200 } },
	{ Id = "TrailBubble", Slot = "Trail", Name = "Água", Coins = 5000, Gems = 0, Body = { 120, 220, 255 }, Hose = { 255, 255, 255 } },
	{ Id = "TrailFire", Slot = "Trail", Name = "Fogo", Coins = 0, Gems = 50, Body = { 255, 80, 30 }, Hose = { 255, 220, 60 } },
	{ Id = "TrailDiamond", Slot = "Trail", Name = "Diamante", Pass = "Vip", Coins = 0, Gems = 0, Body = { 200, 250, 255 }, Hose = { 90, 190, 255 } },
	{ Id = "TrailRainbow", Slot = "Trail", Name = "Arco-íris", Coins = 0, Gems = 100, Body = { 255, 60, 120 }, Hose = { 60, 220, 255 } },
}

-- Recompensas e mecânicas com tipo fechado: sem a anotação, o verificador infere
-- o tipo do array pela primeira entrada (`{ gems = 5 }` vira `{| gems: number |}` e
-- a entrada `{ pet = ... }` não cabe; `Gate = nil` vira `Gate: nil` e as entradas
-- com Gate não cabem). Ver D-063.
local seasonFree: { SeasonReward } = {
	{ gems = 5 },
	{ gems = 10 },
	{ gems = 15 },
	{ gems = 20 },
	{ gems = 25 },
	{ gems = 15 },
	{ gems = 20 },
	{ gems = 25 },
	{ gems = 30 },
	{ pet = "Foca:0" },
}
local seasonPremium: { SeasonReward } = {
	{ gems = 10 },
	{ gems = 15 },
	{ gems = 20 },
	{ gems = 25 },
	{ pet = "Tubarão:0" },
	{ gems = 25 },
	{ gems = 30 },
	{ gems = 35 },
	{ gems = 40 },
	{ pet = "Dragão:1" },
}
local zoneFormats: { ZoneFormat } = {
	{ Id = "Quadrada", Name = "Praça aberta", Description = "Sem bônus nem penalidade: a base.",
		Zone = "everywhere", Rate = 1, Value = 1, Gate = nil },
	{ Id = "Redonda", Name = "Correnteza", Description = "A corrente leva os itens para o centro: coletar perto do centro é 25% mais rápido.",
		Zone = "center", Rate = 1.25, Value = 1, Gate = nil },
	{ Id = "Retangular", Name = "Pista", Description = "A faixa central é uma pista: coletar nela é 20% mais rápido.",
		Zone = "band", Rate = 1.2, Value = 1, Gate = nil },
	{ Id = "Cruz", Name = "Encruzilhada", Description = "O cruzamento central é o melhor ponto: coletar nele é 30% mais rápido.",
		Zone = "intersection", Rate = 1.3, Value = 1, Gate = { Rebirths = 1, Missions = 8 } },
	{ Id = "Losango", Name = "Fundo profundo", Description = "O fundo, no centro, é o lugar fundo: o que sai de lá vale 25% a mais.",
		Zone = "deep", Rate = 1, Value = 1.25, Gate = { Rebirths = 1, Missions = 12 } },
	{ Id = "L", Name = "Bolso do canto", Description = "O canto onde os braços se encontram é o bolso: o que sai de lá vale 30% a mais.",
		Zone = "pocket", Rate = 1, Value = 1.3, Gate = { Rebirths = 2, Missions = 18 } },
	{ Id = "Orgânica", Name = "Spa", Description = "O spa acoplado é o lugar quente: o que sai de lá vale 30% a mais.",
		Zone = "spa", Rate = 1, Value = 1.3, Gate = { Rebirths = 2, Missions = 18 } },
	{ Id = "Serpentina", Name = "Crista", Description = "A crista central da serpente é o fluxo: coletar nela é 20% mais rápido.",
		Zone = "crest", Rate = 1.2, Value = 1, Gate = { Rebirths = 1, Missions = 12 } },
	{ Id = "Pino", Name = "Cabeça do pino", Description = "A cabeça do pino é o alvo: coletar nela é 30% mais rápido.",
		Zone = "head", Rate = 1.3, Value = 1, Gate = { Rebirths = 1, Missions = 8 } },
	{ Id = "Gato", Name = "Orelhas", Description = "As orelhas do gato são o esconderijo: o que sai de lá vale 30% a mais.",
		Zone = "ears", Rate = 1, Value = 1.3, Gate = { Rebirths = 2, Missions = 24 } },
	{ Id = "Coração", Name = "Lóbulos", Description = "Os lóbulos do coração são o centro da festa: coletar neles é 20% mais rápido.",
		Zone = "lobes", Rate = 1.2, Value = 1, Gate = { Rebirths = 2, Missions = 18 } },
}
local zoneThemes: { ZoneTheme } = {
	{ Id = "Bolinhas", Name = "Base", Description = "Sem bônus nem penalidade: a base.",
		Rate = 1, Value = 1, Speed = 1, Pristine = false, Gate = nil },
	{ Id = "Doces", Name = "Grudento", Description = "Gruda: coleta 10% mais devagar, mas vale 15% a mais.",
		Rate = 0.9, Value = 1.15, Speed = 1, Pristine = false, Gate = nil },
	{ Id = "Frutas", Name = "Suculenta", Description = "Espreminha: o suco respinga e tudo vale 10% a mais.",
		Rate = 1, Value = 1.1, Speed = 1, Pristine = false, Gate = nil },
	{ Id = "Gelo", Name = "Esgorregadio", Description = "Desliza: o jogador anda 15% mais rápido na piscina.",
		Rate = 1, Value = 1, Speed = 1.15, Pristine = false, Gate = { Rebirths = 1, Missions = 8 } },
	{ Id = "Ouro", Name = "Pesado", Description = "Pesa: coleta 15% mais devagar, mas vale 25% a mais.",
		Rate = 0.85, Value = 1.25, Speed = 1, Pristine = false, Gate = { Rebirths = 1, Missions = 12 } },
	{ Id = "Cristais", Name = "Frágil", Description = "Quebra fácil: coluna íntegra (ainda com metade ou mais) vale 20% a mais; o resto vale o normal.",
		Rate = 1, Value = 1.2, Speed = 1, Pristine = true, Gate = { Rebirths = 2, Missions = 18 } },
	{ Id = "Planetas", Name = "Gravidade baixa", Description = "Flutua: os itens sobem até o sugador e a coleta é 15% mais rápida.",
		Rate = 1.15, Value = 1, Speed = 1, Pristine = false, Gate = { Rebirths = 2, Missions = 24 } },
}

return {
	Meta = { Name = "Pool Cleaning Tycoon", Version = "0.21.0" },

	Pool = {
		-- cada item é contado de verdade, 1 por 1: a soma das colunas é o total da fase, sem multiplicador.
		-- Cells é a largura MÁXIMA da grade (fases 7+); o tamanho real de cada fase vem de
		-- PoolShapes.gridSizeForPhase (28 nas fases 1-3, 32 nas 4-6, 36 nas 7+). O terreno, o buraco
		-- no chão, a venda e a base usam este máximo para não se moverem quando a fase muda.
		Cells = 36,
		CellSize = 1.6, -- studs (piscina de até 57.6 x 57.6 nas fases 7+)
		LayerHeight = 1.35, -- altura de cada camada de bolinhas
		-- itens por fase: as primeiras da lista; depois segue 1-2-5 (2M, 5M, 10M, 20M...)
		-- Calibrado na v0.15.0 para manter o ritmo da simulação (fase 1 ~2,4 min, 1º rebirth ~10,7 min):
		-- o poço é fundo (8000 itens numa grade 28 = ~11 camadas), então o Coletor base é 6x maior
		-- (1 -> 6) e a Mochila base 6x maior (25 -> 150) que na v0.14.0 para compensar o volume.
		Sizes = { 8000, 20000, 30000, 50000, 120000, 250000, 500000, 1000000, 2000000 },
		-- sem MaxBalls: o limite de bolinhas desenhadas não existe mais na lógica. O cliente desenha
		-- só as camadas do topo de cada coluna (DRAWN_LAYERS em PoolController) e quantiza cada
		-- bolinha desenhada para caber no teto de profundidade do tier — só visual, nunca economia.
		GrabSeconds = 0.25, -- intervalo entre uma pegada e outra
		MagnetFraction = 0.02, -- com menos que isto restando, o coletor puxa da piscina inteira
	},

	Economy = {
		BaseValue = 1, -- moedas por item na fase 1
		ValueGrowth = 1.05, -- por fase (pouco: as piscinas já crescem muito)
		ClearBonusFraction = 0.25, -- bônus ao limpar = fração do valor total da piscina
	},

	Rebirth = {
		BasePhase = 3, -- fase necessária para o 1º rebirth (era 5; v0.18.0)
		PhaseStep = 2, -- quanto a exigência sobe por rebirth
		ValueBonus = 0.5, -- +50% de moedas por rebirth
		SpeedBonus = 0.25, -- +25% de coleta por rebirth
		-- Desbloqueios por rebirth (v0.18.0): cada rebirth dá algo NOVO além dos
		-- +50%/+25% — não só número maior. Pedestal e PetSlot alternam; o
		-- Coletor Automático chega no 3º e melhora 5pp por rebirth depois dele.
		AutoCollector = { AtRebirth = 3, Base = 0.10, Step = 0.05, Cap = 0.25 },
		PedestalAt = { 1, 4 }, -- rebirths que dão +1 pedestal de estátua
		PetSlotAt = { 2, 5 }, -- rebirths que dão +1 vaga de pet
	},

	-- Primeiros 10 minutos (v0.18.0): quem nunca jogou começa numa piscina de
	-- treino com poucos itens, para a primeira venda, o primeiro upgrade e a
	-- primeira limpeza caberem no primeiro minuto. A piscina de treino não dá
	-- medalha nem recorde, e ao limpá-la a piscina vira a fase 1 normal (8 mil).
	Tutorial = {
		PoolItems = 200, -- bolinhas da piscina de treino
		StarterEgg = "Praia", -- ovo grátis na primeira venda (sorteio grátis, nunca pago)
	},

	-- Mutações das bolinhas (v0.18.0): variantes raras que multiplicam o VALOR de
	-- venda do item, nunca a contagem (1 item continua sendo 1 item). Chance = por
	-- célula ao criar a piscina; Festiva não nasce sozinha (Chance 0): só o
	-- evento aplica. Uma coleta com bastante valor mutado anuncia para o servidor.
	Mutations = {
		Variants = {
			{ Id = "Dourada", Chance = 0.01, Mult = 10, Color = { 255, 205, 40 } },
			{ Id = "Arco-íris", Chance = 0.002, Mult = 50, Color = { 255, 90, 200 } },
			{ Id = "Festiva", Chance = 0, Mult = 3, Color = { 120, 220, 255 } },
		},
		MaxCells = 12, -- teto de células mutadas por piscina
		RespawnSeconds = 45, -- uma célula nova mutada por piscina a cada 45 s
		EventRespawnSeconds = 20, -- durante evento, mais rápido
		EventCells = 2, -- células Festiva que cada evento aplica ao começar
		JackpotValue = 1000, -- valor mutado numa só coleta (x o valor do item da fase) que anuncia para o servidor
	},

	-- Amigos no mesmo servidor (v0.18.0): cada amigo dá +10% de moedas na venda,
	-- até +40%. É bônus de graça para todo mundo (nada pago), então vale para o
	-- ranking de tempo como os impulsos de gemas (ver D-027).
	Friends = {
		PerFriend = 0.10,
		Cap = 0.40,
	},

	-- Troca (v0.19.0): dois jogadores do mesmo servidor trocam pets, estátuas e
	-- amostras de bolinha mutada, com guia de valor em pontos. A bolinha mutada em
	-- si não é trocável (ela mora na piscina): coletar de célula mutada concede
	-- amostras (5% por item mutado, teto de 20 por jogador), sem valor de venda.
	Trade = {
		MaxOfferLines = 6, -- linhas por lado numa oferta (6 pets, 6 estátuas, 6 amostras...)
		MaxSamples = 20, -- amostras guardadas por jogador (o excedente se perde)
		SampleChancePerItem = 0.05, -- chance de cada item mutado coletado virar 1 amostra
		CooldownSeconds = 10, -- entre uma troca concluída e a próxima, por jogador
		SessionTimeoutSeconds = 120, -- sessão aberta sem ação expira
		PetRarityBase = { Comum = 10, Raro = 25, ["Épico"] = 60, ["Lendário"] = 150 },
		StatueBase = 20, -- pontos de uma estátua Comum Normal (raridade e grau multiplicam)
		SampleBase = 5, -- pontos por unidade de multiplicador da variante (Dourada = 50)
	},

	-- Passe da Temporada (v0.19.0): temporada de 30 dias, 10 tiers, trilhas grátis
	-- e premium com recompensas certas (nunca sorteio). As datas da Temporada 1 são
	-- PLACEHOLDER (15 dez 2026 – 14 jan 2027): confirmar o StartUnix real antes de
	-- publicar. Preço do premium (349) é sugestão: o que vale é o do Dashboard.
	SeasonPass = {
		Pass = {
			Id = "SeasonPass",
			Name = "Passe da Temporada",
			Description = "Desbloqueia a trilha premium desta temporada: mais gemas, um Tubarão garantido e um Dragão Dourado no tier 10",
			Price = 349,
			GamePassId = 0,
		},
		Season = { Id = "S1", Name = "Festa na Piscina", StartUnix = 1797303600, DurationDays = 30 },
		Tiers = 10,
		XpPerClear = 15, -- XP ao limpar uma fase (a piscina de treino não conta)
		XpPerItems = 500, -- 1 XP a cada 500 itens coletados
		CollectXpPerPool = 15, -- teto de XP de coleta por piscina
		XpPerMission = 20, -- XP ao cumprir uma missão
		XpPerEvent = 5, -- XP ao participar de um evento (100+ itens durante ele)
		EventMinItems = 100,
		Thresholds = { 150, 350, 600, 900, 1250, 1650, 2100, 2600, 3150, 3800 }, -- XP acumulado por tier
		Free = seasonFree,
		Premium = seasonPremium,
		TierNames = { "", "Dourado", "Arco-íris" },
	},

	-- Mecânica por zona (v0.19.0, auditoria de ritmo): cada formato e cada tema tem
	-- uma mecânica própria, além do visual. Rate = velocidade de coleta na zona;
	-- Value = valor de venda; Speed = velocidade de movimento. Gate = o que
	-- destrava a mecânica (nil = sempre ligada): Rebirths OU Missions. Pristine =
	-- o bônus de valor só vale em coluna íntegra (metade ou mais dos itens iniciais).
	-- A mecânica muda velocidade ou valor, nunca a contagem (1 item = 1 item).
	Zone = {
		MobileFactor = 0.6, -- no toque, o desvio do bônus cai para 60% (1.25 vira 1.15)
		LadderPhases = 9, -- quem já completou a escada 1-9 uma vez destrava tudo (avô)
		Formats = zoneFormats,
		Themes = zoneThemes,
	},

	Competition = {
		-- tempo para limpar a piscina; Bonus = quanto do bônus de limpeza é somado
		Medals = {
			{ Name = "Ouro", Seconds = 180, Bonus = 1 },
			{ Name = "Prata", Seconds = 270, Bonus = 0.5 },
			{ Name = "Bronze", Seconds = 420, Bonus = 0.25 },
		},
		FirstEventSeconds = 120, -- primeiro evento depois que o servidor abre
		GapSeconds = 240, -- intervalo entre o fim de um evento e o próximo
		DurationSeconds = 90,
		-- acontecem nesta ordem, em ciclo
		Events = {
			{ Id = "Race", Name = "Corrida de Coleta", Description = "Colete sem parar! Os 3 melhores ganham", Collect = 1, Sell = 1 },
			{ Id = "Gold", Name = "Hora do Ouro", Description = "Vendas valem o dobro", Collect = 1, Sell = 2 },
			{ Id = "Turbo", Name = "Super Coletor", Description = "Coleta em dobro", Collect = 2, Sell = 1 },
		},
		RacePrizes = { 1, 0.6, 0.4 }, -- fração do valor de uma corrida perfeita
		RaceMinScore = 0.1, -- aproveitamento mínimo para ganhar prêmio
		BoardRefreshSeconds = 60,
		BoardSize = 8,
	},

	Pets = {
		MaxEquipped = 3, -- vagas iniciais (passe e Cantinho Pet dão mais)
		MaxLevel = 20,
		XpBase = 150, -- itens coletados para o nível 2
		XpGrowth = 1.3,
		LevelBonus = 0.05, -- +5% de força por nível
		FuseCount = 3, -- iguais que viram um de grau acima
		ShinyChance = 0.01, -- chance de um ovo chocar Brilhante (v0.19.0; ver PetRules.rollShiny)
		ShinyMult = 1.5, -- força do Brilhante; multiplica com o grau (Dourado Brilhante x3,3; Arco-íris Brilhante x7,5)
		Tiers = {
			{ Name = "", Power = 1 },
			{ Name = "Dourado", Power = 2.2 },
			{ Name = "Arco-íris", Power = 5 },
		},
		-- Helper = fração do seu coletor que ele coleta sozinho; Value = bônus nas vendas;
		-- Range = studs a mais no alcance; Luck = raros aparecem mais rápido
		List = {
			{ Id = "Patinho", Rarity = "Comum", Helper = 0.06, Value = 0, Range = 0, Luck = 0, Color = { 255, 215, 50 } },
			{ Id = "Peixinho", Rarity = "Comum", Helper = 0, Value = 0.1, Range = 0, Luck = 0, Color = { 255, 130, 50 } },
			{ Id = "Caranguejo", Rarity = "Comum", Helper = 0.02, Value = 0, Range = 0.6, Luck = 0, Color = { 235, 80, 60 } },
			{ Id = "Polvo", Rarity = "Raro", Helper = 0.14, Value = 0.05, Range = 0, Luck = 0, Color = { 190, 90, 255 } },
			{ Id = "Tartaruga", Rarity = "Raro", Helper = 0, Value = 0.12, Range = 0, Luck = 0.2, Color = { 80, 180, 90 } },
			{ Id = "Foca", Rarity = "Raro", Helper = 0.1, Value = 0.05, Range = 0.8, Luck = 0, Color = { 170, 185, 205 } },
			{ Id = "Tubarão", Rarity = "Épico", Helper = 0.25, Value = 0.2, Range = 0, Luck = 0, Color = { 90, 150, 210 } },
			{ Id = "Baleia", Rarity = "Épico", Helper = 0.1, Value = 0.4, Range = 1.2, Luck = 0.1, Color = { 60, 110, 230 } },
			{ Id = "Dragão", Rarity = "Lendário", Helper = 0.4, Value = 0.6, Range = 1, Luck = 0.4, Color = { 255, 50, 70 } },
		},
		-- ovos só custam gemas, que só se ganham jogando; Chance em % (somam 100)
		Eggs = {
			{ Id = "Praia", Gems = 10, Color = { 255, 230, 160 }, Pets = {
				{ Id = "Patinho", Chance = 50 }, { Id = "Peixinho", Chance = 30 }, { Id = "Caranguejo", Chance = 18 }, { Id = "Polvo", Chance = 2 },
			} },
			{ Id = "Recife", Gems = 40, Color = { 120, 220, 230 }, Pets = {
				{ Id = "Polvo", Chance = 40 }, { Id = "Tartaruga", Chance = 32 }, { Id = "Foca", Chance = 24 }, { Id = "Tubarão", Chance = 4 },
			} },
			{ Id = "Abismo", Gems = 150, Color = { 140, 90, 230 }, Pets = {
				{ Id = "Foca", Chance = 38 }, { Id = "Tubarão", Chance = 38 }, { Id = "Baleia", Chance = 20 }, { Id = "Dragão", Chance = 4 },
			} },
		},
	},

	-- Impulsos da loja (gemas). O tempo só corre enquanto se joga; comprar de novo soma.
	Boosts = {
		{ Id = "Coins", Name = "Moedas x2", Icon = "💰", Description = "Vendas valem o dobro", Gems = 15, Seconds = 300 },
		{ Id = "Turbo", Name = "Turbo Coletor", Icon = "🌀", Description = "Suga o dobro por vez", Gems = 15, Seconds = 300 },
		{ Id = "Bag", Name = "Mochila Elástica", Icon = "🎒", Description = "Mochila com o dobro", Gems = 10, Seconds = 300 },
		{ Id = "Luck", Name = "Trevo da Sorte", Icon = "🍀", Description = "Raros 3x mais rápido", Gems = 8, Seconds = 300 },
	},

	-- Visuais: Slot "Skin" (sugador) ou "Trail" (rastro). Preço 0/0 = grátis.
	Cosmetics = cosmetics,

	-- Jardim das Estátuas, atrás de cada piscina. Estátuas caem ao limpar a piscina e ficam para
	-- sempre (rebirth não apaga); só a estátua no pedestal dá buff. Pedestais: 6 iniciais, +1 com
	-- o passe Colecionador (o passe é da Frente D; aqui só se lê `passes.Collector`).
	Statues = {
		BaseSlots = 6,
		PassSlots = 1,
		MaxSlots = 8,
		DropChance = 0.55, -- chance de ganhar uma estátua ao limpar a piscina
		PassDropBonus = 0.10, -- a mais com o passe Colecionador
		Width = 56,
		Depth = 50,
		Gap = 6, -- distância entre a borda da piscina e o começo do jardim
		-- posição {u, v} de cada pedestal (u = de lado, v = para o fundo, a partir do começo)
		Spots = {
			{ -21, 12 }, { -7, 12 }, { 7, 12 }, { 21, 12 },
			{ -21, 28 }, { -7, 28 }, { 7, 28 }, { 21, 28 },
		},
		-- Raridade: Mult = multiplicador do buff; Weight = peso no sorteio (fase 1).
		-- A cada fase, Lendário ganha +0.3pp e Épico +0.2pp (tirados do Comum), até os tetos.
		Rarities = {
			{ Name = "Comum", Mult = 1, Weight = 55 },
			{ Name = "Raro", Mult = 1.8, Weight = 27 },
			{ Name = "Épico", Mult = 3, Weight = 13 },
			{ Name = "Lendário", Mult = 5, Weight = 5 },
		},
		LegendaryPerPhase = 0.3,
		LegendaryCap = 12,
		EpicPerPhase = 0.2,
		EpicCap = 20,
		-- Grau: 0 Normal, 1 Dourada, 2 Arco-íris. FuseCount iguais viram uma do grau acima.
		Grades = {
			{ Name = "", Mult = 1 },
			{ Name = "Dourada", Mult = 2.2 },
			{ Name = "Arco-íris", Mult = 5 },
		},
		FuseCount = 3,
		Cap = 2, -- teto do buff por tipo: +200%
		RangeCap = 6, -- teto do Alcance, em studs
		-- Buff = fração por estátua Comum Normal (Alcance em studs). O buff final é
		-- Base * multiplicador da raridade * multiplicador do grau.
		Types = {
			{ Id = "Coletor", Buff = "Collector", Base = 0.08, Icon = "🌀", Color = { 90, 200, 255 } },
			{ Id = "Moeda", Buff = "Sell", Base = 0.08, Icon = "💰", Color = { 255, 205, 40 } },
			{ Id = "Mochila", Buff = "Backpack", Base = 0.10, Icon = "🎒", Color = { 255, 140, 60 } },
			{ Id = "Alcance", Buff = "Range", Base = 0.5, Icon = "🎯", Color = { 120, 220, 90 } },
			{ Id = "Sorte", Buff = "Luck", Base = 0.10, Icon = "🍀", Color = { 80, 220, 130 } },
			{ Id = "Velocidade", Buff = "Speed", Base = 0.05, Icon = "⚡", Color = { 255, 220, 80 } },
			{ Id = "Tesouro", Buff = "Clear", Base = 0.10, Icon = "💎", Color = { 140, 200, 255 } },
			{ Id = "Pet", Buff = "Pet", Base = 0.08, Icon = "🐾", Color = { 255, 130, 190 } },
		},
	},

	-- gemas por dia seguido (depois do 7º, recomeça o ciclo)
	Daily = { 5, 8, 10, 12, 15, 20, 40 },

	Missions = {
		Active = 3,
		Growth = 0.6, -- a meta cresce a cada volta pelos tipos
		List = {
			{ Id = "Collect", Name = "Colete %s itens", Goal = 1000, Gems = 4 },
			{ Id = "Sell", Name = "Venda %s vezes", Goal = 10, Gems = 4 },
			{ Id = "Rare", Name = "Pegue %s itens raros", Goal = 5, Gems = 5 },
			{ Id = "Egg", Name = "Abra %s ovo(s)", Goal = 1, Gems = 5 },
			{ Id = "Upgrade", Name = "Compre %s melhorias", Goal = 10, Gems = 4 },
		},
	},

	Rares = {
		MaxPerPool = 3, -- aparecem juntos numa piscina nova
		RespawnSeconds = 45, -- depois volta um de cada vez
		-- Weight = peso no sorteio; Bags = moedas equivalentes a tantas mochilas cheias
		Kinds = {
			{ Id = "Gem", Name = "Gema", Weight = 80, Gems = 1, Bags = 0, Color = { 60, 255, 200 } },
			{ Id = "Diamond", Name = "Diamante", Weight = 15, Gems = 5, Bags = 0, Color = { 120, 200, 255 } },
			{ Id = "Chest", Name = "Baú", Weight = 5, Gems = 0, Bags = 4, Color = { 255, 190, 40 } },
		},
	},

	-- Itens pagos com Robux. Crie cada um no Creator Dashboard (veja docs/PUBLICAR.md) e cole o número
	-- em GamePassId ou ProductId; com 0 o botão mostra "Em breve". Price é só a sugestão: o preço que
	-- vale é o do Dashboard. Nada aqui é sorteio nem vende gemas (gemas abrem ovos, que são sorteio).
	-- Quem comprou não entra no ranking de tempo.
	Shop = {
		BackpackMultiplier = 2,
		SellMultiplier = 2,
		TurboMultiplier = 2,
		VipSellBonus = 0.25,
		ExtraPetSlots = 1,
		-- Efeitos do passe Colecionador. A posse chega ao estado como `passes.Collector`
		-- (ver GameRules.hasPass); a lógica de pedestal e de chance de estátua é da Frente A.
		CollectorExtraPedestals = 1,
		CollectorStatueBonus = 0.1, -- +10% de chance de estátua ao limpar a piscina
		-- compra única
		Passes = {
			{ Id = "Backpack", Name = "Mochilona", Description = "Mochila com o dobro do espaço", Price = 99, GamePassId = 0 },
			{ Id = "Sell", Name = "Venda em dobro", Description = "Cada venda paga o dobro", Price = 149, GamePassId = 0 },
			{ Id = "PetSlot", Name = "Pet extra", Description = "Mais 1 pet equipado", Price = 129, GamePassId = 0 },
			{ Id = "Turbo", Name = "Turbo para sempre", Description = "Suga o dobro por vez", Price = 199, GamePassId = 0 },
			{ Id = "Vip", Name = "VIP", Description = "Vendas +25%, sugador e rastro Diamante", Price = 249, GamePassId = 0 },
			{ Id = "Collector", Name = "Colecionador", Description = "Mais 1 pedestal de estátua e +10% de chance de estátua ao limpar a piscina", Price = 179, GamePassId = 0 },
			{ Id = "SeasonPass", Name = "Passe da Temporada", Description = "Desbloqueia a trilha premium desta temporada: mais gemas, um Tubarão garantido e um Dragão Dourado no tier 10", Price = 349, GamePassId = 0 },
		},
		-- pode comprar várias vezes. Pools = moedas equivalentes a tantas piscinas inteiras da sua fase
		Products = products,
	},

	-- Enfeites ao redor da piscina (v0.21.0, ver D-065): comprados com moedas na aba
	-- "Decoração" da loja, um de cada (a Tocha põe 4 tochas, a Espreguiçadeira põe 2).
	-- Cada enfeite soma Charme: +2% no valor de venda das bolinhas, teto de +10%
	-- (6 enfeites dariam 12%, então o teto morde no 6º). É bônus pequeno e limitado,
	-- comprado com moedas que qualquer um ganha jogando — como o bônus de pet e de
	-- estátua, vale para o ranking de tempo. A mini-piscina e o spa são de BOLINHAS,
	-- não de água: poços decorativos cheios de bolinhas da cor do tema, estáticas,
	-- fora da grade de coleta e fora da economia (não contam no HUD nem na venda).
	-- O deck ampliado é o mesmo deck de madeira, mais largo, com canto de descanso
	-- (2 bancos embutidos) e entrada maior. Preços são padrão, ajustáveis aqui.
	Decorations = decorations,
	Charm = {
		PerItem = 0.02, -- +2% de valor de venda por enfeite comprado
		Cap = 0.10, -- teto de +10%
	},

	Visual = {
		SinkDepth = 2.4, -- quanto o jogador afunda nas bolinhas
	},

	Themes = themes,
	Upgrades = upgrades,

	Server = {
		TickSeconds = 0.2,
		SummarySeconds = 1,
		Plots = 8, -- configure o tamanho máximo do servidor para 8 no Studio
	},

	World = {
		-- v0.17.0: mapa bem maior e lotes dispersos (ver D-049). Espaçamento 160 (era 80):
		-- a folga de deck a deck entre vizinhos vai de 10,4 para 90,4 studs. Distância à
		-- fileira 140 (era 56): o vão entre as bordas das piscinas no corredor vai de 54,4
		-- para 222,4 studs, e no meio dele fica a praça central (raio 48, ver Layout).
		-- A área cercada cresce de 452x296 para 680x520 studs (2,6x); o gramado, de
		-- 700x580 para 800x640. Caminhar da praça ao lote leva ~8 s (Velocidade 18);
		-- quem já tem lote volta a ele com "Voltar à minha piscina".
		PlotSpacingX = 160, -- terreno maior: com 72 o deck vizinho ficava a 2,4 studs; com 80 fica 10,4
		RowDistance = 140, -- distância do centro de cada piscina ao corredor central
		SellPadSize = 10,
		SellPadGap = 8, -- da borda da piscina ao centro da área de venda
		-- toboágua: centro da torre, raio da espiral, altura de saída e de chegada, giro total (radianos)
		Slide = { X = 178, Z = 0, Radius = 13, Height = 34.3, Bottom = 2.2, Sweep = math.pi * 3.5 },
		HallX = -186, -- praça dos placares, na ponta oeste da rua
	},

	-- Para testar no Studio. Nunca vale no jogo publicado. Troque para true para ter dinheiro infinito.
	-- Com isto ligado, o salvamento vai para um banco separado e o ranking mundial não é gravado.
	Test = { InfiniteMoney = false, Coins = 999e12, Gems = 999999 },

	Data = {
		StoreName = "PoolTycoon_v2",
		AutosaveSeconds = 90,
		LockTimeoutSeconds = 240,
		ErrorRetries = 3,
		ErrorDelaySeconds = 1,
		LockRetries = 4,
		LockDelaySeconds = 6,
		ShutdownWaitSeconds = 25,
		StudioFallback = true,
	},
}

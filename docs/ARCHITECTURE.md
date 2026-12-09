# Arquitetura

Servidor autoritativo: o cliente só envia intenções (`BuyUpgrade`, `Rebirth`, `GoHome`, `SkipTutorial`, `RequestState`).

## Bolinhas e poço
A piscina é uma grade de **contagens** (`Logic/PoolRules`): cada coluna sabe quantas bolinhas tem, e a
contagem é real — 1 item é 1 item, sem multiplicador na economia. O formato da grade vem de
`Logic/PoolShapes` (Quadrada, Redonda, Retangular, Cruz, Losango ou L; determinístico por fase e
rebirths) e só as células ativas da máscara guardam itens; a grade é 28 nas fases 1-3, 32 nas 4-6 e 36 nas
7+ (no máximo 57,6 x 57,6 studs). O servidor tira em cone (`collect`) e escorre o que ficou alto (`settle`), mandando em `PoolFlow` quem
foi para onde; o cliente anima a própria peça rolando. O cliente cria Parts apenas para as bolinhas
**visíveis** da própria piscina (6 camadas do topo, 4 no celular, e as laterais expostas), com um
enchimento escuro por coluna abaixo delas, e um apoio invisível por coluna faz o jogador afundar junto com
o nível. Nas fases grandes cada bolinha desenhada vale vários itens, mas só na tela (`GameRules.renderUnit`).
As piscinas dos outros são um bloco com a altura que falta. O `PlotService` reconstrói o buraco por fase
seguindo a máscara (células inativas viram colunas sólidas de grama) e move o fundo conforme a fase.

## Módulos
- `shared/Config/Game` números de design
- `shared/Logic` regras puras (PoolRules, GameRules, Layout, ProfileManager, SessionLock,
  Mutations, SocialRules, TradeRules, IndexRules, SeasonPass, ZoneMechanics)
- `server/Services` PlotService (mundo e terrenos), GameService (tick, compras), DataService (salvamento),
  TradeService (trocas), SeasonPassService (passe da temporada)
- `server/Lib` BackpackModel (mochila visível)
- `client/Controllers` Pool (bolinhas), Hud, Tutorial (faixa e seta), Audio, Effects, Trade, Index, SeasonPass

## Competição
`CompetitionService` (eventos e recordes), `LeaderboardService` (OrderedDataStore e placares) e as regras
puras em `Logic/CompetitionRules`. O servidor transmite `Event` a cada segundo.

## Rede
Cliente→servidor passa por limite de taxa e validação. Servidor→cliente: `State`, `PoolFull`,
`PoolDelta` (só células alteradas), `Pools` (resumo de todos, 1x/s), `Notice`.

## Dados
DataStore com lock de sessão. Salva progresso e as contagens da piscina (784 nas fases 1-3, 1024 nas 4-6,
1296 nas 7+). Save v2: estátuas e pedestais no lugar da base; saves v1 com campos da base são lidos e os
campos ignorados. Reaproveitado do Core Heist.

## Passes
O cliente (`ShopController`) só abre a janela de compra. `MonetizationService` confirma a posse com
`UserOwnsGamePassAsync`, na entrada e depois de uma compra, e entrega ao `GameService`. A posse não é salva
no perfil: o Roblox é a fonte.

## Visual
`client/Lib/Shapes` (peças e formas) e `client/Lib/Items` (modelos por tema). Só o item do topo de cada
coluna recebe detalhes, e aparelhos só de toque não recebem. `VacuumController` desenha o sugador de todos a
partir dos atributos `Sucking` e `VacuumLevel`; a mochila vem do servidor.
`server/Lib/Scenery` monta o cenário e a iluminação.

## Interface
`client/Lib/UI` tem as peças comuns. `first/Loading.client` roda em `ReplicatedFirst` e espera o atributo
`Ready`. `Logic/Slide` descreve o caminho do toboágua; `SlideController` conduz o próprio personagem por ele.


## v0.10.0
- `Logic/PetRules` e `Logic/MetaRules` (impulsos, visuais, diário, missões): puros, injetados no
  `GameRules`. Inventário de pets por variante `"Id:grau"`.
- O servidor manda os atributos já calculados em `State.stats`; o cliente não recalcula.
- Interface: `Lib/UI` (tema claro, abas, listas) e uma janela por controlador. `Lib/PetModels` serve o
  mundo e as telas (ViewportFrame).

## v0.12.0
- Prévia dos modelos sem abrir o Studio: `python tools/preview/render.py <pets|tiers|props> saida.png`
  (precisa de numpy e Pillow). É uma imitação: luz, materiais, textos e partículas só aparecem no Studio.

## v0.13.0
`MonetizationService` trata `ProcessReceipt`: entrega pelo `GameService`, grava pelo `DataService.SaveNow` e
só então confirma. A regra de entrega (`GameRules.grantProduct`) é pura e testada.

## v0.15.0
- A Base foi removida: `Logic/StatueRules` (puro, inventário por chave `"Id:Raridade:Grau"`, drop, fusão,
  buffs com teto) substitui as regras da base; `StatueService` + `server/Lib/StatueGarden` desenham o
  jardim e os pedestais; `StatueController` é a janela (Inventário / Pedestais / Fundir).
- `Logic/PoolShapes` (puro) define os formatos e o tamanho da grade por tier; `PlotService.SetPool`
  reconstrói o buraco por fase.
- `Logic/Plots` (puro) aloca os 8 terrenos: primeiro livre, idempotente, e a liberação só limpa o terreno
  se ele ainda for do jogador que saiu.
- `VacuumController` mede a taxa de coleta e anima pulso, redemoinho e fluxo na mangueira; o
  `AudioController` toca o loop de sucção com pitch/volume por taxa. `EffectsController` tem
  `burstClear`, `burstStatue`, `burstFuse`, `burstMedal` e `burstRare`, ligados aos `Notice` do servidor.
- Loja: `ShopController` com abas Passes / Produtos / Impulsos / Visuais; `grantProduct` entrega
  estátua garantida (`product.Statue`) e guarda em `pendingStatues` se o `StatueRules` não estiver ligado.

## v0.15.1
- Fim do Anel: 6 formatos; fases 1-2 sempre Quadrada; grade 28/32/36, `Pool.Cells` máximo 36
  (57,6 studs). Save antigo com Anel cai em Quadrada (`PoolShapes.checkShape`).
- Tamanhos novos (`Pool.Sizes`): 8 mil a 2 milhões, segue 1-2-5. Coletor base 6 e Mochila base 150.
- Terrenos maiores: `World.PlotSpacingX` 80 (era 72), `World.RowDistance` 56 (era 52); o jardim das
  estátuas ganhou terreno junto (fica atrás da piscina, dentro do lote).
- Bolinhas menores no desenho (`PoolController`: DIAMETER 1.1, shift do slot 0.12, jitter ±0.08).

## v0.18.0
- `Logic/Mutations` (puro): mutação é uma propriedade da célula (`pool.mutations: { [cell]: variantId }`);
  `collect` devolve o que foi coletado de células mutadas e remove a mutação quando a célula esvazia.
  `GameRules` soma o valor extra em `carriedValue` e devolve o maior pull mutado para o jackpot.
  O servidor re-põe mutações por timer (45 s, 20 s em evento) e aplica Festiva no início de eventos
  (`CompetitionService.SetEventStartListener`); o cliente recebe o mapa em `PoolFull` e em
  `PoolMutations` e pinta as células (bolinha Neon + enchimento na cor da variante).
- `Logic/SocialRules` (puro): bônus de amigos (`friendsBonus`, +10% por amigo, teto +40%) e
  `giftPet` (transfere o pet com XP, desequipa se estava equipado). `GameService` calcula os
  amigos por `IsFriendsWith` (com pcall, só atualiza quem mudou) e guarda só na sessão
  (`state.friends`, não salva). Visitar é teleporte (`PlotService.TeleportVisit`) com o
  `visiting` no `State`; o `PlotChoiceController` mostra VISITAR nos lotes ocupados e o
  `PetController` tem o botão Presentear com a lista de jogadores do servidor.
- Piscina de treino: `GameRules.newState()` começa com 200 bolinhas concentradas no centro
  (`PoolRules.concentrate`); limpar a piscina de treino (`Clear.tutorial`) paga o bônus e
  enche a fase 1, sem medalha/recorde/estátua. O spawn olha para o poço (`PlotService.spawnCFrame`
  com `CFrame.lookAt`) e o `State` ganha `tutorialPool`/`starterClaimed`. O ovo grátis é um
  `grantStarterPet` puro (ovo da Praia garantido, sem custo).
- Rebirth: `BasePhase` 3; desbloqueios em `Game.Rebirth` (pedestal no 1º/4º, vaga de pet no
  2º/5º, Coletor Automático no 3º com 10% + 5 pp por rebirth, teto 25%). `R.rebirthUnlocks`
  lista o que cada rebirth destrava (o pedestal comido pelo teto de 8 não aparece); o
  auto-coletor reusa `passiveCollect` com `helperCollect` e acumula em `autoCarry`.

## v0.19.0
- `Logic/TradeRules` (puro): guia de valor em pontos, validação de oferta, sessão de dois
  lados, execução atômica e amostras (`grantSamples`, 5% por item mutado coletado à mão,
  teto 20). `TradeService` guarda as sessões e os remotes (`TradeInvite`, `TradeAccept`,
  `TradeDecline`, `TradeAdd`, `TradeRemove`, `TradeConfirm`, `TradeCancel`,
  `TradeInvited`, `TradeUpdate`); `TradeController` é a janela (ordem 8 no menu). O
  `GameService` concede as amostras no passo de coleta manual — `GameRules.collect`
  devolve o mapa de mutações como 4º valor — e o estado ganha `samples` (salvo no perfil).
  Depois da troca cada cliente pede o estado novo com `RequestState`.
- `Logic/IndexRules` (puro): 52 entradas, % de conclusão, selos por tema e marcos de
  25/50/75/100%, lista do que falta com a fonte, `restore`/`derive` retroativo. O Brilhante
  é um flag ortogonal na chave do pet (`"Id:grau*"`, x1,5 em `Game.Pets.ShinyChance` /
  `ShinyMult`); `GameRules.hatch` / `grantStarterPet` aceitam um 4º argumento opcional
  `shinyRoll` (segundo `math.random()` do servidor; sem ele, nunca Brilhante). O `GameService`
  marca as descobertas ao chocar, presentear, fundir e resgatar pet do passe; o estado ganha
  `index` (salvo no perfil, não zera no rebirth) e vai no `State` para o `IndexController`
  (ordem 10 no menu).
- `Logic/SeasonPass` (puro) + `SeasonPassService`: 10 tiers, XP por ações já validadas
  (limpar 15, coletar 1/500 itens com teto 15 por piscina, missão 20, evento 5), resgates
  certos por tier/trilha, rollover de temporada. O serviço é carregado com require tardio
  no `GameService.Init` (ele requer o `GameService`, e o require no topo travaria a carga);
  o `DataService` salva `data.pass` e chama `Attach`/`Detach`; o resgate chama
  `GameService.Refresh` para o HUD atualizar. Remotes `ClaimPassTier` / `PassState`;
  `SeasonPassController` é a janela (ordem 9 no menu). A posse premium vem de
  `state.passes.SeasonPass` (7º passe em `Game.Shop.Passes`, `GamePassId = 0` até criar
  no Dashboard) e nunca é salva.
- `Logic/ZoneMechanics` (puro): uma mecânica por formato (zona) e por tema (piscina toda),
  com portão de rebirth/missões e avô para quem completou a escada 1–9. Entra no `GameRules`
  como 8º argumento opcional (depois de `SocialRules`), junto com `TradeRules` (9º) e
  `IndexRules` (10º); sem injeção o ritmo é exatamente o de antes. `GameRules.collect` e
  `stat` aplicam os multiplicadores; a coleta passiva não usa a mecânica. `state.touch`
  existe no `State` (só da sessão), mas o servidor ainda não recebe o sinal do cliente.

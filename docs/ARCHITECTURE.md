# Arquitetura

Servidor autoritativo: o cliente só envia intenções (`BuyUpgrade`, `Rebirth`, `GoHome`, `SkipTutorial`, `RequestState`).

## Bolinhas e poço
A piscina é uma grade 20x20 de **contagens** (`Logic/PoolRules`): cada coluna sabe quantas bolinhas tem. O
servidor tira em cone (`collect`) e escorre o que ficou alto (`settle`), mandando em `PoolFlow` quem foi para onde;
o cliente anima a própria peça rolando. O cliente cria Parts apenas para as
bolinhas **visíveis** da própria piscina (6 camadas do topo, 4 no celular, e as laterais expostas), com um
enchimento escuro por coluna abaixo delas, e um apoio invisível por
coluna faz o jogador afundar junto com o nível. As piscinas dos outros são um bloco com a altura que falta.
O `PlotService` abre o buraco no chão e move o fundo conforme a fase.

## Módulos
- `shared/Config/Game` números de design
- `shared/Logic` regras puras (PoolRules, GameRules, Layout, ProfileManager, SessionLock)
- `server/Services` PlotService (mundo e terrenos), GameService (tick, compras), DataService (salvamento)
- `server/Lib` BackpackModel (mochila visível)
- `client/Controllers` Pool (bolinhas), Hud, Tutorial (faixa e seta), Audio, Effects

## Competição
`CompetitionService` (eventos e recordes), `LeaderboardService` (OrderedDataStore e placares) e as regras
puras em `Logic/CompetitionRules`. O servidor transmite `Event` a cada segundo.

## Rede
Cliente→servidor passa por limite de taxa e validação. Servidor→cliente: `State`, `PoolFull`,
`PoolDelta` (só células alteradas), `Pools` (resumo de todos, 1x/s), `Notice`.

## Dados
DataStore com lock de sessão. Salva progresso e as 400 contagens da piscina. Reaproveitado do Core Heist.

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
- `Logic/PetRules` e `Logic/MetaRules` (impulsos, visuais, base, diário, missões): puros, injetados no
  `GameRules`. Inventário de pets por variante `"Id:grau"`.
- O servidor manda os atributos já calculados em `State.stats`; o cliente não recalcula.
- `BaseService` só desenha a base (e o botão de construir no mapa); as regras ficam no `GameService`.
- Interface: `Lib/UI` (tema claro, abas, listas) e uma janela por controlador. `Lib/PetModels` serve o
  mundo e as telas (ViewportFrame).

## v0.12.0
- `server/Lib/BaseYard` desenha o quintal (gramado, caminhos, cerca, portal, canteiro de obras e enfeites);
  `server/Lib/BaseModels` desenha as construções. `Logic/BaseProgress` (puro) diz quantos marcos a base alcançou.
- Prévia dos modelos sem abrir o Studio: `python tools/preview/render.py <pets|tiers|base|buildings|props> saida.png`
  (precisa de numpy e Pillow). É uma imitação: luz, materiais, textos e partículas só aparecem no Studio.

## v0.13.0
`MonetizationService` trata `ProcessReceipt`: entrega pelo `GameService`, grava pelo `DataService.SaveNow` e
só então confirma. A regra de entrega (`GameRules.grantProduct`) é pura e testada.

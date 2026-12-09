# Pool Cleaning Tycoon

Tycoon competitivo para Roblox: cada jogador tem um poço que começa com 8.000 bolinhas e cresce a cada fase (20 mil, 30 mil, 50 mil, 120 mil... 2 milhões). Colete, encha a
mochila, venda, melhore, limpe a piscina para passar de fase e faça rebirth. Até 8 piscinas por servidor.

**Status**: v0.21.2 (ainda não publicada; passes e produtos com Robux ainda sem ID — criar no Dashboard e colar os IDs, veja `docs/PUBLICAR.md`). Troca entre jogadores (pets, estátuas e amostras de bolinha mutada, com guia de valor), índice de coleção (57 entradas, pets Brilhantes de ~1% no ovo), passe da temporada (10 tiers em 30 dias, trilhas grátis e premium, recompensas certas), uma mecânica própria por formato e por tema de piscina, 11 formatos de piscina — 5 orgânicos novos (Coração, Pino, Gato, Serpentina, Orgânica) — e enfeites compráveis ao redor do lote com Charme de até +10% na venda. Testado no Roblox Studio com 1 jogador (2026-12-06) e com 239 testes puros de lógica (0 falhas). Ainda sem teste com 2+ jogadores, no celular, com salvamento real ou com compra real.

> O nome público da experiência na loja do Roblox só muda no Creator Dashboard (Basic Info > Name) — renomear o código não muda o nome da loja. Depois de publicar a v0.16.0, troque o nome lá para **Pool Cleaning Tycoon** (detalhes em `docs/PUBLICAR.md`).

## Novidades na v0.21.2
- **O contorno da piscina é o formato** — na v0.20.0 as células fora do formato viraram azulejo azul, mas visto de cima a piscina continuava um retângulo azul. Agora cada trecho fora do formato tem uma tampa de grama de 1 stud no topo da coluna de azulejo: de cima, as células inativas leem como gramado e a área azul é exatamente o formato (Coração com lóbulos e ponta, Pino com cabeça, Gato com orelhas, S da Serpentina, spa da Orgânica); de dentro do poço, a parede do contorno continua azulejo com uma borda de grama no topo. A borda de mármore e o deck continuam retangulares. Ver D-067 em `docs/DECISIONS.md`.

## Novidades na v0.21.1
- **Mapa sumido consertado** — depois de puxar a v0.21.0 o jogo abria só com o céu e o HUD, sem chão, praça ou piscina: a v0.21.0 criou a ação de comprar enfeite (`BuyDecoration`) no servidor e na loja, mas esqueceu de declarar o nome na lista única de RemoteEvents, então o servidor travava esperando um evento que nunca seria criado — e como o serviço do jogo carrega antes do serviço que constrói o mundo, o mundo nunca era construído. O nome foi declarado e, de quebra, o servidor agora dá erro claro no Output quando um RemoteEvent não foi declarado, em vez de travar o boot em silêncio. Regra nova: toda ação nova precisa entrar em `Remotes.luau`. Ver D-066 em `docs/DECISIONS.md`.

## Novidades na v0.21.0
- **Enfeites ao redor da piscina** — nova aba **Decoração** na loja, com 6 enfeites compráveis com moedas: **Tocha tiki** (300, 4 tochas com chama e luz nas quinas do deck), **Espreguiçadeira** (500, 2 ao lado do deck), **Fogueira** (800, anel de pedras com fogo e 3 bancos), **Deck ampliado** (1500, deck mais largo com canto de descanso e entrada maior), **Mini-piscina de bolinhas** (2500, poço decorativo com borda de pedras) e **Spa de bolinhas** (3000, poço redondo grudado na piscina com calha de bolinhas descendo para ela). Cada enfeite soma **Charme: +2% no valor de venda, até +10%** — o nível aparece na aba e no título do HUD, a posse salva junto com o perfil e sobrevive ao rebirth. E um detalhe que o Hugo pediu: as piscinas são de bolinhas, não de água — a mini-piscina e o spa são de bolinhas da cor do tema, estáticas, fora da economia. Ver D-065 em `docs/DECISIONS.md`.

## Novidades na v0.20.0
- **5 formatos orgânicos de piscina** — a piscina não é mais só quadrado, círculo e L: entraram **Coração** (dois lóbulos em cima e a ponta embaixo), **Pino** (cabeça redonda em cima do corpo oval, como o pino de boliche), **Gato** (corpo redondo com duas orelhas triangulares), **Serpentina** (faixa em S) e **Orgânica** (corpo curvilíneo de 3 elipses com um spa redondo acoplado). O sorteio por fase agora cobre os 11 formatos (fases 3–13, repetindo; fases 1–2 continuam sempre Quadrada) e cada formato novo tem sua mecânica de zona: lóbulos do Coração +20% coleta, cabeça do Pino +30% coleta, orelhas do Gato +30% valor, crista da Serpentina +20% coleta e spa da Orgânica +30% valor — sempre posicional, nunca muda a contagem. O índice de coleção foi de 52 para 57 entradas. E as células fora do formato não são mais cubos verdes de grama dentro da piscina: a coluna é do azulejo azul das paredes do poço, com tampa de grama no topo, e a área azul é exatamente o formato (v0.21.2, ver D-067). Ver D-064 em `docs/DECISIONS.md`.

## Novidades na v0.19.3
- **Configuração de tipos de vez** — o `check.ps1` travava na análise de tipos: o `globalTypes.d.luau` da máquina estava desatualizado e faltavam tipos do Roblox (`Player`, `Instance`, `task`, `warn`...). Agora o arquivo atual (luau-lsp 1.70.1) vive no repo em `tools/globalTypes.d.luau` e o `check.ps1` aponta para ele — nada de arquivo fora do repo. Por baixo havia 96 diagnósticos reais no modo estrito, todos corrigidos sem mudar o jogo. O verificador ainda achou dois bugs de verdade: o texto flutuante de comemoração (`floating`) era chamado antes de existir e quebraria qualquer `burst` de celebração, e a estátua Tesouro passava o material como se fosse `CFrame` e quebraria ao ser montada. Ver D-063 em `docs/DECISIONS.md`.

## Novidades na v0.19.2
- **Coleta consertada** — sugar bolinha travava o jogo inteiro: na primeira coleta, o `GameService` chamava `TradeRules.grantSamples`, que não existe no módulo (é método da instância criada por `TradeRules.new`), e o erro matava o loop de ticks — nada mais funcionava. Agora o serviço usa a instância (`Trade.grantSamples`) e cada tick roda dentro de `pcall`, para um erro isolado não derrubar o jogo. E o sugador agora só aparece dentro da própria piscina (ou perto dela, 8 studs de margem): fora dela, o jogador anda com as mãos livres e o som de sucção fica mudo. Ver D-062 em `docs/DECISIONS.md`.

## Novidades na v0.19.1
- **Botões consertados** — reservar a piscina (e comprar, equipar, fundir, resgatar e confirmar troca) não funcionava: clicar dava erro no `UI.flash` e a ação nunca chegava ao servidor. Causa: em Luau, `local x = UI.button(..., function() ... x ... end)` deixa o `x` valendo `nil` dentro do callback — o local só existe depois da declaração. Corrigido em 14 botões de 8 telas declarando antes (`local x`) e atribuindo depois (`x = UI.button(...)`). Ver D-061 em `docs/DECISIONS.md`.

## Novidades na v0.19.0
- **Troca (Trade Plaza)** — dois jogadores do mesmo servidor trocam pets, estátuas e amostras de bolinha mutada (a bolinha em si não é trocável: ela mora na piscina; coletar de célula mutada concede amostras, teto de 20 por jogador). Guia de valor em pontos para comparar os dois lados, confirmação dupla e execução atômica no servidor — se um item mudou entre a oferta e o confirm, nada se move. Grátis, sem Robux, e sem mexer em moedas, gemas, tempo, medalha ou ranking. Ver D-057 em `docs/DECISIONS.md`.
- **Índice de coleção** — a janela Coleção mostra tudo que existe para juntar: 52 entradas (9 pets x 3 graus, 9 Brilhantes, 3 variantes de bolinha, 7 temas, 6 formatos), com % de conclusão, selos por tema e marcos de 25/50/75/100%, e a lista do que falta com onde conseguir. Pet **Brilhante** nasce só no ovo (~1% ao chocar), vale x1,5 de força multiplicando com o grau, e a fusão preserva o Brilhante. A descoberta fica guardada mesmo que o pet saia do inventário. Ver D-058 em `docs/DECISIONS.md`.
- **Passe da Temporada** — Temporada 1 "Festa na Piscina", 30 dias, 10 tiers, trilhas grátis e premium. XP vem de jogar: limpar fase (15), coletar (1 a cada 500 itens, teto de 15 por piscina), missão (20) e evento (5). Recompensas certas, nunca sorteio: grátis soma 165 gemas + Foca no tier 10; premium (passe pago por temporada, preço sugerido 349 Robux, ID ainda a criar) soma 200 gemas + Tubarão no tier 5 + Dragão Dourado no tier 10. Quem compra no meio da temporada libera os tiers premium já alcançados. Ver D-059 em `docs/DECISIONS.md`.
- **Mecânica por zona** — cada formato e cada tema tem uma mecânica própria: Correnteza no centro da Redonda (+25% coleta), Pista na faixa da Retangular (+20%), Encruzilhada na Cruz (+30%), Fundo profundo no Losango (+25% valor), Bolso do canto no L (+30% valor); Doces grudento, Frutas suculenta, Gelo escorregadio (+15% velocidade), Ouro pesado, Cristais frágil, Planetas com gravidade baixa. As zonas fundas destravam por rebirth (1 ou 2) ou missões (8–24); quem já completou a escada 1–9 destrava tudo. Os tamanhos das fases não mudam (o "salto de 250x" é cumulativo em 8 degraus de 1,5x–2,5x). Ver D-060 em `docs/DECISIONS.md`.

## Novidades na v0.18.0
- **Primeiros 10 minutos refeitos** — quem entra pela primeira vez começa numa piscina de treino de 200 bolinhas (rasa, no meio do poço), nasce virado para as bolinhas e limpa a piscina em ~12 s; na primeira venda ganha um ovo da Praia de graça e o pet já equipa. A fase 1 continua com 8 mil bolinhas. Primeiro rebirth em ~5 min, não mais ~10. Ver D-053 em `docs/DECISIONS.md`.
- **Mutações e jackpot** — algumas células da piscina nascem Dourada (x10 na venda) ou Arco-íris (x50); durante eventos aparece a Festiva (x3). Uma coleta grande de célula mutada é anunciada para todo o servidor. Mutações multiplicam o valor, nunca a contagem. Ver D-054 em `docs/DECISIONS.md`.
- **Social: visitar, presentear e bônus de amigos** — no menu de piscinas dá para VISITAR a piscina de outro jogador; na janela de Pets dá para presentear um pet para alguém do servidor; cada amigo no mesmo servidor dá +10% de moedas (até +40%). Sem roubo no lançamento. Ver D-055 em `docs/DECISIONS.md`.
- **Rebirth na fase 3 com desbloqueio** — 1º rebirth: +1 pedestal de estátua; 2º: +1 vaga de pet; 3º: Coletor Automático (coleta sozinho 10% da sua taxa, mesmo longe da piscina); 4º: +1 pedestal; 5º: +1 vaga de pet. O número de rebirths aparece no HUD e na placa da piscina. Ver D-056 em `docs/DECISIONS.md`.

## Novidades na v0.17.2
- **Animações dos pets por espécie** — cada um dos 9 pets anima o modelo inteiro do seu jeito: o patinho balança, o peixinho nada em S, o caranguejo anda de lado, o dragão voa alto e faz looping, a foca dá cambalhota. Truque a cada 6–12 s e mergulho próprio de cada espécie ao coletar. No celular a amplitude cai para 60%.

## Novidades na v0.17.1
- **Fases a partir da 10 no ciclo 1-2-5** — o texto prometia 1-2-5 (fase 10 com 5M, 13 com 50M), mas o código calculava 2-5-10 (4M e 40M). Alinhado ao texto: 5M, 10M, 20M, 50M, 100M, 200M... As fases 1-9 não mudam, então o ritmo não muda. Ver D-051 em `docs/DECISIONS.md`.
- **Medalha de Ouro alcançável na 1ª piscina** — era 120 s, mas a fase 1 limpa em ~2,4 min na primeira corrida, então só dava Prata. Agora: Ouro 3 min, Prata 4,5 min, Bronze 7 min. Ouro na primeira corrida é possível, mas apertado (e a simulação nem conta a subida do poço). Ver D-052 em `docs/DECISIONS.md`.

## Novidades na v0.17.0
- **UI refeita por completo** — novo sistema visual único (escala tipográfica, padding real, sombras, estados de hover/pressionado/desabilitado/selecionado), HUD reorganizado (carteira num cartão só, painel da fase com altura automática, faixa "MOCHILA CHEIA! Vá vender" fora da barra), menu lateral em cartão branco com a legenda dentro do botão, e modais com fechar tocando fora. O texto não sai mais do quadrado: `UI.fitText` (encolhe até o mínimo), `UI.measure` (painel dimensionado pelo texto mais longo) e quebra de linha com altura para o pior caso, em todas as telas. Detalhes em `docs/UI.md`.
- **Mapa bem maior e lotes dispersos** — área cercada de 452×296 para 680×520 studs (2,6x), espaçamento entre lotes de 80 para 160 e fileira de 56 para 140: 90 studs de grama entre decks vizinhos (eram 10). Praça central com chafariz e spawn, caminhos até cada lote, placas "Piscina livre" menores e só visíveis de perto (não invadem mais a vista do vizinho).
- **Escolha de piscina** — o jogador não nasce mais com lote: nasce na praça central e escolhe uma das 8 piscinas no menu, vendo livre/ocupada, dono, fase e % limpa. Quem pega primeiro fica com o lote; o outro recebe aviso e escolhe outro. Quem já tem lote salvo volta direto para o lote dele. Troca de lote não existe (D-050). Ver D-049/D-050 em `docs/DECISIONS.md`.

## Novidades na v0.16.1
- **Textura das bolinhas corrigida** — as manchas e faixas brancas da captura da fase 1 não eram decal nem textura: eram peças brancas filhas da bolinha (faixa branca em 1 de cada 7 bolinhas do topo, ponto quase branco em todas e a emenda do molde). As bolinhas agora são lisas, só com o brilho suave do plástico.
- **Som do aspirador para com a mochila cheia** — antes o loop continuava tocando (até 40% do volume) parado sobre as bolinhas com a mochila cheia; agora o servidor zera a proximidade quando não há espaço e o cliente faz o fade-out. Ao vender e abrir espaço, o som volta sozinho.
- **UI refeita** — emojis trocados por ícones desenhados com formas de UI (`UI.icon()` em `src/client/Lib/UI.luau`: moeda, gema, mochila, pata, estátua, coroa, carrinho, presente, baú, troféu, medalha e outros; detalhes em `docs/UI.md`), animações em todas as telas (entrada de painéis, pulso e hover nos botões, barras animadas, flash ao comprar, toast com ícone por tipo), e estados de desabilitado claros. Nenhum fluxo mudou: mesmos botões, mesmos eventos. Arte final em imagem ainda pendente — os ícones desenhados são o lugar certo para trocar quando houver IDs verificados.

## Novidades na v0.16.0
- **Novo nome: Pool Cleaning Tycoon** — "Pool" sozinho sumia na busca; o nome novo diz o jogo (limpar piscina) e o gênero (tycoon). Ver D-048 em `docs/DECISIONS.md`.
- **Tela de carregamento refeita** — título novo em duas linhas, bolhas de água, dicas sobre estátuas, rebirth, sugador e pets, e progresso honesto: a barra nunca finge 100% antes do perfil carregar, o status diz a etapa ("Carregando o jogo..." / "Carregando seu progresso...") e, se a conexão estiver lenta, avisa antes de entrar.
- **Revisão completa** do jogo (auditoria de código e gameplay) — sem mudança de economia, contadores, IDs ou sons.

## Abrir no Studio
1. Abra `dist/Pool.rbxl` (duplo clique).
2. Aperte **Play** (F5).
3. Para testar a competição: aba Test > Clients and Servers > 2 players.

Para salvar o progresso: publique o jogo e ligue Game Settings > Security > Enable Studio Access to API
Services. Sem isso ele funciona, só não salva. Defina o tamanho máximo do servidor como **8**.

## Comandos
```powershell
powershell -ExecutionPolicy Bypass -File check.ps1       # testes, tipos e gera o .rbxl
C:\Tools\luau\luau.exe tests/sim_economy.luau            # ritmo das fases
C:\Tools\luau\luau.exe tests/sim_progress.luau           # quando saem ovos, pets e construções
C:\Tools\rojo\rojo.exe serve                             # sincronizar com o Studio aberto
```

Documentação em `docs/`. Números do jogo em `src/shared/Config/Game.luau`.

## Ligar os passes
1. No Creator Dashboard, abra o jogo > Monetization > Passes e crie os sete: Mochilona, Venda em dobro,
   Pet extra, Turbo para sempre, VIP, Colecionador e Passe da Temporada. Coloque cada um à venda com o preço que quiser
   (sugestões em `docs/PUBLICAR.md`; o Passe da Temporada tem preço sugerido de 349 Robux — ver D-059).
2. Cole o número (ID) de cada passe em `GamePassId`, no bloco `Shop` de `src/shared/Config/Game.luau`.
3. Rode `check.ps1` e publique de novo.

Se o duplo clique no `.rbxl` não abrir, use no Studio **File > Open from File**.


## Publicar (precisa ser você, com a sua conta)
1. No Studio, com o jogo aberto: **File > Publish to Roblox** e crie a experiência.
2. Game Settings > Security: ligue **Enable Studio Access to API Services** (salvamento).
3. Em Places > o seu lugar, defina o máximo de jogadores como **8**.
4. Crie os passes (acima). Só deixe o jogo **público** depois de testar salvar, sair e entrar.


## Modo de teste e salvamento
- No Studio o jogo começa com moedas e gemas infinitas. Para jogar normal: `Test.InfiniteMoney = false`
  em `src/shared/Config/Game.luau` e rode `check.ps1`. No jogo publicado o modo de teste não existe.
- Arquivo aberto do PC **não salva**. Para salvar: File > Publish to Roblox, ligue API Services e dê Play.
  A cada versão nova: abra o `.rbxl` e use **File > Publish to Roblox As…**, escolhendo o mesmo jogo.
- O canto de baixo da tela diz se está salvando.

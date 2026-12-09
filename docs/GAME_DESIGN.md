# Game Design

Jogo: **Pool Cleaning Tycoon** (v0.16.0; antes só "Pool" — ver D-048). Tycoon de limpar piscina
com sugador: cada jogador tem a sua piscina, coleta bolinhas, vende, compra upgrades, limpa a
piscina para passar de fase, faz rebirth e coleciona estátuas no jardim.

## Loop
Entrar na própria piscina → coleta automática ao redor (começa em 6 bolinhas por vez) → mochila enche → ir à área de venda → comprar
upgrades → limpar a piscina (bônus, próxima fase) → rebirth.

## Primeiros 10 minutos (v0.18.0)
Quem entra pela primeira vez não começa na piscina de 8 mil bolinhas: começa numa piscina de
treino de 200 bolinhas, concentradas no meio do poço, rasa (1 camada), Quadrada. Limpar a
piscina de treino paga o bônus normal de limpeza (50 moedas na fase 1) e enche a piscina de
verdade (8 mil); não dá medalha, recorde nem estátua e não conta para a competição. O jogador
nasce virado para as bolinhas e o tutorial já existente aponta para a piscina e depois para a
área de venda. Na primeira venda ele ganha um ovo da Praia de graça (não é compra nem sorteio
pago: o ovo é garantido) e o pet que nascer dele já equipa se houver vaga. Saves antigos de
quem já jogou não passam pela piscina de treino, e o rebirth nunca volta para ela.

## Mutações e jackpot (v0.18.0)
Algumas células da piscina nascem mutadas: Dourada (1% das células, venda x10) e Arco-íris
(0,2%, venda x50). A mutação é da célula, não da bolinha: tudo que se coleta daquela célula
vale o multiplicador, e quando a célula esvazia a mutação some. A cada 45 s nasce 1 mutação
nova por piscina (20 s durante eventos, até 12 células mutadas). Durante eventos, 2 células
ganham a variante Festiva (x3). Uma coleta de uma célula mutada que vale 1.000 ou mais (vezes
o valor do item da fase) é anunciada para todo o servidor com efeito — o jackpot. Mutações
multiplicam o VALOR de venda, nunca a contagem: 1 item coletado continua sendo 1 item na
mochila e na venda.

## Social: visitar, presentear e bônus de amigos (v0.18.0)
As 8 piscinas do servidor deixam de ser 8 jogos solo: no menu de escolha de piscina, os lotes
ocupados mostram VISITAR para quem já tem lote — o jogador é teleportado para a piscina do
outro, de frente para o poço dela, e pode olhar a piscina e o jardim. A própria piscina
continua funcionando enquanto ele visita (os pets coletam de longe); para coletar de novo é
preciso voltar ("Voltar à minha piscina"). Na janela de Pets há Presentear: manda o pet
selecionado para outro jogador do servidor (com XP, desequipa se estava equipado; 1 presente
a cada 10 s por jogador). Não há presente de bolinha (bolinhas não saem da piscina) nem roubo:
roubar bolinha de outro jogador não existe no lançamento — um evento de "splash" com roubo
opcional pode ser testado depois (D-055). Amigos no mesmo servidor dão +10% de moedas por
amigo, até +40% (4 amigos). O bônus de amigos vale para o ranking de tempo como os impulsos
de gemas: está disponível para todo mundo, sem compra.

## Troca (Trade Plaza) (v0.19.0)
Dois jogadores do mesmo servidor trocam pets, estátuas e amostras de bolinha
mutada, com um guia de valor em pontos para comparar os dois lados. A troca é
uma janela: cada lado oferece itens, os dois confirmam e o servidor valida e
executa tudo de uma vez — se qualquer item mudou entre a oferta e a
confirmação (vendeu, fundiu, presenteou), nada se move e os dois confirmam de
novo. Pet equipado desequipa sozinho ao sair (como o presente); estátua no
pedestal sai do pedestal sozinha ao sair. Uma troca concluída por jogador a
cada 10 s; sessão parada por 120 s expira sozinha. A troca é grátis, sem Robux,
e nunca mexe em moedas, gemas, tempo de fase, medalha ou ranking: os dois
lados trocam só itens.

Amostra: bolinha não tem inventário — ela mora na piscina — então a bolinha
mutada em si não é trocável. Quando o jogador coleta de uma célula mutada, uma
parte dos itens mutados vira "Amostra" num inventário só de troca (teto de 20
amostras por jogador). A amostra não tem valor de venda, não entra na mochila
e não muda a contagem real: ela é só o souvenir da mutação, e é ela que
circula na troca. Só a coleta manual dá amostra — pet ajudante e Coletor
Automático não. O valor da amostra no guia vem só do multiplicador da
variante (Dourada x10, Arco-íris x50, Festiva x3).

Guia de valor (pontos relativos, nunca dinheiro real): o valor de um item é o
que ele custaria para conseguir de novo. Pet: base da raridade (Comum 10, Raro
25, Épico 60, Lendário 150) vezes a força (grau x nível). Estátua: 20 vezes o
multiplicador da raridade vezes o do grau. Amostra: 5 vezes o multiplicador da
variante. A janela mostra o total dos dois lados e diz quem oferece mais.

## Competição
Cada jogador tem a sua piscina, lado a lado (decisão do dono do projeto). Disputa pelo placar do servidor
(Rebirths, Fase, total coletado) e pelas placas sobre cada piscina mostrando o % limpo.

- **Medalhas** por tempo para limpar a piscina: Ouro 3 min (bônus dobrado), Prata 4,5 min (+50%),
  Bronze 7 min (+25%). Medalhas e recordes do servidor são anunciados a todos.
- **Eventos** de 90 s, o 1º aos 2 min e depois a cada 4 min: Corrida de Coleta (top 3 ganham), Hora do
  Ouro (venda em dobro), Super Coletor (coleta em dobro).
- **Ranking global** em três placares no corredor: mais coletados, mais rebirths, fase 1 mais rápida.

## Fases e conteúdo
Itens por fase: 8 mil, 20 mil, 30 mil, 50 mil, 120 mil, 250 mil, 500 mil, 1 milhão, 2 milhões e segue 1-2-5; cada
item vale +5% por fase. A contagem é sempre real: 1 item coletado é 1 item na mochila e na venda, sem
multiplicador escondido. Cada fase tem um formato (Quadrada, Redonda, Retangular, Cruz, Losango, L,
Orgânica, Serpentina, Pino, Gato ou Coração),
determinístico pela fase e pelos rebirths: fases 1-2 são sempre Quadrada (quadrado aberto, sem ilha no
meio) e a partir da fase 3 o hash sorteia entre os 11 (3..13 = Pino, Serpentina, Orgânica, L, Losango, Cruz, Retangular, Redonda, Quadrada, Coração, Gato, repetindo). A grade cresce com o tier (28 nas fases 1-3, 32 nas 4-6, 36 nas 7+; no máximo
57,6 x 57,6 studs). O poço é fundo e o nível desce conforme se retira; há escadas nos meios das bordas
ativas e o botão Subir no fundo. Na tela, desenhar 1 milhão de bolinhas é impossível, então o cliente só
desenha as camadas do topo e o nível visual desce proporcionalmente ao que falta — o HUD e a economia usam
a contagem real. Temas em ciclo: bolinhas, doces, frutas, gelo, ouro, cristais, planetas.

## Mecânica por zona (v0.19.0)
Cada formato e cada tema tem uma mecânica própria, além do visual: a fase não
é só um número maior. A mecânica muda a velocidade de coleta ou o valor de
venda — nunca a contagem (1 item coletado continua sendo 1 item na mochila e
na venda). A piscina de treino é sempre Quadrada/Bolinhas sem mecânica: o
jogador novo aprende a base antes de ganhar bônus de zona.

| Formato | Mecânica | Onde vale | Efeito |
|---|---|---|---|
| Quadrada | Praça aberta | tudo | base |
| Redonda | Correnteza | centro | coleta +25% |
| Retangular | Pista | faixa central | coleta +20% |
| Cruz | Encruzilhada | cruzamento dos braços | coleta +30% |
| Losango | Fundo profundo | centro | valor +25% |
| L | Bolso do canto | canto dos braços | valor +30% |
| Orgânica | Spa | círculo do spa | valor +30% |
| Serpentina | Crista | crista central da faixa | coleta +20% |
| Pino | Cabeça do pino | cabeça (círculo de cima) | coleta +30% |
| Gato | Orelhas | triângulos das orelhas | valor +30% |
| Coração | Lóbulos | dois círculos de cima | coleta +20% |

| Tema | Mecânica | Efeito |
|---|---|---|
| Bolinhas | Base | — |
| Doces | Grudento | coleta −10%, valor +15% |
| Frutas | Suculenta | valor +10% |
| Gelo | Esgorregadio | velocidade +15% |
| Ouro | Pesado | coleta −15%, valor +25% |
| Cristais | Frágil | valor +20% só em coluna íntegra |
| Planetas | Gravidade baixa | coleta +15% |

As mecânicas das zonas mais fundas são destravadas por rebirth ou missões:
Cruz, Losango, Pino, Serpentina, Gelo e Ouro no rebirth 1 (ou 8–12 missões); L, Orgânica,
Coração, Gato, Cristais e Planetas no rebirth 2 (ou 18–24 missões). Quem já completou a escada 1–9 uma
vez destrava tudo (os saves antigos não perdem nada: as formas e os temas não
mudam, só o bônus novo é que passa a valer). No celular o efeito é 60% do
valor (1.25 vira 1.15). A coleta dos pets e do Coletor Automático não usa a
mecânica da zona: ela premia quem coleta posicionado.

## Itens raros e pets
Raros brilham acima da piscina (5 numa piscina nova, depois 1 a cada 45 s): Gema (1), Diamante (5) e Baú
(moedas de 4 mochilas). Um ovo custa 10 gemas; as chances aparecem na tela. Os 3 melhores pets ajudam:
coletam sozinhos e/ou aumentam a venda. Gemas e pets não zeram no rebirth.

| Pet | Chance | Coleta sozinho | Venda |
|---|---|---|---|
| Patinho | 50% | +5% | |
| Peixinho | 30% | | +10% |
| Polvo | 14% | +12% | +5% |
| Tubarão | 5% | +20% | +20% |
| Dragão | 1% | +35% | +50% |

## Upgrades
| Upgrade | Efeito |
|---|---|
| Coletor | quantas pega por vez (6 no início; +1 por nível e +7% composto; uma pegada a cada 0,25 s) |
| Mochila | capacidade até vender (150 no início) |
| Alcance | raio de coleta |
| Tênis | velocidade |

## Rebirth (v0.18.0)
Exige fase 3 (+2 a cada rebirth: 3, 5, 7...). Zera moedas, upgrades e fase. Dá +50% de moedas
e +25% de coleta — e, a cada rebirth, um desbloqueio novo: pedestal de estátua no 1º e no 4º
(máx. 8 pedestais no jardim), vaga de pet no 2º e no 5º, e o Coletor Automático no 3º (coleta
sozinho 10% da sua taxa, +5 pp por rebirth depois, teto 25%). O número de rebirths aparece no
HUD, na placa da piscina e no aviso de rebirth, junto com o que foi desbloqueado. Gemas, pets
e estátuas não zeram. A partir do 7º rebirth não há desbloqueio novo na lista — os bônus de
+50%/+25% continuam sendo a mudança visível; um desbloqueio novo para rebirths altos ainda
não foi decidido (ver D-056).

## Ritmo (simulação de jogador ativo, não validado com pessoas)
Piscina de treino em ~12 s; primeiro ovo (grátis, na 1ª venda) em ~36 s; fase 1 em ~2,3 min;
primeiro rebirth em ~4-5 min (4,8 min na simulação de economia, 3,7 min na de progresso),
segundo em ~8-12 min, terceiro em ~17-28 min. Em 180 min de jogo ativo: 6 rebirths, 747 gemas,
74 ovos, 32 estátuas. A simulação não conta o tempo de subir do poço, então o real deve ser mais
lento. Medalha de ouro (3 min) é apertada na 1ª piscina (2,3 min na simulação, sem contar a
subida do poço) e passa a valer mesmo nas fases seguintes. Com as mecânicas de zona ligadas
(v0.19.0), as simulações foram re-rodadas: a simulação coleta varrendo a piscina inteira (não
se posiciona na zona), então ela mede o pior caso — rebirth 6 em 117,8 min (eram 112,1) e
661 gemas em 180 min (eram 747). O motivo: as penalidades de tema (Doces −10%, Ouro −15% de
coleta) valem na piscina toda, enquanto os bônus de formato só valem dentro da zona — quem
não se posiciona sente só a penalidade. Quem coleta posicionado na zona ganha +20–30% de
taxa naquela zona; o ganho real de jogar posicionado ainda não foi medido — é estimativa,
não simulação, e vale playtest antes de calibrar.

## Loja (Robux, compra única)
| Passe | Efeito |
|---|---|
| Mochilona | mochila com o dobro (o baú, que paga em mochilas, também dobra) |
| Venda em dobro | vendas pagam o dobro; soma com a Hora do Ouro |
| Pet extra | 4 pets equipados em vez de 3 |

Quem tem qualquer passe não marca o tempo da fase 1 nem recorde do servidor (ainda ganha medalha). Não há
ovo, gema nem sorteio pago.

## Visual
- **Sugador:** bocal na mão e mangueira até a mochila. Enquanto suga há um redemoinho de ar; cada item entra
  girando pelo bocal e passa pela mangueira. O bocal cresce e muda de cor com o Coletor.
- **Mochila:** tanque transparente que enche com a cor do tema; a luz fica vermelha quando cheia.
- **Itens:** bolinhas com brilho e emenda; balas, pirulitos e rosquinhas; seis frutas; gelo com neve e, às
  vezes, um peixe congelado; moedas, barras e pepitas; cristais com ponta; Terra, Saturno, Lua e gigante gasoso.
- Gemas lapidadas, baú com tampa e ferragens, e cada pet com o formato do seu bicho.

## Poço e escorrimento (v0.8.0; grade e profundidade atualizadas na v0.15.1)
Poço de 44,8 x 44,8 studs na fase 1 (grade 28 x 1,6): ~15 de fundo na fase 1 (8000 itens / 784
células = 11 camadas) e até 80 nas maiores (teto do tier). O sugador abre uma cratera e os itens em volta
escorrem para dentro, cada tema do seu jeito: bolinhas e frutas quase líquidas; planetas caem devagar, com
pulos altos; doces e ouro aguentam um degrau maior; gelo desliza em blocos; cristais quase não cedem. Quem
anda no meio empurra os itens. No fundo aparece o botão **Subir** (as escadas continuam).

## Mapa
Parque aquático: calçadas de madeira, barraca listrada na venda, palmeiras, guarda-sóis, praça com postes e
bandeirinhas, portais, chafariz, toboágua, cerca, árvores e morros.

## Interface e som (v0.9.0)
- Moedas e gemas no alto à esquerda; fase, piscina e mochila no centro; melhorias (recolhíveis) à direita.
- Menu lateral: Pets, Loja e Som. Uma janela de cada vez.
- Som: volumes de música e efeitos separados, de 0 a 10, salvos no perfil.
- Música de fundo: "Relaxed Scene" e "Happy Song" (APM Music, públicas no Roblox).
- Tela de carregamento animada ao entrar.

## Hall da Fama e toboágua
Os três placares saíram da rua e ficam numa praça atrás da fileira de piscinas, com caminho a partir do centro.
O toboágua tem escada, calha sólida e escorrega de verdade; pular sai no meio.


## Pets (v0.10.0, substitui a parte de pets acima)
- 9 pets em 4 raridades, com até quatro bônus: coleta sozinho, venda, alcance e sorte.
- 3 ovos (Praia 10, Recife 40, Abismo 150 gemas), chances mostradas na tela.
- O jogador escolhe a equipe (3 vagas; +1 com passe, +1 com Cantinho Pet nível 3).
- Nível 1 a 20: ganham experiência enquanto o jogador coleta (+5% de força por nível).
- Fusão: 3 iguais viram Dourado (x2,2); 3 dourados viram Arco-íris (x5).

## Animações dos pets (v0.17.2)
Cada espécie anima o modelo inteiro do seu jeito (`src/shared/Logic/PetAnimations.luau`, puro e testado; o `PetController` converte a pose em CFrame). Os modelos são peças Anchored sem rig, então não há animação peça por peça — o que muda é balanço, inclinação, giro, altura e mergulho. No celular a amplitude cai para 60%.

| Pet | Andando/seguindo | Truque (a cada 6–12 s) | Mergulho |
|---|---|---|---|
| Patinho | balança de um lado para o outro (waddle), pulinho constante | pulinho de quack | de cabeça para baixo, batendo asa |
| Peixinho | nada em S, balançando o rabo | dardo para frente | mergulho raso e rápido |
| Caranguejo | anda de lado, aos solavancos | disparada lateral | de lado, inclinado 55° |
| Polvo | flutua devagar, pulsando | pulso com giro | a jato, girando |
| Tartaruga | desliza lenta e estável, quase sem balanço | se encolhe | devagar, quase reto |
| Foca | quica como bola | cambalhota (giro 360°) | de barriga (flop, -70°) |
| Tubarão | cruza reto, só com o vai-e-vem da cauda | dardo para frente | em dardo, -55° |
| Baleia | flutua majestosa e lenta, alta | pulo com jato | em arco profundo, -60° |
| Dragão | voa alto batendo asa (pitch + roll rápidos) | looping (giro 360° no pitch) | em picada, -45° |

## Índice de coleção (v0.19.0)
A janela Coleção mostra tudo que existe para juntar no jogo, com % de conclusão,
selos e a lista do que falta com onde conseguir. São 57 entradas: 9 espécies de pet
x 3 graus (Normal, Dourado, Arco-íris) = 27, 9 Brilhantes (um por espécie), 3
variantes de bolinha (Dourada, Arco-íris, Festiva), 7 temas e 11 formatos. A
descoberta fica guardada mesmo que o pet saia do inventário (presente ou fusão):
o índice é memória, não inventário. Saves antigos ganham o progresso retroativo
que dá para derivar (pets que ainda têm, tema atual, fase 1 limpa); formatos
limpos antes da v0.19.0 (fora a fase 1) começam do zero, porque o save não
guardava isso.

- **Pets:** cada espécie mostra os 3 graus (● descoberto, ○ faltando) e a estrela
  ✦ quando já teve um Brilhante da espécie. Quem falta mostra o ovo e a chance.
- **Brilhante:** variante ortogonal ao grau — um pet Brilhante é "Id:grau*" e vale
  x1,5 de força, multiplicando com o grau (Dourado Brilhante x3,3; Arco-íris
  Brilhante x7,5). Nasce só no ovo, com ~1% de chance ao chocar; nunca está à
  venda, nunca é sorteio pago (ovos só custam gemas ganhas jogando). Não muda a
  contagem de nada: 1 item coletado continua sendo 1 item.
- **Fusão com Brilhante:** 3 Brilhantes iguais viram 1 Brilhante do grau acima;
  fundir sem Brilhante nunca cria Brilhante. O grau máximo (Arco-íris) não funde.
- **Variantes de bolinha:** Dourada (célula mutada, ~1% das células), Arco-íris
  (~0,2%) e Festiva (só durante eventos, 2 células por evento). Conta quando o
  jogador coleta da célula mutada.
- **Temas:** contam quando vistos (entrar numa fase com o tema). O selo do tema
  exige limpar uma piscina nele. Quem falta mostra as fases do ciclo (ex.:
  Planetas nas fases 7, 14, 21...).
- **Formatos:** contam quando a piscina é limpa naquele formato. Quem falta mostra
  onde cai (ex.: Pino na fase 3, Cruz na fase 8; Quadrada nas fases 1-2, sempre).
- **Selos:** um por tema (piscina limpa no tema) e marcos de colecionador a 25%,
  50%, 75% e 100% ("Colecionador Iniciante", "Colecionador", "Colecionador
  Veterano", "Mestre Colecionador"). Selos são só coleção: não dão bônus, para
  não mexer no equilíbrio.

## Enfeites do lote e Charme (v0.21.0)
- Aba **Decoração** na loja: 6 enfeites compráveis com moedas, um de cada — Tocha tiki (300, põe 4 tochas com chama e luz nas quinas do deck), Espreguiçadeira (500, põe 2 ao lado do deck), Fogueira (800, anel de pedras com fogo, luz e 3 bancos), Deck ampliado (1500, deck mais largo, canto de descanso com 2 bancos e entrada maior), Mini-piscina de bolinhas (2500) e Spa de bolinhas (3000).
- **As piscinas são de bolinhas, não de água**: a mini-piscina natural e o spa do documento de pesquisa viraram poços decorativos de bolinhas da cor do tema, estáticos — o spa fica grudado na borda de trás da piscina, com uma calha curta de bolinhas descendo para ela. Nada de água, nenhuma cascata, nenhum spillover. As bolinhas decorativas não entram na economia, não são coletáveis e não contam no HUD.
- **Charme**: cada enfeite soma +2% no valor de venda das bolinhas, teto de +10%. O nível aparece na aba Decoração e no título do HUD. A posse salva junto com o resto do perfil e sobrevive ao rebirth.
- Posições fixas ao redor do lote, fora da grade, fora do caminho até a venda e fora dos pedestais do jardim; o deck e os enfeites são refeitos a cada compra e a cada troca de fase (o tema muda e as bolinhas decorativas mudam junto).

## Loja (v0.10.0)
- Impulsos de 5 min com gemas: Moedas x2, Turbo Coletor, Mochila Elástica, Trevo da Sorte.
- Visuais do sugador e rastros, com moedas ou gemas.
- Passes (Robux) continuam "Em breve" até terem ID. Nada pago é sorteado.

## Loja (v0.15.0)
- Abas Passes / Produtos / Impulsos / Visuais.
- Passe novo: Colecionador (179 Robux): +1 pedestal de estátua e +10% de chance de drop de estátua.
- Produto novo: Estátua Lendária do Coletor (299 Robux): 1 estátua Lendária do Coletor garantida, não é sorteio.
- O sugador ganhou pulso, redemoinho mais forte e fluxo animado na mangueira, com som de sucção em loop
  que acompanha a taxa de coleta; limpar a piscina, ganhar estátua, fundir e ganhar medalha têm
  brilho e som próprios. Efeitos reduzidos no celular.

## Som do sugador (v0.15.2)
- O som do sugador é um aspirador de verdade: "Vacuum Cleaner 3 (SFX)", rbxassetid://9120361375
  (ID de base de terceiros, a confirmar no Studio — ver Audio.luau).
- Ele liga quando o jogador CHEGA PERTO das bolinhas, antes de sugar a primeira: o servidor manda
  a proximidade (0..1) pelo atributo "VacuumNear", calculada da distância até a bolinha mais
  próxima dentro do alcance + 6 studs. Só perto, sem sugar, o aspirador fica baixo (até 40% do
  volume, pitch perto de 0.9, marcha lenta); sugando, sobe com a taxa (pitch 0.9..1.15). O volume
  entra e sai com fade suave (~0.3s para subir, ~0.5s para descer), e para ao sair da piscina.
- Se o aspirador não carregar em ~5s, o jogo volta sozinho para o pop antigo em loop, para nunca
  ficar sem som de sucção. Com efeitos no mudo (sfx 0), nada toca.

## Jardim das Estátuas (v0.15.0, substitui a Base)
A Base foi removida. Atrás de cada piscina fica o Jardim das Estátuas, com pedestais (6 iniciais; +1 com
o passe Colecionador; máx. 8). Só a estátua colocada no pedestal dá buff. Ao limpar a piscina há ~55% de
chance de ganhar 1 estátua — nem toda piscina dá estátua. Há 8 tipos, cada um com 1 buff: Coletor (+%
coleta), Moeda (+% venda), Mochila (+% capacidade), Alcance (+studs), Sorte (+% velocidade de raros),
Velocidade (+% movimento), Tesouro (+% bônus ao limpar) e Pet (+% força/XP dos pets). Raridades: Comum
(x1), Raro (x1,8), Épico (x3) e Lendário (x5), com chances que melhoram levemente com a fase. Fusão: 3
iguais (mesmo tipo, raridade e grau) viram 1 do grau acima — Normal → Dourada (x2,2) → Arco-íris (x5).
Buffs somam por tipo, com teto de +200% (Alcance: +6 studs). Estátuas não zeram no rebirth, como
pets e gemas.

## Voltar todo dia (v0.10.0)
Prêmio diário de 7 dias seguidos (5 a 40 gemas) e 3 missões sempre ativas que pagam gemas.

## Passe da Temporada (v0.19.0)
Temporada de 30 dias ("Festa na Piscina", a primeira), com 10 tiers e duas trilhas:
grátis e premium. O progresso (XP do passe) vem de jogar: limpar uma fase (15 XP),
coletar (1 XP a cada 500 itens, teto de 15 XP por piscina), cumprir uma missão
(20 XP) e participar de um evento (5 XP, se coletou 100 itens durante ele). O tier 10
precisa de 3.800 XP no total — um jogador regular (30 min/dia) chega lá por volta do
dia 20-24 da temporada, não num fim de semana.

Recompensas são CERTAS, nunca sorteio: cada tier lista exatamente o que dá. Trilha
grátis: 165 gemas ao longo da temporada e, no tier 10, uma Foca garantida. Trilha
premium (passe pago com Robux, por temporada): 200 gemas, um Tubarão garantido no
tier 5 e um Dragão Dourado garantido no tier 10 — o item limitado da temporada (só
sai daqui ou fundindo 3 Dragões). Quem compra o passe no meio da temporada libera
os tiers premium que já alcançou.

Quando a temporada acaba, o progresso zera e as recompensas não resgatadas expiram;
a compra premium vale só para aquela temporada. O passe não mexe em contagem de
itens (1 item coletado continua sendo 1 item) nem no ranking de tempo: quem tem
qualquer passe já fica fora dele, como os outros passes.

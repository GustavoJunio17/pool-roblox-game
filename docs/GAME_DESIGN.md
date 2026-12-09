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
multiplicador escondido. Cada fase tem um formato (Quadrada, Redonda, Retangular, Cruz, Losango ou L),
determinístico pela fase e pelos rebirths: fases 1-2 são sempre Quadrada (quadrado aberto, sem ilha no
meio) e a partir da fase 3 o hash sorteia entre os 6 (3..8 = Cruz, Losango, L, Quadrada, Redonda,
Retangular, repetindo). A grade cresce com o tier (28 nas fases 1-3, 32 nas 4-6, 36 nas 7+; no máximo
57,6 x 57,6 studs). O poço é fundo e o nível desce conforme se retira; há escadas nos meios das bordas
ativas e o botão Subir no fundo. Na tela, desenhar 1 milhão de bolinhas é impossível, então o cliente só
desenha as camadas do topo e o nível visual desce proporcionalmente ao que falta — o HUD e a economia usam
a contagem real. Temas em ciclo: bolinhas, doces, frutas, gelo, ouro, cristais, planetas.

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
subida do poço) e passa a valer mesmo nas fases seguintes.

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

# Game Design

## Loop
Entrar na própria piscina → coleta automática ao redor (começa em 1 bolinha por vez) → mochila enche → ir à área de venda → comprar
upgrades → limpar a piscina (bônus, próxima fase) → rebirth.

## Competição
Cada jogador tem a sua piscina, lado a lado (decisão do dono do projeto). Disputa pelo placar do servidor
(Rebirths, Fase, total coletado) e pelas placas sobre cada piscina mostrando o % limpo.

- **Medalhas** por tempo para limpar a piscina: Ouro 5 min (bônus dobrado), Prata 7 min (+50%),
  Bronze 10 min (+25%). Medalhas e recordes do servidor são anunciados a todos.
- **Eventos** de 90 s, o 1º aos 2 min e depois a cada 4 min: Corrida de Coleta (top 3 ganham), Hora do
  Ouro (venda em dobro), Super Coletor (coleta em dobro).
- **Ranking global** em três placares no corredor: mais coletados, mais rebirths, fase 1 mais rápida.

## Fases e conteúdo
Itens por fase: 1 mil, 5 mil, 10 mil, 20 mil, 50 mil, 100 mil, 200 mil, 500 mil, 1 milhão e segue 1-2-5; cada
item vale +5% por fase. Até 20 mil, cada bolinha na tela é 1 item; acima disso cada bolinha vale várias.
A contagem mostrada é sempre a real. A piscina é um poço quadrado, o nível desce conforme se retira e há
escadas nos cantos. Temas em ciclo: bolinhas, doces, frutas, gelo, ouro, cristais, planetas.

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
| Coletor | quantas pega por vez (1 no início, +1 por nível; uma pegada a cada 0,25 s) |
| Mochila | capacidade até vender |
| Alcance | raio de coleta |
| Tênis | velocidade |

## Rebirth
Exige fase 5 (+2 a cada rebirth). Zera moedas, upgrades e fase. Dá +50% de moedas e +25% de coleta.

## Ritmo (simulação de jogador ativo, não validado com pessoas)
Fase 1 em ~8 min; primeiro rebirth em ~21 min. A simulação não conta o tempo de subir
do poço, então o real deve ser mais lento. Medalha de ouro (5 min) é meta para depois dos upgrades.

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

## Poço e escorrimento (v0.8.0)
Poço de 32 x 32 studs: ~34 de fundo na fase 1 e ~77 na maior. O sugador abre uma cratera e os itens em volta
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

## Loja (v0.10.0)
- Impulsos de 5 min com gemas: Moedas x2, Turbo Coletor, Mochila Elástica, Trevo da Sorte.
- Visuais do sugador e rastros, com moedas ou gemas.
- Passes (Robux) continuam "Em breve" até terem ID. Nada pago é sorteado.

## Base (v0.10.0)
Terreno atrás de cada piscina, com 6 construções de 3 níveis que não somem no rebirth: Usina (moedas
sozinha, recolhidas na placa do cofre), Casa (usina rende offline), Jardim (venda), Fonte da Sorte (raros),
Cantinho Pet (treino), Estátua (coleta). Cor do piso à escolha.

## Voltar todo dia (v0.10.0)
Prêmio diário de 7 dias seguidos (5 a 40 gemas) e 3 missões sempre ativas que pagam gemas.

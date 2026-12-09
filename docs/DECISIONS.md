# Decisões

- **D-001** Uma piscina por jogador (escolha do dono), não compartilhada.
- **D-002** Bolinhas são dados, não Parts, no servidor. (A premissa de 1 milhão foi trocada pela D-015.)
- **D-003** Coleta automática ao andar na piscina; funciona igual no PC e no celular.
- **D-004** Abaixo de 2% restante o coletor puxa a piscina inteira, para não caçar as últimas bolinhas.
- **D-005** A mochila guarda o valor do que foi coletado, então trocar de fase não muda o preço dela.
- **D-006** 8 terrenos por servidor.
- **D-007** (substituída pela D-015) Peças somem em curva (`DrainCurve`) e afundam ao alcance do coletor: com 1 milhão, a proporção
  exata mal mudava a tela.
- **D-008** Sem teleporte para vender; só "voltar à minha piscina" quando longe. Assim o Tênis tem utilidade.
- **D-009** Sons usam os arquivos que vêm com o Roblox; trocáveis em `Config/Audio`.
- **D-010** A corrida mede o aproveitamento do próprio coletor, para iniciante ativo poder ganhar de veterano.
- **D-011** Sem DataStore, os placares mostram o ranking só do servidor.
- **D-012** Gemas só se ganham jogando; as chances dos ovos ficam visíveis.
- **D-013** Os 3 melhores pets são equipados sozinhos, sem tela de inventário.
- **D-014** A coleta dos pets não conta na corrida.
- **D-015** (pedido do dono) Quantidade real: 10.000 bolinhas num poço fundo, 1 por vez no início, e cada uma
  retirada baixa o nível. Save novo (`PoolTycoon_v2`), pois o antigo não é compatível.
- **D-016** Só passes de compra única; nada de sorteio pago.
- **D-017** Quem tem passe fica fora do ranking de tempo, para o placar continuar justo.
- **D-018** O aviso de compra concluída não libera nada sozinho; o servidor confirma a posse antes.
- **D-019** Modelos feitos por código com peças do Roblox, sem arquivos enviados; detalhes só no topo e
  desligados no celular, por desempenho.
- **D-020** (pedido do dono) Poço mais estreito e bem mais fundo, com os mesmos 10.000 itens.
- **D-021** Fluidez por regra de monte (degrau máximo por tema), não por física: milhares de peças com física
  travariam o jogo.
- **D-022** Botão Subir no fundo do poço; ele deixa na entrada da piscina, não na venda (mantém a D-008).
- **D-023** (pedido do dono) Iluminação `Future` com sombras mais fortes; o Roblox reduz sozinho em aparelhos fracos.
- **D-024** Música só de áudio público e gratuito publicado pela APM no Roblox.
- **D-025** O escorregar é conduzido no cliente (dono do personagem); não dá vantagem no jogo.

- **D-026** Ovos e impulsos custam só gemas ganhas jogando: não há sorteio pago com Robux.
- **D-027** Impulso comprado com gemas conta para o ranking de tempo (qualquer um consegue); passe pago não.
- **D-028** Construções da base são permanentes; o cofre da usina zera no rebirth.
- **D-029** Interface clara com contorno grosso; só moedas, gemas, fase e menu ficam sempre na tela.
- **D-030** Hall da Fama foi para a ponta oeste da rua, para dar lugar às bases.

- **D-031** Base inteira leva cerca de 1h20 de jogo ativo (simulação); raros por piscina nova caíram de 5 para 3
  e as missões ficaram maiores, para gema não sobrar.

- **D-032** Modo de teste (dinheiro infinito) só no Studio, com banco de dados separado (`_teste`) e sem
  gravar no ranking mundial.
- **D-033** Parede invisível na cerca; piscina dos outros jogadores é sólida por cima.

- **D-034** Pets no estilo "chibi" (cabeça grande, olhos pretos brilhantes, bochechas); dourado e arco-íris
  não repintam o rosto.
- **D-035** A cor escolhida da base pinta caminhos, praça e lotes; o gramado continua verde.
- **D-036** Enfeites do quintal em 3, 6, 10, 14 e 18 níveis somados: só visual, sem bônus, para não mexer no
  equilíbrio.
- **D-037** Itens pagos nunca são sorteio e não vendem gemas (gemas abrem ovos).
- **D-038** Produto pago só é confirmado ao Roblox depois de o progresso ser gravado; o número da compra fica
  no perfil para não entregar duas vezes.
- **D-039** Quem comprou qualquer coisa não entra no ranking de tempo.
- **D-040** (pedido do dono) Piscinas de 1 mil a 1 milhão e além (substitui D-015 e D-020). No máximo 20 mil
  bolinhas desenhadas; nas maiores cada uma vale várias.
- **D-041** Coletor cresce em ritmo composto (até milhares por vez), mochila até milhões, valor do item só +5%
  por fase e construções mais caras. Na simulação: 1ª piscina ~2 min, 8ª ~10 min, base completa ~1h20.

- **D-042** (pedido do dono) A Base foi removida e substituída pelo Jardim das Estátuas: sem construções,
  sem cofre e sem ganho offline. Estátuas dão buff só no pedestal, não zeram no rebirth, e saves antigos
  com a base são lidos sem quebrar (campos ignorados).
- **D-043** (pedido do dono) Contagem real de bolinhas: 1 item é 1 item na mochila e na venda, sem
  multiplicador na economia. O que é quantizado é só o desenho: nas fases grandes cada bolinha na tela
  vale vários itens, e a profundidade visual tem teto por tier (30/55/80 studs).
- **D-044** (pedido do dono) Piscinas com 7 formatos sorteados de forma determinística (fase + rebirths),
  grade 20/24/28 por tier. A fase 1 é um Anel pelo hash — o centro é uma ilha de grama e o jogador coleta
  a partir da borda; se isso frustrar no teste, forçar a fase 1 como Quadrada é uma decisão de produto.
- **D-045** 8 terrenos por servidor com alocador puro (`Logic/Plots`): primeiro livre, idempotente, e a
  liberação adiada na saída não rouba o terreno de quem entrou depois.
- **D-046** Loja com passe Colecionador (179 Robux: +1 pedestal, +10% de drop de estátua) e produto
  Estátua Lendária do Coletor (299 Robux: 1 estátua garantida, não é sorteio). Sons novos reutilizam IDs
  de áudio já usados no projeto; Suction e StatueDrop têm TODO para trocar pelo ID público definitivo.
- **D-047** (v0.15.1) Fim do Anel: 6 formatos (Quadrada, Redonda, Retangular, Cruz, Losango, L); fases 1-2
  sempre Quadrada (a primeira piscina é um quadrado aberto, sem ilha no meio; o centro (0,0) é ativo) e
  a partir da fase 3 o hash Knuth sorteia sobre 6 (3..8 = Cruz, Losango, L, Quadrada, Redonda,
  Retangular, repetindo; cada rebirth desloca 4 casas). Save antigo com Anel cai em Quadrada. Grade
  28 (fases 1-3) / 32 (4-6) / 36 (7+); Cells máximo 36 (57,6 studs). Tamanhos novos (atualiza D-040):
  8 mil, 20 mil, 30 mil, 50 mil, 120 mil, 250 mil, 500 mil, 1 milhão, 2 milhões, segue 1-2-5.
  Coletor base 6 (era 1; Growth 1.07, Step 1) e Mochila base 150 (era 25; Growth 1.35) para compensar
  o poço fundo. Bolinhas menores no desenho (DIAMETER 1.2 -> 1.1, shift do slot 0.25 -> 0.12, jitter
  ±0.08, filler Lerp 0.35 -> 0.2). Espaçamento entre terrenos 80 (era 72) e distância à fileira 56
  (era 52). Ritmo medido, igual ao da v0.15.0: fase 1 em 2,4 min, fases 2-4 em 2,4 / 2,5 / 3,3 min,
  rebirth 1 aos ~10 min (10,7 na sim de economia, 9,0 na de progresso); em 180 min: 5 rebirths, 539
  gemas, 53 ovos, 22 estátuas. Profundidade da fase 1: 8000 itens / 784 células = 11 camadas = 14,85 studs.

- **D-048** (v0.16.0) Novo nome: **Pool Cleaning Tycoon** (antes só "Pool"). "Pool" sozinho é
  genérico e some na busca da loja; o nome novo junta os três termos que o jogador procura —
  "Pool" + "Cleaning" (o verbo do jogo: limpar a piscina com o sugador) + "Tycoon" (o gênero:
  upgrades, fases, rebirth). "Crystal Pool" e "Splash Pool" descrevem cenário, não o jogo, e
  "Aqua Clean" perde o termo "Pool" na busca. Aplicado em `Meta.Name`, na tela de carregamento,
  na placa do portão, em `default.project.json`, no README e nos docs. NÃO muda: o DataStore
  (`StoreName = "PoolTycoon_v2"`, mudar quebra saves), os leaderboards `PoolTop_*_v1`, os
  identificadores de código (`PoolRules`, `PoolController` etc.) nem o arquivo `dist/Pool.rbxl`.
  O nome público da experiência só muda no Creator Dashboard (Basic Info > Name) — o código não
  muda o nome da loja. Tela de carregamento refeita junto: título em duas linhas ("POOL
  CLEANING" / "TYCOON"), bolhas de água sobre as bolinhas, 10 dicas (estátuas, rebirth, sugador,
  pets), progresso honesto (barra vai a 85% no tempo mínimo e rasteja até 92% esperando o perfil,
  nunca finge 100%) e status por etapa ("Carregando o jogo..." / "Carregando seu progresso..."),
  com aviso de conexão lenta e dica de reentrar se passar dos 25 s de timeout.

- **D-049** (v0.17.0, pedido do dono) Mapa bem maior, lotes dispersos e escolha de piscina.
  Espaçamento entre lotes 80 -> 160 (2x) e distância à fileira 56 -> 140 (2,5x): a folga de
  deck a deck entre vizinhos vai de 10,4 para 90,4 studs e o vão entre as bordas das piscinas
  no corredor, de 54,4 para 222,4 studs. A área cercada cresce de 452x296 para 680x520 studs
  (2,6x) e o gramado, de 700x580 para 800x640 (os tamanhos agora são derivados dos lotes em
  `Layout.groundHalf`/`playHalf`, não fixos). No meio do corredor fica a praça central (piso
  de pedra de raio 48 ao redor do chafariz, postes e bancos) com 4 pontos de nascimento em
  volta do chafariz, e um caminho de pedra liga a rua à área de venda de cada lote. A rua
  central vai de cerca a cerca e os portões foram para as pontas; bancos e vasos saíram de
  cima dos caminhos dos lotes; nenhuma árvore nasce dentro do retângulo de um lote. A placa
  de cada piscina foi para o centro da própria piscina, menor (14 studs, era 28) e visível
  só até 90 studs (era 300) — o "Piscina livre" do vizinho não invade mais a vista de
  ninguém; quem está longe vê o estado dos lotes no menu, não na placa.
  Fluxo novo: ninguém nasce mais com lote. O jogador entra na praça (os nascimentos dos
  lotes deixaram de ser neutros, então ninguém cai na piscina de outro) e o menu de escolha
  abre com os 8 lotes (livre/ocupado, dono, fase e % limpa). O claim é atômico no servidor
  (`Plots.claim`: teste e atribuição na mesma chamada) — o primeiro fica, o segundo recebe
  "taken", volta à escolha e escolhe outro, sem travar e sem duplicar lote. Depois do claim
  o servidor teleporta o jogador ao lote, envia a piscina da fase dele e grava o lote no
  save na hora. Quem tem lote salvo (campo novo `plot` no save v2) volta direto para o
  lote dele, se ainda estiver livre neste servidor; se estiver ocupado, escolhe outro no
  menu. Saves antigos sem o campo abrem o menu normalmente. Com os 8 lotes ocupados, quem
  entra espera na praça e o menu atualiza ao vivo quando um lote libera (não há mais o
  kick de "Servidor cheio" — o limite de 8 jogadores continua sendo o do Studio). Custo de
  FPS do mapa maior é desprezível: chão e cerca são as mesmas poucas lajes, só maiores; a
  praça soma ~90 parts fixas e os caminhos 8; sem luzes, partículas ou scripts novos.

- **D-050** (v0.17.0) Troca de lote: nunca. Nem com a piscina intacta, nem sem progresso.
  A piscina (contagens, fase), o jardim de estátuas e o progresso são todos endereçados
  pelo índice do lote, e o lote fica guardado no save; trocar exigiria migrar poço e jardim
  no meio da sessão e reescrever o save, com risco de duplicar ou perder a piscina de
  alguém numa corrida de claim. O menu de escolha continua reabrível (botão "Piscinas"), mas
  para quem já tem lote ele só mostra os lotes e os teleportes ("Voltar ao centro" /
  "Voltar à minha piscina"). Se um dia houver troca, ela precisa de migração de poço e
  jardim e de uma decisão nova — não é só liberar o botão.

- **D-051** (v0.17.1, decisão do dono sobre o item B3 da auditoria) Tamanho das fases a partir
  da fase 10 segue o ciclo 1-2-5 do texto, não o 2-5-10 que o código calculava: fase 10 = 5M,
  11 = 10M, 12 = 20M, 13 = 50M, e assim por diante. O código (`phaseItems` em
  `src/shared/Logic/GameRules.luau`) usava o ciclo { 2, 5, 10 } sobre os 2M da fase 9, dando
  4M/40M nas fases 10/13, enquanto o comentário em `Game.luau`, o `GAME_DESIGN.md` e o
  `ARCHITECTURE.md` prometiam 1-2-5. Corrigido com o ciclo { 2.5, 5, 10 } na mesma fórmula —
  fases 1-9 não mudam, então o ritmo da simulação (fase 1 ~2,4 min, 1º rebirth ~10,7 min)
  continua igual.

- **D-052** (v0.17.1, decisão do dono sobre o item B11 da auditoria) Medalhas: Ouro 180 s,
  Prata 270 s, Bronze 420 s (antes 120/180/300). Com Ouro em 120 s a fase 1, que limpa em
  ~2,4 min (144 s) na primeira corrida — e a simulação nem conta a subida do poço — só dava
  Prata, e o `GAME_DESIGN.md` ainda dizia que o Ouro de 5 min era folgado na 1ª piscina, o
  que era o tempo do Bronze. Com 180 s o Ouro fica alcançável na primeira corrida, mas
  apertado; Prata e Bronze acompanham (4,5 min e 7 min). Os limites são inclusivos
  (`segundos <= limite`). Testes de medalha atualizados em `tests/suites/Competition.luau`,
  incluindo os limites exatos.

- **D-053** (v0.18.0, P0-1) Primeiros 10 minutos: piscina de treino em vez de encolher a
  fase 1. A fase 1 continua com 8 mil bolinhas (a escada de fases, os recordes e a
  simulação não mudam); quem nunca jogou começa numa piscina de treino de 200 bolinhas,
  concentradas nas 6x6 células centrais (`PoolRules.concentrate`), rasa (1 camada,
  Quadrada, grade 28) e com o jogador nascendo virado para as bolinhas. Limpar a piscina
  de treino paga o bônus normal de limpeza (50 moedas na fase 1) e enche a piscina de
  verdade, mas não avança a fase, não dá medalha, recorde nem estátua e não é reportado
  à competição (`Clear.tutorial`). Na primeira venda o jogador ganha um ovo da Praia de
  graça (`grantStarterPet`): garantido, sem custo e sem sorteio pago — o ovo é aberto na
  hora e o pet equipa se houver vaga. Saves antigos de quem já jogou não passam pela
  piscina de treino (só saves novos), e o rebirth nunca volta para ela. O tutorial
  existente (passos 1-4) não mudou: com a mochila de 150 e ~24 itens/s, a primeira venda
  chega em ~6 s e o primeiro upgrade (Coletor nível 1, 40 moedas) cabe na primeira
  mochila. Ritmo novo na simulação de economia: piscina de treino em ~12 s, fase 1 em
  ~2,3 min, 1º rebirth em ~4,8 min (era ~10 min).

- **D-054** (v0.18.0, P0-2) Mutações e jackpot. A mutação é uma propriedade da CÉLULA da
  grade, não da bolinha: enquanto a célula tem itens, tudo que se coleta dela vale o
  multiplicador; quando esvazia, a mutação some (o servidor remove em `PoolRules.collect`
  e o cliente espelha em `PoolController.onDelta`, para os itens que escorrerem de volta
  não virarem ouro). Dourada: 1% das células ao criar a piscina, venda x10. Arco-íris:
  0,2%, venda x50. Festiva: só em eventos, x3 (2 células por evento). A cada 45 s nasce
  1 mutação nova por piscina (20 s durante eventos, máx. 12 células mutadas). Uma coleta
  de célula mutada que vale 1.000 ou mais (vezes o valor do item da fase) é o jackpot:
  anúncio para todo o servidor com efeito (`Notice "Jackpot"`). Mutações multiplicam o
  VALOR de venda, nunca a contagem — a regra de contagem real (D-015) continua intacta.
  O módulo é puro (`Logic/Mutations.luau`), injetado em `GameRules` como os outros, e
  as mutações são salvas no perfil (até 12 entradas, com validação ao carregar).

- **D-055** (v0.18.0, P0-3) Social: visitar, presentear e bônus de amigos — sem roubo no
  lançamento. Visitar: no menu de escolha de piscina, lotes ocupados mostram VISITAR
  para quem já tem lote; o servidor teleporta o visitante para o spawn do lote do outro,
  de frente para o poço (`PlotService.TeleportVisit`), sem mudar o RespawnLocation dele.
  A piscina do visitante continua funcionando (os pets coletam de longe); coletar de
  novo exige voltar, porque a coleta manual usa as coordenadas da própria piscina — não
  há exploit de coletar na piscina alheia. Presentear: o pet selecionado vai para outro
  jogador do servidor (com XP, desequipa se estava equipado; 1 presente a cada 10 s por
  jogador; `Logic/SocialRules.giftPet`). Não há presente de bolinha: bolinhas não saem
  da piscina (não existe inventário de bolinha). Roubo de bolinha não existe no
  lançamento — num jogo de velocidade de limpeza, roubar é griefing direto; um evento
  de "splash" com roubo opcional pode ser testado depois. Bônus de amigos: +10% de
  moedas por amigo no mesmo servidor, teto +40% (4 amigos); conta para o ranking de
  tempo como os impulsos de gemas (disponível para todo mundo, sem compra), não como
  os passes (D-017). A contagem de amigos é só da sessão (não salva) e é recalculada
  na entrada e na saída de jogadores.

- **D-056** (v0.18.0, P0-5) Rebirth na fase 3 com desbloqueio a cada rebirth. BasePhase 5
  -> 3 (depois +2 por rebirth: 3, 5, 7...). Cada rebirth dá um desbloqueio novo,
  configurável em `Game.Rebirth`: pedestal de estátua no 1º e no 4º (o jardim tem 8
  lugares, então o pedestal do 4º não aparece para quem já tem o passe Colecionador —
  nesse caso o Coletor Automático preenche a lista, então todo rebirth tem algo
  visível), vaga de pet no 2º e no 5º, Coletor Automático no 3º (10% da taxa do jogador,
  passivo mesmo longe da piscina, +5 pp por rebirth depois, teto 25%). O número de
  rebirths aparece como status no HUD, na placa da piscina e no aviso de rebirth, junto
  com o desbloqueio. A partir do 7º rebirth não há desbloqueio novo na lista (pedestais
  e vagas esgotados, coletor no teto) — os bônus de +50%/+25% continuam sendo a mudança
  visível; um desbloqueio novo para rebirths altos (novo tema, nova zona) ainda não foi
  decidido. Detalhe: com 6 vagas de pet (3 + passe + 2 rebirths), o 6º pet divide a
  posição de seguimento do 1º (`PetController` usa `SLOTS[i] or SLOTS[1]`) — sobreposição
  cosmética, sem erro.
- **D-057** (v0.19.0) Troca (Trade Plaza): dois jogadores do mesmo servidor
  trocam pets, estátuas e amostras de bolinha mutada, com guia de valor em
  pontos (`Logic/TradeRules.luau`, puro e testado; `TradeService` no servidor;
  `TradeController` no cliente). Fluxo: convite → ofertas dos dois lados →
  confirmação dupla → validação e execução atômica no servidor. Mudar a
  oferta desconfirma os dois lados; a posse é validada de novo na execução,
  então um item vendido/fundido/presenteado entre a oferta e o confirm não
  some nem duplica — a troca falha e nada se move. Pet equipado desequipa
  sozinho (como o presente, D-055); estátua no pedestal sai do pedestal
  sozinha. Cooldown de 10 s por jogador entre trocas concluídas; sessão aberta
  sem ação expira em 120 s; um jogador só participa de uma troca por vez.
  Amostra (decisão desta frente): a v0.18.0 deixou o presente de bolinha de
  fora porque bolinha não tem inventário; a troca usa a mesma ideia com um
  passo a mais — coletar de célula mutada concede amostras (5% por item
  mutado, teto de 20 por jogador) num inventário só de troca, sem valor de
  venda e sem tocar na contagem real. Só a coleta manual concede amostra.
  Guia de valor em pontos relativos (nunca dinheiro real): pet = base da
  raridade x força (grau x nível); estátua = 20 x raridade x grau; amostra =
  5 x multiplicador da variante. A troca não envolve moedas, gemas, Robux,
  tempo de fase, medalha nem ranking, então não cria atalho para o ranking de
  tempo (D-017) nem para o passe (a posse de passe continua fora da troca).
  Alternativa considerada e descartada: trocar a bolinha mutada em si — exigiria
  inventário de bolinha, que não existe, e mexeria na contagem real da piscina.
  Integração: os números vivem em `Game.Trade` (movidos de
  `TradeRules.DEFAULTS`); `GameRules.collect` devolve o mapa de mutações como
  4º valor e o `GameService` concede as amostras na coleta manual; o botão do
  menu é a ordem 8 ("Trocar").

- **D-058** (v0.19.0) Índice de coleção / bestiário, com Brilhante ortogonal ao
  grau. O índice tem 52 entradas (9 espécies x 3 graus, 9 Brilhantes, 3 variantes
  de bolinha, 7 temas, 6 formatos) e guarda a descoberta mesmo que o pet saia do
  inventário; saves antigos ganham o progresso retroativo que dá para derivar.
  "Dourado" e "Arco-íris" já eram os graus de fusão dos pets (x2,2 e x5) e não
  mudam — o Brilhante é um flag ortogonal ("Id:grau*", x1,5 multiplicando com o
  grau), então chaves antigas ("Id:grau") continuam válidas e saves antigos
  carregam como não Brilhante. O Brilhante só nasce no ovo (~1% ao chocar,
  nunca à venda, nunca sorteio pago: ovos só custam gemas ganhas jogando, D-012),
  e fundir 3 Brilhantes dá 1 Brilhante do grau acima (fundir sem Brilhante nunca
  cria Brilhante). Formatos contam quando limpos; temas contam quando vistos, e
  o selo do tema exige limpar uma piscina nele. Selos não dão bônus (só coleção),
  para não mexer no equilíbrio. Chance e multiplicador do Brilhante vivem em
  `Game.Pets` (`ShinyChance = 0,01`, `ShinyMult = 1,5`); o segundo sorteio ao
  chocar é um `math.random()` separado do sorteio da espécie (sem correlação).
  Integração: o `GameService` marca as descobertas ao chocar, ao receber
  presente, ao fundir e ao resgatar pet do passe; o botão do menu é a ordem 10
  ("Coleção") — a 3 já era da Loja.

- **D-059** (v0.19.0) Passe da temporada: 10 tiers em ~30 dias, trilhas grátis e
  premium, recompensas certas (nunca sorteio). O XP vem só de ações que o servidor
  já validou (limpar fase, coletar, missão, evento) — nenhum número do cliente é
  confiado — e tem teto por piscina, para fase gigante não virar XP gigante. Fim da
  temporada zera o progresso e expira o que não foi resgatado; a compra premium é
  por temporada. O item limitado é o Dragão Dourado do tier 10 premium (garantido,
  não sorteado). O passe não alimenta o ranking de tempo (D-017 já exclui quem tem
  passe) nem multiplica contagem de itens (D-015). Temporada 1 "Festa na Piscina"
  (placeholder: 15 dez 2026–14 jan 2027, `StartUnix` a confirmar antes de publicar)
  e preço premium sugerido de 349 Robux — o que vale é o do Creator Dashboard, e o
  `GamePassId` continua 0 ("Em breve") até o passe ser criado lá. Integração: o
  `SeasonPassService` é carregado com require tardio no `GameService.Init`
  (ele requer o `GameService`, e o require no topo travaria a carga); o
  `DataService` salva `data.pass` e o resgate chama `GameService.Refresh` para o
  HUD atualizar na hora. O botão do menu é a ordem 9 ("Passe") — a 8 já era da troca.

- **D-060** (v0.19.0, auditoria de ritmo) Uma mecânica por formato e por tema,
  com portão de rebirth/missões — e os `Sizes` ficam. A auditoria mediu a
  escada 8 mil → 2 milhões: os degraus são de 1,5x–2,5x (o "salto de 250x" é
  cumulativo, em 8 fases), o maior degrau isolado é fase 4 → 5 (50 mil →
  120 mil, 2,4x) e o tempo por rebirth dobra a cada volta (~5 → ~10 → ~22
  min). O problema não é o número: as fases 3–9 são o mesmo loop com outra
  máscara e outro `Flow` — repintura. Por isso a correção é mecânica + portão,
  não reescrever os `Sizes` (que sustentam sims, medalhas e docs). Cada formato
  ganha uma zona com bônus (Redonda +25% de coleta no centro, Retangular +20%
  na faixa, Cruz +30% no cruzamento, Losango +25% de valor no fundo, L +30% de
  valor no bolso; Quadrada é a base) e cada tema ganha uma regra (Doces −10%
  coleta / +15% valor, Frutas +10% valor, Gelo +15% velocidade, Ouro −15%
  coleta / +25% valor, Cristais +20% valor só em coluna íntegra, Planetas +15%
  coleta; Bolinhas é a base). As zonas fundas destravam por rebirth (1 ou 2)
  ou missões (8–24), e quem já completou a escada 1–9 destrava tudo (avô —
  nenhum save antigo perde forma, tema ou progresso). Decisões de
  implementação: a mecânica é destravada, não a forma — `shapeForPhase`
  continua determinístico por (fase, rebirths) e os saves carregam
  byte-idênticos; o módulo é puro (`Logic/ZoneMechanics.luau`, números em
  `Game.Zone`) e entra no `GameRules` como 8º argumento opcional (como
  `Mutations`), então sem ele o ritmo é exatamente o de antes; missões
  concluídas derivam de `issued` (sem campo novo no save); a coleta passiva
  (pets e Coletor Automático) não usa a mecânica; no toque o efeito é 60%
  (`state.touch` existe no `State`, mas o servidor ainda não recebe o sinal do
  cliente — até lá vale o valor de PC). A treino continua Quadrada/Bolinhas sem
  mecânica. `PoolShapes` e `PoolRules` não precisaram mudar. Medição (sims
  re-rodadas com a mecânica ligada): a simulação coleta varrendo a piscina
  (não se posiciona na zona), então mede o pior caso — rebirth 6 em 117,8 min
  (eram 112,1) e 661 gemas em 180 min (eram 747) no `sim_progress`; no
  `sim_economy`, rebirth 5 em 127,3 min (eram 132,3). Ou seja: quem não se
  posiciona fica um pouco mais lento (as penalidades de tema valem na piscina
  toda e os bônus de formato só na zona); o ganho de jogar posicionado continua
  sem medir — vale playtest antes de calibrar.

- **D-061** (v0.19.1) Botões que não funcionavam: em Luau, `local x =
  UI.button(..., function() ... x ... end)` deixa o `x` valendo `nil` dentro do
  callback — o local só entra em escopo depois da declaração, então o callback
  captura um `x` que ainda não existe (confirmado com repro no Luau: fora do
  callback o botão é a tabela, dentro é `nil`). Sintoma encontrado na validação
  no Studio (9 dez 2026): clicar em ESCOLHER na escolha de piscina dava
  "attempt to index nil with 'BackgroundColor3'" no `UI.flash` e o
  `Net.FireServer("ClaimPlot")` nunca rodava, então o pedido ficava `pending`
  para sempre. O mesmo padrão quebrava qualquer botão que usa `UI.flash` em si
  mesmo. Correção em 14 botões de 8 telas (PlotChoice, Mission, Pet, Shop,
  Statue, Upgrade, SeasonPass, Trade): declarar antes (`local x`) e atribuir
  depois (`x = UI.button(...)`). Auditoria: os demais `UI.button` não se
  referenciam no próprio callback e estão certos — inclusive o `equip` do Pet,
  cujo `Activated:Connect` vem numa linha separada, depois da atribuição.

- **D-062** (v0.19.2) Coleta travando o jogo: na primeira coleta de qualquer
  jogador, o `GameService` chamava `TradeRules.grantSamples(state.samples,
  mutated, random)` — mas `grantSamples` é método da instância que
  `TradeRules.new(config)` devolve, não do módulo (o módulo só tem `DEFAULTS`
  e `new`); o `TradeService` já fazia certo (`local Trade =
  TradeRules.new(Game)`). O erro ("attempt to call a nil value", GameService:443)
  matava o `while true` do `Start`, então a coleta — e todo o resto do jogo —
  parava para sempre. Como `mutated` é sempre uma tabela (vazia quando não há
  mutação), o erro disparava na primeira coleta, mutada ou não. Correção:
  `local Trade = TradeRules.new(Game)` no topo do `GameService` e
  `Trade.grantSamples(...)` no tick; e cada `step` passou a rodar em `pcall`
  com `log:error`, para um erro isolado num tick não derrubar o loop inteiro
  nem travar os outros jogadores. Também corrigida a anotação do 4º retorno de
  `R.collect`: `{ [number]: string }?` → `{ [string]: number }?` (variante →
  quantidade, como `PoolRules.collect` devolve). Achado na validação no Studio
  (9 dez 2026): jogador na piscina de treino, do lado das bolinhas, sem sugar
  nada, com `[ERROR][Bootstrap] Server: Start falhou em GameService` no Output.

  O mesmo bug travava o som de sucção ligado (os atributos "Sucking" e
  "VacuumNear" congelavam no último valor) e o sugador ficava visível o tempo
  todo: o `VacuumController` mostrava o modelo sempre que o personagem estava a
  menos de 160 studs da câmera, sem checar a piscina. Agora o servidor põe um
  atributo "InPool" (dentro da grade da própria piscina, com 8 studs de margem)
  e o controlador esconde o sugador fora dele — vale para o próprio jogador e
  para os outros. O som já era ligado só por "Sucking"/"VacuumNear", que o
  servidor zera fora da piscina; com o tick vivo, ele desliga em ~0,5 s ao sair.

- **D-063** (v0.19.3) Configuração de tipos de vez: o `check.ps1` falhava na
  análise de tipos mesmo sem erro no código — duas causas. (1) O
  `globalTypes.d.luau` da máquina (`C:\Tools\luau-lsp\...`) estava
  desatualizado/incompleto: faltavam tipos do Roblox (`Player`, `Instance`,
  `RBXScriptConnection`) e globais (`task`, `warn`). O luau-lsp não embute os
  tipos do Roblox; sem `--definitions` ele reclama até de `game`. Correção: o
  arquivo atual do upstream (luau-lsp 1.70.1) agora vive no repo em
  `tools/globalTypes.d.luau` (cópia exata, sem cabeçalho — a primeira linha
  `--#METADATA#` tem que continuar sendo a primeira) e o `check.ps1` aponta
  para ele (`$PSScriptRoot\tools\globalTypes.d.luau`). Ao atualizar o
  luau-lsp, atualizar o arquivo junto. (2) Por baixo havia 96 diagnósticos
  reais no modo estrito (o `check.ps1` reprova qualquer saída que não comece
  com `[INFO]`/`[WARN]`, incluindo `DeprecatedApi` e `LocalUnused`). Correções:
  requires cíclicos DataService↔GameService↔SeasonPassService com `:: any`
  (o ciclo já era reconhecido nos comentários; `export type` não resolve — o
  `export` da mensagem é do beta de modularidade do Luau, que não deve ser
  adotado); anotações de inferência de tabela em `Game`, `SeasonPass`,
  `ZoneMechanics` e `PoolRules` (o verificador infere a tabela pela primeira
  entrada); `TradeService` guarda `number?` antes de indexar a sessão;
  `TradeRules` estreita o `kind` da oferta; `GameService` usa
  `IsFriendsWithAsync` e o `pcall` do tick devolve `nil`; no cliente,
  `TOAST_ICONS` virou estrutura `{ kind, color }`, `UIScale` /
  `UITextSizeConstraint` / `Frame` criados em local novo e usados por cast
  (atribuir dentro de `if not x` não estreita o `x` depois do bloco), e o
  `string.gsub` dentro de `string.format` vai entre parênteses — o `gsub`
  devolve 2 valores e o segundo virava 3º argumento do `format`. Dois bugs
  reais achados pelo verificador: `floating` em `EffectsController` era
  declarado depois dos `burst*` que o chamam, então em jogo a chamada
  resolvia para o global `nil` e quebrava qualquer comemoração (movido para
  antes do primeiro uso); o Tesouro em `StatueModels` passava
  `Enum.Material.WoodPlanks` como 6º argumento de `blob` (que esperava
  `CFrame?`), e em jogo o `CFrame * Enum` quebraria ao montar a estátua (o
  `blob` ganhou o parâmetro `material` e repassa para `Shapes.oval`).
  Verificação no Linux com luau-lsp 1.70.1 e rojo 7.7.1: 215 testes, 0 falhas;
  análise 0 diagnósticos; `rojo build` gera o `.rbxl`.
- **D-064** (v0.20.0) 5 formatos orgânicos de piscina, a pedido do Hugo com 5 fotos
  de referência: **Coração** (dois círculos em cima + triângulo invertido embaixo),
  **Pino** (círculo pequeno da cabeça em cima + pescoço + elipse larga do corpo
  embaixo, como o pino de boliche), **Gato** (elipse do corpo + dois triângulos das
  orelhas em cima), **Serpentina** (faixa em S, |v − 0,42·sin(u·π)| ≤ 0,30) e
  **Orgânica** (3 elipses sobrepostas + o círculo do spa acoplado embaixo). As
  máscaras usam coordenadas normalizadas (u = x/(size/2), v = z/(size/2)), para a
  silhueta não depender do tier da grade (28/32/36). Contagens ativas na grade 28:
  Orgânica 322, Serpentina 232, Pino 354, Gato 366, Coração 426 (30%–54% da grade,
  na faixa dos formatos antigos).

  Restrição que moldou o desenho: a célula do meio da borda esquerda tem que ser
  ativa em todos os formatos (é onde o PlotService ancora as escadas). Um corpo
  compacto e centrado nunca alcançaria a borda — por isso o corpo do Pino, do Gato
  e do Coração encosta na grade dos dois lados no meio, e o triângulo do Coração
  nasce largo no meio e afunila até a ponta. O Coração quase perdeu o bico entre
  os lóbulos: com os centros em ±0,46 e raio 0,45 o vão era mais estreito que uma
  célula e a grade fundia os dois lóbulos; com centros em ±0,5 e raio 0,42 o bico
  aparece. Escadas: Orgânica só na esquerda; Serpentina, Pino, Gato e Coração na
  esquerda e na direita; nenhuma em cima ou embaixo (ver comentário no PlotService).

  Ciclo do hash: 2654435761 ≡ 10 (mod 11) ≡ -1, então o índice é ((-seed) mod 11)
  + 1 e o sorteio repete a cada 11 fases; cada rebirth desloca 1 casa (1000 ≡ 10
  ≡ -1 mod 11). Fases 3–13: Pino, Serpentina, Orgânica, L, Losango, Cruz,
  Retangular, Redonda, Quadrada, Coração, Gato; fase 14 volta a Pino. Fases 1–2
  continuam sempre Quadrada.

  Mecânica de zona (padrão D-060, uma por formato, posicional, nunca muda a
  contagem): Coração +20% coleta nos lóbulos; Pino +30% coleta na cabeça; Gato
  +30% valor nas orelhas; Serpentina +20% coleta na crista central da faixa
  (|v − 0,42·sin(u·π)| ≤ 0,12); Orgânica +30% valor no círculo do spa. A geometria
  da zona é a mesma da máscara (duplicada em ZoneMechanics.inZone, com comentário
  apontando para PoolShapes.mask). Portões na mesma escada dos antigos: Pino como
  a Cruz (rebirth 1 / 8 missões), Serpentina como o Losango (rebirth 1 / 12),
  Orgânica e Coração como o L (rebirth 2 / 18), Gato como os Planetas (rebirth 2 /
  24). A tabela de zonas vive em dois lugares — ZoneMechanics.DEFAULTS e
  Game.Zone (a integração da v0.19.0 moveu os DEFAULTS para a config, e
  ZoneMechanics.new(Config) usa a config) — os 5 formatos foram incluídos nos dois.

  Índice de coleção: formatos 6 → 11, total 52 → 57 entradas; `formatFirstPhase`
  varre as fases 3–13 e `formatSource` fala em ciclo de 11 com 1 casa por rebirth.
  Testes: 223 puros, 0 falhas (8 novos: silhueta por marcos, contagem sã nos 3
  tiers, espelhamento, sequência do hash 3–13, portões e as 5 zonas dentro/fora).
  Detalhe de Luau: chaves de tabela com acento (`Orgânica`, `Coração`) não são
  identificadores válidos — no mapa de `formatFirstPhase` elas vão entre colchetes
  (`["Orgânica"] = 5`).

  Cubos verdes: as células INATIVAS da máscara eram colunas sólidas de grama
  (`PitCover`, verde 100/180/75) — no L da fase 5, a região inativa aparecia
  como cubos e quadrados verdes dentro da piscina. Agora são do azulejo azul das
  paredes do poço (70/170/225, Marble): a célula inativa lê como prateleira rasa
  da própria piscina. Sem isso os formatos orgânicos seriam piores que o L — a
  Serpentina tem ~70% de células inativas. Geometria idêntica, só cor e material.

  (Substituída pela D-067 na v0.21.2: o Hugo testou e disse que só trocar a cor
  não bastava — o contorno da piscina tem que ser o formato. A coluna de azulejo
  ganhou uma tampa de grama de 1 stud no topo; ver D-067.)

  (Renumerada de D-063 para D-064 no rebase sobre a v0.19.3, que já usava D-063
  para a configuração de tipos.)

- **D-065** (v0.21.0) Enfeites ao redor da piscina + Charme, os 5 melhores do
  documento de pesquisa ("Enfeites ao redor da piscina"), com uma adaptação
  obrigatória do Hugo: **as piscinas são de bolinhas, não de água**. Nada de água
  em lugar nenhum nos itens novos: nenhuma Part azul de água, nenhum spillover,
  nenhuma cascata. A mini-piscina natural virou **mini-piscina de bolinhas com
  pedras** (poço decorativo redondo com borda de pedras cinzas, cheio de bolinhas
  da cor do tema, estáticas) e o spa virou **spa de bolinhas** (poço redondo
  elevado grudado na borda de trás, com uma calha curta de bolinhas descendo
  para a piscina — estática, sem animação por enquanto). As bolinhas decorativas
  são Parts do cenário, não itens da grade: não entram na economia, não são
  coletáveis e não contam no HUD. A entrada de praia, a borda infinita e a gruta
  ficaram fora, como o documento recomenda (mexem na grade e no buraco).

  Os 5 itens: **Tocha tiki** (4 tochas com chama e luz nas quinas do deck, 300
  moedas), **Espreguiçadeira** (2 ao lado do deck, 500), **Fogueira** (anel de
  pedras com fogo, luz e 3 bancos, 800), **Deck ampliado** (deck mais largo, canto
  de descanso com 2 bancos e entrada maior, 1500), **Mini-piscina de bolinhas**
  (2500) e **Spa de bolinhas** (3000). Preços padrão em `Game.Decorations`,
  ajustáveis. A cor de madeira do deck é uma só (por tema não ficou trivial sem
  virar outra coisa). Posições fixas em `Layout.decorSpots`, fora da grade, fora
  do caminho até a venda e fora dos pedestais do jardim — verificado por teste
  puro nos 8 lotes. O deck mora num modelo "Decor" próprio por lote (não no
  buildPlot), refeito a cada compra e a cada troca de fase, porque o tema muda e
  as bolinhas decorativas mudam junto. O spa encosta na borda de trás (a frente
  dele é a borda da piscina) e não é o spa da zona da Orgânica, que fica dentro
  da piscina. A espreguiçadeira do guarda-sol já existia; a comprável reaproveita
  o mesmo desenho.

  **Charme**: cada enfeite comprado soma +2% no valor de venda das bolinhas,
  teto de +10% (6 enfeites dariam 12%). Comprado com moedas que qualquer um
  ganha jogando, então vale para o ranking de tempo como o bônus de pet e de
  estátua. O nível aparece na aba Decoração ("Charme: +X% nas vendas · N/6
  enfeites") e no título do HUD ("Charme +X%"). A posse salva no DataStore
  junto com o resto (`state.decorations`, restaurado só com ids do catálogo) e
  sobrevive ao rebirth como os visuais. Testes: 236 puros, 0 falhas (13 novos:
  catálogo, Charme e teto, compra e erros, venda com Charme, save/rebirth,
  piscina intacta e as posições nos 8 lotes).

  (Renumerada de D-064 para D-065 no rebase sobre a v0.20.0, que já usava D-064
  para os formatos orgânicos.)

- **D-066** (v0.21.1) Mapa sumido: a v0.21.0 travava o boot do servidor. Causa
  raiz, confirmada pelo Output do Studio: `Infinite yield possible on
  'ReplicatedStorage.RemoteEvents:WaitForChild("BuyDecoration")'`, com stack
  `Net.Get` (Net:56) <- `Net.OnServerEvent` (Net:62) <- `GameService.Init`
  (o `action("BuyDecoration", ...)`). A v0.21.0 criou a ação de comprar enfeite
  no `GameService` e o cliente a dispara na aba Decoração da loja, mas ninguém
  adicionou `"BuyDecoration"` à lista `ClientToServer` em
  `src/shared/Net/Remotes.luau`. Como o `Net.Init()` só cria RemoteEvents para
  os nomes listados, o `WaitForChild` esperava para sempre dentro do
  `GameService.Init` — que roda de forma síncrona no loop de `Init` do
  Bootstrap — e como GameService vem antes de PlotService em ordem alfabética,
  o `PlotService.Init` nunca rodava: chão, praça e lotes nunca eram construídos
  e o jogo abria só com o céu e o HUD carregado.

  Fix em duas partes. Primeiro, `"BuyDecoration"` entra na lista
  `ClientToServer` (auditoria por grep em todo `src/`: era o único nome usado
  e não declarado — todos os outros `action(`, `OnServerEvent(`, `FireServer(`,
  `FireClient(`, `FireAll(` e as constantes `REMOTE_*` já estavam na lista).
  Segundo, o `Net.Get` foi endurecido: no servidor, depois do `Net.Init()`
  todos os remotes declarados existem, então em vez de `WaitForChild` ele usa
  `FindFirstChild` e dá `error("RemoteEvent não declarado: <nome>")` — um
  esquecimento igual no futuro vira um erro visível no Output (e o Bootstrap
  registra e segue para os outros serviços) em vez de travar o boot em
  silêncio e sumir com o mapa. No cliente, `WaitForChild` continua, porque a
  pasta chega por replicação e pode ainda não existir.

  **Regra nova: toda ação nova precisa entrar em `Remotes.luau`.** Para a regra
  não depender de memória, a suíte `tests/suites/Remotes.luau` carrega a lista
  declarada e afirma que todo nome usado no código está nela (listas literais
  dos nomes usados, auditadas por grep — o harness puro não lê arquivos-fonte)
  e que as listas não têm nome sem uso. O teste falha no código da v0.21.0
  (falta o `BuyDecoration`) e passa com o fix. Testes: 239 puros, 0 falhas
  (3 novos).

- **D-067** (v0.21.2) O contorno da piscina é o formato: células inativas com
  tampa de grama. Substitui a D-064 (PitCover azul).

  O Hugo testou a v0.21.1 no Studio (Fase 3, Pino) e disse que o PitCover azul
  só tinha trocado a cor dos blocos: "quero que o formato seja o contorno". A
  D-064 resolveu os cubos verdes virando as células inativas em azulejo até o
  topo, mas visto de cima a piscina continuava um retângulo azul — o formato só
  aparecia no desenho das bolinhas, não no contorno do poço.

  Fix no `buildPit` (PlotService): cada trecho (run) de células inativas por
  linha continua fundido num só volume, mas em duas partes — (a) a coluna de
  azulejo (70/170/225, Marble) do fundo do poço até y=-1 (altura depth-1) e
  (b) uma tampa de grama de 1 stud no topo, y em [-1, 0], cor (100,180,75) e
  `Enum.Material.Grass`, a mesma grama do gramado e do PitApron. As duas usam
  o helper `part()` (Anchored, sólidas), mesmo footprint do run. Profundidades
  são 30/55/80 por fase, então depth-1 nunca degenera.

  Efeito: visto de cima, as células inativas leem como gramado e a área azul
  da piscina é exatamente a máscara do formato; visto de dentro do poço, a
  parede do contorno continua azulejo com uma borda de grama no topo, como a
  borda de um gramado. A borda de mármore (Rim) e o deck continuam retangulares,
  como decidido na v0.20.0 — o formato aparece no contorno do poço/bolinhas,
  não no deck.

  Verificação: a construção usa `Instance.new` e nenhum teste puro toca no
  PitCover, então não há teste novo — a confirmação é visual no Studio (o Hugo
  confirma com print: área azul igual ao formato, inativas como gramado).
  Testes: 239 puros, 0 falhas.

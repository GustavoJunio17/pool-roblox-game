# Testes

`check.ps1` roda os testes de lógica pura, a análise de tipos e gera o `.rbxl`.

## Checklist no Studio (1º teste: 2026-12-06, 1 jogador)
- [x] Nasce ao lado da própria piscina; Output sem erros
- [x] Bolinhas somem ao redor ao andar; mochila sobe
- [x] Área verde vende; upgrades compram e fazem efeito
- [x] Tutorial avança nos 4 passos e a seta aponta o destino
- [x] Mochila visível nas costas; itens com formato do tema
- [ ] Sons audíveis e em volume agradável
- [x] "Voltar à minha piscina" aparece longe do terreno e funciona
- [x] Limpar a piscina troca o tema (para testar rápido, reduza `Pool.BaseItems`)
- [ ] 2 jogadores: terrenos diferentes, placar e placas corretos
- [ ] Interface cabe no emulador de celular; FPS aceitável
- [ ] Com API Services: sair e entrar mantém o progresso

Também verificado: rebirth (em cópia de teste com piscina pequena) e placar (tecla Tab).

## Fase 5
- [x] Cronômetro, contagem do próximo evento, corrida com placar e prêmio, anúncio de recorde
- [ ] Placares no corredor central legíveis
- [ ] Hora do Ouro e Super Coletor
- [ ] Corrida com 2+ jogadores
- [ ] Ranking global (só com o jogo publicado)

## Fase 6 (visual dos raros aprovado pelo dono; o resto falta validar)
- [ ] Raros aparecem brilhando e somem ao passar perto; gemas sobem
- [ ] Botão Pets abre a tela; abrir ovo cobra gemas e mostra o pet
- [ ] Pet segue o jogador; Patinho coleta com o jogador fora da piscina
- [ ] Tela de pets cabe no celular

## v0.5.0: bolinhas reais e poço fundo
- [x] Começa com 10.000, contagem desce, upgrades aumentam o quanto pega, venda funciona; Output sem erros de script
- [x] Jogador consegue sair pelas escadas com o poço fundo (confirmado pelo dono)
- [ ] Iluminação e raros no fundo do poço
- [ ] FPS com o poço pela metade

## Fase 7 (só testes de lógica; o dono pediu para não testar na tela)
- [ ] Botão Loja abre; sem ID os passes mostram "Em breve"
- [ ] Com os IDs: preço aparece e a compra libera o efeito na hora (se aparecer "saia e entre de novo", avisar)
- [ ] Sair e entrar mantém o passe
- [ ] Loja cabe no celular

## v0.7.0: sugador e modelos novos (sem teste na tela)
- [ ] Bocal fica na mão, apontado para a frente; mangueira liga na mochila
- [ ] Redemoinho e itens sugados aparecem só enquanto coleta
- [ ] Tanque da mochila enche e a luz fica vermelha quando cheia
- [ ] Itens de cada tema, raros e pets com formato certo (nada virado ou solto)
- [ ] FPS com a piscina cheia

## v0.8.0: mapa, poço fundo e escorrimento (sem teste na tela)
- [ ] Itens rolam para dentro da cratera sem sumir nem flutuar; cada tema se comporta diferente
- [ ] Andar no meio não treme nem arremessa o personagem
- [ ] Botão Subir aparece no fundo e deixa na entrada
- [ ] Fundo do poço iluminado
- [ ] Mapa sem peças atravessadas no caminho, na venda ou no nascimento; céu sem clarão
- [ ] FPS no parque inteiro

## v0.8.1
- [ ] Paredes do poço totalmente azuis até a borda (grama atravessava: relatado pelo dono)
- [ ] Céu, balões e sombras agradam; fundo do poço continua visível
- [ ] FPS com as sombras novas

## v0.8.2
- [x] Não se vê o fundo pelas frestas (relatado pelo dono: só 2 camadas eram desenhadas); aprovado pelo dono
- [x] FPS com 6 camadas (PC do dono)

## v0.9.0 (sem teste na tela)
- [ ] Loading aparece, anima e some quando o jogo está pronto
- [ ] Interface sem sobreposição no PC e no emulador de celular
- [ ] Música toca; volumes e desligar funcionam
- [ ] Placares no Hall da Fama virados para a rua e legíveis
- [ ] Subir a escada do toboágua, escorregar até a bacia e pular no meio


## v0.10.0 (só testes de lógica; conferir na tela)
- [ ] Menu à esquerda em duas colunas abre as 6 janelas; nada sobreposto
- [ ] Pets: abrir ovo mostra o pet; equipar, tirar, equipar melhores e fundir
- [ ] Pets seguem o jogador e mergulham na piscina; dourado e arco-íris aparecem
- [ ] Loja: impulso mostra o tempo no canto; skin muda o sugador; rastro aparece
- [ ] Base: construir pela janela e pelo botão no chão; cor do piso; pisar no cofre
- [ ] Missões: prêmio diário e coletar missão
- [ ] Placares na ponta oeste virados para a rua; chafariz no meio
- [ ] Com salvamento real: pets, base e ganho offline voltam ao entrar


## v0.10.1
A sessão da v0.10.0 no Studio não registrou erro de script (logs do Studio).
- [ ] Celular (aba Test > Device): menu em 3 colunas, janelas inteiras na tela, nada sobre o controle
- [ ] 2 jogadores: botão de construir só aparece na própria base


## v0.11.0 (colisões e visual conferidos só no código)
- [ ] Andar contra arbustos, bancos, vasos, boia, construções e telhados: não atravessa
- [ ] Não dá para pular a cerca
- [ ] Construir em pé no lote joga a pessoa para fora, sem prender
- [ ] Visual das 6 construções nos 3 níveis (dinheiro infinito ajuda)
- [ ] Publicado: canto mostra "Salvando"; sair, entrar e conferir pets, base, moedas e skin

## v0.12.0 (conferido pela prévia em imagem; falta ver no Studio)
- Pets e ovos: nas janelas e seguindo o jogador; dourado e arco-íris.
- Base: andar pelos caminhos sem prender em canteiro, cerca, barris ou enfeites; botão de construir em cada lote.
- Base: nome no letreiro do portal (dos dois lados) legível e não espelhado.
- Base: barra de progresso na janela e enfeites aparecendo ao subir níveis (3, 6, 10, 14, 18).
- Trocar a cor do piso.
- Desempenho no celular com várias bases completas.

## v0.13.0 (depois de publicar e colar os IDs)
- Loja, abas Passes e Robux: preços aparecem e a janela de compra do Roblox abre.
- No Studio a compra é de mentira: conferir que cada item é entregue uma vez.
- No jogo publicado: comprar um produto barato, sair e entrar, e ver que continua lá.
- Passe VIP libera o sugador e o rastro Diamante.

## v0.14.0
- 1ª piscina é rasa (1.000 bolinhas) e as seguintes afundam; contagem na tela bate com 1k, 5k, 10k...
- Fase 5 em diante: bolinhas somem mais devagar que o número desce (cada uma vale várias).
- Medalhas da 1ª piscina: ouro até 2 min, prata 3, bronze 5.

## v0.15.0 (testes puros: 100, 0 falhas; o resto só dá para validar no Studio)
Os checklists de Base das versões antigas (v0.10.0 a v0.12.0) não valem mais: a Base foi removida.
- [ ] Jardim das Estátuas: pedestais e portal no lugar certo, sem prender o jogador; nome no letreiro legível
- [ ] Janela de estátuas: inventário, pedestais e fundir; drop ao limpar mostra o cartão e o brilho da raridade
- [ ] Estátua no pedestal muda o buff na tela (coleta, venda, mochila); tirar do pedestal tira o buff
- [ ] Formatos: andar, descer e subir (escada do meio da borda e botão Subir) em Quadrada, Redonda, Retangular, Cruz, Losango e L; nenhuma parede atravessa célula ativa
- [ ] Fase 1 (Quadrada cheia): o centro é ativo, sem ilha de grama; o jogador coleta do meio da piscina
- [ ] Contagem real: mochila e venda batem com os itens coletados; nas fases grandes a bolinha some mais devagar que o número desce, sem erro na conta
- [ ] Sugador: bocal pulsa, redemoinho e fluxo na mangueira acompanham a coleta; som de sucção sobe e desce com a taxa e some ao parar
- [ ] Bursts e sons de limpar, estátua, fusão e medalha; nada disso estoura o volume
- [ ] Celular: efeitos reduzidos, FPS aceitável com 8 jogadores sugando juntos
- [ ] 8 jogadores: cada um no seu terreno; sair e entrar rápido não expulsa nem rouba terreno
- [ ] Loja com as 4 abas; com os IDs: passe Colecionador dá o 7º pedestal e o produto entrega a Estátua Lendária do Coletor uma vez só
- [ ] Publicado: sair e entrar mantém estátuas, pedestais e formato da fase

## v0.15.1 (testes puros: 100, 0 falhas; o resto só dá para validar no Studio)
- [ ] Fase 1 quadrada cheia, sem ilha de grama: o jogador nasce, anda até o meio e coleta; print da fase 1
- [ ] Profundidade da fase 1 ~15 studs: dá para ver o fundo e sair pelas escadas sem travar
- [ ] Bolinhas sem sobrepor a borda: nas 6 formas, nenhuma bolinha atravessa a parede nem flutua fora do poço
- [ ] FPS com grade 36 (fases 7+): piscina cheia, 8 jogadores sugando juntos se possível
- [ ] Escadas: subir e descer em cada formato; botão Subir aparece no fundo e deixa na entrada
- [ ] Venda: mochila (150 no início) enche, vende na área verde e o valor bate com o coletado
- [ ] Jardim das estátuas com terreno maior: pedestais e portal no lugar certo, sem prender o jogador
- [ ] Palmeira do vizinho x guarda-sol próprio: tronco a ~5 studs do mastro — conferir se roça ou atravessa
- [ ] Boia x palmeira vizinha: folga de ~0,4 studs em z — conferir se encosta
- [ ] Save antigo com Anel (se houver): entra sem erro e a piscina vira Quadrada

## v0.15.2 (testes puros: 102, 0 falhas; o resto só dá para validar no Studio)
- [ ] Confirmar que o ID 9120361375 toca no Studio: andar até perto da piscina e ouvir o aspirador; se não tocar, anotar o ID substituto que o Gustavo escolher e trocar em Config/Audio.luau
- [ ] Som liga ao se aproximar da piscina SEM sugar ainda (volume baixo, marcha lenta) e sobe ao começar a sugar
- [ ] Som para ao sair da piscina (fade, sem corte seco) e volta ao se aproximar de novo
- [ ] Som mudo com sfx 0 (janela de Som) e volta ao religar
- [ ] Se o aspirador não carregar, o pop antigo assume em loop (não ficar sem som nem tocar dois sons juntos)

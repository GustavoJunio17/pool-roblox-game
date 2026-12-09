# Pool Cleaning Tycoon

Tycoon competitivo para Roblox: cada jogador tem um poço que começa com 8.000 bolinhas e cresce a cada fase (20 mil, 30 mil, 50 mil, 120 mil... 2 milhões). Colete, encha a
mochila, venda, melhore, limpe a piscina para passar de fase e faça rebirth. Até 8 piscinas por servidor.

**Status**: v0.17.2 (ainda não publicada; passes e produtos com Robux ainda sem ID — criar no Dashboard e colar os IDs, veja `docs/PUBLICAR.md`). Balanceamento corrigido: fases a partir da 10 seguem o ciclo 1-2-5 do texto (5M, 10M, 20M, 50M...) e a medalha de Ouro (3 min) agora é alcançável na primeira corrida da fase 1, mas apertada. Pets com animações específicas por espécie. Testado no Roblox Studio com 1 jogador (2026-12-06) e com 117 testes puros de lógica (0 falhas). Ainda sem teste com 2+ jogadores, no celular, com salvamento real ou com compra real.

> O nome público da experiência na loja do Roblox só muda no Creator Dashboard (Basic Info > Name) — renomear o código não muda o nome da loja. Depois de publicar a v0.16.0, troque o nome lá para **Pool Cleaning Tycoon** (detalhes em `docs/PUBLICAR.md`).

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
1. No Creator Dashboard, abra o jogo > Monetization > Passes e crie os seis: Mochilona, Venda em dobro,
   Pet extra, Turbo para sempre, VIP e Colecionador. Coloque cada um à venda com o preço que quiser
   (sugestões em `docs/PUBLICAR.md`).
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

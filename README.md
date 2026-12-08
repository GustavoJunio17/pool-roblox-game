# Pool

Tycoon competitivo para Roblox: cada jogador tem um poço que começa com 1.000 bolinhas e cresce a cada fase (5 mil, 10 mil, 20 mil, 50 mil... 1 milhão). Colete, encha a
mochila, venda, melhore, limpe a piscina para passar de fase e faça rebirth. Até 8 piscinas por servidor.

**Status**: v0.13.0 (itens com Robux e artes de publicação em `arte/`; dinheiro infinito desligado; falta publicar e colar os IDs, veja `docs/PUBLICAR.md`). Testado no Roblox Studio com 1 jogador (2026-12-06). Ainda sem teste com 2+ jogadores,
no celular ou com salvamento real.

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
1. Publique o jogo no Roblox.
2. No Creator Dashboard, abra o jogo > Monetization > Passes e crie os três: Mochilona, Venda em dobro e
   Pet extra. Coloque cada um à venda com o preço que quiser.
3. Cole o número (ID) de cada passe em `GamePassId`, no bloco `Shop` de `src/shared/Config/Game.luau`.
4. Rode `check.ps1` e publique de novo.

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

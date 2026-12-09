# UI do Pool Cleaning Tycoon — guia do retrabalho (v0.16.0+)

Retrabalho completo da interface: sem emojis, com ícones desenhados, animações em tudo
e hierarquia visual única. Só apresentação — nenhum RemoteEvent, callback ou regra de
compra/venda/missão/pet/estátua mudou.

## Regras da casa

- **Nenhum emoji na UI.** O que era emoji virou ícone desenhado (`UI.icon`) ou glifo de
  texto (veja abaixo). Os únicos emojis que restam no código estão em dois lugares e não
  aparecem na tela:
  - `src/shared/Config/Game.luau`: os campos `Icon` de `Boosts` e das estátuas ainda
    guardam emoji como dado. A UI traduz na hora de desenhar (`UI.iconForEmoji`); o
    Game.luau não foi editado porque a versão é bumpada pelo coordenador.
  - `src/client/Controllers/AudioController.luau`: a janela "Som" (configurações) foi
    alinhada na integração (v0.16.1): título com ícone `gear`, botão do menu com `gear` e
    fileiras com emblema `music`/`sparkle` — sem emoji renderizado.
- **Sem rbxassetid inventado.** O projeto não tinha nenhum asset de imagem (só áudios).
  Nenhum ID novo foi criado. Tudo é desenhado com Frames/UICorner/rotação ou glifo.
- **Paleta e tipografia únicas** (`UI.Colors`, `UI.Title` = FredokaOne, `UI.Body` =
  GothamBold): painel claro `#FAFCFF` com contorno tinta `#232A4A`, cantos 12–22,
  botões "de bala" com gradiente e contorno. Azul piscina/água (`#23C3F5`), branco e as
  cores de destaque por tela (laranja loja, rosa missões, roxo pets, dourado estátuas,
  verde melhorias).

## O sistema de ícones (`src/client/Lib/UI.luau`)

`UI.icon(parent, kind, size, main?, accent?, position?)` desenha o ícone com formas,
em escala 0..1 dentro do quadrado — o mesmo desenho serve em 20px ou 60px. `main` é a
cor principal; `accent` é o contraste (padrão branco; na moeda, o "$" usa tinta).

Ícones desenhados: `coin` (círculo dourado + $), `gem` (losango água), `bag` (mochila),
`paw` (patinha), `statue` (coluna + cabeça), `gift` (presente), `crown` (coroa),
`lock` (cadeado), `clock` (relógio), `medal` (medalha + fita), `trophy` (troféu),
`cart` (carrinho), `home` (casa), `target` (alvo), `clover` (trevo), `swirl`
(redemoinho), `chest` (baú), `droplet` (gota).

Glifos de texto (símbolos, não emojis): `star` ★, `bolt` ⚡, `check` ✓, `x` ✕,
`arrowUp` ▲, `sparkle` ✦, `dot` ●, `diamond` ◆, `heart` ♥, `music` ♪, `gear` ⚙.
Em texto corrido de botão, gema é sempre ◆ e moeda é sempre $ (ex.: botão de impulso
mostra o ícone de gema desenhado + o número; texto de missão mostra "Pegar 10" com o
ícone de gema ao lado).

Ajudantes:

- `UI.iconForEmoji(emoji)` — traduz emoji do Config para o ícone desenhado.
- `UI.badge(parent, size, position, color, kind)` — emblema redondo com ícone
  (pills do HUD, fileiras da loja, cartões de melhoria).
- `UI.attachIcon(button, kind, size?, main?, accent?)` — ícone à esquerda dentro de
  um botão, sem mexer no texto centralizado. Retorna o Frame (para mostrar/esconder,
  como o cadeado/✦ do Rebirth).
- `UI.setAfford(button, can, activeColor)` — verde/cor ativa quando dá para usar,
  cinza quando não. É o padrão de "desabilitado" em todas as telas.
- `UI.flash(button)` — clarão branco rápido ao comprar/resgatar/equipar.
- `UI.popIn(target)` — entrada com "pop" (escala Back), mesmo gesto dos modais.
- `UI.modal(..., iconKind?)` — 6º parâmetro opcional desenha o ícone da janela no
  cabeçalho. `UI.menuButton(order, iconKind, ...)` agora recebe o nome do ícone; um
  caractere solto (ex.: "⚙") ainda funciona como glifo, para compatibilidade.
- `UI.bar(..., iconKind?)` — emblema de ícone na ponta esquerda da barra.

Como trocar um ícone: passe o `kind` no chamador. Para criar um ícone novo, acrescente
o desenho em `draw()` em UI.luau e a cor em `ICON_COLORS` — nenhum chamador muda.
Quando houver arte final em imagem, o lugar de trocar é só o `draw()` (um
`ImageLabel` com o asset verificado no lugar das formas).

## O que mudou, tela por tela

- **HUD** (`HudController`): pills de moedas/gemas com emblema desenhado; pulso no pill
  quando o valor sobe; chips de impulso redesenhados (ícone + `mm:ss`, sem emoji);
  barras de piscina/mochila com emblema (gota/mochila) na ponta; botão "Voltar à minha
  piscina" com ícone de casa desenhado; status de save com bolinha (verde pulsando
  quando salva, âmbar quando não) em vez de 💾/⚠; toast com ícone por tipo de aviso
  (moeda, gota, estátua, pata, gema...) e entrada deslizando de cima + pulso.
- **Loja** (`ShopController`): cabeçalho com ícone de carrinho; passes/produtos com
  emblema desenhado por item (mochila, moeda, pata, redemoinho, coroa, estátua, baú,
  presente, gota, estrela); impulsos com emblema traduzido do Config e botão com ícone
  de gema + número; visuais com coroa (VIP) ou gema desenhadas no botão; `setAfford`
  centralizado; flash ao comprar impulso.
- **Missões + diário** (`MissionController`): cabeçalho com presente; caixas do diário
  com gema desenhada; botão diário e de resgate com ícone de gema + flash; barra de
  missão com emblema ✓; a caixa do dia pulsa quando o prêmio fica pronto.
- **Pets** (`PetController`): cabeçalho com pata; bônus do pet com marcadores "•" em
  vez de emoji; botão de ovo com ícone de gema + flash; flash ao equipar/fundir. Os
  pets em si já eram modelos 3D (viewport) — nada a trocar.
- **Estátuas/Jardim** (`StatueController`): cabeçalho com estátua; botão "Ir ao jardim"
  com ícone de estátua; textos de buff com "•" (ex.: "• Coleta +8%"); flash ao
  colocar/fundir. As estátuas em si já eram modelos 3D (viewport).
- **Competição/ranking** (`CompetitionController`): painel agora tem título
  "★ Competição"; cronômetro sem ⏱ ("Tempo 1:24 · Ouro até 2:00"); pódio com cor por
  lugar (ouro/prata/bronze).
- **Tutorial** (`TutorialController`): banner com número do passo (bolinha água) e
  entrada deslizando de baixo quando o passo muda; "✓" ao concluir.
- **Notificações/toasts** (`HudController` + `EffectsController`): textos flutuantes
  sem ⭐/💎 ("PET SUBIU DE NÍVEL!", "+10 GEMAS"); toast do HUD com ícone por tipo.
- **Abas e modais** (`UI.luau`): abas com pulso ao trocar; modal com ícone no
  cabeçalho e abertura em Back (já existia); menu lateral com ícones desenhados.

## Fluxos conferidos (nada mudou de lógica)

Mesmos RemoteEvents e callbacks: `GoUp`, `GoHome`, `BuyBoost`, `UseCosmetic`,
`ClaimDaily`, `ClaimMission`, `BuyUpgrade`, `Rebirth`, `EquipPet`, `FusePet`,
`HatchEgg`, `EquipBest`, `PlaceStatue`, `TakeStatue`, `FuseStatue`, `GoGarden`,
`SkipTutorial`. Estados (moedas/gemas, passes, owned, pedestais) continuam lidos do
`State` do mesmo jeito. Nenhum fluxo estava quebrado na UI — só apresentação.

## Celular

Menu lateral com 3 colunas e botões de 68px em telas baixas (já existia, mantido);
modais com `UI.fit` (escala por altura da tela); toasts e painéis com
`UI.fit`; ícones desenhados escalam sem borrar; textos de botão continuam curtos
("Usar", "VIP", "MÁX"). Validar no Studio: HUD em celular deitado (pills + menu +
botão de pular), janelas de Pets/Estátuas (640px) em tela estreita, e se os glifos
★ ◆ ▲ ✓ ✕ ⚡ aparecem iguais no Android/iOS (são glifos de fonte, não emoji, mas
vale conferir o rendering da FredokaOne no celular).

## Pendente de arte final

- Ícones em imagem (rbxassetid) para: moeda, gema, mochila, pata, estátua, coroa,
  carrinho, presente, baú, troféu, medalha. Hoje são formas — funcionam e são
  consistentes, mas um pack de ícones daria o acabamento profissional. Quando houver
  os IDs verificados, trocar só dentro de `UI.icon`.
- Ícones dos pets Baleia/Dragão na loja: hoje gota (Baleia) e estrela (Dragão); o
  ideal seria o modelo 3D do pet na fileira, como já acontece na janela de Pets.
- Correção de integração (v0.16.1): o `HudController` tinha um erro de sintaxe
  (anotação de tupla `{ string, Color3 }` inválida no `TOAST_ICONS`) que a checagem
  estrutural não pegou — corrigido removendo a anotação; o `luau-compile` agora
  passa em todos os arquivos alterados.

## Validação

- Sintaxe (`luau-compile`, parse): todos os arquivos alterados OK.
- Testes puros (`luau tests/run.luau`, rodados pelo coordenador na integração):
  **104 testes, 0 falhas** (102 da baseline + 2 novos do `vacuumNear`).
- Falta validar no Studio: todas as telas (principalmente celular), intensidade das
  animações novas (toast, pulso dos pills, slide do tutorial) e o rendering dos
  glifos ★ ◆ ▲ ✓ ✕ ⚡ em dispositivo móvel.

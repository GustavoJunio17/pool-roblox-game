# UI do Pool Cleaning Tycoon — guia do retrabalho (v0.17.0)

Retrabalho completo da interface: sistema visual único (tipografia, padding, cantos,
sombras, estados), HUD e janelas reorganizados e texto que nunca sai do fundo. Só
apresentação — nenhum RemoteEvent, callback, preço, ID de passe/produto ou regra de
compra/venda/missão/pet/estátua mudou.

## O mecanismo anti-estouro (o centro do retrabalho)

Na v0.16.1 o texto estourava porque os painéis tinham tamanho fixo e o texto era solto
dentro deles ("Faltam 7.850 bolinhas" e "MOCHILA CHEIA! Vá vender" quase saíam do
quadrado). A v0.17.0 usa três mecanismos combinados, todos em `src/client/Lib/UI.luau`:

1. **`UI.fitText(label, minSize)` — encolher em vez de estourar.** Liga `TextScaled`
   no rótulo/botão e trava a fonte entre o `TextSize` de desenho (o máximo) e `minSize`
   com `UITextSizeConstraint`. O texto encolhe até caber na largura E na altura do
   espaço — nunca é cortado, nunca encosta na borda. Todo texto dinâmico de uma linha
   usa: nomes de upgrade/pet/estátua, preços, títulos de janela e de painel, botões
   (Rebirth, resgate, "Voltar à minha piscina"), cronômetro e pódio da competição,
   valores da carteira.
2. **`UI.measure(text, font, size)` — medir antes de dimensionar.** Usa
   `TextService:GetTextSize` para calcular a largura real do texto mais longo e
   dimensionar o painel por ele. Usado no toast do HUD (o mais longo é
   "Gemas insuficientes — pegue itens raros e faça missões", 55 caracteres): a largura
   fica entre 300 e 600px e 86% da tela.
3. **`UI.pad` + `TextWrapped` + altura para o pior caso.** Textos de várias linhas
   (descrições de passes/produtos, bônus de pet, texto de chance do jardim, detalhe do
   evento, banner do tutorial) usam `TextWrapped = true` com altura calculada para o
   texto mais longo conhecido: descrição do passe Colecionador (72 caracteres, 2 linhas),
   título de estátua "Velocidade Lendário Arco-íris" (29 caracteres, 2 linhas no cartão),
   "Coletor Lendário Dourado" (24 caracteres).

Além disso, o problema estrutural foi removido na origem: o alerta de mochila cheia
não vive mais espremido dentro da barra — é uma faixa própria abaixo dela, que só
existe quando a mochila está cheia (escondida, o layout a ignora e o painel encolhe).

## Regras da casa

- **Nenhum emoji na UI.** O que era emoji virou ícone desenhado (`UI.icon`) ou glifo de
  texto (veja abaixo). Os únicos emojis que restam no código estão em dois lugares e não
  aparecem na tela:
  - `src/shared/Config/Game.luau`: os campos `Icon` de `Boosts` e das estátuas ainda
    guardam emoji como dado. A UI traduz na hora de desenhar (`UI.iconForEmoji`); o
    Game.luau não foi editado porque a versão é bumpada pelo coordenador.
  - `src/client/Lib/UI.luau`: a tabela `EMOJI_TO_ICON` guarda os emojis como chaves de
    tradução (dado, nunca desenhado).
- **Sem rbxassetid inventado.** O projeto não tinha nenhum asset de imagem (só áudios).
  Nenhum ID novo foi criado. Tudo é desenhado com Frames/UICorner/rotação ou glifo.
- **Paleta e tipografia únicas** (`UI.Colors`, `UI.Type`, `UI.Title` = FredokaOne,
  `UI.Body` = GothamBold): painel claro `#FAFCFF` com contorno tinta `#232A4A`, cantos
  10–20, sombra suave embaixo dos painéis flutuantes, botões "de bala" com gradiente e
  contorno. Azul piscina/água (`#23C3F5`), branco e as cores de destaque por tela
  (laranja loja, rosa missões, roxo pets, dourado estátuas, verde melhorias). A escala
  tipográfica é `hero 28 / title 22 / subtitle 18 / body 16 / small 14 / caption 13 /
  micro 11` — `UI.fitText` só encolhe a partir desses máximos.

## O sistema visual (`src/client/Lib/UI.luau`)

Novos ajudantes (os existentes mantêm a assinatura — ver "Compatibilidade"):

- `UI.Type` — a escala tipográfica única (tabela acima).
- `UI.measure(text, font, size)` — largura real do texto via TextService.
- `UI.pad(target, left, top, right, bottom)` — `UIPadding` real (não é margem desenhada).
- `UI.fitText(label, minSize?)` — TextScaled + UITextSizeConstraint; o máximo é o
  `TextSize` atual do rótulo/botão — defina o tamanho antes de chamar.
- `UI.shadow(target, radius?)` — sombra irmã (mesmo tamanho/posição, 4px para baixo,
  atrás). Só dentro de um grupo com `UI.fit` e num alvo sem `UIPadding` próprio.
- `UI.panel(parent, size, position)` — `UI.card` + sombra; para painéis flutuantes
  (hoje: a carteira).
- `UI.subhead(parent, size, position, text)` — título de seção alinhado à esquerda,
  com fitText (ex.: "Sugador", "Rastros" na loja).
- `UI.setAfford(button, can, active)` — além da cor, o desabilitado agora some o texto
  (35% transparente) e não responde ao toque (`Active = false`).

Mudanças nos existentes:

- `UI.bar` — o texto ganhou padding real (não passa por baixo do emblema) e fitText
  (máx. 15, mín. 10). Legendas longas ("Faltam 2.000.000 planetas") encolhem.
- `UI.tabs` — aba ativa na cor da janela com texto branco; inativas claras
  (`#DFE7F8`) com texto suave; altura 36; pulso ao trocar (mantido).
- `UI.modal` — fundo escuro atrás da janela (foco) e fechar com um toque fora; botão X
  agora fica DENTRO do cabeçalho (antes saía 14px para fora do painel); título com
  fitText (máx. 26, mín. 16); corpo com padding 14 em volta.
- `UI.menuButton` + dock — o menu virou um cartão branco em coluna única: botões de
  64px com ícone em cima e legenda DENTRO do botão (fitText, máx. 12, mín. 9), em vez
  da grade 2×3 com a legenda vazando para fora. Em tela baixa continua 3 colunas, com
  escala 0.75 para o dedo.
- `UI.button` — igual (hover 1.05, pressionado 0.93, gradiente, contorno).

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
  cinza + texto sumido + sem toque quando não. É o padrão de "desabilitado" em todas
  as telas.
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

## Compatibilidade (para o menu de escolha de lote)

As funções abaixo mantêm a assinatura exata da v0.16.1 — nada foi removido nem
renomeado, e o primeiro valor de retorno continua o mesmo:

`UI.icon`, `UI.badge`, `UI.attachIcon`, `UI.setAfford`, `UI.flash`, `UI.popIn`,
`UI.modal`, `UI.menuButton`, `UI.bar`, `UI.pulse`.

Detalhe: `UI.setAfford` agora também mexe em `TextTransparency` e `Active` (ver acima);
quem chama `setAfford` e depois muda `BackgroundColor3` direto continua funcionando, e
quem nunca chama `setAfford` (ovos, colocar/tirar estátua) não é afetado.

## O que mudou, tela por tela

- **HUD** (`HudController`): carteira virou um cartão único com duas fileiras (emblema
  + valor grande + rótulo MOEDAS/GEMAS, com divisória); o valor encolhe com fitText
  ("10.000.000" de gemas cabe). Painel da fase refeito: cresce com o conteúdo
  (`AutomaticSize` + `UIListLayout` + padding 12), título com emblema de gota e fitText,
  barras de 30px com texto com padding e fitText, e a faixa laranja "MOCHILA CHEIA! Vá
  vender" fora da barra, só quando cheia (com pulso ao encher); a barra passa a mostrar
  só "150 / 150". Toast com largura medida pelo texto (300–600px) e fitText; botões
  "▲ Subir" e "Voltar à minha piscina" em pílula com fitText; status de save com fitText.
- **Menu lateral** (`UI.luau`): dock em cartão branco, coluna única, botões 64px com
  legenda dentro; em celular deitado, 3 colunas com escala 0.75.
- **Melhorias** (`UpgradeController`): fileiras com contorno suave, emblema 56px, nome
  e efeito com fitText, botão de preço 120×48 com fitText ("$ 1.5M", "MÁX"); Rebirth
  com fitText (os três textos cabem: "REBIRTH (+50% moedas para sempre)", "Zera moedas
  e melhorias. Toque de novo!", "Rebirth libera na fase 5").
- **Loja** (`ShopController`): abas no novo visual; cartões de impulso 262×148 com
  nome/descrição (2 linhas) e botão com fitText; visuais com título do item com fitText
  e seção com `UI.subhead`; fileiras de passes/produtos com 80px, descrição em 2 linhas
  (a do Colecionador tem 72 caracteres) e botão 120×48 com fitText ("Em breve",
  "299 R$"); notas de rodapé com fitText.
- **Missões + diário** (`MissionController`): título do diário com fitText, botão
  "PEGAR PRÊMIO DE HOJE" com fitText, fileiras de missão com nome/barra com fitText e
  botão de resgate alargado para 132px (o ícone de gema não encosta mais no "Pegar").
- **Pets** (`PetController`): cartões da coleção 104×132 com título em 2 linhas
  ("Caranguejo Arco-íris" cabe) e "Nv 3 · x2" abaixo; painel lateral com nome/raridade
  com fitText e bônus em várias linhas com `TextWrapped`; botões Equipar/Fundir com
  fitText; ovos com título, nomes e chances com fitText; quadro de comemoração com
  nome/raridade com fitText.
- **Estátuas/Jardim** (`StatueController`): mesmo padrão dos pets (títulos como
  "Velocidade Lendário Arco-íris" em 2 linhas); botão "Ir ao jardim" alargado para
  176px; texto de chance com altura para 3 linhas (o texto completo, com raridades,
  cabe); fileiras de pedestal e de fusão com fitText.
- **Competição/ranking** (`CompetitionController`): painel mais largo (240px), todas as
  linhas com fitText, detalhe do evento em 2 linhas, texto sem medalha encurtado para
  "Tempo — sem medalha aqui"; o anúncio saiu do topo (onde batia no toast) para o
  centro de baixo, acima dos botões Subir/Voltar, e some em telas baixas junto com o
  painel.
- **Tutorial** (`TutorialController`): o texto do passo quebra em 2 linhas em tela
  estreita (`TextWrapped`), em vez de só encolher.
- **Som** (`AudioController`): janela maior (420×268) com nota de rodapé ("Os volumes
  são salvos no seu perfil."); fileiras de 72px com emblema 44, nome com fitText,
  botão Ligado/Desligado 104×28 com fitText e 10 segmentos de 33px com vão de 4px
  (antes os segmentos se sobrepunham ao nome).
- **Modais em geral** (`UI.luau`): fundo escuro atrás + fechar com toque fora; X
  dentro do cabeçalho; título com fitText.
- **Notificações/toasts** (`HudController` + `EffectsController`): o toast do HUD mede
  o texto; os textos flutuantes do `EffectsController` já usavam `TextScaled` e não
  precisaram de mudança.
- **Sem mudança**: `EffectsController` (só toasts, já estavam certos), `RareController`
  e `SlideController` (não têm texto de UI).

## Fluxos conferidos (nada mudou de lógica)

Mesmos RemoteEvents e callbacks: `GoUp`, `GoHome`, `BuyBoost`, `UseCosmetic`,
`ClaimDaily`, `ClaimMission`, `BuyUpgrade`, `Rebirth`, `EquipPet`, `FusePet`,
`HatchEgg`, `EquipBest`, `PlaceStatue`, `TakeStatue`, `FuseStatue`, `GoGarden`,
`SkipTutorial`. Estados (moedas/gemas, passes, owned, pedestais) continuam lidos do
`State` do mesmo jeito. Nenhum fluxo estava quebrado na UI — só apresentação. A única
mudança de comportamento é de UX, não de lógica: botão desabilitado não responde ao
toque (antes o servidor rejeitava o pedido) e tocar fora de uma janela a fecha.

## Celular

Menu lateral com 3 colunas e escala 0.75 em telas baixas; modais com `windowScale` +
fundo escuro; painéis com `UI.fit` (escala por altura da tela); toasts com largura
medida e teto de 86% da tela; textos de botão curtos ("Usar", "VIP", "MÁX") com
fitText como rede de segurança. O painel da fase tem 420px de largura de desenho e encolhe com a altura (como `UI.fit`)
e com a largura: em janela estreita ele encolhe para não cobrir a carteira nem a
competição (verificado por cálculo em 1920×1000, 1280×720, 1024×600, 800×360 e
700×800). Validar no Studio: HUD em celular deitado (pills + menu + botão de pular), janelas de
Pets/Estátuas (640px) em tela estreita, e se os glifos ★ ◆ ▲ ✓ ✕ ⚡ aparecem iguais no
Android/iOS (são glifos de fonte, não emoji, mas vale conferir o rendering da
FredokaOne no celular). Em celular em pé (tela estreita e alta) o painel fica pequeno
— o jogo é pensado para deitado, mas conferir se continua legível.

## Pendente de arte final

- Ícones em imagem (rbxassetid) para: moeda, gema, mochila, pata, estátua, coroa,
  carrinho, presente, baú, troféu, medalha. Hoje são formas — funcionam e são
  consistentes, mas um pack de ícones daria o acabamento profissional. Quando houver
  os IDs verificados, trocar só dentro de `UI.icon`.
- Ícones dos pets Baleia/Dragão na loja: hoje gota (Baleia) e estrela (Dragão); o
  ideal seria o modelo 3D do pet na fileira, como já acontece na janela de Pets.

## Validação

- Sintaxe (`luau-compile --only-parse`, nesta VM): todos os 10 arquivos alterados OK
  (e os 3 não alterados da lista também).
- Análise de tipos (`luau-analyze`/`luau-lsp` + Rojo): não rodou aqui — as ferramentas
  são do Windows do Gustavo (`check.ps1`). Rodar `check.ps1` antes de publicar: ele
  roda os testes, a análise de tipos e o build.
- Testes puros (`luau tests/run.luau`): não rodados aqui (são do coordenador na
  integração); nenhuma lógica pura foi tocada — só apresentação — mas confirmar os
  104 testes na integração.
- Falta validar no Studio: todas as telas (principalmente celular), o backdrop dos
  modais (fechar com toque fora), a faixa de mochila cheia aparecendo/sumindo, o toast
  com o aviso mais longo ("Gemas insuficientes — pegue itens raros e faça missões"),
  e o rendering dos glifos ★ ◆ ▲ ✓ ✕ ⚡ em dispositivo móvel.

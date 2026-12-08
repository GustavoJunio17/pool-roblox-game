# Publicar o jogo no Roblox

## 1. Publicar
1. Abra o jogo no Studio: `powershell -ExecutionPolicy Bypass -File abrir.ps1`
2. **File > Publish to Roblox** (nas próximas versões: **Publish to Roblox As…** e escolha o mesmo jogo).
3. **Game Settings > Security**: ligue **Enable Studio Access to API Services**.
4. Tamanho máximo do servidor: **8** jogadores.

## 1b. Publicar pelo Linux (sem Studio)
O Studio não tem versão para Linux. O caminho oficial é a API Open Cloud, com o script
`publish.sh` (na raiz do repositório):

```bash
export ROBLOX_PLACE_ID='123456789'  # Creator Dashboard > Creations > Places > o lugar (ID na URL)
export ROBLOX_API_KEY='sua-chave'   # Creator Dashboard > Credentials — nunca commite a chave
./publish.sh                        # gera dist/Pool.rbxl com o Rojo (se instalado) e publica
./publish.sh --saved                # só salva uma nova versão, sem publicar
```

A chave precisa ser criada na **sua conta de usuário** (chave de grupo não publica), com
`universe > publish` para o jogo Pool Cleaning Tycoon (e `universe-places > write` para `--saved`), e com o
IP da sua máquina na lista de IPs permitidos. A API não muda as configurações do jogo: API
Services e o máximo de 8 jogadores continuam no Creator Dashboard, no navegador.

## 2. Artes (pasta `arte/`)
No [Creator Dashboard](https://create.roblox.com/dashboard/creations), dentro do jogo:
- Ícone: `arte/icone.png`
- Miniaturas: `arte/miniatura-1-piscina.png`, `miniatura-2-pets.png`, `miniatura-3-base.png`

Sugestão de nome: **Pool Cleaning Tycoon 🧽 [PETS]**

> O nome público da experiência (o que aparece na loja do Roblox) só muda no Creator Dashboard
> (Creations > o jogo > ... > Configure experience > Basic Info > Name). Renomear o código, o
> `default.project.json` ou a placa dentro do jogo não muda o nome da loja — depois de publicar a
> v0.16.0, troque o nome lá para **Pool Cleaning Tycoon**.

Sugestão de descrição:

> Pule na piscina de bolinhas, sugue tudo, venda e fique rico! Melhore o seu sugador, limpe piscinas de
> doces, frutas, gelo, ouro, cristais e planetas, choque ovos, colecione pets e estátuas no seu jardim.

## 3. Passes (compra única)
Dashboard > o jogo > **Monetization > Passes > Create a Pass**. Depois de criar, ligue **Item for Sale**,
coloque o preço e copie o **ID**.

| Nome | Preço sugerido | Imagem (`arte/passes/`) | Descrição |
|---|---|---|---|
| Mochilona | 99 | `mochilona.png` | Mochila com o dobro do espaço |
| Venda em dobro | 149 | `venda-em-dobro.png` | Cada venda paga o dobro |
| Pet extra | 129 | `pet-extra.png` | Mais 1 pet equipado |
| Turbo para sempre | 199 | `turbo-para-sempre.png` | Suga o dobro por vez |
| VIP | 249 | `vip.png` | Vendas +25%, sugador e rastro Diamante |
| Colecionador | 179 | `vip.png` (placeholder — refazer a arte com o tema de estátua) | Mais 1 pedestal de estátua e +10% de chance de estátua ao limpar a piscina |

## 4. Produtos (pode comprar várias vezes)
Dashboard > o jogo > **Monetization > Developer Products > Create a Developer Product**.

| Nome | Preço sugerido | Imagem (`arte/produtos/`) | Descrição |
|---|---|---|---|
| Saco de moedas | 29 | `saco-de-moedas.png` | Moedas no valor de 3 piscinas inteiras |
| Baú de moedas | 99 | `bau-de-moedas.png` | Moedas no valor de 15 piscinas inteiras |
| Cofre gigante | 229 | `cofre-gigante.png` | Moedas no valor de 45 piscinas inteiras |
| Festa de impulsos | 49 | `festa-de-impulsos.png` | Moedas x2, Turbo e Mochila por 30 minutos |
| Baleia | 199 | `pet-baleia.png` | Pet Épico garantido |
| Dragão | 399 | `pet-dragao.png` | Pet Lendário garantido |
| Estátua Lendária do Coletor | 299 | `vip.png` (placeholder — refazer a arte com o tema de estátua) | Estátua Lendária do Coletor garantida (não é sorteio) |

## 5. Colocar os IDs no jogo
Os IDs vão em `src/shared/Config/Game.luau` (`GamePassId` nos passes, `ProductId` nos produtos). Com 0 o
botão mostra "Em breve". Depois rode `powershell -ExecutionPolicy Bypass -File check.ps1` e publique de novo.

## Gemas não são vendidas
Gemas abrem ovos, que são sorteio. Vender gemas por Robux faria dos ovos um sorteio pago, que o Roblox só
aceita mostrando as chances e bloqueando em alguns países. Todos os itens pagos acima entregam algo certo.

## Refazer as artes
`python tools/preview/art.py` (usa os modelos do jogo; precisa de numpy e Pillow).

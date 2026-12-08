#!/usr/bin/env bash
# Publica o Pool Cleaning Tycoon no Roblox pelo Linux, sem o Roblox Studio.
# Usa a API Open Cloud (Assets API) oficial do Roblox.
#
# Uso:
#   export ROBLOX_PLACE_ID='123456789'   # Creator Dashboard > Creations > Places > o lugar (o ID esta na URL)
#   export ROBLOX_API_KEY='sua-chave'    # Creator Dashboard > Credentials (nunca commite a chave)
#   ./publish.sh                         # gera dist/Pool.rbxl (se o rojo existir) e publica
#   ./publish.sh --saved                 # so salva uma nova versao, sem publicar
#   ./publish.sh --skip-build            # publica o dist/Pool.rbxl que ja existe
#
# Antes, na primeira vez, crie a chave em https://create.roblox.com/dashboard/credentials :
#   - crie na SUA conta de usuario (chave de grupo nao recebe permissao de publicar)
#   - Access Permissions > universe > o jogo Pool Cleaning Tycoon > operacao publish (universe:publish)
#   - para --saved, basta universe-places > write (universe-places:write)
#   - coloque o IP da sua maquina na lista de IPs permitidos da chave
# A API nao muda as configuracoes do jogo: API Services e maximo de 8 jogadores
# continuam no Creator Dashboard, no navegador.
#
# Fonte: https://raw.githubusercontent.com/Roblox/creator-docs/refs/heads/main/content/en-us/cloud/guides/usage-place-publishing.md

set -euo pipefail
cd "$(dirname "$0")"

RBXL="${RBXL:-dist/Pool.rbxl}"
PUBLISHED=true

for arg in "$@"; do
  case "$arg" in
    --saved) PUBLISHED=false ;;
    --published) PUBLISHED=true ;;
    --skip-build) SKIP_BUILD=1 ;;
    -h|--help)
      sed -n '2,20p' "$0"
      exit 0
      ;;
    *)
      echo "Opcao desconhecida: $arg (use --saved, --published, --skip-build ou --help)" >&2
      exit 2
      ;;
  esac
done

if [ -z "${ROBLOX_PLACE_ID:-}" ]; then
  echo "Falta ROBLOX_PLACE_ID. Pegue em Creator Dashboard > Creations > Places > o lugar (ID na URL)." >&2
  exit 1
fi
if [ -z "${ROBLOX_API_KEY:-}" ]; then
  echo "Falta ROBLOX_API_KEY. Crie em Creator Dashboard > Credentials e exporte a variavel (nunca commite a chave)." >&2
  exit 1
fi

if [ -z "${SKIP_BUILD:-}" ]; then
  if command -v rojo >/dev/null 2>&1; then
    echo "Gerando $RBXL com o Rojo..."
    mkdir -p dist
    rojo build default.project.json -o "$RBXL"
  elif [ -f "$RBXL" ]; then
    echo "Rojo nao encontrado, usando o $RBXL que ja existe."
  else
    echo "Rojo nao encontrado e $RBXL nao existe. Instale o Rojo ou gere o .rbxl no Studio e rode com --skip-build." >&2
    exit 1
  fi
fi

if [ ! -f "$RBXL" ]; then
  echo "Nao achei $RBXL. Gere com o Rojo ou rode com --skip-build apontando RBXL=..." >&2
  exit 1
fi

echo "Enviando $RBXL (published=$PUBLISHED) para o lugar $ROBLOX_PLACE_ID..."
RESP=$(curl -sS --fail-with-body -X PATCH "https://apis.roblox.com/assets/v1/assets/${ROBLOX_PLACE_ID}" \
  -H "x-api-key: ${ROBLOX_API_KEY}" \
  --form "request={\"assetId\": ${ROBLOX_PLACE_ID}, \"assetType\": \"Place\", \"published\": ${PUBLISHED}}" \
  --form "fileContent=@${RBXL};type=application/octet-stream")

OP_ID=$(printf '%s' "$RESP" | sed -n 's/.*"operations\/\([^"]*\)".*/\1/p' | head -n 1)
if [ -z "$OP_ID" ]; then
  echo "O Roblox nao devolveu um ID de operacao. Resposta:" >&2
  printf '%s\n' "$RESP" >&2
  exit 1
fi

echo "Upload aceito, operacao $OP_ID. Aguardando o processamento..."
for _ in $(seq 1 60); do
  sleep 5
  STATUS=$(curl -sS --fail-with-body "https://apis.roblox.com/assets/v1/operations/${OP_ID}" \
    -H "x-api-key: ${ROBLOX_API_KEY}")
  if printf '%s' "$STATUS" | grep -q '"done": *true'; then
    if printf '%s' "$STATUS" | grep -q '"error"'; then
      echo "A publicacao falhou:" >&2
      printf '%s\n' "$STATUS" >&2
      exit 1
    fi
    echo "Pronto! Nova versao processada."
    printf '%s\n' "$STATUS"
    exit 0
  fi
done

echo "Ainda processando apos 5 minutos. Confira depois com:" >&2
echo "  curl -H \"x-api-key: \$ROBLOX_API_KEY\" https://apis.roblox.com/assets/v1/operations/${OP_ID}" >&2
exit 1

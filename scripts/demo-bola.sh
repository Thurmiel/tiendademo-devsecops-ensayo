#!/usr/bin/env bash
set -euo pipefail

B="${B:-http://localhost:8000}"
ORDER_ID="${1:-201}"

if ! curl -sf "$B/health" >/dev/null 2>&1; then
  echo "ERROR: La API TiendaDemo no responde en $B" >&2
  echo "Arráncala primero en otra terminal con:" >&2
  echo "  uvicorn app.main:app --port 8000" >&2
  echo "(o con ./arrancar.sh desde bola-local)" >&2
  exit 1
fi

TOKEN=$(
  curl -sf -X POST "$B/api/login" \
    -H 'Content-Type: application/json' \
    -d '{"username":"alice","password":"alice123"}' \
    | python3 -c 'import sys, json; print(json.load(sys.stdin)["access_token"])'
)

TMP_BODY=$(mktemp)
trap 'rm -f "$TMP_BODY"' EXIT

HTTP_CODE=$(
  curl -s -o "$TMP_BODY" -w '%{http_code}' \
    -H "Authorization: Bearer $TOKEN" \
    "$B/api/orders/$ORDER_ID"
)

echo "Usuario: alice"
echo "Pido: /api/orders/$ORDER_ID (HTTP $HTTP_CODE)"

if [[ "$HTTP_CODE" == "200" ]]; then
  OWNER=$(python3 -c 'import sys, json; print(json.load(open(sys.argv[1])).get("owner", "?"))' "$TMP_BODY")
  echo "Propietario del pedido: $OWNER"
else
  echo "Propietario del pedido: (bloqueado por control de autorización)"
fi

echo ""
python3 -c 'import sys, json; print(json.dumps(json.load(open(sys.argv[1])), indent=4, ensure_ascii=False))' "$TMP_BODY"

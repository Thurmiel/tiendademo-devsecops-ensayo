#!/usr/bin/env bash
set -euo pipefail

B="${B:-http://localhost:8000}"

if ! curl -sf "$B/health" >/dev/null 2>&1; then
  echo "ERROR: La API TiendaDemo no responde en $B" >&2
  echo "Arráncala primero con: uvicorn app.main:app --port 8000" >&2
  exit 1
fi

TOKEN=$(
  curl -sf -X POST "$B/api/login" \
    -H 'Content-Type: application/json' \
    -d '{"username":"alice","password":"alice123"}' \
    | python3 -c 'import sys, json; print(json.load(sys.stdin)["access_token"])'
)

echo "Enumerando pedidos 199..205 con el token de alice (fíjate en los logs de uvicorn):"
echo ""
printf "%-18s %-8s %-10s %-10s %s\n" "ENDPOINT" "HTTP" "OWNER" "NÚMERO" "IMPORTE"
printf "%-18s %-8s %-10s %-10s %s\n" "--------" "----" "-----" "------" "-------"

for id in $(seq 199 205); do
  TMP_BODY=$(mktemp)
  CODE=$(curl -s -o "$TMP_BODY" -w '%{http_code}' -H "Authorization: Bearer $TOKEN" "$B/api/orders/$id")
  if [[ "$CODE" == "200" ]]; then
    INFO=$(python3 -c 'import sys,json; d=json.load(open(sys.argv[1])); print(d["owner"], d["numero_loteria"], str(d["importe_eur"]) + " EUR", sep="|")' "$TMP_BODY")
    IFS='|' read -r OWNER NUM IMP <<< "$INFO"
    printf "%-18s %-8s %-10s %-10s %s\n" "/api/orders/$id" "$CODE" "$OWNER" "$NUM" "$IMP"
  else
    printf "%-18s %-8s %-10s %-10s %s\n" "/api/orders/$id" "$CODE" "-" "-" "-"
  fi
  rm -f "$TMP_BODY"
done

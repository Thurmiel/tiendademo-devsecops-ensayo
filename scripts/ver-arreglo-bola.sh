#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
VULN_FILE="$ROOT_DIR/app/main.py"
FIX_FILE="$ROOT_DIR/soluciones/app/main.py"

extract_get_order() {
  python3 - "$1" <<'PY'
import sys, pathlib

lines = pathlib.Path(sys.argv[1]).read_text(encoding="utf-8").splitlines()
start = next(i for i, l in enumerate(lines) if '@app.get("/api/orders/{order_id}")' in l)
for line in lines[start:]:
    print(line)
PY
}

TMP_VULN=$(mktemp)
TMP_FIX=$(mktemp)
trap 'rm -f "$TMP_VULN" "$TMP_FIX"' EXIT

extract_get_order "$VULN_FILE" > "$TMP_VULN"
extract_get_order "$FIX_FILE" > "$TMP_FIX"

echo "=== ANTES (vulnerable: app/main.py) ==="
cat "$TMP_VULN"
echo ""
echo "=== DESPUÉS (corregido: soluciones/app/main.py) ==="
cat "$TMP_FIX"
echo ""
echo "=== DIFF (la única diferencia clave: filtrar por propietario) ==="
diff -u --label "vulnerable/app/main.py" --label "corregido/app/main.py" "$TMP_VULN" "$TMP_FIX" || true

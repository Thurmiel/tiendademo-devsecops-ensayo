#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT_DIR"

FAIL=0

run_check() {
  local name="$1"
  shift
  echo ""
  echo "============================================================"
  echo "  $name"
  echo "============================================================"
  if "$@"; then
    echo "  [OK] $name"
  else
    echo "  [FALLO] $name"
    FAIL=1
  fi
}

if command -v gitleaks >/dev/null 2>&1; then
  run_check "Secretos (gitleaks árbol actual)" gitleaks dir . --config .gitleaks.toml --no-banner --redact
else
  echo "[AVISO] gitleaks no instalado en PATH"
fi

if command -v bandit >/dev/null 2>&1; then
  run_check "SAST (bandit)" bandit -r app -ll --quiet
elif [[ -x .venv/bin/bandit ]]; then
  run_check "SAST (bandit)" .venv/bin/bandit -r app -ll --quiet
fi

if command -v pip-audit >/dev/null 2>&1; then
  run_check "SCA (pip-audit)" pip-audit -r requirements.txt
elif [[ -x .venv/bin/pip-audit ]]; then
  run_check "SCA (pip-audit)" .venv/bin/pip-audit -r requirements.txt
fi

if command -v pytest >/dev/null 2>&1; then
  run_check "Tests de seguridad (pytest — incluye BOLA)" pytest -q
elif [[ -x .venv/bin/pytest ]]; then
  run_check "Tests de seguridad (pytest — incluye BOLA)" .venv/bin/pytest -q
fi

if command -v checkov >/dev/null 2>&1; then
  run_check "IaC (Checkov + política región UE)" checkov -d infra/terraform -f Dockerfile --config-file .checkov.yaml
fi

if command -v trivy >/dev/null 2>&1; then
  run_check "IaC (Trivy config Terraform)" trivy config --severity HIGH,CRITICAL --exit-code 1 infra/terraform
  run_check "IaC (Trivy config Dockerfile)" trivy config --severity HIGH,CRITICAL --exit-code 1 Dockerfile
fi

echo ""
if [[ "$FAIL" -ne 0 ]]; then
  echo "Resultado global: FALLOS DETECTADOS (esperado en la versión vulnerable)."
  exit 1
else
  echo "Resultado global: TODO EN VERDE."
fi

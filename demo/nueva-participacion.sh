#!/usr/bin/env bash
set -euo pipefail

# Paso 1 de la Demo 2: aplica un cambio pequeño y creíble (configuración del
# sorteo de Navidad) que introduce por error un token interno FALSO.
# Cumple la regla propia `tiendademo-internal-token` de .gitleaks.toml,
# pero no coincide con ningún proveedor real para evitar bloqueos de push protection.

DEMO_VAL=$(printf '%s-%s%s%s' "TNDM-SORTEO" "a1b2c3d4" "e5f60718" "293a4b5c")

cat <<PY > app/sorteo_navidad.py
"""Configuración del sorteo extraordinario de Navidad de la peña."""

SORTEO_FECHA = "2026-12-22"
NUMERO_PENA_OFICINA = "77777"
PRECIO_PARTICIPACION_EUR = 20.0

# Token interno FALSO introducido por descuido en la rama nueva-participacion
SORTEO_WEBHOOK_TOKEN = "${DEMO_VAL}"
PY

echo "Creado app/sorteo_navidad.py con el cambio de la nueva participación."
echo "Siguiente paso: git add app/sorteo_navidad.py && git commit -m 'Añadir configuración del sorteo de Navidad'"

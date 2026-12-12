#!/usr/bin/env bash
set -euo pipefail

# Aplica todas las correcciones de soluciones/ sobre el árbol de trabajo
# y limpia cualquier secreto añadido en la rama de demo (sin tocar el historial Git).

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT_DIR"

echo "Aplicando soluciones sobre el árbol de trabajo..."

cp soluciones/app/config.py app/config.py
cp soluciones/app/main.py app/main.py
cp soluciones/requirements.txt requirements.txt
cp soluciones/Dockerfile Dockerfile
cp soluciones/infra/terraform/main.tf infra/terraform/main.tf
rm -rf app/__pycache__

# Si existe el fichero creado por demo/nueva-participacion.sh, retira el token hardcodeado
if [[ -f app/sorteo_navidad.py ]]; then
  cat <<'PY' > app/sorteo_navidad.py
"""Configuración del sorteo extraordinario de Navidad de la peña."""

import os

SORTEO_FECHA = "2026-12-22"
NUMERO_PENA_OFICINA = "77777"
PRECIO_PARTICIPACION_EUR = 20.0

# Corregido: se lee desde variable de entorno, nunca hardcodeado en Git
SORTEO_WEBHOOK_TOKEN = os.environ.get("TIENDADEMO_SORTEO_WEBHOOK_TOKEN", "")
PY
fi

echo "Soluciones aplicadas correctamente."
echo "Nota: el historial de Git NO se ha modificado (el secreto del primer commit sigue ahí para 'el giro')."

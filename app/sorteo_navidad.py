"""Configuración del sorteo extraordinario de Navidad de la peña."""

import os

SORTEO_FECHA = "2026-12-22"
NUMERO_PENA_OFICINA = "77777"
PRECIO_PARTICIPACION_EUR = 20.0

# Corregido: se lee desde variable de entorno, nunca hardcodeado en Git
SORTEO_WEBHOOK_TOKEN = os.environ.get("TIENDADEMO_SORTEO_WEBHOOK_TOKEN", "")

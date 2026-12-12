"""Configuración de TiendaDemo (VERSIÓN CORREGIDA).

Lee secretos desde variables de entorno; sin credenciales hardcodeadas.
"""

from __future__ import annotations

import os
import secrets

APP_NAME = "TiendaDemo — Peña de Lotería"
APP_VERSION = "1.0.0-segura"

# En producción debe inyectarse por gestor de secretos / variable de entorno.
JWT_SECRET = os.environ.get("TIENDADEMO_JWT_SECRET") or secrets.token_hex(32)
INTERNAL_API_TOKEN = os.environ.get("TIENDADEMO_API_TOKEN", "")

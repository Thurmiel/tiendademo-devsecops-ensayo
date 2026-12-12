"""Configuración de TiendaDemo (VERSIÓN VULNERABLE para demo DevSecOps).

Todos los valores son FALSOS e inventados para el laboratorio.
"""

APP_NAME = "TiendaDemo — Peña de Lotería"
APP_VERSION = "1.0.0-vulnerable"

# Secreto hardcodeado a propósito (detectado por Bandit y Semgrep)
JWT_SECRET = "tiendademo-dev-secret-2026"

# Token interno inventado (detectado por la regla propia de .gitleaks.toml;
# no coincide con ningún proveedor real para evitar falsos bloqueos de push protection)
INTERNAL_API_TOKEN = "TNDM-INTERNAL-9f8e7d6c5b4a3210fedcba98"

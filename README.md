# TiendaDemo — Laboratorio DevSecOps (Tema 4 · Sesión 4)

API vulnerable intencionada (FastAPI) utilizada en clase como aplicación de la **peña de Lotería de la oficina**, donde cada «pedido» es una participación con su número y su importe.

> **Aviso de seguridad:** este repositorio contiene vulnerabilidades, configuraciones inseguras y tokens **inventados** a propósito para fines docentes. No uses nunca credenciales reales ni despliegues este Terraform contra una cuenta real de AWS.

## Qué incluye el repositorio

- `app/`: API FastAPI vulnerable (BOLA en `/api/orders/{id}`, SQLi en `/api/orders/search`, MD5 y secreto inventado en `app/config.py`).
- `soluciones/`: versiones corregidas de `app/`, `requirements.txt`, `Dockerfile` e `infra/terraform/main.tf`.
- `tests/test_security.py`: tests de seguridad con `pytest`, incluido `test_alice_no_puede_leer_pedidos_de_bob` (caza el BOLA).
- `infra/terraform/main.tf`: infraestructura AWS emulada contra **Floci** (región UE, S3, KMS, SQS, DynamoDB).
- `policies/checkov/eu_region.yaml`: política personalizada que exige despliegue en región europea (`eu-*`).
- `scripts/`: utilidades para Demo 1 (`demo-bola.sh`, `ver-arreglo-bola.sh`, `enumerar-ids.sh`), escaneo local (`escanear-local.sh`), aplicación de soluciones (`aplicar-soluciones.sh`) y prueba local de Floci (`desplegar-floci-local.sh`).
- `demo/nueva-participacion.sh`: genera un cambio de ejemplo con un token inventado para probar `pre-commit` y la PR en rojo.

## Pipeline DevSecOps

| Workflow | Disparador | Jobs | Qué verifica / hace |
| :--- | :--- | :--- | :--- |
| [`.github/workflows/pr.yml`](.github/workflows/pr.yml) | `pull_request` → `main`, `workflow_dispatch` | `Secretos`, `SAST`, `SCA`, `Tests`, `IaC`, `DAST`, `Puerta` | Gitleaks (árbol bloquea + historial informa), Semgrep + Bandit (SARIF a Security), `pip-audit`, `pytest` (BOLA + SQLi), Checkov (política región UE + SARIF) + Trivy config (SARIF), DAST dinámico y Puerta con `MODO_AUDITORIA` |
| [`.github/workflows/main.yml`](.github/workflows/main.yml) | `push` → `main`, `workflow_dispatch` | `build`, `desplegar`, `resumen` | Build & push a GHCR, Trivy image (`CRITICAL` con parche), SBOM CycloneDX, firma keyless con Cosign (OIDC), aprobación manual en entorno `produccion`, `cosign verify` y `terraform apply` contra Floci (`eu-south-2`) |

## Arranque rápido en local

```bash
python3 -m venv .venv && . .venv/bin/activate
pip install -r requirements.txt
uvicorn app.main:app --port 8000
```

En otra terminal:

```bash
./scripts/demo-bola.sh
```

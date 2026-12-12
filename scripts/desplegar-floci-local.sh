#!/usr/bin/env bash
set -euo pipefail

# Utilidad local para probar el despliegue Terraform contra Floci (emulador AWS en Docker)
# sin tocar ninguna cuenta real de AWS.
# Uso: ./scripts/desplegar-floci-local.sh [--keep]

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
TF_DIR="$ROOT_DIR/infra/terraform"
FLOCI_IMAGE="floci/floci@sha256:8e4febf54c41f18b68d7970e81143fea68ed5f50c54688fae0f23a122587a7b5"
CONTAINER_NAME="floci-tiendademo"
KEEP="${1:-}"

cleanup() {
  rm -f "$TF_DIR/floci_override.tf"
  if [[ "$KEEP" != "--keep" ]]; then
    docker rm -f "$CONTAINER_NAME" >/dev/null 2>&1 || true
  fi
}
trap cleanup EXIT

docker rm -f "$CONTAINER_NAME" >/dev/null 2>&1 || true

echo "1. Arrancando Floci ($FLOCI_IMAGE) en http://localhost:4566 ..."
docker run -d --name "$CONTAINER_NAME" -p 4566:4566 "$FLOCI_IMAGE" >/dev/null

echo -n "2. Esperando a que Floci esté listo"
for _ in $(seq 1 30); do
  if curl -sf http://localhost:4566/_floci/init | grep -q '"ready":true'; then
    echo " -> listo."
    break
  fi
  echo -n "."
  sleep 1
done

echo "3. Generando infra/terraform/floci_override.tf (credenciales de mentira: test/test)..."
cat <<'TF' > "$TF_DIR/floci_override.tf"
# Credenciales de mentira: en real serían OIDC, como en la sesión 2
provider "aws" {
  region                      = "eu-south-2"
  access_key                  = "test"
  secret_key                  = "test"
  skip_credentials_validation = true
  skip_requesting_account_id  = true
  skip_metadata_api_check     = true
  s3_use_path_style           = true

  endpoints {
    s3       = "http://localhost:4566"
    sqs      = "http://localhost:4566"
    dynamodb = "http://localhost:4566"
    kms      = "http://localhost:4566"
    sts      = "http://localhost:4566"
    iam      = "http://localhost:4566"
  }
}
TF

echo "4. Ejecutando terraform init & apply contra Floci..."
terraform -chdir="$TF_DIR" init -input=false
terraform -chdir="$TF_DIR" apply -auto-approve -input=false

echo ""
echo "5. Recursos creados en Floci:"
terraform -chdir="$TF_DIR" state list

if [[ "$KEEP" == "--keep" ]]; then
  echo ""
  echo "Floci sigue activo en http://localhost:4566 (contenedor $CONTAINER_NAME)."
  echo "Para pararlo: docker rm -f $CONTAINER_NAME"
fi

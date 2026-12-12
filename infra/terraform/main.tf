terraform {
  required_version = ">= 1.5.0"
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }
}

# VULNERABLE: región fuera de la Unión Europea (incumple política policies/checkov/eu_region.yaml)
provider "aws" {
  region = "us-east-1"
}

# VULNERABLE: bucket S3 sin bloqueo de acceso público, sin cifrado KMS y sin versionado
resource "aws_s3_bucket" "participaciones" {
  bucket = "tiendademo-participaciones-prod"

  tags = {
    Project = "TiendaDemo"
    Region  = "us-east-1"
  }
}

resource "aws_s3_bucket_public_access_block" "participaciones" {
  bucket = aws_s3_bucket.participaciones.id

  block_public_acls       = false
  block_public_policy     = false
  ignore_public_acls      = false
  restrict_public_buckets = false
}

# VULNERABLE: cola SQS sin cifrado
resource "aws_sqs_queue" "notificaciones" {
  name = "tiendademo-notificaciones"
}

# VULNERABLE: tabla DynamoDB sin cifrado ni recuperación en el tiempo
resource "aws_dynamodb_table" "pedidos" {
  name         = "tiendademo-pedidos"
  billing_mode = "PAY_PER_REQUEST"
  hash_key     = "id"

  attribute {
    name = "id"
    type = "S"
  }
}

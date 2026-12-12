terraform {
  required_version = ">= 1.5.0"
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }
}

# CORREGIDO: región de la Unión Europea (Madrid - eu-south-2)
provider "aws" {
  region = "eu-south-2"
}

resource "aws_kms_key" "tiendademo" {
  description             = "Clave KMS para cifrar datos de TiendaDemo"
  deletion_window_in_days = 7
  enable_key_rotation     = true

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid       = "EnableRootPermissions"
        Effect    = "Allow"
        Principal = { AWS = "arn:aws:iam::000000000000:root" }
        Action    = "kms:*"
        Resource  = "*"
      }
    ]
  })
}

resource "aws_s3_bucket" "participaciones" {
  bucket = "tiendademo-participaciones-prod"

  tags = {
    Project = "TiendaDemo"
    Region  = "eu-south-2"
  }
}

resource "aws_s3_bucket_public_access_block" "participaciones" {
  bucket = aws_s3_bucket.participaciones.id

  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

resource "aws_s3_bucket_versioning" "participaciones" {
  bucket = aws_s3_bucket.participaciones.id

  versioning_configuration {
    status = "Enabled"
  }
}

resource "aws_s3_bucket_server_side_encryption_configuration" "participaciones" {
  bucket = aws_s3_bucket.participaciones.id

  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm     = "aws:kms"
      kms_master_key_id = aws_kms_key.tiendademo.arn
    }
    bucket_key_enabled = true
  }
}

resource "aws_sqs_queue" "notificaciones" {
  name              = "tiendademo-notificaciones"
  kms_master_key_id = aws_kms_key.tiendademo.arn
}

resource "aws_dynamodb_table" "pedidos" {
  name         = "tiendademo-pedidos"
  billing_mode = "PAY_PER_REQUEST"
  hash_key     = "id"

  attribute {
    name = "id"
    type = "S"
  }

  server_side_encryption {
    enabled     = true
    kms_key_arn = aws_kms_key.tiendademo.arn
  }

  point_in_time_recovery {
    enabled = true
  }
}

output "s3_bucket_name" {
  value = aws_s3_bucket.participaciones.bucket
}

output "sqs_queue_url" {
  value = aws_sqs_queue.notificaciones.url
}

output "dynamodb_table_name" {
  value = aws_dynamodb_table.pedidos.name
}

output "kms_key_id" {
  value = aws_kms_key.tiendademo.key_id
}

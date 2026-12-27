########################################
# BUCKET DE VÍDEOS
# O bucket é criado por uma stack do CloudFormation: o recurso aws_s3_bucket lê
# a configuração de Object Lock, ação negada pela política do AWS Academy
########################################

resource "aws_cloudformation_stack" "videos_bucket" {
  name = "${local.project_name}-videos-bucket"

  template_body = jsonencode({
    Resources = {
      Videos = {
        Type = "AWS::S3::Bucket"
        Properties = {
          BucketName = local.bucket_name
          Tags       = [{ Key = "Name", Value = local.bucket_name }]
        }
      }
    }
    Outputs = {
      BucketName = { Value = { Ref = "Videos" } }
    }
  })
}

locals {
  # Lido da stack para os demais recursos esperarem o bucket existir
  videos_bucket = aws_cloudformation_stack.videos_bucket.outputs["BucketName"]
}

resource "aws_s3_bucket_public_access_block" "videos" {
  bucket = local.videos_bucket

  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

resource "aws_s3_bucket_ownership_controls" "videos" {
  bucket = local.videos_bucket

  rule {
    object_ownership = "BucketOwnerEnforced"
  }
}

resource "aws_s3_bucket_server_side_encryption_configuration" "videos" {
  bucket = local.videos_bucket

  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm = "AES256"
    }
  }
}

# Recusa qualquer acesso sem TLS
resource "aws_s3_bucket_policy" "videos" {
  bucket = local.videos_bucket

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Sid       = "DenyInsecureTransport"
      Effect    = "Deny"
      Principal = "*"
      Action    = "s3:*"
      Resource = [
        "arn:aws:s3:::${local.bucket_name}",
        "arn:aws:s3:::${local.bucket_name}/*"
      ]
      Condition = {
        Bool = { "aws:SecureTransport" = "false" }
      }
    }]
  })

  depends_on = [aws_s3_bucket_public_access_block.videos]
}

resource "aws_s3_bucket_cors_configuration" "videos" {
  bucket = local.videos_bucket

  cors_rule {
    allowed_methods = ["GET", "HEAD", "PUT", "POST"]
    allowed_origins = var.cors_allowed_origins
    allowed_headers = ["*"]
    expose_headers  = ["ETag"] # necessário para concluir upload multipart
    max_age_seconds = 3000
  }
}

resource "aws_s3_bucket_lifecycle_configuration" "videos" {
  bucket = local.videos_bucket

  rule {
    id     = "expire-uploads"
    status = "Enabled"

    filter {
      prefix = local.upload_prefix
    }

    expiration {
      days = var.object_expiration_days
    }
  }

  rule {
    id     = "expire-results"
    status = "Enabled"

    filter {
      prefix = local.result_prefix
    }

    expiration {
      days = var.object_expiration_days
    }
  }

  rule {
    id     = "abort-incomplete-multipart"
    status = "Enabled"

    filter {}

    abort_incomplete_multipart_upload {
      days_after_initiation = 1
    }
  }
}

########################################
# EVENTO NATIVO: upload -> fila video-uploaded
#
# O filtro por uploads/ é obrigatório: sem ele, o resultado gravado pelo
# processador dispararia um novo processamento, em loop
########################################

resource "aws_s3_bucket_notification" "videos" {
  bucket = local.videos_bucket

  queue {
    id            = "video-uploaded"
    queue_arn     = local.video_uploaded_queue_arn
    events        = ["s3:ObjectCreated:*"]
    filter_prefix = local.upload_prefix
  }
}

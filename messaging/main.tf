data "aws_caller_identity" "current" {}

locals {
  project_name = "fiapx"

  # Bucket criado pela camada storage/. O nome é montado aqui para a fila
  # não depender de o bucket já existir
  videos_bucket_arn = "arn:aws:s3:::${local.project_name}-videos-${data.aws_caller_identity.current.account_id}"

  queues = {
    # Publicada pelo S3 e consumida pelo ms-fiapx-video-processor
    video-uploaded = {
      visibility_timeout = var.video_uploaded_visibility_timeout
      max_receive_count  = 3
    }
    # Publicada pelo ms-fiapx-video-processor e consumida pelo ms-fiapx-video-api
    video-status = {
      visibility_timeout = 60
      max_receive_count  = 5
    }
  }
}

data "aws_caller_identity" "current" {}

locals {
  project_name = "fiapx"
  bucket_name  = "${local.project_name}-videos-${data.aws_caller_identity.current.account_id}"

  upload_prefix = "uploads/"
  result_prefix = "results/"

  # Fila criada pela camada messaging/, que precisa ser aplicada antes
  video_uploaded_queue_arn = "arn:aws:sqs:${var.aws_region}:${data.aws_caller_identity.current.account_id}:${local.project_name}-video-uploaded"
}

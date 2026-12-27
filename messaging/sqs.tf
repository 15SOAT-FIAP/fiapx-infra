########################################
# FILAS
#
# Filas Standard: a notificação nativa do S3 não publica em fila FIFO.
# A entrega é "ao menos uma vez", então os consumidores precisam ser idempotentes.
########################################

resource "aws_sqs_queue" "dlq" {
  for_each = local.queues

  name                      = "${local.project_name}-${each.key}-dlq"
  fifo_queue                = false
  message_retention_seconds = 1209600 # 14 dias, o máximo
  sqs_managed_sse_enabled   = true

  tags = {
    Name = "${local.project_name}-${each.key}-dlq"
  }
}

resource "aws_sqs_queue" "main" {
  for_each = local.queues

  name                       = "${local.project_name}-${each.key}"
  fifo_queue                 = false
  visibility_timeout_seconds = each.value.visibility_timeout
  message_retention_seconds  = 345600 # 4 dias, menor que o da DLQ
  receive_wait_time_seconds  = 20     # long polling
  sqs_managed_sse_enabled    = true

  redrive_policy = jsonencode({
    deadLetterTargetArn = aws_sqs_queue.dlq[each.key].arn
    maxReceiveCount     = each.value.max_receive_count
  })

  tags = {
    Name = "${local.project_name}-${each.key}"
  }
}

# Cada DLQ só aceita mensagens da própria fila de origem
resource "aws_sqs_queue_redrive_allow_policy" "dlq" {
  for_each = local.queues

  queue_url = aws_sqs_queue.dlq[each.key].id

  redrive_allow_policy = jsonencode({
    redrivePermission = "byQueue"
    sourceQueueArns   = [aws_sqs_queue.main[each.key].arn]
  })
}

# Permite que o bucket de vídeos publique na fila de upload
resource "aws_sqs_queue_policy" "video_uploaded" {
  queue_url = aws_sqs_queue.main["video-uploaded"].id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Sid       = "AllowVideosBucket"
      Effect    = "Allow"
      Principal = { Service = "s3.amazonaws.com" }
      Action    = "sqs:SendMessage"
      Resource  = aws_sqs_queue.main["video-uploaded"].arn
      Condition = {
        ArnEquals    = { "aws:SourceArn" = local.videos_bucket_arn }
        StringEquals = { "aws:SourceAccount" = data.aws_caller_identity.current.account_id }
      }
    }]
  })
}

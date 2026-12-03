mock_provider "aws" {
  mock_data "aws_caller_identity" {
    defaults = {
      account_id = "123456789012"
    }
  }
}

run "contrato_das_filas" {
  command = plan

  assert {
    condition     = aws_sqs_queue.main["video-uploaded"].name == "fiapx-video-uploaded"
    error_message = "A camada storage e o processador localizam a fila por este nome."
  }

  assert {
    condition     = aws_sqs_queue.main["video-status"].name == "fiapx-video-status"
    error_message = "A API e o processador localizam a fila por este nome."
  }

  assert {
    condition     = alltrue([for q in aws_sqs_queue.main : q.fifo_queue == false])
    error_message = "A notificação do S3 não publica em fila FIFO."
  }

  assert {
    condition     = length(aws_sqs_queue.dlq) == length(aws_sqs_queue.main)
    error_message = "Toda fila precisa de DLQ para não perder mensagem."
  }

  assert {
    condition     = alltrue([for k, q in aws_sqs_queue.main : q.message_retention_seconds < aws_sqs_queue.dlq[k].message_retention_seconds])
    error_message = "A retenção da DLQ precisa ser maior que a da fila de origem."
  }
}

run "visibility_timeout_invalido" {
  command = plan

  variables {
    video_uploaded_visibility_timeout = 50000
  }

  expect_failures = [var.video_uploaded_visibility_timeout]
}

mock_provider "aws" {
  mock_data "aws_caller_identity" {
    defaults = {
      account_id = "123456789012"
    }
  }
}

run "contrato_do_bucket" {
  command = plan

  assert {
    condition     = jsondecode(aws_cloudformation_stack.videos_bucket.template_body).Resources.Videos.Properties.BucketName == "fiapx-videos-123456789012"
    error_message = "A fila e os microsserviços dependem deste nome de bucket."
  }

  assert {
    condition     = aws_s3_bucket_notification.videos.queue[0].filter_prefix == "uploads/"
    error_message = "Sem o filtro, o upload do resultado dispararia o processamento em loop."
  }

  assert {
    condition     = aws_s3_bucket_notification.videos.queue[0].queue_arn == "arn:aws:sqs:us-east-1:123456789012:fiapx-video-uploaded"
    error_message = "O evento precisa apontar para a fila criada pela camada messaging."
  }

  assert {
    condition     = aws_s3_bucket_public_access_block.videos.block_public_policy && aws_s3_bucket_public_access_block.videos.restrict_public_buckets
    error_message = "O bucket não pode ser público."
  }
}

run "cors_com_curinga_e_recusado" {
  command = plan

  variables {
    cors_allowed_origins = ["*"]
  }

  expect_failures = [var.cors_allowed_origins]
}

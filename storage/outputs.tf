output "videos_bucket_name" {
  description = "Nome do bucket de vídeos"
  value       = local.videos_bucket
}

output "videos_bucket_arn" {
  description = "ARN do bucket de vídeos"
  value       = "arn:aws:s3:::${local.videos_bucket}"
}

output "upload_prefix" {
  description = "Prefixo dos vídeos enviados"
  value       = local.upload_prefix
}

output "result_prefix" {
  description = "Prefixo dos arquivos gerados pelo processador"
  value       = local.result_prefix
}

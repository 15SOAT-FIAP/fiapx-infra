output "queue_urls" {
  description = "URL de cada fila"
  value       = { for name, queue in aws_sqs_queue.main : name => queue.url }
}

output "queue_arns" {
  description = "ARN de cada fila"
  value       = { for name, queue in aws_sqs_queue.main : name => queue.arn }
}

output "dlq_urls" {
  description = "URL de cada DLQ"
  value       = { for name, queue in aws_sqs_queue.dlq : name => queue.url }
}

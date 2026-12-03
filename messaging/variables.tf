variable "aws_region" {
  description = "Região da AWS onde a infraestrutura será criada"
  type        = string
  default     = "us-east-1"
}

variable "video_uploaded_visibility_timeout" {
  description = "Segundos que um vídeo fica invisível enquanto é processado. Precisa cobrir o maior processamento, ou o processador deve renovar o prazo (ChangeMessageVisibility)"
  type        = number
  default     = 900

  validation {
    condition     = var.video_uploaded_visibility_timeout >= 30 && var.video_uploaded_visibility_timeout <= 43200
    error_message = "O SQS aceita no máximo 43200 segundos (12 horas); use ao menos 30."
  }
}

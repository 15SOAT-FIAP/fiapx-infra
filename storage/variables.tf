variable "aws_region" {
  description = "Região da AWS onde a infraestrutura será criada"
  type        = string
  default     = "us-east-1"
}

variable "cors_allowed_origins" {
  description = "Origens do frontend autorizadas a enviar e baixar arquivos direto do bucket por URL pré-assinada"
  type        = list(string)
  default     = ["http://localhost:3000", "http://localhost:5173"]

  validation {
    condition     = length(var.cors_allowed_origins) > 0 && !contains(var.cors_allowed_origins, "*")
    error_message = "Informe as origens do frontend explicitamente, sem curinga."
  }
}

variable "object_expiration_days" {
  description = "Dias até os vídeos enviados e os resultados serem apagados"
  type        = number
  default     = 7
}

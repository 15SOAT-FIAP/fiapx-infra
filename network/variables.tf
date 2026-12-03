variable "aws_region" {
  description = "Região da AWS onde a infraestrutura será criada"
  type        = string
  default     = "us-east-1"
}

variable "vpc_cidr" {
  description = "Bloco CIDR da VPC"
  type        = string
  default     = "10.0.0.0/16"

  validation {
    condition     = can(cidrnetmask(var.vpc_cidr))
    error_message = "Informe um bloco CIDR IPv4 válido."
  }
}

variable "public_subnets" {
  description = "Subnets públicas, indexadas pelo sufixo da zona de disponibilidade"
  type        = map(string)
  default = {
    a = "10.0.0.0/24"
    b = "10.0.1.0/24"
  }
}

variable "private_subnets" {
  description = "Subnets privadas, indexadas pelo sufixo da zona de disponibilidade. São /20 porque cada pod do EKS consome um IP"
  type        = map(string)
  default = {
    a = "10.0.16.0/20"
    b = "10.0.32.0/20"
  }
}

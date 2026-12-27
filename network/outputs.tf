output "vpc_id" {
  description = "ID da VPC"
  value       = aws_vpc.main.id
}

output "public_subnet_ids" {
  description = "IDs das subnets públicas"
  value       = [for subnet in aws_subnet.public : subnet.id]
}

output "private_subnet_ids" {
  description = "IDs das subnets privadas"
  value       = [for subnet in aws_subnet.private : subnet.id]
}

output "eks_security_group_id" {
  description = "ID do Security Group adicional do EKS"
  value       = aws_security_group.eks.id
}

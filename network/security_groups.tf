########################################
# SECURITY GROUP - EKS
#
# Sem SSH nem porta de aplicação abertos para a internet. Quem precisar de
# acesso (ex.: VPC Link do API Gateway) adiciona a própria regra.
########################################

resource "aws_security_group" "eks" {
  name        = "${local.project_name}-eks-sg"
  description = "Security Group adicional do cluster EKS"
  vpc_id      = aws_vpc.main.id

  tags = {
    Name = "${local.project_name}-eks-sg"
  }
}

resource "aws_vpc_security_group_ingress_rule" "eks_self" {
  security_group_id            = aws_security_group.eks.id
  referenced_security_group_id = aws_security_group.eks.id
  ip_protocol                  = "-1"
  description                  = "Trafego entre membros do proprio grupo"
}

resource "aws_vpc_security_group_ingress_rule" "eks_https_from_vpc" {
  security_group_id = aws_security_group.eks.id
  cidr_ipv4         = aws_vpc.main.cidr_block
  from_port         = 443
  to_port           = 443
  ip_protocol       = "tcp"
  description       = "API do Kubernetes a partir da VPC"
}

resource "aws_vpc_security_group_egress_rule" "eks_all" {
  security_group_id = aws_security_group.eks.id
  cidr_ipv4         = "0.0.0.0/0"
  ip_protocol       = "-1"
  description       = "Saida liberada"
}

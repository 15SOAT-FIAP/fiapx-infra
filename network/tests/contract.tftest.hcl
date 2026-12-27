mock_provider "aws" {}

run "contrato_da_rede" {
  command = plan

  assert {
    condition     = aws_vpc.main.tags["Name"] == "fiapx-vpc"
    error_message = "As outras camadas localizam a VPC pela tag fiapx-vpc."
  }

  assert {
    condition     = length(aws_subnet.public) == 2 && length(aws_subnet.private) == 2
    error_message = "EKS e RDS exigem subnets em pelo menos duas zonas."
  }

  assert {
    condition     = alltrue([for k, s in aws_subnet.private : s.tags["Name"] == "fiapx-private-subnet-${k}"])
    error_message = "As outras camadas localizam as subnets privadas pela tag fiapx-private-subnet-*."
  }

  assert {
    condition     = aws_security_group.eks.tags["Name"] == "fiapx-eks-sg"
    error_message = "A camada do EKS localiza o Security Group pela tag fiapx-eks-sg."
  }
}

terraform {
  required_version = ">= 1.15.0, < 2.0.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.74"
    }
  }

  # O bucket depende da conta e chega por -backend-config
  backend "s3" {
    key          = "messaging/terraform.tfstate"
    region       = "us-east-1"
    encrypt      = true
    use_lockfile = true
  }
}

provider "aws" {
  region = var.aws_region

  default_tags {
    tags = {
      Project    = local.project_name
      Repository = "fiapx-infra"
      Layer      = "messaging"
      ManagedBy  = "terraform"
    }
  }
}

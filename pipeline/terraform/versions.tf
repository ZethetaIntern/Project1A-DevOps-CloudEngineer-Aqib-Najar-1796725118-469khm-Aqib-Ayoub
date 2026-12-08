terraform {
  required_version = ">= 1.7.0"
  required_providers {
    aws        = { source = "hashicorp/aws", version = "~> 5.50" }
    kubernetes = { source = "hashicorp/kubernetes", version = "~> 2.30" }
  }
  backend "s3" {
    bucket         = "novapay-tfstate"
    key            = "platform/terraform.tfstate"
    region         = "ap-south-1"
    dynamodb_table = "novapay-tflock"
    encrypt        = true
  }
}
provider "aws" {
  region = var.region
  default_tags { tags = { project = "novapay", managed-by = "terraform", compliance = "rbi-pci" } }
}

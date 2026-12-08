module "vpc" {
  source  = "terraform-aws-modules/vpc/aws"
  version = "~> 5.8"

  name            = "${var.cluster_name}-vpc"
  cidr            = var.vpc_cidr
  azs             = var.azs
  private_subnets = [for i, _ in var.azs : cidrsubnet(var.vpc_cidr, 4, i)]
  public_subnets  = [for i, _ in var.azs : cidrsubnet(var.vpc_cidr, 8, 200 + i)]

  enable_nat_gateway     = true
  one_nat_gateway_per_az = true # no single point of failure
  enable_flow_log        = true # network audit evidence
}

module "eks" {
  source  = "terraform-aws-modules/eks/aws"
  version = "~> 20.8"

  cluster_name                   = var.cluster_name
  cluster_version                = var.kubernetes_version
  vpc_id                         = module.vpc.vpc_id
  subnet_ids                     = module.vpc.private_subnets
  cluster_endpoint_public_access = false # private control plane (PCI network segmentation)
  cluster_enabled_log_types      = ["api", "audit", "authenticator", "controllerManager", "scheduler"]
  create_kms_key                 = true
  cluster_encryption_config      = { resources = ["secrets"] } # encryption at rest (RBI 5.4)

  eks_managed_node_groups = {
    general = {
      instance_types = ["m6i.xlarge"]
      min_size       = 6
      max_size       = 30
      desired_size   = 6
      subnet_ids     = module.vpc.private_subnets
    }
  }
}

module "audit_bucket" {
  source         = "./modules/audit-bucket"
  name           = "novapay-pipeline-audit"
  retention_days = var.audit_retention_days
}

module "namespaces" {
  source = "./modules/namespaces"
  names  = ["novapay-staging", "novapay-preprod", "novapay-prod-blue", "novapay-prod-green", "novapay-shared"]
}

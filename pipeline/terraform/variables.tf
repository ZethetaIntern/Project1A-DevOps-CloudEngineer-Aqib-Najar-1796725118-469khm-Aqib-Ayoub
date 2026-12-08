variable "region" {
  type    = string
  default = "ap-south-1" # Mumbai
}
variable "cluster_name" {
  type    = string
  default = "novapay-prod"
}
variable "kubernetes_version" {
  type    = string
  default = "1.29"
}
variable "vpc_cidr" {
  type    = string
  default = "10.40.0.0/16"
}
variable "azs" {
  type    = list(string)
  default = ["ap-south-1a", "ap-south-1b", "ap-south-1c"]
}
variable "audit_retention_days" {
  type        = number
  default     = 2555 # ~7 years
  description = "WORM retention for pipeline audit evidence (RBI 6.1 / PCI 10.2: >=1y, 3 months immediately available)"
}

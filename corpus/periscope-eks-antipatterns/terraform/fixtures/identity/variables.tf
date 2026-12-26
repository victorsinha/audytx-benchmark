variable "region" {
  type        = string
  description = "AWS region the cluster is in. Must match the cluster module's region."
  default     = "us-east-1"
}

variable "cluster_name" {
  type        = string
  description = "EKS cluster name (must match the one in terraform/cluster/)."
  default     = "periscope-demo"
}

variable "tags" {
  type = map(string)
  default = {
    Project     = "periscope-demo-eks-antipatterns"
    Environment = "demo"
    Fixture     = "identity"
    Warning     = "INTENTIONALLY-INSECURE-sandbox-only"
  }
}

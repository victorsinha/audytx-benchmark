variable "region" {
  type        = string
  description = "AWS region the cluster is in."
  default     = "us-east-1"
}

variable "cluster_name" {
  type        = string
  description = "EKS cluster name (must match terraform/cluster/)."
  default     = "periscope-demo"
}

variable "periscope_namespace" {
  type        = string
  description = "Kubernetes namespace the periscope server runs in."
  default     = "periscope"
}

variable "periscope_service_account" {
  type        = string
  description = "Kubernetes ServiceAccount name for the periscope server (matches the Helm chart's default)."
  default     = "periscope"
}

variable "tags" {
  type = map(string)
  default = {
    Project     = "periscope-demo-eks-antipatterns"
    Environment = "demo"
    Fixture     = "periscope-iam"
    ManagedBy   = "terraform"
  }
}

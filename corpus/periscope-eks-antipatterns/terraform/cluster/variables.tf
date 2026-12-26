variable "region" {
  type        = string
  description = "AWS region for the demo cluster."
  default     = "us-east-1"
}

variable "cluster_name" {
  type        = string
  description = <<-EOT
    EKS cluster name. Also used as a resource prefix throughout the module
    (VPC, security groups, IAM roles, ECR repos). Default 'periscope-demo'
    matches the public artifacts referenced in the v1.1 launch blog.
  EOT
  default     = "periscope-demo"
}

variable "kubernetes_version" {
  type        = string
  description = <<-EOT
    EKS Kubernetes version. Default 1.34 is one minor behind latest (1.35)
    which gives Periscope's upgrade-insights surface a mild "upgrade available"
    badge for free without forcing it. Bump to 1.35 if you want the cleanest
    "current cluster" feel.
  EOT
  default     = "1.34"
}

variable "ami_release_version" {
  type        = string
  description = <<-EOT
    EKS AL2023 AMI release version (e.g. "1.34.7-20260315").
    Empty string = use SSM-recommended (latest). For add-on / AMI drift
    screenshots, override with a release version ~6-8 weeks old. Lookup:
      aws ssm get-parameters-by-path \
        --path "/aws/service/eks/optimized-ami/1.34/amazon-linux-2023/x86_64/standard/" \
        --recursive --query 'Parameters[*].[Name,LastModifiedDate]' --output table | sort -k2
  EOT
  default     = ""
}

variable "node_instance_type" {
  type        = string
  description = "Worker node instance type. t3.large = 2 vCPU / 8 GB, headroom for Periscope server + 15 fixture workloads."
  default     = "t3.large"
}

variable "node_desired_size" {
  type        = number
  description = "Worker node count. 2 is enough for the fixture workload set without scheduling pressure."
  default     = 2
}

# Add-on version overrides — null = latest. Override individual ones for
# screenshots that need to surface add-on drift. The v1.1 launch blog doesn't
# depend on drift, but the same cluster will host upgrade-insights captures
# down the line, so the knobs are here.

variable "vpc_cni_version" {
  type        = string
  description = "VPC CNI add-on version (e.g. 'v1.21.1-eksbuild.6'). null = latest."
  default     = null
}

variable "coredns_version" {
  type        = string
  description = "CoreDNS add-on version. null = latest."
  default     = null
}

variable "kube_proxy_version" {
  type        = string
  description = "kube-proxy add-on version. null = latest."
  default     = null
}

variable "ebs_csi_version" {
  type        = string
  description = "EBS CSI driver add-on version. null = latest."
  default     = null
}

variable "tags" {
  type        = map(string)
  description = "Tags applied to every resource."
  default = {
    Project     = "periscope-demo-eks-antipatterns"
    Environment = "demo"
    ManagedBy   = "terraform"
    Warning     = "INTENTIONALLY-INSECURE-sandbox-only"
  }
}

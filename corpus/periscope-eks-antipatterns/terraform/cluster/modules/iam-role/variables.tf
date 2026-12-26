variable "name" {
  type        = string
  description = "IAM role name. Convention: use the cluster prefix (e.g. 'periscope-demo-checkout-role')."
}

variable "trust_type" {
  type        = string
  description = "'pod-identity' or 'irsa'. Ignored if trust_override_json is set."
  default     = "pod-identity"

  validation {
    condition     = contains(["pod-identity", "irsa"], var.trust_type)
    error_message = "trust_type must be 'pod-identity' or 'irsa'."
  }
}

variable "trust_override_json" {
  type        = string
  description = <<-EOT
    Optional fully-formed assume-role-policy JSON string. When set, trust_type
    is ignored and this string is emitted verbatim. Use for antipatterns that
    need a non-standard trust policy (e.g. broad StringLike OIDC trust).
  EOT
  default     = null
}

variable "oidc_provider_arn" {
  type        = string
  description = "OIDC provider ARN — required when trust_type='irsa'."
  default     = null
}

variable "oidc_issuer_url" {
  type        = string
  description = "OIDC issuer URL (https://...) — required when trust_type='irsa'."
  default     = null
}

variable "namespace" {
  type        = string
  description = "Kubernetes namespace for the bound SA — required when trust_type='irsa' (used in the trust-policy Condition)."
  default     = null
}

variable "service_account" {
  type        = string
  description = "Kubernetes ServiceAccount name — required when trust_type='irsa'."
  default     = null
}

variable "inline_policy_json" {
  type        = string
  description = "Inline policy JSON attached to the role. null = no inline policy (role gets only managed_policy_arns)."
  default     = null
}

variable "managed_policy_arns" {
  type        = list(string)
  description = "AWS-managed policy ARNs to attach. Useful for clean control roles."
  default     = []
}

variable "tags" {
  type        = map(string)
  description = "Tags applied to the IAM role."
  default     = {}
}

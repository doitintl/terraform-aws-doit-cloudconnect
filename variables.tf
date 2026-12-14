variable "external_id" {
  description = "External ID from the DoiT Console for the IAM role trust policy. When null, the module uses the external ID returned by the DoiT Cloud Connect requirements API."
  type        = string
  default     = null
  sensitive   = true

  validation {
    condition     = var.external_id == null || length(var.external_id) > 0
    error_message = "external_id must be null or a non-empty string."
  }
}

variable "account_id" {
  description = "Customer AWS Account ID"
  type        = string

  validation {
    condition     = can(regex("^\\d{12}$", var.account_id))
    error_message = "account_id must be a 12-digit AWS account ID."
  }
}

variable "policy_version" {
  description = "Immutable DoiT Cloud Connect policy snapshot version (YYYY-MM-DD) used to keep resolved IAM permissions stable across runs. Set to null to track the latest published snapshot."
  type        = string
  default     = "2026-12-03"

  validation {
    condition     = var.policy_version == null || can(regex("^\\d{4}-\\d{2}-\\d{2}$", var.policy_version))
    error_message = "policy_version must be null or a date formatted as YYYY-MM-DD."
  }
}

variable "doit_account_id" {
  description = "Optional override for the DoiT AWS account ID in the trust policy principal. When null, uses the principal returned by the DoiT requirements API."
  type        = string
  default     = null

  validation {
    condition     = var.doit_account_id == null || can(regex("^\\d{12}$", var.doit_account_id))
    error_message = "doit_account_id must be null or a 12-digit AWS account ID."
  }
}

variable "doit_principal_arns" {
  description = "Restricts the trust policy to these DoiT IAM principals (e.g. a specific role) instead of the entire doit_account_id root. Must be in doit_account_id. Null keeps the API trust policy principal."
  type        = list(string)
  default     = null

  validation {
    condition     = var.doit_principal_arns == null ? true : length(var.doit_principal_arns) > 0 && alltrue([for arn in var.doit_principal_arns : can(regex("^arn:aws:iam::\\d{12}:(root|role/.+)$", arn))])
    error_message = "doit_principal_arns must be null or a non-empty list of IAM role or account root ARNs."
  }
}

variable "additional_trust_policy_statements" {
  description = "Extra statements appended to the role trust policy, as IAM policy statement objects."
  type        = any
  default     = []
}

variable "additional_features" {
  description = "List of optional DCI features to enable. Customer-facing feature names are mapped to backend feature IDs. 'core' is always included automatically."
  type        = list(string)
  default     = []

  validation {
    condition = alltrue([
      for f in var.additional_features : contains(toset([
        "fsk8s_auto_connect",
        "ps4commitment_core",
        "ps4commitment_purchase",
        "spot-scaling",
        "real-time-data",
        "composer",
        "expert_advice",
        "expert-advice",
        "attribute",
        "perfectscale for spot",
        "kubernetes auto connect clusters",
        "perfectscale for commitments - read & recommend",
        "perfectscale for commitments - purchases",
        "real-time anomalies",
        "dci composer",
        "expert advice",
        "reflex",
      ]), lower(trimspace(f)))
    ])
    error_message = "Invalid feature name. Valid features: PerfectScale for Spot, Kubernetes auto connect clusters, PerfectScale for Commitments - Read & Recommend, PerfectScale for Commitments - Purchases, Real-time anomalies, DCI Composer, Expert Advice, Reflex, Attribute. Backend IDs are also accepted."
  }
}

variable "feature_config" {
  description = "Per-feature configuration. Required keys depend on the feature."
  type        = map(map(string))
  default     = {}
}

variable "expert_advice_support_oidc_host" {
  description = "Host of the DoiT Support OIDC provider for Expert Advice. Null uses the host returned by the DoiT requirements API. Override only when instructed by DoiT."
  type        = string
  default     = null

  validation {
    condition     = var.expert_advice_support_oidc_host == null || can(regex("^([a-z0-9]([a-z0-9-]{0,61}[a-z0-9])?\\.)+doit-intl\\.com$", var.expert_advice_support_oidc_host))
    error_message = "expert_advice_support_oidc_host must be a host name under doit-intl.com, without scheme, port or path."
  }
}

variable "expert_advice_concedefy_audience" {
  description = "Audience of the DoiT Concedefy OIDC provider for Expert Advice. Null uses the audience returned by the DoiT requirements API. Override only when instructed by DoiT."
  type        = string
  default     = null

  validation {
    condition     = var.expert_advice_concedefy_audience == null || can(regex("^[a-z][a-z0-9-]{4,28}[a-z0-9]$", var.expert_advice_concedefy_audience))
    error_message = "expert_advice_concedefy_audience must be a project ID: 6-30 lowercase letters, digits or hyphens, starting with a letter."
  }
}

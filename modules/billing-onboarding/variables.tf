variable "account_id" {
  description = "12-digit AWS Organizations management (payer) account ID to onboard for DoiT billing."
  type        = string

  validation {
    condition     = can(regex("^\\d{12}$", var.account_id))
    error_message = "account_id must be a 12-digit AWS account ID."
  }
}

variable "s3_bucket_name" {
  description = "Name of the S3 bucket receiving the AWS Data Export (CUR 2.0) or legacy Cost and Usage Report. Pass a plan-time-known string so requirements policies can drive for_each in a single apply."
  type        = string

  validation {
    condition = (
      can(regex("^[a-z0-9][a-z0-9.-]{1,61}[a-z0-9]$", var.s3_bucket_name)) &&
      !can(regex("\\.\\.", var.s3_bucket_name)) &&
      !can(regex("^\\d+\\.\\d+\\.\\d+\\.\\d+$", var.s3_bucket_name))
    )
    error_message = "s3_bucket_name must be a valid S3 bucket name: 3-63 lowercase letters, digits, hyphens or periods, starting and ending with a letter or digit, with no consecutive periods and not formatted as an IP address."
  }
}

variable "export_name" {
  description = "Name of the AWS BCM Data Export (or legacy Cost and Usage Report) to activate billing with."
  type        = string

  validation {
    condition     = can(regex("^[0-9A-Za-z!\\-_.*'()]{1,256}$", var.export_name))
    error_message = "export_name must be 1-256 characters matching ^[0-9A-Za-z!\\-_.*'()]+$."
  }
}

variable "export_version" {
  description = "Version of the AWS billing export: \"2.0\" for an AWS BCM Data Export, or \"1.0\" for a legacy Cost and Usage Report."
  type        = string
  default     = "2.0"

  validation {
    condition     = contains(["1.0", "2.0"], var.export_version)
    error_message = "export_version must be \"2.0\" or \"1.0\"."
  }
}

variable "s3_prefix" {
  description = "Optional S3 key prefix of the AWS billing export. When set, verifies that the configured prefix still matches the prefix DoiT stored at activation so later prefix changes fail at plan time instead of silently breaking ingestion."
  type        = string
  default     = null

  validation {
    condition     = var.s3_prefix == null || (length(var.s3_prefix) > 0 && length(var.s3_prefix) <= 1024 && !can(regex("^/|/$|\\s", var.s3_prefix)))
    error_message = "s3_prefix must be null or 1-1024 non-whitespace characters with no leading or trailing slash."
  }
}

variable "prerequisite_ids" {
  description = "Optional list of resource IDs or ARNs for caller-managed AWS prerequisites (IAM role, policy attachments, CUR export). Referenced only on doit_billing_v2_aws_account so activation waits for AWS resources without creating a module-level cycle with requirements outputs."
  type        = list(string)
  default     = []
}

variable "timeouts" {
  description = "Optional CRUD timeouts (Go duration strings such as \"5m\") for doit_billing_v2_aws_account."
  type = object({
    create = optional(string)
    read   = optional(string)
    update = optional(string)
    delete = optional(string)
  })
  default = null
}

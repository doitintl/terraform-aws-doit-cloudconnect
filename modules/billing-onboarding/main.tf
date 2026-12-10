data "doit_billing_v2_aws_requirements" "this" {
  account_id = var.account_id
  s3_bucket  = var.s3_bucket_name
}

resource "doit_billing_v2_aws_account" "this" {
  account_id        = var.account_id
  s3bucket          = var.s3_bucket_name
  export_name       = var.export_name
  export_version    = var.export_version
  ready_to_activate = true
  timeouts          = var.timeouts

  # Load-bearing ordering edge — do not remove.
  # Referencing var.prerequisite_ids here (and nowhere on the requirements data
  # source) makes doit_billing_v2_aws_account wait for caller-managed AWS IAM
  # and CUR resources without creating a module-level cycle. This also stays
  # compatible with required_version = ">= 1.3" (terraform_data requires 1.4+)
  # and keeps the module single-provider.
  lifecycle {
    precondition {
      condition     = alltrue([for id in var.prerequisite_ids : length(trimspace(id)) > 0])
      error_message = "Every entry in prerequisite_ids must be a non-empty string."
    }
  }
}

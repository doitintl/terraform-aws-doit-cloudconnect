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

    postcondition {
      condition = var.s3_prefix == null || alltrue([
        for item in coalesce(try(self.exports.items, null), []) :
        item.path_prefix == var.s3_prefix
        if try(item.selected, false)
      ])
      error_message = "Configured s3_prefix does not match the S3 prefix stored by DoiT at activation. DoiT does not update the S3 prefix after activation; revert s3_prefix or replace doit_billing_v2_aws_account to re-onboard with the new prefix."
    }
  }
}

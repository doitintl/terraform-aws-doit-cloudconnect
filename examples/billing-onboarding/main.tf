provider "aws" {}

# Reads the API key from DOIT_API_TOKEN (and optional endpoint from DOIT_HOST).
provider "doit" {}

data "aws_caller_identity" "current" {}

# 1. Create the hardened S3 bucket (SSE-S3 AES256), bucket policy, and CUR 2.0 Data Export.
#    modules/cur-export maintains DoiT's standard CUR 2.0 settings independently;
#    to drive the export directly from the API instead, use module.billing_onboarding.export.
module "cur_export" {
  source = "../../modules/cur-export"

  s3_bucket_name   = var.s3_bucket_name
  export_name      = var.export_name
  s3_prefix        = var.s3_prefix
  create_s3_bucket = var.create_s3_bucket
  s3_bucket_region = var.s3_bucket_region
  tags             = var.tags
}

# 2. Create the AWS IAM requirements directly with the aws provider using the
#    requirements resolved by module.billing_onboarding.
resource "aws_iam_role" "doit_billing" {
  name               = module.billing_onboarding.role_name
  path               = module.billing_onboarding.role_path
  description        = module.billing_onboarding.role_description
  assume_role_policy = module.billing_onboarding.trust_policy_document
  tags               = var.tags
}

resource "aws_iam_policy" "doit_billing" {
  for_each = { for p in module.billing_onboarding.policies : p.name => p }

  name        = each.value.name
  path        = each.value.path
  description = each.value.description
  policy      = each.value.document
  tags        = var.tags
}

resource "aws_iam_role_policy_attachment" "doit_billing" {
  for_each = aws_iam_policy.doit_billing

  role       = aws_iam_role.doit_billing.name
  policy_arn = each.value.arn
}

# 3. Resolve requirements and auto-activate DoiT AWS billing onboarding once
#    the CUR export and IAM resources are in place.
#
#    WARNING: Changing s3_bucket_name or export_name forces replacement of
#    doit_billing_v2_aws_account, which deletes DoiT's payer/member assets and
#    billing connection before recreating them (refused if Cloud Connect
#    connections use those assets). Changing only s3_prefix after activation is
#    not supported by the DoiT API and is blocked at plan time via s3_prefix.
#    Terraform does not allow prevent_destroy on a module block; for a hard
#    plan-time guardrail in production, declare doit_billing_v2_aws_account
#    directly with lifecycle { prevent_destroy = true }.
module "billing_onboarding" {
  source = "../../modules/billing-onboarding"

  account_id = data.aws_caller_identity.current.account_id
  # Pass var.s3_bucket_name directly (not module.cur_export.s3_bucket_name) so
  # doit_billing_v2_aws_requirements is evaluated at plan time and can drive
  # aws_iam_policy.doit_billing for_each keys in a single apply.
  s3_bucket_name = var.s3_bucket_name
  export_name    = module.cur_export.export_name
  s3_prefix      = var.s3_prefix

  prerequisite_ids = concat(
    [
      aws_iam_role.doit_billing.arn,
      module.cur_export.export_arn,
    ],
    [for a in aws_iam_role_policy_attachment.doit_billing : a.id],
  )
}

output "role_arn" {
  description = "ARN of the AWS IAM role created for DoiT billing."
  value       = aws_iam_role.doit_billing.arn
}

output "export_arn" {
  description = "ARN of the created AWS BCM Data Export."
  value       = module.cur_export.export_arn
}

output "s3_bucket_name" {
  description = "Name of the S3 bucket receiving CUR 2.0 exports."
  value       = module.cur_export.s3_bucket_name
}

output "cur_path" {
  description = "Full S3 path (<s3_prefix>/<export_name>) for DoiT AWS billing onboarding."
  value       = module.cur_export.cur_path
}

output "onboarding_state" {
  description = "Onboarding state returned by DoiT after activation."
  value       = module.billing_onboarding.state
}

output "activate_time" {
  description = "Timestamp when DoiT activated AWS billing."
  value       = module.billing_onboarding.activate_time
}

output "prerequisites" {
  description = "Prerequisite checklist returned by the DoiT requirements API."
  value       = module.billing_onboarding.prerequisites
}

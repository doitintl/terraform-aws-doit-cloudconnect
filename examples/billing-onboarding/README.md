# AWS Billing Onboarding (CUR 2.0 + Direct AWS IAM Requirements + Auto-Activation)

Provisions a complete AWS billing onboarding setup in your AWS Organizations management (payer) account in a single `terraform apply`:

1. Creates a hardened S3 bucket (SSE-S3 `AES256`), bucket policy, and CUR 2.0 Data Export using `modules/cur-export` (which ships DoiT's standard CUR 2.0 settings independently; callers wanting API-driven export settings can wire `module.billing_onboarding.export` into `aws_bcmdataexports_export` directly).
2. Creates the required AWS IAM role (`doitintl_cmp`), customer-managed policy, and attachment directly with the `aws` provider using outputs from `modules/billing-onboarding` (`doit_billing_v2_aws_requirements`).
3. Registers and auto-activates the AWS billing account in DoiT via `modules/billing-onboarding` (`doit_billing_v2_aws_account` with `ready_to_activate = true`).

## Warning: destructive replacement and `prevent_destroy`

Changing `s3_bucket_name` or `export_name` (or `account_id` / `export_version`) forces Terraform to **destroy and recreate** `doit_billing_v2_aws_account`. Destroying the account deletes DoiT's payer and member assets and its billing connection (the API refuses deletion while Cloud Connect connections use those assets).

Do not change `s3_prefix` after activation either: DoiT records the export's S3 prefix once at activation and rejects post-activation updates. This example passes `s3_prefix = var.s3_prefix` to `module.billing_onboarding`, which fails `terraform plan` if `s3_prefix` diverges from the prefix stored in DoiT instead of letting AWS move the export while DoiT keeps scanning the old prefix.

Because Terraform does not support `lifecycle { prevent_destroy = true }` on `module` blocks, if you want a hard plan-time guardrail for a production payer account, use `data "doit_billing_v2_aws_requirements"` and `resource "doit_billing_v2_aws_account"` directly in your root module instead of `module "billing_onboarding"`, and point `aws_iam_role.doit_billing` and `aws_iam_policy.doit_billing` at `data.doit_billing_v2_aws_requirements.this`:

```hcl
data "doit_billing_v2_aws_requirements" "this" {
  account_id = data.aws_caller_identity.current.account_id
  s3_bucket  = var.s3_bucket_name
}

# Point aws_iam_role.doit_billing and aws_iam_policy.doit_billing at
# data.doit_billing_v2_aws_requirements.this instead of module.billing_onboarding.

resource "doit_billing_v2_aws_account" "this" {
  account_id        = data.aws_caller_identity.current.account_id
  s3bucket          = var.s3_bucket_name
  export_name       = module.cur_export.export_name
  export_version    = "2.0"
  ready_to_activate = true

  depends_on = [aws_iam_role_policy_attachment.doit_billing]

  lifecycle {
    prevent_destroy = true
  }
}
```

If you have **already applied** `module "billing_onboarding"` and are migrating to the direct resource above, add a `moved` block so Terraform renames the resource in state instead of destroying the existing DoiT billing account (the `prevent_destroy` rule on the new resource does not protect the removed module resource):

```hcl
moved {
  from = module.billing_onboarding.doit_billing_v2_aws_account.this
  to   = doit_billing_v2_aws_account.this
}
```

Run `terraform plan` and verify that the plan shows a state move with **no account destruction or replacement** before running `terraform apply`. You can remove the `moved` block after the migration apply succeeds.

Note that `prevent_destroy = true` also blocks `terraform destroy`, so a deliberate teardown requires removing `prevent_destroy` (or setting it to `false`) in code first.

## Usage

Export your DoiT API token (and optional non-production API host) alongside your AWS payer-account credentials:

```shell
export DOIT_API_TOKEN="..."
# Optional, e.g. for a dev or staging environment:
# export DOIT_HOST="https://api.example.doit.com"

terraform init
terraform plan -var s3_bucket_name=my-org-doit-cur2-123456789012
terraform apply -var s3_bucket_name=my-org-doit-cur2-123456789012
```

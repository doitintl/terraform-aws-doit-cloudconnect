# AWS Billing Onboarding (`modules/billing-onboarding`)

Resolves DoiT AWS billing onboarding requirements (`doit_billing_v2_aws_requirements`) and manages an auto-activating AWS billing onboarding account (`doit_billing_v2_aws_account` with `ready_to_activate = true`) through the DoiT onboarding API v2.

This submodule depends only on the `doitintl/doit` provider — no `hashicorp/aws` provider is required inside the module. Pair it with `modules/cur-export` and direct `aws_iam_*` resources in your root module to provision all AWS prerequisites and activate DoiT billing in a single `terraform apply`.

## How single-apply ordering works without a cycle

- `data.doit_billing_v2_aws_requirements.this` depends only on `account_id` and `s3_bucket_name`. Pass a plan-time-known string for `s3_bucket_name` (for example `var.s3_bucket_name`, rather than an attribute of a bucket being created in the same apply) so Terraform reads requirements during plan and your `aws_iam_policy` `for_each` keys are known immediately.
- `doit_billing_v2_aws_account.this` references `export_name` and `prerequisite_ids` only on the account resource itself. Pass the ARNs/IDs of your `aws_iam_role`, `aws_iam_role_policy_attachment` resources, and CUR export in `prerequisite_ids` so Terraform creates every AWS prerequisite before activating billing—and destroys the DoiT billing account before removing AWS resources—without triggering a module-level dependency cycle.

## Destroy and replacement behavior

> **Warning — replacing or destroying `doit_billing_v2_aws_account.this` is destructive.**

Any change to `account_id`, `s3_bucket_name`, `export_name`, or `export_version` forces Terraform to **destroy and recreate** `doit_billing_v2_aws_account.this`. Destroying the resource deletes the account's onboarding, the DoiT assets of the payer and its member accounts, and its billing connection in DoiT (the API refuses deletion while Cloud Connect connections use those assets). The IAM role, IAM policies, S3 bucket, and Data Export remain untouched in AWS and follow your own AWS resource lifecycles.

DoiT also stores the export's S3 prefix once at activation and rejects post-activation updates. Changing only the AWS export's `s3_prefix` without re-onboarding leaves DoiT scanning the old prefix while AWS writes to the new one. Pass `s3_prefix` to this module to guard against silent prefix drift at plan time.

Because Terraform does not support `lifecycle { prevent_destroy = true }` on `module` blocks and `prevent_destroy` inside a resource must be a static literal, this submodule intentionally leaves `prevent_destroy` off so callers and automated tests can manage lifecycles freely. For production payer accounts where you want a hard plan-time guardrail against accidental replacement:
- Review plans carefully whenever changing `account_id`, `s3_bucket_name`, `export_name`, or `export_version`, or enforce replacement checks in CI.
- Alternatively, use `data "doit_billing_v2_aws_requirements"` and `resource "doit_billing_v2_aws_account"` directly in your root module with `lifecycle { prevent_destroy = true }` (note that `prevent_destroy = true` also blocks `terraform destroy` until removed). If migrating an **already-applied** `module "billing_onboarding"` configuration, add a `moved` block so Terraform renames the resource in state instead of destroying the existing account, and verify in `terraform plan` that no account destruction or replacement is planned before applying:

  ```hcl
  moved {
    from = module.billing_onboarding.doit_billing_v2_aws_account.this
    to   = doit_billing_v2_aws_account.this
  }
  ```

## Usage

See [`examples/billing-onboarding`](../../examples/billing-onboarding) for a complete single-apply configuration combining `modules/cur-export`, direct `aws` provider IAM resources, and this module.

```hcl
module "billing_onboarding" {
  source = "../../modules/billing-onboarding"

  account_id     = data.aws_caller_identity.current.account_id
  s3_bucket_name = var.s3_bucket_name
  export_name    = module.cur_export.export_name

  prerequisite_ids = concat(
    [
      aws_iam_role.doit_billing.arn,
      module.cur_export.export_arn,
    ],
    [for a in aws_iam_role_policy_attachment.doit_billing : a.id],
  )
}
```

<!-- BEGIN_TF_DOCS -->
## Requirements

| Name | Version |
| ---- | ------- |
| terraform | >= 1.3 |
| doit | >= 1.14.0 |

## Providers

| Name | Version |
| ---- | ------- |
| doit | >= 1.14.0 |

## Resources

| Name | Type |
| ---- | ---- |
| [doit_billing_v2_aws_account.this](https://registry.terraform.io/providers/doitintl/doit/latest/docs/resources/billing_v2_aws_account) | resource |
| [doit_billing_v2_aws_requirements.this](https://registry.terraform.io/providers/doitintl/doit/latest/docs/data-sources/billing_v2_aws_requirements) | data source |

## Inputs

| Name | Description | Type | Default | Required |
| ---- | ----------- | ---- | ------- | :------: |
| account_id | 12-digit AWS Organizations management (payer) account ID to onboard for DoiT billing. | `string` | n/a | yes |
| export_name | Name of the AWS BCM Data Export (or legacy Cost and Usage Report) to activate billing with. | `string` | n/a | yes |
| s3_bucket_name | Name of the S3 bucket receiving the AWS Data Export (CUR 2.0) or legacy Cost and Usage Report. Pass a plan-time-known string so requirements policies can drive for_each in a single apply. | `string` | n/a | yes |
| export_version | Version of the AWS billing export: "2.0" for an AWS BCM Data Export, or "1.0" for a legacy Cost and Usage Report. | `string` | `"2.0"` | no |
| prerequisite_ids | Optional list of resource IDs or ARNs for caller-managed AWS prerequisites (IAM role, policy attachments, CUR export). Referenced only on doit_billing_v2_aws_account so activation waits for AWS resources without creating a module-level cycle with requirements outputs. | `list(string)` | `[]` | no |
| s3_prefix | Optional S3 key prefix of the AWS billing export. When set, verifies that the configured prefix still matches the prefix DoiT stored at activation so later prefix changes fail at plan time instead of silently breaking ingestion. | `string` | `null` | no |
| timeouts | Optional CRUD timeouts (Go duration strings such as "5m") for doit_billing_v2_aws_account. | ```object({ create = optional(string) read = optional(string) update = optional(string) delete = optional(string) })``` | `null` | no |

## Outputs

| Name | Description |
| ---- | ----------- |
| account_id | 12-digit AWS management (payer) account ID registered with DoiT billing. |
| activate_time | Timestamp when DoiT activated AWS billing for the account. |
| activation | Post-activation actions triggered by DoiT during onboarding creation (for example, member-account asset discovery status). |
| errors | Onboarding errors recorded by DoiT, if any. |
| export | CUR 2.0 Data Export configuration, S3 encryption algorithm, and bucket policy document returned by the DoiT requirements API. |
| exports | Billing exports discovered by DoiT in the configured S3 bucket. |
| external_id | External ID required by the IAM role trust policy (the DoiT customer ID). |
| policies | Customer-managed IAM policies to create and attach to the billing role, each with name, path, description, and JSON document. |
| prerequisites | Ordered AWS prerequisite steps returned by the DoiT onboarding API. |
| role_description | Description to set on the AWS IAM role created for DoiT billing. |
| role_name | Exact IAM role name DoiT expects in the AWS management (payer) account. |
| role_path | IAM path where DoiT expects the billing role to be created. |
| state | Current onboarding state of the AWS billing account in DoiT. |
| trust_policy_document | Compact JSON trust policy document for aws_iam_role.assume_role_policy. |
<!-- END_TF_DOCS -->

# terraform-aws-doit-cloudconnect

[![Terraform Registry](https://img.shields.io/badge/terraform-registry-623CE4?logo=terraform)](https://registry.terraform.io/modules/doitintl/doit-cloudconnect/aws/latest)
[![Tests](https://github.com/doitintl/terraform-aws-doit-cloudconnect/actions/workflows/tests.yml/badge.svg)](https://github.com/doitintl/terraform-aws-doit-cloudconnect/actions/workflows/tests.yml)

Terraform module for connecting AWS accounts with DoiT Cloud Intelligence (DCI) features. Creates IAM resources in the customer's AWS account to grant DoiT cross-account access based on selected features.

This module is published to the [Terraform Registry](https://registry.terraform.io/modules/doitintl/doit-cloudconnect/aws/latest) and used by DoiT customers. Pin a released version, and see [CHANGELOG.md](CHANGELOG.md) for what changed between versions.

## What it does

- Resolves required IAM policies, AWS managed policies, auxiliary roles, and OIDC providers directly from the DoiT Cloud Connect requirements API (`data.doit_cloudconnect_v2_aws_requirements`), pinned to an immutable `policy_version` so permissions stay stable across runs
- Creates an IAM role with a trust policy allowing DoiT to assume it via `sts:AssumeRole` with an external ID
- Attaches the API-resolved customer-managed policies and AWS managed policies
- Creates feature-specific auxiliary roles and OIDC providers returned by the API (such as Spot Scaling and Expert Advice)
- Registers the account with DoiT CloudConnect after AWS resources are in place

## Supported features

| Customer feature name                             | Backend ID               | Type                                  | Description                                                                                                                                                                                                                                                           |
| ------------------------------------------------- | ------------------------ | ------------------------------------- | --------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `Kubernetes auto connect clusters`                | `fsk8s_auto_connect`     | write                                 | EKS access entries                                                                                                                                                                                                                                                    |
| `PerfectScale for Commitments - Read & Recommend` | `ps4commitment_core`     | write                                 | Commitment analysis and Reserved Instance reads. See [PerfectScale for Commitments permissions](#perfectscale-for-commitments-permissions).                                                                                                                           |
| `PerfectScale for Commitments - Purchases`        | `ps4commitment_purchase` | write                                 | Savings Plans and Reserved Instance purchases, exchanges, modifications and tagging. See [PerfectScale for Commitments permissions](#perfectscale-for-commitments-permissions).                                                                                       |
| `PerfectScale for Spot`                           | `spot-scaling`           | write                                 | Also creates `doitintl-asg-opt` EventBridge role                                                                                                                                                                                                                      |
| `Real-time anomalies`                             | `real-time-data`         | separate policy + bucket notification | S3 bucket access and object-created notifications to the DoiT prod SNS account `676206900418` (requires `bucket_name` and `bucket_region` config). Topic name is `realtime-event-topic-trigger` in `us-east-1` and `realtime-event-topic-trigger-<region>` elsewhere. |
| `DCI Composer`                                    | `composer`               | separate policy                       | Broad read-only access for Composer                                                                                                                                                                                                                                   |
| `Expert Advice`                                   | `expert-advice`          | separate resources                    | DoiT Support Gateway (OIDC providers, support roles)                                                                                                                                                                                                                  |
| `Reflex`                                          | `reflex`                 | separate policy                       | Read permissions from the selected API snapshot. See [Upgrading from hardcoded policies](#upgrading-from-hardcoded-policies). |
| `Attribute`                                       | `attribute`              | separate policy                       | Read access for Attribute cost and resource utilization analysis, plus Cost Explorer actions. See [Attribute permissions](#attribute-permissions).                                                                                      |

Pass the customer feature names in `additional_features`. The module maps them to the backend IDs shown above when registering the account with DoiT CloudConnect.

### Spot Scaling permissions

`PerfectScale for Spot` grants `iam:PassRole`, `ec2:RunInstances` and `ec2:TerminateInstances` on all resources. This is intentional: the feature converts your existing Auto Scaling groups and launches instances with the instance profiles they already use. Those roles and ASGs are yours, so they can't be enumerated in advance or restricted by DoiT-managed tags.

The role can only be assumed by DoiT's AWS account with your external ID, and the feature is opt-in. Leave `PerfectScale for Spot` out of `additional_features` if you don't want to grant these permissions.

### Attribute permissions

`Attribute` mostly reads data. Besides read access for cost and resource utilization analysis, it grants Cost Explorer actions that change account state:

- `ce:UpdateCostAllocationTagsStatus` activates or deactivates cost allocation tags. Activated tags appear in your billing data from the time they are activated.
- `ce:StartSavingsPlansPurchaseRecommendationGeneration` starts generating Savings Plans purchase recommendations. It does not purchase anything.

Leave `Attribute` out of `additional_features` if you don't want to grant these permissions.

### PerfectScale for Commitments permissions

Besides Savings Plans, `PerfectScale for Commitments` grants Amazon EC2 Reserved Instance (RI) actions:

- `PerfectScale for Commitments - Read & Recommend` reads your RI inventory, offerings, modifications and exchange quotes (`ec2:DescribeReservedInstances`, `ec2:DescribeReservedInstancesOfferings`, `ec2:DescribeReservedInstancesModifications`, `ec2:GetReservedInstancesExchangeQuote`) and your billing preferences (`billing:GetBillingPreferences`).
- `PerfectScale for Commitments - Purchases` purchases RIs (`ec2:PurchaseReservedInstancesOffering`), exchanges Convertible RIs (`ec2:AcceptReservedInstancesExchangeQuote`), modifies the RIs it purchases (`ec2:ModifyReservedInstances`) and tags them (`ec2:CreateTags`).

`ec2:ModifyReservedInstances` is granted on all resources. `ec2:CreateTags` is limited to Reserved Instances (`arn:aws:ec2:*:*:reserved-instances/*`), so it cannot tag other EC2 resources. Savings Plans are tagged with `savingsplans:TagResource`, which is granted on all resources.

Leave `PerfectScale for Commitments - Purchases` out of `additional_features` if you don't want to grant the purchase, exchange, modify and tag permissions.

### Upgrading from hardcoded policies

Run `terraform init -upgrade` to install `doitintl/doit` 1.14.1 or later, then review `terraform plan`. The module moves existing roles, policies and attachments to their API keys automatically. A change to a managed policy description alone does not replace it. Keep the same account, feature selection and trust settings when comparing plans.

**Findings.** If you already use `findings`, keep it in `additional_features`. The default snapshot includes its read-only policy. Snapshots before `2026-12-11` do not support Findings. Starting with `2026-12-14`, your account needs the Findings entitlement in addition to feature access.

**DCI Composer loses CloudWatch Logs access to individual events.** The 2026-12-14 snapshot removes `logs:FilterLogEvents` and `logs:GetLogEvents` from the Composer policy. Core grants neither action. Before applying, check whether any workflows rely on this role to filter or retrieve log events.

**Reflex changes permissions.** With the 2026-12-14 snapshot, Terraform updates the existing `-reflex` policy and detaches `job-function/ViewOnlyAccess` and `AWSSupportAccess` from the primary role. Core retains `SecurityAudit`. Expert Advice has separate attachments on its gateway role.

The new policy lists 144 action patterns. It omits the former `eks:AccessKubernetesApi` grant and the explicit deny on Support writes. Reflex does not grant those writes, but the old deny no longer blocks grants from other policies. Review any separately attached policies and dependencies on the previous access before applying.

**New accounts and existing deployments.** Create the account and complete its DoiT asset association before planning this module. A blocked requirements response stops the plan even if the API returns a trust policy. The module keeps the Terraform role name `doitintl_dci_cloudconnect` regardless of the registered role name. If that name is already in use, coordinate ownership before importing it into Terraform.

**Real-time anomalies.** The bucket name and region can come from resources created in the same apply. The module resolves the bucket policy separately using the same snapshot. The account ID, feature selection and policy version must be known at plan time. A module-wide `depends_on` can also defer requirements discovery until apply. The module waits for bucket-specific validation before configuring notifications. A successful write replaces the entire bucket notification configuration, so use a dedicated bucket if other notifications must be preserved.

### Managed policy quota

The API can split a large policy into multiple attachments. Count both AWS-managed and customer-managed policies in the plan, including any attached outside this module. If the total exceeds the role's quota (10 by default), request an increase or select fewer features before applying.

### Policy version pinning

The module pins `policy_version` (default `"2026-12-14"`) when calling `data.doit_cloudconnect_v2_aws_requirements` so repeated `terraform plan` / `terraform apply` runs produce deterministic IAM policies even when DoiT publishes newer permission snapshots. Override `policy_version` to adopt a newer snapshot intentionally, or set it to `null` to track the latest published snapshot.

## Prerequisites

- AWS credentials with permission to create IAM resources and configure S3 bucket notifications for Real-time anomalies
- Optional external ID from the DoiT Console if you need to override the API value
- DoiT API key for the DoiT Terraform provider

Provide the DoiT API key through the `DOIT_API_TOKEN` environment variable:

```shell
export DOIT_API_TOKEN="..."
```

Do not pass the DoiT API key to this module. The module uses the configured `doit` provider to register the account with DoiT CloudConnect.

## Usage

### Read-only (no additional features)

```hcl
module "doit_cloudconnect" {
  source  = "doitintl/doit-cloudconnect/aws"
  version = "1.1.0"

  external_id = var.doit_external_id # from DoiT Console
  account_id  = "123456789012"
}
```

### With write features

```hcl
module "doit_cloudconnect" {
  source  = "doitintl/doit-cloudconnect/aws"
  version = "1.1.0"

  external_id = var.doit_external_id
  account_id  = "123456789012"

  additional_features = ["PerfectScale for Spot", "Kubernetes auto connect clusters"]
}
```

### With resource-scoped features

```hcl
module "doit_cloudconnect" {
  source  = "doitintl/doit-cloudconnect/aws"
  version = "1.1.0"

  external_id = var.doit_external_id
  account_id  = "123456789012"

  additional_features = ["Real-time anomalies"]

  feature_config = {
    real-time-data = {
      bucket_name   = "my-cur-export-bucket"
      bucket_region = "us-east-1"
    }
  }
}
```

### Custom trust policy

Restrict the trust policy to specific IAM roles in the DoiT account instead of the whole account, and/or add further trust statements (for example a time-boxed one). Either input works on its own:

```hcl
module "doit_cloudconnect" {
  source  = "doitintl/doit-cloudconnect/aws"
  version = "1.1.0"

  external_id = var.doit_external_id
  account_id  = "123456789012"

  doit_principal_arns = ["arn:aws:iam::068664126052:role/example-role"]

  additional_trust_policy_statements = [{
    Effect    = "Allow"
    Principal = { AWS = "arn:aws:iam::111111111111:role/example-other-role" }
    Action    = "sts:AssumeRole"
    Condition = {
      StringEquals = { "sts:ExternalId" = var.doit_external_id }
      DateLessThan = { "aws:CurrentTime" = "2026-12-31T00:00:00Z" }
    }
  }]
}
```

<!-- BEGIN_TF_DOCS -->
## Requirements

| Name | Version |
| ---- | ------- |
| terraform | >= 1.3 |
| aws | ~> 6.50 |
| doit | >= 1.14.1 |
| time | ~> 0.13 |

## Providers

| Name | Version |
| ---- | ------- |
| aws | ~> 6.50 |
| doit | >= 1.14.1 |
| time | ~> 0.13 |

## Resources

| Name | Type |
| ---- | ---- |
| [aws_iam_openid_connect_provider.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/iam_openid_connect_provider) | resource |
| [aws_iam_policy.managed](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/iam_policy) | resource |
| [aws_iam_role.auxiliary](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/iam_role) | resource |
| [aws_iam_role.doit_role](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/iam_role) | resource |
| [aws_iam_role_policy.auxiliary_inline](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/iam_role_policy) | resource |
| [aws_iam_role_policy.inline](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/iam_role_policy) | resource |
| [aws_iam_role_policy_attachment.auxiliary_managed](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/iam_role_policy_attachment) | resource |
| [aws_iam_role_policy_attachment.aws_managed](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/iam_role_policy_attachment) | resource |
| [aws_iam_role_policy_attachment.managed](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/iam_role_policy_attachment) | resource |
| [aws_s3_bucket_notification.real_time_data](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/s3_bucket_notification) | resource |
| [doit_cloudconnect_aws_account.this](https://registry.terraform.io/providers/doitintl/doit/latest/docs/resources/cloudconnect_aws_account) | resource |
| [time_sleep.iam_propagation](https://registry.terraform.io/providers/hashicorp/time/latest/docs/resources/sleep) | resource |
| [aws_caller_identity.current](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/data-sources/caller_identity) | data source |
| [doit_cloudconnect_v2_aws_requirements.real_time_data](https://registry.terraform.io/providers/doitintl/doit/latest/docs/data-sources/cloudconnect_v2_aws_requirements) | data source |
| [doit_cloudconnect_v2_aws_requirements.this](https://registry.terraform.io/providers/doitintl/doit/latest/docs/data-sources/cloudconnect_v2_aws_requirements) | data source |

## Inputs

| Name | Description | Type | Default | Required |
| ---- | ----------- | ---- | ------- | :------: |
| account_id | Customer AWS Account ID | `string` | n/a | yes |
| additional_features | List of optional DCI features to enable. Customer-facing feature names are mapped to backend feature IDs. 'core' is always included automatically. | `list(string)` | `[]` | no |
| additional_trust_policy_statements | Extra statements appended to the role trust policy, as IAM policy statement objects. | `any` | `[]` | no |
| doit_account_id | Optional override for the DoiT AWS account ID in the trust policy principal. When null, uses the principal returned by the DoiT requirements API. | `string` | `null` | no |
| doit_principal_arns | Restricts the trust policy to these DoiT IAM principals (e.g. a specific role) instead of the entire doit_account_id root. Must be in doit_account_id. Null keeps the API trust policy principal. | `list(string)` | `null` | no |
| expert_advice_concedefy_audience | Audience of the DoiT Concedefy OIDC provider for Expert Advice. Null uses the audience returned by the DoiT requirements API. Override only when instructed by DoiT. | `string` | `null` | no |
| expert_advice_support_oidc_host | Host of the DoiT Support OIDC provider for Expert Advice. Null uses the host returned by the DoiT requirements API. Override only when instructed by DoiT. | `string` | `null` | no |
| external_id | External ID from the DoiT Console for the IAM role trust policy. When null, the module uses the external ID returned by the DoiT Cloud Connect requirements API. | `string` | `null` | no |
| feature_config | Per-feature configuration. Required keys depend on the feature. | `map(map(string))` | `{}` | no |
| policy_version | Immutable DoiT Cloud Connect policy snapshot version (YYYY-MM-DD) used to keep resolved IAM permissions stable across runs. Set to null to track the latest published snapshot. | `string` | `"2026-12-14"` | no |

## Outputs

| Name | Description |
| ---- | ----------- |
| aws_managed_policy_arns | List of AWS managed policy ARNs attached to the role |
| catalog_version | Catalog version hash returned by the DoiT Cloud Connect requirements API |
| cloudconnect_supported_features | Supported DCI features and permission status returned by DoiT |
| cloudconnect_time_linked | ISO 8601 timestamp returned by DoiT when the CloudConnect account was linked |
| custom_policy_arns | Map of policy type to customer-managed policy ARN |
| enabled_features | List of features enabled for this account |
| policy_version | Resolved immutable DoiT Cloud Connect policy snapshot version (YYYY-MM-DD) |
| role_arn | ARN of the created IAM role |
| role_name | Name of the created IAM role |
| support_gateway_role_arn | ARN of the DoiT Support Gateway role (Expert Advice feature) |
<!-- END_TF_DOCS -->

## Provider configuration

The root Terraform configuration using this module must configure the DoiT provider. Prefer `DOIT_API_TOKEN` instead of hardcoding the API key:

```hcl
terraform {
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.50"
    }
    doit = {
      source  = "doitintl/doit"
      version = ">= 1.14.1"
    }
  }
}

provider "doit" {}
```

Alternatively, configure the provider with a sensitive Terraform variable:

```hcl
variable "doit_api_token" {
  type      = string
  sensitive = true
}

provider "doit" {
  api_token = var.doit_api_token
}
```

## Submodules

- [billing-onboarding](modules/billing-onboarding): resolves AWS billing onboarding requirements and auto-activates `doit_billing_v2_aws_account`. `doit` provider (`>= 1.14.0`) only; no AWS provider required.
- [cur-export](modules/cur-export): creates an AWS Cost and Usage Report (CUR) 2.0 Data Export (plus optional hardened S3 bucket and bucket policy) for DoiT AWS billing onboarding. AWS provider only; no `doit` provider required.

## Examples

- [basic](examples/basic): read-only access, no optional features
- [billing-onboarding](examples/billing-onboarding): end-to-end AWS CUR 2.0 export, IAM requirements, and DoiT billing auto-activation
- [complete](examples/complete): every optional feature
- [cur-export](examples/cur-export): standalone AWS CUR 2.0 Data Export and S3 bucket

## Development

Changes to this module reach customers through the Terraform Registry. Treat inputs, outputs and resource addresses as public API: breaking changes need a `!` in the commit type, and renamed resources need a `moved` block.

### Prerequisites

- [Terraform](https://developer.hashicorp.com/terraform/install) 1.17.2 for the test suite
- [TFLint](https://github.com/terraform-linters/tflint)
- [terraform-docs](https://terraform-docs.io/user-guide/installation/)
- [pre-commit](https://pre-commit.com/#install)
- Python 3 for the local requirements API fixture (standard library only)

### Tests

Run every check that CI runs:

```shell
scripts/tests/run-all.sh
```

The script checks formatting, validates the module and examples, runs the tests, and checks lint and generated docs. No AWS or DoiT credentials are needed.

Run `terraform test` for input validation. After `terraform init`, run `python3 scripts/tests/test-requirements.py` for feature plans. The script starts a local HTTP fixture so the DoiT provider reads nested IAM policies, roles and OIDC providers through its normal API client. AWS and time are mocked. The tests only plan changes.

The Requirements, Inputs and Outputs sections of this README, between the `BEGIN_TF_DOCS` and `END_TF_DOCS` markers, are generated. After changing variables or outputs, run `terraform-docs .` instead of editing that block by hand.

### pre-commit

The hooks in [.pre-commit-config.yaml](.pre-commit-config.yaml) run the fast checks on every commit: whitespace and YAML checks, `terraform fmt`, `terraform validate`, and the commit message format. Install them once per clone:

```shell
pre-commit install --install-hooks
```

This installs both the `pre-commit` and `commit-msg` hooks. The commit message hook runs [scripts/dev/check-commits.sh](scripts/dev/check-commits.sh), the same script CI uses on pull requests.

### Commit messages

Commits follow [Conventional Commits](https://www.conventionalcommits.org/): `type(optional-scope): description`, with types `feat`, `fix`, `chore`, `docs`, `style`, `refactor`, `perf`, `test`, `build`, `ci` and `revert`. CI checks them on pull requests, because the changelog and the next version number are derived from them.

## Releasing

Releases are cut by tagging `main`. The Terraform Registry publishes every `vX.Y.Z` tag. See [docs/release.md](docs/release.md).

## License

MIT

variable "fixture_port" {
  type = number
}

mock_provider "aws" {
  override_during = plan
  mock_data "aws_caller_identity" {
    defaults = { account_id = "123456789012" }
  }
  mock_resource "aws_iam_openid_connect_provider" {
    defaults = { arn = "arn:aws:iam::123456789012:oidc-provider/mock" }
  }
  mock_resource "aws_iam_policy" {
    defaults = { arn = "arn:aws:iam::123456789012:policy/mock" }
  }
  mock_resource "aws_iam_role" {
    defaults = { arn = "arn:aws:iam::123456789012:role/mock" }
  }
}

provider "doit" {
  host      = "http://127.0.0.1:${var.fixture_port}"
  api_token = "local-test"
}

mock_provider "time" {}

variables {
  account_id          = "123456789012"
  additional_features = ["Attribute", "expert-advice"]
}

run "core_without_attribute" {
  command = plan

  variables {
    additional_features = []
  }

  assert {
    condition     = toset(keys(aws_iam_role_policy_attachment.managed)) == toset(["core"]) && !contains(keys(output.custom_policy_arns), "findings") && toset(doit_cloudconnect_aws_account.this.enabled_features) == toset(["core"])
    error_message = "Core alone should attach and register only Core."
  }
}

run "wrong_aws_account" {
  command = plan

  override_data {
    target          = data.aws_caller_identity.current
    override_during = plan
    values          = { account_id = "210987654321" }
  }

  expect_failures = [data.doit_cloudconnect_v2_aws_requirements.this]
}

run "blocked_account_with_trust_document" {
  command = plan

  variables {
    additional_features = ["composer"]
  }

  expect_failures = [data.doit_cloudconnect_v2_aws_requirements.this]
}

run "lost_spot_entitlement" {
  command = plan

  variables {
    additional_features = ["spot-scaling"]
  }

  expect_failures = [data.doit_cloudconnect_v2_aws_requirements.this]
}

run "blocked_bucket_requirements" {
  command = plan

  variables {
    additional_features = ["real-time-data"]
    feature_config      = { real-time-data = { bucket_name = "example-bucket", bucket_region = "us-east-1" } }
  }

  expect_failures = [data.doit_cloudconnect_v2_aws_requirements.real_time_data]
}

run "api_defaults_and_latest_policy_version" {
  command = plan

  override_resource {
    target          = aws_iam_policy.managed["attribute"]
    override_during = plan
    values          = { arn = "arn:aws:iam::123456789012:policy/attribute" }
  }

  assert {
    condition     = var.policy_version == null && output.policy_version == "2026-12-28"
    error_message = "Expected the latest API snapshot when policy_version is omitted."
  }

  assert {
    condition     = jsondecode(aws_iam_role.doit_role.assume_role_policy).Statement[0].Condition.StringEquals["sts:ExternalId"] == "api-external-id"
    error_message = "expected trust policy to use API external_id when var.external_id is omitted"
  }

  assert {
    condition = (
      aws_iam_role.doit_role.name == "doitintl_dci_cloudconnect" &&
      aws_iam_policy.managed["core"].name == "doitintl_dci_cloudconnect-core" &&
      data.doit_cloudconnect_v2_aws_requirements.this.identity.role_name == "CloudFormationRole"
    )
    error_message = "An existing CloudFormation role must not rename the Terraform role or policies."
  }

  assert {
    condition     = contains(keys(aws_iam_policy.managed), "core") && contains(keys(aws_iam_policy.managed), "attribute")
    error_message = "expected core and attribute managed policies from API response"
  }

  assert {
    condition = (
      aws_iam_role_policy_attachment.managed["attribute"].role == aws_iam_role.doit_role.name &&
      aws_iam_role_policy_attachment.managed["attribute"].policy_arn == aws_iam_policy.managed["attribute"].arn &&
      toset(jsondecode(aws_iam_policy.managed["attribute"].policy).Statement[0].Action) == toset(["ec2:DescribeInstances", "cloudwatch:GetMetricData"])
    )
    error_message = "The role should receive the Attribute policy returned by the API."
  }

  assert {
    condition     = aws_iam_role_policy.inline["PartnerAccess"].name == "PartnerAccess"
    error_message = "expected PartnerAccess inline policy"
  }

  assert {
    condition     = aws_iam_role.auxiliary["support-gateway"].max_session_duration == 21600
    error_message = "expected ISO 8601 PT6H max_session_duration to convert to 21600 seconds"
  }

  assert {
    condition     = aws_iam_openid_connect_provider.this["support-cre"].url == "https://support.cre.doit-intl.com" && aws_iam_openid_connect_provider.this["concedefy"].url == "https://securetoken.google.com/doit-support"
    error_message = "expected default OIDC providers from API"
  }

  assert {
    condition = toset(output.aws_managed_policy_arns) == toset([
      "arn:aws:iam::aws:policy/SecurityAudit",
      "arn:aws:iam::aws:policy/AWSSavingsPlansReadOnlyAccess",
      "arn:aws:iam::aws:policy/AWSBillingReadOnlyAccess",
    ])
    error_message = "expected core AWS managed policy ARNs from API"
  }

  assert {
    condition     = toset(doit_cloudconnect_aws_account.this.enabled_features) == toset(["core", "attribute", "expert-advice"])
    error_message = "expected normalized enabled_features on doit_cloudconnect_aws_account"
  }
}

run "oidc_and_trust_overrides" {
  command = plan

  variables {
    external_id                      = "custom-ext-id"
    doit_account_id                  = "068664126052"
    doit_principal_arns              = ["arn:aws:iam::068664126052:role/example-role"]
    expert_advice_support_oidc_host  = "support.example.doit-intl.com"
    expert_advice_concedefy_audience = "example-aud"
  }

  assert {
    condition     = jsondecode(aws_iam_role.doit_role.assume_role_policy).Statement[0].Principal.AWS == ["arn:aws:iam::068664126052:role/example-role"]
    error_message = "expected doit_principal_arns override in trust policy"
  }

  assert {
    condition     = jsondecode(aws_iam_role.doit_role.assume_role_policy).Statement[0].Condition.StringEquals["sts:ExternalId"] == "custom-ext-id"
    error_message = "expected var.external_id override in trust policy"
  }

  assert {
    condition     = aws_iam_openid_connect_provider.this["support-cre"].url == "https://support.example.doit-intl.com" && aws_iam_openid_connect_provider.this["concedefy"].url == "https://securetoken.google.com/example-aud" && aws_iam_openid_connect_provider.this["concedefy"].client_id_list == toset(["example-aud"])
    error_message = "expected OIDC override values"
  }

  assert {
    condition     = jsondecode(aws_iam_role.auxiliary["support-gateway"].assume_role_policy).Statement[0].Condition.StringEqualsIfExists == { "securetoken.google.com/example-aud:aud" = "example-aud", "support.example.doit-intl.com:aud" = "123456789012" }
    error_message = "expected overridden OIDC audiences in support-gateway trust policy"
  }

  assert {
    condition = (
      jsondecode(aws_iam_role.auxiliary["support-gateway"].assume_role_policy).Statement[0].Principal.Federated == [
        "arn:aws:iam::123456789012:oidc-provider/support.example.doit-intl.com",
        "arn:aws:iam::123456789012:oidc-provider/securetoken.google.com/example-aud",
      ] &&
      jsondecode(aws_iam_role.auxiliary["support-gateway"].assume_role_policy).Statement[0].Condition.StringEquals["aws:RequestTag/Service"] == "doit-support"
    )
    error_message = "Only OIDC principals and audience claims should change, even when tag values match the old audience."
  }
}

run "reflex_upgrade" {
  command = plan

  variables {
    additional_features = [" Reflex ", "reflex"]
  }

  assert {
    condition = (
      tolist(output.enabled_features) == tolist(["core", "reflex"]) &&
      toset(keys(aws_iam_role_policy_attachment.managed)) == toset(["core", "reflex"]) &&
      aws_iam_policy.managed["reflex"].name == "doitintl_dci_cloudconnect-reflex" &&
      aws_iam_policy.managed["reflex"].policy == local.base_policies["reflex"].document &&
      toset(keys(aws_iam_role_policy_attachment.aws_managed)) == toset([
        "arn:aws:iam::aws:policy/SecurityAudit",
        "arn:aws:iam::aws:policy/AWSSavingsPlansReadOnlyAccess",
        "arn:aws:iam::aws:policy/AWSBillingReadOnlyAccess",
      ])
    )
    error_message = "Reuse the Reflex policy name with the API document and only the Core AWS attachments."
  }
}

run "bucket_created_in_same_plan" {
  command = plan

  module {
    source = "./tests/fixtures/computed-bucket"
  }

  assert {
    condition     = toset(output.policy_keys) == toset(["core", "real_time_data"])
    error_message = "Policy addresses must be known before the bucket name is available."
  }
}

run "pinned_snapshot_includes_bucket_policy" {
  command = plan

  variables {
    policy_version      = "2026-12-14"
    additional_features = ["reflex", "real-time-data"]
    feature_config      = { real-time-data = { bucket_name = "example-bucket", bucket_region = "us-east-1" } }
  }

  assert {
    condition     = output.policy_version == "2026-12-14" && data.doit_cloudconnect_v2_aws_requirements.real_time_data[0].policy_version == output.policy_version
    error_message = "Both requirements reads must use the explicit snapshot."
  }
}

run "all_features_stay_within_aws_10_policy_limit_and_support_split_policies" {
  command = plan

  variables {
    policy_version      = null
    additional_features = ["fsk8s_auto_connect", "ps4commitment_core", "ps4commitment_purchase", "spot-scaling", "real-time-data", "composer", "expert-advice", "reflex", "attribute"]
    feature_config      = { real-time-data = { bucket_name = "example-bucket", bucket_region = "us-east-1" } }
  }

  assert {
    condition     = output.policy_version == "2026-12-28" && data.doit_cloudconnect_v2_aws_requirements.real_time_data[0].policy_version == output.policy_version
    error_message = "With a null version, the bucket read must reuse the latest snapshot resolved by the base read."
  }

  assert {
    condition     = jsondecode(aws_iam_policy.managed["real-time-data"].policy).Statement[0].Resource == "arn:aws:s3:::example-bucket/*"
    error_message = "Use the bucket-specific policy returned by the API."
  }

  assert {
    condition     = length(aws_iam_role_policy_attachment.managed) + length(aws_iam_role_policy_attachment.aws_managed) == 10
    error_message = "expected total managed policy attachments on CrossAccountRole to stay <= 10"
  }

  assert {
    condition     = contains(keys(output.custom_policy_arns), "real_time_data") && contains(keys(output.custom_policy_arns), "reflex_2")
    error_message = "expected hyphenated and split policy names normalized in custom_policy_arns output"
  }

  assert {
    condition = (
      aws_iam_role.auxiliary["spot-scaling-asg-opt"].name == "doitintl-asg-opt" &&
      aws_iam_role.auxiliary["spot-scaling-asg-opt"].tags["Purpose"] == "DoiT-SpotScaling"
    )
    error_message = "expected spot-scaling auxiliary role"
  }
}

run "findings_selected" {
  command = plan

  variables {
    additional_features = ["findings"]
  }

  assert {
    condition = (
      toset(keys(aws_iam_role_policy_attachment.managed)) == toset(["core", "findings"]) &&
      aws_iam_policy.managed["findings"].name == "doitintl_dci_cloudconnect-findings" &&
      aws_iam_policy.managed["findings"].policy == local.base_policies["findings"].document &&
      contains(jsondecode(aws_iam_policy.managed["findings"].policy).Statement[0].Action, "inspector2:List*") &&
      aws_iam_role_policy_attachment.managed["findings"].policy_arn == aws_iam_policy.managed["findings"].arn &&
      output.custom_policy_arns["findings"] == aws_iam_policy.managed["findings"].arn &&
      toset(doit_cloudconnect_aws_account.this.enabled_features) == toset(["core", "findings"])
    )
    error_message = "Findings should retain its policy name, attach the API document, expose its ARN and register the feature."
  }
}

run "lost_findings_entitlement" {
  command = plan

  variables {
    additional_features = ["attribute", "findings"]
  }

  expect_failures = [data.doit_cloudconnect_v2_aws_requirements.this]
}

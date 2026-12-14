mock_provider "aws" {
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

mock_provider "doit" {
  mock_data "doit_cloudconnect_v2_aws_requirements" {
    defaults = {
      catalog_version       = "sha256:test-catalog-version"
      policy_version        = "2026-12-03"
      trust_policy_document = "{\"Version\":\"2012-10-17\",\"Statement\":[{\"Effect\":\"Allow\",\"Principal\":{\"AWS\":\"arn:aws:iam::068664126052:root\"},\"Action\":\"sts:AssumeRole\",\"Condition\":{\"StringEquals\":{\"sts:ExternalId\":\"api-external-id\"}}}]}"
      identity = {
        status             = "resolved"
        kind               = "aws_iam_role"
        role_name          = "doitintl_dci_cloudconnect"
        external_id        = "api-external-id"
        trusted_principals = ["arn:aws:iam::068664126052:root"]
      }
      inline_policies = [
        {
          name        = "PartnerAccess"
          description = "DoiT partner IAM read access."
          document    = "{\"Version\":\"2012-10-17\",\"Statement\":[{\"Effect\":\"Allow\",\"Action\":[\"iam:Get*\",\"iam:List*\"],\"Resource\":\"*\"}]}"
        },
      ]
      managed_policy_arns = [
        "arn:aws:iam::aws:policy/AWSBillingReadOnlyAccess",
        "arn:aws:iam::aws:policy/AWSSavingsPlansReadOnlyAccess",
        "arn:aws:iam::aws:policy/SecurityAudit",
      ]
      policies = [
        {
          name        = "core"
          description = "DoiT core read-only permissions."
          document    = "{\"Version\":\"2012-10-17\",\"Statement\":[{\"Sid\":\"CorePolicy\",\"Effect\":\"Allow\",\"Action\":[\"ec2:Describe*\"],\"Resource\":\"*\"}]}"
        },
        {
          name        = "attribute"
          description = "DoiT Attribute read-only and Cost Explorer update permissions."
          document    = "{\"Version\":\"2012-10-17\",\"Statement\":[{\"Effect\":\"Allow\",\"Action\":[\"ce:Get*\",\"ce:StartSavingsPlansPurchaseRecommendationGeneration\",\"ce:UpdateCostAllocationTagsStatus\"],\"Resource\":\"*\"}]}"
        },
      ]
      oidc_providers = [
        {
          key             = "support-cre"
          url             = "https://support.cre.doit-intl.com"
          client_id_list  = ["123456789012"]
          thumbprint_list = ["15c2b40aa2f322798666a6b332aaa03a6773019b", "08745487e891c19e3078c1f2a07e452950ef36f6"]
          tags            = { "doit:support" = "true" }
        },
        {
          key             = "concedefy"
          url             = "https://securetoken.google.com/doit-support"
          client_id_list  = ["doit-support"]
          thumbprint_list = ["08745487e891c19e3078c1f2a07e452950ef36f6"]
          tags            = { "doit:support" = "true" }
        },
      ]
      auxiliary_roles = [
        {
          key                   = "support-gateway"
          role_name             = "DoiT-Support-Gateway"
          description           = null
          max_session_duration  = "PT6H"
          trust_policy_document = "{\"Version\":\"2012-10-17\",\"Statement\":[{\"Effect\":\"Allow\",\"Principal\":{\"Federated\":[\"arn:aws:iam::123456789012:oidc-provider/support.cre.doit-intl.com\",\"arn:aws:iam::123456789012:oidc-provider/securetoken.google.com/doit-support\"]},\"Action\":[\"sts:AssumeRoleWithWebIdentity\",\"sts:TagSession\"],\"Condition\":{\"StringEqualsIfExists\":{\"securetoken.google.com/doit-support:aud\":\"doit-support\",\"support.cre.doit-intl.com:aud\":\"123456789012\"},\"ForAllValues:StringEquals\":{\"sts:TransitiveTagKeys\":[\"DoitEnvironment\"]},\"Null\":{\"sts:TransitiveTagKeys\":false},\"StringEquals\":{\"aws:RequestTag/DoitEnvironment\":\"123456789012\"}}}]}"
          managed_policy_arns   = ["arn:aws:iam::aws:policy/SecurityAudit"]
          inline_policies = [
            {
              name        = "inline"
              description = null
              document    = "{\"Version\":\"2012-10-17\",\"Statement\":[{\"Sid\":\"custom\",\"Effect\":\"Allow\",\"Action\":[\"support:*\"],\"Resource\":\"*\"}]}"
            },
          ]
          tags = { "doit:support" = "true", "doit:version" = "20260223023550" }
        },
        {
          key                   = "support-diagnostics"
          role_name             = "SupportDiagnostics"
          description           = null
          max_session_duration  = null
          trust_policy_document = "{\"Version\":\"2012-10-17\",\"Statement\":[{\"Sid\":\"AWSDiagnosticToolsServiceOnly\",\"Effect\":\"Allow\",\"Principal\":{\"Service\":\"ts.amazonaws.com\"},\"Action\":\"sts:AssumeRole\"}]}"
          managed_policy_arns   = ["arn:aws:iam::aws:policy/AWSPartnerLedSupportReadOnlyAccess"]
          inline_policies       = []
          tags                  = { "doit:support" = "true" }
        },
      ]
    }
  }
}

mock_provider "time" {}

variables {
  account_id          = "123456789012"
  additional_features = ["Attribute", "expert-advice"]
}

run "api_defaults_and_pinned_policy_version" {
  command = apply

  assert {
    condition     = data.doit_cloudconnect_v2_aws_requirements.this.policy_version == "2026-12-03" && output.policy_version == "2026-12-03"
    error_message = "expected pinned default policy_version 2026-12-03"
  }

  assert {
    condition     = jsondecode(aws_iam_role.doit_role.assume_role_policy).Statement[0].Condition.StringEquals["sts:ExternalId"] == "api-external-id"
    error_message = "expected trust policy to use API external_id when var.external_id is omitted"
  }

  assert {
    condition     = contains(keys(aws_iam_policy.managed), "core") && contains(keys(aws_iam_policy.managed), "attribute")
    error_message = "expected core and attribute managed policies from API response"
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
    condition     = contains(doit_cloudconnect_aws_account.this.enabled_features, "attribute") && contains(doit_cloudconnect_aws_account.this.enabled_features, "expert-advice")
    error_message = "expected normalized enabled_features on doit_cloudconnect_aws_account"
  }
}

run "oidc_and_trust_overrides" {
  command = apply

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
}

run "all_features_stay_within_aws_10_policy_limit_and_support_split_policies" {
  command = apply

  variables {
    additional_features = ["fsk8s_auto_connect", "ps4commitment_core", "ps4commitment_purchase", "spot-scaling", "real-time-data", "composer", "expert-advice", "reflex", "attribute"]
    feature_config      = { real-time-data = { bucket_name = "example-bucket", bucket_region = "us-east-1" } }
  }

  override_data {
    target = data.doit_cloudconnect_v2_aws_requirements.this
    values = {
      catalog_version       = "sha256:all-features"
      trust_policy_document = "{\"Version\":\"2012-10-17\",\"Statement\":[{\"Effect\":\"Allow\",\"Principal\":{\"AWS\":\"arn:aws:iam::068664126052:root\"},\"Action\":\"sts:AssumeRole\",\"Condition\":{\"StringEquals\":{\"sts:ExternalId\":\"api-external-id\"}}}]}"
      identity = {
        status             = "resolved"
        kind               = "aws_iam_role"
        role_name          = "doitintl_dci_cloudconnect"
        external_id        = "api-external-id"
        trusted_principals = ["arn:aws:iam::068664126052:root"]
      }
      inline_policies = [
        {
          name        = "PartnerAccess"
          description = "DoiT partner IAM read access."
          document    = "{\"Version\":\"2012-10-17\",\"Statement\":[{\"Effect\":\"Allow\",\"Action\":[\"iam:Get*\",\"iam:List*\"],\"Resource\":\"*\"}]}"
        },
      ]
      managed_policy_arns = [
        "arn:aws:iam::aws:policy/AWSBillingReadOnlyAccess",
        "arn:aws:iam::aws:policy/AWSSavingsPlansReadOnlyAccess",
        "arn:aws:iam::aws:policy/SecurityAudit",
      ]
      policies = [
        { name = "core", description = "core", document = "{\"Version\":\"2012-10-17\",\"Statement\":[]}" },
        { name = "write", description = "write", document = "{\"Version\":\"2012-10-17\",\"Statement\":[]}" },
        { name = "real-time-data", description = "rtd", document = "{\"Version\":\"2012-10-17\",\"Statement\":[]}" },
        { name = "composer", description = "composer", document = "{\"Version\":\"2012-10-17\",\"Statement\":[]}" },
        { name = "attribute", description = "attribute", document = "{\"Version\":\"2012-10-17\",\"Statement\":[]}" },
        { name = "reflex", description = "reflex", document = "{\"Version\":\"2012-10-17\",\"Statement\":[]}" },
        { name = "reflex-2", description = "reflex part 2", document = "{\"Version\":\"2012-10-17\",\"Statement\":[]}" },
      ]
      oidc_providers = []
      auxiliary_roles = [
        {
          key                   = "spot-scaling-asg-opt"
          role_name             = "doitintl-asg-opt"
          description           = "DoiT role to send asg events"
          max_session_duration  = null
          trust_policy_document = "{\"Version\":\"2012-10-17\",\"Statement\":[{\"Effect\":\"Allow\",\"Principal\":{\"Service\":\"events.amazonaws.com\"},\"Action\":\"sts:AssumeRole\"}]}"
          managed_policy_arns   = []
          inline_policies = [
            {
              name        = "doitintl-asg-opt"
              description = null
              document    = "{\"Version\":\"2012-10-17\",\"Statement\":[{\"Effect\":\"Allow\",\"Action\":[\"events:PutEvents\"],\"Resource\":\"*\"}]}"
            },
          ]
          tags = {}
        },
      ]
    }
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
    condition     = aws_iam_role.auxiliary["spot-scaling-asg-opt"].name == "doitintl-asg-opt"
    error_message = "expected spot-scaling auxiliary role"
  }
}

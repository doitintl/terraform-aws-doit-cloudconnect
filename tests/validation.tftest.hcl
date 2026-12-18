mock_provider "aws" {
  mock_data "aws_caller_identity" {
    defaults = { account_id = "123456789012" }
  }
  mock_resource "aws_iam_openid_connect_provider" {
    defaults = { arn = "arn:aws:iam::123456789012:oidc-provider/mock" }
  }
}

mock_provider "doit" {
  mock_data "doit_cloudconnect_v2_aws_requirements" {
    defaults = {
      preconditions         = { status = "satisfied" }
      catalog_version       = "sha256:test"
      policy_version        = "2026-12-14"
      trust_policy_document = "{\"Version\":\"2012-10-17\",\"Statement\":[{\"Effect\":\"Allow\",\"Principal\":{\"AWS\":\"arn:aws:iam::068664126052:root\"},\"Action\":\"sts:AssumeRole\",\"Condition\":{\"StringEquals\":{\"sts:ExternalId\":\"x\"}}}]}"
      identity = {
        status             = "resolved"
        kind               = "aws_iam_role"
        role_name          = "doitintl_dci_cloudconnect"
        external_id        = "x"
        trusted_principals = ["arn:aws:iam::068664126052:root"]
      }
      managed_policy_arns = []
    }
  }
}

mock_provider "time" {}

variables {
  external_id         = "x"
  account_id          = "123456789012"
  additional_features = ["expert-advice"]
}

run "external_id_from_api" {
  command = plan
  variables {
    external_id = null
  }
}

run "external_id_rejects_empty_string" {
  command = plan
  variables {
    external_id = ""
  }
  expect_failures = [var.external_id]
}

run "policy_version_ok_pinned" {
  command = plan
  variables {
    policy_version = "2026-12-01"
  }
}

run "policy_version_ok_null" {
  command = plan
  variables {
    policy_version = null
  }
}

run "policy_version_bad_latest" {
  command = plan
  variables {
    policy_version = "latest"
  }
  expect_failures = [var.policy_version]
}

run "policy_version_bad_short_date" {
  command = plan
  variables {
    policy_version = "2026-1-1"
  }
  expect_failures = [var.policy_version]
}

run "policy_version_bad_empty" {
  command = plan
  variables {
    policy_version = ""
  }
  expect_failures = [var.policy_version]
}

run "host_ok_0" {
  command = plan
  variables {
    expert_advice_support_oidc_host = "support.cre.doit-intl.com"
  }
}

run "host_ok_1" {
  command = plan
  variables {
    expert_advice_support_oidc_host = "support.example.doit-intl.com"
  }
}

run "host_ok_2" {
  command = plan
  variables {
    expert_advice_support_oidc_host = "a.doit-intl.com"
  }
}

run "host_bad_0" {
  command = plan
  variables {
    expert_advice_support_oidc_host = "https://support.cre.doit-intl.com"
  }
  expect_failures = [var.expert_advice_support_oidc_host]
}

run "host_bad_1" {
  command = plan
  variables {
    expert_advice_support_oidc_host = "evil.com"
  }
  expect_failures = [var.expert_advice_support_oidc_host]
}

run "host_bad_2" {
  command = plan
  variables {
    expert_advice_support_oidc_host = "support.doit-intl.com.evil.com"
  }
  expect_failures = [var.expert_advice_support_oidc_host]
}

run "host_bad_3" {
  command = plan
  variables {
    expert_advice_support_oidc_host = "evildoit-intl.com"
  }
  expect_failures = [var.expert_advice_support_oidc_host]
}

run "host_bad_4" {
  command = plan
  variables {
    expert_advice_support_oidc_host = "doit-intl.com"
  }
  expect_failures = [var.expert_advice_support_oidc_host]
}

run "host_bad_5" {
  command = plan
  variables {
    expert_advice_support_oidc_host = "x.doit-intl.com:443"
  }
  expect_failures = [var.expert_advice_support_oidc_host]
}

run "host_bad_6" {
  command = plan
  variables {
    expert_advice_support_oidc_host = "x.doit-intl.com/path"
  }
  expect_failures = [var.expert_advice_support_oidc_host]
}

run "host_bad_7" {
  command = plan
  variables {
    expert_advice_support_oidc_host = "X.doit-intl.com"
  }
  expect_failures = [var.expert_advice_support_oidc_host]
}

run "host_bad_8" {
  command = plan
  variables {
    expert_advice_support_oidc_host = "-x.doit-intl.com"
  }
  expect_failures = [var.expert_advice_support_oidc_host]
}

run "host_bad_9" {
  command = plan
  variables {
    expert_advice_support_oidc_host = ""
  }
  expect_failures = [var.expert_advice_support_oidc_host]
}

run "aud_ok_0" {
  command = plan
  variables {
    expert_advice_concedefy_audience = "doit-support"
  }
}

run "aud_ok_1" {
  command = plan
  variables {
    expert_advice_concedefy_audience = "example-audience"
  }
}

run "aud_bad_0" {
  command = plan
  variables {
    expert_advice_concedefy_audience = "Doit-support"
  }
  expect_failures = [var.expert_advice_concedefy_audience]
}

run "aud_bad_1" {
  command = plan
  variables {
    expert_advice_concedefy_audience = "doit/support"
  }
  expect_failures = [var.expert_advice_concedefy_audience]
}

run "aud_bad_2" {
  command = plan
  variables {
    expert_advice_concedefy_audience = "short"
  }
  expect_failures = [var.expert_advice_concedefy_audience]
}

run "aud_bad_3" {
  command = plan
  variables {
    expert_advice_concedefy_audience = "doit-support-"
  }
  expect_failures = [var.expert_advice_concedefy_audience]
}

run "aud_bad_4" {
  command = plan
  variables {
    expert_advice_concedefy_audience = "1doit-support"
  }
  expect_failures = [var.expert_advice_concedefy_audience]
}

run "aud_bad_5" {
  command = plan
  variables {
    expert_advice_concedefy_audience = ""
  }
  expect_failures = [var.expert_advice_concedefy_audience]
}

run "reject_unknown_feature" {
  command = plan
  variables {
    additional_features = ["unknown-feature"]
  }
  expect_failures = [var.additional_features]
}

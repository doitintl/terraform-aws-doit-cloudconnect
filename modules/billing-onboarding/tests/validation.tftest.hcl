mock_provider "doit" {}

override_data {
  target = data.doit_billing_v2_aws_requirements.this
  values = {
    role_name             = "doitintl_cmp"
    external_id           = "example-customer-id"
    trust_policy_document = "{\"Version\":\"2012-10-17\",\"Statement\":[]}"
    prerequisites         = []
  }
}

variables {
  account_id     = "123456789012"
  s3_bucket_name = "valid-cur-bucket"
  export_name    = "doit-billing-export"
}

run "account_id_valid" {
  command = plan
}

run "account_id_too_short" {
  command = plan
  variables {
    account_id = "12345"
  }
  expect_failures = [var.account_id]
}

run "account_id_non_digits" {
  command = plan
  variables {
    account_id = "12345678901a"
  }
  expect_failures = [var.account_id]
}

run "s3_bucket_name_valid_with_dots" {
  command = plan
  variables {
    s3_bucket_name = "org.cur-export.123456789012"
  }
}

run "s3_bucket_name_too_short" {
  command = plan
  variables {
    s3_bucket_name = "ab"
  }
  expect_failures = [var.s3_bucket_name]
}

run "s3_bucket_name_uppercase" {
  command = plan
  variables {
    s3_bucket_name = "Invalid-Bucket"
  }
  expect_failures = [var.s3_bucket_name]
}

run "s3_bucket_name_consecutive_dots" {
  command = plan
  variables {
    s3_bucket_name = "bad..bucket"
  }
  expect_failures = [var.s3_bucket_name]
}

run "s3_bucket_name_ip_address" {
  command = plan
  variables {
    s3_bucket_name = "192.168.1.1"
  }
  expect_failures = [var.s3_bucket_name]
}

run "export_name_valid" {
  command = plan
  variables {
    export_name = "DoiT_Billing-Export_2026"
  }
}

run "export_name_valid_cur1_dotted" {
  command = plan
  variables {
    export_name    = "org.billing.cur"
    export_version = "1.0"
  }
}

run "export_name_empty" {
  command = plan
  variables {
    export_name = ""
  }
  expect_failures = [var.export_name]
}

run "export_name_too_long" {
  command = plan
  variables {
    export_name = join("", [for i in range(257) : "a"])
  }
  expect_failures = [var.export_name]
}

run "export_name_invalid_chars" {
  command = plan
  variables {
    export_name = "doit/billing.export"
  }
  expect_failures = [var.export_name]
}

run "export_version_valid_cur1" {
  command = plan
  variables {
    export_version = "1.0"
  }
}

run "export_version_invalid" {
  command = plan
  variables {
    export_version = "3.0"
  }
  expect_failures = [var.export_version]
}

run "prerequisite_ids_valid" {
  command = plan
  variables {
    prerequisite_ids = [
      "arn:aws:iam::123456789012:role/doitintl_cmp",
      "arn:aws:bcm-data-exports:us-east-1:123456789012:export/doit-billing-export",
    ]
  }
}

run "prerequisite_ids_empty_entry" {
  command = plan
  variables {
    prerequisite_ids = [""]
  }
  expect_failures = [doit_billing_v2_aws_account.this]
}

run "prerequisite_ids_whitespace_entry" {
  command = plan
  variables {
    prerequisite_ids = ["arn:aws:iam::123456789012:role/doitintl_cmp", "   "]
  }
  expect_failures = [doit_billing_v2_aws_account.this]
}

run "s3_prefix_valid" {
  command = plan
  variables {
    s3_prefix = "cur2"
  }
}

run "s3_prefix_leading_slash" {
  command = plan
  variables {
    s3_prefix = "/cur2"
  }
  expect_failures = [var.s3_prefix]
}

run "s3_prefix_trailing_slash" {
  command = plan
  variables {
    s3_prefix = "cur2/"
  }
  expect_failures = [var.s3_prefix]
}

run "s3_prefix_whitespace" {
  command = plan
  variables {
    s3_prefix = "cur 2"
  }
  expect_failures = [var.s3_prefix]
}

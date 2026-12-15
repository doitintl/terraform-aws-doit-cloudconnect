mock_provider "doit" {}

override_data {
  target = data.doit_billing_v2_aws_requirements.this
  values = {
    role_name             = "doitintl_cmp"
    role_path             = "/"
    role_description      = "DoiT International SaaS Console"
    external_id           = "example-customer-id"
    trust_policy_document = "{\"Version\":\"2012-10-17\",\"Statement\":[{\"Effect\":\"Allow\",\"Principal\":{\"AWS\":[\"arn:aws:iam::068664126052:role/example-role\"]},\"Action\":\"sts:AssumeRole\",\"Condition\":{\"StringEquals\":{\"sts:ExternalId\":\"example-customer-id\"}}}]}"
    export = {
      default_version = "2.0"
      s3encryption    = "AES256"
      data_export = {
        table           = "COST_AND_USAGE_REPORT"
        overwrite       = "OVERWRITE_REPORT"
        output_type     = "CUSTOM"
        refresh_cadence = "SYNCHRONOUS"
        recommended_format = {
          format      = "PARQUET"
          compression = "PARQUET"
        }
        table_configurations = {
          TIME_GRANULARITY = "HOURLY"
        }
        required_columns         = ["line_item_usage_account_id", "tags"]
        s3bucket_policy_document = "{\"Version\":\"2012-10-17\",\"Statement\":[]}"
      }
    }
    prerequisites = [
      "Create the IAM role doitintl_cmp with trustPolicyDocument.",
      "Create a Data Export writing to s3Bucket, then create the account with exportName and readyToActivate set to true.",
    ]
  }
}

override_resource {
  target = doit_billing_v2_aws_account.this
  values = {
    id            = "123456789012"
    state         = "billing_active"
    activate_time = "2026-12-10T15:00:00Z"
    activation = {
      asset_discovery = "requested"
    }
    exports = {
      state = "ready"
    }
  }
}

variables {
  account_id     = "123456789012"
  s3_bucket_name = "example-cur-bucket"
  export_name    = "doit-billing-export"
}

run "default_auto_activates_cur2_billing_account" {
  command = apply

  assert {
    condition = (
      data.doit_billing_v2_aws_requirements.this.account_id == "123456789012" &&
      data.doit_billing_v2_aws_requirements.this.s3_bucket == "example-cur-bucket"
    )
    error_message = "Expected requirements data source to receive account_id and s3_bucket."
  }

  assert {
    condition = (
      doit_billing_v2_aws_account.this.account_id == "123456789012" &&
      doit_billing_v2_aws_account.this.s3bucket == "example-cur-bucket" &&
      doit_billing_v2_aws_account.this.export_name == "doit-billing-export" &&
      doit_billing_v2_aws_account.this.export_version == "2.0" &&
      doit_billing_v2_aws_account.this.ready_to_activate == true
    )
    error_message = "Expected billing account resource to default to export_version 2.0 and ready_to_activate = true."
  }

  assert {
    condition = (
      output.role_name == "doitintl_cmp" &&
      output.role_path == "/" &&
      output.role_description == "DoiT International SaaS Console" &&
      output.external_id == "example-customer-id" &&
      output.trust_policy_document == data.doit_billing_v2_aws_requirements.this.trust_policy_document &&
      output.policies == data.doit_billing_v2_aws_requirements.this.policies &&
      output.export.default_version == "2.0" &&
      output.export.s3encryption == "AES256" &&
      output.export.data_export.table == "COST_AND_USAGE_REPORT" &&
      output.export.data_export.recommended_format.format == "PARQUET" &&
      length(output.prerequisites) == 2 &&
      output.account_id == "123456789012" &&
      output.state == "billing_active" &&
      output.activate_time == "2026-12-10T15:00:00Z" &&
      output.activation.asset_discovery == "requested" &&
      output.exports == doit_billing_v2_aws_account.this.exports &&
      output.errors == doit_billing_v2_aws_account.this.errors
    )
    error_message = "Expected requirements and billing account outputs to match mocked provider responses."
  }
}

run "s3_prefix_accepted_on_apply" {
  command = apply

  variables {
    s3_prefix = "cur2"
  }

  assert {
    condition     = output.state == "billing_active"
    error_message = "Expected module to apply cleanly when s3_prefix is provided."
  }
}

run "custom_export_version_prerequisites_and_timeouts" {
  command = apply

  variables {
    export_version = "1.0"
    prerequisite_ids = [
      "arn:aws:iam::123456789012:role/doitintl_cmp",
      "doitintl_cmp/arn:aws:iam::123456789012:policy/doitintl_cmp",
      "arn:aws:bcm-data-exports:us-east-1:123456789012:export/doit-billing-export",
    ]
    timeouts = {
      create = "5m"
      delete = "5m"
    }
  }

  assert {
    condition = (
      doit_billing_v2_aws_account.this.export_version == "1.0" &&
      doit_billing_v2_aws_account.this.ready_to_activate == true &&
      doit_billing_v2_aws_account.this.timeouts.create == "5m" &&
      doit_billing_v2_aws_account.this.timeouts.delete == "5m"
    )
    error_message = "Expected custom export_version, prerequisite_ids, and timeouts to propagate cleanly."
  }
}

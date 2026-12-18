data "aws_caller_identity" "current" {}

data "doit_cloudconnect_v2_aws_requirements" "this" {
  scope_kind     = "aws_account"
  account_id     = var.account_id
  feature_ids    = setsubtract(local.final_feature_list, ["real-time-data"])
  policy_version = var.policy_version

  lifecycle {
    precondition {
      condition     = data.aws_caller_identity.current.account_id == var.account_id
      error_message = "The AWS provider must authenticate to the account specified by account_id."
    }

    postcondition {
      condition     = try(self.preconditions.status, null) == "satisfied"
      error_message = "Cloud Connect requirements are not satisfied. ${try(join(" ", [for finding in self.preconditions.findings : finding.message]), "")}"
    }
  }
}

# A bucket created in the same plan defers this read until apply. Keep the
# bucket-independent resource keys above and resolve the S3 policy separately.
data "doit_cloudconnect_v2_aws_requirements" "real_time_data" {
  count = local.real_time_data_enabled ? 1 : 0

  scope_kind     = "aws_account"
  account_id     = var.account_id
  feature_ids    = toset(local.final_feature_list)
  policy_version = data.doit_cloudconnect_v2_aws_requirements.this.policy_version
  feature_inputs = {
    real_time_data = {
      bucket_name   = local.real_time_data_bucket_name
      bucket_region = local.real_time_data_bucket_region
    }
  }

  lifecycle {
    precondition {
      condition     = local.real_time_data_bucket_name != ""
      error_message = "feature_config.real-time-data.bucket_name is required when real-time-data feature is enabled."
    }

    precondition {
      condition     = local.real_time_data_bucket_region != ""
      error_message = "feature_config.real-time-data.bucket_region is required when real-time-data feature is enabled."
    }

    postcondition {
      condition     = try(self.preconditions.status, null) == "satisfied"
      error_message = "Cloud Connect requirements are not satisfied. ${try(join(" ", [for finding in self.preconditions.findings : finding.message]), "")}"
    }

    postcondition {
      condition     = toset([for p in self.policies : p.name]) == setunion(keys(local.base_policies), ["real-time-data"])
      error_message = "Expected Real-time anomalies to add exactly one real-time-data policy to the selected features."
    }
  }
}

locals {
  api_trust_account_id      = try(split(":", data.doit_cloudconnect_v2_aws_requirements.this.identity.trusted_principals[0])[4], null)
  effective_doit_account_id = coalesce(var.doit_account_id, local.api_trust_account_id)
  effective_external_id = coalesce(
    var.external_id,
    try(data.doit_cloudconnect_v2_aws_requirements.this.identity.external_id, null),
  )

  has_trust_overrides = (
    var.external_id != null ||
    var.doit_account_id != null ||
    var.doit_principal_arns != null ||
    length(var.additional_trust_policy_statements) > 0
  )

  doit_principal = jsondecode(
    var.doit_principal_arns == null
    ? jsonencode("arn:aws:iam::${local.effective_doit_account_id}:root")
    : jsonencode(var.doit_principal_arns)
  )

  assume_role_policy = (
    !local.has_trust_overrides && try(data.doit_cloudconnect_v2_aws_requirements.this.trust_policy_document, null) != null
    ? data.doit_cloudconnect_v2_aws_requirements.this.trust_policy_document
    : jsonencode({
      Version = "2012-10-17"
      Statement = concat([{
        Effect    = "Allow"
        Principal = { AWS = local.doit_principal }
        Action    = "sts:AssumeRole"
        Condition = {
          StringEquals = {
            "sts:ExternalId" = local.effective_external_id
          }
        }
      }], var.additional_trust_policy_statements)
    })
  )

  inline_policies = {
    for p in data.doit_cloudconnect_v2_aws_requirements.this.inline_policies :
    p.name => p
  }

  base_policies = { for p in data.doit_cloudconnect_v2_aws_requirements.this.policies : p.name => p }
  managed_policies = merge(local.base_policies, {
    for requirements in data.doit_cloudconnect_v2_aws_requirements.real_time_data :
    "real-time-data" => one([for p in requirements.policies : p if p.name == "real-time-data"])
  })

  aws_managed_policy_arns = toset(data.doit_cloudconnect_v2_aws_requirements.this.managed_policy_arns)

  oidc_providers = {
    for o in data.doit_cloudconnect_v2_aws_requirements.this.oidc_providers :
    o.key => {
      url = (
        o.key == "support-cre" && var.expert_advice_support_oidc_host != null
        ? "https://${var.expert_advice_support_oidc_host}"
        : (
          o.key == "concedefy" && var.expert_advice_concedefy_audience != null
          ? "https://securetoken.google.com/${var.expert_advice_concedefy_audience}"
          : o.url
        )
      )
      client_id_list = (
        o.key == "concedefy" && var.expert_advice_concedefy_audience != null
        ? [var.expert_advice_concedefy_audience]
        : o.client_id_list
      )
      thumbprint_list = o.thumbprint_list
      tags            = merge(try(o.tags, {}), { ManagedBy = "terraform" })
    }
  }

  auxiliary_roles = {
    for r in data.doit_cloudconnect_v2_aws_requirements.this.auxiliary_roles :
    r.key => {
      role_name   = r.role_name
      description = r.description
      max_session_duration = (
        r.max_session_duration != null && r.max_session_duration != ""
        ? sum(concat(
          [for m in regexall("([0-9]+)H", r.max_session_duration) : tonumber(m[0]) * 3600],
          [for m in regexall("([0-9]+)M", r.max_session_duration) : tonumber(m[0]) * 60],
          [for m in regexall("([0-9]+)S", r.max_session_duration) : tonumber(m[0])],
        ))
        : null
      )
      trust_policy_document = (
        r.key == "support-gateway" && local.override_gateway
        ? local.gateway_trust_policy
        : r.trust_policy_document
      )
      managed_policy_arns = r.managed_policy_arns
      inline_policies     = r.inline_policies
      tags = merge(
        r.key == "spot-scaling-asg-opt" ? { Purpose = "DoiT-SpotScaling" } : {},
        r.tags,
        { ManagedBy = "terraform" },
      )
    }
  }

  auxiliary_inline_policies = merge([
    for role_key, role in local.auxiliary_roles : {
      for p in role.inline_policies :
      "${role_key}/${p.name}" => {
        role_key = role_key
        name     = p.name
        document = p.document
      }
    }
  ]...)

  auxiliary_managed_policy_attachments = merge([
    for role_key, role in local.auxiliary_roles : {
      for arn in role.managed_policy_arns :
      "${role_key}/${arn}" => {
        role_key   = role_key
        policy_arn = arn
      }
    }
  ]...)

  iam_policy_fingerprint = sha256(jsonencode({
    trust_policy_document = local.assume_role_policy
    inline_policies       = { for k, v in local.inline_policies : k => v.document }
    managed_policies      = { for k, v in local.managed_policies : k => v.document }
    aws_managed           = sort(tolist(local.aws_managed_policy_arns))
    auxiliary_roles = {
      for k, v in local.auxiliary_roles : k => {
        trust_policy_document = v.trust_policy_document
        managed_policy_arns   = sort(v.managed_policy_arns)
        inline_policies       = { for p in v.inline_policies : p.name => p.document }
      }
    }
  }))
}

resource "aws_iam_role" "doit_role" {
  name               = local.role_name
  assume_role_policy = local.assume_role_policy

  lifecycle {
    precondition {
      condition     = var.doit_principal_arns == null ? true : alltrue([for arn in var.doit_principal_arns : split(":", arn)[4] == local.effective_doit_account_id])
      error_message = "Every doit_principal_arns entry must belong to doit_account_id."
    }
  }

  tags = {
    ManagedBy = "terraform"
    Purpose   = "DoiT-CloudConnect"
    Features  = join("+", local.final_feature_list)
  }
}

resource "aws_iam_role_policy" "inline" {
  for_each = local.inline_policies

  name   = each.value.name
  role   = aws_iam_role.doit_role.id
  policy = each.value.document
}

resource "aws_iam_policy" "managed" {
  for_each = local.managed_policies

  name        = "${local.role_name}-${each.key}"
  description = coalesce(try(each.value.description, null), "DoiT ${each.value.name} permissions. Managed by terraform-doit-module.")
  policy      = each.value.document

  # AWS policy descriptions are immutable. Keep the original description on
  # upgrades so a wording change cannot detach and replace a live policy.
  lifecycle {
    ignore_changes = [description]
  }

  tags = {
    ManagedBy  = "terraform"
    PolicyType = replace(each.key, "-", "_")
  }
}

resource "aws_iam_role_policy_attachment" "managed" {
  for_each = local.managed_policies

  role       = aws_iam_role.doit_role.name
  policy_arn = aws_iam_policy.managed[each.key].arn
}

resource "aws_iam_role_policy_attachment" "aws_managed" {
  for_each = local.aws_managed_policy_arns

  role       = aws_iam_role.doit_role.name
  policy_arn = each.value
}

resource "aws_iam_openid_connect_provider" "this" {
  for_each = local.oidc_providers

  url             = each.value.url
  client_id_list  = each.value.client_id_list
  thumbprint_list = each.value.thumbprint_list
  tags            = each.value.tags
}

resource "aws_iam_role" "auxiliary" {
  for_each = local.auxiliary_roles

  name                 = each.value.role_name
  description          = each.value.description
  max_session_duration = each.value.max_session_duration
  assume_role_policy   = each.value.trust_policy_document
  tags                 = each.value.tags

  depends_on = [aws_iam_openid_connect_provider.this]
}

resource "aws_iam_role_policy" "auxiliary_inline" {
  for_each = local.auxiliary_inline_policies

  name   = each.value.name
  role   = aws_iam_role.auxiliary[each.value.role_key].id
  policy = each.value.document
}

resource "aws_iam_role_policy_attachment" "auxiliary_managed" {
  for_each = local.auxiliary_managed_policy_attachments

  role       = aws_iam_role.auxiliary[each.value.role_key].name
  policy_arn = each.value.policy_arn
}

resource "time_sleep" "iam_propagation" {
  create_duration = "20s"

  triggers = {
    iam_policy_fingerprint = local.iam_policy_fingerprint
  }

  depends_on = [
    aws_iam_role_policy.inline,
    aws_iam_role_policy_attachment.managed,
    aws_iam_role_policy_attachment.aws_managed,
    aws_s3_bucket_notification.real_time_data,
    aws_iam_role.auxiliary,
    aws_iam_role_policy.auxiliary_inline,
    aws_iam_role_policy_attachment.auxiliary_managed,
  ]
}

resource "doit_cloudconnect_aws_account" "this" {
  account_id       = var.account_id
  role_arn         = aws_iam_role.doit_role.arn
  enabled_features = local.final_feature_list
  s3bucket         = local.real_time_data_enabled ? local.real_time_data_bucket_name : null
  s3bucket_region  = local.real_time_data_enabled ? local.real_time_data_bucket_region : null

  depends_on = [time_sleep.iam_propagation]
}

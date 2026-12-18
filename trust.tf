locals {
  override_gateway = var.expert_advice_support_oidc_host != null || var.expert_advice_concedefy_audience != null

  # Match complete issuers so an override cannot rewrite unrelated claims,
  # statement IDs or another issuer containing the same text.
  issuer_overrides = {
    for o in data.doit_cloudconnect_v2_aws_requirements.this.oidc_providers :
    trimprefix(o.url, "https://") => trimprefix(local.oidc_providers[o.key].url, "https://")
    if o.url != local.oidc_providers[o.key].url
  }

  gateway_trust = one([
    for r in data.doit_cloudconnect_v2_aws_requirements.this.auxiliary_roles :
    jsondecode(r.trust_policy_document) if r.key == "support-gateway" && local.override_gateway
  ])

  gateway_trust_policy = local.gateway_trust == null ? null : jsonencode(merge(local.gateway_trust, {
    Statement = [for statement in local.gateway_trust.Statement :
      jsondecode(try(statement.Principal.Federated, null) == null ? jsonencode(statement) : jsonencode(merge(statement, {
        Principal = merge(statement.Principal, {
          Federated = [for arn in statement.Principal.Federated :
            lookup(local.federated_overrides, arn, arn)
          ]
        })
        Condition = merge(statement.Condition, {
          StringEqualsIfExists = {
            for key, value in statement.Condition.StringEqualsIfExists :
            lookup(local.claim_overrides, key, key) => lookup(local.audience_overrides, key, value)
          }
        })
      })))
    ]
  }))

  federated_overrides = {
    for old, new in local.issuer_overrides :
    "arn:aws:iam::${var.account_id}:oidc-provider/${old}" => "arn:aws:iam::${var.account_id}:oidc-provider/${new}"
  }
  claim_overrides = { for old, new in local.issuer_overrides : "${old}:aud" => "${new}:aud" }
  audience_overrides = {
    for o in data.doit_cloudconnect_v2_aws_requirements.this.oidc_providers :
    "${trimprefix(o.url, "https://")}:aud" => var.expert_advice_concedefy_audience
    if o.key == "concedefy" && var.expert_advice_concedefy_audience != null
  }
}

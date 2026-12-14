output "role_arn" {
  description = "ARN of the created IAM role"
  value       = aws_iam_role.doit_role.arn
}

output "role_name" {
  description = "Name of the created IAM role"
  value       = aws_iam_role.doit_role.name
}

output "enabled_features" {
  description = "List of features enabled for this account"
  value       = local.final_feature_list
}

output "policy_version" {
  description = "Resolved immutable DoiT Cloud Connect policy snapshot version (YYYY-MM-DD)"
  value       = data.doit_cloudconnect_v2_aws_requirements.this.policy_version
}

output "catalog_version" {
  description = "Catalog version hash returned by the DoiT Cloud Connect requirements API"
  value       = data.doit_cloudconnect_v2_aws_requirements.this.catalog_version
}

output "custom_policy_arns" {
  description = "Map of policy type to customer-managed policy ARN"
  value = {
    for name, policy in aws_iam_policy.managed :
    replace(name, "-", "_") => policy.arn
  }
}

output "aws_managed_policy_arns" {
  description = "List of AWS managed policy ARNs attached to the role"
  value       = sort(tolist(local.aws_managed_policy_arns))
}

output "support_gateway_role_arn" {
  description = "ARN of the DoiT Support Gateway role (Expert Advice feature)"
  value       = try(aws_iam_role.auxiliary["support-gateway"].arn, null)
}

output "cloudconnect_time_linked" {
  description = "ISO 8601 timestamp returned by DoiT when the CloudConnect account was linked"
  value       = doit_cloudconnect_aws_account.this.time_linked
}

output "cloudconnect_supported_features" {
  description = "Supported DCI features and permission status returned by DoiT"
  value       = doit_cloudconnect_aws_account.this.supported_features
}

output "role_name" {
  description = "Exact IAM role name DoiT expects in the AWS management (payer) account."
  value       = data.doit_billing_v2_aws_requirements.this.role_name
}

output "role_path" {
  description = "IAM path where DoiT expects the billing role to be created."
  value       = data.doit_billing_v2_aws_requirements.this.role_path
}

output "role_description" {
  description = "Description to set on the AWS IAM role created for DoiT billing."
  value       = data.doit_billing_v2_aws_requirements.this.role_description
}

output "external_id" {
  description = "External ID required by the IAM role trust policy (the DoiT customer ID)."
  value       = data.doit_billing_v2_aws_requirements.this.external_id
  sensitive   = true
}

output "trust_policy_document" {
  description = "Compact JSON trust policy document for aws_iam_role.assume_role_policy."
  value       = data.doit_billing_v2_aws_requirements.this.trust_policy_document
}

output "policies" {
  description = "Customer-managed IAM policies to create and attach to the billing role, each with name, path, description, and JSON document."
  value       = data.doit_billing_v2_aws_requirements.this.policies
}

output "export" {
  description = "CUR 2.0 Data Export configuration, S3 encryption algorithm, and bucket policy document returned by the DoiT requirements API."
  value       = data.doit_billing_v2_aws_requirements.this.export
}

output "prerequisites" {
  description = "Ordered AWS prerequisite steps returned by the DoiT onboarding API."
  value       = data.doit_billing_v2_aws_requirements.this.prerequisites
}

output "account_id" {
  description = "12-digit AWS management (payer) account ID registered with DoiT billing."
  value       = doit_billing_v2_aws_account.this.id
}

output "state" {
  description = "Current onboarding state of the AWS billing account in DoiT."
  value       = doit_billing_v2_aws_account.this.state
}

output "activate_time" {
  description = "Timestamp when DoiT activated AWS billing for the account."
  value       = doit_billing_v2_aws_account.this.activate_time
}

output "activation" {
  description = "Post-activation actions triggered by DoiT during onboarding creation (for example, member-account asset discovery status)."
  value       = doit_billing_v2_aws_account.this.activation
}

output "exports" {
  description = "Billing exports discovered by DoiT in the configured S3 bucket."
  value       = doit_billing_v2_aws_account.this.exports
}

output "errors" {
  description = "Onboarding errors recorded by DoiT, if any."
  value       = doit_billing_v2_aws_account.this.errors
}

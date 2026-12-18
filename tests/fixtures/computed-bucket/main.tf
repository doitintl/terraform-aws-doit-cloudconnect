resource "terraform_data" "bucket" {
  input = "example-bucket"
}

module "connection" {
  source              = "../../.."
  account_id          = "123456789012"
  additional_features = ["Real-time anomalies"]
  feature_config = {
    real-time-data = {
      bucket_name   = terraform_data.bucket.output
      bucket_region = "us-east-1"
    }
  }
}

output "policy_keys" {
  value = keys(module.connection.custom_policy_arns)
}

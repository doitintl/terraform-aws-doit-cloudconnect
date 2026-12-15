variable "s3_bucket_name" {
  description = "Globally unique name for the S3 bucket that receives CUR 2.0 exports."
  type        = string
}

variable "export_name" {
  description = "Name of the AWS BCM Data Export."
  type        = string
  default     = "doit-billing-export"
}

variable "s3_prefix" {
  description = "S3 key prefix for the CUR 2.0 export files."
  type        = string
  default     = "cur2"
}

variable "create_s3_bucket" {
  description = "Whether to create and harden a new S3 bucket for CUR 2.0 exports."
  type        = bool
  default     = true
}

variable "s3_bucket_region" {
  description = "Optional AWS region override for the CUR 2.0 S3 bucket."
  type        = string
  default     = null
}

variable "tags" {
  description = "Tags to apply to the created AWS resources."
  type        = map(string)
  default     = {}
}

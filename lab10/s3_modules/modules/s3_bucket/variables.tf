# modules/s3_bucket/variables.tf

variable "bucket_name_prefix" {
  description = "Prefix for the S3 bucket name"
  type        = string
}

variable "region" {
  description = "AWS region of the bucket"
  type        = string
}

variable "random_suffix" {
  description = "Random suffix for a unique bucket name"
  type        = string
}

variable "lifecycle_days" {
  description = "Number of days before objects are moved to another storage class"
  type        = number
  default     = 90
}

variable "lifecycle_storage_class" {
  description = "Storage class for the lifecycle transition"
  type        = string
  default     = "GLACIER"
}

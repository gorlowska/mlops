# variables.tf

variable "regions" {
  description = "Regions where the buckets are created"
  type        = list(string)
  default     = ["us-east-1", "us-west-2"]
}

variable "bucket_name_prefix" {
  description = "Common prefix of all bucket names"
  type        = string
  default     = "multi-region-bucket"
}

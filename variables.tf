variable "cache_ttl" {
  description = "API cache TTL in seconds"
  type        = number
  default     = 300
}

variable "environment" {
  description = "Environment name for tagging"
  type        = string
  default     = "dev"
}

variable "project_name" {
  description = "Project name for resource naming"
  type        = string
  default     = "appsync-dashboard"
}

variable "appsync_log_level" {
  description = "AppSync logging level"
  type        = string
  default     = "ALL"
}

variable "cache_type" {
  description = "AppSync API cache type"
  type        = string
  default     = "SMALL"
}

variable "kms_key_deletion_window" {
  description = "KMS key deletion window in days"
  type        = number
  default     = 7
}

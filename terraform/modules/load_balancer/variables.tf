variable "project_id" {
  type = string
}

variable "region" {
  type = string
}

variable "name" {
  description = "Prefix for all LB resources."
  type        = string
}

variable "cloud_run_service" {
  type = string
}

variable "static_bucket_name" {
  type = string
}

variable "domain" {
  description = "Enables HTTPS with a managed certificate. Null = HTTP only."
  type        = string
  default     = null
}

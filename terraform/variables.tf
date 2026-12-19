variable "project_id" {
  type = string
}

variable "region" {
  type    = string
  default = "europe-west1"
}

variable "app_name" {
  type    = string
  default = "devops-app"
}

variable "environment" {
  type = string

  validation {
    condition     = contains(["dev", "prod"], var.environment)
    error_message = "environment must be dev or prod."
  }
}

# --- Images, set by CI with the git SHA tag ---

variable "php_image" {
  type = string
}

variable "nginx_image" {
  type = string
}

# --- Database ---

variable "db_name" {
  type    = string
  default = "app"
}

variable "db_user" {
  type    = string
  default = "app"
}

variable "db_password" {
  description = "Pass with TF_VAR_db_password, never in a tfvars file."
  type        = string
  sensitive   = true
}

variable "db_tier" {
  type = string
}

variable "db_availability_type" {
  type    = string
  default = "ZONAL"
}

# --- Storage / LB ---

variable "static_bucket_name" {
  type = string
}

variable "domain" {
  description = "Set to enable HTTPS. Point its DNS A record to the LB IP."
  type        = string
  default     = null
}

# --- Cloud Run ---

variable "min_instances" {
  type    = number
  default = 0
}

variable "max_instances" {
  type    = number
  default = 3
}

variable "deletion_protection" {
  type    = bool
  default = true
}

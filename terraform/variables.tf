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

# set by CI, tagged with the commit sha

variable "php_image" {
  type = string
}

variable "nginx_image" {
  type = string
}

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

variable "static_bucket_name" {
  description = "Defaults to <project>-<app>-<env>-static."
  type        = string
  default     = null
}

variable "domain" {
  description = "Set to enable HTTPS. Point its DNS A record to the LB IP."
  type        = string
  default     = null
}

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

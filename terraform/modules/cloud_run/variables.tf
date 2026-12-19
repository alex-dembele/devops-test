variable "project_id" {
  type = string
}

variable "region" {
  type = string
}

variable "name" {
  type = string
}

variable "php_image" {
  type = string
}

variable "nginx_image" {
  type = string
}

variable "service_account_email" {
  description = "Runtime identity of the service."
  type        = string
}

variable "cloud_sql_connection_name" {
  type = string
}

variable "env" {
  description = "Plain env vars for php-fpm."
  type        = map(string)
  default     = {}
}

variable "secret_env" {
  description = "Env var name => Secret Manager secret id."
  type        = map(string)
  default     = {}
}

variable "ingress" {
  # Only the load balancer can reach the service.
  type    = string
  default = "INGRESS_TRAFFIC_INTERNAL_LOAD_BALANCER"
}

variable "allow_public_access" {
  type    = bool
  default = true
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

variable "labels" {
  type    = map(string)
  default = {}
}

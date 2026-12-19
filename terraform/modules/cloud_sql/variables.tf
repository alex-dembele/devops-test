variable "project_id" {
  type = string
}

variable "region" {
  type = string
}

variable "instance_name" {
  type = string
}

variable "database_version" {
  type    = string
  default = "MYSQL_8_4"
}

variable "tier" {
  description = "Machine type, e.g. db-f1-micro or db-custom-2-7680."
  type        = string
}

variable "availability_type" {
  type    = string
  default = "ZONAL"

  validation {
    condition     = contains(["ZONAL", "REGIONAL"], var.availability_type)
    error_message = "Use ZONAL or REGIONAL."
  }
}

variable "disk_size_gb" {
  type    = number
  default = 10
}

variable "backup_retention_count" {
  type    = number
  default = 7
}

variable "deletion_protection" {
  type    = bool
  default = true
}

variable "db_name" {
  type = string
}

variable "db_user" {
  type = string
}

variable "db_password" {
  type      = string
  sensitive = true
}

variable "labels" {
  type    = map(string)
  default = {}
}

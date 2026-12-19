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

variable "environments" {
  type    = list(string)
  default = ["dev", "prod"]
}

variable "github_repository" {
  description = "owner/repo allowed to deploy."
  type        = string
}

variable "create_project" {
  type    = bool
  default = false
}

variable "billing_account" {
  type    = string
  default = null
}

variable "org_id" {
  type    = string
  default = null
}

variable "folder_id" {
  type    = string
  default = null
}

# Scoped roles, no Owner/Editor.
variable "ci_roles" {
  type = list(string)
  default = [
    "roles/run.admin",
    "roles/artifactregistry.writer",
    "roles/cloudsql.admin",
    "roles/storage.admin",
    "roles/compute.loadBalancerAdmin",
    "roles/secretmanager.admin",
    "roles/cloudbuild.builds.editor",
    "roles/serviceusage.serviceUsageConsumer",
    "roles/logging.viewer",
  ]
}

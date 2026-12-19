variable "project_id" {
  type = string
}

variable "create_project" {
  description = "Create the project. False = use an existing one."
  type        = bool
  default     = false
}

variable "billing_account" {
  description = "Required when create_project = true."
  type        = string
  default     = null
}

variable "org_id" {
  type    = string
  default = null
}

variable "folder_id" {
  type    = string
  default = null
}

variable "apis" {
  type = list(string)
  default = [
    "run.googleapis.com",
    "sqladmin.googleapis.com",
    "compute.googleapis.com",
    "artifactregistry.googleapis.com",
    "cloudbuild.googleapis.com",
    "secretmanager.googleapis.com",
    "iam.googleapis.com",
    "iamcredentials.googleapis.com",
    "sts.googleapis.com",
    "storage.googleapis.com",
    "cloudresourcemanager.googleapis.com",
  ]
}

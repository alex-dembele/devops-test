# Optional project creation + required APIs.
# https://cloud.google.com/resource-manager/docs/creating-managing-projects

resource "google_project" "this" {
  count = var.create_project ? 1 : 0

  project_id      = var.project_id
  name            = var.project_id
  billing_account = var.billing_account
  org_id          = var.folder_id == null ? var.org_id : null
  folder_id       = var.folder_id
  deletion_policy = "PREVENT"
}

locals {
  project_id = var.create_project ? google_project.this[0].project_id : var.project_id
}

# https://cloud.google.com/service-usage/docs/enable-disable
resource "google_project_service" "apis" {
  for_each = toset(var.apis)

  project            = local.project_id
  service            = each.value
  disable_on_destroy = false
}

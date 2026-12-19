# One-time setup, run by an admin with local state.
# Creates what the main stack and CI need before they can run.

module "project" {
  source = "../modules/project"

  project_id      = var.project_id
  create_project  = var.create_project
  billing_account = var.billing_account
  org_id          = var.org_id
  folder_id       = var.folder_id
}

locals {
  project_id = module.project.project_id
}

# Remote state bucket for the main stack.
# https://developer.hashicorp.com/terraform/language/backend/gcs
resource "google_storage_bucket" "tfstate" {
  project                     = local.project_id
  name                        = "${local.project_id}-tfstate"
  location                    = var.region
  uniform_bucket_level_access = true
  public_access_prevention    = "enforced"

  versioning {
    enabled = true
  }
}

# Docker images. GCR is shut down, Artifact Registry replaces it.
# https://cloud.google.com/artifact-registry/docs/transition/transition-from-gcr
resource "google_artifact_registry_repository" "images" {
  project       = local.project_id
  location      = var.region
  repository_id = var.app_name
  format        = "DOCKER"

  cleanup_policies {
    id     = "keep-last-20"
    action = "KEEP"
    most_recent_versions {
      keep_count = 20
    }
  }
}

# --- Runtime identity, one per environment ---

resource "google_service_account" "runtime" {
  for_each = toset(var.environments)

  project      = local.project_id
  account_id   = "${var.app_name}-run-${each.key}"
  display_name = "Cloud Run runtime (${each.key})"
}

resource "google_project_iam_member" "runtime_sql" {
  for_each = google_service_account.runtime

  project = local.project_id
  role    = "roles/cloudsql.client"
  member  = "serviceAccount:${each.value.email}"
}

# --- CI identity: GitHub Actions via Workload Identity Federation ---
# No JSON key is ever created.
# https://cloud.google.com/iam/docs/workload-identity-federation-with-deployment-pipelines

resource "google_service_account" "ci" {
  project      = local.project_id
  account_id   = "${var.app_name}-ci"
  display_name = "GitHub Actions deployer"
}

resource "google_project_iam_member" "ci" {
  for_each = toset(var.ci_roles)

  project = local.project_id
  role    = each.value
  member  = "serviceAccount:${google_service_account.ci.email}"
}

# CI deploys Cloud Run with the runtime SAs, so it must be able to act as them.
resource "google_service_account_iam_member" "ci_act_as_runtime" {
  for_each = google_service_account.runtime

  service_account_id = each.value.name
  role               = "roles/iam.serviceAccountUser"
  member             = "serviceAccount:${google_service_account.ci.email}"
}

resource "google_iam_workload_identity_pool" "github" {
  project                   = local.project_id
  workload_identity_pool_id = "github"
  display_name              = "GitHub Actions"
}

resource "google_iam_workload_identity_pool_provider" "github" {
  project                            = local.project_id
  workload_identity_pool_id          = google_iam_workload_identity_pool.github.workload_identity_pool_id
  workload_identity_pool_provider_id = "github-oidc"

  attribute_mapping = {
    "google.subject"       = "assertion.sub"
    "attribute.repository" = "assertion.repository"
    "attribute.ref"        = "assertion.ref"
  }

  # Only this repo can get tokens.
  attribute_condition = "assertion.repository == \"${var.github_repository}\""

  oidc {
    issuer_uri = "https://token.actions.githubusercontent.com"
  }
}

resource "google_service_account_iam_member" "ci_wif" {
  service_account_id = google_service_account.ci.name
  role               = "roles/iam.workloadIdentityUser"
  member             = "principalSet://iam.googleapis.com/${google_iam_workload_identity_pool.github.name}/attribute.repository/${var.github_repository}"
}

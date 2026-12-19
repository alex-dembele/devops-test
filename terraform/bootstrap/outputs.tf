# Copy these into GitHub secrets / variables (see README).

output "tfstate_bucket" {
  value = google_storage_bucket.tfstate.name
}

output "artifact_registry" {
  value = "${var.region}-docker.pkg.dev/${local.project_id}/${google_artifact_registry_repository.images.repository_id}"
}

output "ci_service_account" {
  value = google_service_account.ci.email
}

output "workload_identity_provider" {
  value = google_iam_workload_identity_pool_provider.github.name
}

output "runtime_service_accounts" {
  value = { for env, sa in google_service_account.runtime : env => sa.email }
}

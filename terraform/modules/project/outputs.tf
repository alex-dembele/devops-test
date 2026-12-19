output "project_id" {
  # Depends on the APIs so callers wait for them.
  value      = local.project_id
  depends_on = [google_project_service.apis]
}

output "project_number" {
  value = data.google_project.this.number
}

data "google_project" "this" {
  project_id = local.project_id
  depends_on = [google_project.this]
}

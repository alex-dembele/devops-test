# Main stack, one state per environment:
#   terraform init -backend-config=environments/dev.gcs.tfbackend
#   terraform apply -var-file=environments/dev.tfvars

locals {
  name = "${var.app_name}-${var.environment}"

  labels = {
    app         = var.app_name
    environment = var.environment
    managed_by  = "terraform"
  }

  static_bucket = coalesce(var.static_bucket_name, "${var.project_id}-${local.name}-static")

  # Created by the bootstrap stack.
  runtime_sa = "${var.app_name}-run-${var.environment}@${var.project_id}.iam.gserviceaccount.com"
}

module "database" {
  source = "./modules/cloud_sql"

  project_id          = var.project_id
  region              = var.region
  instance_name       = "${local.name}-mysql"
  tier                = var.db_tier
  availability_type   = var.db_availability_type
  deletion_protection = var.deletion_protection
  db_name             = var.db_name
  db_user             = var.db_user
  db_password         = var.db_password
  labels              = local.labels
}

module "static" {
  source = "./modules/static_bucket"

  project_id    = var.project_id
  name          = local.static_bucket
  location      = var.region
  force_destroy = !var.deletion_protection
  labels        = local.labels
}

# DB password lives in Secret Manager, Cloud Run reads it at startup.
# https://cloud.google.com/run/docs/configuring/services/secrets
resource "google_secret_manager_secret" "db_password" {
  project   = var.project_id
  secret_id = "${local.name}-db-password"
  labels    = local.labels

  replication {
    auto {}
  }
}

resource "google_secret_manager_secret_version" "db_password" {
  secret      = google_secret_manager_secret.db_password.id
  secret_data = var.db_password
}

resource "google_secret_manager_secret_iam_member" "runtime" {
  project   = var.project_id
  secret_id = google_secret_manager_secret.db_password.secret_id
  role      = "roles/secretmanager.secretAccessor"
  member    = "serviceAccount:${local.runtime_sa}"
}

module "app" {
  source = "./modules/cloud_run"

  project_id                = var.project_id
  region                    = var.region
  name                      = local.name
  php_image                 = var.php_image
  nginx_image               = var.nginx_image
  service_account_email     = local.runtime_sa
  cloud_sql_connection_name = module.database.connection_name
  min_instances             = var.min_instances
  max_instances             = var.max_instances
  deletion_protection       = var.deletion_protection
  labels                    = local.labels

  env = {
    APP_ENV   = var.environment
    DB_NAME   = module.database.db_name
    DB_USER   = module.database.db_user
    DB_SOCKET = "/cloudsql/${module.database.connection_name}"
  }

  secret_env = {
    DB_PASSWORD = google_secret_manager_secret.db_password.secret_id
  }

  depends_on = [
    google_secret_manager_secret_iam_member.runtime,
    google_secret_manager_secret_version.db_password,
  ]
}

module "lb" {
  source = "./modules/load_balancer"

  project_id         = var.project_id
  region             = var.region
  name               = local.name
  cloud_run_service  = module.app.name
  static_bucket_name = module.static.name
  domain             = var.domain
}

# Cloud SQL for MySQL, reusable across environments.
# https://cloud.google.com/sql/docs/mysql/create-instance

resource "google_sql_database_instance" "this" {
  project             = var.project_id
  name                = var.instance_name
  region              = var.region
  database_version    = var.database_version
  deletion_protection = var.deletion_protection

  settings {
    edition           = "ENTERPRISE"
    tier              = var.tier
    availability_type = var.availability_type # REGIONAL = HA failover
    disk_autoresize   = true
    disk_size         = var.disk_size_gb

    # https://cloud.google.com/sql/docs/mysql/backup-recovery/backups
    backup_configuration {
      enabled            = true
      binary_log_enabled = true # needed for point-in-time recovery
      start_time         = "02:00"
      backup_retention_settings {
        retained_backups = var.backup_retention_count
      }
      transaction_log_retention_days = 7
    }

    # Public IP but no authorized networks: only the Cloud SQL connector
    # (IAM + mTLS) can connect. See README for the private IP option.
    # https://cloud.google.com/sql/docs/mysql/connect-run
    ip_configuration {
      ipv4_enabled = true
      ssl_mode     = "ENCRYPTED_ONLY"
    }

    maintenance_window {
      day  = 7
      hour = 3
    }

    insights_config {
      query_insights_enabled = true
    }

    user_labels = var.labels
  }
}

resource "google_sql_database" "this" {
  project  = var.project_id
  instance = google_sql_database_instance.this.name
  name     = var.db_name
}

resource "google_sql_user" "this" {
  project  = var.project_id
  instance = google_sql_database_instance.this.name
  name     = var.db_user
  password = var.db_password
}

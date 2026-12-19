# Cloud Run service with two containers sharing localhost:
#   nginx (ingress, :8080) -> php-fpm sidecar (:9000)
# https://cloud.google.com/run/docs/deploying#sidecars

resource "google_cloud_run_v2_service" "this" {
  project             = var.project_id
  name                = var.name
  location            = var.region
  ingress             = var.ingress
  deletion_protection = var.deletion_protection
  labels              = var.labels

  template {
    service_account = var.service_account_email

    scaling {
      min_instance_count = var.min_instances
      max_instance_count = var.max_instances
    }

    # Mounts the Cloud SQL socket at /cloudsql/<connection_name>.
    # https://cloud.google.com/sql/docs/mysql/connect-run
    volumes {
      name = "cloudsql"
      cloud_sql_instance {
        instances = [var.cloud_sql_connection_name]
      }
    }

    containers {
      name       = "nginx"
      image      = var.nginx_image
      depends_on = ["php-fpm"]

      ports {
        container_port = 8080
      }

      resources {
        limits = { cpu = "1", memory = "256Mi" }
      }

      startup_probe {
        http_get {
          path = "/healthz"
        }
      }
    }

    containers {
      name  = "php-fpm"
      image = var.php_image

      resources {
        limits = { cpu = "1", memory = "512Mi" }
      }

      dynamic "env" {
        for_each = var.env
        content {
          name  = env.key
          value = env.value
        }
      }

      # Secrets come from Secret Manager, never plain env.
      dynamic "env" {
        for_each = var.secret_env
        content {
          name = env.key
          value_source {
            secret_key_ref {
              secret  = env.value
              version = "latest"
            }
          }
        }
      }

      volume_mounts {
        name       = "cloudsql"
        mount_path = "/cloudsql"
      }

      # Sidecars need a probe so nginx waits for them.
      startup_probe {
        tcp_socket {
          port = 9000
        }
      }
    }
  }
}

# Public invoke. Ingress still limits traffic to the load balancer.
resource "google_cloud_run_v2_service_iam_member" "public" {
  count = var.allow_public_access ? 1 : 0

  project  = var.project_id
  location = var.region
  name     = google_cloud_run_v2_service.this.name
  role     = "roles/run.invoker"
  member   = "allUsers"
}

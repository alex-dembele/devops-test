output "lb_ip" {
  description = "Public IP of the app."
  value       = module.lb.ip_address
}

output "app_url" {
  value = var.domain != null ? "https://${var.domain}" : "http://${module.lb.ip_address}"
}

output "cloud_run_service" {
  value = module.app.name
}

output "cloud_run_uri" {
  description = "Not reachable directly, ingress is LB only."
  value       = module.app.uri
}

output "sql_connection_name" {
  value = module.database.connection_name
}

output "static_bucket" {
  value = module.static.name
}

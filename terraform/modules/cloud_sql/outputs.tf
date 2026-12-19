output "instance_name" {
  value = google_sql_database_instance.this.name
}

output "connection_name" {
  description = "project:region:instance, used by the Cloud SQL connector."
  value       = google_sql_database_instance.this.connection_name
}

output "db_name" {
  value = google_sql_database.this.name
}

output "db_user" {
  value = google_sql_user.this.name
}

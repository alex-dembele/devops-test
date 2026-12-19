output "ip_address" {
  value = google_compute_global_address.this.address
}

output "address_name" {
  value = google_compute_global_address.this.name
}

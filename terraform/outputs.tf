# Rhizome Terraform Outputs

output "nebula_instance_name" {
  description = "Name of the NebulaGraph VM"
  value       = google_compute_instance.nebula.name
}

output "nebula_internal_ip" {
  description = "Internal IP of NebulaGraph"
  value       = google_compute_instance.nebula.network_interface[0].network_ip
}

output "nebula_external_ip" {
  description = "External IP of NebulaGraph (if assigned)"
  value       = try(google_compute_instance.nebula.network_interface[0].access_config[0].nat_ip, null)
}

output "nebula_connection_string" {
  description = "Connection string for nebula-console"
  value       = "nebula-console -addr ${google_compute_instance.nebula.network_interface[0].network_ip} -port 9669 -u root -p nebula"
}

output "backup_bucket" {
  description = "GCS bucket for backups"
  value       = google_storage_bucket.nebula_backups.name
}

output "service_account" {
  description = "Service account email"
  value       = google_service_account.nebula.email
}

output "ssh_command" {
  description = "SSH via IAP"
  value       = "gcloud compute ssh ${google_compute_instance.nebula.name} --zone ${var.zone} --tunnel-through-iap"
}

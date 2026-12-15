output "user_data" {
  description = "cloud-config per VM (contains the password only when password login is enabled)."
  value       = local.user_data
  sensitive   = true

  precondition {
    condition     = local.ssh_password_auth ? try(trimspace(var.password) != "", false) : length(var.ssh_public_keys) > 0
    error_message = "Supply a non-empty VM password when SSH password authentication is enabled, or at least one SSH public key for key-only login."
  }
}

output "meta_data" {
  description = "meta-data per VM including network (for the VMware guestinfo datasource)."
  value       = local.meta_data
}

output "network_config" {
  description = "netplan v2 network configuration per VM."
  value       = local.network_config
}

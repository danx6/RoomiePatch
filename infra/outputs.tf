# Values printed after "terraform apply" (or with "terraform output")

output "public_ip" {
  description = "Public IP of the VM (roomiepatch.my points here)"
  value       = azurerm_public_ip.main.ip_address
}

output "ssh_command" {
  description = "Connect to the VM from Windows"
  value       = "ssh -i <path to roomiepatch-server_key.pem> ${var.admin_username}@${azurerm_public_ip.main.ip_address}"
}

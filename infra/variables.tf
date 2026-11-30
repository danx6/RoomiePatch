# Values used by the other files. Defaults match what already exists in Azure.
# Your own values go in terraform.tfvars (git-ignored); see terraform.tfvars.example.

variable "subscription_id" {
  description = "Azure subscription that holds the RoomiePatch resources"
  type        = string
}

variable "resource_group_name" {
  description = "Resource group created together with the VM in the Azure portal"
  type        = string
  default     = "roomiepatch-server_group"
}

variable "location" {
  description = "Azure region"
  type        = string
  default     = "malaysiawest"
}

variable "vm_name" {
  description = "Name of the Ubuntu VM"
  type        = string
  default     = "roomiepatch-server"
}

variable "vm_size" {
  description = "VM size (CPU and memory). Changing it restarts the VM."
  type        = string
  default     = "Standard_B2als_v2"
}

variable "admin_username" {
  description = "Linux user for SSH"
  type        = string
  default     = "azureuser"
}

# A public key is safe to share; the private half stays in roomiepatch-server_key.pem on your PC.
variable "admin_ssh_public_key" {
  description = "Public SSH key installed on the VM when it was created"
  type        = string
  default     = "ssh-rsa AAAAB3NzaC1yc2EAAAADAQABAAABgQDNzOwYQJZgVPeR3dlOq9XB2wj30YHNTOWzNiZyABLmXFikeJkb5psC9+QUJgIMK4bNxG10jaxU73D+E+zPWgtZDxaX79LB2op199gLWDedkFfxT3OIqdRgSpVYHTAPZUs4EvUHubeRFGlEphNVjqDSxr7fkd4YMCrqadd6aMOKHgcN1c83aPSig0hPR5r4ZQf/6y5Tkm2N+Gb7pWYgOkxNxtg/sYAw1b3V6mVBULaXOlcQxuE00NtF5YIJraCvKqlJFGo72QRQDPIwbWaM9fywb2vlkpzH0Jm0qWgx5zmxr9bjhTqiE6PC9ij8n/gnpIaWPe5VbyNutEkQhO7exM6wDo3fZ8uNl1BRSEfMDLsptSEBtzIEqaYGTlNl7UFZs60l3iut32lfl5Px75xd1dFZfOU9cp23+IPGuvADFhngDXMugWeOkQfVsfv2E1CozbTCGRK7YjkkV0lqv1bV69buEVU0qq2X71WpljH7Pd1N67TkjaD7F3vGKrSAhLTbxFU= generated-by-azure"
}

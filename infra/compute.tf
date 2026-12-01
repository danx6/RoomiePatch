# The Ubuntu 24.04 VM that runs RoomiePatch (Docker is installed on it separately, over SSH).
#
# Careful: Azure cannot change some VM settings in place. If the image, zone, admin user,
# SSH key, disk name or security settings below differ from Azure, "terraform plan" says
# "must be replaced" (= delete and recreate the VM). Never apply a plan that says that.
# prevent_destroy makes Terraform stop with an error before such a plan can run.

resource "azurerm_linux_virtual_machine" "main" {
  name                = var.vm_name
  computer_name       = var.vm_name
  resource_group_name = azurerm_resource_group.main.name
  location            = azurerm_resource_group.main.location
  zone                = "1"
  size                = var.vm_size

  network_interface_ids = [azurerm_network_interface.main.id]

  # SSH key login only (no passwords). This is the public half of roomiepatch-server_key.pem.
  admin_username                  = var.admin_username
  disable_password_authentication = true
  admin_ssh_key {
    username   = var.admin_username
    public_key = var.admin_ssh_public_key
  }

  # 30 GB Premium SSD, created by Azure together with the VM
  os_disk {
    name                 = "roomiepatch-server_OsDisk_1_0c54a3360d334c63a37e82b54e0321fa"
    caching              = "ReadWrite"
    storage_account_type = "Premium_LRS"
    disk_size_gb         = 30
  }

  # Ubuntu Server 24.04 LTS from Canonical
  source_image_reference {
    publisher = "canonical"
    offer     = "ubuntu-24_04-lts"
    sku       = "server"
    version   = "latest"
  }

  # System-assigned managed identity (enabled in the portal, Dec 2026). The VM uses it to
  # reach Blob Storage without keys (see storage.tf). Removing this block would delete the
  # identity and break that access, so it must stay.
  identity {
    type = "SystemAssigned"
  }

  # Trusted Launch security (chosen when the VM was created)
  secure_boot_enabled = true
  vtpm_enabled        = true

  # Boot diagnostics with Azure-managed storage (lets you see the boot screen in the portal)
  boot_diagnostics {}

  # Optional features, both off (as Azure reports them)
  additional_capabilities {
    hibernation_enabled = false
    ultra_ssd_enabled   = false
  }

  lifecycle {
    prevent_destroy = true
  }
}

# Azure Database for PostgreSQL Flexible Server (created in the Azure portal, Dec 2026, then imported).
# Private access only: it has no public endpoint and lives in snet-postgresql. The VM finds it
# through the private DNS zone below (roomiepatch-db.postgres.database.azure.com -> 172.16.1.4).
#
# The admin password is NOT stored in these files or in Terraform's state by us:
# "ignore_changes" tells Terraform never to set or compare it. Manage it in the Azure portal.

resource "azurerm_private_dns_zone" "postgresql" {
  name                = "roomiepatch-db.private.postgres.database.azure.com"
  resource_group_name = azurerm_resource_group.main.name

  lifecycle {
    prevent_destroy = true
  }
}

# Lets machines in vnet-malaysiawest-1 (the VM) resolve the database's private address
resource "azurerm_private_dns_zone_virtual_network_link" "postgresql" {
  name                  = "ql25cntgtgyzg" # name chosen by the Azure portal
  resource_group_name   = azurerm_resource_group.main.name
  private_dns_zone_name = azurerm_private_dns_zone.postgresql.name
  virtual_network_id    = azurerm_virtual_network.main.id
  registration_enabled  = false

  lifecycle {
    prevent_destroy = true
  }
}

resource "azurerm_postgresql_flexible_server" "main" {
  name                = "roomiepatch-db"
  resource_group_name = azurerm_resource_group.main.name
  location            = azurerm_resource_group.main.location
  zone                = "2"

  version           = "18"
  sku_name          = "B_Standard_B1ms" # Burstable, 1 vCore, 2 GiB RAM
  storage_mb        = 32768             # 32 GiB
  storage_tier      = "P4"
  auto_grow_enabled = false

  backup_retention_days        = 7
  geo_redundant_backup_enabled = false

  # Private access only
  delegated_subnet_id           = azurerm_subnet.postgresql.id
  private_dns_zone_id           = azurerm_private_dns_zone.postgresql.id
  public_network_access_enabled = false

  administrator_login = "rpadmin"
  authentication {
    password_auth_enabled         = true
    active_directory_auth_enabled = false
  }

  depends_on = [azurerm_private_dns_zone_virtual_network_link.postgresql]

  lifecycle {
    prevent_destroy = true
    # Never manage the admin password from Terraform (keeps it out of files and plans)
    ignore_changes = [administrator_password]
  }
}

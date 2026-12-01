# Azure Blob Storage for uploaded images (created in the Azure portal, Dec 2026, then imported).
# The VM reads and writes blobs with its managed identity (role assignment below), not with keys.
# Settings below match what exists in Azure; changing security settings is a separate decision.

resource "azurerm_storage_account" "main" {
  name                     = "roomiepatchstorage"
  resource_group_name      = azurerm_resource_group.main.name
  location                 = azurerm_resource_group.main.location
  account_kind             = "StorageV2"
  account_tier             = "Standard"
  account_replication_type = "LRS"
  access_tier              = "Hot"

  https_traffic_only_enabled       = true
  min_tls_version                  = "TLS1_2"
  allow_nested_items_to_be_public  = false # no anonymous access to any container
  cross_tenant_replication_enabled = false
  shared_access_key_enabled        = true # as in Azure today
  public_network_access_enabled    = true # as in Azure today

  blob_properties {
    # Deleted blobs and containers can be restored for 7 days
    delete_retention_policy {
      days = 7
    }
    container_delete_retention_policy {
      days = 7
    }
  }

  share_properties {
    retention_policy {
      days = 7
    }
  }

  lifecycle {
    prevent_destroy = true
  }
}

resource "azurerm_storage_container" "uploads" {
  name                  = "uploads"
  storage_account_id    = azurerm_storage_account.main.id
  container_access_type = "private"

  lifecycle {
    prevent_destroy = true
  }
}

# The VM's managed identity may read, write and delete blobs in this storage account
resource "azurerm_role_assignment" "vm_blob_contributor" {
  scope                = azurerm_storage_account.main.id
  role_definition_name = "Storage Blob Data Contributor"
  principal_id         = azurerm_linux_virtual_machine.main.identity[0].principal_id
  principal_type       = "ServicePrincipal"
}

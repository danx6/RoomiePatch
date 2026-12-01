# "Adopt" resources that already exist in Azure (created in the Azure portal).
# An import block only records "this Azure object = this resource in my files" in the
# Terraform state. It does not create, change or delete anything in Azure.
# After the import has been applied once, these blocks can be deleted.

locals {
  rg_id = "/subscriptions/${var.subscription_id}/resourceGroups/${var.resource_group_name}"
}

import {
  to = azurerm_resource_group.main
  id = local.rg_id
}

import {
  to = azurerm_virtual_network.main
  id = "${local.rg_id}/providers/Microsoft.Network/virtualNetworks/vnet-malaysiawest-1"
}

import {
  to = azurerm_subnet.main
  id = "${local.rg_id}/providers/Microsoft.Network/virtualNetworks/vnet-malaysiawest-1/subnets/snet-malaysiawest-1"
}

import {
  to = azurerm_network_security_group.main
  id = "${local.rg_id}/providers/Microsoft.Network/networkSecurityGroups/roomiepatch-server-nsg"
}

import {
  to = azurerm_public_ip.main
  id = "${local.rg_id}/providers/Microsoft.Network/publicIPAddresses/roomiepatch-server-ip"
}

import {
  to = azurerm_network_interface.main
  id = "${local.rg_id}/providers/Microsoft.Network/networkInterfaces/roomiepatch-server328"
}

# The link between the network card and the firewall rules (NSG). Its ID is "NIC id|NSG id".
import {
  to = azurerm_network_interface_security_group_association.main
  id = "${local.rg_id}/providers/Microsoft.Network/networkInterfaces/roomiepatch-server328|${local.rg_id}/providers/Microsoft.Network/networkSecurityGroups/roomiepatch-server-nsg"
}

import {
  to = azurerm_linux_virtual_machine.main
  id = "${local.rg_id}/providers/Microsoft.Compute/virtualMachines/roomiepatch-server"
}

# ---------------------------------------------------------------------------------------
# Second adoption (Dec 2026): resources created by hand in the Azure portal for the move
# to Azure Database for PostgreSQL and Blob Storage.
# ---------------------------------------------------------------------------------------

import {
  to = azurerm_subnet.postgresql
  id = "${local.rg_id}/providers/Microsoft.Network/virtualNetworks/vnet-malaysiawest-1/subnets/snet-postgresql"
}

import {
  to = azurerm_private_dns_zone.postgresql
  id = "${local.rg_id}/providers/Microsoft.Network/privateDnsZones/roomiepatch-db.private.postgres.database.azure.com"
}

import {
  to = azurerm_private_dns_zone_virtual_network_link.postgresql
  id = "${local.rg_id}/providers/Microsoft.Network/privateDnsZones/roomiepatch-db.private.postgres.database.azure.com/virtualNetworkLinks/ql25cntgtgyzg"
}

import {
  to = azurerm_postgresql_flexible_server.main
  id = "${local.rg_id}/providers/Microsoft.DBforPostgreSQL/flexibleServers/roomiepatch-db"
}

import {
  to = azurerm_storage_account.main
  id = "${local.rg_id}/providers/Microsoft.Storage/storageAccounts/roomiepatchstorage"
}

import {
  to = azurerm_storage_container.uploads
  id = "${local.rg_id}/providers/Microsoft.Storage/storageAccounts/roomiepatchstorage/blobServices/default/containers/uploads"
}

# "Storage Blob Data Contributor" for the VM's managed identity on the storage account
import {
  to = azurerm_role_assignment.vm_blob_contributor
  id = "${local.rg_id}/providers/Microsoft.Storage/storageAccounts/roomiepatchstorage/providers/Microsoft.Authorization/roleAssignments/1a92d243-5361-4586-af7c-539c95005fb6"
}

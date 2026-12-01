# Resource group and networking for the RoomiePatch VM.
# All of these were created in the Azure portal together with the VM and then imported
# (see imports.tf). Names and settings below match what already exists in Azure.
#
# prevent_destroy: Terraform refuses any plan that would delete the resource, so a mistake
# in these files can never remove the live server's network or its public IP.

resource "azurerm_resource_group" "main" {
  name     = var.resource_group_name
  location = var.location

  lifecycle {
    prevent_destroy = true
  }
}

# Private network for the VM: 172.16.0.0/16, with one subnet 172.16.0.0/24
resource "azurerm_virtual_network" "main" {
  name                = "vnet-malaysiawest-1"
  location            = azurerm_resource_group.main.location
  resource_group_name = azurerm_resource_group.main.name
  address_space       = ["172.16.0.0/16"]

  lifecycle {
    prevent_destroy = true
  }
}

resource "azurerm_subnet" "main" {
  name                 = "snet-malaysiawest-1"
  resource_group_name  = azurerm_resource_group.main.name
  virtual_network_name = azurerm_virtual_network.main.name
  address_prefixes     = ["172.16.0.0/24"]

  lifecycle {
    prevent_destroy = true
  }
}

# Subnet for Azure Database for PostgreSQL (private access). Delegated to the PostgreSQL
# service, which places the database server's private IP (172.16.1.4) here.
resource "azurerm_subnet" "postgresql" {
  name                            = "snet-postgresql"
  resource_group_name             = azurerm_resource_group.main.name
  virtual_network_name            = azurerm_virtual_network.main.name
  address_prefixes                = ["172.16.1.0/24"]
  default_outbound_access_enabled = false
  service_endpoints               = ["Microsoft.Storage"]

  delegation {
    name = "Microsoft.DBforPostgreSQL/flexibleServers"
    service_delegation {
      name    = "Microsoft.DBforPostgreSQL/flexibleServers"
      actions = ["Microsoft.Network/virtualNetworks/subnets/join/action"]
    }
  }

  lifecycle {
    prevent_destroy = true
  }
}

# Firewall rules (NSG): which ports the internet may reach on the VM
resource "azurerm_network_security_group" "main" {
  name                = "roomiepatch-server-nsg"
  location            = azurerm_resource_group.main.location
  resource_group_name = azurerm_resource_group.main.name

  security_rule {
    name                       = "HTTP"
    priority                   = 300
    direction                  = "Inbound"
    access                     = "Allow"
    protocol                   = "Tcp"
    source_port_range          = "*"
    destination_port_range     = "80"
    source_address_prefix      = "*"
    destination_address_prefix = "*"
  }

  security_rule {
    name                       = "HTTPS"
    priority                   = 320
    direction                  = "Inbound"
    access                     = "Allow"
    protocol                   = "Tcp"
    source_port_range          = "*"
    destination_port_range     = "443"
    source_address_prefix      = "*"
    destination_address_prefix = "*"
  }

  security_rule {
    name                       = "SSH"
    priority                   = 340
    direction                  = "Inbound"
    access                     = "Allow"
    protocol                   = "Tcp"
    source_port_range          = "*"
    destination_port_range     = "22"
    source_address_prefix      = "*"
    destination_address_prefix = "*"
  }

  lifecycle {
    prevent_destroy = true
  }
}

# Static public IP 172.197.176.10 (the domain roomiepatch.my points here)
resource "azurerm_public_ip" "main" {
  name                = "roomiepatch-server-ip"
  location            = azurerm_resource_group.main.location
  resource_group_name = azurerm_resource_group.main.name
  allocation_method   = "Static"
  sku                 = "Standard"
  zones               = ["1"]

  lifecycle {
    prevent_destroy = true # a new IP would break the domain's DNS record
  }
}

# The VM's network card: private IP in the subnet + the public IP above
resource "azurerm_network_interface" "main" {
  name                = "roomiepatch-server328"
  location            = azurerm_resource_group.main.location
  resource_group_name = azurerm_resource_group.main.name

  ip_configuration {
    name                          = "ipconfig1"
    subnet_id                     = azurerm_subnet.main.id
    private_ip_address_allocation = "Dynamic"
    public_ip_address_id          = azurerm_public_ip.main.id
  }

  lifecycle {
    prevent_destroy = true
  }
}

# Apply the firewall rules to the network card
resource "azurerm_network_interface_security_group_association" "main" {
  network_interface_id      = azurerm_network_interface.main.id
  network_security_group_id = azurerm_network_security_group.main.id
}

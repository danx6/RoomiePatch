# How Terraform talks to Azure.
# It uses the account you signed in with "az login", so no passwords are stored here.

provider "azurerm" {
  features {}

  subscription_id = var.subscription_id
}

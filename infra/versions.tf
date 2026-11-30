# Which Terraform and which provider (plugin) versions this project uses.
# "~> 4.0" means any 4.x version, but never 5.0 (major versions can change behaviour).

terraform {
  required_version = ">= 1.5" # 1.5 added "import" blocks

  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 4.0"
    }
  }
}

terraform {
  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 3.0"
    }
  }
}

provider "azurerm" {
  features {}
}

resource "azurerm_resource_group" "rg" {
  name     = "rg-devsecops-demo"
  location = "westeurope"
}

resource "azurerm_storage_account" "storage" {
  #checkov:skip=CKV2_AZURE_1:Demo lab without Azure Key Vault (CMK out of scope)
  #checkov:skip=CKV2_AZURE_33:Demo lab without VNet/Private Endpoint (public access already disabled)
  name                            = "stdevsecopsdemo123"
  resource_group_name             = azurerm_resource_group.rg.name
  location                        = azurerm_resource_group.rg.location
  account_tier                    = "Standard"
  account_replication_type        = "GRS"

  # REMEDIERE: Hardening Storage Account
  https_traffic_only_enabled      = true
  allow_nested_items_to_be_public = false
  public_network_access_enabled   = false
  shared_access_key_enabled       = false
  min_tls_version                 = "TLS1_2"

  blob_properties {
    delete_retention_policy {
      days = 7
    }
  }

  sas_policy {
    expiration_period = "00.01:00:00"
  }

  queue_properties {
    logging {
      delete                = true
      read                  = true
      write                 = true
      version               = "1.0"
      retention_policy_days = 10
    }
  }
}

resource "azurerm_network_security_group" "nsg" {
  name                = "nsg-devsecops-demo"
  location            = azurerm_resource_group.rg.location
  resource_group_name = azurerm_resource_group.rg.name

  # REMEDIERE: RDP restrictionat la IP-ul de management
  security_rule {
    name                       = "Allow-RDP-Admin"
    priority                   = 100
    direction                  = "Inbound"
    access                     = "Allow"
    protocol                   = "Tcp"
    source_port_range          = "*"
    destination_port_range     = "3389"
    source_address_prefix      = "203.0.113.10/32"
    destination_address_prefix = "*"
  }
}

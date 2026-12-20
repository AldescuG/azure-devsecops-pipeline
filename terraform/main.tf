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

# Secret fals de test (pentru a demonstra detectia Gitleaks)
locals {
  fake_api_key = "ghp_1234567890abcdefghijklmnopqrstuvwxyz"
}

resource "azurerm_resource_group" "rg" {
  name     = "rg-devsecops-demo"
  location = "westeurope"
}

resource "azurerm_storage_account" "storage" {
  name                             = "stdevsecopsdemo123"
  resource_group_name              = azurerm_resource_group.rg.name
  location                         = azurerm_resource_group.rg.location
  account_tier                     = "Standard"
  account_replication_type         = "LRS"

  # VULNERABILITATI INTENTIONATE:
  https_traffic_only_enabled       = false
  allow_nested_items_to_be_public  = true
  min_tls_version                  = "TLS1_0"
}

resource "azurerm_network_security_group" "nsg" {
  name                = "nsg-devsecops-demo"
  location            = azurerm_resource_group.rg.location
  resource_group_name = azurerm_resource_group.rg.name

  # VULNERABILITATE INTENTIONATA: RDP deschis la tot internetul
  security_rule {
    name                       = "Allow-RDP-Any"
    priority                   = 100
    direction                  = "Inbound"
    access                     = "Allow"
    protocol                   = "Tcp"
    source_port_range          = "*"
    destination_port_range     = "3389"
    source_address_prefix      = "*"
    destination_address_prefix = "*"
  }
}

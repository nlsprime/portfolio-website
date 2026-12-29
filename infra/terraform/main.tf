provider "azurerm" {
  features {}
  subscription_id = var.subscription_id
}

locals {
  tags = {
    project    = "portfolio"
    managed_by = "terraform"
  }
}

# Resource group: the folder that holds everything for the live site
resource "azurerm_resource_group" "prod" {
  name     = "rg-portfolio-prod"
  location = var.location
  tags     = local.tags
}

# Log Analytics: where the app's logs go, capped so it can't run up a bill
resource "azurerm_log_analytics_workspace" "logs" {
  name                = "log-portfolio-prod"
  location            = azurerm_resource_group.prod.location
  resource_group_name = azurerm_resource_group.prod.name
  sku                 = "PerGB2018"
  retention_in_days   = 30
  daily_quota_gb      = 0.1
  tags                = local.tags
}

# Container Apps environment: the shared "home" that container apps run in
resource "azurerm_container_app_environment" "env" {
  name                       = "cae-portfolio-prod"
  location                   = azurerm_resource_group.prod.location
  resource_group_name        = azurerm_resource_group.prod.name
  log_analytics_workspace_id = azurerm_log_analytics_workspace.logs.id
  tags                       = local.tags
  workload_profile {
    name                  = "Consumption"
    workload_profile_type = "Consumption"
  }
}

# The website itself
resource "azurerm_container_app" "portfolio" {
  name                         = "ca-portfolio"
  container_app_environment_id = azurerm_container_app_environment.env.id
  resource_group_name          = azurerm_resource_group.prod.name
  revision_mode                = "Single"
  workload_profile_name        = "Consumption"
  tags                         = local.tags

  template {
    min_replicas = 0
    max_replicas = 1

    container {
      name   = "portfolio"
      image  = var.image
      cpu    = 0.25
      memory = "0.5Gi"

      liveness_probe {
        transport = "HTTP"
        port      = var.target_port
        path      = var.health_path
      }

      readiness_probe {
        transport = "HTTP"
        port      = var.target_port
        path      = var.health_path
      }
    }
  }

  ingress {
    external_enabled = true
    target_port      = var.target_port

    traffic_weight {
      percentage      = 100
      latest_revision = true
    }
  }

  lifecycle {
    ignore_changes = [
      template[0].container[0].image,
      template[0].container[0].env,
    ]
  }
}

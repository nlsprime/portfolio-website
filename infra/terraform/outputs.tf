output "app_fqdn" {
  description = "Public address of the container app"
  value       = azurerm_container_app.portfolio.ingress[0].fqdn
}

output "app_url" {
  description = "Public URL of the site"
  value       = "https://${azurerm_container_app.portfolio.ingress[0].fqdn}"
}

output "environment_name" {
  description = "Name of the Container Apps environment"
  value       = azurerm_container_app_environment.env.name
}

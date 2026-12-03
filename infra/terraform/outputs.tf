output "frontend_url" {
  description = "Aplicacion web."
  value       = var.encendido ? "https://${one(railway_service_domain.frontend[*].domain)}" : "apagado"
}

output "backend_url" {
  description = "API REST."
  value       = var.encendido ? "https://${one(railway_service_domain.backend[*].domain)}" : "apagado"
}

output "grafana_url" {
  description = "Tablero de monitoreo (usuario admin)."
  value       = var.encendido ? "https://${one(railway_service_domain.grafana[*].domain)}" : "apagado"
}

output "grafana_admin_password" {
  description = "Contrasena de Grafana. Verla con: terraform output -raw grafana_admin_password"
  value       = random_password.grafana.result
  sensitive   = true
}

output "proyecto_id" {
  value = railway_project.gestor.id
}

output "estado" {
  description = "Si los servicios existen (y consumen) o estan apagados."
  value       = var.encendido ? "encendido: 5 servicios en Railway" : "apagado: servicios sin despliegue ni dominio, sin costo de computo"
}

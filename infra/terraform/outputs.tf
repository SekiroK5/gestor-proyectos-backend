output "frontend_url" {
  description = "Aplicacion web."
  value       = "https://${railway_service_domain.frontend.domain}"
}

output "backend_url" {
  description = "API REST."
  value       = "https://${railway_service_domain.backend.domain}"
}

output "grafana_url" {
  description = "Tablero de monitoreo (usuario admin)."
  value       = "https://${railway_service_domain.grafana.domain}"
}

output "grafana_admin_password" {
  description = "Contrasena de Grafana. Verla con: terraform output -raw grafana_admin_password"
  value       = random_password.grafana.result
  sensitive   = true
}

output "proyecto_id" {
  value = railway_project.gestor.id
}

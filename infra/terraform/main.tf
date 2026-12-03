# Infraestructura como Codigo del Gestor de Proyectos en Railway.
# Crea el proyecto completo: base de datos, backend, frontend y monitoreo (Prometheus + Grafana),
# con sus variables de entorno, volumen, contrasenas aleatorias y dominios publicos.
# Cada servicio se construye desde su Dockerfile en GitHub y se redespliega en cada push a la rama "main".

locals {
  entorno = railway_project.gestor.default_environment.id

  # Nombres de servicio = nombres DNS en la red privada de Railway (<nombre>.railway.internal).
  db         = "gestor-db"
  backend    = "gestor-backend"
  frontend   = "gestor-frontend"
  prometheus = "gestor-prometheus"
  grafana    = "gestor-grafana"
}

# ---------------------------------------------------------------- credenciales generadas
resource "random_password" "db" {
  length  = 32
  special = false
}

resource "random_password" "grafana" {
  length  = 24
  special = false
}

# ---------------------------------------------------------------- proyecto
resource "railway_project" "gestor" {
  name         = var.nombre_proyecto
  description  = "Gestor de Proyectos: circuito DevOps con IaC (Terraform), despliegue cloud y monitoreo."
  private      = true
  workspace_id = var.workspace_id
}

# ---------------------------------------------------------------- base de datos
resource "railway_service" "db" {
  name               = local.db
  project_id         = railway_project.gestor.id
  source_repo        = var.repo_backend
  source_repo_branch = var.rama
  root_directory     = "database"
  watch_patterns     = ["database/schema.sql", "database/datos.sql", "database/Dockerfile"]
  regions            = [{ region = var.region, num_replicas = 1 }]

  volume = {
    name       = "gestor-db-datos"
    mount_path = "/var/lib/postgresql/data"
  }
}

resource "railway_variable_collection" "db" {
  environment_id = local.entorno
  service_id     = railway_service.db.id
  variables = [
    { name = "POSTGRES_DB", value = "dbgestor" },
    { name = "POSTGRES_USER", value = "gestor" },
    { name = "POSTGRES_PASSWORD", value = random_password.db.result },
  ]
}

# ---------------------------------------------------------------- backend (API REST)
resource "railway_service" "backend" {
  name               = local.backend
  project_id         = railway_project.gestor.id
  source_repo        = var.repo_backend
  source_repo_branch = var.rama
  watch_patterns     = ["src/main/**", "pom.xml", "Dockerfile"]
  regions            = [{ region = var.region, num_replicas = 1 }]
}

resource "railway_variable_collection" "backend" {
  environment_id = local.entorno
  service_id     = railway_service.backend.id
  variables = [
    # Variables de referencia de Railway: se resuelven al desplegar y el lienzo dibuja la conexion backend -> BD.
    { name = "DB_URL", value = "jdbc:postgresql://$${{${local.db}.RAILWAY_PRIVATE_DOMAIN}}:5432/$${{${local.db}.POSTGRES_DB}}" },
    { name = "DB_USER", value = "$${{${local.db}.POSTGRES_USER}}" },
    { name = "DB_PASSWORD", value = "$${{${local.db}.POSTGRES_PASSWORD}}" },
    { name = "MANAGEMENT_PORT", value = "9091" },
  ]
}

resource "railway_service_domain" "backend" {
  environment_id = local.entorno
  service_id     = railway_service.backend.id
  subdomain      = "${var.nombre_proyecto}-api"
  target_port    = 8081
}

# ---------------------------------------------------------------- frontend (interfaz web)
resource "railway_service" "frontend" {
  name               = local.frontend
  project_id         = railway_project.gestor.id
  source_repo        = var.repo_frontend
  source_repo_branch = var.rama
  watch_patterns     = ["src/main/**", "pom.xml", "Dockerfile"]
  regions            = [{ region = var.region, num_replicas = 1 }]
}

resource "railway_variable_collection" "frontend" {
  environment_id = local.entorno
  service_id     = railway_service.frontend.id
  variables = [
    { name = "API_URL", value = "http://$${{${local.backend}.RAILWAY_PRIVATE_DOMAIN}}:8081" },
    { name = "MANAGEMENT_PORT", value = "9091" },
  ]
}

resource "railway_service_domain" "frontend" {
  environment_id = local.entorno
  service_id     = railway_service.frontend.id
  subdomain      = var.nombre_proyecto
  target_port    = 8080
}

# ---------------------------------------------------------------- monitoreo: Prometheus (solo red privada)
resource "railway_service" "prometheus" {
  name               = local.prometheus
  project_id         = railway_project.gestor.id
  source_repo        = var.repo_backend
  source_repo_branch = var.rama
  root_directory     = "monitoring/prometheus"
  watch_patterns     = ["monitoring/prometheus/**"]
  regions            = [{ region = var.region, num_replicas = 1 }]
}

# Objetivos que recolecta Prometheus (los mismos de prometheus.yml). Como referencias, Railway dibuja
# en el lienzo las conexiones Prometheus -> backend y Prometheus -> frontend.
resource "railway_variable_collection" "prometheus" {
  environment_id = local.entorno
  service_id     = railway_service.prometheus.id
  variables = [
    { name = "OBJETIVO_BACKEND", value = "$${{${local.backend}.RAILWAY_PRIVATE_DOMAIN}}:9091" },
    { name = "OBJETIVO_FRONTEND", value = "$${{${local.frontend}.RAILWAY_PRIVATE_DOMAIN}}:9091" },
  ]
}

# ---------------------------------------------------------------- monitoreo: Grafana (tablero y alertas)
resource "railway_service" "grafana" {
  name               = local.grafana
  project_id         = railway_project.gestor.id
  source_repo        = var.repo_backend
  source_repo_branch = var.rama
  root_directory     = "monitoring/grafana"
  watch_patterns     = ["monitoring/grafana/**"]
  regions            = [{ region = var.region, num_replicas = 1 }]
}

resource "railway_service_domain" "grafana" {
  environment_id = local.entorno
  service_id     = railway_service.grafana.id
  subdomain      = "${var.nombre_proyecto}-grafana"
  target_port    = 3000
}

resource "railway_variable_collection" "grafana" {
  environment_id = local.entorno
  service_id     = railway_service.grafana.id
  variables = [
    { name = "PROMETHEUS_URL", value = "http://$${{${local.prometheus}.RAILWAY_PRIVATE_DOMAIN}}:9090" },
    { name = "GF_SECURITY_ADMIN_USER", value = "admin" },
    { name = "GF_SECURITY_ADMIN_PASSWORD", value = random_password.grafana.result },
    { name = "GF_SERVER_ROOT_URL", value = "https://$${{RAILWAY_PUBLIC_DOMAIN}}" },
  ]
}

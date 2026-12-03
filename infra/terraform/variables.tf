variable "railway_token" {
  description = "Token de cuenta de Railway (Account Settings > Tokens). Va en secret.auto.tfvars, nunca en git."
  type        = string
  sensitive   = true
}

variable "workspace_id" {
  description = "Workspace de Railway. Solo es obligatorio si el token tiene acceso a varios workspaces."
  type        = string
  default     = null
}

variable "nombre_proyecto" {
  description = "Nombre del proyecto que se crea en Railway."
  type        = string
  default     = "gestor-proyectos-iac"
}

variable "repo_backend" {
  description = "Repositorio de GitHub del backend (incluye database/ y monitoring/)."
  type        = string
  default     = "SekiroK5/gestor-proyectos-backend"
}

variable "repo_frontend" {
  description = "Repositorio de GitHub del frontend."
  type        = string
  default     = "SekiroK5/gestor-proyectos-frontend"
}

variable "rama" {
  description = "Rama que despliega Railway en cada push (despliegue continuo)."
  type        = string
  default     = "main"
}

variable "region" {
  description = "Region de Railway para todos los servicios."
  type        = string
  default     = "us-east4-eqdc4a"
}

variable "encendido" {
  description = "false elimina los 5 servicios para no consumir computo (conserva proyecto y contrasenas); true los recrea."
  type        = bool
  default     = true
}

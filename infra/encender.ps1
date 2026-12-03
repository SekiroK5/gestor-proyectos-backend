# Enciende el Gestor de Proyectos en Railway: recrea los 5 servicios con Terraform desde los Dockerfile de GitHub.
# Railway tarda unos 3 minutos en construir y arrancar; las URLs son siempre las mismas.
$ErrorActionPreference = "Stop"
Set-Location (Join-Path $PSScriptRoot "terraform")
terraform apply -var encendido=true
terraform output

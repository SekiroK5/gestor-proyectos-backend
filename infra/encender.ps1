# Enciende el Gestor de Proyectos en Railway: Terraform devuelve variables y dominios a los 5 servicios y Railway
# los vuelve a construir desde los Dockerfile de GitHub. Tarda unos 3 minutos; las URLs son siempre las mismas.
$ErrorActionPreference = "Stop"
Set-Location (Join-Path $PSScriptRoot "terraform")
terraform apply -var encendido=true
terraform output

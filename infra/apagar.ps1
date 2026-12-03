# Apaga el Gestor de Proyectos en Railway para no consumir computo.
# Elimina los 5 servicios (y el volumen de la BD); conserva el proyecto y las contrasenas generadas.
# Para volver a encenderlo: .\encender.ps1 (unos 3 minutos, mismas URLs; la BD vuelve con datos.sql).
$ErrorActionPreference = "Stop"
Set-Location (Join-Path $PSScriptRoot "terraform")
terraform apply -var encendido=false
terraform output estado

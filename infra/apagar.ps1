# Apaga el Gestor de Proyectos en Railway para no consumir computo.
#  1. Terraform quita variables y dominios (los servicios se conservan: el rol Member no puede eliminarlos).
#  2. Se espera a que terminen los redespliegues que dispara ese cambio.
#  3. railway down retira el despliegue activo de cada servicio: sin despliegue no hay CPU ni memoria que pagar.
# Para volver a encenderlo: .\encender.ps1 (unos 3 minutos, mismas URLs). El volumen de la BD se conserva.
# Requisitos: terraform y la CLI de Railway con sesion iniciada (railway login).
$ErrorActionPreference = "Stop"
$servicios = "gestor-grafana", "gestor-prometheus", "gestor-frontend", "gestor-backend", "gestor-db"
Set-Location (Join-Path $PSScriptRoot "terraform")

terraform apply -var encendido=false
if ($LASTEXITCODE -ne 0) { throw "terraform apply fallo" }
$proyecto = terraform output -raw proyecto_id

function Get-UltimoEstado($svc) {
    $d = railway deployment list --service $svc --project $proyecto --environment production --limit 1 --json | ConvertFrom-Json
    if ($d) { $d[0].status } else { "" }
}

Write-Host "Esperando a que Railway termine los redespliegues..."
$enCurso = "BUILDING", "DEPLOYING", "INITIALIZING", "QUEUED", "WAITING"
for ($i = 0; $i -lt 40; $i++) {
    $pendientes = @($servicios | Where-Object { (Get-UltimoEstado $_) -in $enCurso })
    if ($pendientes.Count -eq 0) { break }
    Start-Sleep 15
}

foreach ($svc in $servicios) {
    railway down --service $svc --project $proyecto --environment production --yes
}
Start-Sleep 10
foreach ($svc in $servicios) { "{0,-18} {1}" -f $svc, (Get-UltimoEstado $svc) }
terraform output estado

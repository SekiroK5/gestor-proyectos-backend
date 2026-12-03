# Infraestructura como Código (Terraform + Railway)

`infra/terraform` crea en Railway el proyecto completo del Gestor de Proyectos:

| Servicio | Origen (Dockerfile en GitHub) | Acceso | Notas |
|---|---|---|---|
| `gestor-db` | `gestor-proyectos-backend/database` | privado `gestor-db.railway.internal:5432` | PostgreSQL 16 con `schema.sql` y `datos.sql`, volumen `gestor-db-datos` |
| `gestor-backend` | `gestor-proyectos-backend` | público (8081) + métricas privadas (9091) | `DB_URL`, `DB_USER`, `DB_PASSWORD` |
| `gestor-frontend` | `gestor-proyectos-frontend` | público (8080) + métricas privadas (9091) | `API_URL=http://gestor-backend.railway.internal:8081` |
| `gestor-prometheus` | `gestor-proyectos-backend/monitoring/prometheus` | privado (9090) | recolecta `/actuator/prometheus` cada 15 s, 5 reglas de alerta |
| `gestor-grafana` | `gestor-proyectos-backend/monitoring/grafana` | público (3000) | fuente de datos, tablero y 3 alertas aprovisionados |

La contraseña de la base y la de Grafana las genera Terraform (`random_password`); no están en el código.
Cada push a `main` redespliega solo los servicios cuyos archivos cambiaron (`watch_patterns`): **despliegue continuo**.

![Recursos que crea Terraform](../docs/arquitectura/recursos-terraform.png)

## Despliegue realizado (2 de diciembre de 2026)

| Recurso | Resultado |
|---|---|
| Workspace | Pro de la empresa (acceso como *Member*); `workspace_id` en `terraform/empresa.auto.tfvars` (local, fuera de git) |
| `terraform plan` | 16 por crear, 0 cambios, 0 eliminaciones — [`evidencias/terraform-plan.txt`](evidencias/terraform-plan.txt) |
| `terraform apply` | 16 creados — [`evidencias/terraform-apply.txt`](evidencias/terraform-apply.txt) |
| Frontend | https://gestor-proyectos-iac.up.railway.app |
| API | https://gestor-proyectos-iac-api.up.railway.app |
| Grafana | https://gestor-proyectos-iac-grafana.up.railway.app (usuario `admin`) |
| Verificación | [`evidencias/verificacion-cloud.txt`](evidencias/verificacion-cloud.txt) y logs de arranque `evidencias/log-*.txt` |

Las conexiones entre servicios usan variables de referencia de Railway (`${{gestor-db.RAILWAY_PRIVATE_DOMAIN}}`, …), así que
el lienzo del proyecto dibuja las mismas conexiones que el diagrama.

## Encender y apagar para ahorrar consumo

Railway cobra por segundo de CPU y memoria. El modo *Serverless* de Railway (dormir sin tráfico) **no sirve aquí**: Prometheus
consulta los servicios cada 15 s, Grafana consulta a Prometheus cada minuto y el backend mantiene conexiones a la BD, así que
siempre hay tráfico interno y ningún servicio llega a dormir. Por eso el ahorro se hace con Terraform:

```powershell
.\infra\apagar.ps1     # terraform apply -var encendido=false + railway down en cada servicio
.\infra\encender.ps1   # terraform apply: devuelve variables y dominios; Railway reconstruye en ~3 minutos, mismas URLs
```

- **Apagar:** Terraform quita las variables y los dominios, y `railway down` retira el despliegue activo de cada servicio.
  Sin despliegue no hay CPU ni memoria que pagar. Los 5 servicios siguen en el lienzo, vacíos, porque el rol *Member* del
  workspace de la empresa no puede eliminarlos (`serviceDelete Not Authorized`, visto el 2 de diciembre de 2026).
- **Encender:** al volver las variables, Railway construye de nuevo cada servicio desde GitHub. El volumen de la BD se
  conserva, así que los datos siguen ahí.

Encender y apagar la infraestructura con un comando es, además, una demostración directa de la reproducibilidad de la IaC.

## Requisitos

- Terraform ≥ 1.6
- Token de **cuenta** de Railway: *Account Settings → Tokens → Create* (sin elegir workspace).
- La app de GitHub de Railway con acceso a los dos repositorios.

## Uso

```bash
cd infra/terraform
cp secret.auto.tfvars.example secret.auto.tfvars   # pegar el token (archivo ignorado por git)
terraform init
terraform plan
terraform apply
terraform output                                    # URLs del frontend, API y Grafana
terraform output -raw grafana_admin_password        # contraseña de Grafana (usuario admin)
```

Para borrar todo el proyecto: `terraform destroy`.

## Seguridad

- `secret.auto.tfvars` y `terraform.tfstate` están en `.gitignore`: el estado contiene las contraseñas generadas.
- Las métricas (`/actuator/prometheus`) usan el puerto de administración 9091, que no tiene dominio público;
  solo Prometheus las lee por la red privada.
- Prometheus no tiene dominio público; se consulta a través de Grafana, que exige usuario y contraseña.

## Probar lo mismo en local

`deploy/docker-compose.yml` levanta los mismos cinco componentes con los mismos nombres internos:

```bash
cd deploy && docker compose up -d --build
# app http://localhost:8082 · API http://localhost:8081 · Prometheus http://localhost:9090 · Grafana http://localhost:3000
```

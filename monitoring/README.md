# Monitoreo y observabilidad

```
gestor-backend :9091/actuator/prometheus ─┐
gestor-frontend :9091/actuator/prometheus ─┼─► Prometheus (cada 15 s, 5 reglas) ─► Grafana (tablero + 3 alertas)
Prometheus /metrics ──────────────────────┘
```

## Métricas que publican los microservicios

Spring Boot Actuator + `micrometer-registry-prometheus`, en el puerto de administración `9091` (privado):

| Métrica | Qué mide |
|---|---|
| `http_server_requests_seconds_*` | peticiones por endpoint, código HTTP y latencia (histograma con SLO de 100 ms, 300 ms, 500 ms y 1 s) |
| `process_cpu_usage`, `jvm_memory_*`, `jvm_threads_*`, `jvm_gc_pause_*` | CPU, memoria heap, hilos y recolector de basura |
| `hikaricp_connections_*` | conexiones activas, libres y en espera hacia PostgreSQL |
| `up`, `process_uptime_seconds` | disponibilidad y tiempo activo |

Los **logs** de cada servicio se consultan en Railway (*Deployments → View logs*) o con `docker compose logs -f backend` en local.

## Prometheus (`prometheus/`)

- `prometheus.yml`: trabajos `gestor-backend`, `gestor-frontend` y `prometheus`; usa los nombres internos
  `*.railway.internal`, que en local también existen como alias de red en `deploy/docker-compose.yml`.
- `alertas.yml`: 5 reglas.

| Alerta | Condición | Severidad |
|---|---|---|
| ServicioCaido | `up == 0` durante 1 min | crítica |
| TasaDeErroresAlta | más de 5 % de respuestas 5xx durante 2 min | advertencia |
| LatenciaP95Alta | p95 mayor a 1 s en 5 min | advertencia |
| CPUAlta | CPU del proceso mayor a 85 % durante 5 min | advertencia |
| MemoriaHeapAlta | heap usada mayor a 85 % durante 5 min | advertencia |

## Grafana (`grafana/`)

Todo se aprovisiona como código al construir la imagen; no se configura nada a mano:

- `provisioning/datasources/prometheus.yml`: fuente de datos `Prometheus` (`PROMETHEUS_URL`).
- `dashboards/gestor-proyectos.json`: tablero **Gestor de Proyectos** con 13 paneles: disponibilidad, peticiones por segundo,
  alertas activas, throughput por endpoint, latencia p50/p95/p99, tasa de errores 4xx/5xx, respuestas por código, CPU,
  memoria heap, hilos y conexiones a la BD, tiempo activo y pausas de GC.
- `provisioning/alerting/alertas.yml`: alertas de Grafana *Servicio caído*, *Tasa de errores 5xx mayor a 5 %* y
  *Latencia p95 mayor a 1 s*.

Acceso: usuario `admin` y la contraseña que genera Terraform (`terraform output -raw grafana_admin_password`);
en local, la de `GRAFANA_PASSWORD` en `deploy/.env`. El registro y el acceso anónimo están desactivados.

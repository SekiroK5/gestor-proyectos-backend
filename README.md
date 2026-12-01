# Gestor de Proyectos — Backend (API REST) y circuito DevOps

API REST del Gestor de Proyectos (Spring Boot 3.5, **Java 21**, PostgreSQL 16) y toda la infraestructura del proyecto:
contenedores, Infraestructura como Código, CI/CD, monitoreo y pruebas de rendimiento.
La interfaz web está en [gestor-proyectos-frontend](https://github.com/SekiroK5/gestor-proyectos-frontend).

![Arquitectura DevOps](docs/arquitectura/arquitectura-devops.png)

## Estructura del repositorio

| Carpeta | Contenido |
|---|---|
| `src/` | Código de la API (controladores, DTO, entidades JPA, repositorios) y 58 pruebas JUnit 5 |
| `database/` | `schema.sql`, `datos.sql` (datos ficticios), `Dockerfile` de PostgreSQL y pipeline de base de datos |
| `Dockerfile` | Imagen multi-etapa de la API (Maven + JDK 21 → JRE 21, usuario sin privilegios, `HEALTHCHECK`) |
| `deploy/` | `docker-compose.yml`: aplicación completa + Prometheus + Grafana en local |
| `infra/terraform/` | IaC: crea el proyecto completo en Railway (5 servicios, variables, dominios, volumen) |
| `monitoring/` | Prometheus (recolección y 5 reglas de alerta) y Grafana (fuente de datos, tablero y 3 alertas aprovisionados) |
| `performance/` | Prueba de carga con k6 y resultados (latencia, p95, throughput, errores) |
| `.github/workflows/` | CI en GitHub Actions: pruebas + cobertura, SAST con Semgrep y validación de Terraform |
| `Jenkinsfile`, `ci/` | Pipelines de Jenkins con SonarQube y Trivy (Unidad II) |
| `docs/` | Documento técnico, bitácora de incidencias, diagramas draw.io y POM original/actualizado |

## Ejecutar la API

```bash
./mvnw spring-boot:run          # http://localhost:8081
```

La conexión a la base se configura con `DB_URL`, `DB_USER` y `DB_PASSWORD`. Las métricas se publican en el puerto de
administración `9091` (`/actuator/prometheus`, `/actuator/health`), que no se expone a Internet.

## Pruebas y cobertura

```bash
./mvnw verify                   # 58 pruebas, reporte JaCoCo en target/site/jacoco/index.html
```

## Circuito DevOps (Unidad III)

![Flujo CI/CD y despliegue](docs/arquitectura/flujo-ci-cd.png)

| Etapa | Herramienta | Dónde |
|---|---|---|
| Integración continua | GitHub Actions: `mvn verify` con PostgreSQL de servicio, JaCoCo, Semgrep `p/default`, `terraform validate` | `.github/workflows/ci.yml` |
| Calidad y seguridad | SonarQube, Trivy, Semgrep, acciones fijadas a SHA, contraseñas BCrypt | `Jenkinsfile`, `ci/` |
| Infraestructura como Código | Terraform + proveedor de Railway | `infra/terraform` ([guía](infra/README.md)) |
| Despliegue continuo | Railway reconstruye el servicio cuyo código cambió en `main` (`watch_patterns`) | `infra/terraform/main.tf` |
| Monitoreo | Spring Boot Actuator + Micrometer → Prometheus → Grafana (tablero de 13 paneles, alertas) | `monitoring/` |
| Rendimiento | k6: latencia promedio, p95, p99, throughput y tasa de errores | `performance/` |

Diagramas editables (draw.io): [`docs/arquitectura/arquitectura-devops.drawio`](docs/arquitectura/arquitectura-devops.drawio)
— páginas *Arquitectura DevOps*, *Flujo CI-CD y despliegue* y *Recursos Terraform*.

## Documentación

- [Documento técnico](docs/DOCUMENTO-TECNICO.md) — migración a Java 21, pruebas, pipelines, Docker, IaC, monitoreo y rendimiento.
- [Bitácora de incidencias de la Unidad III](docs/BITACORA-UNIDAD3.md).
- [Despliegue local con Docker](deploy/README.md) · [IaC en Railway](infra/README.md) ·
  [Monitoreo](monitoring/README.md) · [Pruebas de rendimiento](performance/README.md).

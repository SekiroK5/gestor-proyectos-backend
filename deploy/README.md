# Despliegue con Docker

Despliega la aplicación completa del Gestor de Proyectos con las imágenes Docker de los dos microservicios.

| Contenedor | Imagen | Puerto | Descripción |
|---|---|---|---|
| `gestor-app-frontend` | `gestor-frontend:1.0` | http://localhost:8082 | Interfaz web (Spring Boot 3.5 + Thymeleaf, Java 21) |
| `gestor-app-backend` | `gestor-backend:1.0` | http://localhost:8081 | API REST (Spring Boot 3.5 + JPA, Java 21) |
| `gestor-app-db` | `postgres:16` | interno | Base `dbgestor` con `database/schema.sql` y `database/datos.sql` |
| `gestor-app-prometheus` | `gestor-prometheus:1.0` | http://localhost:9090 | Recolecta las métricas de los dos microservicios y evalúa 5 reglas de alerta |
| `gestor-app-grafana` | `gestor-grafana:1.0` | http://localhost:3000 | Tablero *Gestor de Proyectos* y alertas (usuario `admin`, contraseña `GRAFANA_PASSWORD`) |

```
Navegador → gestor-frontend (API_URL=http://backend:8081) → gestor-backend (DB_URL=jdbc:postgresql://db:5432/dbgestor) → PostgreSQL 16
                 └── :9091 métricas ──► Prometheus ◄── :9091 ──┘          Prometheus ──► Grafana
```

Es el mismo entorno que `infra/terraform` crea en Railway: los contenedores tienen alias de red `*.railway.internal`,
así que Prometheus usa la misma configuración en local y en la nube. Cada contenedor tiene límites de CPU y memoria.

## Requisitos

- Docker y Docker Compose.
- Los dos repositorios clonados en la misma carpeta:
  ```
  gestor-proyectos-backend/
  gestor-proyectos-frontend/
  ```

## Levantar

```bash
cd gestor-proyectos-backend/deploy
cp .env.example .env        # opcional: usuario y contraseña de la base
docker compose up -d --build
docker compose ps           # los cinco contenedores deben quedar "healthy"
```

Abrir http://localhost:8082 e iniciar sesión con la cuenta demo `demo@gestor.local` / `demo123`, o registrar un usuario nuevo.

## Imágenes

Cada repositorio tiene su `Dockerfile` multi-etapa:

1. **compilacion** — `maven:3.9.11-eclipse-temurin-21` compila el `.jar` (las pruebas se ejecutan en el pipeline de Jenkins).
2. **ejecución** — `eclipse-temurin:21-jre` solo con el `.jar`, un usuario sin privilegios (`gestor`) y `HEALTHCHECK`.

También se pueden construir por separado:

```bash
docker build -t gestor-backend:1.0  gestor-proyectos-backend
docker build -t gestor-frontend:1.0 gestor-proyectos-frontend
```

## Detener

```bash
docker compose down        # conserva los datos
docker compose down -v     # borra también el volumen de la base
```

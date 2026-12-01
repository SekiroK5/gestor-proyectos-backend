# Bitácora de incidencias — Unidad III (circuito DevOps con IaC)

Formato: problema · evidencia · diagnóstico · corrección · nueva ejecución · resultado.

## I-01 · El login en Railway mostraba "No fue posible conectar con el servidor"
- **Evidencia:** `curl POST /verificarLogin` en Railway → `HTTP 502 Application failed to respond`; la aplicación no registró error.
- **Diagnóstico:** el frontend devolvía tal cual el `ResponseEntity` de la API, con sus encabezados (`Transfer-Encoding`). En local funciona, pero el proxy de Railway rechaza la respuesta.
- **Corrección:** `verificarLogin`, `verificarTarea` y `cambiosTareas` devuelven `ResponseEntity.ok(body)` (frontend `9796f78`).
- **Nueva ejecución:** 30 pruebas JUnit en verde, 96/96 métodos.
- **Resultado:** login funcional detrás del proxy.

## I-02 · Registro con correo repetido respondía 500
- **Evidencia:** log del backend `duplicate key value violates unique constraint "uk_usuario_correo"`.
- **Diagnóstico:** la restricción `UNIQUE` (agregada en la auditoría de BD) funciona; la aplicación no traduce el error a un mensaje.
- **Estado:** comportamiento seguro (no se duplica el usuario); mejora de mensaje pendiente.

## I-03 · Semgrep en GitHub Actions: 13 hallazgos `github-actions-mutable-action-tag`
- **Evidencia:** ejecuciones `46580275871` (backend, 7) y `46580282726` (frontend, 6); reporte `semgrep.json` como artefacto.
- **Diagnóstico:** las acciones se usaban por etiqueta movible (`@v4`); si la etiqueta se mueve, el pipeline ejecutaría otro código (riesgo de cadena de suministro).
- **Corrección:** cada acción fijada a su commit SHA con la versión en comentario (backend `bd63cd3`, frontend `11d4542`).
- **Nueva ejecución:** `46580670770` y `46580676112`.
- **Resultado:** Semgrep 0 hallazgos; todos los trabajos en verde.

## I-04 · Prueba de carga: latencia p99 de 3.1 s y pool de conexiones saturado
- **Evidencia:** `performance/resultados/1-linea-base` — 14 798 peticiones, 49.3 req/s, 0 % errores, p95 740 ms, **p99 3 150 ms**.
  Prometheus: `/getUsuarioLogin` p95 4.26 s, CPU del backend 100 % (límite 1 CPU), `hikaricp_connections_active` 10/10.
- **Diagnóstico:** el login usa BCrypt costo 12 (costoso a propósito) y Spring tenía `open-in-view=true`, que retiene la
  conexión a la BD durante toda la petición, incluido el cálculo del hash; las consultas normales esperaban conexión libre.
- **Corrección:** `spring.jpa.open-in-view=false` (backend `e131cde`); 58 pruebas en verde.
- **Nueva ejecución:** ver I-05.

## I-05 · Segunda prueba de carga invalidada: Docker sin memoria
- **Evidencia:** `performance/resultados/2-descartada-docker-sin-memoria` — p95 60 s, 6 % errores; la API de Docker respondía `500`;
  Windows con 0.86 GB libres de 7.27 GB.
- **Diagnóstico:** el equipo se quedó sin memoria con 5 contenedores más la carga; el motor de Docker dejó de responder.
  No refleja la aplicación (la API directa mantuvo p95 270 ms).
- **Corrección:** límites de CPU y memoria por contenedor en `deploy/docker-compose.yml`; liberar memoria y reiniciar Docker antes de repetir.
- **Nueva ejecución:** pendiente.

## I-06 · Límite de servicios del plan gratuito de Railway
- **Evidencia:** el plan de prueba permite pocos servicios y el crédito es limitado ($5).
- **Decisión:** borrar el proyecto creado a mano y crear el definitivo con Terraform (5 servicios) cuando se libere el espacio.

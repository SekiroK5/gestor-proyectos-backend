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
- **Nueva ejecución:** `performance/resultados/3-railway` (misma prueba contra Railway): 15 300 peticiones, 51 req/s, 0 % errores,
  p95 164.6 ms, p99 463 ms; inicio de sesión 0.14 s en promedio (antes 2.09 s).
- **Resultado:** umbrales cumplidos con amplio margen y sin cola de latencia. La mejora combina `open-in-view=false` y más CPU
  disponible en Railway; la medición local que separaría ambos efectos sigue pendiente (I-05).

## I-05 · Segunda prueba de carga invalidada: Docker sin memoria
- **Evidencia:** `performance/resultados/2-descartada-docker-sin-memoria` — p95 60 s, 6 % errores; la API de Docker respondía `500`;
  Windows con 0.86 GB libres de 7.27 GB.
- **Diagnóstico:** el equipo se quedó sin memoria con 5 contenedores más la carga; el motor de Docker dejó de responder.
  No refleja la aplicación (la API directa mantuvo p95 270 ms).
- **Corrección:** límites de CPU y memoria por contenedor en `deploy/docker-compose.yml`; liberar memoria y reiniciar Docker antes de repetir.
- **Nueva ejecución:** pendiente.

## I-06 · Límite de servicios del plan gratuito de Railway
- **Evidencia:** el plan Trial permite 2 proyectos y 5 servicios por proyecto, con $5 de crédito único; la cuenta ya tenía otro proyecto desplegado.
- **Diagnóstico:** crear un workspace nuevo exige una suscripción Pro aparte ($20/mes); no hacía falta.
- **Corrección:** se pidió acceso al workspace **Pro** existente de la empresa (rol *Member*, sin costo por asiento; límites de
  100 proyectos y 100 servicios por proyecto). Terraform recibe el `workspace_id` en `empresa.auto.tfvars` (local, fuera de git).
- **Nueva ejecución:** `terraform plan` → 16 recursos por crear, 0 cambios, 0 eliminaciones; `terraform apply` → 16 creados
  (`infra/evidencias/terraform-plan.txt` y `terraform-apply.txt`).
- **Resultado:** frontend, API, BD, Prometheus y Grafana operativos en Railway (`infra/evidencias/verificacion-cloud.txt`).

## I-07 · Token de Railway expuesto en un mensaje de error de Terraform
- **Evidencia:** `terraform validate` falló con `Variables not allowed ... secret.auto.tfvars line 3` y el mensaje mostraba el token completo.
- **Diagnóstico:** el token se pegó sin comillas; HCL lo interpretó como una expresión y lo imprimió en el error.
  El archivo nunca se subió a git (`*.auto.tfvars` en `.gitignore`), pero el valor quedó visible en la terminal.
- **Corrección:** revocar el token en Railway (*Account Settings → Tokens*) y crear uno nuevo, guardado entre comillas. Además, `*.tfplan` se agregó a
  `.gitignore`, porque un plan guardado contiene las contraseñas generadas.
- **Nueva ejecución:** `terraform plan` y `apply` con el token nuevo; las evidencias guardadas muestran `(sensitive value)` y no
  contienen tokens ni contraseñas (verificado con búsqueda de texto).
- **Resultado:** credencial rotada; lección: validar el formato de archivos de secretos sin imprimir su contenido.

## I-08 · Verificar Prometheus sin exponerlo a Internet
- **Evidencia:** Prometheus no tiene dominio público (por diseño) y `railway ssh` exige registrar una llave SSH en la cuenta.
- **Diagnóstico:** se necesitaba comprobar la recolección sin abrir puertos ni agregar credenciales.
- **Corrección:** la verificación se hace por los **logs** de Railway (`railway logs`: configuración y 5 reglas cargadas) y
  por el tablero de Grafana, que consulta a Prometheus por la red privada.
- **Resultado:** el puerto de métricas 9091 responde 404 desde Internet. Pendiente: captura del tablero de Grafana en Railway
  (requiere iniciar sesión con la contraseña de `terraform output -raw grafana_admin_password`).

## I-09 · El rol Member no puede eliminar servicios al apagar
- **Evidencia:** `terraform apply -var encendido=false` (2 de diciembre de 2026) borró dominios y variables, pero los 5 servicios
  fallaron con `serviceDelete Not Authorized`; además, quitar las variables disparó un redespliegue de cada servicio.
- **Diagnóstico:** en el workspace de la empresa la cuenta tiene rol *Member*, que puede desplegar pero no eliminar servicios.
- **Corrección:** los servicios ya no dependen del interruptor (solo variables y dominios); `infra/apagar.ps1` espera a que terminen
  los redespliegues y retira el despliegue activo de cada servicio con `railway down` (commit `e903ff5`).
- **Nueva ejecución:** `terraform plan` → 0 cambios; los 5 servicios quedaron en `REMOVED`/`SKIPPED`, sin cómputo.
- **Resultado:** apagado y encendido funcionan con los permisos disponibles; el volumen de la BD se conserva.

## I-10 · SonarQube Cloud: 4 vulnerabilidades DOM XSS en el frontend
- **Evidencia:** primer análisis en SonarQube Cloud (3 de diciembre de 2026, ejecución `47047236267`): Quality Gate *Passed*
  (solo evalúa código nuevo), pero el código completo tenía **4 vulnerabilidades BLOCKER** `jssecurity:S5696` en
  `static/js/proyecto.js` (líneas 12, 13, 470 y 473) y calificación de seguridad **E**.
- **Diagnóstico:** el nombre y el correo del usuario (leídos de `localStorage`) y el nombre y la descripción del proyecto
  (respuesta de la API) se insertaban con `innerHTML`. Una descripción como `<img src=x onerror=...>` ejecutaría código en el
  navegador de quien abra el proyecto (XSS almacenado). Hallazgo real.
- **Corrección:** `textContent` en lugar de `innerHTML` en esos cinco campos, que solo muestran texto (frontend `97686e2`).
- **Nueva ejecución:** 24 pruebas de Jest en verde; CI `47047648352` en verde; SonarQube Cloud: 0 vulnerabilidades.
- **Resultado:** frontend con seguridad **A**, 0 bugs, 0 code smells, cobertura 97.1 %; backend con todo en **A**, 0 hallazgos
  y cobertura 98.4 % (`capturas/07` y `08`).

## I-11 · Deriva de configuración: la base de datos quedó en otra región
- **Evidencia:** `terraform plan` (3 de diciembre de 2026, después de `encender.ps1`) mostró
  `~ railway_service.db … region = "sfo" -> "us-east4-eqdc4a"` y `Plan: 0 to add, 1 to change, 0 to destroy`.
  `railway status` confirma `gestor-db` en `sfo`; los otros cuatro servicios siguen en `us-east4-eqdc4a`.
- **Diagnóstico:** Terraform no cambió la región: el cambio ocurrió fuera de Terraform. La causa más probable es que, al
  retirar el despliegue con `railway down` y volver a desplegar, Railway ubicó la base en `sfo`; no se pudo confirmar. Es **deriva de configuración**: la nube
  ya no coincide con el código. Efecto: cada consulta del backend (Virginia) a la base (California) cruza el país; la
  aplicación funciona, pero con más latencia.
- **Corrección propuesta:** `terraform apply` regresa la región declarada, pero mover un servicio con volumen entre regiones
  migra los datos y deja la base sin servicio unos minutos. Se hará **después de la revisión presencial**, con respaldo previo
  de la base. Mientras tanto queda documentada y se usa como ejemplo de detección de deriva.
- **Nueva ejecución:** pendiente (`terraform apply` y después `terraform plan` → `No changes`).
- **Resultado:** detectada gracias a la IaC; corrección programada.

# Evaluación de rendimiento con k6

`k6/prueba-carga.js` simula usuarios que usan la aplicación completa (frontend → API → PostgreSQL):

| Flujo | Petición | Peso |
|---|---|---|
| Pantalla de login | `GET /login` (frontend) | cada iteración |
| Listado de proyectos | `POST /consultarProyectos` (frontend → API → BD) | cada iteración |
| API directa | `POST /buscarProyectos`, `GET /buscarProyecto?id_proyecto=1` | cada iteración |
| Recurso inexistente | `GET /buscarProyecto?id_proyecto=999999` → 404 esperado | cada iteración |
| Inicio de sesión | `POST /getUsuarioLogin` (BCrypt costo 12) | 20 % de las iteraciones |

**Carga:** 1 min hasta 10 usuarios → 2 min hasta 20 → 1 min hasta 40 (pico) → 1 min de bajada.
**Umbrales:** p95 global < 800 ms, p95 de la API < 300 ms, errores < 1 %.

```bash
# local (deploy/docker-compose.yml arriba)
k6 run -e SALIDA=performance/resultados/3-nueva performance/k6/prueba-carga.js
# en la nube
k6 run -e FRONT=https://<frontend> -e API=https://<api> -e SALIDA=performance/resultados/4-railway performance/k6/prueba-carga.js
# reporte HTML interactivo
K6_WEB_DASHBOARD=true K6_WEB_DASHBOARD_EXPORT=reporte-k6.html k6 run ...
```

Solo ejecutar contra entornos propios.

## Resultados

| Ejecución | Peticiones | Throughput | Errores | Promedio | p95 | p99 | Umbrales |
|---|---|---|---|---|---|---|---|
| `1-linea-base` (Docker local) | 14 798 | 49.3 req/s | 0 % | 150.5 ms | 739.8 ms | 3 150 ms | cumplidos |
| `2-descartada-docker-sin-memoria` | — | — | 6 % | — | 60 s | — | inválida (ver `LEEME.txt`) |
| `3-railway` (nube, 2 dic 2026) | 15 300 | 51.0 req/s | 0 % | 137.9 ms | **164.6 ms** | **463.1 ms** | cumplidos |

| Flujo | Línea base: promedio / p95 / p99 | Railway: promedio / p95 / p99 |
|---|---|---|
| API (`flujo:api`) | 80.6 / 286.4 / 917.0 ms | 132.2 / 155.5 / 297.5 ms |
| Frontend (`flujo:frontend`) | 68.6 / 294.4 / 1 206.0 ms | 146.3 / 192.8 / 647.6 ms |
| Inicio de sesión (`latencia_login`) | 2 092.9 / 4 029.4 / 4 988.1 ms | 139.5 / 156.2 / 287.4 ms |

Latencia p95 por endpoint durante la línea base (Prometheus): `/getUsuarioLogin` 4.26 s · `/consultarProyectos` 0.89 s ·
`/buscarProyectos` 0.42 s · `/buscarProyecto` 0.21 s · `/login` 3 ms.

**Análisis de la línea base:** el cuello de botella era el inicio de sesión. BCrypt con costo 12 es lento a propósito (protege
contra fuerza bruta) y, con `spring.jpa.open-in-view=true`, cada login retenía una conexión del pool mientras calculaba el hash;
con 10 conexiones ocupadas (`hikaricp_connections_active` 10/10) y la CPU al 100 % las demás consultas esperaban, lo que elevó el
p99 a 3.1 s. Se desactivó `open-in-view` (incidencia I-04 de la [bitácora](../docs/BITACORA-UNIDAD3.md)).

**Análisis de Railway:** con el mismo escenario y la misma carga, el p95 bajó de 739.8 ms a 164.6 ms (−78 %), el p99 de 3 150 ms
a 463 ms (−85 %) y el inicio de sesión de 2.09 s a 0.14 s en promedio, con 0 % de errores y un throughput ligeramente mayor.
En cambio, el promedio de la API y del frontend **subió** (de ~70–80 ms a ~130–150 ms): ahora cada petición viaja por Internet
hasta la región `us-east4` de Railway, así que hay un piso de latencia de red que en local no existía.
La cola de latencia desapareció por dos cambios simultáneos: `open-in-view=false` y que en Railway el backend no tiene el límite
local de 1 CPU. Como cambiaron las dos cosas a la vez, la mejora no se puede atribuir a una sola; para separarlas habría que
repetir la prueba local con `open-in-view=false` (pendiente por falta de memoria en el equipo, I-05).
El máximo de 4.2 s es un caso aislado (p99 en 463 ms), probablemente del arranque en frío de la JVM al inicio de la prueba.

Cada carpeta de resultados contiene `salida-k6.txt` (resumen en consola), `resumen-k6.json`, `reporte-k6.html`
y, cuando aplica, la captura del tablero de Grafana durante la prueba.

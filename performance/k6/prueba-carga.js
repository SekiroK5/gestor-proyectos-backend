// Prueba de carga controlada del Gestor de Proyectos (Unidad III).
// Ejecutar SOLO contra un despliegue propio:
//   k6 run -e FRONT=http://localhost:8082 -e API=http://localhost:8081 performance/k6/prueba-carga.js
// Variables opcionales: LOGIN_EMAIL / LOGIN_PASS (cuenta de prueba de datos.sql).
// Si no se indican, el login usa un correo inexistente: ejercita el endpoint sin autenticar a nadie.
import http from 'k6/http';
import { check, group, sleep } from 'k6';
import { Rate, Trend } from 'k6/metrics';

const FRONT = __ENV.FRONT || 'http://localhost:8082';
const API = __ENV.API || 'http://localhost:8081';
const LOGIN_EMAIL = __ENV.LOGIN_EMAIL || 'no.existe@prueba.local';
const LOGIN_PASS = __ENV.LOGIN_PASS || 'no-valida';
const JSON_HDR = { headers: { 'Content-Type': 'application/json' } };

const erroresNegocio = new Rate('errores_negocio');
const latenciaLogin = new Trend('latencia_login', true);

export const options = {
  // Rampa: calentamiento, carga sostenida, pico y bajada (5 minutos en total).
  stages: [
    { duration: '1m', target: 10 },
    { duration: '2m', target: 20 },
    { duration: '1m', target: 40 },
    { duration: '1m', target: 0 },
  ],
  thresholds: {
    http_req_failed: ['rate<0.01'],                   // menos de 1 % de errores HTTP
    http_req_duration: ['p(95)<800'],                 // p95 global menor a 800 ms
    'http_req_duration{flujo:api}': ['p(95)<300'],    // la API directa debe ser rapida
    'http_req_duration{flujo:frontend}': ['p(95)<800'],
    errores_negocio: ['rate<0.01'],
  },
  summaryTrendStats: ['avg', 'min', 'med', 'p(90)', 'p(95)', 'p(99)', 'max'],
};

export default function () {
  group('frontend: pagina de inicio de sesion', () => {
    const r = http.get(`${FRONT}/login`, { tags: { flujo: 'frontend', endpoint: 'GET /login' } });
    erroresNegocio.add(!check(r, { 'login 200': (x) => x.status === 200 }));
  });

  group('frontend -> API -> BD: consultar proyectos', () => {
    const r = http.post(`${FRONT}/consultarProyectos`, null, { tags: { flujo: 'frontend', endpoint: 'POST /consultarProyectos' } });
    erroresNegocio.add(!check(r, {
      'consultarProyectos 200': (x) => x.status === 200,
      'trae proyectos': (x) => Array.isArray(x.json()) && x.json().length > 0,
    }));
  });

  group('API: proyectos', () => {
    const lista = http.post(`${API}/buscarProyectos`, null, { tags: { flujo: 'api', endpoint: 'POST /buscarProyectos' } });
    const uno = http.get(`${API}/buscarProyecto?id_proyecto=1`, { tags: { flujo: 'api', endpoint: 'GET /buscarProyecto' } });
    const noHay = http.get(`${API}/buscarProyecto?id_proyecto=999999`, {
      tags: { flujo: 'api', endpoint: 'GET /buscarProyecto (404)' },
      responseCallback: http.expectedStatuses(404),
    });
    erroresNegocio.add(!check(lista, { 'buscarProyectos 200': (x) => x.status === 200 }));
    erroresNegocio.add(!check(uno, { 'buscarProyecto 200': (x) => x.status === 200 }));
    erroresNegocio.add(!check(noHay, { 'id inexistente 404': (x) => x.status === 404 }));
  });

  // El login usa BCrypt (costo 12), que es costoso a proposito; se prueba en 1 de cada 5 iteraciones.
  if (Math.random() < 0.2) {
    group('API: inicio de sesion (BCrypt)', () => {
      const r = http.post(`${API}/getUsuarioLogin`,
        JSON.stringify({ correo_electronico: LOGIN_EMAIL, contrasena: LOGIN_PASS }),
        Object.assign({ tags: { flujo: 'login', endpoint: 'POST /getUsuarioLogin' } }, JSON_HDR));
      latenciaLogin.add(r.timings.duration);
      erroresNegocio.add(!check(r, { 'getUsuarioLogin 200': (x) => x.status === 200 }));
    });
  }

  sleep(1);
}

export function handleSummary(data) {
  const salida = __ENV.SALIDA || 'performance/resultados';
  return {
    [`${salida}/resumen-k6.json`]: JSON.stringify(data, null, 2),
    stdout: resumenTexto(data),
  };
}

function resumenTexto(d) {
  const m = d.metrics;
  const v = (n, k) => (m[n] && m[n].values[k] !== undefined ? m[n].values[k] : NaN);
  const ms = (x) => `${x.toFixed(1)} ms`;
  const lineas = [
    '',
    '===== Resumen de la prueba de carga =====',
    `Peticiones totales : ${v('http_reqs', 'count')}`,
    `Throughput         : ${v('http_reqs', 'rate').toFixed(2)} req/s`,
    `Tasa de error HTTP : ${(v('http_req_failed', 'rate') * 100).toFixed(2)} %`,
    `Latencia media     : ${ms(v('http_req_duration', 'avg'))}`,
    `Latencia p95       : ${ms(v('http_req_duration', 'p(95)'))}`,
    `Latencia p99       : ${ms(v('http_req_duration', 'p(99)'))}`,
    `Latencia maxima    : ${ms(v('http_req_duration', 'max'))}`,
    `Usuarios virtuales : max ${v('vus_max', 'max')}`,
    '',
    'Umbrales:',
  ];
  for (const [nombre, met] of Object.entries(m)) {
    if (met.thresholds) {
      for (const [regla, r] of Object.entries(met.thresholds)) {
        lineas.push(`  ${r.ok ? 'OK   ' : 'FALLA'} ${nombre} ${regla}`);
      }
    }
  }
  return lineas.join('\n') + '\n';
}

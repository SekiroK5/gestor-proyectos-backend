# Grafana con la fuente de datos Prometheus, el tablero y las alertas del Gestor de Proyectos ya aprovisionados.
FROM grafana/grafana:11.6.0
COPY provisioning /etc/grafana/provisioning
COPY dashboards /var/lib/grafana/dashboards
ENV GF_USERS_ALLOW_SIGN_UP=false \
    GF_AUTH_ANONYMOUS_ENABLED=false \
    GF_DASHBOARDS_DEFAULT_HOME_DASHBOARD_PATH=/var/lib/grafana/dashboards/gestor-proyectos.json \
    GF_ANALYTICS_REPORTING_ENABLED=false
USER grafana
EXPOSE 3000
HEALTHCHECK --interval=30s --timeout=5s --start-period=60s --retries=3 \
    CMD wget -q --spider http://localhost:3000/api/health || exit 1

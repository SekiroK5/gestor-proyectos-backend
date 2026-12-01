# Prometheus con la configuracion de recoleccion y las reglas de alerta del Gestor de Proyectos.
FROM prom/prometheus:v3.5.0
COPY prometheus.yml /etc/prometheus/prometheus.yml
COPY alertas.yml /etc/prometheus/alertas.yml
USER nobody
EXPOSE 9090
HEALTHCHECK --interval=30s --timeout=5s --start-period=20s --retries=3 \
    CMD wget -q --spider http://localhost:9090/-/healthy || exit 1
CMD ["--config.file=/etc/prometheus/prometheus.yml", \
     "--storage.tsdb.path=/prometheus", \
     "--storage.tsdb.retention.time=7d", \
     "--web.listen-address=:9090", \
     "--web.enable-lifecycle"]

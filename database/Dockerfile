# Imagen de la base de datos dbgestor: PostgreSQL 16 con el esquema y los datos de prueba.
# Los scripts de /docker-entrypoint-initdb.d se ejecutan solo la primera vez (volumen vacio).
FROM postgres:16
COPY schema.sql /docker-entrypoint-initdb.d/01-schema.sql
COPY datos.sql /docker-entrypoint-initdb.d/02-datos.sql
# Subcarpeta dentro del volumen: el punto de montaje de Railway trae lost+found y initdb exige carpeta vacia.
ENV PGDATA=/var/lib/postgresql/data/pgdata
EXPOSE 5432
HEALTHCHECK --interval=10s --timeout=5s --start-period=30s --retries=5 \
    CMD pg_isready -U "$POSTGRES_USER" -d "$POSTGRES_DB" || exit 1

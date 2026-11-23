# Imagen del microservicio backend (API REST del Gestor de Proyectos) sobre Java 21.
# Etapa 1: compila con Maven y JDK 21. Las pruebas se ejecutan en el pipeline de Jenkins.
FROM maven:3.9.11-eclipse-temurin-21 AS compilacion
WORKDIR /app
COPY pom.xml .
RUN mvn -B -ntp dependency:go-offline
COPY src ./src
RUN mvn -B -ntp -DskipTests -Djacoco.skip=true package

# Etapa 2: solo el JRE de Java 21 y el .jar, ejecutado con un usuario sin privilegios.
FROM eclipse-temurin:21-jre
WORKDIR /app
RUN groupadd --system gestor && useradd --system --gid gestor --no-create-home gestor
COPY --from=compilacion /app/target/Ejercicio5MyAPIGestor-0.0.1-SNAPSHOT.jar app.jar
USER gestor
EXPOSE 8081
# La conexion a la base se configura con DB_URL, DB_USER y DB_PASSWORD (ver deploy/docker-compose.yml).
HEALTHCHECK --interval=15s --timeout=5s --start-period=60s --retries=5 \
    CMD bash -c 'exec 3<>/dev/tcp/127.0.0.1/8081' || exit 1
ENTRYPOINT ["java", "-XX:MaxRAMPercentage=75", "-jar", "app.jar"]

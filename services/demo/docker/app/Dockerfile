FROM eclipse-temurin:25-jre-alpine

WORKDIR /app

# Download the official OpenTelemetry Java Agent
ADD https://github.com/open-telemetry/opentelemetry-java-instrumentation/releases/latest/download/opentelemetry-javaagent.jar /app/opentelemetry-javaagent.jar

COPY target/*.jar app.jar

# Run Java with the OTel agent attached
ENTRYPOINT ["java", "-javaagent:/app/opentelemetry-javaagent.jar", "-Dotel.experimental.config.file=otel-config.yaml", "-jar", "app.jar"]


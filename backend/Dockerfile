# Stage 1: build the JAR using Maven
FROM maven:3.9.9-eclipse-temurin-17 AS build
WORKDIR /app
COPY pom.xml lombok.config ./
RUN mvn -B dependency:go-offline
COPY src ./src
RUN mvn -B clean package -DskipTests

# Stage 2: run the JAR using only Java
FROM eclipse-temurin:17-jre
WORKDIR /app
RUN useradd --system appuser && mkdir logs && chown appuser logs
COPY --from=build /app/target/spring-erp.jar app.jar
ENV LOGGING_FILE_NAME=/app/logs/application.log
USER appuser
EXPOSE 8080
ENTRYPOINT ["java", "-jar", "app.jar"]
FROM maven:3.9.11-eclipse-temurin-21 AS build
WORKDIR /build
COPY src/payment-service/pom.xml src/payment-service/pom.xml
COPY docs/schema docs/schema
COPY src/payment-service/src src/payment-service/src
RUN mvn -B -ntp -f src/payment-service/pom.xml package -DskipTests
FROM eclipse-temurin:21-jre
WORKDIR /app
COPY --from=build /build/src/payment-service/target/payment-service-1.0.0.jar app.jar
USER 1001
EXPOSE 8084
ENTRYPOINT ["java","-jar","/app/app.jar"]

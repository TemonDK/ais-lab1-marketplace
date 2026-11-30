FROM maven:3.9.11-eclipse-temurin-21 AS build
WORKDIR /build
COPY src/order-service/pom.xml src/order-service/pom.xml
COPY docs/schema docs/schema
COPY src/order-service/src src/order-service/src
RUN mvn -B -ntp -f src/order-service/pom.xml package -DskipTests
FROM eclipse-temurin:21-jre
WORKDIR /app
COPY --from=build /build/src/order-service/target/order-service-1.0.0.jar app.jar
USER 1001
EXPOSE 8083
ENTRYPOINT ["java","-jar","/app/app.jar"]

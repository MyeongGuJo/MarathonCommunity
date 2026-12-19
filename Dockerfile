# ==========================================
# 1. Vue 프론트엔드 빌드
# ==========================================
FROM node:22-bookworm-slim AS frontend-build

WORKDIR /workspace

COPY frontend/package.json frontend/package-lock.json ./frontend/

RUN npm ci --prefix frontend --no-audit --no-fund

COPY . .

ENV NODE_OPTIONS=--max-old-space-size=768
ARG VITE_SSAFY_API_URL=""
ENV VITE_SSAFY_API_URL=${VITE_SSAFY_API_URL}

RUN npm --prefix frontend run build


# ==========================================
# 2. Spring Boot WAR 빌드
# ==========================================
FROM maven:3.9-eclipse-temurin-25 AS backend-build

WORKDIR /workspace

COPY pom.xml .

ENV MAVEN_OPTS="-Xms128m -Xmx1200m"

RUN mvn -B -DskipTests dependency:go-offline

COPY src ./src

# Vue 빌드 결과물을 Spring 정적 리소스에 반영
COPY --from=frontend-build \
    /workspace/src/main/resources/static/ \
    ./src/main/resources/static/

RUN mvn -B -DskipTests package


# ==========================================
# 3. Spring Boot 실행 이미지
# ==========================================
FROM eclipse-temurin:25-jre AS backend-runtime

WORKDIR /app

RUN useradd --system --uid 10001 --create-home appuser

COPY --from=backend-build \
    --chown=10001:10001 \
    /workspace/target/*.war \
    /app/app.war

ENV JAVA_TOOL_OPTIONS="-XX:InitialRAMPercentage=10.0 -XX:MaxRAMPercentage=65.0 -Duser.timezone=Asia/Seoul"

USER 10001

EXPOSE 8080

ENTRYPOINT ["java", "-jar", "/app/app.war"]


# ==========================================
# 4. Nginx 실행 이미지
# ==========================================
FROM nginx:stable-alpine AS nginx-runtime

COPY --from=frontend-build \
    /workspace/src/main/resources/static/ \
    /usr/share/nginx/html/

COPY deploy/nginx/default.conf \
    /etc/nginx/conf.d/default.conf

EXPOSE 80

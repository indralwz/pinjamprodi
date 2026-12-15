FROM debian:bookworm-slim AS build
ARG FLUTTER_VERSION=3.47.9
ENV CI=true FLUTTER_SUPPRESS_ANALYTICS=true TAR_OPTIONS=--no-same-owner PATH="/opt/flutter/bin:${PATH}"
RUN apt-get update && apt-get install -y --no-install-recommends ca-certificates curl git unzip xz-utils libglu1-mesa && rm -rf /var/lib/apt/lists/*
RUN git clone --depth 1 --branch "$FLUTTER_VERSION" https://github.com/flutter/flutter.git /opt/flutter
WORKDIR /src
COPY frontend/pubspec.yaml frontend/pubspec.lock ./
RUN flutter config --no-analytics && flutter pub get
COPY frontend/ ./
RUN flutter build web --release --no-web-resources-cdn --no-wasm-dry-run --dart-define=ENABLE_DEMO_LOGIN=false

FROM python:3.12-slim
ENV PYTHONDONTWRITEBYTECODE=1 PYTHONUNBUFFERED=1 PINJAMPRODI_DEMO=0 PINJAMPRODI_STATIC_DIR=/app/web PINJAMPRODI_DATA_DIR=/var/data
WORKDIR /app/api
COPY api/requirements.txt ./
RUN pip install --no-cache-dir -r requirements.txt && mkdir -p /var/data && chown 10001:10001 /var/data && chmod 700 /var/data
COPY api/app/ app/
COPY db/pinjamprodi.sql /app/db/pinjamprodi.sql
COPY --from=build /src/build/web/ /app/web/
USER 10001:10001
EXPOSE 8000
CMD ["sh", "-c", "exec uvicorn app.main:app --host 0.0.0.0 --port \"${PORT:-8000}\" --proxy-headers"]

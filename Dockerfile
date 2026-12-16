# syntax=docker/dockerfile:1
# Panache 浏览器工作台：Flutter Web（构建期生成）+ Rust HTTP 服务 + 运行时镜像
# 上游 deploy/rust/Dockerfile 要求先在宿主机跑 build-flutter-web.py；这里把它并进多阶段构建。

# ---------- 1) Flutter Web 静态页面：与目标架构无关，固定在构建机原生架构上只跑一次 ----------
FROM --platform=$BUILDPLATFORM debian:bookworm-slim AS web
ARG FLUTTER_VERSION=3.47.5
ENV DEBIAN_FRONTEND=noninteractive LANG=C.UTF-8
RUN apt-get update \
 && apt-get install -y --no-install-recommends ca-certificates curl git python3 unzip xz-utils zip \
 && rm -rf /var/lib/apt/lists/*
RUN git clone --depth 1 --branch ${FLUTTER_VERSION} https://github.com/flutter/flutter.git /opt/flutter \
 && git config --system --add safe.directory /opt/flutter
ENV PATH="/opt/flutter/bin:/opt/flutter/bin/cache/dart-sdk/bin:${PATH}"
WORKDIR /source
COPY . .
RUN flutter config --no-analytics \
 && flutter precache --web \
 && python3 scripts/build-flutter-web.py

# ---------- 2) Rust 服务端：按目标架构编译 ----------
FROM rust:1.94.1-bookworm AS server
WORKDIR /source
COPY Cargo.toml Cargo.lock VERSION ./
COPY crates ./crates
RUN cargo build --locked --release -p handwriting-server

# ---------- 3) 运行时 ----------
FROM debian:bookworm-slim
RUN useradd --uid 10001 --create-home handwriting && mkdir /data && chown handwriting /data
WORKDIR /opt/handwriting
COPY --from=server /source/target/release/handwriting-server ./
COPY --from=web /source/app/build/web ./web
COPY assets/font_assets ./font_assets
COPY VERSION LICENSE ./
COPY crates/handwriting-core/NOTICE ./NOTICE
COPY crates/handwriting-core/licenses ./licenses
COPY assets/licenses ./licenses
USER handwriting
ENV HANDWRITING_LISTEN_ADDR=0.0.0.0:5006 \
    HANDWRITING_DATA_DIR=/data
EXPOSE 5006
VOLUME ["/data"]
ENTRYPOINT ["/opt/handwriting/handwriting-server"]

# Panache NAS 镜像（多架构自动构建）

为 [SXP-Simon/Panache](https://github.com/SXP-Simon/Panache) 的浏览器工作台（Rust HTTP 服务 + Flutter Web）打的多架构镜像。
上游 `deploy/rust/Dockerfile` 只编译 Rust，Web 静态文件要宿主机装 Flutter 预先生成；本仓库用多阶段 Dockerfile 把两步都放进构建流程，NAS 只负责拉镜像运行。

- 镜像：`ghcr.io/panda-995/panache-nas:latest`（`linux/amd64` + `linux/arm64`）
- 上游版本：`v1.26.0`（见 `.github/workflows/build.yml` 的 `UPSTREAM_REF`，并同步 `VERSION` 标签）
- 触发：push `main` 或 Actions 页面手动 `workflow_dispatch`

## NAS 部署

```bash
docker compose -f compose.yml up -d
```

首次启动前编辑 `compose.yml`：

1. `HANDWRITING_ACCESS_TOKEN`：换成 `openssl rand -hex 32` 生成的 64 位十六进制串。
2. `HANDWRITING_ALLOWED_ORIGINS`：填实际访问来源（如 `http://192.168.1.10:5006` 或反代域名 `https://write.example.com`），不能写 `*`。

数据（SQLite 任务元数据 + 生成结果）在命名卷 `panache-data` 的 `/data`；容器以 UID 10001 运行，建议用命名卷而不是 bind mount。

远程访问需 HTTPS 反向代理：保留 Host、转发 WebSocket Upgrade，并把 `HANDWRITING_ALLOWED_ORIGINS` 设为该域名。网页端登录用 Basic auth（用户名任意，密码为令牌）。

## 私有包拉取

如果 GHCR 包是私有的，先登录：

```bash
echo <带 read:packages 权限的 GitHub 令牌> | docker login ghcr.io -u Panda-995 --password-stdin
```

## 升级上游

1. 修改 `.github/workflows/build.yml` 里的 `UPSTREAM_REF` 为新版本标签（如 `v1.27.0`）。
2. 提交到 `main`（或手动触发 workflow），等待双架构镜像构建完成。
3. NAS 上 `docker compose pull && docker compose up -d`。

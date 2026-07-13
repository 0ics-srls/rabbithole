# Rabbithole MCP server — stdio MCP + browser canvas.
#
# Build from the REPO ROOT (BuildKit — the sibling Dockerfile.dockerignore applies):
#   docker build -f docker/mcp/Dockerfile -t rabbithole-mcp .
#
# The server speaks MCP over STDIO. Two ways to run the image:
#   - locally:  docker run -i --rm ... rabbithole-mcp        (stdio, default CMD)
#   - cluster:  override command to `supergateway --stdio ...` (see DEPLOY-CLUSTER.md)
#
# Multi-stage: the build stage needs devDependencies (esbuild); playwright is a
# devDep whose postinstall downloads browser binaries — skip that, it is only
# used by local tests. The runtime stage installs prod+optional deps only.

# Debian slim (glibc) — the optional @napi-rs/canvas native dep ships reliable
# prebuilt glibc binaries; on alpine/musl PDF page rendering may be unavailable.
FROM node:20-slim AS build
WORKDIR /app
ENV PLAYWRIGHT_SKIP_BROWSER_DOWNLOAD=1
COPY package.json package-lock.json ./
RUN npm ci
COPY . .
# Explicit --outdir builds only the server-side browser bundles (client.js,
# frozen-client.js, katex.css, dompurify.js) and skips the standalone web app,
# which the MCP server never serves.
RUN node build.mjs --outdir=dist

FROM node:20-slim
WORKDIR /app
ENV NODE_ENV=production

# Optional: fonts improve PDF page rendering via @napi-rs/canvas. Uncomment if
# server-side ingest_pdf will actually be used (PDFs present on the pod).
# RUN apt-get update && apt-get install -y --no-install-recommends fontconfig fonts-liberation \
#   && rm -rf /var/lib/apt/lists/*

COPY package.json package-lock.json ./
RUN npm ci --omit=dev && npm cache clean --force

# Bake the stdio→Streamable HTTP bridge into the image — never `npx -y` at pod
# start (unpinned version + npm registry dependency on every restart).
# Pin the exact version you validated.
RUN npm install -g supergateway@3

COPY bin ./bin
COPY src ./src
COPY --from=build /app/dist ./dist

# Headless: never try to spawn a browser inside the container.
ENV RABBITHOLE_NO_BROWSER=1
# Persist holes on a mounted volume instead of the container's ephemeral FS.
ENV RABBITHOLE_DIR=/data
RUN mkdir -p /data && chown node:node /data
VOLUME ["/data"]

USER node

# The per-session canvas server binds 127.0.0.1:<random> by default; the
# cluster deployment sets RABBITHOLE_BIND_HOST/RABBITHOLE_CANVAS_PORT (code
# change, see DEPLOY-CLUSTER.md §3). Ports are documented there, not EXPOSEd
# here, because they depend on the run mode.

CMD ["node", "bin/mcp-server.js"]

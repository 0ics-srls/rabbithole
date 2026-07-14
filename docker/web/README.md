# Nasadenie web appky (rabbithole.ing štýl) na cluster

Statická browser appka: marketing na `/`, canvas na `/app`. Všetok stav
(holes, API kľúče) žije v prehliadači návštevníka (IndexedDB) — server je čistý
statický hosting, bezstavový, ľubovoľne škálovateľný.

## Build & lokálny beh

```bash
docker compose -f docker/web/docker-compose.web.yml up -d --build
# http://localhost:8090      (site)
# http://localhost:8090/app  (canvas app)
```

Všetko web-related žije v `docker/web/`: `Dockerfile.web` (multi-stage:
`scripts/build-publish.mjs` → nginx-unprivileged), `Dockerfile.web.dockerignore`
(BuildKit, musí ležať vedľa Dockerfile; hlavný `.dockerignore` vylučuje
`website/`, tento nie), nginx conf + generátor gateway proxy, compose. Build
context je koreň repa.

## Agent gateway (claude-code-chat) — same-origin proxy

CSP appky povoľuje `connect-src` len `'self'`, známych providerov a localhost.
Aby appka mohla volať tvoj rabbithole-gateway (OpenAI-compatible endpoint
v claude-code-chat API), musí byť **na rovnakej doméne**. Preto nginx v tomto
image vie proxovať `/v1/*`:

```bash
GATEWAY_UPSTREAM=http://api:4444 docker compose -f docker-compose.web.yml up -d
```

V Settings appky: preset **Custom**, base_url `https://<host>/v1`, API key =
kľúč z claude-code-chat `keys` modulu, model = meno agenta (viď gateway plán
v claude-code-chat `tasks/12-rabbithole-gateway/`).

## Fetch proxy (voliteľné)

URL-ingest zdrojov blokujúcich CORS (arXiv PDF…) potrebuje fetch proxy
(`workers/fetch-proxy` — Cloudflare Worker, GET-only allowlist). Buď ju nasaď
cez `wrangler deploy` a origin zapeč do buildu:

```bash
docker build -f Dockerfile.web --build-arg RABBITHOLE_PROXY_URL=https://<worker-url> -t rabbithole-web .
```

alebo ju vynechaj — pasted markdown, PDF upload (client-side) a `.rabbithole`
import fungujú aj bez nej; používateľ si proxy vie doplniť v Settings.

## Kubernetes poznámky

- Deployment bez volume, replicas podľa chuti, port 8080 (nginx-unprivileged,
  uid 101 — vyhovuje `runAsNonRoot`).
- Probes: `GET /healthz` (readiness aj liveness).
- Ingress: štandardný TLS host → service:8080. Ak gateway proxuješ cez ingress
  namiesto nginx env (`/v1` path → claude-code-chat service), `GATEWAY_UPSTREAM`
  nechaj prázdny — dôležité je len to, aby `/v1` bol na rovnakej doméne ako appka.
- SSE cez ingress: pre `/v1` path vypni buffering
  (`nginx.ingress.kubernetes.io/proxy-buffering: "off"`, read-timeout ≥ 600 s).

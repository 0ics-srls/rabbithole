#!/bin/sh
# Generates the optional /v1 gateway proxy location from GATEWAY_UPSTREAM.
# Runs via the nginx image's /docker-entrypoint.d mechanism before nginx starts.
#
# proxy_pass goes through a variable + resolver so the upstream hostname is
# resolved per-request, not at startup — a static proxy_pass makes nginx exit
# with [emerg] when the gateway container/pod isn't up yet (verified).
set -e

OUT=/etc/nginx/conf.d/gateway.locations

if [ -n "${GATEWAY_UPSTREAM:-}" ]; then
  # Container DNS works in both Docker (127.0.0.11) and Kubernetes (cluster DNS).
  RESOLVER=$(awk '/^nameserver/ { print $2; exit }' /etc/resolv.conf)
  cat > "$OUT" <<EOF
location /v1/ {
    resolver ${RESOLVER} valid=30s;
    set \$rabbithole_gateway "${GATEWAY_UPSTREAM}";
    proxy_pass \$rabbithole_gateway;
    proxy_http_version 1.1;
    proxy_set_header Host \$host;
    proxy_set_header X-Forwarded-For \$proxy_add_x_forwarded_for;
    proxy_set_header X-Forwarded-Proto \$scheme;
    proxy_set_header Connection "";
    # SSE: stream deltas immediately, keep long generations alive
    proxy_buffering off;
    proxy_cache off;
    proxy_read_timeout 3600s;
    proxy_send_timeout 3600s;
}
EOF
  echo "gateway: proxying /v1/ -> ${GATEWAY_UPSTREAM} (resolver ${RESOLVER})"
else
  : > "$OUT"
  echo "gateway: GATEWAY_UPSTREAM not set, /v1 proxy disabled"
fi

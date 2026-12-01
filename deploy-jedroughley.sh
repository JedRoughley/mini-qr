#!/usr/bin/env bash
# Build this fork and publish it at https://jedroughley.com/qr/ (static files on the proxy, CT 103;
# routing lives in the jedroughley.com repo). Run from the repo root in Git Bash.
set -euo pipefail
PROXMOX=root@192.168.4.136
CT=103
cd "$(dirname "$0")"
npx --yes pnpm@10 install --frozen-lockfile
npx --yes pnpm@10 run build          # uses .env.production
tmp=$(mktemp -d); trap 'rm -rf "$tmp"' EXIT
( cd dist && tar -czf "$tmp/qr.tgz" --owner=0 --group=0 . )
scp -q "$tmp/qr.tgz" "$PROXMOX:/root/qr.tgz"
ssh "$PROXMOX" "pct push $CT /root/qr.tgz /root/qr.tgz && rm /root/qr.tgz && \
  pct exec $CT -- bash -c 'set -e; rm -rf /var/www/qr.new && mkdir -p /var/www/qr.new && \
    tar --no-same-owner -xzf /root/qr.tgz -C /var/www/qr.new && chmod -R a+rX /var/www/qr.new && \
    { [ -d /var/www/qr ] && mv /var/www/qr /var/www/qr.old || true; } && \
    mv /var/www/qr.new /var/www/qr && rm -rf /var/www/qr.old /root/qr.tgz && echo deployed'"

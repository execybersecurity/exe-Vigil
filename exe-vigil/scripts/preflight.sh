#!/usr/bin/env bash
# preflight.sh — environment check for an exe Vigil / ARTEX Docker-Compose install.
# Run from the repo root before `docker compose up -d`. Read-only; changes nothing.
set -u
cd "$(cd "$(dirname "$0")/.." && pwd)"

ok(){   printf '\033[32m[+]\033[0m %s\n' "$*"; }
warn(){ printf '\033[33m[!]\033[0m %s\n' "$*"; }
bad(){  printf '\033[31m[x]\033[0m %s\n' "$*"; FAIL=1; }
FAIL=0

printf '\n  exe Vigil — pre-flight\n\n'

if command -v docker >/dev/null 2>&1; then
  if docker info >/dev/null 2>&1; then ok "Docker daemon reachable."; else bad "Docker is installed but not running — start Docker Desktop/Engine."; fi
else bad "Docker not found — install Docker Desktop (Win/macOS) or Docker Engine (Linux)."; fi

if docker compose version >/dev/null 2>&1; then ok "docker compose v2 available."
elif command -v docker-compose >/dev/null 2>&1; then warn "Only legacy docker-compose found — v2 (docker compose) recommended."
else bad "docker compose not available."; fi

if [ -f .env ]; then
  ok ".env present."
  grep -q '^POSTGRES_PASSWORD=..' .env 2>/dev/null && ok "POSTGRES_PASSWORD set." || bad "POSTGRES_PASSWORD missing/empty in .env."
  grep -q '^ARTEX_RUNNER_TOKEN=..' .env 2>/dev/null && ok "ARTEX_RUNNER_TOKEN set." || bad "ARTEX_RUNNER_TOKEN missing/empty in .env."
else bad ".env missing — run: cp .env.example .env  and fill it in."; fi

port_busy(){ (exec 3<>"/dev/tcp/127.0.0.1/$1") >/dev/null 2>&1 && { exec 3>&- 3<&-; return 0; } || return 1; }
if port_busy 8787; then warn "Port 8787 is already in use (another panel?)."; else ok "Panel port 8787 is free."; fi

for img in artex-worker:local artex-egress-proxy:local; do
  if docker image inspect "$img" >/dev/null 2>&1; then ok "Image present: $img"
  else warn "Image missing: $img — build with: docker compose --profile build-only build artex-worker artex-egress-proxy"; fi
done

echo
[ "$FAIL" = "0" ] && ok "Pre-flight passed." || bad "Pre-flight found blocking issues above."
exit "$FAIL"

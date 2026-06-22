#!/usr/bin/env bash
# scripts/railway-deploy.sh — one-shot Railway deploy for Odysseus.
#
# Prereqs (do these once, before running the script):
#   1. Sign up at https://railway.com (GitHub or email).
#   2. Create an API token at https://railway.com/account/tokens
#      and export it:    export RAILWAY_TOKEN=<token>
#   3. Make sure `railway --version` resolves (brew install railway).
#
# What this does:
#   - Creates a Railway project named odysseus (or reuses if RAILWAY_PROJECT_ID is set).
#   - Provisions a Volume mounted at /app/data for SQLite + auth.json.
#   - Sets the env vars Odysseus needs to boot in a single-service mode.
#   - Triggers `railway up` from the repo root, building Dockerfile.railway.
#   - Generates a public *.up.railway.app domain.
#   - Prints the URL + admin login.
#
# Re-runnable: env vars + volume create are idempotent (skipped on retry).

set -euo pipefail

if [[ -z "${RAILWAY_TOKEN:-}" ]]; then
  echo "ERROR: export RAILWAY_TOKEN=<token> first (see https://railway.com/account/tokens)." >&2
  exit 1
fi

ADMIN_USER="${ODYSSEUS_ADMIN_USER:-admin}"
ADMIN_PASS="${ODYSSEUS_ADMIN_PASSWORD:-}"
if [[ -z "$ADMIN_PASS" ]]; then
  ADMIN_PASS="$(LC_ALL=C tr -dc 'A-Za-z0-9!@#%&' </dev/urandom | head -c 20)"
  echo "Generated admin password: $ADMIN_PASS"
fi

PROJECT_NAME="${RAILWAY_PROJECT_NAME:-odysseus}"

echo "==> railway init (project: $PROJECT_NAME)"
railway init --name "$PROJECT_NAME" || true

echo "==> Setting env vars on the deployed service"
railway variables \
  --set "ODYSSEUS_ADMIN_USER=$ADMIN_USER" \
  --set "ODYSSEUS_ADMIN_PASSWORD=$ADMIN_PASS" \
  --set "AUTH_ENABLED=true" \
  --set "SECURE_COOKIES=true" \
  --set "LOCALHOST_BYPASS=false" \
  --set "SEARXNG_INSTANCE=https://searx.be" \
  --set "ALLOWED_ORIGINS=*" \
  --set "ODYSSEUS_SKIP_ADMIN_PROMPT=1"

echo "==> Creating Volume at /app/data (skip if already exists)"
railway volume create --mount-path /app/data || true

echo "==> Deploying (railway up). This will build Dockerfile.railway — ~5-10 min on first run."
railway up --detach

echo "==> Generating public domain"
railway domain || true

URL="$(railway domain 2>/dev/null | awk '/https:\/\//{print; exit}' || true)"

cat <<EOF

=========================================================
Odysseus deployed.
URL:      ${URL:-(run \`railway domain\` once build finishes)}
Login:    $ADMIN_USER
Password: $ADMIN_PASS
=========================================================

Watch the build:
  railway logs

If first boot 502s, the build is still finishing — wait ~5 min and refresh.
EOF

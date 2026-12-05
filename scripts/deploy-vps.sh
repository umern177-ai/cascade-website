#!/usr/bin/env bash
# One-command site update on the Hostinger VPS.
# Run inside /var/www/cascade:   bash scripts/deploy-vps.sh
# Pulls the latest code, rebuilds, restarts the app. Admin data
# (data/admin/*.json) is never touched by this script.
set -euo pipefail
cd "$(dirname "$0")/.."

echo "==> 1/4 Pull latest code"
git pull --ff-only

echo "==> 2/4 Install dependencies"
npm ci

echo "==> 3/4 Build (takes a few minutes)"
npm run build

echo "==> 4/4 Restart app via PM2"
if pm2 describe cascade > /dev/null 2>&1; then
  pm2 restart cascade
else
  pm2 start npm --name cascade -- start
  pm2 save
fi

echo "==> Done. Site updated at $(date)"

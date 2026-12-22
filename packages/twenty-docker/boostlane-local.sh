#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"

# Keep the CRM database, uploads and credentials in a dedicated Lima VM.
vm=boostlane-crm
if ! limactl shell --workdir /tmp "$vm" true 2>/dev/null; then
  if limactl list --format '{{.Name}}' | grep -Fxq "$vm"; then
    limactl start --yes "$vm"
  else
    limactl start --yes --name="$vm" --memory=5 --cpus=3 --disk=15 --mount-none template:docker
  fi
fi

limactl shell --workdir /tmp "$vm" bash -ec '
  umask 077
  mkdir -p ~/boostlane
  cd ~/boostlane
  cat > docker-compose.yml
  if [ ! -e .env ]; then
    {
      echo SERVER_URL=http://localhost:3030
      echo STORAGE_TYPE=local
      echo PG_DATABASE_PASSWORD="$(openssl rand -hex 32)"
      echo ENCRYPTION_KEY="$(openssl rand -base64 32)"
      echo APP_SECRET="$(openssl rand -base64 32)"
    } > .env.new
    mv .env.new .env
  fi
  cat > docker-compose.override.yml <<YAML
services:
  server:
    ports: !override
      - "127.0.0.1:3030:3000"
    healthcheck:
      start_period: 4m
YAML
  docker compose up -d --wait --wait-timeout 420
' < docker-compose.yml
echo 'Open http://localhost:3030 to use Twenty.'

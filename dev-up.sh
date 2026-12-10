#!/usr/bin/env bash
# One command for a local Ledgine: Postgres, the API and the web app, with the fictional
# Northwind demo estate loaded. Safe to run again; it keeps the data and fills in what is missing.
set -euo pipefail
cd "$(dirname "$0")"

say() { printf '%s\n' "$*"; }
die() { printf 'dev-up: %s\n' "$*" >&2; exit 1; }

command -v docker >/dev/null || die "Docker is not installed."

# A Docker context that points at another machine would build and publish the stack there.
if [ -z "${DOCKER_CONTEXT:-}" ]; then
  endpoint=$(docker context inspect --format '{{.Endpoints.docker.Host}}' "$(docker context show)" 2>/dev/null || true)
  case "$endpoint" in
    ssh://*)
      if docker context inspect desktop-linux >/dev/null 2>&1; then
        export DOCKER_CONTEXT=desktop-linux
        say "The active Docker context is remote; using desktop-linux."
      else
        die "The active Docker context is remote ($endpoint). Switch to a local one, or set DOCKER_CONTEXT."
      fi
      ;;
  esac
fi
docker info >/dev/null 2>&1 || die "The Docker daemon is not running. Start Docker Desktop and run this again."

# Compose builds from sibling checkouts of the API and the web app.
for repo in ledgine-api ledgine-app-web; do
  if [ ! -d "../$repo" ] && [ -z "${LEDGINE_API_SRC:-}${LEDGINE_WEB_SRC:-}" ]; then
    say "Cloning $repo next to this folder."
    git clone --depth 1 "https://github.com/ledgine/$repo.git" "../$repo" \
      || gh repo clone "ledgine/$repo" "../$repo" -- --depth 1 \
      || die "Could not clone ledgine/$repo. Clone it next to this folder, or set LEDGINE_API_SRC and LEDGINE_WEB_SRC."
  fi
done

if [ ! -f .env ]; then
  say "Writing .env with fresh secrets for a local demo."
  cp .env.example .env
  key="ledgine_$(openssl rand -hex 4)_$(openssl rand -hex 24)"
  sed -i.bak \
    -e "s|^DB_PASSWORD=.*|DB_PASSWORD=$(openssl rand -hex 24)|" \
    -e "s|^AUTH_SECRET=.*|AUTH_SECRET=$(openssl rand -base64 32)|" \
    -e "s|^BOOTSTRAP_API_KEY=.*|BOOTSTRAP_API_KEY=$key|" \
    -e "s|^DEV_LOGIN=.*|DEV_LOGIN=true|" \
    -e "s|^SEED_DEMO=.*|SEED_DEMO=true|" \
    .env
  rm -f .env.bak
fi

get() { sed -n "s/^$1=//p" .env | head -1; }
key=$(get BOOTSTRAP_API_KEY)
[ -n "$key" ] || die "BOOTSTRAP_API_KEY is empty in .env; set it to sign in locally."
api_port=$(get API_PORT); api_port=${api_port:-8000}
web_port=$(get WEB_PORT); web_port=${web_port:-3000}

docker compose up -d --build --wait --wait-timeout 300

total=$(curl -fsS -o /dev/null -D - -H "X-API-Key: $key" "http://localhost:$api_port/api/v1/items?limit=1" \
  | tr -d '\r' | sed -n 's/^[Xx]-[Tt]otal-[Cc]ount: //p')
if [ "${total:-0}" -lt 100 ] && [ "${SKIP_DEMO:-}" != "1" ]; then
  say "Loading the Northwind demo estate (a few minutes the first time)."
  docker compose exec -T api python -m importer.demo --api http://127.0.0.1:8000 --key "$key" --jobs 8
fi

cat <<DONE

Ledgine is up.
  Web   http://localhost:$web_port   (use localhost, not 127.0.0.1; sign in with the key below)
  API   http://localhost:$api_port/api/v1   docs: http://localhost:$api_port/docs
  Key   $key

Point the CLI and the MCP server at it:
  export LEDGINE_API_URL=http://localhost:$api_port
  export LEDGINE_API_KEY=$key

Stop with: docker compose down      Reset the data with: docker compose down -v
DONE

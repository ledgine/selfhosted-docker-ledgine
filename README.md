# Ledgine self-hosted (Docker)

[Repository wiki](wiki/README.md)

**Part of [Ledgine](https://github.com/ledgine): one ledger for what you hold, one engine for what you run.** The whole Ledgine stack on one machine with Docker Compose: Postgres, the API and the web app.

**Quick start.** Copy `.env.example` to `.env`, fill in the secrets, then `docker compose up -d --build`. [First run](#first-run) has the details.

**Related repositories.** [API](https://github.com/ledgine/ledgine-api) · [Web app](https://github.com/ledgine/ledgine-app-web) · [MCP server](https://github.com/ledgine/ledgine-mcp) · [CLI](https://github.com/ledgine/ledgine-cli) · [Mac app](https://github.com/ledgine/ledgine-app-swift) · [Windows app](https://github.com/ledgine/ledgine-app-csharp) · [Azure Terraform](https://github.com/ledgine/terraform-azurerm-ledgine) · [AWS Terraform](https://github.com/ledgine/terraform-aws-ledgine) · [Organization profile and architecture](https://github.com/ledgine/.github)

The whole Ledgine stack on one machine with Docker Compose: Postgres 16, the API and the web app. The API applies its migrations when it starts.

Until the images are published, Compose builds them from checkouts of `ledgine-api` and `ledgine-app-web` next to this folder. Point `LEDGINE_API_SRC` and `LEDGINE_WEB_SRC` elsewhere if they live somewhere else, or set `LEDGINE_API_IMAGE` and `LEDGINE_WEB_IMAGE` to published images.

## Local demo in one command

For a local look with the fictional Northwind estate loaded, run:

```
./dev-up.sh
```

It clones the API and web checkouts next to this folder if they are missing, writes a `.env` with fresh secrets and a bootstrap key, builds and starts the stack, loads the demo estate when the database is empty, and prints the web address, the key and the environment lines for the CLI and MCP server. Open the web app at `http://localhost:3000`, not `127.0.0.1`, which the app treats as another host. It uses the `desktop-linux` Docker context when the active one points at another machine. Running it again keeps the data.

## First run

For a new installation, copy the settings template:

```
cp .env.example .env
```

Fill in `DB_PASSWORD` and `AUTH_SECRET`. For a first look without single sign-on, also set a bootstrap key, turn on key sign-in and load the demo domain. Make a key with:

```
echo "ledgine_$(openssl rand -hex 4)_$(openssl rand -hex 24)"
```

and put it in `.env` with:

```
BOOTSTRAP_API_KEY=<the key>
DEV_LOGIN=true
SEED_DEMO=true
```

Keep an existing bootstrap key when upgrading. If you pin an older API image that predates
Ledgine key support, generate new bootstrap keys for that image with the `cellar_` prefix.

Build and start everything:

```
docker compose up -d --build
```

Open http://localhost:3000 and sign in with the key. The API answers on http://localhost:8000; its contract is `openapi/v1.yaml` in ledgine-api.

## Reaching it from other machines

The ports listen on 127.0.0.1 only. To serve other machines, put a reverse proxy with TLS in front, set `WEB_URL` to its address, and only then set `BIND_ADDRESS`. Turn key sign-in off first: `DEV_LOGIN=false` and no `BOOTSTRAP_API_KEY`.

## Single sign-on

Fill in the `OIDC_*`, `ENTRA_*` and `LEDGINE_API_SCOPE` settings from your identity provider's app registration, then set `DEV_LOGIN=false` and remove `BOOTSTRAP_API_KEY`. Name the first platform admins by their user id in `PLATFORM_ADMIN_SUBJECTS`, as a JSON list.

## Data

The first-run template names the database and user `ledgine` and the Docker volume `ledgine_db`. `LEDGINE_DB_VOLUME` selects the Docker volume mounted by the `db` service. Back up the database with:

```
docker compose exec db sh -c 'pg_dump -U "$POSTGRES_USER" "$POSTGRES_DB"' > ledgine.sql
```

## Upgrading from the Cellarum names

Keep your existing `.env` when upgrading. Before stopping the old stack, record the database
volume from the existing checkout. Use your current Compose flags and environment, including
any custom project name.

```sh
docker inspect --type container \
  --format '{{range .Mounts}}{{if eq .Destination "/var/lib/postgresql/data"}}{{.Name}}{{end}}{{end}}' \
  "$(docker compose ps --all --quiet db)"
```

The original project used `cellarum_db` by default. If the command reports a different volume
name, set `LEDGINE_DB_VOLUME` to that exact name in the environment used by the upgraded stack.
Keep the database user and name already in use. Compose still uses `cellarum` for each one if
those settings were omitted.

The Compose project now defaults to `ledgine`. Stop the old stack from its existing checkout
without removing volumes so the replacement containers can use the ports.

```
docker compose down
```

Then pull this version and start again.

```
docker compose up -d --build
```

The `CELLARUM_*` settings (`CELLARUM_API_SRC`, `CELLARUM_WEB_SRC`, `CELLARUM_API_IMAGE`, `CELLARUM_WEB_IMAGE`, `CELLARUM_API_SCOPE`) still work when the `LEDGINE_*` ones are not set. The web container is given `LEDGINE_*` names; it still reads the earlier `CELLARUM_*` ones if an older image is used. If the images are still published as `cellarum-*`, set `LEDGINE_API_IMAGE` and `LEDGINE_WEB_IMAGE` to those names.

To load an existing Snipe-IT inventory, use the importer in ledgine-api against this stack's API.

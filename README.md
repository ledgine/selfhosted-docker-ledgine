# Cellarum self-hosted (Docker)

[Repository wiki](wiki/README.md)

The whole Cellarum stack on one machine with Docker Compose: Postgres 16, the API and the web app. The API applies its migrations when it starts.

Until the images are published, Compose builds them from checkouts of `cellarum-api` and `cellarum-app-web` next to this folder. Point `CELLARUM_API_SRC` and `CELLARUM_WEB_SRC` elsewhere if they live somewhere else, or set `CELLARUM_API_IMAGE` and `CELLARUM_WEB_IMAGE` to published images.

## First run

Copy the settings template:

```
cp .env.example .env
```

Fill in `DB_PASSWORD` and `AUTH_SECRET`. For a first look without single sign-on, also set a bootstrap key, turn on key sign-in and load the demo domain. Make a key with:

```
echo "cellar_$(openssl rand -hex 4)_$(openssl rand -hex 24)"
```

and put it in `.env` with:

```
BOOTSTRAP_API_KEY=<the key>
DEV_LOGIN=true
SEED_DEMO=true
```

Build and start everything:

```
docker compose up -d --build
```

Open http://localhost:3000 and sign in with the key. The API answers on http://localhost:8000; its contract is `openapi/v1.yaml` in cellarum-api.

## Reaching it from other machines

The ports listen on 127.0.0.1 only. To serve other machines, put a reverse proxy with TLS in front, set `WEB_URL` to its address, and only then set `BIND_ADDRESS`. Turn key sign-in off first: `DEV_LOGIN=false` and no `BOOTSTRAP_API_KEY`.

## Single sign-on

Fill in the `OIDC_*`, `ENTRA_*` and `CELLARUM_API_SCOPE` settings from your identity provider's app registration, then set `DEV_LOGIN=false` and remove `BOOTSTRAP_API_KEY`. Name the first platform admins by their user id in `PLATFORM_ADMIN_SUBJECTS`, as a JSON list.

## Data

The database lives in the `db` volume. Back it up with:

```
docker compose exec db pg_dump -U cellarum cellarum > cellarum.sql
```

To load an existing Snipe-IT inventory, use the importer in cellarum-api against this stack's API.

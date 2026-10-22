# Cellarum Docker stack wiki

The self-hosted stack runs PostgreSQL, the Cellarum API and the web app together using Docker Compose.

## Read first

- [Setup and configuration](../README.md)
- [Compose services, mounts and ports](../docker-compose.yml)
- [Environment template](../.env.example)
- [Cellarum API](https://github.com/cellarum/cellarum-api)
- [Cellarum web app](https://github.com/cellarum/cellarum-app-web)

## Architecture

Compose can build from sibling API and web checkouts or use configured container images. Pin compatible application revisions when reproducing an installation. The API owns migrations, authorization and operational records; the web app presents that API.

PostgreSQL data is retained in the database volume. Container replacement and database reset are separate operations. The README documents backup commands; keep backups outside version control and verify recovery against an isolated copy.

## Configuration and access

The environment template lists the supported configuration inputs. Generate actual passwords and authentication secrets for the installation and keep their values out of source, wiki pages and issue reports. Choose the authentication flow supported by the selected API and web revisions.

Published ports bind to loopback by default. The README describes the reverse-proxy, TLS and identity configuration for access from other machines. A local fictional preview and a shared deployment have different access requirements.

## Development and verification

Check the resolved Compose configuration before starting or changing services. Verify database readiness, API startup/migrations and browser sign-in independently. Use fictional data for development and preserve existing data volumes when testing configuration changes.

Deployment automation and environment-specific operating knowledge belong with the installation owner; reusable Compose behavior belongs in this wiki.

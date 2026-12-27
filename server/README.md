# TW Server

## Database

### Initial setup

Start PostgreSQL from the repository root:

```sh
docker compose -f server/docker-compose.yml up -d --wait
```
The root [Makefile](../Makefile) defines db-start and db-stop helpers.

The database is `tw_e2e` at `localhost:5432`. System credentials default to
`tw_system` / `tw_system` (`DATABASE_SYSTEM_USERNAME`, `DATABASE_SYSTEM_PASSWORD`).
Tenant credentials default to `tw_tenant` / `tw_tenant`
(`DATABASE_TENANT_USERNAME`, `DATABASE_TENANT_PASSWORD`).

## Code Style

- Respect existing style.
- Follow `analysis_options.yaml`.
- Prefer primary constructors and declaring parameters.
- JSON:API resource attributes use `snake_case`
- Dart code uses `UpperCamelCase` for classes, `lowerCamelCase` for the rest. 
- Use ALL_CAPS for SQL keywords.
- Prefer `SELECT *` and `RETURNING *` when reading a complete record from one table.
- Always write SQL as multiline text blocks. Split SQL across lines by clause: verb, tables, `WHERE`, and `RETURNING`.


# Repo structure — tasks

## Layers

| Layer / Area | Path | Responsibility |
|---|---|---|
| database | `db/` | Schema migrations and seed data |
| backend | `backend/` | HTTP API, services, repositories |
| frontend | `frontend/` | Web UI (components, pages, API client) |

Dependency rule: frontend -> backend API -> database; never the reverse. Detail per area: `.sdlc/areas/<area>.md`.

## Where things live

- Primary code: `backend/src/`, `frontend/src/`, `db/migrations/`
- Tests: `backend/tests/`, `frontend/src/**/*.test.ts`, `db/tests/`
- Data at rest: local Postgres via `docker compose up db`; read-only queries with `make db-psql`
- Documentation folders: see `folders` in `.sdlc/sdlc-config.yml`

## Entry points

`backend/src/main.py` (API app), `frontend/src/main.tsx` (UI bootstrap), `db/migrations/` (ordered SQL).

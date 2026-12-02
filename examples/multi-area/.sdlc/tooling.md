# Tooling — tasks

## Fresh worktree setup

`make bootstrap` (runs `uv sync` in `backend/`, `npm ci` in `frontend/`).

## Run / query

- API: `make run-backend` · UI: `make run-frontend` · DB: `docker compose up db`
- Read-only DB inspection: `make db-psql`

## Required tools

`uv`, `node` 20+, `docker`.

## Environment variables (names only)

`DATABASE_URL`, `API_BASE_URL`.

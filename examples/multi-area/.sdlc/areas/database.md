# Area — database

## Scope
- `db/migrations/` — ordered SQL migrations
- `db/seeds/` — dev seed data

## Entry points
- `db/migrations/README.md` — numbering and naming rules
- `db/migrations/0042_add_projects.sql` — most recent migration (style reference)

## Build and validate
- `make db-migrate-test` (applies all migrations to a throwaway database and runs `db/tests/`)

## Standards
- One migration per change, forward-only; name `NNNN_<verb>_<noun>.sql`.
- Every new column is nullable or has a default; destructive changes need an explicit decision record.

## Patterns
```sql
-- 0043_add_task_due_date.sql
ALTER TABLE tasks ADD COLUMN due_date date;
CREATE INDEX idx_tasks_due_date ON tasks (due_date);
```

## Forbidden zones
- `backend/` — ORM models and repositories belong to the backend area.

## Handoff notes
- Backend consumes new columns through `backend/src/repositories/`; list new columns and nullability in the PR so `backend` and tests can mock them.

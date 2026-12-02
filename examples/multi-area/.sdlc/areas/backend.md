# Area — backend

## Scope
- `backend/src/` — API routes, services, repositories
- `backend/tests/` — unit and API tests

## Entry points
- `backend/src/main.py` — app wiring
- `backend/src/routes/tasks.py` — canonical route module
- `backend/src/services/task_service.py` — canonical service
- `backend/src/repositories/task_repository.py` — data access

## Build and validate
- `cd backend && uv run pytest -q && uv run ruff check . && uv run mypy src`

## Standards
- Layering: routes -> services -> repositories; routes never touch SQL.
- Errors map to RFC 7807 problem responses in one handler.

## Patterns
```python
@router.get("/tasks/{task_id}")
def get_task(task_id: UUID, svc: TaskService = Depends(...)) -> TaskOut:
    return svc.get(task_id)
```

## Forbidden zones
- `db/migrations/` — schema changes belong to the database area.
- `frontend/` — UI and API client belong to the frontend area.

## Handoff notes
- Endpoint contracts are documented in `specs/api.md`; frontend and tests consume the OpenAPI schema at `/openapi.json` (mock the service layer, not the repository).

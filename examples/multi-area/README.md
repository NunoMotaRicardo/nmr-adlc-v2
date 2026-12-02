# Example — multi-area repo (`database` + `backend` + `frontend`)

A filled-in `.sdlc/` for a small task-tracker app (illustrative values only). Use it as the reference for `setup` output.

```
examples/multi-area/.sdlc/
├── sdlc-config.yml      # role standalone, areas.sequence, quality gates
├── repo-structure.md    # layers + dependency rule (fallback reference)
├── quality-gates.md
├── tooling.md
└── areas/
    ├── database.md
    ├── backend.md
    └── frontend.md
```

How `pm` uses it: a Request "add task due dates" is sliced into one sub-issue per area — `database` (migration, wave 1) → `backend` (service + endpoint, wave 2, `Depends On` the database sub-issue) → `frontend` (UI, wave 3). `coder` receives only its area file and entry points.

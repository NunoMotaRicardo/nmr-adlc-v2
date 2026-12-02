# Area — frontend

## Scope
- `frontend/src/` — components, pages, API client
- `frontend/src/**/*.test.ts` — component and client tests

## Entry points
- `frontend/src/main.tsx` — bootstrap
- `frontend/src/api/client.ts` — typed API client
- `frontend/src/components/TaskList.tsx` — canonical component

## Build and validate
- `cd frontend && npm run lint && npm run typecheck && npm test -- --run`

## Standards
- Function components + hooks; server state via the API client only.
- No inline styles; use design tokens from `frontend/src/theme.ts`.

## Patterns
```tsx
export function TaskList({ tasks }: { tasks: Task[] }) {
  return <ul>{tasks.map(t => <li key={t.id}>{t.title}</li>)}</ul>;
}
```

## Forbidden zones
- `backend/`, `db/` — owned by other areas; request contract changes through a sub-issue.

## Handoff notes
- Tests mock `api/client.ts`, never `fetch` directly.

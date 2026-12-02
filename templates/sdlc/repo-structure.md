# Repo structure — <repo>

<!-- Architectural layout and ownership map for this repository.
     Documentation folder paths (`plans`, `decisions`, `specs`, `user_docs`) live in `.sdlc/sdlc-config.yml`
     under `folders` — do not duplicate them here. Replace every <...>. -->

## Layers

<!-- The layers of this repository, top-down, and the import dependency rule between them.
     For non-code repos (e.g. operations or infra), list the top-level functional areas instead. -->

| Layer / Area | Path | Responsibility |
|---|---|---|
| <layer> | `<path/>` | <one line> |

Dependency rule: <e.g. "API -> Application -> Domain / Infrastructure; inward only" or "N/A">.

## Where things live

- Primary code / artifacts: `<path/>`
- Tests / validators: `<path/>` (structure & naming convention)
- Data at rest (if any), and how to query it read-only: `<path or mechanism, or none>`
- Documentation folders: see `folders` in `.sdlc/sdlc-config.yml`

## Entry points

<!-- Main modules, CLIs, services, playbooks, or workflows, and how a request/task flows through them. -->

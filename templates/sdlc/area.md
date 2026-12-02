# Area — <area-name>

<!-- Copy to `.sdlc/areas/<area-name>.md`. One file per area (e.g. database, backend, frontend).
     `coder` reads ONLY this file plus the listed entry points. Keep it under ~80 lines (hot file).
     Replace every <...>; mark unknowns `<TODO: ...>` rather than guessing. -->

## Scope
<!-- Paths/modules this area owns. -->
- `<path/>` — <one line>

## Entry points
<!-- The few files to read first (3–6). -->
- `<path/file>` — <why>

## Build and validate
<!-- Exact command(s) to build and validate this area alone. Full gates stay in `quality_gates.*`. -->
- `<command>`

## Standards
<!-- Conventions specific to this area (naming, error handling, layering). Link, don't copy, repo-wide rules. -->
- <rule>

## Patterns
<!-- One short canonical example (≤15 lines) of how this area does its typical thing. -->
```<lang>
<example>
```

## Forbidden zones
<!-- What belongs to another area. `coder` reports instead of touching these. -->
- `<path/>` — owned by `<other-area>`

## Handoff notes
<!-- How the next area / tests consume this one: signatures, contracts, what to mock. -->
- <note>

---
name: brainstorm
description: >
  Relentless one-question-at-a-time interview that takes a diffuse idea to a set of resolved
  work items sharing one goal. Use when the user wants to open or shape an analyst plan,
  stress-test a design or decision, asks to be grilled, or an analyst work item's next step
  is brainstorm.
---

# Brainstorm

Interview the user **relentlessly** until shared understanding is confirmed and the idea resolves into concrete work items. Walk one decision branch at a time; write no files. Return your findings to `/analyst` (or `/pm` when shaping a direct Request).

Resolve folder paths from `folders.{plans,decisions,specs,user_docs}` in `.sdlc/sdlc-config.yml` (legacy fallback: `.sdlc/repo-structure.md` Folders table, or `specs`, `wiki/plans`, `wiki`, `null`).

## Ground Rules

- **One question at a time.** State your recommended answer first, then ask the user to confirm, correct, or pick an alternative. Never make the user do your framing.
- **Look before you ask.** Check nearby code, `<specs>/`, `<decisions>/`, `<user_docs>/`, or the active item's detail file before asking something already discoverable. Do not scan `<plans>/archive/` or `artifacts/` unless pointed to a specific file.
- **Relentless means every branch.** Continue until every open branch — including ones that surfaced mid-session — is confirmed or explicitly deferred with a reason.

## Two Entry Points

- **Opening an initiative / shaping a Request** — drive toward the shared goal first, then split independent findings into work items.
- **Advancing one work item** — `/analyst` sends a single item plus its detail file. Stay inside that item; flag questions belonging to sibling items in your report rather than resolving them out of scope.

## Resolving into Work Items

A finding is its own work item when **it can be handed to someone carrying no context on the others**. For each work item, capture:
- the finding or open question;
- why it is independent;
- dependencies it has or creates (by work-item title);
- its concrete **next step** — `brainstorm`, `research`, `prototype`, `diagnose`, `decide`, `record-decision`, or `file-request` — picked by what the item actually lacks.

## Completion

Stop when every decision branch is confirmed and you can state either one coherent Request ready for `/pm` or a set of independently actionable work items for `/analyst`, each with its next step and any deliberately open questions.

**Friction check:** before finishing, if any plugin instruction was ambiguous, contradictory or forced an improvised step, record it per `../improve/capture.md`; otherwise add nothing.

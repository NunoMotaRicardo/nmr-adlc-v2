---
name: research
description: >
  Investigate one concrete question against primary sources and return cited findings.
  Use when an answer turns on an external fact — library semantics, an API's real behavior,
  a spec, a data format — or when an analyst plan item or research issue calls for research.
---

# Research

Answer one question from **primary sources**, and cite every claim. Write no files yourself; return cited findings to `/analyst` (or post as a comment on a `research` issue if invoked directly on one).

Resolve folder paths from `folders.{plans,decisions,specs,user_docs}` in `.sdlc/sdlc-config.yml` (legacy fallback: `.sdlc/repo-structure.md` Folders table).

Spin heavy reading up as a **background subagent** where supported so the user keeps working.

## The Question

One question, stated in a single sentence before reading starts. If the request carries several questions, name them, research the one that unblocks the work item, and report the rest as still open.

## Primary Sources Only

Follow every claim back to the source that owns it:
- **Library or API behavior** → its source code and official docs at the exact version pinned in this repo's manifest/lockfile. Blog posts are not primary evidence.
- **Data format or provider semantics** → provider documentation plus a real sample from the actual store or endpoint.
- **This repo's behavior** → actual code, `<specs>/*.md`, and git history — not secondary prose describing the code.
- **Standards and specs** → the spec text itself.

Any claim supported only by a secondary write-up must be explicitly flagged **as secondhand**, naming the primary source that could not be reached.

## Report

Return per question:
- **The answer** — stated plainly.
- **The evidence** — URL, file path and line, version, or quoted command output for every claim.
- **Impact** — how the answer changes the work item's shape, scope, or next step.
- **What stayed open** — unresolved questions and what would settle them.

**Friction check:** before finishing, if any plugin instruction was ambiguous, contradictory or forced an improvised step, record it per `../improve/capture.md`; otherwise add nothing.

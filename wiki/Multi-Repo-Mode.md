# Multi-Repo Mode

**adlc** supports both single-repo (`role: standalone`) and multi-repo (`role: project` + one or more `role: target` repos) setups using the exact same `.sdlc/` contract.

For any growing platform — or when you want **private planning + public code** — separating a code-free **`project` repo** from its managed **`target` repos** (code, operations, IaC/deployment, CLI, docs) keeps code repositories clean and prevents plans, retired history, and prototype artifacts from ever polluting coding context or CI triggers.

---

## The Three Repository Roles

```text
parent-workspace/
├── my-project/          # role: project  — plans/, wiki/ (human docs + decisions/), .sdlc/repos.yml
├── my-backend/          # role: target (kind: code)       — src/, tests/, specs/, project_repo pointer
├── my-frontend/         # role: target (kind: code)       — src/, tests/, specs/, project_repo pointer
├── my-operations/       # role: target (kind: operations) — ops skill, recipes, runbooks, project_repo pointer
├── my-infra/            # role: target (kind: infra)      — declarative IaC, topology specs, project_repo pointer
└── my-plugin/           # role: tooling                   — shared tooling; never receives project issues
```

### Core Routing Rule
> **An issue is always filed in the repository whose PR closes it.**

GitHub's `Closes #N` automation is repo-local. Code, ops, and infra issues are filed directly in their owning `target` repo — never in the `project` repo.

### Private Project, Public Target
If the `project` repo is private or internal and a `target` repo is public, the target's sub-issues, PRs and commits are public. They are written in fresh words that stand alone: links to private records are allowed, quotes and copies are not. `setup` warns about the pairing and `pm` checks it before filing sub-issues.

---

## Bidirectional Multi-Repo Wiring (`repos.yml` ↔ `project_repo`)

### 1. Project repo → Target repos (`.sdlc/repos.yml`)
Created in the `role: project` repo (see [`templates/sdlc/repos.yml`](https://github.com/NunoMotaRicardo/nmr-adlc-v2/blob/main/templates/sdlc/repos.yml)):

```yaml
repos:
  - name: backend
    owner: your-org
    clone_url: https://github.com/your-org/my-backend.git
    path: my-backend          # Resolved as sibling checkout: ../my-backend
    role: target              # target (receives issues/PRs) | tooling (never routed to)
    kind: code                # [OPTIONAL] code | operations | infra | docs
    notes: Core API and storage service.

  - name: operations
    owner: your-org
    clone_url: https://github.com/your-org/my-operations.git
    path: my-operations
    role: target
    kind: operations
    notes: Production operations skill, recipes, runbooks, and reports.

  - name: infra
    owner: your-org
    clone_url: https://github.com/your-org/my-infra.git
    path: my-infra
    role: target
    kind: infra
    notes: Declarative IaC and deployment topology.

  - name: dev-tooling
    owner: your-org
    clone_url: https://github.com/your-org/my-dev-tooling.git
    path: my-dev-tooling
    role: tooling
    notes: Shared workflow plugin — never receives project issues.
```

*(Legacy `role: application` is accepted as an alias for `target`. Include the `project` repo itself as `role: target`, `kind: docs` only if docs tasks are routed to it.)*

### 2. Target repo → Project repo (`project_repo` in `.sdlc/sdlc-config.yml`)
Every managed `role: target` repo carries a back-pointer to its owning `project` repo:

```yaml
role: target
project_repo:
  slug: "your-org/my-project"
  path: "../my-project"
folders:
  plans: null
  decisions: null
  specs: "specs"          # or null for non-code/ops repos
  user_docs: null
```

This makes multi-repo navigation bidirectional: tools running inside a `target` repo immediately know where plans, unified `decisions/`, and cross-repo docs live — without guessing.

---

## Safety Guarantees & Conventions

1. **Only `role: target` repos receive issues.** Entries marked `role: tooling` are never routed to.
2. **Each `target` repo owns its own `.sdlc/`.** Consumers read **that target repo's** `sdlc-config.yml` and `repo-structure.md` for its GitHub slug, `folders`, layers, LOC ceiling, and quality gates.
3. **Fail loudly on missing checkouts.** Clone each sibling repo listed in `repos.yml` yourself using `clone_url`. If a sibling checkout is missing, consumers stop with a hard error — never falling back to the `project` repo's config.
4. **All decisions live in the `project` repo (`wiki/decisions/`).** Zero duplicate ADRs inside `target` repos; `target` repo `CLAUDE.md` and `specs/` link to decision records by full GitHub URL when needed.
5. **Cross-repo issue references** always use `owner/repo#N` (bare `#N` is only used inside the repo owning the issue).
6. **Issue chooser routing (`contact_links`):** In the `project` repo, `.github/ISSUE_TEMPLATE/config.yml` routes humans clicking *New Issue* directly to each `target` repo's issue picker (while keeping `idea.yml`, `research.yml`, and `docs-task.yml` available locally).
7. **Shared GitHub Project v2 board:** Copy the same `github.project` block into each `target` repo's `sdlc-config.yml` (which `setup` offers automatically via `project_repo`). Issues from every `target` repo land on one shared board using their full target-repo URLs.
8. **Batch implementation:** One PR can only close issues in its own repo, so `implement` batch mode splits mixed-repo issue sets by repository.
9. **Audits:** `/audit` in the `project` repo asks which repo to measure (or takes the one you name) and reads it from its sibling checkout. A repo that uses another's contracts declares it in `audit.producers` ([details](Repository-Configuration#audit-metrics-sdlcaudityml)).

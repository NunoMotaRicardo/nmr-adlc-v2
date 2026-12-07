# adlc-v2 — Agentic Developer Lifecycle

Welcome to the documentation for **adlc-v2** (`nmr-adlc-v2`), a tool-neutral plugin implementing an autonomous, multi-identity Agentic Developer Lifecycle (ADLC) for GitHub repositories.

**adlc** separates software delivery into **three clear layers**: an **optional upstream discovery layer** (`analyst`), a **human-facing delivery control plane** (`pm`), and an **autonomous execution loop** (`coder` → `tester` → `reviewer`) backed by dedicated GitHub App identities and native GitHub `CODEOWNERS` guardrails.

```mermaid
flowchart LR
    subgraph Optional["Optional Upstream (project repo)"]
        Analyst["analyst\n(plans/ + decisions/)\nbrainstorm · research · prototype · diagnose"]
    end

    subgraph Control["Your Main Control Plane (project repo)"]
        Req["PM Request\n(feature · bug · improvement · security · platform)"]
        PM["pm\nSlice → Track → Acceptance Audit"]
        Review["Review\n(blocking — needs you)"]
        SignOff["Sign-Off\n(non-blocking — acknowledge & close)"]
    end

    subgraph Auto["Autonomous Delivery Loop (target repos)"]
        Coder["coder agent\n(worktree · TDD · specs · PR)"]
        Tester["tester agent\n(adversarial & edge-case tests)"]
        Rev["reviewer agent\n(two-axis review · APPROVE & auto-merge)"]
    end

    Analyst -->|files Request| Req
    Req --> PM
    PM -->|"parallel fan-out / batch"| Coder
    Coder --> Tester --> Rev
    Rev -->|REQUEST_CHANGES| Coder
    Rev -->|"APPROVE + CI green\n(auto-merge)"| PM
    Rev -.->|"Escalation / CODEOWNERS"| Review
    PM -->|"gaps / ambiguous"| Review
    PM -->|"all ACs verified"| SignOff
```

---

## Core Philosophy

1. **You manage at the PM Request layer — not every PR.** Normal coding PRs flow autonomously through `coder` → `tester` → `reviewer` (auto-merged once approved, CI is green, and threads are resolved). You only look at two tiny queues: **`Review`** (needs your input; blocks dependents) and **`Sign-Off`** (PM-verified and non-blocking; skim the Acceptance Report and close whenever you want). **Only you close PM Requests.**
2. **Optional upstream planning.** Big, diffuse initiatives use **`analyst`** (`plans/` + `brainstorm`/`research`/`prototype`/`diagnose` + `decisions/`). Clear features, bugs, improvements, security fixes, and platform tasks skip `analyst` and go straight to **`pm`**.
3. **Separate GitHub App identities & native guardrails.** Giving `analyst`, `pm`, `coder`, `tester`, and `reviewer` separate GitHub Apps provides least-privilege permissions, clear audit trails, and real GitHub `APPROVE` reviews (GitHub forbids self-approval). Sensitive paths are protected cryptographically by **`.github/CODEOWNERS`**.
4. **Hot vs. cold context separation.** Code repos stay lean (typed code + `# why` docstrings + modular ≤150-line `specs/`). Project repos preserve complete history and non-Markdown prototype `artifacts/` in cold storage while keeping active indexes tiny (~1.5k tokens).
5. **Tool-neutral Skills & Agents.** Ships 11 Agent Skills (`skills/`) and 5 dedicated fresh-context Agent definitions (`agents/`) for Claude Code, Antigravity, Gemini CLI, Codex, Copilot CLI, and Cursor.

---

## Documentation Guide

### Getting Started
| Page | What you'll learn |
|---|---|
| **[Installation & Setup](Installation-and-Setup)** | Installing the plugin, running `setup`, creating the 5 GitHub Apps, and configuring GitHub branch rulesets & `CODEOWNERS`. |
| **[Workflow Overview](Workflow-Overview)** | The three-layer lifecycle, human queues (`Review` vs. `Sign-Off`), escalation guardrails, and ownership matrix. |

### The Lifecycle
| Page | What you'll learn |
|---|---|
| **[Discovery & Exploration](Discovery-and-Exploration)** | Optional upstream ideation & discovery with `analyst`, `brainstorm`, `research`, `prototype`, and `diagnose`. |
| **[Planning & PM](Planning-and-PM)** | Managing PM Requests (`feature`, `bug`, `improvement`, `security`, `platform`), slicing, Acceptance Audits, and non-blocking `Sign-Off`. |
| **[Implementation Loop](Implementation-Loop)** | Autonomous delivery via `coder`, `tester`, and `reviewer` agents: tiered pipelines, parallel fan-out, sequential batch, and auto-merge. |
| **[PR Review & Feedback](PR-Review-and-Feedback)** | Unified two-axis `reviewer` agent, incremental re-reviews, escalation triggers, and PR comment feedback triage. |

### Configuration & Architecture
| Page | What you'll learn |
|---|---|
| **[Repository Configuration (`.sdlc/`)](Repository-Configuration)** | File-by-file guide to `sdlc-config.yml` (`role`, `folders`, `identities`, `auto_merge`), `CODEOWNERS`, and GitHub Issue/PR templates. |
| **[Documentation & Specs](Documentation-and-Specs)** | How `plans`, `decisions`, `specs`, and `user_docs` separate hot agent context from cold permanent records. |
| **[Agent CI Setup](Agent-CI)** | Optional `ci.provider: agent`: `/ci-setup`, install Docker/Podman, choose or build the CI image, configure `ci.*`, the `ci` bot and the required `adlc/ci` status check. |
| **[Multi-Repo Mode](Multi-Repo-Mode)** | Separating a `project` repo from managed `target` repos (code, operations, IaC, docs) via `repos.yml` and `project_repo`. |

### Reference
| Page | What you'll learn |
|---|---|
| **[Skills Reference](Skills-Reference)** | Quick lookup table for all 13 skills, 6 agents, 7 bot identities, and common prompts, plus how to [report plugin feedback](Skills-Reference#plugin-feedback-loop). |

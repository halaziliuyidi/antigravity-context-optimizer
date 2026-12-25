# Workspace Engineering Constitution (`AGENTS.md`)

> Keep this root `always_on` file strictly under 100 lines (< 1,500 tokens). Never use `@[label](path)` eager full-text inlining here; reference detailed specs using plain-text relative paths or lazy-loaded `.agents/rules/*.md` files.

## 1. Top-Level Workspace Topology
- `apps/` or `clients/` — End-user client applications (scoped rules auto-load via `.agents/rules/` `glob` triggers).
- `services/` or `packages/` — Core domain logic, shared libraries, and backend APIs.
- `docs/` — Architectural specifications (read on demand only when relevant to the active task).
- `.agents/` — Custom subagents (`agents/`), lazy-loaded rules (`rules/`), and black-box skills (`skills/`).

## 2. Non-Negotiable Global Guardrails
- ** Architecture & Boundaries**: Respect module boundaries and dependency direction; never leak UI/transport types into pure domain logic.
- **Minimal Blast Radius**: Touch only files directly required by the approved task or `/plan`; do not perform drive-by formatting on unrelated modules.
- **Type & Error Discipline**: Zero silent error swallowing; preserve backward compatibility on public API contracts unless explicitly instructed otherwise.
- **Security & Secrets**: Never hardcode credentials, tokens, or private endpoints in source files or logs.

## 3. Automated Workflow Routing (Mandatory)
1. **Isolated Codebase Exploration (`codebase-scout`)**:
   Whenever a task requires tracing call chains, locating implementations, or mapping contracts across more than 2 unknown files, the main session MUST NOT blindly search and read large files directly. Delegate immediately to `codebase-scout` via `invoke_subagent`.
2. **Isolated Silent Verification (`qa-verifier`)**:
   After completing code edits, the main session MUST NOT run raw verbose build, lint, or test commands in its own terminal. Always delegate verification to `qa-verifier` via `invoke_subagent`. For subsequent re-checks within the same session, message the existing `Idle` `qa-verifier` instance to reuse its warm context.
3. **Zero-Prose State Handoffs**:
   Never generate narrative work-summary Markdown files to disk unless explicitly requested by the user. Rely on `git status`, `git diff --stat`, and approved Implementation Plan Artifacts as the single source of truth.

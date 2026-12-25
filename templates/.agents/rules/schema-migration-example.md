---
trigger: model_decision
description: "Load this rule ONLY when creating or modifying database schema migrations, persistent storage models, or public RPC/REST wire protocols."
---

# Database Migration & Wire Protocol Guardrails

> Example `trigger: model_decision` rule: exposes only its 1-sentence `description` at session start and loads full instructions only when the planner detects schema or wire-contract work.

1. **Additive-First Compatibility**: Prefer backward-compatible additive changes (nullable columns, new optional fields) over destructive renames or column drops.
2. **Idempotent & Reversible Migrations**: Every forward migration script must include safe existence checks or a corresponding down-migration rollback path.
3. **Index & Lock Safety**: Avoid full-table blocking index builds on high-cardinality tables without concurrent index creation flags.
4. **Verification**: Delegate migration syntax checks and contract regression tests to `qa-verifier`.

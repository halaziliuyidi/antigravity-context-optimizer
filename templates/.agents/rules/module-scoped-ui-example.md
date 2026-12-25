---
trigger: glob
globs: "**/clients/web/**"
description: "Frontend UI/UX, design token enforcement, responsive layout guardrails, and isolated verification rules for clients/web."
---

# Frontend Module Guardrails (`clients/web`)

> Example `trigger: glob` rule: consumes **0 tokens** during backend or infrastructure tasks and mounts automatically only when files matching `**/clients/web/**` are accessed.

## 1. Design Tokens & Component Reuse
- Never hardcode raw hex/RGB colors or ad-hoc spacing values; consume semantic tokens from the shared theme system exclusively.
- Reuse established layout primitives and atomic UI components before introducing new wrapper elements.

## 2. Layout Stability & Accessibility
- Prevent horizontal text squeeze on narrow viewports: flex rows with trailing action buttons must set the primary text container to `flex: 1; min-width: 0` with text truncation, keeping action buttons `flex-shrink: 0`.
- Respect `prefers-reduced-motion: reduce` across all transitions and micro-interactions.

## 3. Isolated Verification Alignment
- After modifying files under `clients/web/`, **never run raw verbose `npm run build` / `pnpm build` directly in the main chat window**.
- Delegate typechecking and build verification to the `qa-verifier` subagent via the `quiet-verify` black-box skill.

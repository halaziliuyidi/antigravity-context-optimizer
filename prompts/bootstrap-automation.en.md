# One-Click Automated Bootstrap Prompt (English)

Open a fresh chat session inside your repository in the **Google Antigravity App**, copy the prompt block below, and send it. Review and approve the generated Implementation Plan Artifact to deploy the full context-isolation setup automatically.

---

## Step 1: Bootstrap Deployment Prompt (Copy & Paste)

```markdown
/plan You are the AI Developer Productivity Architect for this repository. Build a fully automated, ultra-low-context-overhead Antigravity engineering setup for this workspace—eliminating main-thread blind file searches, raw verbose terminal commands, and manual cross-window QA handoffs.

Automatically adapt everything to this repository's actual tech stack and operating system (do not hardcode unrelated toolchains). Generate an Implementation Plan across these 5 phases and execute upon approval:

### Phase 1: Lightweight Environment & Rule Audit (Do NOT read business source code)
1. Inspect only root build/package manifests, OS environment, and existing `AGENTS.md`, `GEMINI.md`, and `.agents/` directories.
2. Identify the project's actual core verification commands (build/compile checks, lint/typecheck, unit/integration tests).
3. Audit existing rules:
   - Remove `@[label](path)` eager full-text inlining from always-on rules and flag any high-burn `always_on` rules that force narrative Markdown handoff reports on every turn;
   - Verify `.agents/rules/` follows 1-level flat directory scanning and uses valid `snake_case` `trigger` values (`always_on` | `model_decision` | `glob` | `manual`);
   - Check all `glob` rules for trailing instructions that force the main chat to run raw verbose full builds, and schedule them for alignment; schedule any legacy `.agents/workflows/` for migration to `.agents/skills/`.

### Phase 2: Build the "Silent Verification Black-Box Skill"
Create a progressive-disclosure skill package under `.agents/skills/quiet-verify/`:
1. Write OS-appropriate wrapper scripts in `.agents/skills/quiet-verify/scripts/`:
   - Wrap [Static/Compile Checks] and [Test Execution] (accepting optional module or test-name filter arguments);
   - Force quiet/short output modes in underlying tools to strip progress bars, build chatter, and passing test logs;
   - On success, output a single line: `[PASS] <stage> verified`. On failure, extract only core diagnostics (`file:line: reason`) and hard-truncate output to at most the first 25 errors + 1 summary line.
2. Create `.agents/skills/quiet-verify/SKILL.md`: include valid YAML frontmatter (with exclusion scope in `description` to prevent false triggers) and mandate black-box execution—forbidding agents from reading wrapper script source code unnecessarily or running raw verbose build/test commands in the terminal.

### Phase 3: Deploy Dual Isolated Subagents
Create two custom subagents directly under `.agents/agents/` (CRITICAL: **omit the `tools:` field completely in both YAML headers** so they safely inherit built-in tools without hanging on unmapped names or losing terminal/reply permissions):
1. `.agents/agents/codebase-scout.md`:
   - YAML: `name: codebase-scout`, `subagent: true`, `mainAgent: false`, `commandExecutionPolicy: off`, plus a clear `description`.
   - Prompt: Strict read-only boundary (no file edits); explore in isolated context and return `<= 600` tokens containing file paths, exact line ranges, interface signatures, and blast-radius notes. Never paste large raw code blocks.
2. `.agents/agents/qa-verifier.md`:
   - YAML: `name: qa-verifier`, `subagent: true`, `mainAgent: false`, `commandExecutionPolicy: auto`, `skills: ["//.agents/skills/quiet-verify"]`, plus a clear `description`.
   - Prompt: Never modify business source files; run checks exclusively via `quiet-verify` black-box scripts; digest errors privately and return `<= 500` tokens (`[PASS]` or `[FAIL] file:line + root cause + minimal fix`).

### Phase 4: Wire Automated Delegation Routing into Always-On Rules
Keep the root always-on instruction file (`AGENTS.md` or `GEMINI.md`) under 100 lines total, and append a `<= 15`-line `## Automated Workflow Routing` section (aligning any conflicting verification lines in `glob` rules):
1. **Automated Exploration**: For tracing call chains or locating implementations across >2 unknown files, the main session must delegate to `codebase-scout` via `invoke_subagent` instead of blind searching.
2. **Automated Verification**: After code edits, the main session must never run raw verbose build/test commands in its own terminal; it must delegate to `qa-verifier` (re-waking the existing `Idle` `qa-verifier` instance for incremental re-runs in the same session).
3. **Zero-Prose Handoffs**: Never generate narrative work-summary Markdown files unless explicitly asked; rely on `git status / git diff --stat` and Plan Artifacts as the single source of truth.

### Phase 5: Direct Smoke-Test Delivery
Once written, invoke the predefined `qa-verifier` directly via `invoke_subagent` (do NOT call `define_subagent` to create a temporary fallback) to run a lightweight `quiet-verify` check. Confirm zero permission fallbacks and clean truncated output, then report the updated file list and final line count of the root always-on rule file.
```

---

## Step 2: 30-Second Verification Smoke Test (Optional)

Open a **brand-new everyday chat session** and send this single sentence to confirm zero-touch automation works out of the box:

```markdown
Map out the initialization call chain of our core entry module and run a quick static/compile health check on the workspace (do not modify any files).
```

### Expected Behavior:
1. A **Subagent Status Pill** appears automatically above the chat input—the main agent delegates exploration to `codebase-scout` rather than dumping 15 file reads into your main thread.
2. Next, it invokes `qa-verifier` directly (without creating any temporary fallback subagent) to execute `quiet-verify`.
3. Your main conversation receives only crisp coordinates + `[PASS]`, keeping main-thread context consumption near zero.

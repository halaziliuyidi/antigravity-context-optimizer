# Antigravity Context & Token Optimizer

**English** | [简体中文](./README.zh-CN.md)

[![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg)](./LICENSE)
[![Platform: Google Antigravity](https://img.shields.io/badge/Google-Antigravity-4285F4.svg)](https://antigravity.google/docs/)
[![Static Payload](https://img.shields.io/badge/Always--On_Rules-%3C1%2C500_Tokens-2ea043.svg)](#3-pillar-1-aggressive-static-payload-slimming-80-baseline-reduction)
[![PRs Welcome](https://img.shields.io/badge/PRs-welcome-brightgreen.svg)](./CONTRIBUTING.md)

> A battle-tested, language-agnostic **Context Engineering & Token Optimization Architecture** for **Google Antigravity** on medium-to-large codebases. Built to permanently eliminate Turn-1 context exhaustion, auto-compact death spirals, and manual multi-window copy-paste workflows.

---

## Table of Contents

1. [Why You Need This (Symptoms & Outcomes)](#1-why-you-need-this-symptoms--outcomes)
2. [Architecture Overview](#2-architecture-overview)
3. [Root-Cause Anatomy: Where Are Your Tokens Actually Burning?](#3-root-cause-anatomy-where-are-your-tokens-actually-burning)
4. [Pillar 1: Aggressive Static Payload Slimming (>80% Baseline Reduction)](#4-pillar-1-aggressive-static-payload-slimming-80-baseline-reduction)
5. [Pillar 2: Silent Verification Black-Box Skill (Killing Stdout Floods)](#5-pillar-2-silent-verification-black-box-skill-killing-stdout-floods)
6. [Pillar 3: Native Subagent Physical Isolation (Ending Manual Window-Hopping)](#6-pillar-3-native-subagent-physical-isolation-ending-manual-window-hopping)
7. [Pillar 4: In-Session "Context Surgery" Playbook](#7-pillar-4-in-session-context-surgery-playbook)
8. [Quick Start: One-Click Bootstrap or Manual Templates](#8-quick-start-one-click-bootstrap-or-manual-templates)
9. [Repository Structure](#9-repository-structure)

---

## 1. Why You Need This (Symptoms & Outcomes)

Once a project scales beyond a toy prototype, most Antigravity developers hit the exact same context wall:

- **Context Starvation on Turn 1**: You open a fresh chat window, send a single prompt, and watch your context meter and AI credits plummet—sometimes hitting `RESOURCE_EXHAUSTED` before a single line of code is edited.
- **The Auto-Compact Death Spiral**: A single feature task triggers passive Auto-Compact multiple times mid-flight. Crucial architectural invariants get lost in lossy summaries, leading to *"amnesia edits -> compiler error floods -> another forced Compact."*
- **Acting as a "Human Message Bus"**: You resort to opening a new chat per sub-task, asking the old window to write a Markdown handoff summary to disk, generating a "test startup prompt" to paste into a separate QA window, and saving test reports back to disk. This drains your focus while **multiplying** total token consumption.

By refactoring your workspace around Antigravity's native isolation primitives, you achieve:

- **80%+ reduction in Turn-1 static payload** (keeping always-on rules strictly under `1,500` tokens);
- **Near-zero build and test log pollution** inside your primary conversation thread;
- **Automated physical context isolation** (codebase exploration and test execution run inside isolated subagent sandboxes with zero manual window-switching or narrative handoff diaries).

---

## 2. Architecture Overview

```text
+-------------------------------------------------------------------------+
|                    MAIN CONVERSATION WINDOW (Clean)                     |
|   Always-On Payload < 1,500 Tokens  |  /plan Contract  |  Pure Edits    |
+-------------------+-----------------------------------+-----------------+
                    |                                   |
   invoke_subagent  | (Read-Only Search)                | invoke_subagent (Post-Edit QA)
                    v                                   v
+-------------------------------------+   +---------------------------------------+
|   SUBAGENT: codebase-scout          |   |   SUBAGENT: qa-verifier (Idle-Reuse)  |
|   [Isolated Context Sandbox]        |   |   [Isolated Context Sandbox]          |
|   - Scans 20+ files privately       |   |   - Runs quiet-verify black-box skill |
|   - Discards intermediate noise     |   |   - Digests errors & inspects lines   |
|   - Returns <= 600-token coordinates|   |   - Returns <= 500-token [PASS]/[FAIL]|
+-------------------------------------+   +-------------------+-------------------+
                                                              |
                                                              v
                                          +---------------------------------------+
                                          |   SKILL: quiet-verify Wrapper Scripts |
                                          |   - --quiet / short compiler flags    |
                                          |   - Hard-truncates to top 25 errors   |
                                          +---------------------------------------+
```

---

## 3. Root-Cause Anatomy: Where Are Your Tokens Actually Burning?

### 1. The Single-Turn Request Multiplier
A common misconception is that *"1 user message = 1 injection of always-on rules."* In reality, Antigravity rule loading is **cumulative** (Global + Workspace). Even more importantly, when you send **1 prompt**, the agent executes an internal tool loop (search, read, edit, verify) making **5 to 10 sequential model inference calls** behind the scenes—and **every single internal call re-sends your entire always-on context!**

> **The Math**: If global plugins, MCP schemas, and `always_on` workspace rules total `12,000` tokens, sending a one-sentence question burns **60,000 to 120,000 input tokens** in a single turn.

### 2. Hidden Bombs in Rule Files (Eager Inlining & The Exemption Paradox)
- **The `@[label](path)` Eager Inlining Trap**: Using `@[Architecture](docs/arch.md)` inside an always-on rule eagerly splices the **entire target file's contents** into the system prompt on every inference call.
- **The "Exemption Clause" Paradox**: Appending *"Skip the 6 archiving rules above if this is just a technical Q&A"* at the bottom of a long `always_on` rule forces the model to pay for and read all 6 rules on every internal loop just to reach the exemption line at the end.

### 3. Double Cold-Start Discovery Tax & Context Rot
- **Double Cold-Start Tax**: Every fresh chat window starts with 100% amnesia regarding your codebase topology. You pay output tokens for Window A to write a handoff doc, pay input tokens for Window B to read it, and then pay *again* as Window B re-scans directories and symbol definitions to verify the prose.
- **Context Rot**: AI-written narrative "work summaries" are packed with debugging dead-ends and stale intermediate assumptions. Feeding chained `R1..Rn` summary Markdown files into subsequent windows (`O(N)` snowballing) dilutes attention weights and poisons new reasoning. **In software engineering, the Single Source of Truth (SSOT) is Git Diff and structured contracts—never AI diaries.**

### 4. Raw Terminal Stdout Flooding the Main Thread
Running unfiltered verbose compilers, linters, or full test suites directly in the main chat permanently pins hundreds of lines of progress bars and stack traces into your conversation history as `Tool Output`, pushing the window straight over the passive compaction cliff.

---

## 4. Pillar 1: Aggressive Static Payload Slimming (>80% Baseline Reduction)

**Engineering Golden Rule**: Keep your entire workspace's always-on rules strictly under **`1,500` tokens (`<= 100` lines total)**.

### 1. Audit and Purge Invisible Global Bloat
1. **Disable Unrelated Marketplace Plugins**: Plugins installed from the Antigravity Marketplace are **enabled globally across all projects by default**. A single domain plugin can bundle mandatory `always_on` rules, plugin-level `AGENTS.md` files, and 30+ skill descriptions. Open `Plugins -> Installed` in the left sidebar and click **`Disable`** on everything not actively used by your current repository.
2. **Audit Active Customizations & Truncation Logs**:
   - Inspect `Settings -> Projects -> Customizations` (or `... -> Customizations -> Rules` in the top-right of the Agent panel) to review every active Global (`~/.gemini/`) and Workspace (`.agents/`) rule.
   - Check Antigravity's local `language_server.log`: warnings like `rule truncated from N characters to M characters` indicate severe rule bloat.
3. **Prune Idle MCP Servers**: Disable external MCP servers at the project level unless required for your active sprint.

### 2. Refactor Rule Hierarchy & Lazy-Loading Triggers
- **Hard-Cap Root `AGENTS.md` / `GEMINI.md` at `<= 100` Lines**: Root instruction files are permanently `always_on`. Restrict them to three items only (see [`templates/AGENTS.minimal.md`](./templates/AGENTS.minimal.md)):
  1. **Top-Level Directory Map (`<= 20` lines)**
  2. **Non-Negotiable Global Guardrails (`<= 30` lines)**
  3. **Automated Delegation Routing (`<= 15` lines)**
  Replace all `@[label](path)` links with plain-text relative paths, strip philosophical prose, and remove *"Old vs. New Migration History"* (mentioning deprecated tokens/patterns causes negative anchoring hallucinations).
- **1-Level Flat Directory Rule**: Move domain-specific rules into `.agents/rules/*.md`. Antigravity performs **1-level flat directory scanning** by default—deeply nested files (e.g., `.agents/rules/backend/db.md`) are silently ignored unless explicitly registered in `.agents/rules.json`.
- **Lazy-Loading Trigger Matrix** (YAML enum values must use strict `snake_case`):

| Trigger Type (`trigger`) | Idle Token Cost | Ideal Use Case | Critical Configuration Notes |
| :--- | :--- | :--- | :--- |
| `always_on` | **100% Every Call** | Global routing & critical repo-wide invariants | Cap combined workspace total at `< 1,500` tokens |
| `glob` | **0 Tokens** | Directory-scoped rules (frontend UI, specific microservice) | Set `globs: "**/frontend/**"`; **never instruct the main agent to run raw verbose builds at the end of a `glob` rule** |
| `model_decision` | 1-sentence metadata | Cross-cutting, low-frequency tasks (DB migrations, security audits) | Write a razor-sharp `description` so the planner only loads it when relevant |
| `manual` | **0 Tokens** | Occasional templates or release checklists | Loaded only when explicitly invoked via `@rule-name` |

---

## 5. Pillar 2: Silent Verification Black-Box Skill (Killing Stdout Floods)

Extract all build, lint, typecheck, and test instructions out of always-on rules and encapsulate them into a progressive-disclosure Skill: [`.agents/skills/quiet-verify/SKILL.md`](./templates/.agents/skills/quiet-verify/SKILL.md) (legacy `.agents/workflows/` is deprecated; migrate workflows to `skills/`).

### Core Pattern: Use Scripts as Black Boxes
1. **Zero Idle Body Cost**: At session start, Antigravity only exposes each Skill's `name` and 1-sentence `description` (include explicit exclusion criteria in `description` to prevent false-positive activation).
2. **Extreme Output Denoising**: Place OS-native wrapper scripts under `.agents/skills/quiet-verify/scripts/` (ready-to-use cross-language wrappers for Bash and PowerShell are included in [`templates/`](./templates/.agents/skills/quiet-verify/scripts/verify_quiet.sh)):
   - Enable quiet/short diagnostic flags in underlying tools (`--quiet`, single-line error format) to suppress progress bars, compilation chatter, and passing test logs;
   - **On Success**: Print a single line: `[PASS] <stage> verified`;
   - **On Failure**: Extract only `file:line: core error reason` and **hard-truncate output to the first 25 errors + 1 summary line**.
3. **Black-Box Execution Mandate**: Instruct the agent inside `SKILL.md` to invoke the wrapper script directly as a black box (or pass `--help`), **strictly forbidding it from reading the wrapper script's source code or bypassing it to run raw verbose CLI commands**.

---

## 6. Pillar 3: Native Subagent Physical Isolation (Ending Manual Window-Hopping)

Antigravity allows the parent agent to spawn concurrent subagents via `invoke_subagent`. **Every subagent runs in a brand-new, physically isolated context window.** It can read 25 files or digest raw compiler errors inside its private sandbox, discard the intermediate noise, and **return only a `< 500`-token structured summary to your main chat**.

Deploy two standard custom subagents directly inside `.agents/agents/`:

1. **[`codebase-scout.md`](./templates/.agents/agents/codebase-scout.md) (Read-Only Architecture Scout)**:
   - `commandExecutionPolicy: off`, `subagent: true`, `mainAgent: false`.
   - Explores unknown call chains privately and returns `<= 600` tokens containing file paths, exact line ranges, interface signatures, and blast-radius warnings.
2. **[`qa-verifier.md`](./templates/.agents/agents/qa-verifier.md) (Isolated Test & Build Verifier)**:
   - `commandExecutionPolicy: auto`, `subagent: true`, `mainAgent: false`, `skills: ["//.agents/skills/quiet-verify"]`.
   - Executes checks exclusively via `quiet-verify` wrapper scripts and returns a single-line `[PASS]` or `<= 500`-token root-cause report.

> **Battle-Tested Gotchas (Read Carefully)**:
> 1. **NEVER hand-write a partial `tools:` array in YAML**: Explicitly declaring `tools: [...]` strips all unmentioned default tools. Omitting `run_command` or `send_message` disables terminal access (forcing the parent agent to waste tokens spawning a transient fallback via `define_subagent`), and a single misspelled/unmapped tool name can cause the subagent process to **hang indefinitely**. **Omit `tools:` completely** (keeping `excludeDefaultComponents: false`) to safely inherit the built-in toolset, and enforce read-only boundaries via the system prompt.
> 2. **Set `commandExecutionPolicy: auto` on `qa-verifier`**: Compilers and test runners write incremental metadata to local build cache directories. Leaving `qa-verifier` on `sandbox` often blocks cache writes or stalls unattended runs with repetitive prompts.
> 3. **Zero Cold-Start Re-Verification via `Idle` Subagents**: Completed subagents transition to **`Idle`** rather than terminating, preserving their private context. Wake the existing idle `@qa-verifier` after bug fixes for instant incremental re-testing!

---

## 7. Pillar 4: In-Session "Context Surgery" Playbook

Combine automated isolation with native Antigravity client operations to extend a single chat window's high-IQ lifespan by 3x to 5x:

| Scenario / Milestone | High-Burn Anti-Pattern | Native Antigravity "Context Surgery" | Direct Engineering Payoff |
| :--- | :--- | :--- | :--- |
| **Starting a complex feature** | Prompting vague requirements and iterating via trial-and-error edits | Run **`/plan`** to generate an Implementation Plan Artifact; annotate in the right-hand **Review Panel** before coding | Zero wasted code churn; approved Plan acts as a structured contract |
| **Discovery done, ready to code** | Coding on top of 40k tokens of exploratory discussion | Run **`/compact Retain only confirmed file paths, interface contracts, and edge cases; discard exploration history and implement Step 1`** | Proactively frees >70% capacity at a clean boundary with user-controlled weights |
| **2 failed debugging attempts** | Replying *"Still broken, try another fix"* at the bottom of the thread | Click **`Revert`** on the message card right before the wrong turn, add constraints, and resend | **Physically erases** broken code snapshots and stack traces |
| **Evaluating Option A vs. B** | Implementing Option A in main chat, deleting it, and rewriting Option B | Click **`Fork`** on the decision card to test the risky approach in a parallel branch thread | Isolates experimental dead-ends; keeps mainline context pristine |
| **Quick API / tangent question** | Asking mid-thread and polluting history with unrelated searches | Run **`/btw <your question>`** to open a read-only **Side Question** tab | **0 bytes written** to your main conversation context |
| **Requesting targeted edits** | Describing code locations in prose, forcing full-file re-reads | Pass `@filepath` pointers + highlight lines and press **`Cmd/Ctrl + L` (`Quote`)** | Locks attention onto exact lines without re-reading massive files |
| **Multi-stage epic handoff** | Asking AI to write multi-page Markdown summaries to disk | Make clean `git commit`s per stage; `@`-mention the Plan Artifact in the new session and inspect `git show --stat` | Zero-loss factual handoff in `< 1,000` tokens (use [`milestone-archive`](./templates/.agents/skills/milestone-archive/SKILL.md) only at release freeze) |

---

## 8. Quick Start: One-Click Bootstrap or Manual Templates

### Option A: One-Click Automated Bootstrap (Recommended)
Open a fresh chat window in your project inside the Antigravity App, copy the prompt from **[`prompts/bootstrap-automation.en.md`](./prompts/bootstrap-automation.en.md)** (or **[`prompts/bootstrap-automation.zh-CN.md`](./prompts/bootstrap-automation.zh-CN.md)**), and send it. The agent will inspect your build manifests, adapt `quiet-verify` to your exact toolchain and OS, deploy both subagents, wire up automatic routing, and run a live smoke test.

### Option B: Copy Pre-Built Templates Directly
Copy the contents of [`templates/`](./templates/AGENTS.minimal.md) into your repository root:

```bash
cp templates/AGENTS.minimal.md /path/to/your-repo/AGENTS.md
cp -R templates/.agents /path/to/your-repo/.agents
chmod +x /path/to/your-repo/.agents/skills/quiet-verify/scripts/verify_quiet.sh
```

> Both `verify_quiet.sh` and `verify_quiet.ps1` auto-detect **Rust (`Cargo.toml`)**, **Node/TypeScript (`package.json` with `pnpm`/`yarn`/`bun`/`npm`)**, **Python (`pytest`/`ruff`)**, **Go (`go.mod`)**, and **.NET (`*.sln`/`*.csproj`)**, or accept custom `QUIET_VERIFY_CHECK_CMD` / `QUIET_VERIFY_TEST_CMD` overrides.

---

## 9. Repository Structure

```text
antigravity-context-optimizer/
├── README.md                                              # Main English guide
├── README.zh-CN.md                                        # Simplified Chinese guide
├── CONTRIBUTING.md                                        # Contribution guidelines
├── LICENSE                                                # MIT License
├── .gitignore                                             # Standard ignore rules
├── prompts/
│   ├── bootstrap-automation.en.md                         # One-click bootstrap & smoke-test prompt (EN)
│   └── bootstrap-automation.zh-CN.md                      # One-click bootstrap & smoke-test prompt (ZH)
└── templates/
    ├── AGENTS.minimal.md                                  # <100-line root rules + auto-routing template
    └── .agents/
        ├── agents/
        │   ├── codebase-scout.md                          # Read-only architecture scout subagent
        │   └── qa-verifier.md                             # Isolated QA & build verifier subagent
        ├── rules/
        │   ├── module-scoped-ui-example.md                # Zero-idle-cost `trigger: glob` rule example
        │   └── schema-migration-example.md                # Lazy-loaded `trigger: model_decision` example
        └── skills/
            ├── quiet-verify/
            │   ├── SKILL.md                               # Black-box silent verification skill
            │   └── scripts/
            │       ├── verify_quiet.sh                    # Cross-language Bash truncated wrapper
            │       └── verify_quiet.ps1                   # Cross-language PowerShell truncated wrapper
            └── milestone-archive/
                └── SKILL.md                               # Manual Git-based milestone archiving skill
```

---

## License

Released under the [MIT License](./LICENSE).

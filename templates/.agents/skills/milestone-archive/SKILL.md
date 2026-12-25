---
name: milestone-archive
description: "Manual release-freeze archiving skill. Invoke ONLY when the user explicitly requests `/milestone-archive` to generate a human-readable milestone delivery report from Git history. Never trigger during routine coding, bug fixes, or Q&A."
---

# `milestone-archive` — Zero-Idle-Cost Release Archiving Skill

Replaces wasteful `always_on` narrative reporting rules with an on-demand, Git-grounded release ledger.

## Execution Steps (Only When Explicitly Invoked)

1. **Ground Exclusively in Git Facts**:
   - Inspect `git status --short`, `git log -n 10 --oneline`, and `git diff --stat` (or the commit range specified by the user) rather than relying on conversational memory.
2. **Check Existing Archives Against Overwrite**:
   - List the target archive folder (default `docs/releases/` or `Task/`) before writing to ensure historical milestone reports are never overwritten.
3. **Generate a Concise Factual Ledger**:
   - **Milestone Overview**: Milestone identifier, date, commit range, and completion status.
   - **Key Changed Modules**: Grouped file paths and concise capability descriptions derived from Git stats.
   - **Verification Evidence**: Actual `[PASS]` results returned by `qa-verifier` (`quiet-verify`).
   - **Known Risks / Next Steps**: Explicit follow-up items (or `None`).
   - Do **NOT** append multi-window handoff prompts or narrative debugging diaries.

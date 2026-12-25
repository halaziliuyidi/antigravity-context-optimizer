---
name: quiet-verify
description: "Executes ultra-low-noise static checks, typechecks, builds, and unit/integration tests with automatic 25-error truncation. Use whenever verifying code edits or workspace health; do NOT trigger for pure conceptual Q&A or documentation-only edits."
---

# `quiet-verify` — Silent Black-Box Verification Skill

This skill prevents raw compiler chatter, progress bars, and massive stack traces from flooding the conversation context window.

## Mandatory Black-Box Rules

1. **Use Wrapper Scripts as Pure Black Boxes**:
   - Do **NOT** read the source code of `verify_quiet.sh` or `verify_quiet.ps1` unless debugging the wrapper script itself.
   - Do **NOT** bypass these scripts to run raw verbose `cargo test`, `pnpm build`, `pytest -vv`, or `go test -v` commands in the terminal.
2. **Invoke the OS-Appropriate Script**:

   ### On Linux / macOS / WSL / Git Bash:
   ```bash
   # Run static compile / typecheck / lint verification only
   bash .agents/skills/quiet-verify/scripts/verify_quiet.sh --mode check

   # Run tests (optionally filtered to a specific module or test name)
   bash .agents/skills/quiet-verify/scripts/verify_quiet.sh --mode test --filter "<test_or_module_name>"

   # Run full check + test pipeline
   bash .agents/skills/quiet-verify/scripts/verify_quiet.sh --mode all
   ```

   ### On Windows PowerShell:
   ```powershell
   # Run static compile / typecheck / lint verification only
   powershell -NoProfile -ExecutionPolicy Bypass -File .agents/skills/quiet-verify/scripts/verify_quiet.ps1 -Mode check

   # Run tests (optionally filtered to a specific module or test name)
   powershell -NoProfile -ExecutionPolicy Bypass -File .agents/skills/quiet-verify/scripts/verify_quiet.ps1 -Mode test -Filter "<test_or_module_name>"

   # Run full check + test pipeline
   powershell -NoProfile -ExecutionPolicy Bypass -File .agents/skills/quiet-verify/scripts/verify_quiet.ps1 -Mode all
   ```

3. **Custom Command Overrides (Monorepos / Custom Toolchains)**:
   If a workspace uses a custom build command not covered by auto-detection, pass `QUIET_VERIFY_CHECK_CMD` or `QUIET_VERIFY_TEST_CMD` as environment variables when invoking the script.

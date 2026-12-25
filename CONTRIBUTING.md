# Contributing to Antigravity Context & Token Optimizer

Thank you for helping developers spend fewer tokens and build faster in Google Antigravity!

## High-Impact Contributions We Welcome

1. **Toolchain Adapters for `quiet-verify`**:
   - Improvements to `templates/.agents/skills/quiet-verify/scripts/verify_quiet.sh` and `verify_quiet.ps1` (e.g., cleaner single-line diagnostic parsers for Java/Gradle, Swift, C++/CMake, Zig, Elixir, or Ruby).
2. **Battle-Tested Subagent Templates**:
   - Additional low-overhead custom subagents (such as isolated security auditors or dependency migration scouts).
3. **Real-World Token Benchmarks**:
   - Before-and-after token consumption measurements on large open-source repositories.

## Hard Engineering Constraints for Pull Requests

To ensure our templates remain bug-free across Antigravity versions, please verify the following before opening a PR:

- **1-Level Flat Directory Compliance**: Custom rules under `.agents/rules/` and custom subagents under `.agents/agents/` must follow Antigravity's 1-level discovery layout (`<name>.md` or `<name>/agent.md`).
- **Valid `snake_case` YAML Frontmatter**: Rule triggers must strictly use `always_on`, `glob`, `model_decision`, or `manual`.
- **No Fragile `tools:` Arrays in Subagents**: Do not add partial hand-written `tools:` lists to subagent templates unless `excludeDefaultComponents: true` is intentionally required and every built-in tool name (including `send_message`) has been verified against current Antigravity releases.
- **Bilingual Parity**: When updating core architectural guidance in `README.md` or `prompts/bootstrap-automation.en.md`, please update `README.zh-CN.md` and `prompts/bootstrap-automation.zh-CN.md` accordingly (or note in your PR if you would like maintainer help translating).

## License

By contributing to this repository, you agree that your contributions will be licensed under the [MIT License](./LICENSE).

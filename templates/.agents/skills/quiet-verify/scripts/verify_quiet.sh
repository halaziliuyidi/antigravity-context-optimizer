#!/usr/bin/env bash
# quiet-verify: Cross-language low-noise build & test wrapper for Google Antigravity.
# Suppresses progress chatter and hard-truncates failure diagnostics to protect context windows.

set -uo pipefail

MODE="all"
FILTER=""
MAX_ERRORS=25
WORKDIR="."

usage() {
  cat <<'EOF'
Usage: verify_quiet.sh [--mode check|test|all] [--filter <pattern>] [--workdir <dir>] [--max-errors <N>]

Environment Overrides:
  QUIET_VERIFY_CHECK_CMD   Custom command string for --mode check
  QUIET_VERIFY_TEST_CMD    Custom command string for --mode test
EOF
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    --mode) MODE="${2:-all}"; shift 2 ;;
    --filter) FILTER="${2:-}"; shift 2 ;;
    --workdir) WORKDIR="${2:-.}"; shift 2 ;;
    --max-errors) MAX_ERRORS="${2:-25}"; shift 2 ;;
    -h|--help) usage; exit 0 ;;
    *) echo "[WARN] Unknown argument: $1" >&2; usage; exit 2 ;;
  esac
done

cd "$WORKDIR" || { echo "[FAIL] Cannot cd to $WORKDIR"; exit 2; }

detect_pm() {
  if [[ -f "pnpm-lock.yaml" ]]; then echo "pnpm"
  elif [[ -f "bun.lockb" || -f "bun.lock" ]]; then echo "bun"
  elif [[ -f "yarn.lock" ]]; then echo "yarn"
  else echo "npm"
  fi
}

run_stage() {
  local stage_label="$1"
  local cmd_str="$2"

  local raw_out
  raw_out=$(eval "$cmd_str" 2>&1)
  local status=$?

  if [[ $status -eq 0 ]]; then
    echo "[PASS] ${stage_label} verified"
    return 0
  fi

  # Strip ANSI escape sequences and blank noise lines
  local cleaned
  cleaned=$(printf '%s\n' "$raw_out" | sed -E 's/\x1B\[[0-9;]*[a-zA-Z]//g' | sed '/^[[:space:]]*$/d')

  # Extract high-signal error lines first; fall back to tail of cleaned output if none match
  local highlights
  highlights=$(printf '%s\n' "$cleaned" | grep -Ei '(error(\[|:)|failed|panic|exception|assert|:[0-9]+:[0-9]+:)' || true)

  if [[ -z "$highlights" ]]; then
    highlights="$cleaned"
  fi

  local total_lines
  total_lines=$(printf '%s\n' "$highlights" | wc -l | tr -d ' ')

  echo "[FAIL] ${stage_label} failed (exit ${status})"
  printf '%s\n' "$highlights" | head -n "$MAX_ERRORS"

  if [[ "$total_lines" -gt "$MAX_ERRORS" ]]; then
    echo "... [TRUNCATED: showing first ${MAX_ERRORS} of ${total_lines} diagnostic lines. Fix top errors first.]"
  fi
  return $status
}

run_check() {
  if [[ -n "${QUIET_VERIFY_CHECK_CMD:-}" ]]; then
    run_stage "custom:check" "$QUIET_VERIFY_CHECK_CMD"
    return $?
  fi

  local ran_any=0
  if [[ -f "Cargo.toml" ]]; then
    ran_any=1
    local cargo_cmd="CARGO_TERM_COLOR=never cargo check --workspace --all-targets --quiet --message-format=short"
    [[ -n "$FILTER" ]] && cargo_cmd="CARGO_TERM_COLOR=never cargo check -p ${FILTER} --all-targets --quiet --message-format=short"
    run_stage "rust:cargo-check" "$cargo_cmd" || return $?
  fi

  if [[ -f "package.json" ]]; then
    ran_any=1
    local pm
    pm=$(detect_pm)
    if grep -q '"typecheck"' package.json 2>/dev/null; then
      run_stage "node:${pm}-typecheck" "${pm} run --silent typecheck" || return $?
    elif [[ -f "tsconfig.json" ]]; then
      run_stage "node:tsc" "npx tsc --noEmit --pretty false" || return $?
    elif grep -q '"build"' package.json 2>/dev/null; then
      run_stage "node:${pm}-build" "${pm} run --silent build" || return $?
    fi
  fi

  if [[ -f "go.mod" ]]; then
    ran_any=1
    local go_target="./..."
    [[ -n "$FILTER" ]] && go_target="$FILTER"
    run_stage "go:vet" "go vet ${go_target}" || return $?
  fi

  if [[ -f "pyproject.toml" || -f "pytest.ini" ]]; then
    ran_any=1
    if command -v ruff >/dev/null 2>&1; then
      run_stage "python:ruff" "ruff check --output-format=concise ." || return $?
    else
      run_stage "python:compileall" "python3 -m compileall -q ." || return $?
    fi
  fi

  if [[ $ran_any -eq 0 ]]; then
    echo "[WARN] No supported manifest detected in $(pwd). Set QUIET_VERIFY_CHECK_CMD."
    return 2
  fi
}

run_test() {
  if [[ -n "${QUIET_VERIFY_TEST_CMD:-}" ]]; then
    run_stage "custom:test" "$QUIET_VERIFY_TEST_CMD"
    return $?
  fi

  local ran_any=0
  if [[ -f "Cargo.toml" ]]; then
    ran_any=1
    local cargo_test="CARGO_TERM_COLOR=never cargo test --workspace --quiet --message-format=short"
    [[ -n "$FILTER" ]] && cargo_test="${cargo_test} ${FILTER}"
    run_stage "rust:cargo-test" "$cargo_test" || return $?
  fi

  if [[ -f "package.json" ]] && grep -q '"test"' package.json 2>/dev/null; then
    ran_any=1
    local pm
    pm=$(detect_pm)
    local npm_test="${pm} test --silent"
    [[ -n "$FILTER" ]] && npm_test="${npm_test} -- ${FILTER}"
    run_stage "node:${pm}-test" "$npm_test" || return $?
  fi

  if [[ -f "go.mod" ]]; then
    ran_any=1
    local go_test="go test ./..."
    [[ -n "$FILTER" ]] && go_test="go test ./... -run ${FILTER}"
    run_stage "go:test" "$go_test" || return $?
  fi

  if [[ -f "pyproject.toml" || -f "pytest.ini" ]]; then
    ran_any=1
    local py_test="pytest -q --tb=short --no-header"
    [[ -n "$FILTER" ]] && py_test="${py_test} -k ${FILTER}"
    run_stage "python:pytest" "$py_test" || return $?
  fi

  if [[ $ran_any -eq 0 ]]; then
    echo "[WARN] No test suite manifest detected in $(pwd). Set QUIET_VERIFY_TEST_CMD."
    return 2
  fi
}

case "$MODE" in
  check) run_check ;;
  test)  run_test ;;
  all)   run_check && run_test ;;
  *)     echo "[FAIL] Invalid --mode '$MODE' (expected check|test|all)"; exit 2 ;;
esac

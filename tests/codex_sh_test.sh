#!/usr/bin/env bash
set -euo pipefail

repo_root=$(cd "$(dirname "$0")/.." && pwd)
script="$repo_root/skills/codex-collab/scripts/codex.sh"

tmp_dir=$(mktemp -d)
trap 'rm -rf "$tmp_dir"' EXIT

fail() {
  echo "FAIL: $*" >&2
  exit 1
}

assert_eq() {
  local expected=$1
  local actual=$2
  local label=$3
  if [[ "$expected" != "$actual" ]]; then
    fail "$label: expected '$expected', got '$actual'"
  fi
}

assert_contains() {
  local haystack=$1
  local needle=$2
  local label=$3
  if [[ "$haystack" != *"$needle"* ]]; then
    fail "$label: expected output to contain '$needle', got: $haystack"
  fi
}

# 1. Missing plugin prints clear error and exits 2
empty_cfg="$tmp_dir/empty cfg"
mkdir -p "$empty_cfg"
set +e
err=$(CLAUDE_CONFIG_DIR="$empty_cfg" CODEX_COMPANION="" bash "$script" review 2>&1)
rc=$?
set -e
assert_eq "2" "$rc" "missing plugin exit code"
assert_contains "$err" "codex plugin not found" "missing plugin stderr"

# 2. Auto-discovery picks newest semver version (even with spaces in CLAUDE_CONFIG_DIR)
cfg_dir="$tmp_dir/claude config"
old_dir="$cfg_dir/plugins/cache/openai/codex/0.9.0/scripts"
new_dir="$cfg_dir/plugins/cache/openai/codex/0.10.0/scripts"
mkdir -p "$old_dir" "$new_dir"

cat >"$old_dir/codex-companion.mjs" <<'EOF'
console.log("OLD_VERSION");
EOF

cat >"$new_dir/codex-companion.mjs" <<'EOF'
const args = process.argv.slice(2);
console.log("NEW:" + args.join(" "));
EOF

# 3. ask & reply pass expected flags and write logs
prompt_file="$tmp_dir/prompt.txt"
printf 'Check this plan.\n' >"$prompt_file"

out=$(CLAUDE_CONFIG_DIR="$cfg_dir" bash "$script" ask "$prompt_file")
assert_contains "$out" "NEW:task --fresh --prompt-file " "ask flags"
assert_contains "$out" "prompt.txt" "ask prompt file"

out=$(CLAUDE_CONFIG_DIR="$cfg_dir" bash "$script" reply "$prompt_file")
assert_contains "$out" "NEW:task --resume-last --prompt-file " "reply flags"
assert_contains "$out" "prompt.txt" "reply prompt file"

# 4. review & challenge forward arguments with --wait
out=$(CLAUDE_CONFIG_DIR="$cfg_dir" bash "$script" review --base main)
assert_eq "NEW:review --wait --base main" "$out" "review output"

out=$(CLAUDE_CONFIG_DIR="$cfg_dir" bash "$script" challenge --base main "check edge cases")
assert_eq "NEW:adversarial-review --wait --base main check edge cases" "$out" "challenge output"

# 5. Log file was written with prompt and Codex answers
log_files=("$cfg_dir"/codex-collab/logs/*/*.md)
if (( ${#log_files[@]} != 1 )); then
  fail "expected 1 log file, found ${#log_files[@]}"
fi
log_content=$(cat "${log_files[0]}")
assert_contains "$log_content" "Claude → Codex (ask)" "log ask header"
assert_contains "$log_content" "Check this plan." "log prompt body"
assert_contains "$log_content" "NEW:task --resume-last" "log reply answer"

# 6. Missing prompt file exits 2 with clear error
set +e
err=$(CLAUDE_CONFIG_DIR="$cfg_dir" bash "$script" ask "$tmp_dir/does-not-exist.txt" 2>&1)
rc=$?
set -e
assert_eq "2" "$rc" "missing prompt file exit code"
assert_contains "$err" "prompt file not found" "missing prompt file stderr"

# 7. Unknown subcommand prints usage and exits 2
set +e
err=$(CLAUDE_CONFIG_DIR="$cfg_dir" bash "$script" bogus 2>&1)
rc=$?
set -e
assert_eq "2" "$rc" "invalid subcommand exit code"
assert_contains "$err" "usage:" "invalid subcommand stderr"

echo "PASS: all codex.sh tests passed"

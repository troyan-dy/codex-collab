#!/usr/bin/env bash
# Thin wrapper over the codex plugin runtime (codex-companion.mjs).
# Codex always runs read-only here: it advises and reviews, Claude writes the code.
#
#   bash codex.sh ask   <prompt-file>          start a new Codex thread
#   bash codex.sh reply <prompt-file>          continue the last thread in this repo
#   bash codex.sh review [--base <ref>]        built-in Codex review of local changes
#   bash codex.sh challenge [--base <ref>] [focus text]   adversarial review
#
# stdout is Codex's answer only; progress goes to stderr.
# Every exchange is appended to ${CLAUDE_CONFIG_DIR:-$HOME/.claude}/codex-collab/logs/<repo>/<date>.md.
set -euo pipefail

claude_dir="${CLAUDE_CONFIG_DIR:-$HOME/.claude}"

# Newest installed version of the codex plugin, whatever marketplace it came from.
companion="${CODEX_COMPANION:-}"
if [[ -z "$companion" ]]; then
  shopt -s nullglob
  candidates=("$claude_dir"/plugins/cache/*/codex/*/scripts/codex-companion.mjs)
  shopt -u nullglob
  if (( ${#candidates[@]} > 0 )); then
    companion=$(printf '%s\n' "${candidates[@]}" | { sort -V 2>/dev/null || sort; } | tail -n 1)
  fi
fi

if [[ -z "$companion" || ! -f "$companion" ]]; then
  echo "codex plugin not found: install it with /plugin install codex@openai-codex" >&2
  exit 2
fi

repo=$(basename "$(git rev-parse --show-toplevel 2>/dev/null || pwd)")
log_dir="$claude_dir/codex-collab/logs/$repo"
log_file="$log_dir/$(date +%F).md"
mkdir -p "$log_dir"

log() {
  printf '\n## %s %s\n\n%s\n' "$(date +%T)" "$1" "$2" >>"$log_file"
}

cmd=${1:-}
shift || true

case "$cmd" in
  ask | reply)
    prompt_file=${1:-}
    if [[ -z "$prompt_file" ]]; then
      echo "usage: codex.sh $cmd <prompt-file>" >&2
      exit 2
    fi
    if [[ ! -r "$prompt_file" ]]; then
      echo "prompt file not found or not readable: $prompt_file" >&2
      exit 2
    fi
    flag=--fresh
    if [[ "$cmd" == reply ]]; then
      flag=--resume-last
    fi
    log "Claude → Codex ($cmd)" "$(cat "$prompt_file")"
    answer=$(node "$companion" task "$flag" --prompt-file "$prompt_file")
    ;;
  review)
    log "Claude → Codex (review)" "review $*"
    answer=$(node "$companion" review --wait "$@")
    ;;
  challenge)
    log "Claude → Codex (adversarial review)" "adversarial-review $*"
    answer=$(node "$companion" adversarial-review --wait "$@")
    ;;
  *)
    echo "usage: codex.sh ask|reply <prompt-file> | review [--base ref] | challenge [--base ref] [focus]" >&2
    exit 2
    ;;
esac

log "Codex" "$answer"
printf '%s\n' "$answer"

#!/usr/bin/env bash
set -euo pipefail

# Build adapter artifacts and optionally symlink global rule files for
# Antigravity (~/.gemini/config/rules/), Codex (~/.codex/AGENTS.md), and Claude (~/.claude/CLAUDE.md).

DRY_RUN=0
SYNC_ANTIGRAVITY_RULES=0
FORCE_ANTIGRAVITY_RULES=0
SYNC_AGENTS=0
FORCE_AGENTS=0
SYNC_CLAUDE=0
FORCE_CLAUDE=0

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"
CONFIG_FILE="${REPO_ROOT}/.env"

unset CODEX_AGENTS_FILE CLAUDE_AGENTS_FILE ANTIGRAVITY_RULES_DIR
CODEX_AGENTS_FILE=""
CLAUDE_AGENTS_FILE=""
ANTIGRAVITY_RULES_DIR=""

log() { echo "[sync] $*"; }

load_config() {
  local line key value
  [[ -f "$CONFIG_FILE" ]] || return 0

  while IFS= read -r line || [[ -n "$line" ]]; do
    [[ -z "$line" || "${line:0:1}" == "#" ]] && continue
    if [[ "$line" != *=* ]]; then
      echo "Invalid .env entry (expected KEY=value): $line" >&2
      exit 2
    fi
    key="${line%%=*}"
    value="${line#*=}"
    case "$key" in
      CODEX_AGENTS_FILE|CLAUDE_AGENTS_FILE|ANTIGRAVITY_RULES_DIR)
        printf -v "$key" '%s' "$value"
        ;;
      *)
        echo "Unsupported .env key: $key" >&2
        exit 2
        ;;
    esac
  done < "$CONFIG_FILE"
}

load_config

TARGET_AGENTS_FILE="${CODEX_AGENTS_FILE:-$HOME/.codex/AGENTS.md}"
TARGET_CLAUDE_FILE="${CLAUDE_AGENTS_FILE:-$HOME/.claude/CLAUDE.md}"
TARGET_AG_RULES_DIR="${ANTIGRAVITY_RULES_DIR:-$HOME/.gemini/config/rules}"

while [[ $# -gt 0 ]]; do
  case "$1" in
    --dry-run) DRY_RUN=1; shift ;;
    --sync-antigravity-rules) SYNC_ANTIGRAVITY_RULES=1; shift ;;
    --force-antigravity-rules) FORCE_ANTIGRAVITY_RULES=1; shift ;;
    --sync-agents) SYNC_AGENTS=1; shift ;;
    --force-agents) FORCE_AGENTS=1; shift ;;
    --sync-claude) SYNC_CLAUDE=1; shift ;;
    --force-claude) FORCE_CLAUDE=1; shift ;;
    *)
      echo "Unknown argument: $1" >&2
      exit 2
      ;;
  esac
done

if [[ "$FORCE_ANTIGRAVITY_RULES" -eq 1 && "$SYNC_ANTIGRAVITY_RULES" -ne 1 ]]; then
  echo "--force-antigravity-rules requires --sync-antigravity-rules" >&2
  exit 2
fi
if [[ "$FORCE_AGENTS" -eq 1 && "$SYNC_AGENTS" -ne 1 ]]; then
  echo "--force-agents requires --sync-agents" >&2
  exit 2
fi
if [[ "$FORCE_CLAUDE" -eq 1 && "$SYNC_CLAUDE" -ne 1 ]]; then
  echo "--force-claude requires --sync-claude" >&2
  exit 2
fi

run_cmd() {
  if [[ "$DRY_RUN" -eq 1 ]]; then
    echo "[dry-run] $*"
  else
    "$@"
  fi
}

install_symlink() {
  local src="$1" target="$2" label="$3" force="$4"

  run_cmd mkdir -p "$(dirname "$target")"

  if [[ -L "$target" && "$target" -ef "$src" ]]; then
    log "$label symlink already correct: $target"
    return
  fi

  if [[ -e "$target" || -L "$target" ]]; then
    if [[ -d "$target" && ! -L "$target" ]]; then
      echo "Refusing to replace $label directory: $target" >&2
      exit 1
    fi
    if [[ "$force" -ne 1 ]]; then
      echo "Refusing to replace existing $label entry: $target" >&2
      echo "Review or back up the existing file, then re-run with the corresponding --force-* flag." >&2
      exit 1
    fi
    run_cmd rm -f "$target"
  fi

  log "link $src -> $target"
  run_cmd ln -s "$src" "$target"
}

if [[ "$SYNC_AGENTS" -eq 1 || "$SYNC_CLAUDE" -eq 1 ]]; then
  if [[ "$DRY_RUN" -eq 1 ]]; then
    echo "[dry-run] ${SCRIPT_DIR}/build-adapters.sh"
  else
    "${SCRIPT_DIR}/build-adapters.sh"
  fi
fi

SRC_FLAT_AGENTS="${REPO_ROOT}/dist/codex/AGENTS.md"

if [[ "$SYNC_ANTIGRAVITY_RULES" -eq 1 ]]; then
  for rf in "${REPO_ROOT}"/rules/global/*.md; do
    base="$(basename "$rf")"
    install_symlink "$rf" "${TARGET_AG_RULES_DIR}/${base}" "ANTIGRAVITY-RULE(${base})" "$FORCE_ANTIGRAVITY_RULES"
  done
else
  log "skip Antigravity global rules sync; use --sync-antigravity-rules to opt in"
fi

if [[ "$SYNC_AGENTS" -eq 1 ]]; then
  install_symlink "$SRC_FLAT_AGENTS" "$TARGET_AGENTS_FILE" "AGENTS" "$FORCE_AGENTS"
else
  log "skip Codex AGENTS.md sync; use --sync-agents to opt in"
fi

if [[ "$SYNC_CLAUDE" -eq 1 ]]; then
  install_symlink "$SRC_FLAT_AGENTS" "$TARGET_CLAUDE_FILE" "CLAUDE" "$FORCE_CLAUDE"
else
  log "skip Claude CLAUDE.md sync; use --sync-claude to opt in"
fi

log "done"

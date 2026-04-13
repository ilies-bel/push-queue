#!/bin/bash
#
# git-push-or-queue.sh — Try git push; auto-queue to push-queue.conf on network failure
#
# Usage:
#   git-push-or-queue.sh [-C <repo>] push -u origin <branch> [--bead=<id>]
#
# Exits:
#   0 — push succeeded, or queued (network unreachable)
#   1 — push failed for a non-network reason

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
QUEUE_FILE="${PUSH_QUEUE_FILE:-$SCRIPT_DIR/push-queue.conf}"

# Peel off --bead=xxx (not a real git arg)
BEAD_ID=""
GIT_ARGS=()
for arg in "$@"; do
  if [[ "$arg" =~ ^--bead=(.+)$ ]]; then
    BEAD_ID="${BASH_REMATCH[1]}"
  else
    GIT_ARGS+=("$arg")
  fi
done

# Use `command git` to bypass any shell alias/function wrapping this script
OUTPUT=$(command git "${GIT_ARGS[@]}" 2>&1)
EXIT_CODE=$?
echo "$OUTPUT"

[[ $EXIT_CODE -eq 0 ]] && exit 0

# Detect network-class failures (VPN off, host unreachable)
if echo "$OUTPUT" | grep -qE "Could not resolve host|Connection refused|Connection timed out|Failed to connect|unable to access"; then
  # Parse -C <path> out of args so we can reconstruct an absolute-path queue entry
  REPO_PATH=""
  PUSH_ARGS=()
  i=0
  while [[ $i -lt ${#GIT_ARGS[@]} ]]; do
    case "${GIT_ARGS[$i]}" in
      -C)
        i=$((i + 1))
        REPO_PATH="${GIT_ARGS[$i]}"
        ;;
      *)
        PUSH_ARGS+=("${GIT_ARGS[$i]}")
        ;;
    esac
    i=$((i + 1))
  done

  [[ -z "$REPO_PATH" ]] && REPO_PATH="$(pwd)"
  REPO_PATH="$(cd "$REPO_PATH" 2>/dev/null && pwd || echo "$REPO_PATH")"

  META="bead=${BEAD_ID:-?} queued=$(date +%F)"
  ENTRY="git -C $REPO_PATH ${PUSH_ARGS[*]}  # $META"

  mkdir -p "$(dirname "$QUEUE_FILE")"
  echo "$ENTRY" >> "$QUEUE_FILE"
  echo ""
  echo "[push-or-queue] Network not reachable — queued for later:"
  echo "  $ENTRY"
  echo "  Run: push-exec (or bash $SCRIPT_DIR/push-exec.sh)"
  exit 0
fi

# Non-network failure — propagate the real error
exit $EXIT_CODE

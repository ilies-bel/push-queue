#!/bin/bash
#
# shell-setup.sh — Override `git push` to auto-queue when network is unreachable
#
# Source this from your shell rc:
#   source /path/to/git-push-or-queue/shell-setup.sh
#
# All other git subcommands pass through to the real git unchanged.

_GPQ_DIR="$(cd "$(dirname "${BASH_SOURCE[0]:-$0}")" && pwd)"

git() {
  if [[ "$1" == "push" ]]; then
    shift
    bash "$_GPQ_DIR/git-push-or-queue.sh" push "$@"
  else
    command git "$@"
  fi
}

# Convenience: `push-exec` to flush the queue
push-exec() {
  bash "$_GPQ_DIR/push-exec.sh" "$@"
}

[[ -z "$GPQ_QUIET" ]] && echo "[git-push-or-queue] git push → auto-queues on network failure (run \`push-exec\` to flush)"

#!/bin/bash
#
# install.sh — Wire git-push-or-queue into your shell
#
# Adds a `source <tool>/shell-setup.sh` line to your shell rc (~/.zshrc or ~/.bashrc)
# and makes the scripts executable. Idempotent — safe to re-run.
#
# Usage:
#   ./install.sh                # auto-detect shell (zsh/bash)
#   ./install.sh --rc ~/.zshrc  # specify rc file explicitly
#   ./install.sh --uninstall    # remove the source line
#

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
SETUP_FILE="$SCRIPT_DIR/shell-setup.sh"
MARKER="# >>> git-push-or-queue >>>"
END_MARKER="# <<< git-push-or-queue <<<"

RC_FILE=""
UNINSTALL=false

while [[ $# -gt 0 ]]; do
  case "$1" in
    --rc) RC_FILE="$2"; shift 2 ;;
    --uninstall) UNINSTALL=true; shift ;;
    -h|--help)
      sed -n '2,12p' "$0"; exit 0 ;;
    *) echo "Unknown arg: $1"; exit 1 ;;
  esac
done

# Auto-detect shell rc if not provided
if [[ -z "$RC_FILE" ]]; then
  case "${SHELL:-}" in
    */zsh)  RC_FILE="$HOME/.zshrc" ;;
    */bash) RC_FILE="$HOME/.bashrc" ;;
    *)
      if [[ -f "$HOME/.zshrc" ]]; then RC_FILE="$HOME/.zshrc"
      elif [[ -f "$HOME/.bashrc" ]]; then RC_FILE="$HOME/.bashrc"
      else
        echo "Could not detect shell rc. Pass --rc <path>."
        exit 1
      fi
      ;;
  esac
fi

touch "$RC_FILE"

# Always strip any prior block first (idempotency + clean uninstall)
if grep -qF "$MARKER" "$RC_FILE"; then
  TMP=$(mktemp)
  awk -v s="$MARKER" -v e="$END_MARKER" '
    $0 == s { skip=1; next }
    $0 == e { skip=0; next }
    !skip   { print }
  ' "$RC_FILE" > "$TMP"
  mv "$TMP" "$RC_FILE"
  echo "Removed previous git-push-or-queue block from $RC_FILE"
fi

if $UNINSTALL; then
  echo "Uninstalled. Open a new shell or run: unset -f git push-exec"
  exit 0
fi

chmod +x "$SCRIPT_DIR/git-push-or-queue.sh" "$SCRIPT_DIR/push-exec.sh" "$SETUP_FILE"

cat >> "$RC_FILE" <<EOF

$MARKER
source "$SETUP_FILE"
$END_MARKER
EOF

echo "Installed git-push-or-queue:"
echo "  source line added to: $RC_FILE"
echo "  pointing at:          $SETUP_FILE"
echo ""
echo "Open a new shell (or \`source $RC_FILE\`), then \`git push\` will auto-queue on network failure."
echo "Flush queued pushes with: push-exec"

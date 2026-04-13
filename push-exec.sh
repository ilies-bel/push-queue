#!/bin/bash
#
# push-exec.sh — Execute all queued git push commands
#
# Run this script when connected to the network (e.g. on VPN).
# Successful entries are removed from the queue; failed ones stay.
#

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
QUEUE_FILE="${PUSH_QUEUE_FILE:-$SCRIPT_DIR/push-queue.conf}"

if [[ ! -f "$QUEUE_FILE" ]]; then
  echo "Queue file not found: $QUEUE_FILE"
  exit 1
fi

SUCCEEDED=0
FAILED=0
SUCCEEDED_LINES=()

while IFS= read -r line; do
  # Skip comments and blank lines
  [[ "$line" =~ ^[[:space:]]*# ]] && continue
  [[ -z "${line// }" ]] && continue

  # Strip trailing inline comment
  CMD="${line%%  #*}"
  CMD="${CMD%% #*}"
  CMD="${CMD%%	#*}"
  CMD="$(echo "$CMD" | sed 's/[[:space:]]*$//')"

  # Safety: only execute git commands
  if [[ ! "$CMD" =~ ^git[[:space:]] ]]; then
    echo "SKIPPED (non-git command): $line"
    continue
  fi

  echo "Pushing: $CMD"
  if bash -c "$CMD"; then
    SUCCEEDED=$((SUCCEEDED + 1))
    SUCCEEDED_LINES+=("$line")
  else
    FAILED=$((FAILED + 1))
    echo "FAILED: $CMD"
  fi
done < "$QUEUE_FILE"

# Rewrite queue keeping only failed lines + comments
if [[ ${#SUCCEEDED_LINES[@]} -gt 0 ]]; then
  TEMP=$(mktemp)
  while IFS= read -r line; do
    KEEP=true
    for done_line in "${SUCCEEDED_LINES[@]}"; do
      if [[ "$line" == "$done_line" ]]; then
        KEEP=false
        break
      fi
    done
    $KEEP && echo "$line" >> "$TEMP"
  done < "$QUEUE_FILE"
  mv "$TEMP" "$QUEUE_FILE"
fi

echo ""
echo "Done: $SUCCEEDED pushed, $FAILED failed"
[[ $FAILED -gt 0 ]] && exit 1 || exit 0

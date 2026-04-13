# git-push-or-queue

Auto-queue `git push` when the network (or VPN) is unreachable, then flush the queue later with one command. Useful when you commit offline and don't want to remember which branches need pushing.

## How it works

`shell-setup.sh` defines a shell function that intercepts `git push`:

- Runs the real `git push`.
- On network failure (DNS / connection refused / timeout / "unable to access"), appends the exact command to `push-queue.conf` instead of erroring.
- Any other git failure (rejected, conflict, etc.) is propagated normally.
- Every other `git ...` subcommand passes through untouched.

When you're back online, `push-exec` replays the queue and removes successful entries.

## Files

| File | Purpose |
|------|---------|
| `git-push-or-queue.sh` | Wrapper: tries push, queues on network failure |
| `push-exec.sh`         | Replays queued pushes; keeps failures in queue |
| `push-queue.conf`      | The queue (one `git -C <path> push ...` line per entry) |
| `shell-setup.sh`       | Shell function override + `push-exec` helper |
| `install.sh`           | Wires `shell-setup.sh` into `~/.zshrc` or `~/.bashrc` |

## Install

```bash
cd /path/to/git-push-or-queue
./install.sh                  # auto-detects zsh/bash
./install.sh --rc ~/.zshrc    # or specify rc explicitly
```

Then open a new shell (or `source ~/.zshrc`). You should see:

```
[git-push-or-queue] git push → auto-queues on network failure (run `push-exec` to flush)
```

Set `GPQ_QUIET=1` before sourcing to silence the banner.

## Usage

Just use git normally:

```bash
git push -u origin my-branch
# Off VPN → queued, exit 0
# On VPN  → pushed, exit 0
```

Tag a queued push with a tracker id (optional):

```bash
git push -u origin my-branch --bead=BD-123
```

Flush the queue when back online:

```bash
push-exec
# Pushing: git -C /path/to/repo push -u origin my-branch
# Done: 1 pushed, 0 failed
```

Inspect or edit the queue manually:

```bash
cat /path/to/git-push-or-queue/push-queue.conf
```

Override the queue location (e.g. share across machines):

```bash
export PUSH_QUEUE_FILE=~/.config/push-queue.conf
```

## Bypassing the wrapper

The wrapper only intercepts `git push`. To push without queuing logic:

```bash
command git push ...   # bypasses the shell function
```

## Uninstall

```bash
./install.sh --uninstall
```

Removes the source block from your shell rc. Open a new shell (or `unset -f git push-exec`) to drop the function from the current session.

## Exit codes

| Code | Meaning |
|------|---------|
| 0 | Pushed successfully, **or** queued because network was unreachable |
| 1 | Push failed for a non-network reason (real git error) |

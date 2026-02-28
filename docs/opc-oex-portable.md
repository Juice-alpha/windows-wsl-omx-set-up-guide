# Portable `opc` / `oex` Shell Functions

This guide installs portable `opc()` and `oex()` functions from this repo so you can reuse them on any WSL/Linux machine.

## What you get

- `opc`: run planner workflow (Claude + OMX)
- `oex`: run executor workflow (Codex + OMX)
- Dependency checks with clear error messages for missing tools (`omx`, `claude`, `codex`, `tmux`, `node`, `rg` when needed)

Implementation file: [`scripts/opc-oex.sh`](../scripts/opc-oex.sh)

## Install

From this repository root:

```bash
mkdir -p ~/.config/omx
cp scripts/opc-oex.sh ~/.config/omx/opc-oex.sh
```

Add this to `~/.bashrc` (or `~/.zshrc` if you adapt for zsh):

```bash
# portable opc/oex helpers
source "$HOME/.config/omx/opc-oex.sh"
```

Reload shell:

```bash
source ~/.bashrc
```

Quick verify:

```bash
type opc
type oex
```

## Usage examples

```bash
# planner run with default prompt
opc

# planner run with explicit model alias
opc -m sonnet "Draft a plan for adding CI checks"

# executor run with default 4 workers (must run inside tmux)
oex "Implement the approved plan"

# executor run with 2 workers
oex 2 "Ship docs + tests for setup improvements"

# try resuming a previous team run
oex -c "Implement the approved plan"
```

## Uninstall

1. Remove the source line from `~/.bashrc`.
2. Delete the copied file:

```bash
rm -f ~/.config/omx/opc-oex.sh
```

3. Reload shell:

```bash
source ~/.bashrc
```

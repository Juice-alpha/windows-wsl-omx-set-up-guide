# Windows -> WSL -> Git -> Node -> Codex -> OMX Setup Guide

A practical, from-scratch setup path for a fresh Windows machine to a working WSL Ubuntu development environment with Git, Node, OpenAI Codex CLI, and oh-my-codex (OMX).


## Additional detailed guide (Korean)

- [Windows+WSL quickstart for VS Code / Git SSH / Node / Codex / OMX (KR)](docs/windows-wsl-omx-quickstart-ko.md)
- [Windows+WSL code-server/SSH tunnel secure setup (KR)](docs/wsl-code-server-ssh-tunnel-ko.md)

## Target audience

This guide is for developers who:
- Start on a fresh or mostly fresh Windows 11/10 install.
- Want to run coding tools inside **WSL Ubuntu**.
- Want a repeatable setup flow with concrete verification commands.

## What gets installed

- Windows Subsystem for Linux (WSL) + Ubuntu
- Core Ubuntu packages for development
- Git + initial identity config
- `nvm` + Node.js (recommended: Node 22 LTS)
- OpenAI Codex CLI
- oh-my-codex (OMX)
- Optional: GitHub CLI (`gh`)

## Shell legend

- **PowerShell (Admin)**: Windows PowerShell opened as Administrator.
- **PowerShell (User)**: Windows PowerShell opened as your normal user.
- **WSL Ubuntu shell**: Terminal after running `wsl` / Ubuntu.

## 1) Install and verify WSL

### PowerShell (Admin)

```powershell
wsl --install
```

If WSL is already present and you want Ubuntu explicitly:

```powershell
wsl --install -d Ubuntu
```

Reboot Windows if prompted.

If `wsl --status` later shows `WSL_E_WSL_OPTIONAL_COMPONENT_REQUIRED`, enable required features explicitly:

```powershell
Enable-WindowsOptionalFeature -Online -FeatureName Microsoft-Windows-Subsystem-Linux -All -NoRestart
Enable-WindowsOptionalFeature -Online -FeatureName VirtualMachinePlatform -All -NoRestart
wsl --install --no-distribution
```

Then reboot Windows, and run:

```powershell
wsl --install -d Ubuntu
```

### PowerShell (User)

```powershell
wsl --status
wsl --version
wsl -l -v
```

Expected: WSL is enabled and Ubuntu appears in distro list.

## 2) First-run Ubuntu setup

Launch Ubuntu from Start menu (or run `wsl` from PowerShell), then complete Linux username/password setup.

### WSL Ubuntu shell

```bash
sudo apt update
sudo apt upgrade -y
sudo apt install -y build-essential curl wget ca-certificates gnupg lsb-release software-properties-common unzip zip
```

Verify distro details:

```bash
lsb_release -a
uname -r
```

## 3) Install Git and configure identity

### WSL Ubuntu shell

```bash
sudo apt install -y git
git --version
```

Set your identity (replace placeholders):

```bash
git config --global user.name "Your Name"
git config --global user.email "you@example.com"
git config --global init.defaultBranch main
git config --global pull.rebase false
```

Check config:

```bash
git config --global --list
```

## 4) Install Node with nvm (recommended: Node 22)

### WSL Ubuntu shell

Install `nvm`:

```bash
curl -o- https://raw.githubusercontent.com/nvm-sh/nvm/v0.40.3/install.sh | bash
```

Reload shell:

```bash
source ~/.bashrc
```

Install and select Node 22:

```bash
nvm install 22
nvm alias default 22
nvm use 22
```

Verify:

```bash
node -v
npm -v
nvm --version
```

## 5) Install Codex CLI

### WSL Ubuntu shell

Install globally with npm:

```bash
npm install -g @openai/codex
```

Verify install:

```bash
codex --version
which codex
```

Login:

```bash
codex login
```

Update later:

```bash
npm install -g @openai/codex@latest
codex --version
```

## 6) Install oh-my-codex (OMX)

### WSL Ubuntu shell

```bash
npm install -g oh-my-codex
omx setup
omx doctor
```

Verify:

```bash
omx --version
```

Update later:

```bash
npm install -g oh-my-codex@latest
omx doctor
```

## 7) Recommended WSL directory layout

Use Linux filesystem paths (not `/mnt/c/...`) for best performance.

### WSL Ubuntu shell

```bash
mkdir -p ~/code/personal
mkdir -p ~/code/work
mkdir -p ~/code/scratch
```

Suggested structure:

```text
~/code/
  personal/   # personal repos
  work/       # work/company repos
  scratch/    # throwaway experiments
```

Why this layout:
- Faster file I/O and git operations than Windows-mounted paths.
- Fewer watcher/symlink/path edge cases for Node tooling.
- Cleaner separation between long-lived repos and experiments.

## 8) Optional: GitHub CLI install/auth

### WSL Ubuntu shell

```bash
(type -p curl >/dev/null || (sudo apt update && sudo apt install -y curl))
curl -fsSL https://cli.github.com/packages/githubcli-archive-keyring.gpg | \
  sudo dd of=/usr/share/keyrings/githubcli-archive-keyring.gpg
sudo chmod go+r /usr/share/keyrings/githubcli-archive-keyring.gpg
echo "deb [arch=$(dpkg --print-architecture) signed-by=/usr/share/keyrings/githubcli-archive-keyring.gpg] https://cli.github.com/packages stable main" | \
  sudo tee /etc/apt/sources.list.d/github-cli.list > /dev/null
sudo apt update
sudo apt install -y gh

gh --version
gh auth login
```

## 9) Troubleshooting

### `WSL_E_WSL_OPTIONAL_COMPONENT_REQUIRED`

Symptom: `wsl --status` or `wsl -l -v` fails with `WSL_E_WSL_OPTIONAL_COMPONENT_REQUIRED`.

Fix (PowerShell as Administrator):

```powershell
Enable-WindowsOptionalFeature -Online -FeatureName Microsoft-Windows-Subsystem-Linux -All -NoRestart
Enable-WindowsOptionalFeature -Online -FeatureName VirtualMachinePlatform -All -NoRestart
wsl --install --no-distribution
```

Reboot Windows, then install Ubuntu:

```powershell
wsl --install -d Ubuntu
```

### Codex/CLI TTY issue

Symptom: Codex complains about non-interactive input or raw mode/TTY.

Fixes:
- Run `codex` directly in interactive terminal (Windows Terminal + WSL tab).
- Avoid piping stdin into `codex` for normal interactive usage.
- If using tmux/screen, ensure terminal supports TTY properly.

### `omx` errors in Windows PowerShell

Symptom: `omx --version` fails in Windows shell with an ESM path/scheme error.

Fix:
- Run OMX from **WSL Ubuntu shell**, not Windows PowerShell.
- Keep Node/Codex/OMX installation and usage in WSL for consistency.

### PATH issues (`codex`, `omx`, or `node` not found)

### WSL Ubuntu shell

```bash
echo "$PATH"
which node
which npm
which codex
which omx
```

If `nvm` is missing after restart, ensure shell init lines exist in `~/.bashrc`, then reload:

```bash
source ~/.bashrc
```

If npm global bin is missing from `PATH`, reopen terminal and re-check.

### WSL performance issues

- Keep repos under Linux FS (for example `~/code/...`), not `/mnt/c/...`.
- Exclude large repo folders from real-time Windows antivirus scanning when allowed by policy.
- Restart WSL if it gets sluggish:

### PowerShell (User)

```powershell
wsl --shutdown
wsl
```

## 10) Verification checklist (run these commands)

### PowerShell (User)

```powershell
wsl --status
wsl --version
wsl -l -v
```

### WSL Ubuntu shell

```bash
lsb_release -a
git --version
nvm --version
node -v
npm -v
codex --version
omx --version
omx doctor
```

Success means:
- Ubuntu is installed/running in WSL.
- Git, Node, npm, Codex CLI, and OMX are available in PATH.
- `omx doctor` reports no blocking install/runtime issues.

## Known current versions in this environment

- Ubuntu `22.04.4 LTS`
- Node `v20.20.0`
- npm `10.8.2`
- git `2.34.1`
- codex-cli `0.105.0`
- oh-my-codex `0.7.2`

## Source links (official docs)

- WSL install: https://learn.microsoft.com/en-us/windows/wsl/install
- WSL basic commands: https://learn.microsoft.com/en-us/windows/wsl/basic-commands
- Codex CLI docs: https://developers.openai.com/codex/cli
- Codex on Windows docs: https://developers.openai.com/codex/windows
- Codex GitHub: https://github.com/openai/codex
- oh-my-codex GitHub: https://github.com/Yeachan-Heo/oh-my-codex
- Git install docs: https://git-scm.com/book/en/v2/Getting-Started-Installing-Git

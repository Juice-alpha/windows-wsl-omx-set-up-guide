#!/usr/bin/env bash
# Portable OMX helper functions.
# Source this file from ~/.bashrc to add:
#   - opc: one-worker planner run (Claude)
#   - oex: execution run (Codex executors)

# Return non-zero with a readable message when a dependency is missing.
_opc_oex_require_cmd() {
  local cmd="$1"
  local hint="$2"
  if ! command -v "$cmd" >/dev/null 2>&1; then
    echo "opc/oex: missing dependency '$cmd'. $hint"
    return 1
  fi
}

# Best-effort usage summary (same data source as local ~/.bashrc function).
_opc_oex_print_claude_usage() {
  _opc_oex_require_cmd node "Install Node.js first." || return 0
  node -e 'const fs=require("fs");const p=process.env.HOME+"/.claude/plugins/oh-my-claudecode/.usage-cache.json";try{const j=JSON.parse(fs.readFileSync(p,"utf8"));if(j&&j.error===false&&j.data){const d=j.data;console.log(`Claude usage: 5h ${d.fiveHourPercent ?? "?"}% | weekly ${d.weeklyPercent ?? "?"}% | sonnet-weekly ${d.sonnetWeeklyPercent ?? "?"}%`);}else{console.log("Claude usage: unavailable");}}catch{console.log("Claude usage: usage cache not found");}'
}

opc() {
  local model=""
  local continue_mode=0
  while [ $# -gt 0 ]; do
    case "$1" in
      -m|--model)
        if [ -z "$2" ]; then
          echo "Usage: opc [-m <opus|sonnet|claude-model>] [-c] [task...]"
          return 2
        fi
        case "${2,,}" in
          opus|sonnet)
            # Keep aliases unpinned so Claude resolves latest model generation.
            model="${2,,}"
            ;;
          *)
            model="$2"
            ;;
        esac
        shift 2
        ;;
      -c|--continue)
        continue_mode=1
        shift
        ;;
      --)
        shift
        break
        ;;
      -*)
        echo "opc: unknown option: $1"
        echo "Usage: opc [-m <opus|sonnet|claude-model>] [-c] [task...]"
        return 2
        ;;
      *)
        break
        ;;
    esac
  done

  _opc_oex_require_cmd claude "Install Claude CLI to use opc." || return 1

  local use_direct_claude=0
  if [ -z "$TMUX" ]; then
    use_direct_claude=1
    echo "opc: not inside tmux, running direct claude planner mode"
  else
    _opc_oex_require_cmd omx "Install oh-my-codex to run planner teams." || return 1
  fi

  local settings_path="$HOME/.claude/settings.local.json"
  local settings_backup=""
  local had_settings_file=0
  if [ -n "$model" ]; then
    _opc_oex_require_cmd node "Install Node.js to use model override (-m)." || return 1
    if [ -f "$settings_path" ]; then
      had_settings_file=1
      settings_backup="$(mktemp)"
      cp "$settings_path" "$settings_backup"
    fi
    node -e 'const fs=require("fs");const p=process.argv[1];const model=process.argv[2];let o={};if(fs.existsSync(p)){try{o=JSON.parse(fs.readFileSync(p,"utf8"));if(!o||typeof o!=="object"||Array.isArray(o))o={};}catch(e){console.error(`opc: could not parse ${p}: ${e.message}`);process.exit(1);}}o.model=model;fs.writeFileSync(p,JSON.stringify(o,null,2)+"\n");' "$settings_path" "$model" || {
      if [ "$had_settings_file" -eq 1 ] && [ -n "$settings_backup" ]; then
        mv "$settings_backup" "$settings_path"
      fi
      return 1
    }
  fi

  local task="${*:-Plan only. No code changes. Save plan to .omx/plans/task-plan.md.}"
  local rc=0
  if [ "$use_direct_claude" -eq 1 ]; then
    # Outside tmux, default to continue mode for context retention.
    # Explicit -c keeps the same behavior and documents user intent.
    if [ "$continue_mode" -eq 1 ]; then
      claude -p -c "$task"
      rc=$?
    else
      claude -p -c "$task"
      rc=$?
    fi
    if [ "$rc" -ne 0 ]; then
      claude -p "$task"
      rc=$?
    fi
  else
    OMX_TEAM_WORKER_CLI=claude omx team 1:planner "$task"
    rc=$?
  fi

  if [ -n "$model" ]; then
    if [ "$had_settings_file" -eq 1 ] && [ -n "$settings_backup" ]; then
      mv "$settings_backup" "$settings_path"
    else
      rm -f "$settings_path"
    fi
  fi

  _opc_oex_print_claude_usage
  return "$rc"
}

oex() {
  local continue_mode=0
  while [ $# -gt 0 ]; do
    case "$1" in
      -c|--continue)
        continue_mode=1
        shift
        ;;
      --)
        shift
        break
        ;;
      -*)
        echo "oex: unknown option: $1"
        echo "Usage: oex [-c] [workers] [task...]"
        return 2
        ;;
      *)
        break
        ;;
    esac
  done

  _opc_oex_require_cmd tmux "Start or install tmux before running oex." || return 1
  if [ -z "$TMUX" ]; then
    echo "Run inside tmux first: tmux new -s omx"
    return 1
  fi
  _opc_oex_require_cmd omx "Install oh-my-codex to run executor teams." || return 1
  _opc_oex_require_cmd codex "Install OpenAI Codex CLI for executor workers." || return 1

  local workers="${1:-4}"
  if [[ "$workers" =~ ^[0-9]+$ ]]; then
    shift || true
  else
    workers="4"
  fi
  local task="${*:-Execute the approved plan, implement code, add tests, and report verification evidence.}"

  if [ "$continue_mode" -eq 1 ]; then
    _opc_oex_require_cmd rg "Install ripgrep (rg) for continue-mode resume checks." || return 1
    local team_name
    team_name="$(printf '%s' "$task" \
      | tr '[:upper:]' '[:lower:]' \
      | sed -E 's/[^a-z0-9]+/-/g; s/-+/-/g; s/^-+//; s/-+$//' \
      | cut -c1-30)"
    if [ -z "$team_name" ]; then
      team_name="team-task"
    fi

    local resume_out
    resume_out="$(omx team resume "$team_name" 2>&1)"
    local resume_rc=$?
    printf '%s\n' "$resume_out"
    if [ "$resume_rc" -eq 0 ] && ! printf '%s' "$resume_out" | rg -q "No resumable team found"; then
      return 0
    fi
    echo "oex: no resumable team found for '$team_name'; starting new team"
  fi

  OMX_TEAM_WORKER_CLI=codex omx team "${workers}:executor" "$task"
}

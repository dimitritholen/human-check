#!/usr/bin/env sh
set -eu

repo=$(cd "$(dirname "$0")" && pwd)
agents=${*:-claude codex pi}

link() {
  mkdir -p "$(dirname "$2")"
  if [ -e "$2" ] && [ ! -L "$2" ]; then
    echo "$2 exists and is not a symlink; move it away and rerun" >&2
    exit 1
  fi
  ln -sfn "$1" "$2"
  echo "linked $2 -> $1"
}

block=$(cat <<'BLOCK'
<!-- human-check:start -->
## Human-check (experiment, opt-in per session: start the agent with `HUMAN_CHECK=1`, e.g. `HUMAN_CHECK=1 claude`; only applies when hook reminders for it appear)
- Before every tool call, after every change, before outward actions and before saying something is done, write one line in the output:
  `Human-check (<role>): <what a HUMAN <role> would do next that differs from what I would do> → <what I do now, or why there is no difference>`
- `<role>` fits the task and is specific: "Senior Python engineer", "Senior visual designer", "Senior SRE".
- The line must lead to an action or an explicit reason. If a human would look, zoom, compare, rerun or ask, I do that now.
- Hooks enforce this (`human-check.sh` for Claude and Codex, the `human-check` extension for Pi); without `HUMAN_CHECK=1` they do nothing.
<!-- human-check:end -->
BLOCK
)

write_block() {
  mkdir -p "$(dirname "$1")"
  touch "$1"
  if grep -q '<!-- human-check:start -->' "$1"; then
    tmp=$(mktemp)
    awk -v block="$block" '
      /<!-- human-check:start -->/ { print block; skip = 1; next }
      /<!-- human-check:end -->/ { skip = 0; next }
      !skip
    ' "$1" > "$tmp"
    cat "$tmp" > "$1"
    rm "$tmp"
    echo "updated human-check block in $1"
  else
    [ -s "$1" ] && printf '\n' >> "$1"
    printf '%s\n' "$block" >> "$1"
    echo "added human-check block to $1"
  fi
}

add_hooks() {
  file=$1
  script=$2
  [ -s "$file" ] || echo '{}' > "$file"
  tmp=$(mktemp)
  jq --arg stop "bash \"$script\" stop" --arg post "bash \"$script\" post" '
    def without_us: map(select(all(.hooks[]?; .command | contains("human-check.sh") | not)));
    .hooks.Stop = ((.hooks.Stop // []) | without_us) + [{hooks: [{type: "command", command: $stop, timeout: 10}]}]
    | .hooks.PostToolUse = ((.hooks.PostToolUse // []) | without_us) + [{hooks: [{type: "command", command: $post, timeout: 5}]}]
  ' "$file" > "$tmp"
  cat "$tmp" > "$file"
  rm "$tmp"
  echo "set human-check Stop and PostToolUse hooks in $file"
}

for agent in $agents; do
  case $agent in
    claude)
      link "$repo/hooks/human-check.sh" "$HOME/.claude/hooks/human-check.sh"
      add_hooks "$HOME/.claude/settings.json" '$HOME/.claude/hooks/human-check.sh'
      write_block "$HOME/.claude/CLAUDE.md"
      ;;
    codex)
      link "$repo/hooks/human-check.sh" "$HOME/.codex/hooks/human-check.sh"
      add_hooks "$HOME/.codex/hooks.json" '$HOME/.codex/hooks/human-check.sh'
      write_block "$HOME/.codex/AGENTS.md"
      grep -q '^hooks *= *true' "$HOME/.codex/config.toml" 2>/dev/null ||
        echo "codex: add 'hooks = true' under [features] in ~/.codex/config.toml" >&2
      echo "codex: trust the new hooks once in Codex before they run"
      ;;
    pi)
      link "$repo/pi/human-check.ts" "$HOME/.pi/agent/extensions/human-check.ts"
      write_block "$HOME/.pi/agent/AGENTS.md"
      ;;
    *) echo "unknown agent: $agent (use claude, codex, pi)" >&2; exit 1 ;;
  esac
done

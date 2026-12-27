> **Archived.** Built in December 2026 as an opt-in experiment for Claude Code, Codex and Pi: before each decision the agent writes one line saying what a human expert would do differently, and acts on it. It is no longer developed and the code is kept as is.

# human-check

An opt-in experiment for Claude Code, Codex and Pi: the agent writes one line before its decisions, "Human-check (<role>): <what a human <role> would do next that differs> → <what I do now>", and acts on it. Off unless the agent is started with `HUMAN_CHECK=1`.

## Install

```sh
git clone https://github.com/dimitritholen/human-check.git ~/personal/human-check
~/personal/human-check/install.sh              # claude, codex and pi
~/personal/human-check/install.sh claude pi    # or a subset
```

Needs `jq`. `install.sh` (Linux, macOS, WSL; safe to rerun):

- **Claude:** symlinks `hooks/human-check.sh` to `~/.claude/hooks/` and sets its `Stop` and `PostToolUse` hooks in `~/.claude/settings.json`.
- **Codex:** symlinks the same script to `~/.codex/hooks/` and sets the same hooks in `~/.codex/hooks.json`. Codex needs `hooks = true` under `[features]` and asks you to trust new hooks once.
- **Pi:** symlinks `pi/human-check.ts` to `~/.pi/agent/extensions/`. It appends the reminder to tool results and asks for one more turn when a reply has no Human-check line.
- adds or refreshes a `<!-- human-check:start -->` … `<!-- human-check:end -->` block with the rule in `~/.claude/CLAUDE.md`, `~/.codex/AGENTS.md` and `~/.pi/agent/AGENTS.md`.

If those files are generated (e.g. by chezmoi), put the same block and hooks in their source, or the next apply removes them.

## Use

```sh
HUMAN_CHECK=1 claude
HUMAN_CHECK=1 codex
HUMAN_CHECK=1 pi
```

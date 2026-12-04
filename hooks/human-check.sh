#!/usr/bin/env bash
[ "${HUMAN_CHECK:-}" = 1 ] || { cat >/dev/null; exit 0; }

input=$(cat)
mode=$1

if [ "$mode" = post ]; then
  jq -n '{hookSpecificOutput: {hookEventName: "PostToolUse", additionalContext: "Human-check: before your next decision, write one line: \"Human-check (<role>): <what a HUMAN <role> would do next that differs from what I would do> → <what I do now, or why there is no difference>\". Then act on it."}}'
  exit 0
fi

[ "$(jq -r '.stop_hook_active // false' <<<"$input")" = true ] && exit 0
last_turn_text=$(jq -r '.last_assistant_message // empty' <<<"$input")
transcript=$(jq -r '.transcript_path // empty' <<<"$input")
[ -z "$last_turn_text" ] && [ -r "$transcript" ] && sleep 1 && last_turn_text=$(tail -n 400 "$transcript" | jq -rs '
  (map(select(.type == "user" and ((.message.content | type) == "string" or (.message.content | any(.type == "text"))))) | last) as $prompt
  | (if $prompt then (index($prompt) + 1) else 0 end) as $start
  | .[$start:][] | select(.type == "assistant") | .message.content[]? | select(.type == "text") | .text')

grep -q 'Human-check' <<<"$last_turn_text" && exit 0

jq -n '{decision: "block", reason: "Human-check missing. Before you finish: write \"Human-check (<role>): <what a HUMAN <role> would still do before calling this done> → <what I do now, or why there is no difference>\", act on it, then finish."}'

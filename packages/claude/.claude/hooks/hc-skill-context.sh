#!/usr/bin/env bash
# PostToolUse (Skill) and UserPromptExpansion hook: inside herdr-core, add the herdr-specific
# guidance for a skill from <dir>/<skill>.md, so public skills stay generic. HC_SKILL_CONTEXT_DIR
# is a colon-separated list, default ~/.config/herdr-core/skill-context (generic, in this repo)
# then ~/.config/herdr-core/skill-context.local (private guidance that must stay out of this
# public repo; another repo links it there). Every file found is joined in list order.
# The plugin prefix is dropped: tote-issue-tracker:work reads work.md.
# Silent outside herdr-core and for skills without a file.
set -uo pipefail

[ -n "${HC_TERMINAL_ID:-}" ] || exit 0

in=$(cat)
event=$(jq -r '.hook_event_name // empty' <<<"$in")
name=$(jq -r '.tool_input.skill // .command_name // empty' <<<"$in")
name=${name##*:}
[ -n "$event" ] && [ -n "$name" ] || exit 0

c=""
IFS=: read -ra dirs <<<"${HC_SKILL_CONTEXT_DIR:-$HOME/.config/herdr-core/skill-context:$HOME/.config/herdr-core/skill-context.local}"
for d in "${dirs[@]}"; do
  [ -f "$d/$name.md" ] && c+="${c:+$'\n\n'}$(<"$d/$name.md")"
done
[ -n "$c" ] || exit 0

jq -n --arg e "$event" --arg c "$c" '{hookSpecificOutput: {hookEventName: $e, additionalContext: $c}}'

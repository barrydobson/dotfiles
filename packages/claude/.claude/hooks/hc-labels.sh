#!/usr/bin/env bash
# UserPromptSubmit and PostToolUse (Bash) hook: inside herdr-core, keep a terminal's labels true without the
# agent's help. The fleet Dispatch board reads them.
# - A prompt typed by the human, or sent by any terminal but one of this one's children, answers the
#   question in needs-you, so it clears that label. A child's report leaves it alone.
# - A gh pr create that prints a PR URL labels the terminal pr=<url>.
# Silent outside herdr-core; never blocks the prompt or the tool.
set -uo pipefail

[ -n "${HC_TERMINAL_ID:-}" ] || exit 0
in=$(cat)

case "$(jq -r '.hook_event_name // empty' <<<"$in")" in
UserPromptSubmit)
  # hc tags a sent message <hc from="<address> <name>">; the first tag in the prompt names the sender.
  from=$(jq -r '.prompt // empty' <<<"$in" | grep -o -m1 '<hc from="[^" ]*' | head -1 | cut -d'"' -f2)
  if [ -n "$from" ]; then
    parent=$(hc get "$from" --json 2>/dev/null | jq -r '.parent // empty')
    [ "$parent" = "$HC_TERMINAL_ID" ] && exit 0
  fi
  hc label "$HC_TERMINAL_ID" needs-you= >/dev/null 2>&1
  ;;
PostToolUse)
  grep -q 'gh pr create' <<<"$(jq -r '.tool_input.command // empty' <<<"$in")" || exit 0
  url=$(jq -r '.tool_response.stdout // empty' <<<"$in" | grep -oE 'https://github\.com/[^/ ]+/[^/ ]+/pull/[0-9]+' | tail -1)
  [ -n "$url" ] && hc label "$HC_TERMINAL_ID" "pr=$url" >/dev/null 2>&1
  ;;
esac
exit 0

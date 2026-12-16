#!/usr/bin/env bash
# Self-check for hc-labels.sh with a stub hc. Run it after any edit to the hook.
set -uo pipefail

H="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/hc-labels.sh"
T=$(mktemp -d)
trap 'trash "$T"' EXIT
# hc get t5 says its parent is t1 (a child of the hooked terminal); any other terminal has parent t0.
mkdir -p "$T/bin"
cat >"$T/bin/hc" <<EOF
#!/usr/bin/env bash
echo "hc \$*" >>"$T/calls"
[ "\$1" = get ] && { [ "\$2" = t5 ] && echo '{"parent":"t1"}' || echo '{"parent":"t0"}'; }
exit 0
EOF
chmod +x "$T/bin/hc"
export PATH="$T/bin:$PATH"
fail=0

check() { # check <want label call|NONE> <terminal-id> <json>
  : >"$T/calls"
  HC_TERMINAL_ID="$2" bash "$H" <<<"$3"
  local got
  got=$(grep '^hc label' "$T/calls" || true)
  if [ "$1" = NONE ]; then [ -z "$got" ] && r=ok || r=FAIL; else [ "$got" = "$1" ] && r=ok || r=FAIL; fi
  [ "$r" = ok ] || fail=1
  printf '%-4s %s\n' "$r" "$3"
}

check 'hc label t1 needs-you=' t1 '{"hook_event_name":"UserPromptSubmit","prompt":"yes, cancel them"}'
check 'hc label t1 needs-you=' t1 '{"hook_event_name":"UserPromptSubmit","prompt":"<hc from=\"t0 orc\">cancel them</hc>"}'
check NONE t1 '{"hook_event_name":"UserPromptSubmit","prompt":"<hc from=\"t5 impl\">DONE, see report.md</hc>"}'
check NONE '' '{"hook_event_name":"UserPromptSubmit","prompt":"hi"}'
check 'hc label t1 pr=https://github.com/TheTote/x/pull/12' t1 '{"hook_event_name":"PostToolUse","tool_input":{"command":"gh pr create --fill"},"tool_response":{"stdout":"https://github.com/TheTote/x/pull/12\n"}}'
check NONE t1 '{"hook_event_name":"PostToolUse","tool_input":{"command":"gh pr view 12"},"tool_response":{"stdout":"https://github.com/TheTote/x/pull/12"}}'
check NONE t1 '{"hook_event_name":"PostToolUse","tool_input":{"command":"gh pr create --fill"},"tool_response":{"stdout":"","stderr":"no commits"}}'

exit "$fail"

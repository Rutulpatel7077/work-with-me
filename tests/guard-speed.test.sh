#!/usr/bin/env bash
# Both Bash guards run before every command with a 10s limit and block on timeout,
# so a long multi-part command must still be checked well inside that limit.
set -u
HOOKS="$(cd "$(dirname "$0")/.." && pwd)/hooks"
fail=0

cmd='cd app'
for i in $(seq 1 30); do cmd="$cmd; echo $i | head -1 && gh run view $i"; done
payload="$(printf '{"tool_name":"Bash","tool_input":{"command":"%s"}}' "$cmd")"

for guard in git-guard cloud-guard; do
  start=$(date +%s)
  out="$(printf '%s' "$payload" | bash "$HOOKS/$guard.sh")"
  took=$(( $(date +%s) - start ))
  if [ -n "$out" ]; then
    echo "FAIL speed $guard asked on a read-only command -> $out"; fail=1
  elif [ "$took" -gt 2 ]; then
    echo "FAIL speed $guard took ${took}s on a 91-part command, keep it under 2s"; fail=1
  else
    echo "ok   speed $guard took ${took}s on a 91-part command"
  fi
done
exit $fail

#!/usr/bin/env bash
# tests/test-bar-contract.sh -- members Omarchy 4.6 calls on the active bar
# (shell.bar). The host guards some of them with typeof, so a missing member
# does not crash; it silently takes the fallback instead. Keep this list
# explicit: names handled by PluginBarFacade or intentionally left to the
# host's fallback are not bar members.
set -euo pipefail

here=$(cd "$(dirname "$0")/.." && pwd)
bar=$here/Bar.qml

members() {
  sed -nE 's/^\s*(required\s+|readonly\s+)*property\s+\S+\s+([A-Za-z][A-Za-z0-9]*).*/\2/p; s/^\s*function\s+([A-Za-z][A-Za-z0-9]*)\s*\(.*/\1/p' "$bar" | sort -u
}

required=(screenBarSizes barSizeFor cycleBackground)
missing=()
for member in "${required[@]}"; do
  grep -qxF "$member" <(members "$bar") || missing+=("$member")
done

if (( ${#missing[@]} )); then
  echo "FAIL: Bar.qml lacks members Omarchy 4.6 calls on shell.bar:"
  printf '    %s\n' "${missing[@]}"
  exit 1
fi

echo "all passed (${#required[@]} members)"

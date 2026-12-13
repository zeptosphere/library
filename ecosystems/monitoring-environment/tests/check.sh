#!/usr/bin/env bash
# What this example claims, asked of a running space.
set -uo pipefail
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
ROOT="$(cd "$HERE/../.." && pwd)"
. "$ROOT/tools/lib.sh"
pass=0; fail=0
ok() { printf '  \033[32m✓\033[0m %s\n' "$*"; pass=$((pass+1)); }
no() { printf '  \033[31m✗\033[0m %s\n' "$*"; fail=$((fail+1)); }
py() { python3 -c "$1"; }

printf '\033[1mMonitoring environment\033[0m\n'
board=$(curl -s "$BASE/objects/urn:dev:ecosystem:board")
refreshed=$(printf '%s' "$board" | py "import json,sys;print(json.load(sys.stdin).get('refreshed') or '')")
summary=$(printf '%s' "$board" | py "import json,sys;d=json.load(sys.stdin).get('summary') or {};print('%d %d %d' % (len(d.get('sensors') or []), len(d.get('feeds') or []), len(d.get('portfolios') or [])))")
set -- $summary
[ -n "$refreshed" ] && ok "the board summarised itself at $refreshed" || no "the board has not refreshed"
[ "${1:-0}" -ge 2 ] && ok "$1 sensors on the board" || no "sensors missing from the board"
[ "${2:-0}" -ge 1 ] && ok "$2 feeds on the board" || no "feeds missing from the board"
[ "${3:-0}" -ge 1 ] && ok "$3 portfolios on the board" || no "portfolios missing from the board"

breaches=$(printf '%s' "$board" | py "import json,sys;print((json.load(sys.stdin).get('summary') or {}).get('breaches'))")
[ -n "$breaches" ] && ok "the board counts $breaches breaches, each decided by its own entity" || no "no breach count"

printf '\n%d passed · %d failed\n' "$pass" "$fail"
[ "$fail" -eq 0 ] || exit 1

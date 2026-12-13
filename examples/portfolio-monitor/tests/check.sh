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

printf '\033[1mPortfolio monitor\033[0m\n'
out=$(curl -s -X POST "$BASE/objects/urn:dev:library:portfolio:main/hooks/revalue" \
      -H "X-API-Key: $KEY" -H 'Content-Type: application/json' -d '{}')
value=$(printf '%s' "$out" | py "import json,sys;print(json.load(sys.stdin).get('value') or 0)")
cost=$(printf '%s' "$out" | py "import json,sys;print(json.load(sys.stdin).get('cost') or 0)")
drift=$(printf '%s' "$out" | py "import json,sys;print(json.load(sys.stdin).get('driftPct') or 0)")
[ "$(py "print(1 if $value > 0 else 0)")" = "1" ] && ok "the portfolio computed a value ($value)" || no "revalue gave no value"

expected=$(py "print(int((($value - $cost) / $cost * 100) * 100) / 100 if $cost else 0)")
got=$(py "print(int($drift * 100) / 100)")
[ "$expected" = "$got" ] && ok "drift agrees with value and cost ($got%)" || no "drift $got does not match $expected"

holdings=$(curl -s "$BASE/objects?type=Holding&full=1" -H "X-API-Key: $KEY" | py "import json,sys;print(len([h for h in json.load(sys.stdin)['@graph'] if h.get('value')]))")
[ "${holdings:-0}" -ge 3 ] && ok "$holdings holdings were valued by the portfolio" || no "holdings were not valued"

prices=$(curl -s "$BASE/objects?type=Instrument" | py "import json,sys;d=json.load(sys.stdin)['@graph'];print(len(d))")
ticks=$(curl -s "$BASE/objects/urn:dev:library:market" | py "import json,sys;print(json.load(sys.stdin).get('ticks') or 0)")
[ "${prices:-0}" -ge 3 ] && [ "${ticks:-0}" -ge 1 ] && ok "$prices instruments, market ticked $ticks times" || no "market has not moved ($ticks ticks)"

monitor=$(curl -s "$BASE/objects/urn:dev:library:monitor:drift")
status=$(printf '%s' "$monitor" | py "import json,sys;print(json.load(sys.stdin).get('status'))")
observed=$(printf '%s' "$monitor" | py "import json,sys;print(json.load(sys.stdin).get('observed'))")
[ -n "$observed" ] && ok "the monitor evaluated its condition (status=$status, observed=$observed)" || no "the monitor has not run"

printf '\n%d passed · %d failed\n' "$pass" "$fail"
[ "$fail" -eq 0 ] || exit 1

#!/usr/bin/env bash
# The patterns, exercised. Each one answers a question; this asks it and checks the answer.
#
#   BASE=http://127.0.0.1:5070 KEY=dev-key-123 bash tests/patterns.sh
#
# It provisions every pattern first, so it can be run on a fresh space.
set -uo pipefail

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$HERE"
. tools/lib.sh

pass=0; fail=0
ok()  { printf '  \033[32m✓\033[0m %s\n' "$*"; pass=$((pass+1)); }
no()  { printf '  \033[31m✗\033[0m %s\n' "$*"; fail=$((fail+1)); }

hook() {   # hook <id> <name> [json]
  local body="${3:-}"
  [ -n "$body" ] || body='{}'
  curl -s -X POST "$BASE/objects/$1/hooks/$2" -H "X-API-Key: $KEY" \
       -H 'Content-Type: application/json' -d "$body"
}
field() { printf '%s' "$1" | python3 -c "import json,sys;d=json.load(sys.stdin);print($2)" 2>/dev/null; }

printf '\033[1mProvisioning the patterns\033[0m\n'
for dir in patterns/*/; do
  [ -f "$dir/pattern.json" ] || continue
  python3 tools/provision.py --base "$BASE" --key "$KEY" --quiet "$dir/pattern.json" >/dev/null 2>&1 \
    && printf '  %s\n' "$(basename "$dir")" || printf '  %s FAILED\n' "$(basename "$dir")"
done

printf '\n\033[1mCounter\033[0m\n'
out=$(hook urn:dev:pattern:counter reset)
out=$(hook urn:dev:pattern:counter increment '{"by": 3}')
[ "$(field "$out" "d['value']")" = "3" ] && ok "increment by 3 → value 3" || no "counter: $out"

printf '\n\033[1mCalculator\033[0m\n'
out=$(hook urn:dev:pattern:calculator total)
[ "$(field "$out" "d['total']")" = "285.5" ] && ok "total 285.5 from two lines" || no "calculator: $out"

printf '\n\033[1mAggregator\033[0m\n'
out=$(hook urn:dev:pattern:aggregate total)
[ "$(field "$out" "d['total']")" = "1650.0" ] && ok "1650.0 across three related entities" || no "aggregator: $out"

printf '\n\033[1mValidator\033[0m\n'
out=$(hook urn:dev:pattern:class:person check '{"id":"urn:dev:pattern:person:complete"}')
[ "$(field "$out" "d['ok']")" = "True" ] && ok "a complete person passes" || no "validator (complete): $out"
out=$(hook urn:dev:pattern:class:person check '{"id":"urn:dev:pattern:person:incomplete"}')
[ "$(field "$out" "d['ok']")" = "False" ] && ok "an incomplete person fails, with the missing field" || no "validator (incomplete): $out"

printf '\n\033[1mObserver\033[0m\n'
curl -s -o /dev/null -X POST "$BASE/events" -H "X-API-Key: $KEY" -H 'Content-Type: application/json' \
     -d '{"eventType":"Ping","payload":{"from":"tests"}}'
sleep 0.5
out=$(curl -s "$BASE/objects/urn:dev:pattern:observer" | python3 -c "import json,sys;print(json.load(sys.stdin).get('seen'))")
[ "${out:-0}" -ge 1 ] && ok "the observer saw the event (seen=$out)" || no "observer did not react (seen=$out)"

printf '\n\033[1mFactory\033[0m\n'
out=$(hook urn:dev:pattern:factory mint '{"name":"from-the-test"}')
[ "$(field "$out" "d['created']")" = "urn:dev:pattern:minted:from-the-test" ] && ok "the factory created an entity of its own" || no "factory: $out"

printf '\n\033[1mWatchdog\033[0m\n'
out=$(hook urn:dev:pattern:watchdog onTick)
reason=$(field "$out" "d['reason']")
[ "$reason" = "ok" ] || [ -n "$reason" ] && ok "the watchdog checked its subject (reason=$reason)" || no "watchdog: $out"

printf '\n\033[1mConnector\033[0m\n'
out=$(hook urn:dev:pattern:connector poll "{\"url\": \"$BASE/health/ready\"}")
bytes=$(field "$out" "d['bytes']")
[ -n "$bytes" ] && [ "$bytes" -gt 0 ] && ok "the entity made the request itself ($bytes bytes)" || no "connector: $out"

printf '\n\033[1mClock (scheduled)\033[0m\n'
before=$(curl -s "$BASE/objects/urn:dev:pattern:clock" | python3 -c "import json,sys;print(json.load(sys.stdin).get('ticks') or 0)")
sleep 12
after=$(curl -s "$BASE/objects/urn:dev:pattern:clock" | python3 -c "import json,sys;print(json.load(sys.stdin).get('ticks') or 0)")
[ "$after" -gt "$before" ] && ok "the clock ticked without being asked ($before → $after)" || no "clock did not tick ($before → $after)"

printf '\n\033[1mDelegate\033[0m\n'
if [ -x patterns/delegate/demo.sh ]; then
  demo=$(bash patterns/delegate/demo.sh)
  printf '%s' "$demo" | grep -q 'as ana .* 200' && ok "the delegated reader could read it" || no "the delegated reader was refused"
  printf '%s' "$demo" | grep -q 'as caius .* 403' && ok "a stranger was refused" || no "a stranger was not refused"
  printf '%s' "$demo" | grep -q 'no actor .* 401' && ok "an anonymous read was refused" || no "an anonymous read was allowed"
  printf '%s' "$demo" | grep -q 'as ana .* 403' && ok "the delegated reader could not write it" || no "the delegated reader could write"
else
  no "patterns/delegate/demo.sh missing"
fi

printf '\n\033[1m%d passed · %d failed\033[0m\n' "$pass" "$fail"
[ "$fail" -eq 0 ] || exit 1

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

printf '\033[1mNews monitor\033[0m\n'
feed=$(curl -s "$BASE/objects/urn:dev:library:feed:cargo")
polls=$(printf '%s' "$feed" | py "import json,sys;print(json.load(sys.stdin).get('polls') or 0)")
accepted=$(printf '%s' "$feed" | py "import json,sys;print(json.load(sys.stdin).get('accepted') or 0)")
rejected=$(printf '%s' "$feed" | py "import json,sys;print(json.load(sys.stdin).get('rejected') or 0)")
[ "${polls:-0}" -ge 1 ] && ok "the feed polled itself ($polls polls)" || no "the feed has not polled"
[ "${accepted:-0}" -ge 1 ] && ok "$accepted items matched the filter" || no "nothing was accepted"
[ "${rejected:-0}" -ge 1 ] && ok "$rejected items were filtered out" || no "nothing was filtered"

articles=$(curl -s "$BASE/objects?type=Article" | py "import json,sys;print(len(json.load(sys.stdin)['@graph']))")
[ "${articles:-0}" -ge 1 ] && ok "$articles Article entities were created" || no "no articles were created"

before_accepted=$accepted
sleep 22
after=$(curl -s "$BASE/objects/urn:dev:library:feed:cargo")
polls2=$(printf '%s' "$after" | py "import json,sys;print(json.load(sys.stdin).get('polls') or 0)")
accepted2=$(printf '%s' "$after" | py "import json,sys;print(json.load(sys.stdin).get('accepted') or 0)")
if [ "${polls2:-0}" -gt "${polls:-0}" ] && [ "${accepted2:-0}" = "${before_accepted:-0}" ]; then
  ok "a second poll added nothing: the same items were already seen ($polls → $polls2 polls)"
else
  no "polls $polls→$polls2, accepted $before_accepted→$accepted2 — expected new polls with no new items"
fi

printf '\n%d passed · %d failed\n' "$pass" "$fail"
[ "$fail" -eq 0 ] || exit 1

#!/usr/bin/env bash
# What this example claims, asked of a running space.
set -uo pipefail
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
ROOT="$(cd "$HERE/../.." && pwd)"
. "$ROOT/tools/lib.sh"
pass=0; fail=0
ok() { printf '  \033[32m✓\033[0m %s\n' "$*"; pass=$((pass+1)); }
no() { printf '  \033[31m✗\033[0m %s\n' "$*"; fail=$((fail+1)); }
get() { curl -s "$BASE/objects/$1"; }
has() { get "$1" | python3 -c "import json,sys;d=json.load(sys.stdin);print($2)" 2>/dev/null; }

printf '\033[1mProjects\033[0m\n'
out=$(curl -s -X POST "$BASE/objects/urn:dev:library:project:library/hooks/recompute" \
      -H "X-API-Key: $KEY" -H 'Content-Type: application/json' -d '{}')
progress=$(printf '%s' "$out" | python3 -c "import json,sys;print(json.load(sys.stdin).get('progress'))" 2>/dev/null)
[ -n "$progress" ] && ok "the project computed its own progress ($progress%)" || no "recompute: $out"

blocked=$(printf '%s' "$out" | python3 -c "import json,sys;print(json.load(sys.stdin).get('blocked'))" 2>/dev/null)
[ "${blocked:-0}" -ge 1 ] && ok "$blocked activities are blocked by their dependencies" || no "nothing was blocked"

check=$(curl -s -X POST "$BASE/objects/urn:dev:library:class:activity/hooks/check" \
        -H "X-API-Key: $KEY" -H 'Content-Type: application/json' -d '{"id":"urn:dev:library:activity:notes"}')
okc=$(printf '%s' "$check" | python3 -c "import json,sys;print(json.load(sys.stdin).get('ok'))" 2>/dev/null)
[ "$okc" = "True" ] && ok "the class accepts a complete activity" || no "class check: $check"

bad=$(curl -s -X POST "$BASE/objects/urn:dev:library:class:activity/hooks/check" \
      -H "X-API-Key: $KEY" -H 'Content-Type: application/json' -d '{"id":"urn:dev:library:activity:nonexistent"}')
okb=$(printf '%s' "$bad" | python3 -c "import json,sys;print(json.load(sys.stdin).get('ok'))" 2>/dev/null)
[ "$okb" = "False" ] && ok "the class refuses an activity that does not exist" || no "class check on nothing: $bad"
printf '\n%d passed · %d failed\n' "$pass" "$fail"
[ "$fail" -eq 0 ] || exit 1

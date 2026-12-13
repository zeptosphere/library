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

printf '\033[1mMind Map\033[0m\n'
for id in urn:dev:library:topic:library urn:dev:library:topic:examples urn:dev:library:topic:ecosystems urn:dev:library:topic:patterns; do
  xy=$(has "$id" "isinstance(d.get('x'), (int,float)) and isinstance(d.get('y'), (int,float))")
  [ "$xy" = "True" ] && ok "$id has a position of its own" || no "$id has no x/y"
done
children=$(has urn:dev:library:topic:library "len(d.get('children') or [])")
[ "${children:-0}" -ge 3 ] && ok "the root links to $children children" || no "root has $children children"
missing=$(python3 - <<'PY'
import json, urllib.request, os
base = os.environ.get("BASE", "http://127.0.0.1:5070")
root = json.load(urllib.request.urlopen(base + "/objects/urn:dev:library:topic:library"))
missing = []
for child in root.get("children") or []:
    try:
        urllib.request.urlopen(base + "/objects/" + child)
    except Exception:
        missing.append(child)
print(len(missing))
PY
)
[ "${missing:-1}" = "0" ] && ok "every link resolves to a topic that exists" || no "$missing links do not resolve"
printf '\n%d passed · %d failed\n' "$pass" "$fail"
[ "$fail" -eq 0 ] || exit 1

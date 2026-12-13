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

printf '\033[1mNotes\033[0m\n'
for id in urn:dev:library:note:welcome urn:dev:library:note:how-this-works urn:dev:library:note:your-first-note; do
  title=$(has "$id" "d.get('title','')")
  body=$(has "$id" "len(d.get('body',''))")
  if [ -n "$title" ] && [ "${body:-0}" -gt 40 ]; then
    ok "$id — $title ($body characters)"
  else
    no "$id is missing or empty"
  fi
done
type=$(get urn:dev:library:note:welcome | python3 -c "import json,sys;print(json.load(sys.stdin).get('@type'))" 2>/dev/null)
[ "$type" = "Note" ] && ok "the entities are of type Note" || no "unexpected type: $type"
printf '\n%d passed · %d failed\n' "$pass" "$fail"
[ "$fail" -eq 0 ] || exit 1

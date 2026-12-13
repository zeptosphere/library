#!/usr/bin/env bash
# What this ecosystem claims, asked of a running space.
set -uo pipefail
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
ROOT="$(cd "$HERE/../.." && pwd)"
. "$ROOT/tools/lib.sh"
pass=0; fail=0
ok() { printf '  \033[32m✓\033[0m %s\n' "$*"; pass=$((pass+1)); }
no() { printf '  \033[31m✗\033[0m %s\n' "$*"; fail=$((fail+1)); }
has() { curl -s "$BASE/objects/$1" | python3 -c "import json,sys;d=json.load(sys.stdin);print($2)" 2>/dev/null; }

printf '\033[1mPersonal workspace\033[0m\n'
for id in urn:dev:ecosystem:topic:a-note urn:dev:ecosystem:topic:an-activity urn:dev:ecosystem:topic:a-project; do
  target=$(has "$id" "d.get('represents','')")
  if [ -z "$target" ]; then no "$id represents nothing"; continue; fi
  code=$(curl -s -o /tmp/eco-target.json -w '%{http_code}' "$BASE/objects/$target")
  type=$(python3 -c "import json;print(json.load(open('/tmp/eco-target.json')).get('@type'))" 2>/dev/null)
  if [ "$code" = "200" ]; then ok "$id → $type ($target)"; else no "$id represents $target, which answers $code"; fi
done

root_children=$(has urn:dev:ecosystem:topic:workspace "len(d.get('children') or [])")
[ "${root_children:-0}" -ge 3 ] && ok "the workspace root links to $root_children represented entities" || no "root has $root_children children"

printf '\n%d passed · %d failed\n' "$pass" "$fail"
[ "$fail" -eq 0 ] || exit 1

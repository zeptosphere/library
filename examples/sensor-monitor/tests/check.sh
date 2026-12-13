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

printf '\033[1mSensor monitor\033[0m\n'
for id in urn:dev:library:sensor:kiln urn:dev:library:sensor:press; do
  obj=$(curl -s "$BASE/objects/$id")
  recorded=$(printf '%s' "$obj" | py "import json,sys;print(json.load(sys.stdin).get('recorded') or 0)")
  history=$(printf '%s' "$obj" | py "import json,sys;print(len(json.load(sys.stdin).get('measurements') or []))")
  [ "${recorded:-0}" -ge 1 ] && ok "$id recorded $recorded measurements ($history kept)" || no "$id has recorded nothing"
done

# The judgement must agree with the threshold at the moment of measurement.
check=$(curl -s "$BASE/objects/urn:dev:library:sensor:kiln" | py "
import json,sys
d=json.load(sys.stdin)
th=float(d.get('threshold') or 0)
bad=[m for m in (d.get('measurements') or []) if bool(m.get('breach')) != (float(m.get('value') or 0) >= th)]
print(len(bad))
")
[ "${check:-1}" = "0" ] && ok "every stored measurement was judged correctly against the threshold" || no "$check measurements disagree with the threshold"

before=$(curl -s "$BASE/objects/urn:dev:library:sensor:kiln" | py "import json,sys;print(json.load(sys.stdin).get('recorded') or 0)")
sleep 7
after=$(curl -s "$BASE/objects/urn:dev:library:sensor:kiln" | py "import json,sys;print(json.load(sys.stdin).get('recorded') or 0)")
[ "$after" -gt "$before" ] && ok "it kept measuring while nothing was watching ($before → $after)" || no "no new measurement ($before → $after)"

printf '\n%d passed · %d failed\n' "$pass" "$fail"
[ "$fail" -eq 0 ] || exit 1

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

printf '\033[1mAnatomy\033[0m\n'

# 1 — every object the manifest declares is there, with the type it claims
for pair in \
  "urn:example:note:welcome:Note" \
  "urn:example:methods:notes:Methods" \
  "urn:example:project:one:Project" \
  "urn:example:task:one:Task" \
  "urn:example:task:two:Task" \
  "urn:example:sensor:kiln:Sensor"; do
  id="${pair%:*}"; want="${pair##*:}"
  type=$(has "$id" "d.get('@type','')")
  [ "$type" = "$want" ] && ok "$id is a $want" || no "$id is '${type:-missing}', expected $want"
done

# 2 — the envelope: identity, context, version and timestamp are the server's
version=$(has urn:example:note:welcome "d.get('version',0)")
stamp=$(has urn:example:note:welcome "d.get('lastModified','')")
[ "${version:-0}" -ge 1 ] && ok "the note carries a version ($version)" || no "no version on the note"
[ -n "$stamp" ] && ok "the note carries lastModified ($stamp)" || no "no lastModified on the note"

# 3 — relationships are identities, not copies
refs=$(has urn:example:project:one "','.join(d.get('tasks') or [])")
[ "$refs" = "urn:example:task:one,urn:example:task:two" ] && ok "the project points at its two tasks" \
  || no "unexpected task references: $refs"

# 4 — behaviour held in another object answers for the project
text=$(curl -s "$BASE/objects/urn:example:project:one/render" | python3 -c "import json,sys;d=json.load(sys.stdin);print(d.get('rendered_by','')+' | '+str(d.get('text','')))" 2>/dev/null)
case "$text" in
  "to_text | Example project") ok "rendering resolves the shared hook: $text" ;;
  *) no "rendering did not resolve the shared hook: ${text:-nothing}" ;;
esac

# 5 — the monitor measures when asked, and keeps its own history
first=$(curl -s -X POST -H "Content-Type: application/json" -H "X-API-Key: $KEY" -d "{}" \
  "$BASE/objects/urn:example:sensor:kiln/hooks/measure" | python3 -c "import json,sys;d=json.load(sys.stdin);print(d.get('reading'))" 2>/dev/null)
case "$first" in
  ''|*[!0-9]*) no "the measure hook did not answer with a reading: $first" ;;
  *) ok "the measure hook answered ($first)" ;;
esac
readings=$(has urn:example:sensor:kiln "len(d.get('readings') or [])")
[ "${readings:-0}" -ge 1 ] && ok "the monitor kept its own readings ($readings)" || no "the monitor kept no readings"

printf '\n%d passed · %d failed\n' "$pass" "$fail"
[ "$fail" -eq 0 ] || exit 1

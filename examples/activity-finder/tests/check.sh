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
hook() { curl -s -X POST -H "Content-Type: application/json" -H "X-API-Key: $KEY" -d '{}' "$BASE/objects/$1/hooks/$2"; }
field() { python3 -c "import json,sys;d=json.load(sys.stdin);print(d.get('$1'))" 2>/dev/null; }

FINDER=urn:dev:library:finder:activities
READER=urn:dev:library:profile:reader

printf '\033[1mActivity finder\033[0m\n'

type=$(has "$FINDER" "d.get('@type','')")
[ "$type" = "Finder" ] && ok "the finder is an entity of type Finder" || no "finder type is '${type:-missing}'"
type=$(has "$READER" "d.get('@type','')")
[ "$type" = "Reader" ] && ok "the reader is an entity of its own" || no "reader type is '${type:-missing}'"

# 0 — start from nothing, so the first look has something to find. The check deletes what the finder
# created and forgets what it has seen; that is a test operation, not something an application does.
python3 - "$BASE" "$KEY" <<'PYEOF'
import json, sys, urllib.request
base, key = sys.argv[1], sys.argv[2]
def call(method, path, body=None):
    data = json.dumps(body).encode() if body is not None else None
    req = urllib.request.Request(base + path, data=data, method=method,
                                 headers={"X-API-Key": key, "Content-Type": "application/json"})
    try:
        with urllib.request.urlopen(req, timeout=15) as r:
            raw = r.read().decode()
            return json.loads(raw) if raw.strip().startswith("{") else {}
    except Exception:
        return {}
finder = call("GET", "/objects/urn:dev:library:finder:activities?full=1")
for identity in finder.get("discovered") or []:
    call("DELETE", "/objects/" + identity)
if finder:
    finder["seen"] = []
    finder["discovered"] = []
    finder["kept"] = 0
    finder["skipped"] = 0
    finder["polls"] = 0
    call("PUT", "/objects/urn:dev:library:finder:activities", finder)
# and the reader starts with the interests the package ships with, so the first look scores against them
call("PUT", "/objects/urn:dev:library:profile:reader", {
    "@context": "https://sodea.org/context/1", "@id": "urn:dev:library:profile:reader", "@type": "Reader",
    "category": "activity-finder", "slug": "reader", "title": "The reader",
    "interests": ["walking", "astronomy"], "marked": {}})
PYEOF

# 1 — discovery creates entities
first=$(hook "$FINDER" onTick)
new=$(printf '%s' "$first" | field new)
case "${new:-x}" in
  ''|*[!0-9]*) no "the discover hook did not answer: $first" ;;
  0) no "the finder found nothing on its first look" ;;
  *) ok "the first look created $new activity entities" ;;
esac

count=$(python3 -c "import json,sys;d=json.load(sys.stdin);print(len(d.get('discovered') or []))" <<< "$(get "$FINDER")")
[ "${count:-0}" -gt 0 ] && ok "the finder records what it discovered ($count identities)" || no "the finder kept no list of discoveries"

# 2 — the second look finds nothing new
second=$(hook "$FINDER" onTick)
again=$(printf '%s' "$second" | field new)
[ "${again:-x}" = "0" ] && ok "the second look created nothing — the seen list works" \
  || no "the second look created $again duplicates"

# 3 — the entities are real, typed, and carry the score they were given
ident=$(python3 -c "import json,sys;d=json.load(sys.stdin);print((d.get('discovered') or [''])[0])" <<< "$(get "$FINDER")")
t=$(has "$ident" "d.get('@type','')")
s=$(has "$ident" "d.get('score')")
[ "$t" = "Activity" ] && ok "a discovery is an Activity ($ident)" || no "unexpected type: $t"
case "${s:-x}" in ''|x) no "the activity carries no score" ;; *) ok "the score was written when it was found ($s)" ;; esac
when=$(has "$ident" "d.get('foundAt','')")
[ -n "$when" ] && ok "the activity records when it was found ($when)" || no "no foundAt on the activity"

# 4 — the score follows the reader's interests, when asked to follow them
curl -s -X PUT -H "Content-Type: application/json" -H "X-API-Key: $KEY" \
  -d '{"@context":"https://sodea.org/context/1","@id":"urn:dev:library:profile:reader","@type":"Reader","category":"activity-finder","slug":"reader","title":"The reader","interests":["comedy"],"marked":{}}' \
  "$BASE/objects/$READER" >/dev/null
rescored=$(hook "$FINDER" rescore)
n=$(printf '%s' "$rescored" | field rescored)
case "${n:-x}" in
  ''|*[!0-9]*) no "rescore did not answer: $rescored" ;;
  0) no "rescore changed nothing after the interests changed" ;;
  *) ok "rescore re-scored $n activities against the new interest" ;;
esac
s=$(has "$ident" "d.get('score')")
[ "${s:-1}" = "0" ] && ok "an activity with no matching interest now scores 0" || no "score after rescore: $s"

printf '\n%d passed · %d failed\n' "$pass" "$fail"
[ "$fail" -eq 0 ] || exit 1

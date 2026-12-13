#!/usr/bin/env bash
# What this ecosystem claims, asked of a running space.
set -uo pipefail
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
ROOT="$(cd "$HERE/../.." && pwd)"
. "$ROOT/tools/lib.sh"
pass=0; fail=0
ok() { printf '  \033[32m✓\033[0m %s\n' "$*"; pass=$((pass+1)); }
no() { printf '  \033[31m✗\033[0m %s\n' "$*"; fail=$((fail+1)); }
get() { curl -s "$BASE/objects/$1"; }
has() { get "$1" | python3 -c "import json,sys;d=json.load(sys.stdin);print($2)" 2>/dev/null; }
post() { curl -s -X POST -H "Content-Type: application/json" -H "X-API-Key: $KEY" -d "$2" "$BASE/objects/$1/hooks/$3"; }
f() { python3 -c "import json,sys;d=json.load(sys.stdin);print(d.get('$1'))" 2>/dev/null; }

HUB=urn:dev:library:hub:intelligent
WS=urn:dev:library:research:workspace

printf '\033[1mIntelligent environment\033[0m\n'

[ "$(has "$HUB" "d.get('@type','')")" = "Hub" ] && ok "the hub is an entity" || no "no hub"

# 0 — a clean board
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
hub = call("GET", "/objects/urn:dev:library:hub:intelligent?full=1")
if hub:
    hub["chains"] = []
    hub["promoted"] = 0
    call("PUT", "/objects/urn:dev:library:hub:intelligent", hub)
PYEOF

# 1 — the ecosystem needs the two examples; the finder must have created something to promote
activity=$(curl -s "$BASE/objects?type=Activity" | python3 -c "
import json,sys
g = json.load(sys.stdin).get('@graph') or []
picked = [a for a in g if (a.get('score') or 0) > 0] or g
print(picked[0]['@id'] if picked else '')
" 2>/dev/null)
if [ -z "$activity" ]; then
  no "no activity to promote — install and run examples/activity-finder first"
  printf '\n%d passed · %d failed\n' "$pass" "$fail"; exit 1
fi
ok "there is an activity to promote ($activity)"

# 2 — promotion makes a question, and does not copy the activity
promoted=$(post "$HUB" "{\"activity\":\"$activity\"}" promote)
question=$(printf '%s' "$promoted" | f question)
[ "$(has "$question" "d.get('@type','')")" = "Question" ] && ok "promotion created a Question ($question)" \
  || no "promotion did not create a question: $promoted"
from=$(has "$question" "d.get('from','')")
[ "$from" = "$activity" ] && ok "the question points back at the activity, by identity" || no "the question does not point back: $from"

# 3 — the research workspace knows about it, without being told separately
listed=$(has "$WS" "'$question' in (d.get('questions') or [])")
[ "$listed" = "True" ] && ok "the research workspace lists the new question" || no "the workspace does not list it"

# 4 — promoting the same activity again does nothing new
again=$(post "$HUB" "{\"activity\":\"$activity\"}" promote)
reason=$(printf '%s' "$again" | f reason)
[ "$reason" = "already on the board" ] && ok "promoting twice is idempotent" || no "second promotion: $again"

# 5 — the chain is a reference, and survives a read
chain=$(has "$HUB" "((d.get('chains') or [{}])[0]).get('activity','')")
[ "$chain" = "$activity" ] && ok "the hub records the chain as identities" || no "chain not recorded: $chain"

# 6 — the hub reports the state of the chain, including whether it has been answered
status=$(post "$HUB" '{}' status)
chains=$(printf '%s' "$status" | f chains)
[ "${chains:-0}" -ge 1 ] && ok "the hub reports $chains chain(s), answered $(printf '%s' "$status" | f answered)" \
  || no "the hub reports nothing: $status"

printf '\n%d passed · %d failed\n' "$pass" "$fail"
[ "$fail" -eq 0 ] || exit 1

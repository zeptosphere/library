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
post() { curl -s -X POST -H "Content-Type: application/json" -H "X-API-Key: $KEY" -d "$2" "$BASE/objects/$1/hooks/$3"; }
f() { python3 -c "import json,sys;d=json.load(sys.stdin);print(d.get('$1'))" 2>/dev/null; }

WS=urn:dev:library:research:workspace
Q1=urn:dev:library:question:q-identity-outlives
H1=urn:dev:library:hypothesis:h-structure-beats-text

printf '\033[1mResearch workspace\033[0m\n'

# 0 — a clean board: forget the answers and the evidence, so the check tests the hooks and not history.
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
ws = call("GET", "/objects/urn:dev:library:research:workspace?full=1")
for qid in ws.get("questions") or []:
    question = call("GET", "/objects/" + qid + "?full=1")
    for fid in question.get("findings") or []:
        call("DELETE", "/objects/" + fid)
    question["findings"] = []
    question["status"] = "open"
    call("PUT", "/objects/" + qid, question)
for hid in ["urn:dev:library:hypothesis:h-structure-beats-text"]:
    hypothesis = call("GET", "/objects/" + hid + "?full=1")
    hypothesis["for"] = []
    hypothesis["against"] = []
    hypothesis["status"] = "open"
    call("PUT", "/objects/" + hid, hypothesis)
PYEOF

[ "$(has "$WS" "d.get('@type','')")" = "Workspace" ] && ok "the workspace is an entity" || no "no workspace"
[ "$(has urn:dev:library:agent:reader "d.get('@type','')")" = "Agent" ] && ok "the agent is an entity of its own" || no "no agent"
[ "$(has "$Q1" "d.get('@type','')")" = "Question" ] && ok "a question is an entity" || no "no question"

# 1 — the agent answers by writing a finding that cites a reference
answer=$(post "$WS" "{\"question\":\"$Q1\"}" ask)
answered=$(printf '%s' "$answer" | f answered)
finding=$(printf '%s' "$answer" | f finding)
case "$answered" in
  True|true) ok "the agent answered: $finding" ;;
  *) no "the agent did not answer: $answer" ;;
esac

if [ -n "${finding:-None}" ] && [ "$finding" != "None" ]; then
  [ "$(has "$finding" "d.get('@type','')")" = "Finding" ] && ok "the answer is a Finding entity" || no "the answer is not a Finding"
  cite=$(has "$finding" "(d.get('cites') or [''])[0]")
  [ "$(has "$cite" "d.get('@type','')")" = "Reference" ] && ok "it cites a Reference that exists ($cite)" || no "citation does not resolve: $cite"
  by=$(has "$finding" "d.get('by','')")
  [ "$by" = "urn:dev:library:agent:reader" ] && ok "the finding records which agent made it" || no "unexpected author: $by"
  inq=$(has "$Q1" "'$finding' in (d.get('findings') or [])")
  [ "$inq" = "True" ] && ok "the question now lists the finding" || no "the question does not know its finding"
fi

# 2 — asking again does not make a second finding
again=$(post "$WS" "{\"question\":\"$Q1\"}" ask)
reason=$(printf '%s' "$again" | f reason)
[ "$reason" = "already answered" ] && ok "asking again is refused, and says why" || no "second ask: $again"

# 3 — a hypothesis grades itself from its own evidence
grade=$(post "$WS" "{\"hypothesis\":\"$H1\"}" grade)
status=$(printf '%s' "$grade" | f status)
[ "$status" = "open" ] && ok "an unevidenced hypothesis grades as open" || no "unexpected first grade: $status"

hyp=$(get "$H1" | python3 -c "
import json, sys
d = json.loads(sys.stdin.read())
d['for'] = (d.get('for') or []) + ['urn:dev:library:finding:q-identity-outlives-1']
print(json.dumps(d))
" 2>/dev/null)
curl -s -X PUT -H "Content-Type: application/json" -H "X-API-Key: $KEY" -d "$hyp" "$BASE/objects/$H1" >/dev/null
grade=$(post "$WS" "{\"hypothesis\":\"$H1\"}" grade)
status=$(printf '%s' "$grade" | f status)
[ "$status" = "supported" ] && ok "with one finding attached it grades as supported" || no "unexpected grade: $status"

printf '\n%d passed · %d failed\n' "$pass" "$fail"
[ "$fail" -eq 0 ] || exit 1

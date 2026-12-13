#!/usr/bin/env bash
# The whole Library, end to end, against a running space.
#
#   BASE=http://127.0.0.1:5070 KEY=dev-key-123 PROTEUS=/path/to/proteus.js bash tests/run.sh
#
# Provisions the three examples and the ecosystem, then runs each check, the patterns, and two
# properties that only appear when the examples are installed together:
#   - a reset removes only what the example declares
#   - an entity authored in one application is visible in another, by reference
set -uo pipefail

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$HERE"
. tools/lib.sh

fail=0
step() { printf '\n\033[1m%s\033[0m\n' "$*"; }
run()  { if "$@" >/tmp/lib-step.log 2>&1; then cat /tmp/lib-step.log | sed 's/^/  /'; else cat /tmp/lib-step.log | sed 's/^/  /'; printf '  \033[31mstep failed\033[0m\n'; fail=$((fail+1)); fi; }

step "Provisioning"
for pkg in examples/notes examples/mind-map examples/projects examples/news-monitor examples/anatomy \
           examples/portfolio-monitor examples/sensor-monitor \
           examples/activity-finder examples/research-workspace \
           ecosystems/personal-workspace ecosystems/monitoring-environment ecosystems/intelligent-environment; do
  printf '  %s\n' "$pkg"
  bash "$pkg/proteus/provision.sh" >/tmp/lib-prov.log 2>&1 || { printf '    failed\n'; tail -3 /tmp/lib-prov.log | sed 's/^/    /'; fail=$((fail+1)); }
done

step "Checks"
for pkg in examples/notes examples/mind-map examples/projects examples/news-monitor examples/anatomy \
           examples/portfolio-monitor examples/sensor-monitor \
           examples/activity-finder examples/research-workspace \
           ecosystems/personal-workspace ecosystems/monitoring-environment ecosystems/intelligent-environment; do
  run bash "$pkg/tests/check.sh"
done

step "Patterns"
run bash tests/patterns.sh

step "A reset removes only what the example declares"
spare="urn:dev:library:note:not-from-the-example"
curl -s -o /dev/null -X PUT "$BASE/objects/$spare" -H "X-API-Key: $KEY" -H 'Content-Type: application/json' \
     -d '{"@context":"https://sodea.org/context/1","@id":"urn:dev:library:note:not-from-the-example","@type":"Note","title":"Mine, not the example'"'"'s","body":"This note was not created by the example. A reset must leave it alone."}'
bash examples/notes/proteus/reset.sh >/tmp/lib-reset.log 2>&1
kept=$(curl -s -o /dev/null -w '%{http_code}' "$BASE/objects/$spare")
restored=$(curl -s -o /dev/null -w '%{http_code}' "$BASE/objects/urn:dev:library:note:welcome")
if [ "$kept" = "200" ] && [ "$restored" = "200" ]; then
  printf '  \033[32m✓\033[0m the example came back and the note that was not its own survived\n'
else
  printf '  \033[31m✗\033[0m after reset: spare %s, example %s\n' "$kept" "$restored"; fail=$((fail+1))
fi
curl -s -o /dev/null -X DELETE "$BASE/objects/$spare" -H "X-API-Key: $KEY"

step "An entity authored in one application is visible in another"
note_body=$(curl -s "$BASE/objects/urn:dev:library:note:how-this-works" | python3 -c "import json,sys;print(json.load(sys.stdin).get('body','')[:40])")
represented=$(curl -s "$BASE/objects/urn:dev:ecosystem:topic:a-note" | python3 -c "import json,sys;print(json.load(sys.stdin).get('represents',''))")
if [ "$represented" = "urn:dev:library:note:how-this-works" ] && [ -n "$note_body" ]; then
  printf '  \033[32m✓\033[0m the topic points at the note itself, not at a copy\n'
else
  printf '  \033[31m✗\033[0m the topic represents %s\n' "$represented"; fail=$((fail+1))
fi

printf '\n\033[1m%s\033[0m\n' "$([ "$fail" -eq 0 ] && echo "Library: everything passed" || echo "$fail step(s) failed")"
[ "$fail" -eq 0 ] || exit 1

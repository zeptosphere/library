#!/usr/bin/env bash
# Provision every example and ecosystem in the Library, in the order they depend on each other.
#
#   bash tools/provision.sh                                  # against the Quickstart's server
#   BASE=http://127.0.0.1:5010 KEY=dev-key-123 bash tools/provision.sh
#
# Idempotent: running it twice changes nothing. It does not need a server of its own — any Morpheus
# will do.
set -uo pipefail

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$HERE"

export BASE="${BASE:-http://127.0.0.1:5070}"
export KEY="${KEY:-dev-key-123}"
PY="${PYTHON:-python3}"

order=(
  examples/notes
  examples/mind-map
  examples/projects
  examples/news-monitor
  examples/anatomy
  examples/portfolio-monitor
  examples/sensor-monitor
  examples/activity-finder
  examples/research-workspace
  ecosystems/personal-workspace
  ecosystems/monitoring-environment
  ecosystems/intelligent-environment
)

fail=0
for pkg in "${order[@]}"; do
  printf '%-34s ' "$pkg"
  if bash "$pkg/provision/provision.sh" >/tmp/lib-prov.log 2>&1; then
    printf 'ok\n'
  else
    printf 'FAILED\n'
    tail -3 /tmp/lib-prov.log | sed 's/^/    /'
    fail=$((fail+1))
  fi
done

# The patterns are single-capability entities rather than applications, but they belong in a full
# installation: they are what Guided Discovery and conformance work will draw on.
for dir in patterns/*/; do
  [ -f "$dir/pattern.json" ] || continue
  printf '%-34s ' "$dir"
  if "$PY" tools/provision.py --base "$BASE" --key "$KEY" --quiet "$dir/pattern.json" >/tmp/lib-prov.log 2>&1; then
    printf 'ok\n'
  else
    printf 'FAILED\n'; tail -3 /tmp/lib-prov.log | sed 's/^/    /'; fail=$((fail+1))
  fi
done

echo
if [ "$fail" -eq 0 ]; then
  echo "All packages provisioned into $BASE"
  echo "Check them with: bash tests/run.sh   (or each package's tests/check.sh)"
else
  echo "$fail package(s) failed"
fi
[ "$fail" -eq 0 ]

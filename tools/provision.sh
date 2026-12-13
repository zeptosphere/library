#!/usr/bin/env bash
# Provision every example and ecosystem in the Library, in the order they depend on each other.
#
#   bash tools/provision.sh                                  # against the Quickstart's server
#   BASE=http://127.0.0.1:5010 KEY=dev-key-123 bash tools/provision.sh
#
# Idempotent: running it twice changes nothing. It does not need a server of its own — any Morpheus
# with Proteus will do.
set -uo pipefail

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$HERE"

export BASE="${BASE:-http://127.0.0.1:5070}"
export KEY="${KEY:-dev-key-123}"
if [ -z "${PROTEUS:-}" ]; then
  for candidate in \
      "$HOME/quickstart/vendor/proteus/proteus.js" \
      "$HOME/dev/quickstart/vendor/proteus/proteus.js" \
      "$HOME/Library/CloudStorage/Dropbox/quickstart/vendor/proteus/proteus.js"; do
    [ -f "$candidate" ] && PROTEUS="$candidate" && break
  done
fi
export PROTEUS="${PROTEUS:-}"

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
  if bash "$pkg/proteus/provision.sh" >/tmp/lib-prov.log 2>&1; then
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
  [ -f "$dir/pattern.proteus" ] || continue
  printf '%-34s ' "$dir"
  if node "$PROTEUS" "$dir/pattern.proteus" "$BASE" --key="$KEY" --no-record >/tmp/lib-prov.log 2>&1; then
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

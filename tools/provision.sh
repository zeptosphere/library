#!/usr/bin/env bash
# Provision every example and ecosystem in the Library, in the order they depend on each other.
#
#   bash tools/provision.sh                                  # against the Quickstart's server
#   BASE=http://127.0.0.1:5010 KEY=dev-key-123 bash tools/provision.sh
#
# Idempotent: running it twice changes nothing. It does not need a server of its own — any Morpheus
# with the mixer will do.
set -uo pipefail

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$HERE"

export BASE="${BASE:-http://127.0.0.1:5070}"
export KEY="${KEY:-dev-key-123}"
if [ -z "${MIXER:-}" ]; then
  for candidate in \
      "$HOME/quickstart/vendor/provisioning/mixer/mixer.js" \
      "$HOME/dev/quickstart/vendor/provisioning/mixer/mixer.js" \
      "$HOME/Library/CloudStorage/Dropbox/quickstart/vendor/provisioning/mixer/mixer.js"; do
    [ -f "$candidate" ] && MIXER="$candidate" && break
  done
fi
export MIXER="${MIXER:-}"

order=(
  examples/notes
  examples/mind-map
  examples/projects
  examples/news-monitor
  examples/portfolio-monitor
  examples/sensor-monitor
  ecosystems/personal-workspace
  ecosystems/monitoring-environment
)

fail=0
for pkg in "${order[@]}"; do
  printf '%-34s ' "$pkg"
  if bash "$pkg/mixer/provision.sh" >/tmp/lib-prov.log 2>&1; then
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
  [ -f "$dir/pattern.mix" ] || continue
  printf '%-34s ' "$dir"
  if node "$MIXER" "$dir/pattern.mix" "$BASE" --key="$KEY" --no-record >/tmp/lib-prov.log 2>&1; then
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

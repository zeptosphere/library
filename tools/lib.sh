#!/usr/bin/env bash
# Shared helpers for an example's mixer scripts.
#
# The mixer creates and merges; it has no delete instruction. Removing an example is an API
# operation, and it is deliberately narrow: only the identities listed in the example's
# entities.txt are deleted, so an example can be reset inside a space that holds other things.
#
# Environment:
#   BASE  the server, e.g. http://127.0.0.1:5070   (default: http://127.0.0.1:5070)
#   KEY   the write credential                     (default: dev-key-123)
#   MIXER path to mixer.js                         (default: vendor/provisioning/mixer/mixer.js)

BASE="${BASE:-http://127.0.0.1:5070}"
KEY="${KEY:-dev-key-123}"
MIXER="${MIXER:-vendor/provisioning/mixer/mixer.js}"

lib_fail() { printf '\033[31m✗\033[0m %s\n' "$*" >&2; exit 1; }

lib_check() {
  command -v node >/dev/null || lib_fail "node is needed for the mixer"
  [ -f "$MIXER" ] || lib_fail "no mixer at $MIXER — set MIXER=/path/to/mixer.js"
  curl -sf "$BASE/health/ready" >/dev/null || lib_fail "no server at $BASE"
}

lib_provision() {   # lib_provision <example-dir>
  local dir="$1"
  lib_check
  node "$MIXER" "$dir/mixer/setup.mix" "$BASE" --key="$KEY"
}

lib_remove() {      # lib_remove <example-dir>
  local dir="$1"
  local list="$dir/entities.txt"
  [ -f "$list" ] || lib_fail "no entities.txt in $dir"
  lib_check
  while read -r id; do
    [ -n "$id" ] || continue
    code=$(curl -s -o /dev/null -w '%{http_code}' -X DELETE "$BASE/objects/$id" -H "X-API-Key: $KEY")
    printf '  %-46s %s\n' "$id" "$code"
  done < "$list"
}

lib_reset() {       # lib_reset <example-dir>
  lib_remove "$1"
  lib_provision "$1"
}

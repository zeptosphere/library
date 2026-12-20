#!/usr/bin/env bash
# Shared helpers for the Library's provisioning scripts.
#
# The definitions are JSON and tools/provision.py applies them with the Python standard library.
# Removal is an API operation, deliberately narrow: only the identities listed in the example's
# entities.txt are deleted, so an example can be reset inside a space that holds other things.
#
# Environment:
#   BASE  the server, e.g. http://127.0.0.1:5070   (default: http://127.0.0.1:5070)
#   KEY   the write credential                     (default: dev-key-123)
#   PYTHON  Python 3 interpreter                   (default: python3)

BASE="${BASE:-http://127.0.0.1:5070}"
KEY="${KEY:-dev-key-123}"
LIB_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PY="${PYTHON:-python3}"

lib_fail() { printf '\033[31m✗\033[0m %s\n' "$*" >&2; exit 1; }

lib_check() {
  command -v "$PY" >/dev/null || lib_fail "python3 is needed to provision"
  curl -sf "$BASE/health/ready" >/dev/null || lib_fail "no server at $BASE"
}

lib_provision() {   # lib_provision <example-dir>
  local dir="$1"
  local definition="$dir/provision/setup.json"
  [ -f "$definition" ] || lib_fail "no provision/setup.json in $dir"
  lib_check
  "$PY" "$LIB_DIR/provision.py" --base "$BASE" --key "$KEY" --quiet "$definition"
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

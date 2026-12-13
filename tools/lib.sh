#!/usr/bin/env bash
# Shared helpers for an example's proteus scripts.
#
# Proteus creates and merges; it has no delete instruction. Removing an example is an API
# operation, and it is deliberately narrow: only the identities listed in the example's
# entities.txt are deleted, so an example can be reset inside a space that holds other things.
#
# Environment:
#   BASE  the server, e.g. http://127.0.0.1:5070   (default: http://127.0.0.1:5070)
#   KEY   the write credential                     (default: dev-key-123)
#   PROTEUS path to proteus.js                         (default: vendor/proteus/proteus.js)

BASE="${BASE:-http://127.0.0.1:5070}"
KEY="${KEY:-dev-key-123}"

# Proteus is installed with the server, not with the examples, not with the examples. Look for it in the obvious places before
# complaining, so that an example's own provision.sh works without exporting anything.
if [ -z "${PROTEUS:-}" ]; then
  for candidate in \
      "${QUICKSTART:-$HOME/quickstart}/vendor/proteus/proteus.js" \
      "$HOME/dev/quickstart/vendor/proteus/proteus.js" \
      ${ROOT:+"$ROOT/vendor/proteus/proteus.js"} \
      "$HOME/Library/CloudStorage/Dropbox/quickstart/vendor/proteus/proteus.js"; do
    [ -f "$candidate" ] && PROTEUS="$candidate" && break
  done
fi
PROTEUS="${PROTEUS:-vendor/proteus/proteus.js}"

lib_fail() { printf '\033[31m✗\033[0m %s\n' "$*" >&2; exit 1; }

lib_check() {
  command -v node >/dev/null || lib_fail "node is needed for Proteus"
  [ -f "$PROTEUS" ] || lib_fail "no proteus.js at $PROTEUS — set PROTEUS=/path/to/proteus.js"
  curl -sf "$BASE/health/ready" >/dev/null || lib_fail "no server at $BASE"
}

# --no-record: Proteus otherwise leaves a Deployment object in the space for every run, which fills
# the object browser with run records that nobody reads. Ownership is already recorded on each object
# in `_private.managedBy`, so the ledger is redundant here.
lib_provision() {   # lib_provision <example-dir>
  local dir="$1"
  local script="$dir/proteus/setup.proteus"
  lib_check
  # A script that reaches a URL on this space needs to know where the space is. __BASE__ is replaced
  # here rather than written into the .proteus file, so the package works on any port.
  if grep -q "__BASE__" "$script"; then
    local tmp
    tmp="$(mktemp -t setup).proteus"
    sed "s|__BASE__|$BASE|g" "$script" > "$tmp"
    node "$PROTEUS" "$tmp" "$BASE" --key="$KEY" --script=setup --no-record
    local status=$?
    rm -f "$tmp"
    return $status
  fi
  node "$PROTEUS" "$script" "$BASE" --key="$KEY" --no-record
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

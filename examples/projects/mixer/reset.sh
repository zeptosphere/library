#!/usr/bin/env bash
# Reset this example: delete the entities it declares, then provision it again.
# Only the identities in entities.txt are touched.
set -euo pipefail
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
ROOT="$(cd "$HERE/../.." && pwd)"
. "$ROOT/tools/lib.sh"
echo "Removing"
lib_remove "$HERE"
echo "Provisioning"
lib_provision "$HERE"
echo "Reset complete."

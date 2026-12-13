#!/usr/bin/env bash
# Create or update this example's entities. Idempotent: a second run writes nothing.
set -euo pipefail
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
ROOT="$(cd "$HERE/../.." && pwd)"
. "$ROOT/tools/lib.sh"
lib_provision "$HERE"

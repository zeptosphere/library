#!/usr/bin/env bash
# Remove this example's entities from the space. Everything else is left alone.
set -euo pipefail
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
ROOT="$(cd "$HERE/../.." && pwd)"
. "$ROOT/tools/lib.sh"
lib_remove "$HERE"

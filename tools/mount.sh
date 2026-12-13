#!/usr/bin/env bash
# Point a Quickstart's server at the Library's applications.
#
#   bash tools/mount.sh                 # patches ~/quickstart/config/config.json
#   bash tools/mount.sh /path/to/quickstart
#
# It adds (or updates) one `mounts` entry per application in this repository, and the fixture
# directory the news example reads. Nothing else in the config is touched. Restart the server
# afterwards: mounts are read at start.
set -euo pipefail

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
QS="${1:-$HOME/quickstart}"
CONFIG="$QS/config/config.json"

[ -d "$QS" ] || { echo "No Quickstart at $QS — pass its path: bash tools/mount.sh /path/to/quickstart" >&2; exit 1; }
[ -f "$CONFIG" ] || { echo "No $CONFIG — run the Quickstart's scripts/install first." >&2; exit 1; }

python3 - "$CONFIG" "$HERE" <<'PYEOF'
import json, os, sys

config_path, library = sys.argv[1], sys.argv[2]
cfg = json.load(open(config_path))
mounts = cfg.setdefault("mounts", {})

def add(name, path):
    if not os.path.isdir(path):
        return None
    before = mounts.get(name)
    mounts[name] = path
    return "added" if before is None else ("unchanged" if before == path else "updated")

want = [
    ("notes",            "examples/notes/app"),
    ("mindmap",          "examples/mind-map/app"),
    ("projects",         "examples/projects/app"),
    ("sensor-dashboard", "examples/sensor-monitor/app"),
    ("sensor-history",   "examples/sensor-monitor/app-history"),
    ("finder",           "examples/activity-finder/app"),
    ("research",         "examples/research-workspace/app"),
    ("chain",            "ecosystems/intelligent-environment/app"),
    ("news",             "examples/news-monitor/app"),
    ("portfolio",        "examples/portfolio-monitor/app"),
    ("board",            "ecosystems/monitoring-environment/app"),
    ("feed",             "examples/news-monitor/assets"),
]

changed = []
for name, rel in want:
    result = add(name, os.path.join(library, rel))
    if result:
        changed.append((name, result))

json.dump(cfg, open(config_path, "w"), indent=2)
open(config_path, "a").write("\n")

width = max(len(n) for n, _ in changed) if changed else 10
for name, result in changed:
    print(f"  {name:<{width}}  {result}")
print(f"\n{len(changed)} mount(s) in {config_path}")
PYEOF

cat <<EOF

Restart the server to pick them up:

  cd "$QS" && ./scripts/stop && ./scripts/start

Then provision the examples you want, and open their pages:

  cd "$HERE" && bash tools/provision.sh

  /notes/  /mindmap/?type=Topic  /projects/  /sensor-dashboard/  /sensor-history/
  /news/   /portfolio/           /board/
  /finder/  /research/  /chain/
EOF

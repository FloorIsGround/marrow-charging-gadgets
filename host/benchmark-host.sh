#!/usr/bin/env bash
# Optional protocol benchmark. Pass the parent directory of the two packages.
set -euo pipefail
cd "$(dirname "$0")/.."
packages="${1:?Expected parent folder of marrow_sim_host and marrow_sim_sched}"
sdk="${MARROW_SDK:-$(marrow sdk path)}"
tmp="$(mktemp -d)"
trap 'rm -rf -- "$tmp"' EXIT
cp -R "$sdk" "$tmp/ws"
for mod in marrow_sim_host marrow_sim_sched; do
    cp -R "$packages/$mod" "$tmp/ws/$mod"
done
mkdir "$tmp/ws/station"
cp station/*.blood bench/hosted/run.blood "$tmp/ws/station/"
sed '/^test /,$d' station/power_tests.blood > "$tmp/ws/station/reference.blood"
cd "$tmp/ws"
python3 - <<'PY'
from pathlib import Path
workspace = Path('workspace.blood')
paths = ['station', 'marrow_sim_sched', 'marrow_sim_host']
members = ''.join(f'"{mod}",' for mod in paths)
workspace.write_text(workspace.read_text().replace('members: [', 'members: [' + members, 1))
for mod in paths:
    pkg = Path(mod) / 'package.blood'
    src = pkg.read_text().replace('"marrow.blood"', f'"{mod}/marrow.blood"')
    if mod == 'station':
        src = src.replace('caps: []', 'caps: [.Stdio]', 1)
        src = src.replace('deps: [', 'deps: [Dep { name: "marrow_sim_host", caps: [] },', 1)
    pkg.write_text(src)
PY
blood --no-color --db "$tmp/db" run --release charginggadgets.main

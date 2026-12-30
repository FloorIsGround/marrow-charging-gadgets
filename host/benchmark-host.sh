#!/usr/bin/env bash
# Optional protocol benchmark. Accept a self-contained host or a package folder.
set -euo pipefail
cd "$(dirname "$0")/.."
packages="${1:?Expected provider source}"
sdk="${MARROW_SDK:-$(marrow sdk path)}"
tmp="$(mktemp -d)"
trap 'rm -rf -- "$tmp"' EXIT
cp -R "$sdk" "$tmp/ws"
provider=$packages
if [[ ! -f "$provider/marrow.blood" ]]; then provider="$packages/marrow_sim_host"; fi
cp -R "$provider" "$tmp/ws/marrow_sim_host"
if grep -q 'id: "marrow-sim-sched"' "$provider/marrow.blood"; then
    cp -R "$provider/../marrow_sim_sched" "$tmp/ws/marrow_sim_sched"
fi
mkdir "$tmp/ws/station"
cp station/*.blood bench/hosted/run.blood "$tmp/ws/station/"
sed '/^test /,$d' station/power_tests.blood > "$tmp/ws/station/reference.blood"
cd "$tmp/ws"
python3 - <<'PY'
from pathlib import Path
workspace = Path('workspace.blood')
clock = 'blood_marrow.sim_sched_host.v2' in Path('marrow_sim_host/marrow.blood').read_text()
Path('station/expected.blood').write_text(
    'namespace charginggadgets\n'
    f'pub const EXPECT_WORLD_CLOCK: bool = {str(clock).lower()}\n'
)
paths = ['station', 'marrow_sim_host']
if Path('marrow_sim_sched').is_dir():
    paths.append('marrow_sim_sched')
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

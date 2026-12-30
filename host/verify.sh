#!/usr/bin/env bash
# Use matching Marrow CLI, SDK and library versions with Blood 0.0.26.
set -euo pipefail
cd "$(dirname "$0")/.."
sdk="${MARROW_SDK:-$(marrow sdk path)}"
tmp="$(mktemp -d)"
trap 'rm -rf -- "$tmp"' EXIT
python3 host/check_sources.py
marrow check station --sandbox --strict-wiring --check-textures
# The compiler needs the SDK packages as workspace members. Keep the
# installed SDK untouched and resolve the manifest in this temporary copy.
cp -R "$sdk" "$tmp/ws"
mkdir -p "$tmp/ws/station"
cp station/*.blood "$tmp/ws/station/"
python3 - "$tmp/ws" <<'PY'
from pathlib import Path
import sys
ws = Path(sys.argv[1])
manifest = ws / 'workspace.blood'
pkg = ws / 'station/package.blood'
manifest.write_text(manifest.read_text().replace('members: [', 'members: ["station",', 1))
pkg.write_text(pkg.read_text().replace('"marrow.blood"', '"station/marrow.blood"'))
PY
(
    cd "$tmp/ws"
    for action in check lint test; do
        blood --no-color --db "$tmp/blood-db" "$action" charginggadgets
    done
    blood --no-color --db "$tmp/blood-db" test charginggadgets -k "randomized catch-up" --seeds 20261229:4096
)
marrow test station --sdk "$sdk" --db "$tmp/test-db"
marrow pack station --sdk "$sdk" --no-shrink --db "$tmp/pack-db" -o "$tmp/pack"
python3 host/check_sources.py "$tmp/pack" --unpack "$tmp/layers/station"
marrow fuse station --sdk "$sdk" --db "$tmp/fuse-db" --mc 26.4.1 --compile \
    --sandbox --check-sides --exclude-tests --release -o "$tmp/station.clot"

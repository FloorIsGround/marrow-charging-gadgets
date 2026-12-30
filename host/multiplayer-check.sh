#!/usr/bin/env bash
# Exercise a shared station on a disposable server with two GPU clients.
set -euo pipefail
if (( $# < 2 || $# > 4 )); then
    echo "Usage: $0 <fleet-host> <new-output-directory> [standalone-source-or-clot] [server-with-clock]" >&2
    exit 2
fi
root="$(cd "$(dirname "$0")/.." && pwd)"
tmp="$(mktemp -d)"
trap 'rm -rf -- "$tmp"' EXIT
out=$2
source="${3:-$root/station}"
if [[ -e "$out" ]]; then
    echo "Use a new output directory for each run." >&2
    exit 2
fi
# Some remote caches use the prebuilt file name as their cache key.
stage_build() {
    local src=$1 digest
    if [[ -f "$src" && $src == *.clot ]]; then
        digest="$(sha256sum "$src" | cut -c1-16)"
        cp "$src" "$tmp/station-$digest.clot"
        src="$tmp/station-$digest.clot"
    fi
    printf '%s\n' "$src"
}
source="$(stage_build "$source")"
python3 "$root/host/tests/multiplayer.py" "$tmp"
checks=(--server-forbid-log 'Charging Gadgets scheduler failover=' --server-forbid-log 'Charging Gadgets unloaded=paused')
if (( $# == 4 )); then
    checks+=(--client-mod "$source" --server-expect-log 'Charging Gadgets scheduler=marrow-sim-host'
        --server-expect-log 'Charging Gadgets unloaded=world-clock')
    source="$(stage_build "$4")"
else
    checks+=(--server-expect-log 'Charging Gadgets scheduler=standalone')
fi
for event in INITIAL STARTED DEBIT CREDIT NO_DUPE FINISHED; do
    checks+=(--server-expect-log "[Server] CG_$event")
done
marrow-fleet run --marrow-runtime "${MARROW_FLEET_RUNTIME:-0.3.25}" --hosts "$1" --kind multiplayer --mod "$source" \
    --client "StationA=$tmp/StationA.json" --client "StationB=$tmp/StationB.json" \
    --mp-width 1280 --mp-height 720 --render gpu --timeout 360 --out-dir "$out" \
    --forbid-log 'HOOK_REENTRY_SKIPPED' --forbid-log 'Charging Station save unreadable' \
    --forbid-log 'CMD_EXEC_FAIL' "${checks[@]}"

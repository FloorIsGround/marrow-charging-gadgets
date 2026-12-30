#!/usr/bin/env bash
# Run one GPU client scenario with strict game, screenshot and log checks.
# For integrations pass a staged mods directory or an equivalent .clot.
set -euo pipefail
if (( $# < 3 || $# > 4 )); then
    echo "Usage: $0 <fleet-host> <new-output-directory> <scenario> [mod-source]" >&2
    exit 2
fi
root="$(cd "$(dirname "$0")/.." && pwd)"
host=$1
out=$2
test_name=$3
source="${4:-$root/station}"
if [[ -e "$out" ]]; then
    echo "Use a new output directory for each run." >&2
    exit 2
fi
tmp="$(mktemp -d)"
trap 'rm -rf -- "$tmp"' EXIT
# Some remote caches use the prebuilt file name as their cache key.
if [[ -f "$source" && $source == *.clot ]]; then
    digest="$(sha256sum "$source" | cut -c1-16)"
    cp "$source" "$tmp/station-$digest.clot"
    source="$tmp/station-$digest.clot"
fi
gen=$test_name
params=()
checks=(--expect-log 'Charging Gadgets 0.2.1 initialized')
expect=standalone
wake=0
fail=0
case "$test_name" in
    standalone|hosted|refusal)
        gen=deadlines
        shots=(deadline)
        if [[ $test_name != standalone ]]; then
            expect=marrow-sim-host
            if [[ $test_name == hosted ]]; then
                wake=1
            else
                fail=1
                checks+=(--expect-log 'Test host accepted wake' --expect-log 'Test host refused drain')
            fi
        fi ;;
    ports)
        expect=marrow-sim-host
        wake=1
        shots=(one_fe after_port)
        checks+=(--expect-log 'Station port fixture passed' --forbid-log 'Station port fixture failed') ;;
    unload|unload-v2)
        gen=unload
        shots=(before_release away after_reload)
        mode=resident
        if [[ $test_name == unload-v2 ]]; then
            expect=marrow-sim-host
            mode=progress
            checks+=(--expect-log 'Charging Gadgets unloaded=world-clock' --expect-log 'Charging Gadgets settled first unloaded interval')
        fi
        checks+=(--expect-log CG_LOADED_INITIAL --expect-log CG_UNLOADED --expect-log "CG_RELOADED exact=120 mode=$mode " --forbid-log CG_WRONG) ;;
    installed)
        expect=marrow-sim-host
        wake=1
        shots=(installed_1 installed_2 installed_3 occupied_1 occupied_2 occupied_3 charged_1 charged_2 charged_3)
        checks+=(--expect-log CG_CELLS_INSTALLED --expect-log CG_CELLS_VERIFIED --forbid-log CG_CELL_REJECT)
        for cap in 2000000 5000000 10000000; do
            checks+=(--expect-log "CG_CELL_CHARGED fe=$cap remainder=33")
        done ;;
    screen2|screen3)
        gen=screen
        params=("${test_name#screen}")
        shots=(furnace empty charge_hover fuel_hover item carried over_slot frozen step half flame_tooltip tooltip full right_drop left_drop) ;;
    survival) shots=(north east south west recipe active remainder) ;;
    gestures) shots=(split drag hotbar) ;;
    mining) shots=(mininggadget mininggadget_simple mininggadget_fancy) ;;
    interop) shots=(gadget jetpack charged_buffer gadget_returned jetpack_returned) ;;
    upgrade) shots=(table installed upgrade_begin upgrade_full) ;;
    reload|reload-v2)
        gen=reload
        shots=(presave restored reopened)
        if [[ $test_name == reload-v2 ]]; then
            expect=marrow-sim-host
            wake=1
            checks+=(--expect-log 'Charging Gadgets unloaded=world-clock')
        fi ;;
    *) echo "Unknown station client scenario $test_name" >&2; exit 2 ;;
esac
checks+=(--expect-log "Charging Gadgets scheduler=$expect" --forbid-log 'Charging Gadgets unloaded=paused' --forbid-log 'Charging Gadgets ignored unmatched')
if (( wake )); then
    checks+=(--expect-log 'Charging Gadgets received first hosted wake')
else
    checks+=(--forbid-log 'Charging Gadgets received first hosted wake')
fi
if (( fail )); then
    checks+=(--expect-log 'Charging Gadgets scheduler failover=standalone')
else
    checks+=(--forbid-log 'Charging Gadgets scheduler failover=')
fi
for shot in "${shots[@]}"; do checks+=(--expect-shot "$shot.png"); done
python3 "$root/host/tests/$gen.py" "${params[@]}" "$tmp/$test_name.json"
marrow-fleet run --marrow-runtime "${MARROW_FLEET_RUNTIME:-0.3.25}" --hosts "$host" --kind client --render gpu \
    --scenario "$tmp/$test_name.json" --timeout 360 --out-dir "$out" --mod "$source" "${checks[@]}" \
    --forbid-log 're:(?i)(quarantined mod|HOOK_REENTRY_SKIPPED|sandbox violation|charging station save (failed|unreadable)|failed to parse(?! into SignedJWT: 0)|error loading|unhandled exception)'
# Require exactly one selection per process. For a relaunch the fleet
# collects each session separately, with the latest session also aliased.
if [[ $gen != reload ]]; then
    python3 - "$out" "$expect" "$wake" "$fail" <<'PY'
from pathlib import Path
import sys
folder, name, wake, fail = sys.argv[1:]
(path,) = Path(folder).rglob('latest.log')
text = path.read_text(errors='replace')
expected = {
    'Charging Gadgets scheduler=': 1,
    'Charging Gadgets scheduler=' + name: 1,
    'Charging Gadgets received first hosted wake': int(wake),
    'Charging Gadgets scheduler failover=standalone': int(fail),
}
for marker, count in expected.items():
    if text.count(marker) != count:
        raise SystemExit(f'{marker} expected {count}, saw {text.count(marker)}')
PY
fi

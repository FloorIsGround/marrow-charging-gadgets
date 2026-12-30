#!/usr/bin/env bash
# Remove the station's only ticket and verify 120 steps without the column.
set -euo pipefail
if (( $# < 2 || $# > 3 )); then
    echo "Usage: $0 <fleet-host> <output-directory> [optional-packages-directory]" >&2
    exit 2
fi
root="$(cd "$(dirname "$0")/.." && pwd)"
tmp="$(mktemp -d)"
trap 'rm -rf -- "$tmp"' EXIT
args=()
mode=standalone
if (( $# == 3 )); then
    args+=(--with-host "$3")
    mode=marrow-sim-host
fi
python3 "$root/host/tests/stage.py" "$tmp/mods" --fixture unload "${args[@]}"
marrow check "$tmp/mods" --strict-wiring --check-textures
marrow-fleet run --marrow-runtime 0.3.25 --hosts "$1" --kind server --mod "$tmp/mods" --level-type default --level-seed 1494613 --out-dir "$2" --timeout 240 --cmd-delay 2.6 --post-cmd-wait 3.0 \
    --server-cmd 'forceload add 0 0' --server-cmd 'forceload add 1027 -1021' \
    --server-cmd 'setblock 1027 200 -1021 charginggadgets:charging_station[facing=north,active=false]' \
    --server-cmd 'setblock 1027 201 -1021 minecraft:hopper[facing=down]{Items:[{Slot:0b,id:"minecraft:coal_block",count:5}]}' \
    --server-cmd 'tick freeze' --server-cmd 'setblock 0 204 2 minecraft:gold_block' \
    --server-cmd 'forceload remove 1027 -1021' --server-cmd 'tick rate 100' \
    --server-cmd 'tick step 400t' --server-cmd 'forceload query 0 0' --server-cmd 'save-all flush' \
    --server-cmd 'setblock 0 204 2 minecraft:lapis_block' --server-cmd 'tick step 120t' \
    --server-cmd 'forceload add 1027 -1021' --server-cmd 'setblock 0 204 2 minecraft:diamond_block' \
    --server-cmd 'tick rate 20' --server-cmd 'tick unfreeze' \
    --expect-log "Charging Gadgets scheduler=$mode" --expect-log CG_LOADED_INITIAL --expect-log CG_UNLOADED \
    --expect-log 'CG_RELOADED exact=120' --forbid-log CG_WRONG --forbid-log 'Charging Gadgets scheduler failover=' \
    --forbid-log 're:(?i)(quarantined mod|HOOK_REENTRY_SKIPPED|sandbox violation|charging station save (failed|unreadable)|failed to parse|error loading|unhandled exception|/ERROR\])'

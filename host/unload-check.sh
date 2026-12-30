#!/usr/bin/env bash
# Remove the station's only ticket and count both FULL and non-resident steps.
set -euo pipefail
if (( $# < 2 || $# > 4 )); then
    echo "Usage: $0 <fleet-host> <output-directory> [optional-host] [resident|progress|disabled]" >&2
    exit 2
fi
root="$(cd "$(dirname "$0")/.." && pwd)"
tmp="$(mktemp -d)"
trap 'rm -rf -- "$tmp"' EXIT
args=()
mode=standalone
if (( $# >= 3 )); then
    args+=(--with-host "$3")
    mode=marrow-sim-host
fi
expected=resident
checks=(--forbid-log 'Charging Gadgets unloaded=paused' --forbid-log 'Charging Gadgets ignored unmatched')
case ${4:-resident} in
    resident) checks+=(--forbid-log 'Charging Gadgets unloaded=world-clock') ;;
    progress)
        expected=progress
        checks+=(--expect-log 'Charging Gadgets unloaded=world-clock' --expect-log 'Charging Gadgets settled first unloaded interval')
        ;;
    disabled)
        echo 'unloaded_progress = "false"' > "$tmp/no-progress.bcfg"
        checks+=(--mod-config "$tmp/no-progress.bcfg=charginggadgets.bcfg" --expect-log 'Charging Gadgets unloaded=disabled') ;;
    *) exit 2 ;;
esac
if [[ "$expected" = resident ]]; then checks+=(--forbid-log 'Charging Gadgets settled first unloaded interval'); fi
python3 "$root/host/tests/stage.py" "$tmp/mods" --fixture unload "${args[@]}"
marrow check "$tmp/mods" --strict-wiring --check-textures
marrow-fleet run --marrow-runtime "${MARROW_FLEET_RUNTIME:-0.3.25}" --hosts "$1" --kind server --mod "$tmp/mods" --level-type default --level-seed 1494613 --out-dir "$2" --timeout 240 --cmd-delay 2.6 --post-cmd-wait 3.0 \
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
    --expect-log "CG_RELOADED exact=120 mode=$expected " "${checks[@]}" --forbid-log CG_WRONG --forbid-log 'Charging Gadgets scheduler failover=' \
    --forbid-log 're:(?i)(quarantined mod|HOOK_REENTRY_SKIPPED|sandbox violation|charging station save (failed|unreadable)|failed to parse|error loading|unhandled exception|/ERROR\])'

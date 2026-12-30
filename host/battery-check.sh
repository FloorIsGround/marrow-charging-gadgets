#!/usr/bin/env bash
# Requires a separate checkout of the Mining Gadgets Marrow mod.
set -euo pipefail
if (( $# < 3 || $# > 4 )); then
    echo "Usage: $0 <fleet-host> <output-directory> <mining-gadgets-package> [optional-packages-directory]" >&2
    exit 2
fi
root="$(cd "$(dirname "$0")/.." && pwd)"
tmp="$(mktemp -d)"
trap 'rm -rf -- "$tmp"' EXIT
src="$tmp/mods"
args=()
mode=standalone
if (( $# == 4 )); then
    args+=(--with-host "$4")
    mode=marrow-sim-host
fi
python3 "$root/host/tests/stage.py" "$src" --fixture batteries "${args[@]}"
cp -R "$3" "$src/mininggadgets"
marrow check "$src" --strict-wiring --check-textures
tools=(mininggadget mininggadget_simple mininggadget_fancy mininggadget)
cmd=()
for i in 0 1 2 3; do
    cmd+=(--server-cmd "setblock $i 200 2 charginggadgets:charging_station[facing=north,active=false]")
    cmd+=(--server-cmd "setblock $i 201 2 minecraft:hopper[facing=down]{Items:[{Slot:0b,id:\"mininggadgets:${tools[$i]}\",count:1}]}")
done
marrow-fleet run --marrow-runtime "${MARROW_FLEET_RUNTIME:-0.3.25}" --hosts "$1" --kind server --mod "$src" --level-type default --level-seed 1494613 --out-dir "$2" --timeout 240 --cmd-delay 1.6 --post-cmd-wait 3.0 \
    --server-cmd 'forceload add 0 0' "${cmd[@]}" \
    --server-cmd 'tick sprint 100t' --server-cmd 'tick freeze' \
    --server-cmd 'setblock 0 204 2 minecraft:gold_block' \
    --server-cmd 'tick step 1t' --server-cmd 'setblock 0 204 2 minecraft:diamond_block' \
    --server-cmd 'tick unfreeze' \
    --expect-log "Charging Gadgets scheduler=$mode" --expect-log CG_BATTERIES_ARMED --expect-log CG_BATTERIES_VERIFIED \
    --expect-log 'CG_BATTERY_FE=1000000 remainder=2467' --expect-log 'CG_BATTERY_FE=2000000 remainder=2467' \
    --expect-log 'CG_BATTERY_FE=5000000 remainder=2467' --expect-log 'CG_BATTERY_FE=10000000 remainder=2467' \
    --forbid-log 'Charging Gadgets scheduler failover=' --forbid-log 'Battery probe rejected' \
    --forbid-log 're:(?i)(quarantined mod|HOOK_REENTRY_SKIPPED|sandbox violation|charging station save (failed|unreadable)|failed to parse|error loading|unhandled exception|/ERROR\])'

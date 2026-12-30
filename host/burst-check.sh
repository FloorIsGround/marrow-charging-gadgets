#!/usr/bin/env bash
# Check 130 simultaneous alarms against the local queue or actual service.
set -euo pipefail
if (( $# < 2 || $# > 3 )); then
    echo "Usage: $0 <fleet-host> <output-directory> [optional-packages-directory]" >&2
    exit 2
fi
root="$(cd "$(dirname "$0")/.." && pwd)"
tmp="$(mktemp -d)"
trap 'rm -rf -- "$tmp"' EXIT
args=()
checks=()
mode=standalone
if (( $# == 3 )); then
    args+=(--with-host "$3")
    mode=marrow-sim-host
    checks+=(--expect-log 'Charging Gadgets received first hosted wake')
fi
python3 "$root/host/tests/stage.py" "$tmp/mods" --fixture burst "${args[@]}"
marrow check "$tmp/mods" --strict-wiring --check-textures
marrow-fleet run --marrow-runtime "${MARROW_FLEET_RUNTIME:-0.3.25}" --hosts "$1" --kind server --mod "$tmp/mods" --level-type default --level-seed 1494613 --out-dir "$2" --timeout 240 --cmd-delay 2.2 --post-cmd-wait 3.0 \
    --server-cmd 'forceload add 0 0' --server-cmd 'tick freeze' \
    --server-cmd 'fill 0 200 0 12 200 9 charginggadgets:charging_station[facing=north,active=false]' \
    --server-cmd 'setblock 0 204 2 minecraft:gold_block' --server-cmd 'tick rate 100' \
    --server-cmd 'tick step 63t' --server-cmd 'setblock 0 204 2 minecraft:lapis_block' \
    --server-cmd 'tick step 1t' --server-cmd 'setblock 0 204 2 minecraft:diamond_block' \
    --server-cmd 'tick rate 20' --server-cmd 'tick unfreeze' \
    --expect-log "Charging Gadgets scheduler=$mode" "${checks[@]}" --forbid-log 'Charging Gadgets scheduler failover=' \
    --expect-log 'CG_BURST machines=130 tick=0.' --expect-log 'CG_BURST machines=130 tick=63.' \
    --expect-log 'CG_BURST machines=130 tick=64.' --forbid-log CG_BURST_ERROR \
    --forbid-log 're:(?i)(quarantined mod|HOOK_REENTRY_SKIPPED|sandbox violation|charging station save (failed|unreadable)|failed to parse|error loading|unhandled exception|/ERROR\])'

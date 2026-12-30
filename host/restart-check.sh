#!/usr/bin/env bash
# A separate meter reads the same station before and after a clean JVM restart.
# Stage two runs only read-only /execute checks, without interacting with
# the block, changing tickets, stepping time or placing the marker again.
set -euo pipefail
if (( $# < 2 || $# > 3 )); then
    echo "Usage: $0 <fleet-host> <output-directory> [optional-packages-directory]" >&2
    exit 2
fi
root="$(cd "$(dirname "$0")/.." && pwd)"
host=$1
out=$2
tmp="$(mktemp -d)"
trap 'rm -rf -- "$tmp"' EXIT
src="$tmp/mods"
args=()
checks=(--forbid-log 'Charging Gadgets scheduler failover=' --forbid-log 'Charging Gadgets unloaded=paused' --forbid-log 'Charging Gadgets ignored unmatched')
mode=standalone
if (( $# == 3 )); then
    args+=(--with-host "$3")
    mode=marrow-sim-host
    checks+=(--expect-log 'Charging Gadgets received first hosted wake')
fi
checks+=(--expect-log "Charging Gadgets scheduler=$mode" --restart-expect-log "Charging Gadgets scheduler=$mode")
python3 "$root/host/tests/stage.py" "$src" --fixture meter "${args[@]}"
marrow check "$src" --strict-wiring --check-textures
marrow-fleet run --marrow-runtime "${MARROW_FLEET_RUNTIME:-0.3.25}" --hosts "$host" --kind server --mod "$src" --level-type default --level-seed 1494613 --out-dir "$out" --timeout 240 --cmd-delay 2.5 --post-cmd-wait 4.0 \
 --server-cmd 'forceload add 0 0' \
 --server-cmd 'setblock 4 200 2 charginggadgets:charging_station[facing=north,active=false]' \
 --server-cmd 'setblock 4 201 2 minecraft:hopper[facing=down]{Items:[{Slot:0b,id:"minecraft:coal",count:1}]}' \
 --server-cmd 'tick sprint 100t' \
 --server-cmd 'tick sprint 100t' \
 --server-cmd 'execute unless data block 4 201 2 Items[0] run say CG_INPUT_DEBIT' \
 --server-cmd 'setblock 4 203 2 minecraft:gold_block' \
 --server-cmd 'execute if block 4 200 2 charginggadgets:charging_station[active=false] run say CG_COMPLETE' \
 --server-cmd 'save-all flush' --restart \
 --restart-cmd 'execute if block 4 200 2 charginggadgets:charging_station[facing=north,active=false] run say CG_BLOCK_RESTORED' \
 --restart-cmd 'execute if block 4 203 2 minecraft:gold_block run say CG_MARKER_RESTORED' \
 --restart-cmd 'execute unless data block 4 201 2 Items[0] run say CG_INPUT_EMPTY' \
 --expect-log 'Charging Gadgets 0.2.1 initialized' --expect-log '[Server] CG_INPUT_DEBIT' --expect-log '[Server] CG_COMPLETE' --expect-log 'CG_METER_STORED_20000' \
 --restart-expect-log '[Server] CG_BLOCK_RESTORED' --restart-expect-log '[Server] CG_MARKER_RESTORED' --restart-expect-log '[Server] CG_INPUT_EMPTY' --restart-expect-log 'CG_METER_STORED_20000 tick=1.' --restart-forbid-log 'CG_METER read' \
 --forbid-log 'CG_METER read' --forbid-log 're:(?i)(quarantined mod|HOOK_REENTRY_SKIPPED|sandbox violation|charging station save (failed|unreadable)|failed to parse|error loading|unhandled exception|/ERROR\])' "${checks[@]}"

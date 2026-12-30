#!/usr/bin/env bash
# Exercise the actual code and data archives, including generated content.mcnt.
set -euo pipefail
if (( $# < 2 || $# > 3 )); then
    echo "Usage: $0 <fleet-host> <new-output-directory> [pack-directory]" >&2
    exit 2
fi
root="$(cd "$(dirname "$0")/.." && pwd)"
tmp="$(mktemp -d)"
trap 'rm -rf -- "$tmp"' EXIT
pack=${3:-$tmp/pack}
if (( $# == 2 )); then
    marrow pack "$root/station" --no-shrink --db "$tmp/db" -o "$pack"
fi
python3 "$root/host/check_sources.py" "$pack" --unpack "$tmp/layers/station"
cmd=()
expect=()
command_line() { cmd+=(--server-cmd "$1"); }
probe() {
    local layer label
    for layer in world_surface motion_blocking ocean_floor motion_blocking_no_leaves; do
        label="CG_HEIGHT_${1}_${layer}_OK"
        command_line "execute positioned 4 265 2 positioned over $layer if block ~ ~-1 ~ $2 run say $label"
        expect+=(--expect-log "[Server] $label")
    done
}
station=charginggadgets:charging_station
command_line 'forceload add 0 0'
command_line 'tick freeze'
command_line 'fill 3 264 1 5 264 3 minecraft:stone'
command_line 'fill 4 265 2 4 319 2 minecraft:air'
probe base minecraft:stone
command_line "setblock 4 265 2 ${station}[facing=east,active=false]"
command_line 'tick step 4t'
probe idle "${station}[facing=east,active=false]"
# Supply fuel from the side, keeping the measured column unobstructed.
command_line 'setblock 5 265 2 minecraft:hopper[facing=west]{Items:[{Slot:0b,id:"minecraft:coal",count:1}]}'
command_line 'tick step 12t'
probe active "${station}[facing=east,active=true]"
command_line 'setblock 4 265 2 minecraft:air'
command_line 'tick step 2t'
probe removed minecraft:stone
marrow-fleet run --marrow-runtime "${MARROW_FLEET_RUNTIME:-0.3.25}" --hosts "$1" --kind server \
    --mod "$tmp/layers" --level-type default --level-seed 1494613 --out-dir "$2" \
    --timeout 300 --cmd-delay 1.2 --post-cmd-wait 2 "${cmd[@]}" "${expect[@]}" \
    --expect-log 'Charging Gadgets 0.2.0 initialized' --expect-log 'Charging Gadgets scheduler=standalone' \
    --forbid-log 're:(?i)(quarantined mod|HOOK_REENTRY_SKIPPED|sandbox violation|charging station save (failed|unreadable)|failed to parse|error loading|unhandled exception|/ERROR\])'

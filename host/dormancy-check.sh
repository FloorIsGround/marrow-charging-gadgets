#!/usr/bin/env bash
# Two fresh server processes share one disposable world. An independent
# observer checks the same four machines across the restart or upgrade.
set -euo pipefail
if (( $# < 4 || $# > 6 )); then
    echo "Usage: $0 <fleet-host> <output-directory> <mining-gadgets-package> <v2-host> [keep|running|add|remove|disabled|upgrade] [0.1.0-station]" >&2
    exit 2
fi
root="$(cd "$(dirname "$0")/.." && pwd)"
tmp="$(mktemp -d)"
trap 'rm -rf -- "$tmp"' EXIT
mode=${5:-keep}
baseline=${6:-}
if [[ $mode == upgrade && ! -f "$baseline/marrow.blood" ]] || [[ $mode != upgrade && $# == 6 ]]; then
    echo "Supply the previous station package only for the upgrade check." >&2
    exit 2
fi
checks=(--restart-expect-log 'Charging Gadgets 0.2.1 initialized')
finish=()
before=(--with-host "$4")
after=(--with-host "$4")
across=resident
repeat=resident
case "$mode" in
    keep) across=progress; repeat=progress ;;
    running)
        across=progress
        repeat=progress
        finish=(--server-cmd 'tick rate 20' --server-cmd 'tick unfreeze')
        checks+=(--stage1-expect-log CG_DORMANT_UNFROZEN --restart-forbid-log 'CG_DORMANT_BOOT2 total=531 ')
        ;;
    add|upgrade) before=(); repeat=progress ;;
    remove) after=() ;;
    disabled)
        echo 'unloaded_progress = "false"' > "$tmp/disabled.bcfg"
        checks+=(--mod-config "$tmp/disabled.bcfg=charginggadgets.bcfg")
        ;;
    *) exit 2 ;;
esac

if [[ $mode != running ]]; then checks+=(--restart-expect-log 'CG_DORMANT_BOOT2 total=531 '); fi

stage() {
    local dir="$tmp/$1" phase=$2 station="$root/station"
    if [[ $phase == stage1 && $mode == upgrade ]]; then
        station=$baseline
        checks+=(--stage1-expect-log 'Charging Gadgets 0.1.0 initialized')
    fi
    shift 2
    python3 "$root/host/tests/stage.py" "$dir" --fixture dormancy --station-source "$station" "$@"
    cp -R "$mining" "$dir/mininggadgets"
    marrow check "$dir" --strict-wiring --check-textures
    if (( $# == 0 )); then
        checks+=("--$phase-expect-log" 'Charging Gadgets scheduler=standalone' "--$phase-forbid-log" 'Charging Gadgets unloaded=world-clock')
    else
        checks+=("--$phase-expect-log" 'Charging Gadgets scheduler=marrow-sim-host')
        if [[ "$mode" == disabled ]]; then
            checks+=("--$phase-expect-log" 'Charging Gadgets unloaded=disabled')
        else
            checks+=("--$phase-expect-log" 'Charging Gadgets unloaded=world-clock')
        fi
    fi
}
mining=$3
stage first stage1 "${before[@]}"
second=()
if [[ $mode == add || $mode == remove || $mode == upgrade ]]; then
    stage second restart "${after[@]}"
    second=(--restart-mod "$tmp/second")
else
    checks+=(--restart-expect-log 'Charging Gadgets scheduler=marrow-sim-host')
    if [[ "$mode" == disabled ]]; then
        checks+=(--restart-expect-log 'Charging Gadgets unloaded=disabled')
    else
        checks+=(--restart-expect-log 'Charging Gadgets unloaded=world-clock')
    fi
fi
if [[ "$repeat" == progress ]]; then
    checks+=(--restart-expect-log 'Charging Gadgets settled first unloaded interval')
else
    checks+=(--restart-forbid-log 'Charging Gadgets settled first unloaded interval')
fi
blocks=()
for x in 1027 1028 1029 1030; do
    blocks+=(--server-cmd "setblock $x 200 -1021 charginggadgets:charging_station[facing=north,active=false]")
done
marrow-fleet run --marrow-runtime "${MARROW_FLEET_RUNTIME:-0.3.25}" --hosts "$1" --kind server --mod "$tmp/first" --restart "${second[@]}" \
    --level-type default --level-seed 1494613 --out-dir "$2" --timeout 420 --cmd-delay 2.5 --post-cmd-wait 3 \
    --server-cmd 'forceload add 0 0' --server-cmd 'forceload add 1027 -1021' "${blocks[@]}" \
    --server-cmd 'tick freeze' --server-cmd 'tick rate 100' --server-cmd 'setblock 0 204 2 minecraft:gold_block' \
    --server-cmd 'tick step 11t' --server-cmd 'setblock 0 204 2 minecraft:copper_block' \
    --server-cmd 'forceload remove 1027 -1021' --server-cmd 'tick step 400t' --server-cmd 'forceload query 0 0' \
    --server-cmd 'forceload query 0 0' --server-cmd 'tick step 120t' --server-cmd 'forceload query 0 0' --server-cmd 'setblock 0 204 2 minecraft:lapis_block' \
    --server-cmd 'save-all flush' "${finish[@]}" \
    --restart-cmd 'tick freeze' --restart-cmd 'tick rate 100' --restart-cmd 'forceload add 1027 -1021' \
    --restart-cmd 'tick step 1t' --restart-cmd 'setblock 0 204 2 minecraft:iron_block' \
    --restart-cmd 'forceload remove 1027 -1021' --restart-cmd 'tick step 450t' --restart-cmd 'forceload query 0 0' \
    --restart-cmd 'forceload query 0 0' --restart-cmd 'setblock 0 204 2 minecraft:emerald_block' \
    --restart-cmd 'forceload add 1027 -1021' --restart-cmd 'tick step 410t' --restart-cmd 'forceload query 0 0' \
    --restart-cmd 'forceload query 0 0' --restart-cmd 'setblock 0 204 2 minecraft:diamond_block' \
    --stage1-expect-log 'CG_DORMANT_INPUT four stations' --stage1-expect-log 'CG_DORMANT_PARTIAL 11 steps' \
    --stage1-expect-log 'CG_DORMANT_SAVED total=531' --stage1-forbid-log 'Charging Gadgets settled first unloaded interval' \
    --restart-expect-log 'CG_DORMANT_BOOT2 total=' --restart-expect-log "CG_ACROSS mode=$across " \
    --restart-expect-log 'CG_DORMANT_SINGLE exactly one step' --restart-expect-log 'CG_DORMANT_AWAY total=450' \
    --restart-expect-log "CG_REPEAT mode=$repeat " --restart-expect-log 'CG_DORMANT_DRAIN item=1019967 buffer=0 spare=16' \
    --forbid-log 'CG_DORMANT_ERROR' --forbid-log 'Charging Gadgets scheduler failover=' --forbid-log 'Charging Gadgets unloaded=paused' \
    --forbid-log 'Charging Gadgets ignored unmatched' --forbid-log 're:(?i)(quarantined mod|HOOK_REENTRY_SKIPPED|sandbox violation|charging station save (failed|unreadable)|failed to parse|error loading|unhandled exception|/ERROR\])' "${checks[@]}"

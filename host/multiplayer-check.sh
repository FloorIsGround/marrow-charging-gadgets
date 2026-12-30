#!/usr/bin/env bash
# Exercise a shared station on a disposable server with two GPU clients.
set -euo pipefail
if (( $# < 2 || $# > 3 )); then
    echo "Usage: $0 <fleet-host> <new-output-directory> [standalone-source-or-clot]" >&2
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
if [[ -f "$source" && $source == *.clot ]]; then
    digest="$(sha256sum "$source" | cut -c1-16)"
    cp "$source" "$tmp/station-$digest.clot"
    source="$tmp/station-$digest.clot"
fi
python3 "$root/host/tests/multiplayer.py" "$tmp"
checks=(--server-expect-log 'Charging Gadgets scheduler=standalone' --server-forbid-log 'Charging Gadgets scheduler failover=')
for event in INITIAL STARTED DEBIT CREDIT NO_DUPE FINISHED; do
    checks+=(--server-expect-log "[Server] CG_$event")
done
marrow-fleet run --marrow-runtime 0.3.25 --hosts "$1" --kind multiplayer --mod "$source" \
    --client "StationA=$tmp/StationA.json" --client "StationB=$tmp/StationB.json" \
    --mp-width 1280 --mp-height 720 --render gpu --timeout 360 --out-dir "$out" \
    --forbid-log 'HOOK_REENTRY_SKIPPED' --forbid-log 'Charging Station save unreadable' \
    --forbid-log 'CMD_EXEC_FAIL' "${checks[@]}"

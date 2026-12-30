#!/usr/bin/env bash
set -euo pipefail
root="$(cd "$(dirname "$0")/.." && pwd)"
tmp="$(mktemp -d)"
trap 'rm -rf -- "$tmp"' EXIT
cd "$tmp"
printf '%s\n' 'Package { name: "charginggadgets", caps: [.Stdio] }' > package.blood
cp "$root"/station/{power,schedule}.blood "$root"/bench/*.blood .
sed '/^test /,$d' "$root/station/power_tests.blood" > reference.blood
blood --no-color --db "$tmp/db" run --release charginggadgets.main

"""Prepare an isolated mod folder for the integration scenarios.

The file templates have no mod manifests. They can only be loaded when
explicitly materialized in an empty scratch directory using this script.
"""

import argparse
import shutil
from pathlib import Path

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[1]

FIXTURES = {
    "burst": (
        "station_burst",
        "Charging Station shared deadline probe",
        ".WorldRead, .WorldWrite, .Machine",
        ".ServerTick, .Shutdown",
    ),
    "batteries": (
        "battery_probe",
        "Charging Station battery test",
        ".WorldRead, .WorldWrite, .Machine",
        ".ServerTick",
    ),
    "installed": (
        "installed_meter",
        "Charging Station cell meter",
        ".WorldRead, .WorldWrite, .Machine",
        ".ServerTick, .Shutdown",
    ),
    "unload": (
        "station_unload",
        "Charging Station column observer",
        ".WorldRead, .Machine",
        ".ServerTick, .Shutdown",
    ),
    "meter": (
        "station_meter",
        "Station test meter",
        ".WorldRead, .Machine",
        ".ServerTick, .Shutdown",
    ),
    "port-probe": (
        "chargingprobe",
        "Station port probe",
        ".WorldRead, .WorldWrite, .Machine",
        ".ServerTick",
    ),
    "refuse-drain": (
        "chargingfault",
        "Test-only unavailable wake service",
        "",
        ".Init",
    ),
}


def fixture(root, key):
    name, label, caps, hooks = FIXTURES[key]
    target = root / name
    target.mkdir()
    service = ""
    if key == "refuse-drain":
        service = (
            '    has_services: true, provides: ["blood_marrow.sim_sched_host.v1"]\n'
        )
    (target / "marrow.blood").write_text(f'''Mod {{
    id: "{name.replace("_", "-")}", name: "{label}", version: "0.1.0"
    side: .Server, sdk: "^0.3.25", mc: ["26.4.1"], license: "MIT"
    namespaces: ["{name}"]
{service}    caps: [{caps}], hooks: [{hooks}], deps: []
}}
''')
    second = "wire" if key == "refuse-drain" else "prim"
    extra = (
        ', Dep { name: "component", caps: [] }'
        if key in ("batteries", "installed")
        else ""
    )
    (target / "package.blood").write_text(f'''Package {{
    name: "{name}", caps: [], unloaded: ["marrow.blood"]
    deps: [Dep {{ name: "marrow", caps: [] }}, Dep {{ name: "{second}", caps: [] }}{extra}]
}}
''')
    shutil.copyfile(HERE / (key + ".blood.in"), target / "lib.blood")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("output", type=Path, help="new scratch directory")
    parser.add_argument("--fixture", choices=FIXTURES)
    parser.add_argument(
        "--with-host", type=Path, help="parent of marrow_sim_sched and marrow_sim_host"
    )
    args = parser.parse_args()
    if args.with_host and args.fixture == "refuse-drain":
        parser.error("Use exactly one provider for the wake service.")
    out = args.output
    out.mkdir(parents=True, exist_ok=False)
    shutil.copytree(ROOT / "station", out / "station")
    if args.with_host:
        for package in ("marrow_sim_host", "marrow_sim_sched"):
            shutil.copytree(args.with_host / package, out / package)
    if args.fixture:
        fixture(out, args.fixture)


if __name__ == "__main__":
    main()

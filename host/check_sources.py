"""Check cleared textures, legal notices and the optional service adapter."""

import hashlib
import sys
import zipfile
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
MOD = ROOT / "station"
TEXTURES = MOD / "assets/charginggadgets/textures/block"
HASHES = {
    "bottom": "889e9ba5ee8de478db82d48baca5642038f59a59e623aafdd80c989f3994d4de",
    "frontoff": "04894a20dabb1b93e14083ee66be05374ca1eb6f13a35c628cb98bb581895ddc",
    "fronton": "a3c9d8f5e8e87b3696b7fd20ee14b978463a3616b28607d664c8dce96e7bf578",
    "side": "65cb32c749a706e954867450b7c2d1a8bf0f5253072d953d1c86a9080aa6794c",
    "top": "e05c2fa8398c75691457a1fb9c1ac0785ec426771b34522f9692bac50dbc019c",
}
ADAPTER = {
    "wake_client.blood": "cbf8368ef7cabf890358bf124c755884773dc0c24b0063c9168896aa4d106018",
    "wake_client_tests.blood": "79fd0e778e81321b41648cc6f28a59f4a4af75ca6dbd45d6e641b4077302df6a",
}
LICENSES = {
    "LICENSE-UPSTREAM": "950d1ff370fd55e2dde8de824c0e2ed6cac7a656a7be9afc417b61ed6732347d",
}


def require(valid, reason):
    if not valid:
        raise SystemExit(reason)


def digest(data):
    return hashlib.sha256(data).hexdigest()


def verify(pack=None):
    pngs = {TEXTURES / f"charging_station_{k}.png": v for k, v in HASHES.items()}
    require(set(MOD.rglob("*.png")) == set(pngs), "Unexpected or missing texture")
    for path, expected in pngs.items():
        require(digest(path.read_bytes()) == expected, path.name)
    for name, expected in ADAPTER.items():
        namespace, rest = (MOD / name).read_bytes().split(b"\n", 1)
        require(namespace == b"namespace charginggadgets", name)
        require(digest(b"namespace wake_probe\n" + rest) == expected, name)
    for name, expected in LICENSES.items():
        require(digest((MOD / name).read_bytes()) == expected, name)
    require(
        (MOD / "LICENSE").read_bytes() == (ROOT / "LICENSE").read_bytes(),
        "MIT notice differs",
    )
    if pack:
        (code,) = pack.glob("*.marrow")
        (assets,) = pack.glob("*.zip")
        with zipfile.ZipFile(code) as archive:
            for name in ["LICENSE", *LICENSES]:
                require(archive.read(name) == (MOD / name).read_bytes(), name)
        with zipfile.ZipFile(assets) as archive:
            for path, expected in pngs.items():
                require(
                    digest(archive.read(path.relative_to(MOD).as_posix())) == expected,
                    path.name,
                )
    print("Verified five textures, both MIT notices and the optional service adapter.")


if __name__ == "__main__":
    verify(Path(sys.argv[1]) if len(sys.argv) > 1 else None)

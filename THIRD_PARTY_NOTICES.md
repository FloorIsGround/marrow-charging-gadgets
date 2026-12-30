# Source and permissions

## Charging Gadgets

Direwolf20 created Charging Gadgets. Credit also goes to Michael Hillcox (ErrorMikey) and the other upstream contributors. This independent Marrow version has no upstream endorsement.

The reference was [Charging Gadgets 1.16.1 for NeoForge and Minecraft 26.1.2](https://www.curseforge.com/minecraft/mc-mods/charging-gadgets/files/7983152), SHA-256 `ccdea206eed498468abd301af253785dc9ac2e6bd8294c5289a07023a948f7a1`. The [project description](https://www.curseforge.com/minecraft/mc-mods/charging-gadgets), public metadata, declarative game data and observations of a running instance informed the port. The Blood implementation was independently written. No upstream Java source or class files were examined.

Five mod-owned PNG files from the supplied distribution appear unchanged in [the block texture directory](station/assets/charginggadgets/textures/block). Each is byte-identical to the [corresponding file at commit 9e464f1](https://github.com/Direwolf20-MC/ChargingGadgets/tree/9e464f1c5fcdb5f02cb8b1020f0fa9c2f5b0e97a/src/main/resources/assets/charginggadgets/textures/block). Copyright © 2018 Direwolf20. The [full upstream MIT notice](station/LICENSE-UPSTREAM) matches [LICENSE.md at that commit](https://github.com/Direwolf20-MC/ChargingGadgets/blob/9e464f1c5fcdb5f02cb8b1020f0fa9c2f5b0e97a/LICENSE.md).

| File | SHA-256 |
| --- | --- |
| `charging_station_bottom.png` | `889e9ba5ee8de478db82d48baca5642038f59a59e623aafdd80c989f3994d4de` |
| `charging_station_frontoff.png` | `04894a20dabb1b93e14083ee66be05374ca1eb6f13a35c628cb98bb581895ddc` |
| `charging_station_fronton.png` | `a3c9d8f5e8e87b3696b7fd20ee14b978463a3616b28607d664c8dce96e7bf578` |
| `charging_station_side.png` | `65cb32c749a706e954867450b7c2d1a8bf0f5253072d953d1c86a9080aa6794c` |
| `charging_station_top.png` | `e05c2fa8398c75691457a1fb9c1ac0785ec426771b34522f9692bac50dbc019c` |
| `LICENSE-UPSTREAM` | `950d1ff370fd55e2dde8de824c0e2ed6cac7a656a7be9afc417b61ed6732347d` |

The original GUI served as a visual reference only. The screen uses Marrow drawing primitives and native slots, flame, icons and tooltips. Vanilla resources are referenced by identifier. No upstream GUI, logo, game files, screenshots, consumer mods or JARs are included.

Run `python3 host/check_sources.py` to verify the texture and license hashes. The verification script also checks both MIT notices in the code archive and the PNG bytes in the matching asset archive. Keep the notices with both layers or any fused distribution.

## Optional service protocol

[The wire client](station/wake_client.blood) and [protocol tests](station/wake_client_tests.blood) were supplied by FloorIsGround under [MIT](LICENSE). Only the namespace was changed from `wake_probe` to `charginggadgets`. The original SHA-256 hashes are `cbf8368ef7cabf890358bf124c755884773dc0c24b0063c9168896aa4d106018` and `79fd0e778e81321b41648cc6f28a59f4a4af75ca6dbd45d6e641b4077302df6a` respectively.

The optional scheduler library, provider and governor are separate projects. This repository includes no code from them.

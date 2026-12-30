# Charging Gadgets for Marrow

An unofficial, independently written port of [Direwolf20's Charging Gadgets](https://www.curseforge.com/minecraft/mc-mods/charging-gadgets) for **Minecraft 26.4.1**. One Charging Station converts furnace fuel to FE, stores up to **1,000,000 FE**, and charges one item at a time. One coal gives **20,000 FE** in 32 running ticks.

## Use the station

Craft the station with four iron ingots, two redstone dust, two lapis lazuli and one block of coal.

| | | |
| --- | --- | --- |
| Iron ingot | Redstone | Iron ingot |
| Lapis | Redstone | Lapis |
| Iron ingot | Coal block | Iron ingot |

The block and item share the ID `charginggadgets:charging_station`. Place the block and use it to open the container. The left slot takes fuel and the right takes a rechargeable item. Shift-click to move stacks. Hover over the red gauge to read the exact stored FE and remaining burn time. At full capacity the station preserves both unlit fuel and the unused part of a lit piece.

The item port exposes fuel at index 0 and the device at index 1. The energy port accepts FE. Every face accesses the same inventory and buffer. Machines generate up to 625 FE and transfer up to 2,500 FE per running tick. Loaded machines continue with the screen closed. Unloaded chunks and time offline provide no energy.

## Build

Use the [Marrow 0.3.25 CLI, SDK and library](https://github.com/MarrowMC/marrow/releases/tag/v0.3.25) together with [Blood 0.0.26](https://github.com/anomalyco/blood/releases/tag/v0.0.26) and a compatible compiler. Run these commands at the repository root.

```sh
marrow check station --sandbox --strict-wiring --check-textures
mkdir -p build
marrow fuse station --compile --release --exclude-tests --sandbox --check-sides \
  --mc 26.4.1 -o build/charging-gadgets.clot
```

For a larger pack, copy just [station](station) into the source mods folder before fusing it for the target platform. Use matching content on the server and clients. The station has no required mod dependencies. For separate source and asset archives, use `marrow pack station --no-shrink -o build/pack` to preserve the original texture bytes. Keep the notices with any redistribution.

## Optional scheduler

Standalone mode uses an exact local deadline queue. It requires no simulated tick library, provider or TPS governor. The optional service is a local integration pending distribution by its authors. To opt in with a compatible checkout, place the two packages next to the station before fusion.

```text
mods/
  station/
  marrow_sim_host/     0.1.0
  marrow_sim_sched/    0.2.0
```

Run `marrow check mods --strict-wiring`, then `marrow fuse mods --compile --release --check-sides --mc 26.4.1 -o build/with-host.clot`. The SDK-only package sandbox excludes the host's separate library dependency. The station itself always uses SDK packages only.

On the first running server tick, check the log for `Charging Gadgets scheduler=standalone` or `Charging Gadgets scheduler=marrow-sim-host`. The first successful long wait in hosted mode logs `Charging Gadgets received first hosted wake`. If service delivery fails, the station logs `Charging Gadgets scheduler failover=standalone` and finishes the session on its own clock. Adding or removing the provider between launches needs no save conversion.

## Interoperability

The station reads item capacities advertised by the Marrow content catalog and writes energy as the canonical integer `marrow:energy` component. It retains other components when charging. The supported tools include Building Gadgets 2, non-creative Iron Jetpacks with readable data definitions, and the three Mining Gadgets tools. A missing Mining Gadgets battery override gives 1,000,000 FE. The namespaced `mininggadgets:energy_capacity` component accepts tagged long capacities of 1, 2, 5 or 10 million FE on those tools only. A malformed override, invalid charge or overfull tool is rejected.

See [behavior and differences](docs/behavior.md) for timing, conservation, save semantics and reference observations. [Verification](docs/verification.md) describes the test procedures, evidence and limitations.

## Credits and license

Created for Marrow by independent contributors. This project has no affiliation with or endorsement from the original authors. Credit to Direwolf20, Michael Hillcox and the Charging Gadgets contributors. The [port code](LICENSE) and [five unmodified upstream textures](station/LICENSE-UPSTREAM) are MIT-licensed. See [source and permissions](THIRD_PARTY_NOTICES.md) for hashes, attribution and the clean-room boundary.

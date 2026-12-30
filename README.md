# Charging Gadgets for Marrow

An unofficial, independently written port of [Direwolf20's Charging Gadgets](https://www.curseforge.com/minecraft/mc-mods/charging-gadgets) for **Minecraft 26.4.1**. One Charging Station converts furnace fuel to FE, stores up to **1,000,000 FE**, and charges one item at a time. One coal gives **20,000 FE** in 32 running ticks.

<!-- release-gallery -->
![The front of a Charging Station changes as the fuel starts burning.](docs/media/running.png)

[Download 0.2.2](https://github.com/FloorIsGround/marrow-charging-gadgets/releases/tag/v0.2.2) · Install on both client and server · [Release checks](release/README.md)

<details>
<summary>More gameplay screenshots</summary>

![The empty station beside a crafting table before any fuel is added.](docs/media/station.png)

The empty station beside a crafting table before any fuel is added.

![Blocks of coal burn in the left slot while the red energy gauge fills.](docs/media/charging.png)

Blocks of coal burn in the left slot while the red energy gauge fills.

![The full station holds 1,000,000 FE after burning five blocks of coal.](docs/media/full.png)

The full station holds 1,000,000 FE after burning five blocks of coal.

</details>

<!-- /release-gallery -->

## Reload fix in 0.2.1

Upgrade before opening important saves. When a chunk returned in 0.2.0, a section that was still loading could look like air and cause the station to lose its contents. The station now waits for its block before checking for a replacement. Restore a backup if the old version has already lost a station.

## Use the station

Craft the station with four iron ingots, two redstone dust, two lapis lazuli and one block of coal.

| | | |
| --- | --- | --- |
| Iron ingot | Redstone | Iron ingot |
| Lapis | Redstone | Lapis |
| Iron ingot | Coal block | Iron ingot |

The block and item share the ID `charginggadgets:charging_station`. Place the block and use it to open the container. The left slot takes fuel and the right takes a rechargeable item. Shift-click to move stacks. Hover over the red gauge to read the exact stored FE and remaining burn time. At full capacity the station preserves both unlit fuel and the unused part of a lit piece.

The item port exposes fuel at index 0 and the device at index 1. The energy port accepts FE. Every face accesses the same inventory and buffer. Machines generate up to 625 FE and transfer up to 2,500 FE per running tick. Loaded machines continue with the screen closed. By default a station pauses when its chunk unloads. A server with the [optional world clock](#optional-scheduler) can keep a closed station working on its own contents. Time offline never counts.

## Build

Use [Blood 0.0.26](https://github.com/anomalyco/blood/releases/tag/v0.0.26) and a matching Marrow CLI, SDK and library. Both [0.3.25](https://github.com/MarrowMC/marrow/releases/tag/v0.3.25) and [0.3.26](https://github.com/MarrowMC/marrow/releases/tag/v0.3.26) have been tested. Run these commands at the repository root.

```sh
marrow check station --sandbox --strict-wiring --check-textures
mkdir -p build
marrow fuse station --compile --release --exclude-tests --sandbox --check-sides \
  --mc 26.4.1 -o build/charging-gadgets.clot
```

For a larger pack, copy just [station](station) into the source mods folder before fusing it for the target platform. Use matching content on the server and clients. The station has no required mod dependencies. For separate source and asset archives, use `marrow pack station --no-shrink -o build/pack` to preserve the original texture bytes. Keep the notices with any redistribution. Keep both archives together. The assets include the station’s motion heightmap tag. Previously saved columns can retain their old heightmap until a block update causes Minecraft to recalculate it.

## Optional scheduler

The station works by itself. Its local scheduler wakes a loaded station only when there is work to do. It has no dependency on a simulated tick library or TPS governor.

Installing the optional server-only **[Pulse](https://github.com/FloorIsGround/marrow-pulse)** package (`pulse` `0.1.0+`) on the server enables unloaded progress. This is a single server package. Clients need only the station. Active loaded stations always run on the station's local in-memory deadline queue with zero per-tick IPC overhead, while Pulse's durable world clock (`op6`) lets a closed station use its own fuel, buffer and device while the chunk is away. The station calculates the result once when the owning block loads, before exposing the inventory. It never keeps a chunk loaded, draws from neighbors or runs during a server shutdown. Frozen time adds nothing. A single `/tick step` counts once.

To use a compatible source export, place the provider beside the station before fusing the server pack. The [verification notes](docs/verification.md) identify the exact tested build. No provider code ships here.

```text
mods/
  station/
  pulse/
```

```sh
marrow check mods --sandbox --strict-wiring
marrow fuse mods --compile --release --check-sides --mc 26.4.1 -o build/with-host.clot
```

To keep hosted wakes but pause unloaded stations, put this line in the server's `config/charginggadgets.bcfg` and reopen the world.

```toml
unloaded_progress = "false"
```

The legacy v1 service schedules loaded waits only. The earlier tests used the two-package distribution, `marrow_sim_host` 0.1.0 with `marrow_sim_sched` 0.2.0. For that setup place both beside the station and use `marrow check mods --strict-wiring`. Install only one host.

Check the server log for `Charging Gadgets scheduler=standalone` or `Charging Gadgets scheduler=pulse`. The separate marker `Charging Gadgets unloaded=world-clock` confirms that the durable clock is active. `Charging Gadgets unloaded=disabled` confirms the server setting. The first applied unloaded interval logs once. An invalid clock pauses unloaded work while loaded stations continue locally without interruption.

Adding the provider grants no time to old saves. Removing it or disabling progress discards pending time while retaining the last recorded inventory, FE and paid fuel. See [time and saves](docs/behavior.md#time-sleep-and-saves) before changing a pack.

## Interoperability

The station reads item capacities advertised by the Marrow content catalog and writes energy as the canonical integer `marrow:energy` component. It retains other components when charging. The supported tools include Building Gadgets 2, non-creative Iron Jetpacks with readable data definitions, and the three Mining Gadgets tools. A missing Mining Gadgets battery override gives 1,000,000 FE. The namespaced `mininggadgets:energy_capacity` component accepts tagged long capacities of 1, 2, 5 or 10 million FE on those tools only. A malformed override, invalid charge or overfull tool is rejected.

See [behavior and differences](docs/behavior.md) for timing, conservation, save semantics and reference observations. [Verification](docs/verification.md) describes the test procedures, evidence and limitations.

## Credits and license

Created for Marrow by independent contributors. This project has no affiliation with or endorsement from the original authors. Credit to Direwolf20, Michael Hillcox and the Charging Gadgets contributors. The [port code](LICENSE) and [five unmodified upstream textures](station/LICENSE-UPSTREAM) are MIT-licensed. See [source and permissions](THIRD_PARTY_NOTICES.md) for hashes, attribution and the clean-room boundary.

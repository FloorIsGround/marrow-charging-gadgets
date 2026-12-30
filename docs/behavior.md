# Charging Station behavior

## Measurements

I ran Charging Gadgets 1.16.1 for NeoForge on Minecraft 26.1.2 in a separate, disposable game. A test listener observed the public inventory, energy capability and saved machine fields during play. These are measurements of the original mod. The listener was a probe, so its observations are distinct from the automated pass counts for the Marrow implementation.

| Fuel | Whole FE per item | Productive ticks |
| --- | ---: | ---: |
| Coal | 20,000 | 32 |
| Coal block | 200,000 | 320 |
| Planks | 3,750 | 6 |
| Wooden slab | 1,875 | 3 |
| Stick or wool | 1,250 | 2 |
| Carpet, bamboo or scaffolding | 625 | 1 |
| Dried kelp block | 50,000 | 80 |
| Lava bucket | 250,000 | 400 |

One observed run with an attached receiver went from 37,500 FE in the buffer at tick 60 to 35,625 FE in the buffer and 2,500 FE in the receiver at tick 61. The receiver had 50,000 FE and the buffer was empty at tick 80. These transitions establish the order used here. Each productive tick generates up to **625 FE**, then sends up to **2,500 FE** to one item.

The port asks Minecraft for each fuel's burn duration and any remaining item. It values every whole group of 50 furnace ticks at 625 FE. For a custom fuel worth fewer than 50 ticks it uses the whole part of 12.5 FE times the number of ticks. This short-fuel rule is a local choice. For all longer fuels the price rounds down by less than 625 FE per piece relative to exact proportional pricing. A lava bucket leaves its bucket in the fuel slot, and the station accepts just one fuel with a remainder at a time.

## Conservation and deliberate differences

The port reserves an entire fuel item when it lights. Until exhausted, the unused energy of that piece remains separate from fuel in the slot. Removing or changing the remaining fuel does not cancel the lit piece. For any uninterrupted interval, the following identity holds in integer FE.

```text
starting buffer + starting burn credit + fuel consumed × price
    = ending buffer + ending burn credit + energy sent to the item
```

No fuel is consumed when the buffer is full and the item has no room. If the last gap is 33 FE, precisely 33 FE are drawn from the lit piece. The original spent a full 625 FE in this case. At exactly one million FE with 64 coal supplied, the original had 13 pieces in the slot and one already lit. The port leaves all 14 spare pieces removable. Credit resumes when room opens. Breaking the station releases the physical slots and the block's loot. Stored FE and the lit piece do not drop.

The active front appears while any useful work remains, including a pending transfer from stored energy. The light container uses an original battery placeholder, an energy tooltip with exact FE and remaining burn time, and a flame drawing that resolves the furnace sprite by resource identifier. Only the five block textures are reused. See [source and permissions](../THIRD_PARTY_NOTICES.md).

The station accepts one device. For an item that is both a fuel and a rechargeable device, shift-click tries the fuel slot first. A device whose component patch lacks room for the canonical energy fields stays with its owner. Large patches remain intact on the server, but when a patch exceeds 32,734 bytes the station sends a plain base-item preview to fit the menu packet. The creative Mining Gadgets cell and creative jetpacks are outside the supported capacity set.

## Time, sleep and saves

Each loaded station knows the last server simulation step it accounted for. A normal step, including one from `/tick step`, advances its clock. A frozen step contributes nothing. Immediately before an edit, a port observation, opening a menu, unloading or saving, the server evaluates the entire loaded interval. Reattachment starts a fresh interval. There is no catch-up from wall time, a chunk's unloaded interval or time spent offline.

The first server tick reconciles restored owners, even when an earlier chunk event preceded the world load. Each unreadable owner gets up to eight attempts. The server also reads the Marrow chunk event stream while there are stations in the world. This catches a chunk losing full status before Minecraft discards it. Each change checks the current mirror state of the affected column. A gap in the stream triggers one scan of the known owner columns.

A station without work has no alarm. Opening its menu pins useful work to one update per step. Closing the last view allows a long wait until the next completion. Player and automation changes wake a sleeping machine. The local queue indexes waiting stations by exact step and keeps a reverse index for removal. There is no scan of every station at each step.

With the optional provider, only the server probes `blood_marrow.sim_sched_host.v1`, once on the first running step of a world. Each longer wait is a one-shot absolute provider deadline. The station keeps its own local deadlines and counts due at each step. Only the provider groups remote station IDs for dispatch. Registration changes are coalesced and sent in batches of up to 128. The station requests IDs only on a due step. It validates the clock, count, membership, loaded state and uniqueness, and never uses provider-reported elapsed time to create energy.

A bad reply, a failed submission or a burst exceeding 64 batches of either kind in one step selects local scheduling for the rest of the world session. IDs already received on that step are processed once. Outstanding deadlines return to the independent queue, including every remaining due item on the current step. A world restart rediscovers services. The save format is identical in both modes.

The world save records block positions, full item component patches, the buffer and paid burn credit. It checkpoints inventory changes after 40 running steps and settles loaded work on a world save. Large snapshots use alternating banks of 512 KiB pages and a checksummed payload. An unreadable snapshot disables station writes for the session. The machine does not attempt to repair damaged data automatically.

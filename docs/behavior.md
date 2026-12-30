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

Each loaded station knows the last server simulation step it accounted for. A normal step, including one from `/tick step`, advances its clock. A frozen step contributes nothing. Immediately before an edit, a port observation, opening a menu, unloading or saving, the server evaluates the entire loaded interval. Standalone and v1 stations start a fresh interval on reattachment. Neither uses time spent unloaded. No mode uses wall time or time spent offline.

The first server tick reconciles restored owners, even when an earlier chunk event preceded the world load. Each unreadable owner gets up to eight attempts. The server also reads the Marrow chunk event stream while there are stations in the world. This catches a chunk losing full status before Minecraft discards it. Each change checks the current mirror state of the affected column. A gap in the stream triggers one scan of the known owner columns.

A station without work has no alarm. Opening its menu pins useful work to one update per step. Closing the last view allows a long wait until the next completion. Player and automation changes wake a sleeping machine. The local queue indexes waiting stations by exact step and keeps a reverse index for removal. There is no scan of every station at each step.

Only the server connects to the optional [Pulse](https://github.com/FloorIsGround/marrow-pulse) (`pulse.sim.v1`, falling back to `blood_marrow.sim_sched_host.v1`) wake service. It resets its own slot on the first running step of a world. Each longer wait is a one-shot absolute provider deadline. The station keeps its own local deadlines and counts due at each step. Only the provider groups remote station IDs for dispatch. Registration changes are coalesced and sent in batches of up to 128. The station requests IDs only on a due step. It validates the clock, count, membership, loaded state and uniqueness, and never uses provider-reported elapsed time to create energy.

A bad reply, a failed submission or a burst exceeding 64 batches of either kind in one step selects local scheduling for the rest of the world session. IDs already received on that step are processed once. Outstanding deadlines return to the independent queue, including every remaining due item on the current step. A world restart rediscovers services. The station owns all persistent state in every mode.

The world save records block positions, full item component patches, the buffer and paid burn credit. It checkpoints inventory changes after 40 running steps and settles loaded work on a world save. Large snapshots use alternating banks of 512 KiB pages and a checksummed payload. An unreadable snapshot disables station writes for the session. The machine does not attempt to repair damaged data automatically.

### Optional progress in unloaded chunks

The server reads `unloaded_progress` once per world from `config/charginggadgets.bcfg`. It defaults to true. The values `true`, `1` and `on` allow an eligible v2 host to enable the feature. Other values disable it. The setting has no effect on standalone and v1 scheduling.

A station is eligible only when closed and able to generate or transfer FE from its own saved slots. Leaving the loaded column settles the loaded interval, withdraws the ports and cancels the alarm. The station stores the tick of its last completed step. During the absence it has no wake, ticket, neighbor transfer or block update. Other machines cannot refill its slots. No energy goes to an external receiver.

On reattachment the station checks the current owner and the host's clock before publishing either port. An unreadable owner gets bounded retries. A different block or a new placement at the same position cannot claim the previous station's progress. An external save editor replacing it with an identical block without a placement event is indistinguishable from the original owner. The menu and a committed break also settle any pending interval before exposing the slots. A frozen reload can show work earned on earlier running steps. Time spent frozen contributes zero. If the host has already counted the current step before the station hook runs, that step belongs to the loaded interval.

The solver handles the whole interval in one integer calculation followed by at most one device patch. It stops at the last useful step. A hard ceiling of 4,294,967,295 steps covers the maximum possible useful work from 99 queued native items and one prepaid item, including an initially blocked production step. There is no loop proportional to absence duration or fuel count. Cost still depends on the number of owners being attached and on item component sizes.

### Checkpoint and restart rules

A v2 clock must advertise durable time and a host instance ID in the v1 ping. The station checks the clock reply's version, length, flags, persisted status, world epoch, running tick and global sequence. The per-process tick must agree with the station's own count. The global sequence can advance for unrelated machines. A reset, rollback, malformed response or changed instance during play suspends unloaded work for the session.

The station reads original version 1 saves. With a healthy clock its version 2 snapshot also stores the world's epoch, completed tick, observed sequence and each eligible owner's starting tick. A closed, active station resident at the save boundary starts there if the next process opens with that column absent. A station without a verified starting tick gets no past time. Older releases do not read version 2 snapshots.

The station publishes a receipt containing the checksummed snapshot header after the new pages and root are written. It spends the receipt before using the pending work. A missing, incomplete, mismatched or already spent receipt invalidates pending time only. After a restart the provider's durable tick minus its new session count must equal the saved boundary exactly, with the same epoch. A mismatch discards the pending interval. No offset is guessed. Empty tanks and completed stacks stay asleep.

The host and station use separate per-mod save files. An interrupted write can lose progress since the last complete checkpoint. These checks prevent an unmatched or spent interval from being credited again. They cannot restore changes to other inventories or distinguish a coordinated rollback of all world files. Keep normal world backups before downgrading or replacing a pack.

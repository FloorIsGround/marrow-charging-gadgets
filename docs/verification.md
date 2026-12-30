# Verification

These checks use Minecraft 26.4.1 and Blood 0.0.26. The minimum Marrow SDK is 0.3.25. All game scenarios use disposable worlds. The test scripts emit scenarios and fixtures on demand. The playable package is [station](../station). Unless a section names another version, the recorded results are for Charging Gadgets 0.2.0.

## 0.2.1 station recovery

A chunk can enter the mirror before the section containing a station. In 0.2.0 a read at that point could return air and erase the saved owner. Version 0.2.1 waits for the section before deciding whether the block was replaced. It cannot recover an owner already removed from a save. The [regression test](../station/dormancy_tests.blood) models an unreadable section, a later load after retries end and a real replacement with air. It failed on 0.2.0. All 57 tests passed under both Blood and Marrow with SDKs 0.3.25 and 0.3.26. Strict native fuzzing on 0.3.26 passed 120,000 steps each with and without the optional clock.

In a dedicated Marrow 0.3.26 test, an external meter filled 256 stations across 16 chunks with six coal blocks each. After 16 loaded steps, the columns stayed outside the mirror for 1,024 running steps. The meter confirmed that all 256 energy ports were absent before reloading. The first frozen read after reloading found 650,000 FE and two unlit blocks in every station. After another 240 steps each held 800,000 FE, with the fifth piece lit and the sixth removable. The next step brought the field total to 204,960,000 FE.

A second run measured 11 reloads with an external observer. Six times it saw a loaded column with the station section still missing. The single-block read returned air while the one-cell bulk read reported `BLOCK_UNLOADED`. In all six cases the next frozen check found the station, both item slots and the expected FE. The final totals matched the first run.

## Local checks

Run from a clean checkout with the matching CLI, SDK and library on the build machine. The scripts use Bash, Python 3 and the Blood compiler. Set `MARROW_SDK` if the CLI cannot locate its SDK.

```sh
host/verify.sh
host/benchmark.sh
host/benchmark-host.sh "$CLOCK_HOST"
```

The first script checks the dependency graph, sandbox, asset references, notices and source hashes. It creates a temporary SDK workspace, runs Blood check, lint and tests, runs Marrow tests, verifies the separate code and asset archives, checks the unpacked catalog and tags together, then fuses a release build with client/server checks. For the optional benchmark, set `CLOCK_HOST` to the separate self-contained provider directory with its manifest at the root. The benchmark can also use the legacy two-package directory. No provider files enter the standalone build.

The energy test compares the closed form with a one-step implementation in [power_tests.blood](../station/power_tests.blood). An extended run used 4,096 seeds starting at 20261229 with 640 intervals per seed. All 2,621,440 intervals agreed on stored energy, remaining credit, consumed items and delivered FE. It also checks exact completion, splitting elapsed time across calls and conservation. A second 4,096-seed run compared 262,144 split intervals on machines with actual item patches against the step-by-step reference. These are modeled cases.

The clean builds on Marrow 0.3.25 and 0.3.26 each passed 56 Blood tests, the same 56 tests under Marrow, Blood check and lint with zero findings, strict wiring, sandbox and texture checks, packing and a release fusion with side checks. Both CLIs produced identical source and asset archives with `--no-shrink`. The 62,220-byte source archive has BLAKE3 `aee8124abc7b734caaca14f05f0cf25a46bfd903ef8fbf3d772bb83294836a7d`. The 15,692-byte asset archive has BLAKE3 `a372977059d7bd56f4cce8833e56b89b7711e501445feb0c143568cb7c8fd59e`.

The strict native fuzzer selected the station block and ran 1,000 sequences of 120 steps with fault rate 0.05 and seed 20261229. It reported zero traps and no violations. The same strict workload with the clock provider fused alongside the station used seed 20261230. All four runs passed on Linux, both standalone and with the provider on both runtime versions. Fuzz results check native execution and invariants. The game probes below check the actual clock and FE totals.

To rerun that fuzz test on Linux, first build the release image from the [README](../README.md#build). Set `MARROW_LIB` to the matching runtime's library directory.

```sh
marrow fuzz --clot build/charging-gadgets.clot --dll "$MARROW_LIB/libmarrow.so" \
    --seed 20261229 --blocks charginggadgets:charging_station --oracle strict \
    --runs 1000 --steps 120 --fault-rate 0.05 --out-repro build/fuzz-repro --json
```

Three separate Fleet hosts, two Linux and one Windows, each ran the same seed with 120 sequences of 90 steps, fault rate 0.03 and the automatic oracle. Each reported one block fuzzed, 10,800 steps, zero traps and zero violations. Repeating the seed across platforms checks portability. It does not add distinct random inputs.

## Packaged block heightmaps

The generated `content.mcnt` describes the opaque cube. The asset archive supplies its membership in `minecraft:blocks_motion_no_leaves` with `replace` set to false. An earlier build passed a source-only check even though the tag was absent. Marrow 0.3.26 reported the problem when both layers were unpacked together. The corrected package checks cleanly. The verification script now fails on a missing or changed tag or a warning in the layered check.

The [heightmap probe](../host/heightmap-check.sh) ran the unpacked code and assets in a fresh dedicated world. It used `execute positioned over` with `world_surface`, `motion_blocking`, `ocean_floor` and `motion_blocking_no_leaves`. All 16 checks passed on both Marrow 0.3.25 and 0.3.26. Each heightmap located the stone floor, the idle station above it, the active station receiving coal from a side hopper and the floor again after removal. No test assumes that old saved columns have already been recalculated.

## Optional clock and two-process tests

The optional **[Pulse](https://github.com/FloorIsGround/marrow-pulse) `0.1.0`** server package (`pulse-0.1.0.marrow`, `49,862` B, BLAKE3 `b518ead234069bdac817bbafb9bf5caf7060e43487756c8a0aa8c70d79e02be4`) provides `pulse.sim.v1` / `pulse.sim.v2` (and backwards-compatible `blood_marrow.sim_sched_host.v1` / `.v2` aliases) for unloaded clock settlement and hosted wake scheduling. Earlier verification also tested the predecessor `marrow-sim-host 0.2.0` (`49,304` B, BLAKE3 `183473ccd715cd53862f4a94e97fdd3c74d9cadc7c4720df0de1837a3d0a0ac9`). An earlier build with that version number counted a step at shutdown without a tick-state sample; the station rejects that mismatched interval, and Pulse `0.1.0` counts no step in this case.

Set `CLOCK_HOST` and `MINING_GADGETS` to the respective source packages. The two-process test uses a separate [Mining Gadgets 0.1.0 package](https://github.com/FloorIsGround/marrow-mining-gadgets/tree/1cb3b76c34a77a113f5738dd4a58e2360501d21d/mod). Set `HOST` to an available Fleet host and `OUT` to a fresh scratch directory. The Fleet scripts select Marrow 0.3.25 by default. To test 0.3.26, use the matching local CLI, SDK and library and set `MARROW_FLEET_RUNTIME=0.3.26` in the environment.

```sh
mkdir -p "$OUT"
marrow pack "$CLOCK_HOST" -o "$OUT/host-pack"
host/unload-check.sh "$HOST" "$OUT/clock" "$CLOCK_HOST" progress
host/unload-check.sh "$HOST" "$OUT/disabled" "$CLOCK_HOST" disabled
for mode in keep running add remove disabled; do
    host/dormancy-check.sh "$HOST" "$OUT/boots-$mode" "$MINING_GADGETS" "$CLOCK_HOST" "$mode"
done
python3 host/tests/stage.py "$OUT/clock-mods" --with-host "$CLOCK_HOST"
host/multiplayer-check.sh "$HOST" "$OUT/separate" station "$OUT/clock-mods"
host/client-check.sh "$HOST" "$OUT/reopen" reload-v2 "$OUT/clock-mods"
python3 host/tests/stage.py "$OUT/clock-meter" --with-host "$CLOCK_HOST" --fixture unload
host/client-check.sh "$HOST" "$OUT/away" unload-v2 "$OUT/clock-meter"
```

To check a direct upgrade from the original release, export that package separately and install the host only in the second process.

```sh
mkdir -p "$OUT/previous"
git archive 7d1f4deb5e3eb4ea0e91a8a3553c0d014db0fcad station | tar -x -C "$OUT/previous"
host/dormancy-check.sh "$HOST" "$OUT/upgrade-world" "$MINING_GADGETS" "$CLOCK_HOST" \
    upgrade "$OUT/previous/station"
```

The [two-process observer](../host/tests/dormancy.blood.in) counts running steps from the server and checks FULL heightmap and mirrored column availability. It never calls the scheduler or reads station saves. The test requires an absent port, at least 120 consecutive nonresident steps before each reload, a first read while frozen, exactly one more step and a second unload. It rejects both missing progress and excess progress. The two processes share the world, including the observer's independent counter.

Four stations exercise a coal-block burn, a nearly full buffer charging a Mining Gadget, a full buffer that must preserve 19,967 FE of a lit coal, and a lava bucket. The observer supplies the 2,000,000 FE upgrade component directly. It checks the device and buffer against a literal tick loop, including an unrelated component, then removes the 16 unlit coal from the full station and drains the buffer and paid credit into a fresh device.

The [clock and persistence tests](../station/dormancy_tests.blood) inject bad samples, changed instance or epoch, clock rollback, skewed save pairs, failed page or receipt writes and repeated loads. They also exercise a changed block, committed break before reattachment, missing mirror, loss of the wake service, the last hook at shutdown and host removal followed by reinstallation. These faults use the SDK simulator. No test deliberately damages an actual player's save.

## Live clock results

In the Marrow 0.3.25 two-process runs, the independent counter started when the four stations received their contents. The server ran for 11 steps with the column loaded, removed its ticket and completed 520 more running steps before the first forced save. The clock-hosted station earned 625 FE per running step. The restored observer also counted one real step in the second process before the freeze. No step was inferred from wall time.

| Server mode | Saved steps at shutdown | First balance in process two | After one step and a second 450-step interval |
| --- | ---: | ---: | ---: |
| Host throughout, frozen shutdown | 531 | 332,500 FE | 614,375 FE |
| Host throughout, running shutdown | 640 | 400,625 FE | 682,500 FE |
| Host removed on restart | 531 | 6,875 FE | 7,500 FE |
| Host installed on restart | 531 | 6,875 FE | 288,750 FE |
| Host throughout, setting disabled | 531 | 6,875 FE | 8,125 FE |

A separate one-column check used a hopper and five coal blocks. Over 520 running steps the clock host took the buffer from 32,500 to 357,500 FE. Standalone and the legacy v1 pair both went from 32,500 to 33,125 FE. With the clock host installed and unloaded progress disabled, the station went from 33,125 to 33,750 FE. Each of these last three runs credited exactly one resident step.

The number of resident steps at a ticket transition varies. In the second interval, removal had zero resident steps and the disabled case had one. Both gained one explicit loaded step before the second interval. The observer counted each transition independently.

In the frozen shutdown case the Mining Gadget held 1,330,823 FE with 1,875 FE in its station on first access. The second reload found 1,614,573 FE on the tool and none in that station. The tool retained its capacity and sentinel components. The full station's spare coal remained removable. After removing those 16 pieces, the fresh tool reached exactly 1,019,967 FE and the buffer emptied. The lava station contained one empty bucket.

A negative control used the earlier provider whose terminal tick advanced without a sample. The charger rejected the old interval, retained the recorded 6,875 FE, then accepted only the separately verified next interval.

The GPU deadline scenario passed all 117 checks in each of four modes on 0.3.25. Standalone, the legacy pair and the self-contained host produced the same FE balances. A test provider that refused its first drain caused exactly one switch to the local scheduler. The real self-contained host also woke 130 stations on their shared deadline. The 0.3.25 two-process and GPU runs preceded the heightmap tag correction. The correction changed only the asset archive.

### Marrow 0.3.26

With the final heightmap tag in place, the frozen and running shutdown tests on Windows matched the corresponding rows above. The observer saved 531 and 640 running steps. The first read after restart returned 332,500 FE and 400,625 FE respectively. The explicit step and second interval brought the totals to 614,375 FE and 682,500 FE. A separate Linux frozen shutdown test during development also reached 614,375 FE.

A direct upgrade from [0.1.0](https://github.com/FloorIsGround/marrow-charging-gadgets/commit/7d1f4deb5e3eb4ea0e91a8a3553c0d014db0fcad) to 0.2.0 installed the self-contained host only in the second process. The independent observer counted 12 resident steps before shutdown. The station retained exactly 7,500 FE on first access. The next step and 450-step interval brought it to 289,375 FE. The earlier unloaded interval and time offline earned no FE.

The integrated GPU test passed all 77 checks. The column was resident for one of 520 measured steps. The first gauge after reattachment showed 355,625 FE, up from 30,625 FE. It matched the independent port reading. Three coal blocks and 3.55 seconds of the lit piece remained. The clock-hosted relaunch test passed all 134 checks, including a frozen reopen at 41,250 FE and the next step at 41,875 FE. A standalone client passed all 117 deadline and replacement checks.

On both runtime versions, `marrow inspect` verified the digests of the one-mod Linux client image and two-mod server image. Both images had the same required pack hash, `0xe396506a093a781f`. In a separate Marrow 0.3.26 multiplayer run, two Windows clients with the station alone joined a server with the station and clock host. They passed 56/56 and 30/30 steps, including sharing a burn, transferring seven pieces of coal, rejecting a repeated withdrawal and closing both screens on break.

## Reproduce the other game tests

Use a spare Marrow Fleet slot with the 0.3.25 runtime. From the repository root, set `HOST` to an available host and `OUT` to a fresh scratch directory. Set `OPTIONAL_PACKAGES` to the legacy directory containing `marrow_sim_host` 0.1.0 and `marrow_sim_sched` 0.2.0, as described in the [build notes](../README.md#optional-scheduler). The staging helper creates new directories and never modifies the supplied packages. Each check creates its own world.

```sh
mkdir -p "$OUT"
host/heightmap-check.sh "$HOST" "$OUT/heightmaps"
host/restart-check.sh "$HOST" "$OUT/restart"
host/unload-check.sh "$HOST" "$OUT/unload"
host/burst-check.sh "$HOST" "$OUT/burst"
host/multiplayer-check.sh "$HOST" "$OUT/multiplayer"
marrow-fleet run --marrow-runtime 0.3.25 --hosts "$HOST" --kind fuzz --mod station \
    --fuzz-runs 120 --fuzz-steps 90 --fuzz-fault-rate 0.03 --seed 20261229 --out-dir "$OUT/fuzz"
for scenario in standalone survival gestures screen2 screen3 reload; do
    host/client-check.sh "$HOST" "$OUT/$scenario" "$scenario"
done
python3 host/tests/stage.py "$OUT/unload-mods" --fixture unload
host/client-check.sh "$HOST" "$OUT/integrated" unload "$OUT/unload-mods"
python3 host/tests/stage.py "$OUT/fault-mods" --fixture refuse-drain
host/client-check.sh "$HOST" "$OUT/fault" refusal "$OUT/fault-mods"
```

The optional tests run the same station with an actual scheduler service. The refusal fixture above implements just enough of the protocol to acknowledge schedules and fail the first drain. It is a test double.

```sh
host/restart-check.sh "$HOST" "$OUT/restart-hosted" "$OPTIONAL_PACKAGES"
host/unload-check.sh "$HOST" "$OUT/unload-hosted" "$OPTIONAL_PACKAGES"
host/burst-check.sh "$HOST" "$OUT/burst-hosted" "$OPTIONAL_PACKAGES"
python3 host/tests/stage.py "$OUT/host-mods" --with-host "$OPTIONAL_PACKAGES"
host/client-check.sh "$HOST" "$OUT/hosted" hosted "$OUT/host-mods"
python3 host/tests/stage.py "$OUT/port-mods" --with-host "$OPTIONAL_PACKAGES" --fixture port-probe
host/client-check.sh "$HOST" "$OUT/ports" ports "$OUT/port-mods"
```

For device tests, use separate Marrow source packages with the manifests at their roots. The consumer fixtures use [Building Gadgets 2 at 2d1418b](https://github.com/MarrowMC/buildinggadgets2/tree/2d1418bd7afda396758eaa8762defc948c8c414b), [Iron Jetpacks at 3dd4299](https://github.com/MarrowMC/ironjetpacks/tree/3dd4299157a3beaa93b14dc5e9f25bffa40243aa) and a development snapshot of Mining Gadgets 0.1.0. None of these projects is bundled here.

```sh
python3 host/tests/stage.py "$OUT/trio"
cp -R "$BUILDING_GADGETS" "$OUT/trio/buildinggadgets2"
cp -R "$IRON_JETPACKS" "$OUT/trio/ironjetpacks"
host/client-check.sh "$HOST" "$OUT/interop" interop "$OUT/trio"

python3 host/tests/stage.py "$OUT/mining-mods"
cp -R "$MINING_GADGETS" "$OUT/mining-mods/mininggadgets"
host/client-check.sh "$HOST" "$OUT/mining" mining "$OUT/mining-mods"
host/client-check.sh "$HOST" "$OUT/upgrade" upgrade "$OUT/mining-mods"
host/battery-check.sh "$HOST" "$OUT/batteries" "$MINING_GADGETS"
python3 host/tests/stage.py "$OUT/cells" --fixture installed --with-host "$OPTIONAL_PACKAGES"
cp -R "$MINING_GADGETS" "$OUT/cells/mininggadgets"
host/client-check.sh "$HOST" "$OUT/installed" installed "$OUT/cells"
```

The client and multiplayer helpers also accept a platform-compatible prebuilt `.clot` as the last argument. For prebuilt images they include a digest in the file name because a remote host can reuse a previously staged file with the same name.

## Earlier 0.1.0 game results

These observations refer to the original 0.1.0 port on Marrow 0.3.25. The hosted cases used the legacy v1 pair.

| Exercise | Observed result |
| --- | --- |
| Standalone, optional provider and refusal fixture | Each passed 117 checks. The frozen machine produced no FE. At 32 and 64 running steps it held 20,000 and 40,000 FE. A replacement at the same position started empty. The real host delivered a wake, including in a separately fused Linux release build that also passed all 117 checks. The refusal fixture triggered one switch to standalone mode. |
| Shared deadline | Standalone and hosted servers each gave 130 stations the same 64-step deadline. Every front was active at step 63 and inactive at step 64. Each station held 40,000 FE with no fuel remaining. The hosted run logged its first wake, with no failover. |
| Dynamic ports | A separate mod queried every face, tried simulated and committed transfers, checked slot limits, rejected dirt and FE extraction, and supplied one FE plus two pieces of coal after withdrawals. The live screen showed 1 FE and then 40,001 FE. All 64 checks passed. |
| Survival | All 297 checks passed, including the shaped recipe, placement in four directions, activation, a bucket left after lava, mining with a pickaxe and collection of the station and bucket. |
| Container and interactions | The same build passed 261 checks at GUI scale 2 and 261 at scale 3. Screenshots showed the 176 × 166 panel, battery placeholder, three heat wisps, native lit flame, shaded red gauge and exact tooltips. The gauge showed 0, 1, 35 and 70 rows at empty, first step, half and full. The server saw items with counts 1 and 2 after successive right and left clicks outside the menu. Another 136 checks exercised rejected items, splitting, drag distribution, number and offhand keys, and cursor return. |
| Multiplayer | Two clients on a standalone Linux release build passed 56 and 30 steps. One player inserted eight coal. After one running step, the other took the seven unlit pieces. A repeated withdrawal gave the first player nothing. The burn finished after 31 more steps and breaking the block closed both screens. |
| Server restart | Both standalone and hosted worlds restored 20,000 FE on the first tick in the new process. A second mod observed the balance through the energy port, without a chunk reload. |
| Save and resume | The integrated client saved 12 steps into a two-coal burn at 7,500 FE. The reopened world finished at 40,000 FE. Two lava steps reached 41,250 FE and a frozen close and reopen added nothing. The next step reached 41,875 FE. Breaking the station closed the menu and released the bucket. All 134 checks passed. |
| Unload and reattachment | On both standalone and hosted dedicated servers, one column stayed loaded for one running step after its only ticket was removed. It went from 32,500 to 33,125 FE, with no charge for the remaining 399 transition steps or the 120 steps confirmed away. The integrated server passed all 77 checks with 31,250 FE before and 31,875 FE after. |
| Building Gadgets 2 and Iron Jetpacks | A wood jetpack took 20,000 FE and the Building Gadget took another 20,000 FE. Their own tooltips reflected these amounts. The station ended at zero. All 141 checks passed. |
| Mining Gadgets | All three tool variants took 20,000 FE each in 162 checks. A real table installation of Battery I passed 239 checks. Eleven coal blocks supplied 2,200,000 FE and the station retained 200,000 FE after the upgraded tool finished. |
| Installed batteries | All 472 checks passed with the real modification table, three tool variants and optional scheduler. The test mod supplied energy only through the FE port. After 4,040 running steps it read 2, 5 and 10 million FE on the respective tools. Each retained its battery component and energy bar and left exactly 33 FE in its station. |
| Battery component limits | An independent test mod prepared real tools with 33 FE of headroom at 1, 2, 5 and 10 million FE. It inserted 2,500 FE into each buffer. One step later it read each exact cap, 2,467 FE left, the energy bar and an unrelated sentinel component. It also tried invalid capacities, negative energy and overcharge. This test supplies the battery component directly. |

The burst probe inserts two pieces of coal into each of 130 machines while frozen. They share a single deadline, exceeding the service limit of 128 IDs per drain. The probe checks all 130 front states after steps 63 and 64 before querying any port. The state check matters because an FE query can itself settle the interval.

The restart probe reproduces a load-order problem found during testing. A force-loaded column can arrive before the world save is readable. The first process feeds one coal through a hopper and saves. A separate mod must read a 20,000 FE row on the first server tick of the new process. A missing row, zero balance, manual reload or extra step cannot pass this check.

The unload probe removes the station's only ticket. It independently counts ticks with a live FULL heightmap and ticks with a mirrored column. It requires both to become unavailable and stay unavailable for 120 more running steps. After reacquiring the ticket, the expected balance equals the initial balance plus 625 FE per intervening loaded step. A player teleport or the vanilla loaded condition alone cannot establish the exact step at which a column leaves the mirror.

The GPU checks require the right game version, zero traps, zero quarantined mods, zero dropped commands, specific UI or world state and nonblank screenshots. The disconnected clients allow expected offline profile and Realms errors. Raw lab logs, player data and worlds stay private. The release gallery uses separate gameplay captures.

## Boundaries

A visual review compared native-resolution screenshots at GUI scales 2 and 3. The revised heat wisps, battery contrast, gauge shading, tooltips and outside drops passed. The idle drawing and placeholder use original shapes. Alternate resource packs, the fallback flame, high-contrast mode and other scales were not checked. The standard slot hover overlay lightens an occupied device. The live device checks used packages fused into one image. Tests of the default capacity with no matching catalog entry ran in the SDK simulator. No assertion covers a custom jetpack definition changed while that item is already in the station.

The randomized interval checks and the scheduler fault cases use Blood tests. In particular, simulated early, duplicate, missed and malformed deliveries exercise the local recovery logic. The live refusal fixture tests a failed drain. The live optional provider tests successful delivery.

## 0.2.0 benchmarks

The [arithmetic benchmark](../bench/main.blood) compares an integer step loop with the full closed calculation, including the work bound. Both process the same mixed batch and must return identical checksums. Results below are median nanoseconds **per station interval** over eight release trials with alternating execution order. This test excludes device patching, the world, saving and the host.

| Elapsed running steps | Intervals per trial | Step loop | Closed calculation |
| ---: | ---: | ---: | ---: |
| 1 | 65,536 | 4.0 | 9.6 |
| 32 | 65,536 | 65.8 | 9.9 |
| 1,600 | 4,096 | 2,583.4 | 11.8 |
| 20,481 | 512 | 24,048.5 | 13.4 |
| 1,000,000,000,000 | 512 | 24,603.6 | 13.3 |

For these inputs, at most 64 coal blocks can power 20,480 productive steps plus one initially blocked step. The reference stops at that proven bound even in the trillion-step case. The closed calculation does no loop over fuel or ticks. A separate SDK test parked 64 stations for 10,000 scheduler steps after their cancellations. It recorded zero service calls during the wait and one ping plus one world-clock query for the entire returning column, even with a repeated load notification. This test isolates scheduling. A world save also samples the clock.

The [loaded-station benchmark](../bench/hosted/run.blood) uses the SDK world simulator and the real self-contained provider. Times are median milliseconds for **all 2,048 stations over 1,600 steps**, across six orderings. The simulation includes planning, polling the empty chunk event stream, clock advances, service calls, dispatch and provider setup and teardown. The reference scans all stations and performs just the energy arithmetic and inventory decrement. All 12 trials agreed on the result.

| Loaded workload | Step loop | Local queue | Clock host |
| --- | ---: | ---: | ---: |
| One active station in sixteen | 16.785 | 5.153 | 11.550 |
| All active | 17.431 | 12.505 | 19.508 |

The benchmark checks that the durable clock actually activated with the self-contained provider. The same 12 checksum checks also passed with the legacy pair and no clock. The single-step arithmetic was cheaper in the reference. The local queue was fastest on both loaded workloads. The provider added overhead, especially with all stations active. These measurements depend on the compiler and machine. They exclude rendering, Java, networking and Minecraft world serialization and cannot predict server TPS.

# Verification

Charging Gadgets 0.1.0 was tested with Minecraft 26.4.1, Marrow 0.3.25 and Blood 0.0.26. All game scenarios use disposable worlds. The test scripts emit scenarios and fixtures on demand. The playable package is [station](../station).

## Local checks

Run from a clean checkout with the matching CLI, SDK and library on the build machine. The scripts use Bash, Python 3 and the Blood compiler. Set `MARROW_SDK` if the CLI cannot locate its SDK.

```sh
host/verify.sh
host/benchmark.sh
host/benchmark-host.sh "$OPTIONAL_PACKAGES"
```

The first script checks the dependency graph, sandbox, asset references, notices and source hashes. It creates a temporary SDK workspace, runs Blood check, lint and tests, runs Marrow tests, verifies the separate code and asset archives, then fuses a release build with client/server checks. The optional benchmark takes a separate directory containing `marrow_sim_host` and `marrow_sim_sched`. None of those files enter the standalone build.

The energy test compares the closed form with a one-step implementation in [power_tests.blood](../station/power_tests.blood). An extended run used 256 seeds starting at 20261229 with 640 intervals per seed. All 163,840 intervals agreed on stored energy, remaining credit, consumed items and delivered FE. It also checks exact completion, splitting elapsed time across calls and conservation. These are modeled cases.

The clean build passed 36 Blood tests, the same 36 tests under Marrow, Blood check and lint with zero findings, strict wiring, sandbox and texture checks, packing and a release fusion with side checks. The strict native fuzzer selected the station block and ran 1,000 sequences of 120 steps with fault rate 0.05 and seed 20261229. It reported zero traps and no violations.

To rerun that fuzz test on Linux, first build the release image from the [README](../README.md#build). Set `MARROW_LIB` to the matching runtime's library directory.

```sh
marrow fuzz --clot build/charging-gadgets.clot --dll "$MARROW_LIB/libmarrow.so" \
    --seed 20261229 --blocks charginggadgets:charging_station --oracle strict \
    --runs 1000 --steps 120 --fault-rate 0.05 --out-repro build/fuzz-repro --json
```

Three separate Fleet hosts, two Linux and one Windows, each ran the same seed with 120 sequences of 90 steps, fault rate 0.03 and the automatic oracle. Each reported one block fuzzed, 10,800 steps, zero traps and zero violations. Repeating the seed across platforms checks portability. It does not add distinct random inputs.

## Reproduce the game tests

Use a spare Marrow Fleet slot with the 0.3.25 runtime. From the repository root, set `HOST` to an available host and `OUT` to a fresh scratch directory. Set `OPTIONAL_PACKAGES` to a directory containing the two optional packages listed in the [build notes](../README.md#optional-scheduler). The staging helper creates new directories and never modifies the supplied packages. Each check creates its own world.

```sh
mkdir -p "$OUT"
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

## Live results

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

The GPU checks require the right game version, zero traps, zero quarantined mods, zero dropped commands, specific UI or world state and nonblank screenshots. The disconnected clients allow expected offline profile and Realms errors. Logs, screenshots, player data and worlds stay outside this repository.

## Boundaries

A visual review compared native-resolution screenshots at GUI scales 2 and 3. The revised heat wisps, battery contrast, gauge shading, tooltips and outside drops passed. The idle drawing and placeholder use original shapes. Alternate resource packs, the fallback flame, high-contrast mode and other scales were not checked. The standard slot hover overlay lightens an occupied device. The live device checks used packages fused into one image. Tests of the default capacity with no matching catalog entry ran in the SDK simulator. No assertion covers a custom jetpack definition changed while that item is already in the station.

The randomized interval checks and the scheduler fault cases use Blood tests. In particular, simulated early, duplicate, missed and malformed deliveries exercise the local recovery logic. The live refusal fixture tests a failed drain. The live optional provider tests successful delivery.

## Benchmarks

Times below are medians of local release builds, in milliseconds for the **entire workload**. Each trial compared final checksums. Results depend on hardware, compiler, load and workload.

| Energy arithmetic only | Per-tick loop | Closed form |
| --- | ---: | ---: |
| 65,536 one-tick intervals | 0.407 | 0.699 |
| 65,536 intervals of 32 ticks | 5.206 | 0.770 |
| 4,096 intervals of 1,600 ticks | 11.663 | 0.039 |

Eight trials alternated order with the same mixed inputs. A single step costs more in the closed form. The advantage comes from accounting for multiple steps at once.

| 2,048 loaded stations over 1,600 steps | Per-tick scan | Local queue | Optional provider |
| --- | ---: | ---: | ---: |
| One active station in sixteen | 18.028 | 5.706 | 10.674 |
| All active | 18.863 | 13.204 | 19.736 |

The second comparison used six orderings, the SDK world simulator and the actual optional provider and scheduler. It includes planning, polling the empty mirrored chunk event stream, clock advances, service messages, dispatch and provider setup and teardown. Each active station had 1 to 64 coal, with no receiver or viewers. The per-tick loop performed just the energy arithmetic and inventory decrement. All 12 trials agreed. The local queue was fastest on this workload. The provider added overhead and took slightly longer than the full scan with every station active. These numbers cannot predict Minecraft server TPS. They exclude rendering, game networking, Java integration and world serialization.
